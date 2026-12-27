class_name Store
extends RefCounted
## The save file: one SQLite database, written in transactions, with numbered upgrades.
## Opening a save from an older version either finishes completely or changes nothing.
##
## To change what is saved: add a step at the end of UPGRADES and never edit an old one.
## To rename a block or item: list it in data/renamed.json. Never remove one.

const UPGRADES := [
	"""CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL);
	CREATE TABLE block_ids(num INTEGER PRIMARY KEY, id TEXT NOT NULL UNIQUE);
	CREATE TABLE chunks(body TEXT NOT NULL, cx INTEGER NOT NULL, cz INTEGER NOT NULL, data BLOB NOT NULL, PRIMARY KEY(body, cx, cz)) WITHOUT ROWID;
	CREATE TABLE players(id TEXT PRIMARY KEY, name TEXT NOT NULL, data TEXT NOT NULL, updated INTEGER NOT NULL);
	CREATE TABLE things(kind TEXT NOT NULL, id TEXT NOT NULL, data TEXT NOT NULL, PRIMARY KEY(kind, id)) WITHOUT ROWID;
	CREATE TABLE ledger(n INTEGER PRIMARY KEY AUTOINCREMENT, at INTEGER NOT NULL, src TEXT NOT NULL, dst TEXT NOT NULL, amount INTEGER NOT NULL CHECK(amount > 0), why TEXT NOT NULL);
	CREATE TABLE history(n INTEGER PRIMARY KEY AUTOINCREMENT, at INTEGER NOT NULL, kind TEXT NOT NULL, text TEXT NOT NULL);
	CREATE TABLE bans(id TEXT PRIMARY KEY, name TEXT NOT NULL, reason TEXT NOT NULL, at INTEGER NOT NULL);""",
	# The original ground under and around everything players built (see land.gd).
	"""CREATE TABLE kept(body TEXT NOT NULL, cx INTEGER NOT NULL, cz INTEGER NOT NULL, differs INTEGER NOT NULL DEFAULT 0, data BLOB NOT NULL, PRIMARY KEY(body, cx, cz));
	CREATE INDEX kept_differs ON kept(body) WHERE differs = 1;""",
	# Loot chests each player has opened, and what they left inside (see loot.gd).
	"CREATE TABLE loot(player TEXT NOT NULL, chest TEXT NOT NULL, at INTEGER NOT NULL, slots TEXT NOT NULL, PRIMARY KEY(player, chest)) WITHOUT ROWID;",
]
## Planets are saved by their place in the list. This was the list before saves wrote it down.
const FIRST_PLANETS := [["earth", 315392], ["oruna", 315392], ["luna", 78848], ["ashka", 78848], ["mirel", 53248], ["meridian", 0]]
const KEEP_AUTO := 12
const AUTO_EVERY := 4 * 3600

var db := GlobeDB.new()
var dir := ""
var land: Land
var made_by_old := false ## the save comes from another version than this one
var notes: Array = [] ## what happened while opening, for the log
var problem := {} ## {code, message} when open() returned false
var trouble := "" ## the first error since begin()

func _stop(code: String, message: String) -> bool:
	problem = {"code": code, "message": message}
	return false

func file() -> String: return dir.path_join("world.db")

## own_backups is false when the server program that started us makes the backups.
func open(folder: String, own_backups := true) -> bool:
	dir = folder
	problem = {}
	DirAccess.make_dir_recursive_absolute(dir)
	var existed := FileAccess.file_exists(file())
	if not _open_checked(existed):
		if not own_backups or problem.code != "damaged": return false
		var was: String = problem.message
		if not _restore_newest(): return _stop("damaged", was + " No good backup was found in %s." % dir.path_join("backups"))
		if not _open_checked(true): return false
	var v := version()
	if v > UPGRADES.size(): return _stop("newer", "This world was saved by a newer version of Globe. Update the game to open it.")
	made_by_old = v > 0 and (v < UPGRADES.size() or meta("land") != Land.current() or meta("content") != Data.content_hash)
	if made_by_old and own_backups and backup("before-update-%s" % meta("version", "0.1")) == "":
		return _stop("no_backup", "The world was not updated, because no backup could be made first. Is the disk full?")
	begin()
	var why := _bring_up_to_date(v)
	if why != "":
		db.exec("ROLLBACK")
		if problem.is_empty(): _stop("upgrade", why)
		return false
	if not commit(): return _stop("upgrade", "The world could not be updated and was left as it was: %s" % trouble)
	if own_backups and v > 0 and _newest_auto_age() > AUTO_EVERY: backup("auto")
	return true

func version() -> int:
	var r := db.query("PRAGMA user_version")
	return int(r[0].user_version) if not r.is_empty() else -1

func _open_checked(existed: bool) -> bool:
	if not db.open(file()):
		if existed: return _unreadable(db.error())
		return _stop("no_access", "The world file can't be created in %s (%s)." % [dir, db.error()])
	if not existed: return true
	var r := db.query("PRAGMA quick_check(5)")
	if r.is_empty():
		var why: String = db.error()
		db.close()
		return _unreadable(why)
	if str(r[0].values()[0]) != "ok":
		db.close()
		return _stop("damaged", "The world file is damaged (%s)." % str(r[0].values()[0]).left(200))
	if version() == 0 and not _backups().is_empty():
		db.close()
		return _stop("damaged", "The world file is empty.")
	return true

## A full disk or a file in use must not look like damage, because damage is answered with an older backup.
func _unreadable(why: String) -> bool:
	if "malformed" in why or "not a database" in why: return _stop("damaged", "The world file is damaged (%s)." % why)
	return _stop("no_access", "The world file can't be read right now (%s). Is the disk full?" % why)

# ------------------------------------------------------------------ bringing an older save up to date
## Runs inside one transaction. Returns "" or the reason why it can't be done.
func _bring_up_to_date(v: int) -> String:
	while v < UPGRADES.size():
		if not db.exec("%s PRAGMA user_version=%d;" % [UPGRADES[v], v + 1]): return db.error()
		v += 1
	if made_by_old or meta("planets") == "":
		var why := _planets()
		if why == "": why = _block_ids()
		if why == "": why = _items()
		if why != "":
			_stop("content", why)
			return why
	else:
		var why := _block_ids()
		if why != "": return why
	var bad := PlaceGuard.prepare(self)
	if bad != "": return bad
	land = Land.new(self)
	bad = land.prepare()
	if bad != "": return bad
	set_meta_value("land", Land.current())
	set_meta_value("content", Data.content_hash)
	set_meta_value("version", Data.VERSION)
	return trouble

func _planets() -> String:
	var old: Array = FIRST_PLANETS if made_by_old else []
	if meta("planets") != "": old = JSON.parse_string(meta("planets"))
	var now := []
	for p in Data.planets: now.append([p.id, p.width if not Space.flat(p) else 0])
	for i in old.size():
		if i >= now.size() or now[i][0] != old[i][0]: return "The list of planets changed at \"%s\". New planets must be added at the end." % old[i][0]
		if int(now[i][1]) != int(old[i][1]): return "The size of \"%s\" changed, which would move everything on it." % old[i][0]
	set_meta_value("planets", JSON.stringify(now))
	return ""

## Block numbers in the save never change, even when the block list is reordered.
func _block_ids() -> String:
	var renamed: Dictionary = Data.read_json("renamed").blocks
	var known := {}
	var top := 0
	var lost := {}
	var also := PackedInt32Array()
	for r in db.query("SELECT num, id FROM block_ids"):
		var num := int(r.num)
		top = maxi(top, num + 1)
		if Data.block_id.has(r.id): known[r.id] = num
		elif renamed.has(r.id) and Data.block_id.has(renamed[r.id]): also.append_array([num, Data.block_id[renamed[r.id]]])
		else: lost[num] = r.id
	if not lost.is_empty():
		var used := _used_blocks(lost)
		if not used.is_empty(): return "These blocks are in the world but not in this version: %s." % ", ".join(used)
	var map := PackedInt32Array()
	for b in Data.blocks:
		if not known.has(b.id):
			write("INSERT INTO block_ids(num, id) VALUES(?, ?)", [top, b.id])
			known[b.id] = top
			top += 1
		map.append(known[b.id])
	GlobeWorld.set_save_ids(map, also)
	return ""

func _used_blocks(which: Dictionary) -> Array:
	var used := {}
	for r in db.query("SELECT body, cx, cz FROM chunks"):
		var d: PackedInt32Array = (db.query("SELECT data FROM chunks WHERE body=? AND cx=? AND cz=?", [r.body, r.cx, r.cz])[0].data as PackedByteArray).to_int32_array()
		for i in range(1, d.size(), 2): if which.has(d[i]): used[which[d[i]]] = true
	for r in db.query("SELECT body, cx, cz FROM kept"):
		var d := Land.unpack(db.query("SELECT data FROM kept WHERE body=? AND cx=? AND cz=?", [r.body, r.cx, r.cz])[0].data)
		for i in d.decode_u16(1) if d.size() > 2 else 0: if which.has(d.decode_u16(3 + i * 2)): used[which[d.decode_u16(3 + i * 2)]] = true
	return used.keys()

## Every item somebody holds must still exist. Renamed ones get their new name here.
func _items() -> String:
	var renamed: Dictionary = Data.read_json("renamed").items.duplicate()
	renamed.merge(Data.read_json("renamed").blocks)
	var lost := {}
	for t in [["players", "id", "SELECT id AS k, '' AS kind FROM players"], ["things", "id", "SELECT id AS k, kind FROM things WHERE kind NOT IN ('crop', 'tree', 'fade', 'nation', 'friend', 'claim')"]]:
		for r in db.query(t[2]):
			var args := [r.k] if t[0] == "players" else [r.k, r.kind]
			var where := "id=?" if t[0] == "players" else "id=? AND kind=?"
			var row := db.query("SELECT data FROM %s WHERE %s" % [t[0], where], args)
			var d = str_to_var(row[0].data) if not row.is_empty() else null
			if not d is Dictionary: return "The saved entry of %s can't be read." % r.k
			if _rename_items(d, renamed, lost): write("UPDATE %s SET data=? WHERE %s" % [t[0], where], [var_to_str(d)] + args)
	for r in db.query("SELECT player, chest, slots FROM loot WHERE slots<>'[]'"):
		var d = str_to_var(r.slots)
		if not d is Array: return "What %s left in the loot chest %s can't be read." % [r.player, r.chest]
		if _rename_items(d, renamed, lost): write("UPDATE loot SET slots=? WHERE player=? AND chest=?", [var_to_str(d), r.player, r.chest])
	if not lost.is_empty(): return "Players own these items, but this version doesn't have them: %s." % ", ".join(lost.keys())
	return ""

## Parts of a save whose lists only look like items, such as clothes: ["back", 1, 15].
const NO_ITEMS := ["disc", "seen", "wardrobe"]

static func _rename_items(v: Variant, renamed: Dictionary, lost: Dictionary) -> bool:
	var changed := false
	if v is Dictionary:
		if v.get("item") is String and v.has("cargo"): # a ship
			if renamed.has(v.item) and not Data.items.has(v.item):
				v.item = renamed[v.item]
				changed = true
			if not Data.items.has(v.item): lost[v.item] = true
		for k in v: if (v[k] is Dictionary or v[k] is Array) and k not in NO_ITEMS: changed = _rename_items(v[k], renamed, lost) or changed
	elif v is Array:
		if v.size() == 3 and v[0] is String and (v[1] is int or v[1] is float) and (v[2] is int or v[2] is float): # [item, count, wear]
			if Data.items.has(v[0]): return false
			if renamed.has(v[0]) and Data.items.has(renamed[v[0]]):
				v[0] = renamed[v[0]]
				return true
			lost[v[0]] = true
			return false
		for e in v: if e is Dictionary or e is Array: changed = _rename_items(e, renamed, lost) or changed
	return changed

# ------------------------------------------------------------------ writing
func begin() -> void:
	trouble = ""
	if not db.exec("BEGIN IMMEDIATE"): trouble = db.error()

## A save of the running game is only gathered at first: write() puts it on this list, and send() gives it to a thread of
## the save's own, which writes it in one step while the game goes on.
var batch: Array = []
var gathers := false
func gather() -> void:
	trouble = ""
	batch = []
	gathers = true
func send() -> void:
	gathers = false
	db.save(batch)
	batch = []
## Of what was sent: 0 there is nothing to tell, 1 it is being written, 2 all of it is saved, 3 nothing of it is.
func sent(wait := false) -> int:
	var how := db.saved(wait)
	if how == 3: trouble = db.error()
	return how

func write(sql: String, args := []) -> void:
	if gathers:
		batch.append([sql, args])
		return
	if trouble != "": return
	db.query(sql, args)
	if db.error() != "": trouble = db.error()

## Takes changed land out of the save on purpose: it looks like nature's own again, or it drifted on. How many records
## went is counted under "cleared", so that an update can tell this from land that got lost (server/update.go).
func clear_land(where: String, args: Array) -> void:
	write("DELETE FROM chunks WHERE " + where, args)
	if gathers: return write("INSERT INTO meta SELECT 'cleared', CAST(changes() AS TEXT) WHERE changes() > 0 ON CONFLICT(key) DO UPDATE SET value=CAST(value AS INTEGER)+excluded.value")
	if trouble != "": return
	var n := int(db.query("SELECT changes() AS n")[0].n)
	if n > 0: write("INSERT INTO meta VALUES('cleared',?) ON CONFLICT(key) DO UPDATE SET value=CAST(value AS INTEGER)+excluded.value", [str(n)])

## False means that nothing since begin() was saved: keep it in memory and try again.
func commit() -> bool:
	if trouble == "" and db.exec("COMMIT"): return true
	if trouble == "": trouble = db.error()
	if db.in_transaction(): db.exec("ROLLBACK")
	return false

func meta(key: String, def := "") -> String:
	var r := db.query("SELECT value FROM meta WHERE key=?", [key])
	return def if r.is_empty() else str(r[0].value)
func set_meta_value(key: String, v: String) -> void:
	write("INSERT INTO meta VALUES(?,?) ON CONFLICT(key) DO UPDATE SET value=excluded.value", [key, v])

func things(kind: String) -> Dictionary:
	var out := {}
	for r in db.query("SELECT id, data FROM things WHERE kind=?", [kind]):
		var d = str_to_var(r.data)
		if d is Dictionary: out[r.id] = d
		else: notes.append("Skipped the unreadable %s \"%s\". It stays in the save." % [kind, r.id])
	return out
func put(kind: String, id: String, d: Dictionary) -> void:
	write("INSERT INTO things VALUES(?,?,?) ON CONFLICT(kind,id) DO UPDATE SET data=excluded.data", [kind, id, var_to_str(d)])
func drop(kind: String, id: String) -> void:
	write("DELETE FROM things WHERE kind=? AND id=?", [kind, id])

# ------------------------------------------------------------------ backups
func _backups() -> Array: # newest first
	var d := dir.path_join("backups")
	var all := Array(DirAccess.get_files_at(d)).filter(func(f): return f.ends_with(".db") and not f.begins_with("tmp-")) if DirAccess.dir_exists_absolute(d) else []
	all.sort_custom(func(a, b): return FileAccess.get_modified_time(d.path_join(a)) > FileAccess.get_modified_time(d.path_join(b)))
	return all

func _newest_auto_age() -> float:
	var t := 0
	for f in _backups(): if f.begins_with("auto-"): t = maxi(t, FileAccess.get_modified_time(dir.path_join("backups").path_join(f)))
	return Time.get_unix_time_from_system() - t

## Writes a copy of the save, opens the copy to check it, and only then calls it a backup. "" if that failed.
func backup(label: String) -> String:
	var d := dir.path_join("backups")
	DirAccess.make_dir_recursive_absolute(d)
	var path := d.path_join("%s-%s.db" % [label, Time.get_datetime_string_from_system(true).replace(":", "").replace("T", "-")])
	var tmp := d.path_join("tmp-backup.db")
	_remove_db(tmp)
	db.query("VACUUM INTO ?", [tmp])
	if db.error() != "" or not _good(tmp, version(), db.query("SELECT (SELECT count(*) FROM players) AS p, (SELECT count(*) FROM chunks) AS c")) or DirAccess.rename_absolute(tmp, path) != OK:
		_remove_db(tmp)
		return ""
	var autos := _backups().filter(func(f): return f.begins_with("auto-"))
	for f in autos.slice(KEEP_AUTO): _remove_db(d.path_join(f))
	return path

static func _remove_db(path: String) -> void:
	for e in ["", "-wal", "-shm", "-journal"]: if FileAccess.file_exists(path + e): DirAccess.remove_absolute(path + e)

static func _good(path: String, v := -1, counts := []) -> bool:
	var t := GlobeDB.new()
	if not t.open(path): return false
	var r := t.query("PRAGMA integrity_check(1)")
	var ok := not r.is_empty() and str(r[0].values()[0]) == "ok"
	if ok:
		var u := int(t.query("PRAGMA user_version")[0].user_version)
		ok = u > 0 and (v < 0 or u == v)
	if ok and not counts.is_empty(): ok = t.query("SELECT (SELECT count(*) FROM players) AS p, (SELECT count(*) FROM chunks) AS c") == counts
	t.close()
	return ok

## Puts the damaged file aside, never deletes it, and brings back the newest backup that is in order.
func _restore_newest() -> bool:
	db.close()
	for f in _backups():
		var from := dir.path_join("backups").path_join(f)
		if not _good(from): continue
		var tmp := dir.path_join("restore.tmp")
		if DirAccess.copy_absolute(from, tmp) != OK or not _good(tmp):
			_remove_db(tmp)
			return false
		var aside := dir.path_join("damaged-%d" % int(Time.get_unix_time_from_system()))
		DirAccess.make_dir_recursive_absolute(aside)
		for e in ["-wal", "-shm", ""]: if FileAccess.file_exists(file() + e): DirAccess.rename_absolute(file() + e, aside.path_join("world.db" + e))
		if DirAccess.rename_absolute(tmp, file()) != OK: return false
		notes.append("The world file was damaged, so the backup from %s was restored. The damaged file is in %s." % [Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(from), true), aside])
		return true
	return false
