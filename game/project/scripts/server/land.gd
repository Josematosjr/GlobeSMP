class_name Land
extends RefCounted
## Keeps the original ground under everything players built.
##
## Saves hold only what players changed; the rest is made again by the terrain code. If that code or its data
## changes, houses would end up buried or in the air. So the first time a column is changed or claimed, its
## untouched ground is stored too, with the columns around it. When a later version would make different ground
## there, server and players use the stored one instead.

const MARGIN := 2 ## columns around a changed one, 64 blocks
const PER_TICK := 6 ## columns the worker threads are given per server tick
const PER_SEND := 48 ## columns sent to one player per second

var store: Store
var have := {} ## planet id -> {Vector2i: whether this version makes different ground there}
var other := {} ## planet id -> {Vector2i: true}, only the columns that differ
var queue := {} ## [planet id, Vector2i] still to be stored
var fresh := [] ## [planet id, Vector2i, packed bytes] made, waiting for the next save
var making := {} ## planet id -> {Vector2i: true}, from the question to the worker threads until it is saved

func _init(s: Store) -> void: store = s

static var _current := ""
static func changed() -> void: _current = ""

## Changes with every change that could move ground. Changes that turn out to make the same ground cost nothing.
static func current() -> String:
	if _current == "":
		var all := GlobeWorld.land_code()
		for p in Data.planets:
			var h := HashingContext.new()
			h.start(HashingContext.HASH_SHA256)
			h.update(var_to_bytes(Data.world_settings(p.id)))
			all += h.finish().hex_encode()
		_current = all.sha256_text()
	return _current

static func pack(b: PackedByteArray) -> PackedByteArray: return b.compress(FileAccess.COMPRESSION_GZIP)
static func unpack(b: PackedByteArray) -> PackedByteArray: return b.decompress_dynamic(4 << 20, FileAccess.COMPRESSION_GZIP)

static func columns(body: String) -> Vector2i:
	var p: Dictionary = Data.planets[Data.planet_index[body]]
	return Vector2i(p.width / 32, p.depth / 32)

static func around(body: String, k: Vector2i) -> Array:
	var n := columns(body)
	var out := []
	for z in range(maxi(0, k.y - MARGIN), mini(n.y - 1, k.y + MARGIN) + 1):
		for x in range(k.x - MARGIN, k.x + MARGIN + 1): out.append(Vector2i(posmod(x, n.x), z))
	return out

static func is_station(body: String) -> bool: return Space.flat(Data.planets[Data.planet_index[body]])

## Runs inside the transaction that opens the save. Returns "" or what went wrong.
func prepare() -> String:
	for p in Data.planets:
		have[p.id] = {}
		other[p.id] = {}
		making[p.id] = {}
	for r in store.db.query("SELECT body, cx, cz, differs FROM kept"):
		if have.has(r.body): _mark(r.body, Vector2i(r.cx, r.cz), int(r.differs) == 1)
	var was := store.meta("land")
	if was == current():
		# a sudden stop can come before the surroundings of the latest building were stored
		for r in store.db.query("SELECT body, cx, cz FROM chunks"): if have.has(r.body): need(r.body, Vector2i(r.cx, r.cz))
		return ""
	if was == "":
		var why := _from_first_version()
		if why != "": return why
	var n := 0
	var old := 0
	var t := Time.get_ticks_msec()
	for body in have:
		if have[body].is_empty() or is_station(body): continue
		var w := Data.make_world(body)
		for k: Vector2i in have[body].keys():
			var d := unpack(store.db.query("SELECT data FROM kept WHERE body=? AND cx=? AND cz=?", [body, k.x, k.y])[0].data)
			if not GlobeWorld.kept_ok(d): return "The stored ground at %s %d, %d is damaged." % [body, k.x * 32, k.y * 32]
			var differs := w.land(k.x, k.y) != d
			if differs != have[body][k]:
				_mark(body, k, differs)
				store.write("UPDATE kept SET differs=? WHERE body=? AND cx=? AND cz=?", [int(differs), body, k.x, k.y])
			n += 1
			old += int(differs)
			if Time.get_ticks_msec() - t > 2000:
				t = Time.get_ticks_msec()
				print("Checking the ground under buildings: %d done" % n)
	if n > 0: store.notes.append("Checked the ground under buildings: %d of %d areas keep their old ground." % [old, n])
	return ""

## Saves from 0.1.0 and 0.1.1 have no stored ground. The terrain code of those versions is still here for them.
func _from_first_version() -> String:
	var want := {}
	for r in store.db.query("SELECT body, cx, cz FROM chunks"): _want(want, r.body, Vector2i(r.cx, r.cz))
	for r in store.db.query("SELECT id FROM things WHERE kind='claim'"):
		var a: PackedStringArray = r.id.split(":")
		if a.size() == 3 and int(a[0]) < Data.planets.size(): _want(want, Data.planets[int(a[0])].id, Vector2i(int(a[1]), int(a[2])))
	if want.is_empty(): return ""
	var old = bytes_to_var(FileAccess.get_file_as_bytes("res://data/land_v1.map").decompress_dynamic(200 << 20, FileAccess.COMPRESSION_GZIP))
	if not old is Dictionary: return "The old terrain data is missing from this version."
	var num := {}
	for r in store.db.query("SELECT num, id FROM block_ids"): num[r.id] = int(r.num)
	var to_save := PackedInt32Array()
	for id in old.ids: to_save.append(num.get(id, 0))
	var g := LandV1.new()
	g.set_blocks(old.blocks)
	for body in want:
		if not old.worlds.has(body): continue
		g.configure(old.worlds[body])
		for k: Vector2i in want[body]: _insert(body, k, g.column(k.x, k.y, to_save))
	return store.trouble

func _mark(body: String, k: Vector2i, differs_: bool) -> void:
	have[body][k] = differs_
	if differs_: other[body][k] = true
	else: other[body].erase(k)

func _want(want: Dictionary, body: String, k: Vector2i) -> void:
	if not have.has(body) or is_station(body): return
	if not want.has(body): want[body] = {}
	for q in around(body, k): want[body][q] = true

func _insert(body: String, k: Vector2i, bytes: PackedByteArray) -> void:
	store.write("INSERT OR IGNORE INTO kept(body, cx, cz, differs, data) VALUES(?,?,?,0,?)", [body, k.x, k.y, pack(bytes)])
	have[body][k] = false

# ------------------------------------------------------------------ while the server runs
func load_into(w: GlobeWorld, body: String) -> void:
	for r in store.db.query("SELECT cx, cz, data FROM kept WHERE body=? AND differs=1", [body]): w.set_kept(int(r.cx), int(r.cz), unpack(r.data), true)

func differs(body: String, k: Vector2i) -> bool: return have[body].get(k, false)

## Something was built or claimed here: store the ground here and around it, soon.
func need(body: String, k: Vector2i) -> void:
	if is_station(body): return
	for q in around(body, k): if not have[body].has(q) and not making[body].has(q): queue[[body, q]] = true

## A block changes here: its ground has to be there when the change is saved, two seconds from now at most.
func touch(w: GlobeWorld, body: String, k: Vector2i) -> void:
	if have[body].has(k) or making[body].has(k) or is_station(body): return
	making[body][k] = true
	w.ask_land(k.x, k.y, true)

## Inside a save: a column with changes never reaches the disk without its ground. missing: whose ground the worker threads
## still make. The save waits for it, see ready().
func save_column(w: GlobeWorld, body: String, k: Vector2i) -> void:
	if is_station(body) or have[body].has(k): return
	need(body, k)
	if fresh.any(func(f): return f[1] == k and f[0] == body): return
	queue.erase([body, k])
	making[body][k] = true
	missing[[body, k]] = true
	w.ask_land(k.x, k.y, true) # does nothing when it is asked for already
var missing := {} ## [planet id, column]
var going := [] ## of fresh, what the save holds that is being written

## The ground the save waited for goes into it. True: all of it is there. at_once: makes the rest here and now.
func ready(server, at_once := false) -> bool:
	if missing.is_empty(): return true
	_collect(server)
	for f in fresh.duplicate():
		if not missing.erase([f[0], f[1]]): continue
		fresh.erase(f)
		_put(f)
	if at_once:
		for e in missing: _put([e[0], e[1], pack(server.world(Data.planet_index[e[0]]).land(e[1].x, e[1].y))])
		missing.clear()
	return missing.is_empty()

func _collect(server) -> void:
	for b in server.worlds.size():
		if server.worlds[b] == null: continue
		var body: String = Data.planets[b].id
		var got: Array = server.worlds[b].take_land()
		for i in range(0, got.size(), 3):
			var k := Vector2i(got[i], got[i + 1])
			if not have[body].has(k): fresh.append([body, k, got[i + 2]])

func step(server) -> void:
	_collect(server)
	if queue.is_empty(): return
	for e in queue.keys().slice(0, PER_TICK):
		queue.erase(e)
		if have[e[0]].has(e[1]) or making[e[0]].has(e[1]): continue
		making[e[0]][e[1]] = true
		server.world(Data.planet_index[e[0]]).ask_land(e[1].x, e[1].y, false)

## The server closes: everything that is still missing, now.
func finish(server) -> void:
	step(server)
	var all := {}
	for e in queue: all[e] = true
	for body in making: for k in making[body]: all[[body, k]] = true
	for f in fresh: all.erase([f[0], f[1]])
	queue.clear()
	for e in all.keys().slice(0, 2000): if not have[e[0]].has(e[1]): fresh.append([e[0], e[1], pack(server.world(Data.planet_index[e[0]]).land(e[1].x, e[1].y))])

func save_fresh() -> void:
	for f in fresh: _put(f)
	fresh.clear()

func _put(f: Array) -> void:
	store.write("INSERT OR IGNORE INTO kept(body, cx, cz, differs, data) VALUES(?,?,?,0,?)", [f[0], f[1].x, f[1].y, f[2]])
	going.append(f)

func failed() -> void: ## nothing of it reached the disk
	fresh = going + fresh
	going = []

func saved(columns_: Array) -> void: # after a successful commit
	for f in going:
		making[f[0]].erase(f[1])
		if not have[f[0]].has(f[1]): have[f[0]][f[1]] = false
	going = []
	for c in columns_: if not is_station(c[0]) and not have[c[0]].has(c[1]):
		have[c[0]][c[1]] = false
		making[c[0]].erase(c[1])

## Sends a player the stored ground near them that their game would make differently. Nearest first.
func send_to(p: Dictionary, w: GlobeWorld, n := PER_SEND) -> void:
	var body: String = Data.planets[p.b].id
	var h: Dictionary = other[body]
	if h.is_empty(): return
	var cx := int(floor(p.pos[0])) >> 5
	var cz := int(floor(p.pos[2])) >> 5
	if p.get("land_at") == [body, cx, cz]: return
	var nx := columns(body).x
	var close := []
	for z in range(cz - 26, cz + 27):
		for x in range(cx - 26, cx + 27):
			var k := Vector2i(posmod(x, nx), z)
			if h.has(k) and not p.land.has([p.b, k]): close.append([(x - cx) * (x - cx) + (z - cz) * (z - cz), k])
	if close.size() <= n: p.land_at = [body, cx, cz]
	else: close.sort_custom(func(a, b): return a[0] < b[0])
	for e in close.slice(0, n):
		p.land[[p.b, e[1]]] = true
		Net.deliver(p.peer)
		Net._t_land.rpc_id(p.peer, p.b, e[1].x, e[1].y, pack(w.get_kept(e[1].x, e[1].y)))
