extends ClientPart
## Everything small that the world does by itself or answers with: leaves that fall from trees, rings and drops on water, bubbles,
## steps on different ground, flames, drips in caves, foam under waterfalls, lava that pops, gems that twinkle, birds and fish.
## GlobeWorld.spots() finds what is near twice a second, the pools (flecks.gd, bits.gd, flames.gd) draw it. STYLE.md has the rules.

const REACH := [15, 19, 23, 27] ## per graphics level: blocks
const RATE := [0.45, 0.75, 1.0, 1.3] ## per graphics level: how much of everything
const RARE := ["gold", "diamond", "ruby", "sapphire", "emerald", "titanium", "tungsten", "lumite", "helion", "sunstone", "fire_opal", "frostglass"]
const HOT := ["lava_crust", "magma_rock", "ember_vent"]
const NEEDLES := ["spruce", "pine", "redwood", "cypress"]
const HOOFED := ["cow", "sheep", "pig", "deer", "horse", "reindeer", "camel", "giraffe", "goat", "bison", "amber_deer", "lilac_sheep", "shale_boar", "shale_goat", "dune_camel"]
const FOAM := Color("#eaf8ff")
const WATER := Color("#cfeeff")
enum {HARD, SNOW, SAND, MUD, GRASS}
## kinds that GlobeWorld.spots() reports
enum {FIRE = 1, LAVA = 2, GEM = 4, LEAVES = 8, CEILING = 16, FALL = 32, OPEN = 64}

var flames := Flames.new()
var critters := Critters.new()
var kinds := PackedByteArray()
var soil := PackedByteArray()
var near := {} ## kind -> [[block, x, y, z]...]
var seen := [0, 0, 0] ## how many leaves, ceilings and open waters there are around here
var _look := 0.0
var _luck := 0
var _t := {} ## what is due -> seconds left
var _movers := {} ## who is in the water -> {wet, ring, bub}
var _side := {} ## who walks -> which foot was last
var _feet: Array[Vector4] = []
var _was := []
var _gone := 0.0 ## how far the player walked since the last step, seen from their own eyes

func setup() -> void:
	kinds.resize(Data.blocks.size())
	soil.resize(Data.blocks.size())
	for b in Data.blocks:
		var of: String = b.get("of", b.id)
		var pat: String = b.get("pattern", "")
		var k := 0
		if of == "torch" or (of in ["fire_pit", "fireplace"] and "~on" in b.id): k = FIRE
		elif b.id in HOT: k = LAVA
		elif b.shape == "cube" and pat == "leaves": k = LEAVES
		elif pat == "ore" and RARE.any(func(r: String) -> bool: return b.id.ends_with(r + "_ore")): k = GEM
		elif b.shape == "cube" and pat in ["stone", "noise"] and b.solid: k = CEILING
		kinds[b.num] = k
		var s := HARD
		if pat == "snow" or of.begins_with("snow"): s = SNOW
		elif pat == "sand" or of in ["ash", "regolith", "silver_dust", "dark_dust", "titan_dust", "cinder", "gravel"]: s = SAND
		elif of in ["mud", "peat", "silt", "clay", "dirt", "coarse_dirt", "red_clay", "white_clay", "blue_clay", "oruna_soil"] or of.begins_with("farmland"): s = MUD
		elif pat == "grass" or "moss" in of or "litter" in of or "turf" in of: s = GRASS
		soil[b.num] = s
	c.view.add_child(flames)
	c.view.add_child(critters)
	critters.setup(c)
	c.ents.nature = self

func reset() -> void:
	near.clear()
	_movers.clear()
	c.view.indoors.fire = 0.0
	flames.show_at([], [0.0, 0.0, 0.0])

func step(dt: float) -> void:
	var v: View = c.view
	critters.visible = v.body >= 0
	if v.body < 0:
		flames.visible = false
		return
	critters.step(dt, v.flecks.on)
	_look -= dt
	if _look <= 0.0:
		_look = 0.55
		_search()
	flames.follow(v)
	_grass(dt)
	_water(dt)
	_own(dt)
	_fire()
	if v.flecks.on: _around(dt)

## True about so many times a second.
func due(what: String, per_second: float, dt := -1.0) -> bool:
	if per_second <= 0.0: return false
	var left: float = _t.get(what, 0.0) - (get_process_delta_time() if dt < 0.0 else dt)
	_t[what] = left if left > 0.0 else randf_range(0.6, 1.4) / per_second
	return left <= 0.0

func _search() -> void:
	var v: View = c.view
	var l: Vector3 = v.cam.position
	_luck += 1
	near.clear()
	var raw: PackedInt32Array = v.here().spots(v.ox + floori(l.x), floori(l.y), v.oz + floori(l.z), REACH[Quality.level], 24, kinds, _luck)
	seen = [raw[1], raw[2], raw[3]]
	for i in range(5, raw.size(), 5):
		if not near.has(raw[i]): near[raw[i]] = []
		near[raw[i]].append([raw[i + 1], raw[i + 2], raw[i + 3], raw[i + 4]])
	var list := []
	var warm := 0.0
	for q in near.get(FIRE, []):
		var of: String = Data.base(q[0])
		warm = maxf(warm, (0.3 if of == "torch" else 1.0) * (1.0 - l.distance_to(_at(q)) / 9.0))
		if of == "torch": list.append([[q[1] + 0.5, q[2] + 0.56, q[3] + 0.5], 0.5, 0.7, 0.35, 0.8])
		elif of == "fire_pit": list.append([[q[1] + 0.5, q[2] + 0.17, q[3] + 0.5], 1.05, 4.0, 1.6, 0.85])
		else:
			var back := Basis(Vector3.UP, Data.blocks[q[0]].turn * PI * 0.5) * Vector3(0, 0, -0.05)
			list.append([[q[1] + 0.5 + back.x, q[2] + 0.24, q[3] + 0.5 + back.z], 0.5, 1.5, 0.0, 1.05])
	v.indoors.fire = warm
	flames.show_at(list, [float(v.ox + floori(l.x)), 0.0, float(v.oz + floori(l.z))])

func _at(q: Array, o := Vector3(0.5, 0.5, 0.5)) -> Vector3: return c.view.loc([q[1] + o.x, q[2] + o.y, q[3] + o.z])
func _some(kind: int) -> Array:
	var l: Array = near.get(kind, [])
	return l[randi() % l.size()] if not l.is_empty() else []
## The one of a few that is best to see: close by and in front.
func _best(kind: int) -> Array:
	var best := []
	var least := INF
	var ahead: Vector3 = -c.view.cam.basis.z
	for i in 5:
		var q := _some(kind)
		if q.is_empty(): return q
		var d: Vector3 = _at(q) - c.view.cam.position
		var far := maxf(d.length(), 5.0) * (1.6 - d.normalized().dot(ahead))
		if far < least:
			least = far
			best = q
	return best

## The ground or the water under a place: [height, is it water]. Empty when there is none within reach.
func _below(x: int, y: int, z: int, most := 28) -> Array:
	var w: GlobeWorld = c.view.here()
	for i in most:
		var id := w.get_block(x, y - i, z)
		if id <= 0: continue
		if Data.watery(id): return [y - i + 0.9, true]
		if Data.blocks[id].solid: return [y - i + 1.0, false]
	return []

# ------------------------------------------------------------------ trees
func _leaf(id: int, from: Vector3, low: float, up := 0.0, wet := false) -> void:
	var f: Flecks = c.view.flecks
	var needles: bool = NEEDLES.any(func(n: String) -> bool: return Data.blocks[id].id.begins_with(n))
	var col := Data.color_of(id)
	col = col.lightened(randf_range(0.12, 0.32)) if randf() < 0.65 else col.lerp(Color("#e8c84a"), 0.4) # a little lighter than the tree, or nobody sees it fall
	var fall := maxf(from.y - low, 0.0) / 0.95
	f.add(Flecks.LEAF, from, col, maxf(f.light(from), 0.5 * c.view.day), 0.2 if needles else randf_range(0.3, 0.42), low, Vector3(randf_range(-1, 1) * up, up, randf_range(-1, 1) * up), randf() * TAU, fall + randf_range(1.5, 3.0))
	if wet: f.add(Flecks.RING, Vector3(from.x, low, from.z), FOAM, 0.8 * f.light(from), 0.5, low, Vector3.ZERO, 0.0, 0.0, fall)

## So many leaves come loose near a place: a trunk is hit, a tree falls.
func shed(at: Vector3, n: int, far := 6.0, up := 0.0) -> void:
	var list: Array = near.get(LEAVES, []).filter(func(q: Array) -> bool: return Vector2(_at(q).x - at.x, _at(q).z - at.z).length() < far and _at(q).y > at.y - 2.0)
	if list.is_empty(): return
	for i in n:
		var q: Array = list[randi() % list.size()]
		var low := _below(q[1], q[2] - 1, q[3])
		if not low.is_empty(): _leaf(q[0], _at(q, Vector3(randf(), -0.05, randf())), low[0], up, low[1])

## A block broke: leaves fly off, and nothing keeps a footprint that has lost its ground.
func broke(x: int, y: int, z: int, id: int) -> void:
	c.view.flecks.gone(Vector3i(x, y, z))
	if id <= 0 or c.view.body < 0: return
	var at: Vector3 = c.view.loc([x + 0.5, y + 0.5, z + 0.5])
	if kinds[id] == LEAVES:
		var low := _below(x, y - 1, z)
		if not low.is_empty(): for i in 4: _leaf(id, at + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * 0.8, low[0], 1.2, low[1])
	elif kinds[id] == GEM: twinkle(at, Color(Data.blocks[id].ore_color), 6, 0.55)

# ------------------------------------------------------------------ water
## The surface of the water somebody is in, or -1.
func _surface(at: Vector3) -> float:
	var v: View = c.view
	var w := v.here()
	var x := v.ox + floori(at.x)
	var z := v.oz + floori(at.z)
	var y := floori(at.y + 0.15)
	if not Data.watery(w.get_block(x, y, z)): return -1.0
	for i in 40: if not Data.watery(w.get_block(x, y + i + 1, z)): return y + i + 0.9 if w.get_block(x, y + i + 1, z) == 0 else 999.0
	return 999.0

func ring(at: Vector3, top: float, size: float, wait := 0.0) -> void:
	var f: Flecks = c.view.flecks
	f.add(Flecks.RING, Vector3(at.x, top, at.z), FOAM, maxf(f.light(at + Vector3.UP), 0.3), size, top, Vector3.ZERO, 0.0, 0.7 + size * 0.22, wait)
func drops(at: Vector3, top: float, n: int, speed: Vector3, wait := 0.0) -> void:
	var f: Flecks = c.view.flecks
	var b := maxf(f.light(at + Vector3.UP), 0.3)
	for i in n: f.add(Flecks.SPARK, Vector3(at.x, top, at.z) + Vector3(randf() - 0.5, 0.1, randf() - 0.5) * 0.5, WATER if i % 2 else FOAM, b, randf_range(0.07, 0.13), 9.0, speed + Vector3(randf_range(-1, 1), randf_range(2.2, 3.6), randf_range(-1, 1)), randf(), 0.65, wait)
func bubbles(at: Vector3, top: float, n: int, out := 0.12, speed := Vector3.ZERO) -> void:
	var f: Flecks = c.view.flecks
	var b := maxf(f.light(at), 0.45)
	for i in n:
		var from := at + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * out
		f.add(Flecks.BUBBLE, from, WATER, b, randf_range(0.07, 0.17), minf(top, from.y + 6.0), speed, randf() * TAU, minf(4.0, (minf(top, from.y + 6.0) - from.y) / 0.9 + 0.2), i * 0.07)
## Something falls in.
func plunge(at: Vector3, size: float) -> void:
	var top := _surface(at)
	if top < 0.0 or top > 900.0: return
	ring(at, top, size * 1.6)
	ring(at, top, size * 2.6, 0.16)
	drops(at, top, clampi(int(size * 6), 3, 12), Vector3.ZERO)
	bubbles(Vector3(at.x, top - 0.3, at.z), top, clampi(int(size * 4), 2, 8), size * 0.3)

func _water(dt: float) -> void:
	var p: Player = c.player
	var eye: Vector3 = c.view.cam.position
	if p.veh == "" and p.pos_ok: _mover("me", p.l, p.vel, Game.HEIGHT, 0.6, dt, true)
	else: _movers.erase("me")
	for id in c.ents.people:
		var q: Dictionary = c.ents.people[id]
		if q.node.visible and q.node.position.distance_squared_to(eye) < 900.0: _mover(id, q.node.position, q.v, 1.8, 0.6, dt, true)
	for id in c.ents.beasts:
		var a: Dictionary = c.ents.beasts[id]
		if not a.node.visible or a.node.position.distance_squared_to(eye) > 500.0: continue
		var size: Array = Data.animals[a.kind].size
		_mover(id, a.node.position, Vector3(-sin(a.yaw), 0, -cos(a.yaw)) * a.sp + Vector3(0, a.get("climb", 0.0), 0), float(size[1]), float(size[0]), dt, false)

func _mover(who: Variant, at: Vector3, speed: Vector3, tall: float, wide: float, dt: float, person: bool) -> void:
	var m: Dictionary = _movers.get(who, {})
	if m.is_empty():
		m = {"look": randf() * 0.1, "top": -1.0, "ring": 0.0, "air": randf() * 2.0, "trail": 0.0, "head": false, "new": true}
		_movers[who] = m
	m.look -= dt
	if m.look <= 0.0:
		m.look = 0.08
		var top := _surface(at)
		if top >= 0.0 and m.top < 0.0 and not m.new and speed.y < -1.0 and top < 900.0:
			ring(at, top, wide * 3.0)
			ring(at, top, wide * 5.0, 0.18)
			if not who is String: drops(at, top, 7, Vector3.ZERO)
		m.top = top
		m.new = false
	if m.top < 0.0:
		m.head = false
		return
	var flat := Vector2(speed.x, speed.z).length()
	var head: bool = at.y + tall < m.top + 0.1
	if head and not m.head and person: bubbles(at + Vector3(0, tall * 0.6, 0) - Vector3(speed.x, 0, speed.z).limit_length(1.0) * 0.2, m.top, 7 + int(clampf(-speed.y, 0.0, 9.0)), 0.5)
	m.head = head
	if not head: # at the surface: rings behind them, drops when they hurry
		m.ring -= dt * (1.0 + flat * 0.9)
		if m.ring <= 0.0:
			m.ring = 1.25
			ring(at - Vector3(speed.x, 0, speed.z) * 0.08, m.top, clampf(wide * 1.9 + flat * 0.16, 0.6, 5.0))
			if flat > 2.0: drops(at + Vector3(speed.x, 0, speed.z).normalized() * 0.35, m.top, 2 if flat < 4.0 else 4, Vector3(speed.x, 0, speed.z) * 0.6)
		return
	m.air -= dt
	if m.air <= 0.0:
		m.air = randf_range(1.6, 2.6) if person else randf_range(3.0, 7.0)
		var front := Vector3(speed.x, 0, speed.z).normalized() * wide * 0.7
		if who is String: front = Basis(Vector3.UP, c.player.yaw) * Vector3(0.12, 0, -0.55)
		bubbles(at + Vector3(0, tall * 0.8 - (0.25 if who is String else 0.0), 0) + front, m.top, randi_range(2, 4) if person else 2, 0.08, speed * 0.5)
	if person and speed.length() > 3.0:
		m.trail -= dt
		if m.trail <= 0.0:
			m.trail = 0.13
			bubbles(at + Vector3(randf_range(-0.4, 0.4), tall * 0.45, randf_range(-0.4, 0.4)) - speed.limit_length(1.0) * 0.6, m.top, 1, 0.15)

# ------------------------------------------------------------------ steps
## A foot comes down. p: where in blocks, at: the same place in the view, yaw: where they look, hard: 0.35 at a walk, 1 and more after a
## fall, size: 1 for a person, form: 0 boot, 1 paw, 2 hoof. True: this ground has its own dust.
func foot(who: Variant, p: Array, at: Vector3, yaw: float, hard: float, size := 1.0, form := 0) -> bool:
	var w: GlobeWorld = c.view.here()
	if w == null: return false
	var cell := Vector3i(floori(p[0]), floori(p[1] - 0.3), floori(p[2]))
	var id := w.get_block(cell.x, cell.y, cell.z)
	if id <= 0 or w.get_block(cell.x, cell.y + 1, cell.z) != 0 and soil[id] != GRASS: return false
	var s := soil[id]
	if s == HARD: return hard < 0.6 # nothing to see at a walk
	var f: Flecks = c.view.flecks
	var col := Color(Data.blocks[id].get("color_top", Data.blocks[id].color))
	var b := f.light(at + Vector3(0, 0.3, 0))
	if s == GRASS:
		for i in 1 + int(hard * 2.5): f.add(Flecks.LEAF, at + Vector3(randf_range(-0.2, 0.2), 0.05, randf_range(-0.2, 0.2)), col.lightened(randf() * 0.2), b, 0.1 * sqrt(size), at.y, Vector3(randf_range(-1, 1), randf_range(1.6, 2.6), randf_range(-1, 1)), randf() * TAU, randf_range(0.9, 1.5))
		return hard < 0.6
	if Data.blocks[id].shape == "cube":
		_side[who] = -_side.get(who, 1)
		var on := Vector3(at.x, cell.y + 1.0, at.z) + (Basis(Vector3.UP, yaw) * Vector3(_side[who] * 0.13 * size, 0, 0) if form == 0 else Vector3.ZERO)
		if _side.size() > 200: _side.clear()
		f.step_on(cell, on, yaw, form, col.lerp(Color("#7f9bd4"), 0.4) if s == SNOW else col.darkened(0.2 if s != MUD else 0.3), clampf(0.46 * size, 0.16, 0.8))
	if s == MUD: return hard < 0.6
	var pale := col.lightened(0.45 if s == SAND else 0.0)
	for i in 1 + int(hard * 3.0): f.add(Flecks.PUFF, at + Vector3(randf_range(-0.15, 0.15), 0.08, randf_range(-0.15, 0.15)) * size, pale, b, randf_range(0.12, 0.2) * sqrt(size) * (0.8 + hard * 0.4), 0.0, Vector3(randf_range(-1, 1), randf_range(0.5, 1.2), randf_range(-1, 1)) * (0.6 + hard * 0.5), 0.0, randf_range(0.4, 0.65))
	return true

## The player's own steps while looking through their eyes: their body is not moved then, so it can't tell.
func _own(dt: float) -> void:
	var p: Player = c.player
	var flat := Vector2(p.vel.x, p.vel.z).length()
	if p.veh != "" or p.third > 0 or not p.ground or p.in_water or p.fly or flat < 0.6: return
	_gone += flat * dt
	if _gone < (1.5 if flat > 5.0 else 1.05): return
	_gone = 0.0
	c.ents._kick_up(p.avatar, p.pos(), 0.8 if flat > 5.0 else 0.35)

## Grass and flowers bow away from whoever walks through: the four nearest, and they stand up again a moment later.
func _grass(dt: float) -> void:
	var p: Player = c.player
	var want: Array[Vector4] = []
	if p.veh == "" and not p.fly: want.append(Vector4(p.l.x, p.l.y, p.l.z, 1.0))
	var eye: Vector3 = c.view.cam.position
	for q in c.ents.people.values(): if want.size() < 4 and q.node.visible and q.node.position.distance_squared_to(eye) < 300.0: want.append(Vector4(q.node.position.x, q.node.position.y, q.node.position.z, 1.0))
	for a in c.ents.beasts.values(): if want.size() < 4 and a.node.visible and a.node.position.distance_squared_to(eye) < 200.0: want.append(Vector4(a.node.position.x, a.node.position.y, a.node.position.z, clampf(float(Data.animals[a.kind].size[0]), 0.4, 1.3)))
	var m := Projection(Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO)
	if _feet.size() != want.size(): _feet = want.duplicate()
	for i in want.size():
		if (_feet[i] - want[i]).length_squared() > 9.0: _feet[i] = want[i]
		_feet[i] = _feet[i].lerp(want[i], 1.0 - exp(-13.0 * dt))
		m[i] = _feet[i]
	if want.is_empty() and _was.is_empty(): return
	_was = want
	RenderingServer.global_shader_parameter_set("g_feet", m)

# ------------------------------------------------------------------ fire, caves, falls, lava, gems, rain
func _fire() -> void:
	var f: Flecks = c.view.flecks
	var k: float = RATE[Quality.level]
	for i in mini(flames.spots.size(), 10):
		var s: Array = flames.spots[i]
		var at: Vector3 = c.view.loc(s[0]) + Vector3(randf_range(-0.2, 0.2) * s[1], s[1] * 0.6, randf_range(-0.2, 0.2) * s[1])
		if due("spark%d" % i, s[2] * k): f.add(Flecks.SPARK, at, Color("#ffd35a") if randf() < 0.5 else Color("#ff8a2a"), 1.2, randf_range(0.045, 0.08), -0.5, Vector3(randf_range(-0.4, 0.4), randf_range(0.7, 1.5), randf_range(-0.4, 0.4)), randf() * TAU, randf_range(0.9, 1.6))
		if due("smoke%d" % i, s[3] * k): f.add(Flecks.PUFF, at + Vector3(0, s[1] * 0.35, 0), Color("#6d6872") if randf() < 0.5 else Color("#8c8790"), maxf(f.light(at), 0.35), s[1] * randf_range(0.2, 0.32), 0.25, Vector3(randf_range(-0.1, 0.1), 1.1, randf_range(-0.1, 0.1)), 0.0, 1.9)

func twinkle(at: Vector3, col: Color, n: int, wide: float) -> void:
	for i in n: c.view.flecks.add(Flecks.STAR, at + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * wide, col.lightened(0.45), 1.1, randf_range(0.2, 0.34), 0.0, Vector3(0, 0.3, 0), 0.0, 0.0, i * 0.05)

func _around(dt: float) -> void:
	var v: View = c.view
	var f: Flecks = v.flecks
	var w := v.here()
	var pl: Dictionary = Data.planets[v.body]
	var k: float = RATE[Quality.level]
	if due("leaf", minf(seen[0] * 0.012, 4.5) * k * (0.7 + v.weather.wind), dt):
		var q := _best(LEAVES)
		if not q.is_empty() and (randf() < 0.3 or not NEEDLES.any(func(n: String) -> bool: return Data.blocks[q[0]].id.begins_with(n))):
			var low := _below(q[1], q[2] - 1, q[3])
			if not low.is_empty(): _leaf(q[0], _at(q, Vector3(randf(), -0.05, randf())), low[0], 0.0, low[1])
	if pl.get("liquid") != null and v.cave > 0.3 and due("drip", minf(seen[1] * 0.004, 1.6) * k, dt):
		var q := _best(CEILING)
		if not q.is_empty() and w.natural(q[1], q[2], q[3]):
			var low := _below(q[1], q[2] - 1, q[3], 20)
			if not low.is_empty():
				var at := _at(q, Vector3(randf_range(0.2, 0.8), -0.06, randf_range(0.2, 0.8)))
				var b := maxf(f.light(at), 0.45)
				var hit := 0.9 + sqrt(maxf(at.y - low[0], 0.0) / 7.0)
				f.add(Flecks.DROP, at, WATER, b, 0.075, low[0], Vector3.ZERO, 0.0, hit)
				if low[1]: ring(at, low[0], 1.1, hit)
				var floor_at := Vector3(at.x, low[0] + 0.05, at.z)
				for i in 3: f.add(Flecks.SPARK, floor_at, WATER, b, 0.06, 9.0, Vector3(randf_range(-0.9, 0.9), 1.7, randf_range(-0.9, 0.9)), randf(), 0.4, hit)
	var foot_: Array = near.get(FALL, [])
	if not foot_.is_empty(): for i in 3:
		if not due("foam%d" % i, minf(foot_.size() * 0.45, 9.0) * k, dt): continue
		var q := _some(FALL)
		var at := _at(q, Vector3(randf(), 0.92, randf()))
		var b := f.light(at + Vector3.UP * 0.5)
		if i < 2: f.add(Flecks.PUFF, at, FOAM, b, randf_range(0.28, 0.6), 0.0, Vector3(randf_range(-0.8, 0.8), randf_range(0.4, 1.3), randf_range(-0.8, 0.8)), 0.0, randf_range(0.6, 1.0))
		elif randf() < 0.5: drops(at, at.y, 2, Vector3.ZERO)
		else: ring(at, at.y, randf_range(0.9, 1.7))
		if i == 0 and randf() < 0.35: f.add(Flecks.PUFF, at + Vector3(0, 0.5, 0), FOAM.lerp(Color("#bfe3f5"), 0.4), b, randf_range(0.6, 1.0), 0.5, Vector3(randf_range(-0.4, 0.4), 1.0, randf_range(-0.4, 0.4)), 0.0, 2.2)
	var hot: Array = near.get(LAVA, [])
	if not hot.is_empty() and due("lava", minf(hot.size() * 0.12, 3.5) * k, dt):
		var at := _at(_some(LAVA), Vector3(randf(), 1.02, randf()))
		f.add(Flecks.PUFF, at, Color("#ff7a1e"), 1.1, randf_range(0.3, 0.5), 0.0, Vector3(0, 0.5, 0), 0.0, 0.5)
		for i in randi_range(3, 5): f.add(Flecks.SPARK, at, Color("#ffcf4a") if i % 2 else Color("#ff6a1c"), 1.2, randf_range(0.07, 0.13), 7.0, Vector3(randf_range(-1.2, 1.2), randf_range(2.5, 5.0), randf_range(-1.2, 1.2)), randf(), randf_range(0.8, 1.2), 0.25)
	if due("gem", minf(near.get(GEM, []).size() * 0.35, 1.8), dt):
		var q := _some(GEM)
		for d in [Vector3i.UP, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
			var o := w.get_block(q[1] + d.x, q[2] + d.y, q[3] + d.z)
			if o < 0 or Data.blocks[o].solid: continue
			var r := Vector3(randf_range(-0.36, 0.36), randf_range(-0.36, 0.36), randf_range(-0.36, 0.36))
			twinkle(_at(q) + r * (Vector3.ONE - Vector3(d).abs()) + Vector3(d) * 0.58, Color(Data.blocks[q[0]].ore_color), 1, 0.0)
			break
	if pl.get("liquid") != null and seen[2] > 0:
		if v.weather.rain > 0.12 and due("rain", 14.0 * v.weather.rain * k, dt):
			var q := _some(OPEN)
			if not q.is_empty(): ring(_at(q, Vector3(randf(), 0.9, randf())), q[2] + 0.9, randf_range(0.3, 0.55))
		elif v.weather.rain <= 0.12 and due("calm", 0.22, dt): # a fish under the surface
			var q := _some(OPEN)
			if not q.is_empty(): for i in 2: ring(_at(q), q[2] + 0.9, 0.9 + i * 0.9, i * 0.25)
