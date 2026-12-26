extends ServerPart
## Farming and gathering: hoes, farmland, growing plants, picking fruit, buckets, shears, trees that fall whole and
## leaves that fade. Rules both sides share are in farm.gd.

const FADE := 13.0 ## seconds until the last leaf of a felled tree is gone
const REST := 300.0 ## seconds until a sheep has wool again
const LOOK_AT := 250 ## plants looked at in each step

var crops := {} ## "body:x:y:z" -> {"at": unix time when it changes, "by": who planted it}
var trees := {} ## "body:cx:cz" -> {"list": blocks of this column that grew from saplings}
var fades := {} ## number -> {"b", "list": x, y, z of leaves still there, "log", "at": the trunk, "by"}
var next_fade := 1
var waiting := [] ## [key, dictionary] of trees whose world isn't there yet
var queue := [] ## plants still to look at in this round
var soak := [] ## [time, body, x, y, z]: water changed here, look at the fields around it
var last := [] ## [body, x, y, z, was it nature?] of the block that changed last
var planter := "" ## who is placing something right now
var seeds := {} ## block that stays after picking -> the item that plants it

func start() -> void:
	crops = s.store.things("crop")
	fades = s.store.things("fade")
	for k in fades: next_fade = maxi(next_fade, int(k) + 1)
	trees = s.store.things("tree")
	for k in trees: waiting.append(k)
	for i in Data.items.values(): if i.has("places"): seeds[i.places] = i.id

func kinds() -> Dictionary: return {"crop": crops, "tree": trees, "fade": fades}
func acts() -> Dictionary: return {"farm_pour": 3}

func _clock() -> float: return Time.get_ticks_msec() / 1000.0
func key(b: int, x: int, y: int, z: int) -> String: return "%d:%d:%d:%d" % [b, posmod(x, Data.planets[b].width), y, z]

func step(_dt: float) -> void:
	if not waiting.is_empty(): _wake_trees()
	for id in fades.keys(): _fade(id)
	_grow_some()
	while not soak.is_empty() and soak[0][0] <= _clock(): _soak(soak.pop_front())

func slow(_dt: float) -> void:
	for b in s.worlds.size():
		if s.worlds[b] == null: continue
		var l: PackedInt32Array = s.worlds[b].take_grown()
		for i in range(0, l.size(), 2):
			var k := "%d:%d:%d" % [b, l[i], l[i + 1]]
			var list: PackedInt32Array = s.worlds[b].get_grown(l[i], l[i + 1])
			if list.is_empty(): trees.erase(k)
			else: trees[k] = {"list": list}
			s.mark("tree", k)
	for b in s.beasts: for a in s.beasts[b].values(): if a.get("shorn", 0.0) > 0 and a.shorn < Time.get_unix_time_from_system():
		a.shorn = 0.0
		a.look = int(a.look) & ~Farm.SHORN

func _wake_trees() -> void:
	waiting = waiting.filter(func(k):
		var a: PackedStringArray = k.split(":")
		if int(a[0]) >= s.worlds.size() or s.worlds[int(a[0])] == null: return true
		s.worlds[int(a[0])].set_grown(int(a[1]), int(a[2]), trees[k].list)
		return false)

# ------------------------------------------------------------------ plants
func changed(b: int, x: int, y: int, z: int, id: int) -> void:
	last = [b, x, y, z, s.world(b).was_natural()]
	var k := key(b, x, y, z)
	var bl: Dictionary = Data.blocks[id]
	if Farm.grows(bl):
		crops[k] = {"at": Time.get_unix_time_from_system() + _takes(b, x, y, z, bl), "by": planter}
		s.mark("crop", k)
	elif crops.erase(k): s.mark("crop", k)

## Seconds until this plant changes.
func _takes(b: int, x: int, y: int, z: int, bl: Dictionary) -> float:
	var dry: bool = bl.get("bed", false) and Data.blocks[maxi(0, s.world(b).get_block(x, y - 1, z))].id == "farmland"
	return float(bl.grow_minutes) * 60.0 * randf_range(0.85, 1.15) * (1.35 if Data.planets[b].id == "oruna" else 1.0) * (Farm.DRY if dry else 1.0)

## Goes round all plants, a few at a time.
func _grow_some() -> void:
	if queue.is_empty(): queue = crops.keys()
	var now := Time.get_unix_time_from_system()
	for i in mini(LOOK_AT, queue.size()):
		var k: String = queue.pop_back()
		if crops.has(k) and crops[k].at <= now: _ripen(k, now)

func _ripen(k: String, now: float) -> void:
	var a := k.split(":")
	var b := int(a[0]); var x := int(a[1]); var y := int(a[2]); var z := int(a[3])
	var w: GlobeWorld = s.worlds[b]
	if w == null or not w.is_loaded(x, z): return
	var bl: Dictionary = Data.blocks[maxi(0, w.get_block(x, y, z))]
	var c: Dictionary = crops[k]
	if bl.has("tree"):
		var wait := _tree(b, x, y, z, bl.tree, c)
		if wait > 0 and crops.has(k): c.at = now + wait
		return
	if not bl.has("grows_to"):
		crops.erase(k)
		s.mark("crop", k)
		return
	_water(b, x, y - 1, z)
	planter = c.get("by", "")
	s.set_block(b, x, y, z, Data.bid(bl.grows_to))
	planter = ""
	if crops.has(k): crops[k].at -= now - c.at # nobody was here for a while: it went on growing

## Farmland is dark near water and pale without.
func _water(b: int, x: int, y: int, z: int) -> void:
	var w: GlobeWorld = s.world(b)
	var g := w.get_block(x, y, z)
	if g <= 0 or not Farm.is_field(Data.blocks[g]): return
	var to := Data.bid("farmland_wet" if Farm.wet(w, x, y, z) else "farmland")
	if to != g: s.set_block(b, x, y, z, to)

func _soak(q: Array) -> void:
	var w: GlobeWorld = s.world(q[1])
	var f := [Data.bid("farmland"), Data.bid("farmland_wet")]
	for y in range(q[3] - 3, q[3] + 2): for z in range(q[4] - 11, q[4] + 12): for x in range(q[2] - 11, q[2] + 12):
		if w.get_block(x, y, z) in f: _water(q[1], x, y, z)

func placed(p: Dictionary, x: int, y: int, z: int, id: int) -> void:
	if not Farm.grows(Data.blocks[id]): return
	var k := key(p.b, x, y, z)
	if crops.has(k): crops[k].by = p.id
	_water(p.b, x, y - 1, z)

# ------------------------------------------------------------------ hoe, shears, bucket
func apply(p: Dictionary, x: int, y: int, z: int, id: int, item: Dictionary) -> bool:
	var bl: Dictionary = Data.blocks[id]
	var w: GlobeWorld = s.world(p.b)
	if item.get("tool") == "hoe":
		var over: Dictionary = Data.blocks[maxi(0, w.get_block(x, y + 1, z))]
		if not Farm.is_soil(bl) or not (over.shape == "air" or over.shape == "cross") or not s.can_build(p, p.b, x, z): return false
		if over.shape == "cross": _pull(p, x, y + 1, z)
		s.set_block(p.b, x, y, z, Data.bid("farmland_wet" if Farm.wet(w, x, y, z) else "farmland"))
		s.wear(p)
		return true
	if item.id == "bucket":
		if bl.shape != "liquid" or bl.has("level"): return false
		if s.can_build(p, p.b, x, z, true): # on protected land the water stays where it is
			s.set_block(p.b, x, y, z, 0)
			soak.append([_clock() + 8.0, p.b, x, y, z])
		_swap(p, "water_bucket")
		return true
	return false

func _pull(p: Dictionary, x: int, y: int, z: int) -> void: # a plant that is in the way
	var id: int = s.world(p.b).get_block(x, y, z)
	s.set_block(p.b, x, y, z, Data.after(id))
	if p.mode != "creative": for d in s.loot_of(p, id, {}): s.give(p, d[0], d[1])

func _swap(p: Dictionary, to: String) -> void:
	if p.mode == "creative": return
	Game.take_slot(p.inv, p.slot, 1)
	if p.inv[p.slot] == null: p.inv[p.slot] = [to, 1, 0]
	else: s.give(p, to, 1)
	p.inv_dirty = true

func act(p: Dictionary, _kind: String, a: Array) -> void: # pour out a bucket
	var x := int(a[0]); var y := int(a[1]); var z := int(a[2])
	if _pour(p, x, y, z): return
	if p.b < 0: return
	s.undo(p, x, y, z) # their game shows it already
	s.send(p, "farm_dry")

func _pour(p: Dictionary, x: int, y: int, z: int) -> bool:
	if p.b < 0 or p.veh != "" or p.inv[p.slot] == null or p.inv[p.slot][0] != "water_bucket" or y < 1 or y > 254 or not (s.reach_ok(p, x, y, z) or _below(p, x, y, z)): return false
	var old: int = s.near_world(p, x, y, z).get_block(x, y, z)
	if old < 0 or Data.fills(old) or not s.can_build(p, p.b, x, z): return false
	for i in [-8, 0, 8]: for j in [-8, 0, 8]: if not s.can_build(p, p.b, x + i, z + j, true):
		s.tell(p, "The water would run onto land that isn't yours.", "#ffd27a")
		return false
	if Data.blocks[old].shape == "cross": _pull(p, x, y, z)
	s.set_block(p.b, x, y, z, Data.bid("water"))
	soak.append([_clock() + 4.0, p.b, x, y, z])
	_swap(p, "bucket")
	return true

## Somebody who falls is further down by now than their last message said.
func _below(p: Dictionary, x: int, y: int, z: int) -> bool:
	return y < p.pos[1] and p.pos[1] - y < 16.0 and absf(Space.wrap_dx(Data.planets[p.b], x + 0.5 - p.pos[0])) < 3.0 and absf(z + 0.5 - p.pos[2]) < 3.0

func apply_animal(p: Dictionary, an: Dictionary, item: Dictionary) -> bool:
	if item.get("tool") != "shears": return false
	var wool := ""
	for d in Data.animals[an.kind].drops: if d.item.ends_with("wool"): wool = d.item
	if wool == "": return false
	if an.get("shorn", 0.0) > 0:
		s.tell(p, "Its wool is still growing back.", "#ffd27a")
		return true
	an.shorn = Time.get_unix_time_from_system() + REST
	an.look = int(an.get("look", 0)) | Farm.SHORN
	s.give(p, wool, randi_range(1, 3))
	s.wear(p)
	_near(p.b, an.x, an.z, "snip", [an.x, an.y + 0.7, an.z, Data.item(wool).color])
	return true

func drops(_p: Dictionary, id: int, held: Dictionary, list: Array) -> Array:
	if held.get("tool") != "shears": return list
	var bl: Dictionary = Data.blocks[id]
	if Farm.is_leaf(bl) or (bl.shape == "cross" and bl.get("pattern") == "leaves" and not Farm.grows(bl) and not bl.has("again")): return [[Data.base(id), 1]]
	return list

# ------------------------------------------------------------------ picking fruit and ripe crops
func use(p: Dictionary, x: int, y: int, z: int, id: int) -> bool:
	var bl: Dictionary = Data.blocks[id]
	if bl.get("use") != "pick": return false
	if not s.nations.may_build(p, p.b, x, z) and p.role != "admin":
		s.tell(p, "This belongs to %s." % s.nations.owner_name(p.b, x, z), "#ffd27a")
		return true
	var got: Array = s.loot_of(p, id, {})
	for g in got: if g[0] == seeds.get(bl.again): # one goes back into the ground
		g[1] -= 1
		break
	planter = p.id
	s.set_block(p.b, x, y, z, Data.bid(bl.again))
	planter = ""
	for g in got: if g[1] > 0: s.give(p, g[0], g[1])
	return true

# ------------------------------------------------------------------ trees
func _near(b: int, x: float, z: float, kind: String, data: Variant) -> void:
	for q in s.players.values():
		if q.ready and q.b == b and absf(Space.wrap_dx(Data.planets[b], x - q.pos[0])) < 90 and absf(z - q.pos[2]) < 90: s.send(q, kind, data)

## Changes many blocks at once: x, y, z, block, ... Everybody near hears of it in one message.
func _put(b: int, list: PackedInt32Array) -> void:
	var w: GlobeWorld = s.world(b)
	var ch := PackedInt32Array()
	for i in range(0, list.size(), 4):
		if not w.set_block(list[i], list[i + 1], list[i + 2], list[i + 3]): continue
		s.lights.changed(b, list[i], list[i + 2], list[i + 3])
		for q in s.parts: q.changed(b, list[i], list[i + 1], list[i + 2], list[i + 3])
		ch.append_array([posmod(list[i], Data.planets[b].width), list[i + 1], list[i + 2], list[i + 3]])
	s.send_blocks(b, ch)

## These blocks go away, and the small plants that stood on them or hung from them.
func _clear(b: int, xyz: PackedInt32Array) -> void:
	var w: GlobeWorld = s.world(b)
	var out := PackedInt32Array()
	for i in range(0, xyz.size(), 3):
		var x := xyz[i]; var y := xyz[i + 1]; var z := xyz[i + 2]
		out.append_array([x, y, z, 0])
		var up := w.get_block(x, y + 1, z)
		if up > 0 and Data.blocks[up].shape == "cross": out.append_array([x, y + 1, z, Data.after(up)])
		for h in range(y - 1, y - 12, -1):
			var id := w.get_block(x, h, z)
			if id <= 0 or Data.blocks[id].id not in Farm.HANGING or not w.natural(x, h, z): break
			out.append_array([x, h, z, 0])
	_put(b, out)

func broken(p: Dictionary, x: int, y: int, z: int, id: int, held: Dictionary) -> void:
	if not Farm.is_log(Data.blocks[id]) or last.slice(0, 4) != [p.b, x, y, z] or not last[4]: return # only nature's trees
	var w: GlobeWorld = s.world(p.b)
	var all := PackedInt32Array([x, y, z])
	var fall := PackedInt32Array()
	var got := {}
	var free: bool = p.mode == "creative"
	var logs: PackedInt32Array = w.falling_logs(x, y, z, id)
	for i in range(0, logs.size(), 3):
		if not s.may_break(p, logs[i], logs[i + 1], logs[i + 2], id, true): continue
		fall.append_array(logs.slice(i, i + 3))
		if not free: for d in s.loot_of(p, id, held): got[d[0]] = got.get(d[0], 0) + d[1]
	if not fall.is_empty():
		_clear(p.b, fall)
		all.append_array(fall)
		for i in fall.size() / 6: s.wear(p)
		for i in range(0, fall.size(), 3): for q in s.parts: if q != self: q.broken(p, fall[i], fall[i + 1], fall[i + 2], id, held)
		for i in got: s.give(p, i, got[i])
		_near(p.b, x, z, "fell", [x, y, z, id, atan2(Space.wrap_dx(Data.planets[p.b], x + 0.5 - p.pos[0]), z + 0.5 - p.pos[2]), fall])
	var leaves: PackedInt32Array = w.loose_leaves(all, id)
	if leaves.is_empty(): return
	var order := range(leaves.size() / 3)
	order.shuffle()
	var mixed := PackedInt32Array()
	for i in order: mixed.append_array(leaves.slice(i * 3, i * 3 + 3))
	fades[str(next_fade)] = {"b": p.b, "list": mixed, "many": order.size(), "log": Data.blocks[id].id, "at": [x, y, z], "by": "" if free else p.id}
	next_fade += 1

func _fade(id: String) -> void:
	var f: Dictionary = fades[id]
	var w: GlobeWorld = s.world(f.b)
	if not w.is_loaded(f.at[0], f.at[2]): return # goes on when somebody is there
	var log_: int = Data.block_id.get(f.log, 0) if f.log is String else f.log
	var back: bool = w.get_block(f.at[0], f.at[1], f.at[2]) == log_ and w.natural(f.at[0], f.at[1], f.at[2]) # the tree was put back
	var n := maxi(1, int(ceil(f.many * 0.2 / FADE))) * 3
	var now := PackedInt32Array()
	var kinds_ := []
	while not back and now.size() < n and not f.list.is_empty():
		var i: int = f.list.size() - 3
		var leaf := w.get_block(f.list[i], f.list[i + 1], f.list[i + 2])
		if leaf > 0 and Farm.is_leaf(Data.blocks[leaf]) and w.natural(f.list[i], f.list[i + 1], f.list[i + 2]) and not _guarded(w, f.b, f.list[i], f.list[i + 1], f.list[i + 2]):
			now.append_array(f.list.slice(i))
			kinds_.append(leaf)
		f.list.resize(i)
	if not now.is_empty(): _clear(f.b, now)
	var p: Dictionary = s.by_id.get(f.by, {})
	if not p.is_empty() and p.b == f.b: # so a tree at a crash site gets its leaves back too
		for i in kinds_.size(): for q in s.parts: if q != self: q.broken(p, now[i * 3], now[i * 3 + 1], now[i * 3 + 2], kinds_[i], {})
	if not p.is_empty() and p.b == f.b and Vector2(Space.wrap_dx(Data.planets[f.b], p.pos[0] - f.at[0]), p.pos[2] - f.at[2]).length() < 64: for leaf in kinds_: _leaf_loot(p, leaf, log_)
	if back or f.list.is_empty(): fades.erase(id)
	s.mark("fade", id)

## Leaves that belong to a protected place stay. Those of a tree that people planted there fade.
func _guarded(w: GlobeWorld, b: int, x: int, y: int, z: int) -> bool: return not Places.at(b, x, z).is_empty() and not s.nations.claimed(b, x, z) and not Places.may_take(w, x, y, z)

## Leaves that fade drop what they would give by hand. The sapling is always the tree's own.
func _leaf_loot(p: Dictionary, leaf: int, log_: int) -> void:
	for d in Data.blocks[leaf].get("drops", []):
		if randf() > float(d.chance) * 0.4: continue
		s.give(p, "rubber_sapling" if d.item.ends_with("_sapling") and Data.blocks[log_].id == "rubber_log" else d.item, int(d.count))

## A sapling becomes a tree. Returns the seconds to wait when it can't yet.
func _tree(b: int, x: int, y: int, z: int, t: Dictionary, c: Dictionary) -> float:
	var w: GlobeWorld = s.world(b)
	for i in [-9, 9]: for j in [-9, 9]: if not w.is_loaded(x + i, z + j): return 20.0
	if not Farm.roots(Data.blocks[w.get_block(x, y, z)], Data.blocks[maxi(0, w.get_block(x, y - 1, z))]): return 60.0
	var log_ := Data.bid(t.log)
	var land := {} # may it grow into this spot?
	for n in 4:
		var shape: PackedInt32Array = w.tree_shape(Data.TREES[t.kind], log_, Data.bid(t.leaves), randi())
		var out := PackedInt32Array()
		var room := true
		for i in range(0, shape.size(), 4):
			var at := Vector3i(x + shape[i], y + shape[i + 1], z + shape[i + 2])
			var wood := shape[i + 3] == log_
			if at.y > 250: room = false
			var k := Vector2i(at.x, at.z)
			if not land.has(k): land[k] = _may_grow(b, x, z, at.x, at.z)
			var old := w.get_block(at.x, at.y, at.z)
			var free: bool = land[k] and old >= 0 and (old == 0 or (Data.blocks[old].shape == "cross" and (at == Vector3i(x, y, z) or not Farm.grows(Data.blocks[old]))) or (wood and Farm.is_leaf(Data.blocks[old])))
			if free and not Places.at(b, at.x, at.z).is_empty() and not Places.may_put(w, at.x, at.y, at.z, shape[i + 3]): free = false # around what belongs to a protected place
			if free and wood and _somebody(b, at): return 4.0
			if free: out.append_array([at.x, at.y, at.z, shape[i + 3]])
			elif wood: room = false
			if not room: break
		if not room: continue
		_put(b, out)
		var grown := PackedInt32Array()
		for i in range(0, out.size(), 4): grown.append_array(out.slice(i, i + 3))
		w.add_grown(grown)
		return 0.0
	c.tries = int(c.get("tries", 0)) + 1
	return minf(60.0 * c.tries, 600.0)

func _may_grow(b: int, x: int, z: int, tx: int, tz: int) -> bool:
	if Places.near_site(b, tx, tz, 24): return false
	return not s.nations.claimed(b, tx, tz) or (s.nations.claimed(b, x, z) and s.nations.owner_name(b, x, z) == s.nations.owner_name(b, tx, tz))

func _somebody(b: int, at: Vector3i) -> bool:
	for q in s.players.values():
		if q.ready and q.b == b and absf(Space.wrap_dx(Data.planets[b], q.pos[0] - at.x - 0.5)) < 0.9 and absf(q.pos[2] - at.z - 0.5) < 0.9 and q.pos[1] < at.y + 1 and q.pos[1] + 1.8 > at.y: return true
	return false

# ------------------------------------------------------------------ for admins and tests
## Everything planted within r blocks grows one step at once.
func hurry(b: int, x: float, z: float, r: float) -> int:
	var n := 0
	for k in crops.keys():
		var a: PackedStringArray = k.split(":")
		if int(a[0]) != b or Vector2(Space.wrap_dx(Data.planets[b], int(a[1]) - x), int(a[3]) - z).length() > r: continue
		crops[k].at = Time.get_unix_time_from_system()
		_ripen(k, crops[k].at)
		n += 1
	return n
