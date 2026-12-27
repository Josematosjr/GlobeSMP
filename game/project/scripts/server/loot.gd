class_name Loot
extends RefCounted
## Loot chests that everybody can open once. The first time a player opens one the server rolls loot for that
## player alone; whatever they leave inside waits for them. Nobody else sees it, and nothing can be put in.
## A chest is known by its place and number, so it stays the same chest when the land around it changes.

const SLOTS := 9
const PRE := "loot:" ## p.box while a loot chest is open

var s ## the server
var data: Dictionary
var rng := RandomNumberGenerator.new()
var chests := {} ## body -> {Vector3i: {"key", "place", "table"}}, the ones that belong to places

func _init(server) -> void:
	s = server
	data = JSON.parse_string(FileAccess.get_file_as_string("res://data/loot.json"))
	rng.seed = Crypto.new().generate_random_bytes(8).decode_s64(0) # nobody can work out what comes next

# ------------------------------------------------------------------ which chest is this
func of_places(b: int) -> Dictionary:
	if chests.has(b): return chests[b]
	var out := {}
	var w: GlobeWorld = s.world(b)
	if w.has_method("places"):
		var pl: Dictionary = Data.planets[b]
		var known := {}
		for q in Data.places.get(pl.id, []): known[q.id] = q
		for e in w.call("places"):
			var q: Dictionary = known.get(e.id, {})
			var n := 0
			for at in e.get("chests", []):
				var c: Dictionary = q.chests[n] if n < q.get("chests", []).size() else {}
				if not c.get("gone", false): out[Vector3i(posmod(int(at[0]), pl.width), int(at[1]), int(at[2]))] = {"key": "%s:%d" % [e.id, n], "place": q.get("name", ""), "table": c.get("table", ""), "grade": c.get("grade", "chest")}
				n += 1
	chests[b] = out
	return out

func about(b: int, x: int, y: int, z: int) -> Dictionary:
	var c: Dictionary = of_places(b).get(Vector3i(x, y, z), {})
	if not c.is_empty(): return c
	var h := Hidden.around(b, s.world(b), x, z) # else put there by an admin
	return {"key": "%s@%d,%d,%d" % [Data.planets[b].id, x, y, z], "place": h.get("title", Places.at(b, x, z).get("name", "")), "table": "wild", "relic": Hidden.relic(h)}

# ------------------------------------------------------------------ rolling
func _pick(from: Array, weight: Callable) -> Variant:
	var sum := 0.0
	for e in from: sum += float(weight.call(e))
	var r := rng.randf() * sum
	for e in from:
		r -= float(weight.call(e))
		if r < 0: return e
	return from[-1]

func roll(planet: String, table: String, grade: String, relic := "") -> Array:
	var slots := []
	slots.resize(SLOTS)
	if relic != "": slots[_free(slots)] = [relic, 1, 0] # what the people of these ruins left behind
	var world: Dictionary = data.worlds.get(planet, data.worlds.earth)
	var weights: Dictionary = data.tables.get(table, data.tables.ruin_common)
	var g: Dictionary = data.grades.get(grade, data.grades.chest)
	var kinds := []
	for i in int(g.rare): kinds.append("rare")
	for i in rng.randi_range(int(g.rolls[0]), int(g.rolls[1])): kinds.append(_pick(weights.keys(), func(k): return weights[k]))
	var had := {}
	for k in kinds:
		var left: Array = world[k].filter(func(e): return not had.has(e[0]) and Data.items.has(e[0]))
		if left.is_empty(): # had everything of this kind already
			for q in weights: left.append_array(world[q].filter(func(e): return not had.has(e[0]) and Data.items.has(e[0])))
		if left.is_empty(): continue
		var e: Array = _pick(left, func(q): return q[3])
		had[e[0]] = true
		var it := Data.item(e[0])
		var n := rng.randi_range(int(e[1]), int(e[2]))
		if int(it.get("stack", 99)) > 1 and k != "rare": n = int(round(n * float(g.more)))
		else: n = mini(n, int(it.get("stack", 99)))
		var full := int(it.get("durability", 0))
		slots[_free(slots)] = [e[0], n, int(ceil(full * rng.randf_range(0.45, 0.95))) if full > 0 else 0]
	return slots

func _free(slots: Array) -> int:
	var i := rng.randi_range(0, SLOTS - 1)
	while slots[i] != null: i = (i + 1) % SLOTS
	return i

# ------------------------------------------------------------------ opening and taking
func open(p: Dictionary, x: int, y: int, z: int, bl: Dictionary) -> void:
	x = posmod(x, Data.planets[p.b].width)
	var c := about(p.b, x, y, z)
	var fresh: bool = not p.loot.has(c.key)
	if fresh:
		p.loot[c.key] = {"at": int(Time.get_unix_time_from_system()), "slots": roll(Data.planets[p.b].id, c.table, bl.grade, c.get("relic", ""))}
		_changed(p, c.key)
		s.send(p, "looted", [p.b, PackedInt32Array([x, y, z, opened(bl)]), true])
	s.look_into(p, PRE + c.key)
	s.send(p, "box", [p.box, {"type": "loot", "slots": p.loot[c.key].slots, "name": bl.name, "place": c.place}, true])

static func opened(bl: Dictionary) -> int: return Data.bid("loot_%s_open" % bl.grade)

func slots(p: Dictionary) -> Array:
	return p.loot[p.box.trim_prefix(PRE)].slots if p.box.begins_with(PRE) and p.loot.has(p.box.trim_prefix(PRE)) else []

## Things only come out: no swapping, no putting back. Otherwise it would be the safest storage in the world.
func forbids(p: Dictionary, from: int, to: int) -> bool:
	if not p.box.begins_with(PRE): return false
	if to >= 100: return true
	if from < 100: return false
	var a: Array = s.slots_for(p, from)
	var b: Array = s.slots_for(p, to)
	if a.is_empty() or b.is_empty() or a[0][a[1]] == null or b[0][b[1]] == null: return false
	return a[0][a[1]][0] != b[0][b[1]][0] or int(Data.item(a[0][a[1]][0]).get("stack", 99)) == 1

func taken(p: Dictionary, id: String, n: int) -> void:
	var key: String = p.box.trim_prefix(PRE)
	_changed(p, key)
	s.send(p, "box", [p.box, {"type": "loot", "slots": p.loot[key].slots}])
	s.tut(p, "collect", id, n)

func _changed(p: Dictionary, key: String) -> void:
	p.loot_new[key] = true
	p.dirty = true

# ------------------------------------------------------------------ showing which ones are open
## Tells a player who arrives on a planet which chests there they already opened, so those look open to them.
func show(p: Dictionary) -> void:
	if p.loot_shown == p.b: return
	p.loot_shown = p.b
	if p.loot.is_empty(): return
	var w: GlobeWorld = s.world(p.b)
	var out := PackedInt32Array()
	var mine := of_places(p.b)
	for at in mine: if p.loot.has(mine[at].key): _show(w, at, mine[at].grade, out)
	for key in p.loot:
		if key.get_slice("@", 0) != Data.planets[p.b].id: continue
		var a: PackedStringArray = key.get_slice("@", 1).split(",")
		_show(w, Vector3i(int(a[0]), int(a[1]), int(a[2])), "", out)
	if not out.is_empty(): s.send(p, "looted", [p.b, out])

func _show(w: GlobeWorld, at: Vector3i, grade: String, out: PackedInt32Array) -> void:
	var id := Places.placed(w, at.x, at.y, at.z) # an admin may have taken it away or put another one here
	if id < 0 and w.is_loaded(at.x, at.z): id = w.get_block(at.x, at.y, at.z)
	elif id < 0 and grade != "": id = Data.bid("loot_" + grade)
	if id > 0 and Data.blocks[id].get("use") == "loot": out.append_array([at.x, at.y, at.z, opened(Data.blocks[id])])

# ------------------------------------------------------------------ saving
## late: the same player as they left a moment ago, if that is not on the disk yet.
func join(p: Dictionary, id: String, late: Dictionary) -> void:
	for r in s.store.db.query("SELECT chest, at, slots FROM loot WHERE player=?", [id]):
		var sl = str_to_var(r.slots)
		if not sl is Array: sl = []
		sl.resize(SLOTS)
		p.loot[r.chest] = {"at": int(r.at), "slots": sl}
	for key in late.get("loot_new", {}).merged(late.get("loot_going", {})):
		p.loot[key] = late.loot[key]
		p.loot_new[key] = true

## Part of the save that also holds the player's bag, so a sudden stop can neither double nor lose anything.
## What was written is only forgotten in saved(), after the whole save succeeded.
func save(p: Dictionary) -> void:
	p.loot_going = p.loot_new
	p.loot_new = {}
	for key in p.loot_going:
		var c: Dictionary = p.loot[key]
		s.store.write("INSERT INTO loot VALUES(?,?,?,?) ON CONFLICT(player,chest) DO UPDATE SET slots=excluded.slots", [p.id, key, c.at, var_to_str(c.slots) if c.slots.any(func(q): return q != null) else "[]"])
func saved(p: Dictionary) -> void: p.loot_going = {}
func failed(p: Dictionary) -> void:
	p.loot_new.merge(p.loot_going)
	p.loot_going = {}

func reset(p: Dictionary) -> int:
	var n: int = p.loot.size()
	if s.has_method("settle_save"): s.settle_save()
	s.store.db.query("DELETE FROM loot WHERE player=?", [p.id])
	p.loot.clear()
	p.loot_new.clear()
	p.loot_going = {}
	if p.box.begins_with(PRE): s.look_into(p, "")
	s.send(p, "loot_reset", null)
	return n
