class_name Guide
extends RefCounted
## What one can do on Meridian Station, where, and the way there on foot or through a transit gate. Nothing here draws.
## The list is data/guide.json, the free ground is data/station_ways.map (tools/station/ways.py): a byte for each block of
## each floor in LEVELS, 0 closed, 1 tight, 2 enough room, 3 plenty.

const LEVELS := [67, 90, 108, 150] ## hangar, black market, main floor, atrium
const SIDE := 512
const FAR := 110.0 ## walks longer than this lead through a transit gate, when that is shorter
static var _data := {}
static var _ways := PackedByteArray()
static var _grids := {} ## level -> AStarGrid2D
static var _lock := Mutex.new() ## the ways are looked for on another thread

static func data() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/guide.json"))
		for id in _data.places:
			var q: Dictionary = _data.places[id]
			q.id = id
			if q.has("xyz"): q.pos = q.xyz
			elif q.has("at"): q.pos = polar(q.at[0], q.at[1], q.at[2])
	return _data
static func find(id: String) -> Dictionary: return data().places.get(id, {})
static func polar(deg: float, r: float, y: float) -> Array: return [256.0 + sin(deg_to_rad(deg)) * r, y, 256.0 - cos(deg_to_rad(deg)) * r]

## The part of the station somebody is in, as its signs say it.
static func district(pos: Array) -> String:
	var x: float = pos[0] - 256.0
	var z: float = pos[2] - 256.0
	var r := Vector2(x, z).length()
	if on_stair(pos) or level(pos) == 1: return "Black market"
	if pos[1] < 84.0: return Station.place("hangar").name
	if pos[1] > 138.0 and r < 60.0: return Station.place("atrium").name
	var deg := fposmod(rad_to_deg(atan2(x, -z)), 360.0)
	if r > 183.0 and absf(fposmod(deg, 30.0) - 15.0) < 13.0: return "Dock " + "ABCDEFGHIJKL"[int(deg / 30.0)]
	if r < 62.0: return Station.place("concourse").name
	if r < 152.0: return "Meridian Station"
	for q in [[14.0, "deck"], [80.0, "market"], [100.0, "commons"], [170.0, "homes"], [190.0, "transit"], [280.0, "workshops"], [346.0, "promenade"]]: if deg < q[0]: return Station.place(q[1]).name
	return Station.place("deck").name

# ------------------------------------------------------------------ the ground
static func ways() -> PackedByteArray:
	if _ways.is_empty(): _ways = Station.unpack("station_ways.map")
	return _ways
static func room(l: int, x: int, z: int) -> int: return ways()[(l * SIDE + z) * SIDE + x] if x >= 0 and z >= 0 and x < SIDE and z < SIDE else 0

static func on_stair(pos: Array) -> bool:
	var h: Array = Station.data().black.hall
	return pos[0] > h[0] and pos[0] < 396.0 and pos[2] > h[2] and pos[2] < h[2] + 3.0 and pos[1] > 89.0 and pos[1] < 107.9
static func level(pos: Array) -> int:
	if on_stair(pos): return 1
	for i in range(LEVELS.size() - 1, 0, -1): if pos[1] > LEVELS[i] - 3.0: return i
	return 0
static func height(l: int, x: float, z: float) -> float:
	var h: Array = Station.data().black.hall
	if l == 1 and z < h[2] + 3.0: return clampf(108.0 - (396.0 - x), LEVELS[1], 108.0)
	return LEVELS[l]

static func _grid(l: int) -> AStarGrid2D:
	if _grids.has(l): return _grids[l]
	var g := AStarGrid2D.new()
	g.region = Rect2i(0, 0, SIDE, SIDE)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	g.fill_solid_region(g.region)
	var w := ways()
	var at := l * SIDE * SIDE
	for i in SIDE * SIDE:
		var k := w[at + i]
		if k == 0: continue
		var v := Vector2i(i % SIDE, i / SIDE)
		g.set_point_solid(v, false)
		if k < 3: g.set_point_weight_scale(v, 5.0 if k == 1 else 1.8)
	_grids[l] = g
	return g

## Everything that takes a moment the first time, so nobody waits for it later. On another thread.
static func warm() -> void:
	_lock.lock()
	for l in LEVELS.size(): _grid(l)
	_lock.unlock()

## The closest block one can stand on, up to six blocks away.
static func ground(l: int, x: float, z: float) -> Vector2i:
	var best := Vector2i(-1, -1)
	var near := INF
	for j in range(-6, 7):
		for i in range(-6, 7):
			var v := Vector2i(int(x) + i, int(z) + j)
			var k := room(l, v.x, v.y)
			if k == 0: continue
			var d := Vector2(v.x + 0.5 - x, v.y + 0.5 - z).length() + (2.0 if k == 1 else 0.0)
			if d < near:
				near = d
				best = v
	return best

static func _leg(l: int, from: Vector2, to: Vector2) -> PackedVector3Array:
	var out := PackedVector3Array()
	var a := ground(l, from.x, from.y)
	var b := ground(l, to.x, to.y)
	if a.x < 0 or b.x < 0: return out
	var ids := _grid(l).get_id_path(a, b)
	if ids.is_empty(): return out
	var corners: Array[Vector2i] = [ids[0]] # only the corners stay, so nobody is led in zigzag
	var i := 0
	while i < ids.size() - 1:
		var k := mini(i + 48, ids.size() - 1)
		while k > i + 1 and not _open(l, ids[i], ids[k]): k = i + (k - i) * 3 / 4
		corners.append(ids[k])
		i = k
	var flat := PackedVector2Array()
	for k in corners.size() - 1:
		var p := Vector2(corners[k]) + Vector2(0.5, 0.5)
		var q := Vector2(corners[k + 1]) + Vector2(0.5, 0.5)
		var n := maxi(1, ceili(p.distance_to(q)))
		for m in n: flat.append(p.lerp(q, float(m) / n))
	flat.append(Vector2(corners[-1]) + Vector2(0.5, 0.5))
	for k in flat.size(): # round corners
		var s := Vector2.ZERO
		var reach := mini(3, mini(k, flat.size() - 1 - k))
		for m in range(-reach, reach + 1): s += flat[k + m]
		s /= reach * 2 + 1
		out.append(Vector3(s.x, height(l, s.x, s.y), s.y))
	return out

static func _open(l: int, a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y)) * 2
	var least := mini(2, mini(room(l, a.x, a.y), room(l, b.x, b.y)))
	for i in n + 1:
		var p := (Vector2(a) + Vector2(0.5, 0.5)).lerp(Vector2(b) + Vector2(0.5, 0.5), float(i) / maxi(1, n))
		if room(l, int(p.x), int(p.y)) < least: return false
	return true

## The way on foot, a point for each block: [] when only a gate leads there.
static func walk(from: Array, to: Array) -> PackedVector3Array:
	var a := level(from)
	var b := level(to)
	var p := Vector2(from[0], from[2])
	var q := Vector2(to[0], to[2])
	if a == b: return _leg(a, p, q)
	if not (a in [1, 2] and b in [1, 2]): return PackedVector3Array()
	var top: Array = Station.data().black.way_in
	var first := _leg(a, p, Vector2(top[0], top[2]) if a == 2 else Vector2(395.5, top[2]))
	var then := _leg(b, Vector2(top[0], top[2]) if b == 2 else Vector2(395.5, top[2]), q)
	if first.is_empty() or then.is_empty(): return PackedVector3Array()
	first.append_array(then)
	return first

static func far(way: PackedVector3Array) -> float:
	var d := 0.0
	for i in range(1, way.size()): d += way[i].distance_to(way[i - 1])
	return d

## The stop of the transit gates that is closest to a place.
static func stop(to: Array) -> String:
	var l := level(to)
	var at := Vector2(to[0], to[2])
	if l == 1:
		l = 2
		at = Vector2(Station.data().black.way_in[0], Station.data().black.way_in[2])
	var best := ""
	var near := INF
	for id in Station.data().places:
		var p: Array = Station.place(id).pos
		var d := at.distance_to(Vector2(p[0], p[2]))
		if level(p) == l and d < near:
			near = d
			best = id
	return best

static func gate(from: Array) -> Dictionary:
	var l := level(from)
	if l == 1: l = 2
	var best := {}
	var near := INF
	for g in Station.data().gates:
		var d := Vector2(g.pos[0] - from[0], g.pos[2] - from[2]).length()
		if level(g.pos) == l and d < near:
			near = d
			best = g
	return best

## How to get there: {"way": points, "via": the stop to choose at the gate the way leads to, "" when it leads all the way}.
static func plan(from: Array, to: Array) -> Dictionary:
	_lock.lock()
	var way := walk(from, to)
	var out := {"way": way, "via": ""}
	if way.is_empty() or far(way) > FAR:
		var via := stop(to)
		var g := gate(from)
		if via != "" and not g.is_empty() and g.place != via:
			var first := walk(from, g.pos)
			var then := walk(Station.place(via).pos, to)
			if not first.is_empty() and not then.is_empty() and (way.is_empty() or far(first) + far(then) + 25.0 < far(way)): out = {"way": first, "via": via}
	_lock.unlock()
	return out
