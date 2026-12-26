class_name Store
extends RefCounted
## The save file: one SQLite database, written in transactions, with numbered upgrades.
## To change what is saved: add a step to UPGRADES and never edit an old one.

const UPGRADES := [
	"""CREATE TABLE meta(key TEXT PRIMARY KEY, value TEXT NOT NULL);
	CREATE TABLE block_ids(num INTEGER PRIMARY KEY, id TEXT NOT NULL UNIQUE);
	CREATE TABLE chunks(body TEXT NOT NULL, cx INTEGER NOT NULL, cz INTEGER NOT NULL, data BLOB NOT NULL, PRIMARY KEY(body, cx, cz)) WITHOUT ROWID;
	CREATE TABLE players(id TEXT PRIMARY KEY, name TEXT NOT NULL, data TEXT NOT NULL, updated INTEGER NOT NULL);
	CREATE TABLE things(kind TEXT NOT NULL, id TEXT NOT NULL, data TEXT NOT NULL, PRIMARY KEY(kind, id)) WITHOUT ROWID;
	CREATE TABLE ledger(n INTEGER PRIMARY KEY AUTOINCREMENT, at INTEGER NOT NULL, src TEXT NOT NULL, dst TEXT NOT NULL, amount INTEGER NOT NULL CHECK(amount > 0), why TEXT NOT NULL);
	CREATE TABLE history(n INTEGER PRIMARY KEY AUTOINCREMENT, at INTEGER NOT NULL, kind TEXT NOT NULL, text TEXT NOT NULL);
	CREATE TABLE bans(id TEXT PRIMARY KEY, name TEXT NOT NULL, reason TEXT NOT NULL, at INTEGER NOT NULL);""",
	"CREATE TABLE loot(player TEXT NOT NULL, chest TEXT NOT NULL, at INTEGER NOT NULL, slots TEXT NOT NULL, PRIMARY KEY(player, chest)) WITHOUT ROWID;", # loot chests each player has opened, and what they left inside
]

var db := GlobeDB.new()
var dir := ""

func open(folder: String) -> bool:
	dir = folder
	DirAccess.make_dir_recursive_absolute(dir)
	var path := dir.path_join("world.db")
	if not db.open(path): return false
	var v := int(db.query("PRAGMA user_version")[0].user_version)
	if v > UPGRADES.size():
		push_error("This world was saved by a newer version of Globe.")
		return false
	if v > 0 and v < UPGRADES.size(): backup("before-upgrade-%d" % v)
	while v < UPGRADES.size():
		if not db.exec("BEGIN; %s PRAGMA user_version=%d; COMMIT;" % [UPGRADES[v], v + 1]):
			db.exec("ROLLBACK")
			return false
		v += 1
	_block_ids()
	return true

## Block numbers in the save never change, even when the block list is reordered.
func _block_ids() -> void:
	var known := {}
	var top := 0
	for r in db.query("SELECT num, id FROM block_ids"):
		known[r.id] = int(r.num)
		top = maxi(top, int(r.num) + 1)
	var map := PackedInt32Array()
	db.exec("BEGIN")
	for b in Data.blocks:
		if not known.has(b.id):
			db.query("INSERT INTO block_ids(num, id) VALUES(?, ?)", [top, b.id])
			known[b.id] = top
			top += 1
		map.append(known[b.id])
	db.exec("COMMIT")
	GlobeWorld.set_save_ids(map)

func meta(key: String, def := "") -> String:
	var r := db.query("SELECT value FROM meta WHERE key=?", [key])
	return def if r.is_empty() else str(r[0].value)
func set_meta_value(key: String, v: String) -> void:
	db.query("INSERT INTO meta VALUES(?,?) ON CONFLICT(key) DO UPDATE SET value=excluded.value", [key, v])

func things(kind: String) -> Dictionary:
	var out := {}
	for r in db.query("SELECT id, data FROM things WHERE kind=?", [kind]): out[r.id] = str_to_var(r.data)
	return out
func put(kind: String, id: String, d: Dictionary) -> void:
	db.query("INSERT INTO things VALUES(?,?,?) ON CONFLICT(kind,id) DO UPDATE SET data=excluded.data", [kind, id, var_to_str(d)])
func drop(kind: String, id: String) -> void:
	db.query("DELETE FROM things WHERE kind=? AND id=?", [kind, id])

func backup(label: String) -> String:
	var d := dir.path_join("backups")
	DirAccess.make_dir_recursive_absolute(d)
	var path := d.path_join("%s-%s.db" % [label, Time.get_datetime_string_from_system(true).replace(":", "").replace("T", "-")])
	db.query("VACUUM INTO ?", [path])
	var all := Array(DirAccess.get_files_at(d)).filter(func(f): return f.begins_with("auto-"))
	all.sort()
	while all.size() > 14: DirAccess.remove_absolute(d.path_join(all.pop_front()))
	return path
