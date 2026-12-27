class_name StationLife
extends Node3D
## Everything that moves in and around the station: trams, robots, drones, cargo, floating animals, holograms and small craft.
## Only to look at. Each one follows a fixed way that depends on nothing but the clock of the world, so all players see the same.
## Sweepers and carts wait for people who stand near them. Shapes: StationToys. Particles: StationSpecks.
##
## Room for people: whatever flies stays 3.2 blocks above a floor. On the floor there are only the sweepers (radius 168 in the
## ring, 20 in the concourse) and two carts in the hangar, one on each side of the lifts (z = 256 -/+ 12.7).

const RAIL := 164.0 ## radius of the tram line under the ceiling of the ring
const MIDDLE := Vector3(256, 0, 256)
const REACH := [0.6, 0.8, 1.0, 1.2] ## how far things are drawn, per graphics level
const SWEEPS := [[2.0, 20.0], [25.0, 35.0], [40.5, 50.0], [55.0, 65.5], [70.0, 88.0], [94.0, 140.0], [142.0, 189.0], [274.0, 314.0], [316.0, 357.0]] ## compass angles without trees and tables
const FLIGHTS := [[1.0, 20.0], [25.0, 35.0], [40.0, 50.0], [55.0, 65.0], [70.0, 88.0], [92.0, 134.0], [137.0, 178.0], [182.0, 224.0], [226.0, 267.0], [273.0, 314.0], [316.0, 358.0]]

class Mover:
	var kind := ""
	var way: Callable ## seconds -> Transform3D in station coordinates
	var home := Vector3.ZERO ## middle of its way
	var span := 0.0 ## how far it gets from there
	var reach := 80.0 ## drawn up to here
	var size := 1.0 ## for the edge of the picture
	var shy := false ## waits for people
	var luck := 0.0
	var late := 0.0 ## seconds it has waited
	var sat := 0.0 ## seconds spent waiting for the same people
	var met := 0.0 ## 1 while it looks at somebody
	var hop := 99.0 ## seconds since it noticed them
	var light := Vector2(0.3, 0.6)
	var aged := 0.0

signal greeted(at: Vector3) ## a robot noticed somebody, station coordinates
static var people: Array[Vector3] = [] ## feet of everybody near, station coordinates. Whoever draws people here adds to it every frame.

var movers: Array[Mover] = []
var pools := {} ## kind -> [MultiMeshInstance3D, copies shown]
var specks := StationSpecks.new()
var ships: Array = [] ## parked ships near the player: [middle in station coordinates, radius]. Set by StationClient.
var fixers: Array[Mover] = []
var level := -1
var _turn := 0
var _last := -1.0
var _spark := 0.0

func _ready() -> void:
	_fill()
	for m in movers + fixers: if not pools.has(m.kind): pools[m.kind] = _pool(m.kind, (movers + fixers).filter(func(o): return o.kind == m.kind).size())
	for i in 12: # the tram line, a piece for each twelfth of the ring
		var r := _still("rail", Transform3D(Basis(Vector3.UP, -i * TAU / 12.0), MIDDLE), 0.7, 0.0)
		r.visibility_range_end = 190.0 # counted from the station's middle to the piece's own middle
	_still("girder", Transform3D(Basis(), Vector3(256, 84.6, 256)), 0.7, 0.0).visibility_range_end = 110.0
	_icons()
	_lamps()
	add_child(specks)

func _still(kind: String, at: Transform3D, lamp: float, sky: float) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = StationToys.mesh(kind)
	n.transform = at
	var m := StationView._mat("station_mover")
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

func _pool(kind: String, most: int) -> Array:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true # all white. Without them everything is black on OpenGL.
	mm.use_custom_data = true
	mm.mesh = StationToys.mesh(kind)
	mm.instance_count = most
	for i in most: mm.set_instance_color(i, Color.WHITE)
	mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = spirit() if kind in ["whale", "fish"] else _paint()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3.ONE * -2000, Vector3.ONE * 4600) # what is out of the picture is left out one by one below
	add_child(n)
	return [n, 0]

static var _shared: ShaderMaterial
static func _paint() -> ShaderMaterial:
	if _shared == null: _shared = StationView._mat("station_mover")
	return _shared
static var _spirit: ShaderMaterial
## The same movements, drawn as a picture made of light.
static func spirit() -> ShaderMaterial:
	if _spirit == null:
		_spirit = StationView._mat("station_mover")
		var s := Shader.new()
		s.code = _spirit.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define SPIRIT").replace("render_mode ", "render_mode depth_draw_always, ").replace("#include \"", "#include \"res://shaders/")
		_spirit.shader = s
	return _spirit

# ------------------------------------------------------------------ the ways
## Compass angle in degrees, distance from the middle, height.
static func polar(a: float, r: float, y: float) -> Vector3: return Vector3(256.0 + sin(deg_to_rad(a)) * r, y, 256.0 - cos(deg_to_rad(a)) * r)
static func facing(at: Vector3, to: Vector3) -> Transform3D: return Transform3D(Basis.looking_at(to, Vector3.UP), at)

## 0 to 1 with a soft start and a soft stop. e: share of the way spent on each.
static func ease_run(k: float, e: float) -> float:
	k = clampf(k, 0.0, 1.0)
	var v := 1.0 / (1.0 - e)
	if k < e: return v * k * k / (2.0 * e)
	if k > 1.0 - e: return 1.0 - v * (1.0 - k) * (1.0 - k) / (2.0 * e)
	return v * (k - e * 0.5)

## There and back again: x is the share of the way (0 to 1), y how far it has turned around (0: forwards, 1: backwards), z its speed (0 to 1).
static func shuttle_run(t: float, run: float, rest: float) -> Vector3:
	var u := fposmod(t, 2.0 * (run + rest))
	var back := u >= run + rest
	if back: u -= run + rest
	var k := u / run
	var e := minf(0.25, 1.2 / run)
	var x := ease_run(k, e)
	var turned := smoothstep(0.15, 0.85, (u - run) / rest) if u > run else 0.0
	var v := 0.0 if k >= 1.0 else clampf(minf(k, 1.0 - k) / e, 0.0, 1.0)
	return Vector3(1.0 - x if back else x, 1.0 + turned if back else turned, v)

func _arc_way(t: float, a0: float, a1: float, r: float, y: float, speed: float, fly: float, luck: float) -> Transform3D:
	var run := deg_to_rad(a1 - a0) * r / speed
	var s := shuttle_run(t, run, 1.6)
	var a := lerpf(a0, a1, s.x)
	var at := polar(a, r + fly * 0.7 * sin(t * 0.6 + luck * 9.0), y + fly * (0.5 * sin(t * 1.1 + luck * 20.0) + 0.25 * sin(t * 2.7)))
	var b := Basis(Vector3.UP, -deg_to_rad(a + 90.0) - s.y * PI)
	return Transform3D(b * Basis(Vector3.RIGHT, -0.22 * s.z * fly), at)

func _orbit_way(t: float, r: float, y: float, turn: float, sway_r: float, sway_y: float, luck: float, lean := 0.0) -> Transform3D:
	var f := func(q: float) -> Vector3:
		return MIDDLE + Vector3(cos(q * turn + luck * TAU) * (r + sway_r * sin(q * 0.23 + luck * 11.0)), y + sway_y * sin(q * 0.31 + luck * 17.0), sin(q * turn + luck * TAU) * (r + sway_r * sin(q * 0.23 + luck * 11.0)))
	var at: Vector3 = f.call(t)
	var to: Vector3 = f.call(t + 0.1) - at
	if to.length_squared() < 1e-8: to = Vector3.FORWARD
	return facing(at, to) * Transform3D(Basis(Vector3.BACK, -lean * signf(turn)), Vector3.ZERO)

const LEG := 23.8 ## seconds from one stop of the tram to the next, 3.5 of them waiting
func _tram_way(t: float, train: int, car: int) -> Transform3D:
	var u := t / LEG + train / 3.0
	var a := 90.0 * (floorf(u) + ease_run((u - floorf(u)) * LEG / (LEG - 3.5), 0.12)) - rad_to_deg(car * 7.3 / RAIL)
	return Transform3D(Basis(Vector3.UP, -deg_to_rad(a + 90.0)), polar(a, RAIL, 123.0))

func _school_way(t: float, school: int, i: int) -> Transform3D:
	var g := i * 2.399 # spread like the seeds of a sunflower
	var r := 0.55 * sqrt(i)
	var turn := 1.0 if school % 2 else -1.0
	var a := turn * (t * 1.7 + 1.6 * sin(t * 0.35 + school) + r * sin(g) * 0.55) + school * 90.0 + 20.0
	var at := polar(a, 167.0 + 3.0 * sin(t * 0.27 + school * 2.0) + r * cos(g) * 1.1, 118.3 + 1.4 * sin(t * 0.4 + school * 1.3 - r * sin(g) * 0.2) + 0.9 * sin(g * 1.7) * r * 0.5)
	return Transform3D(Basis(Vector3.UP, -deg_to_rad(a + 90.0 * turn)) * Basis(Vector3.RIGHT, 0.18 * cos(t * 0.4 + school * 1.3)) * Basis.from_scale(Vector3.ONE * (1.25 + 0.1 * (i % 5))), at)

func _drift_way(t: float, at: Vector3, luck: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, t * 0.25 + luck * 9.0) * Basis(Vector3.BACK, 0.08 * sin(t * 0.9 + luck * 30.0)), at + Vector3(sin(t * 0.13 + luck * 20.0), 0.45 * sin(t * 0.6 + luck * 40.0), cos(t * 0.11 + luck * 50.0)))

func _far_way(t: float, i: int) -> Transform3D:
	var x := _orbit_way(t, 345.0, 122.0, 0.011, 0.0, 9.0, i / 6.0)
	return Transform3D(x.basis * Basis.from_scale(Vector3.ONE * 2.8), x.origin)

func _line_way(t: float, from: Vector3, to: Vector3, run: float, rest: float, turns: bool, bob: float) -> Transform3D:
	var s := shuttle_run(t, run, rest)
	var b := Basis.looking_at(to - from, Vector3.UP)
	if turns: b = Basis(Vector3.UP, s.y * PI) * b
	return Transform3D(b, from.lerp(to, s.x) + Vector3(0, bob * sin(t * 2.3), 0))

func _jelly_way(t: float, luck: float) -> Transform3D:
	var x := _orbit_way(t, 28.0, 167.0, 0.035, 5.0, 2.6, luck)
	return Transform3D(Basis(Vector3.UP, t * 0.2), x.origin + Vector3(0, 0.35 * sin(t * 2.0 + luck * 37.0), 0))

func _dish_way(t: float, at: Vector3, luck: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 1.4 * sin(t * 0.21 + luck * 6.0) + t * 0.1), at)

func _fix_way(t: float, i: int) -> Transform3D:
	if i / 2 >= ships.size(): return Transform3D(Basis(), Vector3(0, -900, 0))
	var c: Vector3 = ships[i / 2][0]
	var r: float = ships[i / 2][1]
	# stays at one spot for a while, then moves on to the next
	var u := t / 5.0 + i * 0.5
	var a := (floorf(u) + smoothstep(0.7, 1.0, u - floorf(u))) * 1.7 + i * PI
	var at := c + Vector3(cos(a) * r, 2.6 + 0.8 * sin(a * 2.0) + 0.1 * sin(t * 3.0), sin(a) * r)
	return facing(at, Vector3(c.x - at.x, -0.8, c.z - at.z))

func _add(kind: String, way: Callable, home: Vector3, span: float, reach: float, size: float, light: Vector2) -> Mover:
	var m := Mover.new()
	m.kind = kind; m.way = way; m.home = home; m.span = span; m.reach = reach; m.size = size; m.light = light
	m.luck = fposmod(movers.size() * 0.618, 1.0)
	movers.append(m)
	return m

func _fill() -> void:
	for i in 12: for car in 2: _add("tram", _tram_way.bind(i, car), MIDDLE + Vector3(0, 123, 0), 164, 130, 4, Vector2(0, 0.7))
	for i in SWEEPS.size():
		var s: Array = SWEEPS[i]
		var m := _add("cleaner", _arc_way.bind(s[0], s[1], 168.0, 108.0, 2.2, 0.0, 0.0), polar((s[0] + s[1]) * 0.5, 168, 108), deg_to_rad(s[1] - s[0]) * 84, 70, 1.2, Vector2(0, 0.6))
		m.shy = true
	for i in 2: _add("cleaner", _orbit_way.bind(20.0, 108.0, 0.1, 0.0, 0.0, i * 0.5), MIDDLE + Vector3(0, 108, 0), 20, 70, 1.2, Vector2(0, 0.6)).shy = true
	for i in FLIGHTS.size():
		var f: Array = FLIGHTS[i]
		for k in (3 if f[1] - f[0] > 30 else 2):
			var luck := fposmod((i * 3 + k) * 0.37, 1.0)
			_add("courier", _arc_way.bind(f[0], f[1], [166.5, 168.8, 167.7][k], 113.7 + 0.3 * k, 5.5 + 1.3 * k, 1.0, luck), polar((f[0] + f[1]) * 0.5, 167, 113), deg_to_rad(f[1] - f[0]) * 84, 85, 1.2, Vector2(0, 0.55))
	for i in 44: # paper lanterns that drift over the market and the promenade
		var a := (30.0 + i * 1.7 if i < 20 else 278.0 + (i - 20) * 3.3)
		var at := polar(a, 163.5 + 9.0 * fposmod(i * 0.618, 1.0), 116.4 + 3.4 * fposmod(i * 0.381, 1.0))
		_add("lantern", _drift_way.bind(at, fposmod(i * 0.618, 1.0)), at, 2, 75, 0.8, Vector2(0, 0.8))
	for s in 4: # schools of light fish that swim around the ring
		for i in 11: _add("fish", _school_way.bind(s, i), MIDDLE + Vector3(0, 118, 0), 172, 75, 1.0, Vector2(0, 0.5))
	for i in 5: _add("courier", _orbit_way.bind(24.5 if i % 2 else 36.5, 119.0, 0.17 if i % 2 else -0.12, 0.8, 0.8, i * 0.2, 0.2), MIDDLE + Vector3(0, 119, 0), 36, 80, 1.2, Vector2(0, 0.55))
	for i in 4: # along the four bridges between the middle and the ring
		_add("courier", _line_way.bind(polar(i * 90, 60, 113.4) + polar(i * 90 + 90, 2, 0) - MIDDLE, polar(i * 90, 140, 113.4) + polar(i * 90 + 90, 2, 0) - MIDDLE, 13.0, 1.6, true, 0.25), polar(i * 90, 100, 113), 40, 80, 1.2, Vector2(0, 0.5))
	_add("whale", _orbit_way.bind(27.0, 125.4, 0.075, 1.5, 0.7, 0.1, 0.12), MIDDLE + Vector3(0, 125, 0), 30, 120, 8, Vector2(0, 0.5))
	for i in 5: _add("jelly", _jelly_way.bind(i * 0.2 + 0.05), MIDDLE + Vector3(0, 167, 0), 34, 110, 2.5, Vector2(0.9, 0.4))
	for i in 9: _add("koi", _orbit_way.bind(9.5 + 2.2 * (i % 3), 149.42, (0.09 + 0.02 * (i % 4)) * (1 if i % 2 else -1), 0.8, 0.0, i * 0.11), MIDDLE + Vector3(0, 149, 0), 15, 45, 0.6, Vector2(0.9, 0.5))
	for i in 2: _add("trolley", _line_way.bind(Vector3(224 + i * 34, 84.1, 256), Vector3(252 + i * 36, 84.1, 256), 11.0 + i, 3.0, false, 0.0), Vector3(256, 80, 256), 36, 100, 5, Vector2(0, 0.7))
	for i in 2: _add("tug", _line_way.bind(Vector3(229 + i * 6, 67, 268.7 - i * 25.4), Vector3(289 - i * 4, 67, 268.7 - i * 25.4), 14.0 + 2 * i, 2.5, true, 0.06), Vector3(256, 67, 268.7 - i * 25.4), 36, 90, 2.5, Vector2(0, 0.6)).shy = true
	for i in 6: _add("courier", _orbit_way.bind(20.0, 75.0 + i % 3, 0.16 if i % 2 else -0.13, 6.0, 1.0, i * 0.17, 0.2), MIDDLE + Vector3(0, 76, 0), 26, 80, 1.2, Vector2(0, 0.55))
	# outside: rounds above the inner court and below the pads, where no autopilot ever flies
	for i in 6: _add("shuttle", _orbit_way.bind([100.0, 126.0, 112.0][i % 3], [152.0, 143.0, 166.0][i % 3], [0.10, -0.085, 0.075][i % 3], 6.0, 5.0, i / 6.0, 0.35), MIDDLE + Vector3(0, 152, 0), 135, 420, 4, Vector2(1, 0.2))
	for i in 4: _add("barge", _orbit_way.bind(258.0, 80.0, 0.022, 3.0, 2.0, i * 0.25), MIDDLE + Vector3(0, 80, 0), 262, 420, 9, Vector2(1, 0.2))
	for i in 6: _add("barge", _far_way.bind(i), MIDDLE + Vector3(0, 122, 0), 345, 520, 24, Vector2(1, 0.2)) # big freighters, seen from the windows
	for i in 3: _add("shuttle", _orbit_way.bind(262.0, 90.0, -0.05, 5.0, 3.0, i * 0.33, 0.3), MIDDLE + Vector3(0, 90, 0), 268, 420, 4, Vector2(1, 0.2))
	var tops: Array = StationSpecks.places().tops
	for i in tops.size(): _add("dish", _dish_way.bind(Vector3(tops[i][0] + 0.5, tops[i][1], tops[i][2] + 0.5), i * 0.3), Vector3(tops[i][0], tops[i][1], tops[i][2]), 0, 420, 5, Vector2(1, 0.2))
	for i in 6:
		var m := Mover.new()
		m.kind = "fixer"; m.way = _fix_way.bind(i); m.reach = 80.0; m.size = 1.2; m.luck = i * 0.17
		fixers.append(m)

# ------------------------------------------------------------------ every frame
func step(v: View, dt: float) -> void:
	var t := v.time
	if absf(t - _last) > 5.0: for m in movers: m.late = 0.0 # joined, or the clock was set
	dt = clampf(t - _last, 0.0, 5.0) # by the world's clock, or whoever waits slides on when frames are long
	_last = t
	if level != Quality.level:
		level = Quality.level
		specks.apply_level()
	var eye := Vector3(v.anchor.x + v.ox, v.anchor.y, v.anchor.z + v.oz)
	var far: float = REACH[level]
	var planes := v.cam.get_frustum()
	var off := Vector3(v.ox, 0, v.oz)
	var world := v.here()
	for k in pools: pools[k][1] = 0
	for m in movers:
		if eye.distance_squared_to(m.home) > pow(m.reach * far + m.span, 2.0): continue
		_draw(m, t, dt, eye, far, planes, off, world)
	for i in mini(ships.size() * 2, fixers.size()):
		fixers[i].home = ships[i / 2][0]
		_draw(fixers[i], t, dt, eye, far, planes, off, world)
	for k in pools:
		var p: Array = pools[k]
		p[0].multimesh.visible_instance_count = p[1]
		p[0].visible = p[1] > 0
	_turn += 1
	_spark -= dt
	if _spark < 0.0 and not ships.is_empty() and v.bits: # work on a parked ship
		_spark = randf_range(0.5, 1.6)
		var i := randi() % mini(ships.size() * 2, fixers.size())
		var x: Transform3D = fixers[i].way.call(t)
		if x.origin.distance_to(eye) < 45.0: v.bits.pop(x * Vector3(0.42 if i % 2 else -0.42, -0.1, -0.8) - off, Color("#ffd24a"), 4, "spark")
	specks.step(eye)

func _draw(m: Mover, t: float, dt: float, eye: Vector3, far: float, planes: Array, off: Vector3, world: GlobeWorld) -> void:
	var x: Transform3D = m.way.call(t - m.late)
	if x.origin.distance_squared_to(eye) > pow(m.reach * far, 2.0): return
	if m.shy: x = _wait(m, x, dt, eye)
	var at := x.origin - off
	for p: Plane in planes: if p.distance_to(at) > m.size * 1.8: return
	m.aged -= dt
	if m.aged < 0.0 and world and m.light.x < 1.0: # light changes slowly, so a look now and then is enough
		m.aged = 0.4 + m.luck * 0.3
		var l: Vector2 = world.light_near(int(floorf(x.origin.x)), int(floorf(x.origin.y + 0.5)), int(floorf(x.origin.z)))
		m.light = m.light.lerp(Vector2(l.x, maxf(l.y, 0.35)), 0.5)
	var squash := 0.28 * exp(-m.hop * 5.0) * cos(m.hop * 17.0) if m.hop < 1.5 else 0.0
	var pool: Array = pools[m.kind]
	pool[0].multimesh.set_instance_transform(pool[1], x)
	pool[0].multimesh.set_instance_custom_data(pool[1], Color(m.luck, squash, m.light.x, m.light.y))
	pool[1] += 1

## Stops for whoever stands close, turns to them and gives a little hop.
func _wait(m: Mover, x: Transform3D, dt: float, eye: Vector3) -> Transform3D:
	var who := Vector3.INF
	var best := 3.4 if m.kind == "cleaner" else 5.0
	for p in people:
		var d := Vector2(p.x - x.origin.x, p.z - x.origin.z).length()
		if d < best and absf(p.y - x.origin.y) < 3.0:
			best = d
			who = p
	m.hop += dt
	m.sat = m.sat + dt if who != Vector3.INF else 0.0
	if m.sat > 6.0: # long enough: around them and on with the work
		m.met = move_toward(m.met, 0.0, dt * 2.0)
		var away := Vector3(x.origin.x - who.x, 0, x.origin.z - who.z)
		x.origin += (away.normalized() if best > 0.05 else x.basis.x) * maxf(0.0, 1.3 - best) * smoothstep(6.0, 7.0, m.sat)
	elif who != Vector3.INF:
		if m.met < 0.05 and m.hop > 4.0:
			m.hop = 0.0
			greeted.emit(x.origin)
		m.met = move_toward(m.met, 1.0, dt * 4.0)
		m.late += dt
		if m.kind == "cleaner": x.basis = x.basis.slerp(Basis.looking_at(Vector3(who.x - x.origin.x, 0, who.z - x.origin.z) if best > 0.2 else Vector3.FORWARD, Vector3.UP), smoothstep(0.0, 1.0, m.met))
	else: m.met = move_toward(m.met, 0.0, dt * 2.0)
	x.origin.y += maxf(0.0, sin(m.hop * 9.0)) * 0.3 * float(m.hop < 0.35)
	return x

# ------------------------------------------------------------------ pictures of light and lamps
const PAGES := [ # 8 x 8 pixels: r red, o orange, y yellow, g green, c cyan, p pink, v violet, w white
	["...gg...", "..g.....", ".rrorr..", "rwrrrrr.", "rwrrrrr.", "rrrrrrr.", ".rrrrr..", "..rrr..."], # fruit
	["...ww...", "...cc...", "...cc...", "..cccc..", ".cwppcc.", ".cppppc.", ".cppppc.", "..cccc.."], # potion
	["........", ".cccccc.", "ccwcccvc", "cwccccvc", ".cccvvc.", "..ccvc..", "...cc...", "........"], # gem
	[".yyyyyy.", "yywyyyyy", "yoyyoyyo", "yyyyyyyy", ".oooooo.", ".gggggg.", "yyyyyyyy", ".yyyyyy."], # meal
	["........", ".pp..pp.", "pppwwppp", "pppppppp", "..pppp..", "..pppp..", "..pppp..", "..pppp.."], # shirt
	["......y.", "..oooy..", ".owooo..", "oowoooo.", "yoooooo.", ".yoooo..", "y.ooo...", "........"], # planet with a ring
	["...ww...", "..wccw..", "..wccw..", "..wwww..", ".owwwwo.", "ooowwooo", "..o..o..", "..y..y.."], # rocket
	[".c....c.", "ccc..ccc", "cwcccccc", "cccccccc", ".cccccc.", "..cccc..", "...cc...", "........"], # heart
]
const INKS := {"r": Color("FF6B5E"), "o": Color("FF9E45"), "y": Color("FFE070"), "g": Color("7BE07A"), "c": Color("66D9FF"), "p": Color("FF86C8"), "v": Color("A98BFF"), "w": Color("FFFFFF")}

## Every stall as [angle, radius, 1 if it faces the middle, number]. The same rule as ring() in tools/station/decor.py.
static func stalls() -> Array:
	var out := []
	var k := 0
	for b in range(3, 16):
		var a := b * 5 + 2.5
		if b % 3 == 1: continue
		if a not in [37.5, 42.5, 47.5, 52.5, 57.5]: out.append([a, 161.0, 0, k])
		k += 1
		if absf(fposmod(a, 30.0) - 15.0) >= 3.6:
			out.append([a, 175.0, 1, k])
			k += 1
	return out

func _icons() -> void:
	var im := Image.create(PAGES.size() * 8, 8, false, Image.FORMAT_RGBA8)
	for i in PAGES.size(): for y in 8: for x in 8:
		var ch: String = PAGES[i][y][x]
		if ch != ".": im.set_pixel(i * 8 + x, y, INKS[ch])
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/station_icon.gdshader")
	m.set_shader_parameter("book", ImageTexture.create_from_image(im))
	m.set_shader_parameter("pages", float(PAGES.size()))
	var list := [] # [place, size, page, stage]
	for s in stalls(): list.append([polar(s[0], s[1] + (4.2 if s[2] == 0 else -4.2), 112.6), 1.3, [0, 2, 1, 3][int(s[3]) % 4], 0.0])
	for s in Station.data().shops: list.append([Vector3(s.x - sin(s.yaw) * 4.6, 113.6, s.z - cos(s.yaw) * 4.6), 1.5, 4 if s.kind == "clothes" else 7, 0.0])
	list.append([polar(315, 175.0, 112.4), 4.6, 5, 1.0])
	for a in [90, 180, 270]: list.append([polar(a, 160.0, 114.4), 2.2, {90: 3, 180: 6, 270: 2}[a], 0.0])
	var q := QuadMesh.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = list.size()
	for i in list.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * list[i][1]), list[i][0]))
		mm.set_instance_color(i, Color(1.1, 1.1, 1.1))
		mm.set_instance_custom_data(i, Color(list[i][2], fposmod(i * 0.618, 1.0), list[i][3], 0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func _lamps() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/station_lamps.gdshader")
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	for pier in 12:
		var a := 15.0 + 30.0 * pier
		var list := [] # [place, turn, size, phase, speed, colour]
		for i in 10: for s in [-1, 1]:
			list.append([polar(a, 195.0 + i * 4.2, 108.06) + (polar(a + 90, 3.4 * s, 0) - MIDDLE), a, Vector2(0.5, 1.1), i / 10.0, 0.55, Color("FFC46B")])
		for p in Station.pads():
			if int(p.pier) != pier: continue
			for i in 16:
				var b := i * TAU / 16.0
				list.append([Vector3(p.pos[0] + sin(b) * 11.4, 108.06, p.pos[2] - cos(b) * 11.4), rad_to_deg(b), Vector2(1.0, 0.4), i / 16.0 * 2.0, 0.4, Color("6FE6FF")])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = q
		mm.instance_count = list.size()
		for i in list.size():
			var l: Array = list[i]
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -deg_to_rad(l[1])) * Basis.from_scale(Vector3(l[2].x, 1, l[2].y)), l[0]))
			mm.set_instance_color(i, (l[5] as Color).srgb_to_linear())
			mm.set_instance_custom_data(i, Color(l[3], l[4], 0, 0))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end = 420.0
		add_child(n)
