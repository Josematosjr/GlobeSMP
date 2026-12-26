class_name SkyLife
extends Node3D
## The peaceful giants of Aeris: sky whales that carry small gardens, cloud rays in schools, and glow moths. Where they are
## follows only from the server's clock and the place, so everybody sees the same whale and nothing is sent or saved.
## A whale can be stood on: deck() is the ground on its back.

const CELL := 1300.0 ## blocks: at most one whale lives in each square of this size
const FLOCK := 620.0 ## and one school of rays in each of these
const WHALES := [2, 3, 4, 6] ## per graphics level, how many are drawn
const RAYS := [6, 10, 18, 26]
const MOTHS := [10, 18, 30, 44]
const FAR := [1300.0, 1700.0, 2300.0, 3000.0]
const STEPS := 96 ## points of a round trip at which the land below is looked up
const LONG := 50 ## blocks from nose to tail
const LOW := 146.0
const FLEET := 4.6 ## blocks a second

static var _models := {}
static var _garden := PackedFloat32Array() ## how high the back is, LONG rows of 15
var whales := MultiMeshInstance3D.new()
var rays := MultiMeshInstance3D.new()
var moths := MultiMeshInstance3D.new()
var on := true
var _trips := {} ## "kind:cell" -> the round trip that lives there, or {}
var _near := []
var _flocks := []
var _next := 0.0
var _body := -2
var posed := {} ## for pictures: "whale" and "rays" say how far to the right of the camera, above and ahead of it, and how it is turned
var clock := 0.0 ## follows the server's clock without its small jumps
var _was := 0.0

func _ready() -> void:
	add_to_group("quality")
	if _models.is_empty():
		_models.whale = _whale()
		_models.ray = _ray()
		_models.moth = _moth()
	for q in [[whales, "skylife", 1.0], [rays, "skylife", 0.5], [moths, "moths", 0.0]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % q[1])
		if q[2] > 0.0: m.set_shader_parameter("size", q[2])
		q[0].material_override = m
		q[0].custom_aabb = AABB(Vector3.ONE * -8192.0, Vector3.ONE * 16384.0)
		q[0].visible = false
		if q[0] != whales: q[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(q[0])
	apply_quality()

func apply_quality() -> void:
	for q in [[whales, WHALES, "whale"], [rays, RAYS, "ray"], [moths, MOTHS, "moth"]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = _models[q[2]]
		mm.instance_count = q[1][Quality.level]
		mm.visible_instance_count = 0
		q[0].multimesh = mm
	for i in moths.multimesh.instance_count:
		moths.multimesh.set_instance_transform(i, Transform3D())
		moths.multimesh.set_instance_custom_data(i, Color(randf(), randf(), randf(), fposmod(i * 0.618034, 1.0)))
	moths.multimesh.visible_instance_count = -1
	_next = 0.0

# ------------------------------------------------------------------ where they are
## The round trip of the whale (or school) that lives in a square: a circle, and a height that keeps clear of the islands.
static func trip(w: GlobeWorld, pl: Dictionary, a: int, b: int, whale: bool) -> Dictionary:
	var n := maxi(4, roundi(float(pl.width) / (CELL if whale else FLOCK)))
	var side := float(pl.width) / n
	a = posmod(a, n)
	var luck := func(i: int) -> float: return Weather._h(a, b, i, 911 if whale else 912)
	if b < 1 or (b + 1) * side > float(pl.depth) - side or luck.call(0) > (0.62 if whale else 0.5): return {}
	var r: float = side * (0.2 + 0.16 * luck.call(1))
	var t := {"x": (a + 0.38 + 0.24 * luck.call(2)) * side, "z": (b + 0.38 + 0.24 * luck.call(3)) * side, "r": r, "way": 1.0 if luck.call(4) < 0.5 else -1.0, "from": luck.call(5) * TAU,
		"v": FLEET * (0.85 + 0.3 * luck.call(6)) * (1.0 if whale else 1.9), "luck": luck.call(7), "whale": whale, "n": 4 + int(luck.call(8) * 4.0)}
	var low := LOW if whale else 122.0
	var free := 40.0 if whale else 16.0 # above the ground, over trees
	var h := PackedFloat32Array()
	for i in STEPS:
		var u := TAU * i / STEPS
		var y := low
		for o in ([-9.0, 0.0, 9.0] if whale else [-3.0, 3.0]):
			var g := w.height(int(floor(t.x + cos(u) * (r + o))), int(floor(t.z + sin(u) * (r + o))))
			if g > 107.0: y = maxf(y, g + free)
		h.append(y)
	for k in 2: # climbs early and sinks late, then all of it gently
		var o := h.duplicate()
		var reach: int = ceili((26.0 if whale else 14.0) / (TAU * r / STEPS)) + 1
		for i in STEPS:
			var y := 0.0
			for j in range(-reach, reach + 1): y = maxf(y, o[posmod(i + j, STEPS)]) if k == 0 else y + o[posmod(i + j, STEPS)] / (2 * reach + 1)
			h[i] = y
	t.h = h
	return t

static func height(t: Dictionary, u: float) -> float:
	var f := fposmod(u / TAU, 1.0) * STEPS
	var i := int(f)
	return lerpf(t.h[i % STEPS], t.h[(i + 1) % STEPS], smoothstep(0.0, 1.0, f - i))

## Where it is: [x, y, z, heading, how much it climbs, how far along], back: seconds behind the first.
static func place(t: Dictionary, time: float, back := 0.0, out := 0.0, up := 0.0) -> Array:
	var round_: float = TAU * (t.r + out) / t.v
	var u: float = t.from + t.way * TAU * fposmod((time - back) / round_, 1.0)
	var r: float = t.r + out
	var y := height(t, u)
	var step: float = t.way * 6.0 / r
	var climb := atan2(height(t, u + step) - height(t, u - step), 12.0)
	var head := Vector2(-sin(u), cos(u)) * float(t.way)
	return [t.x + cos(u) * r, y + up + sin(time * 0.21 + t.luck * 40.0) * (2.5 if t.whale else 1.2), t.z + sin(u) * r, atan2(-head.x, -head.y), clampf(climb, -0.6, 0.6), u]

## Looks for them. A new round trip takes a moment to work out, so there are only a few in each frame. False: not done yet.
func _look(w: GlobeWorld, pl: Dictionary, x: float, z: float, most := 1) -> bool:
	var out := {}
	for q in [[CELL, _near, true, FAR[Quality.level]], [FLOCK, _flocks, false, FAR[Quality.level] * 0.4]]:
		var side := float(pl.width) / maxi(4, roundi(float(pl.width) / q[0]))
		var reach := ceili(q[3] / side)
		q[1].clear()
		for b in range(floori(z / side) - reach, floori(z / side) + reach + 1): for a in range(floori(x / side) - reach, floori(x / side) + reach + 1):
			var key := "%s:%d:%d" % [q[2], a, b]
			if not _trips.has(key):
				most -= 1
				if most < 0: continue
				_trips[key] = trip(w, pl, a, b, q[2])
			out[key] = _trips[key]
			if not out[key].is_empty(): q[1].append(out[key])
	_trips = out
	return most >= 0

func follow(v: View, pl: Dictionary, dt: float) -> void:
	var eye := v.cam.position
	var show_: bool = on and not pl.is_empty() and pl.get("floating", false) and v.bend_t <= 0.0
	var low := show_ and Space.sunk(pl, eye.y)
	_was = clock
	clock = v.time if absf(v.time - clock) > 4.0 else clock + dt + (v.time - clock) * minf(1.0, dt * 0.3)
	if v.body != _body:
		_trips.clear()
		_body = v.body
		_next = 0.0
	_next -= dt
	if show_ and not low and _next <= 0.0:
		_next = 3.0 if _look(v.here(), pl, v.ox + eye.x, v.oz + eye.z) else 0.0
	whales.visible = show_ and not low and not _near.is_empty()
	rays.visible = show_ and not low and not _flocks.is_empty()
	if whales.visible: _show(v, pl, whales.multimesh, _near, eye)
	if rays.visible: _show(v, pl, rays.multimesh, _flocks, eye)
	var many := 0.0
	if show_ and v.cave < 0.5 and v.weather.rain < 0.5: many = {"gloomwood": 1.0, "elderwood": 0.8, "blossom_vale": 0.7, "sunreed_plains": 0.4, "liftstone_reach": 0.5, "windmeadow": 0.4}.get(v.biome, 0.0) * (1.0 if low else clampf(1.25 - v.day * 1.1, 0.15, 1.0))
	moths.visible = many > 0.02 and eye.y < 260.0
	if moths.visible:
		moths.position = eye
		moths.multimesh.visible_instance_count = ceili(many * moths.multimesh.instance_count)
		moths.material_override.set_shader_parameter("home", Vector3(fposmod(v.ox + eye.x, 44.0), fposmod(eye.y, 15.0), fposmod(v.oz + eye.z, 44.0)))
		moths.material_override.set_shader_parameter("glow", lerpf(1.7, 1.0, v.day))

func _show(v: View, pl: Dictionary, mm: MultiMesh, list: Array, eye: Vector3) -> void:
	var all := []
	for t in list:
		if t.whale: all.append([t, 0, place(t, clock)])
		else: for i in t.n: all.append([t, i, place(t, clock, 1.1 * ((i + 1) / 2) + 0.3 * (i % 3), (3.8 * ((i + 1) / 2)) * (1.0 if i % 2 else -1.0), sin(i * 2.4) * 1.6)])
	for q in all: q.append(v.loc([q[2][0], q[2][1], q[2][2]]))
	var pose: PackedStringArray = posed.get("whale" if mm == whales.multimesh else "rays", "").split(",", false)
	if pose.size() == 4:
		var yaw := v.cam.global_basis.get_euler().y
		var turn := yaw + deg_to_rad(float(pose[3])) - float(all[0][2][3])
		var shift: Vector3 = eye + Basis(Vector3.UP, yaw) * Vector3(float(pose[0]), float(pose[1]), -float(pose[2]))
		var first: Vector3 = all[0][3]
		for q in all: if q[0] == all[0][0]:
			q[3] = shift + Basis(Vector3.UP, turn) * (q[3] - first)
			q[2][3] += turn
			q[2][4] = 0.1
	if all.size() > mm.instance_count: all.sort_custom(func(a, b): return a[3].distance_squared_to(eye) < b[3].distance_squared_to(eye))
	var n := 0
	for q in all.slice(0, mm.instance_count):
		var whale: bool = q[0].whale
		mm.set_instance_transform(n, Transform3D(tilt(q[2], q[0]), q[3]))
		var beat: float = clock * (0.085 if whale else 0.34) + q[0].luck * 7.0 + q[1] * 0.31
		mm.set_instance_custom_data(n, Color(fposmod(beat, 1.0), 0.16 if whale else 0.42, 10.0 if whale else 1.2, 0.0))
		n += 1
	mm.visible_instance_count = n

static func tilt(at: Array, t: Dictionary) -> Basis: return Basis(Vector3.UP, at[3]) * Basis(Vector3.RIGHT, at[4] * 0.7) * Basis(Vector3.BACK, t.way * (0.05 if t.whale else 0.2))

# ------------------------------------------------------------------ standing on a whale
## The back of a whale under these feet: {"y", "move": how it moves in a second, "turn"}, or {}.
func deck(v: View, feet: Vector3) -> Dictionary:
	if not whales.visible: return {}
	for t in _near:
		var was := place(t, _was)
		var old := v.loc([was[0], was[1], was[2]])
		if old.distance_squared_to(feet) > 900.0: continue
		var q := tilt(was, t).inverse() * (feet - old) # the spot on its back where the feet were a moment ago, and where that is now
		var x := floori(q.x + 7.5)
		var z := floori(q.z + LONG * 0.42)
		if x < 0 or x > 14 or z < 0 or z >= LONG or _garden[z * 15 + x] <= 0.0: continue
		var now := place(t, clock)
		var at := v.loc([now[0], now[1], now[2]])
		var b := tilt(now, t)
		return {"y": (at + b * Vector3(q.x, _garden[z * 15 + x], q.z)).y, "move": at + b * q - feet, "turn": angle_difference(was[3], now[3])}
	return {}

# ------------------------------------------------------------------ what they are made of
## Cubes to a mesh: only faces one can see, and rows of one colour as one piece. cubes: Vector3i -> [colour, how far out on a wing].
static func build(cubes: Dictionary, size: float, mid: Vector3, long: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		var run := Vector3i(0, 1, 0) if f.y == 0 else Vector3i(1, 0, 0) # not along the body, which bends
		var done := {}
		for p in cubes:
			if done.has(p) or cubes.has(p + f): continue
			var c: Array = cubes[p]
			var from: Vector3i = p
			while cubes.has(from - run) and cubes[from - run] == c and not cubes.has(from - run + f): from -= run
			var n := 0
			while cubes.has(from + run * n) and cubes[from + run * n] == c and not cubes.has(from + run * n + f):
				done[from + run * n] = true
				n += 1
			var u := Vector3(run) * n
			var w := Vector3(run).cross(Vector3(f)).abs()
			var o := Vector3(from) + Vector3(maxi(f.x, 0), maxi(f.y, 0), maxi(f.z, 0))
			var q := [o, o + u, o + u + w, o + w]
			if (q[1] - q[0]).cross(q[2] - q[0]).dot(Vector3(f)) > 0.0: q.reverse()
			for i in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3(f))
				st.set_color(c[0])
				st.set_uv(Vector2(clampf(q[i].z / long, 0.0, 1.0), maxf(0.0, absf(q[i].x - mid.x) - c[1]) * size if c[1] >= 0.0 else 0.0))
				st.add_vertex((q[i] - mid) * size)
	st.index()
	return st.commit()

static func _paint(hex: String, glow := 0.0) -> Color: return Color(Color(hex).srgb_to_linear(), glow)

static func _whale() -> ArrayMesh:
	var cubes := {}
	var back := _paint("#a3b9f0"); var side := _paint("#d3e0fc"); var belly := _paint("#ffffff"); var fold := _paint("#dfe7fb"); var fin := _paint("#bccdf6"); var spot := _paint("#a8f4ff", 0.9)
	var grass := _paint("#7fd46c"); var moss := _paint("#55a86a"); var pink := _paint("#ff9fd0"); var rose := _paint("#ffc4e2"); var trunk := _paint("#7a5670"); var lift := _paint("#c98aff", 0.7)
	var half := func(t: float) -> Vector2: # half its width and height, from nose to tail
		var a := smoothstep(-0.16, 0.26, t)
		var b := 1.0 - pow(clampf((t - 0.3) / 0.7, 0.0, 1.0), 1.1)
		return Vector2(5.6 * a * b + 0.9 * (1.0 - b) + 0.1, 4.1 * a * b + 0.8 * (1.0 - b) + 0.1)
	_garden.resize(LONG * 15)
	_garden.fill(0.0)
	for z in LONG:
		var t := (z + 0.5) / LONG
		var r: Vector2 = half.call(t)
		var mid := 5.0 + 1.6 * smoothstep(0.5, 1.0, t) # the tail is carried a little higher
		for x in range(-8, 9): for y in range(-1, 14):
			var u := Vector2(absf(x) / r.x, absf(y + 0.5 - mid) / r.y)
			if pow(u.x, 2.7) + pow(u.y, 2.7) > 1.0: continue
			var h := (y + 0.5 - mid) / r.y
			var c := side
			if h > 0.42: c = back
			elif h < -0.3: c = fold if absi(x) % 2 == 1 and t < 0.62 else belly
			if h > -0.2 and h < 0.12 and absf(x) / r.x > 0.6 and z % 5 == 2 and t > 0.2: c = spot
			cubes[Vector3i(x, y, z)] = [c, -1.0]
	for s in [-1, 1]:
		var eye := 8
		while cubes.has(Vector3i(s * eye, 4, 7)) or not cubes.has(Vector3i(s * (eye - 1), 4, 7)): eye -= 1
		cubes[Vector3i(s * (eye - 1), 4, 7)] = [_paint("#1c2140"), -1.0]
		cubes[Vector3i(s * (eye - 1), 5, 7)] = [_paint("#1c2140"), -1.0]
		cubes[Vector3i(s * (eye - 1), 5, 6)] = [_paint("#ffffff"), -1.0]
		for i in range(-1, 19): # long wings, swept back
			var from := 13 + int(maxi(i, 0) * 0.85)
			var deep := 8 - int(i * 0.38)
			for z in range(from, from + deep): cubes[Vector3i(s * (5 + i), 3, z)] = [back if z == from else (spot if i % 4 == 3 and z == from + deep - 1 else fin), 4.0]
		for i in 10: # the tail
			var from := LONG - 4 + int(i * 0.8)
			for z in range(from, from + 6 - int(i * 0.5)): cubes[Vector3i(s * i, 6, z)] = [back if z == from else fin, -1.0]
	# the garden: grass on its back, moss over the edge, two trees, a few flowers and some liftstone
	for z in range(11, 30):
		for x in range(-5, 6):
			var top := 14
			while top > 0 and not cubes.has(Vector3i(x, top, z)): top -= 1
			if top < 7: continue
			cubes[Vector3i(x, top + 1, z)] = [grass, -1.0]
			_garden[z * 15 + x + 7] = top + 2.0 - 5.0
			if absi(x) >= 3 and not cubes.has(Vector3i(x + signi(x), top, z)) and (x * 3 + z * 5) % 4 != 0: for y in (z * 7 + absi(x)) % 3 + 1: cubes[Vector3i(x + signi(x), top - y, z)] = [moss, -1.0]
	for q in [[1, 17, 4, 3], [-1, 25, 3, 2]]:
		var y0 := 14
		while not cubes.has(Vector3i(q[0], y0, q[1])): y0 -= 1
		for y in range(1, q[2] + 1): cubes[Vector3i(q[0], y0 + y, q[1])] = [trunk, -1.0]
		for x in range(-q[3], q[3] + 1): for z in range(-q[3], q[3] + 1): for y in range(0, q[3] + 1):
			if Vector3(x, y * 1.2, z).length() > q[3] + 0.4: continue
			cubes[Vector3i(q[0] + x, y0 + q[2] + y, q[1] + z)] = [rose if (x + y + z) % 3 == 0 else pink, -1.0]
	for q in [[-2, 13, lift], [-3, 15, pink], [3, 21, rose], [1, 28, lift], [0, 12, rose], [2, 23, pink]]:
		var y0 := 14
		while y0 > 0 and not cubes.has(Vector3i(q[0], y0, q[1])): y0 -= 1
		cubes[Vector3i(q[0], y0 + 1, q[1])] = [q[2], -1.0]
	return build(cubes, 1.0, Vector3(0.5, 5.0, LONG * 0.42), LONG)

static func _ray() -> ArrayMesh:
	var cubes := {}
	var back := _paint("#c3b4f4"); var edge := _paint("#efe6ff"); var belly := _paint("#fdf6ff"); var spot := _paint("#a8f4ff", 0.9)
	for i in range(-7, 8):
		var a := absi(i)
		var from := int(a * 0.55)
		var deep := 9 - int(a * 0.95)
		for z in range(from, from + maxi(1, deep)):
			cubes[Vector3i(i, 1, z)] = [spot if (a == 3 or a == 5) and z == from + 2 else (edge if z == from or a == 7 else back), 1.0]
			if a < 3 and z > 0: cubes[Vector3i(i, 0, z)] = [belly, 1.0]
	for z in range(1, 6): cubes[Vector3i(0, 2, z)] = [back, 1.0]
	for s in [-1, 1]: cubes[Vector3i(s * 2, 2, 1)] = [_paint("#1c2140"), 1.0]
	for z in range(9, 16): cubes[Vector3i(0, 1, z)] = [edge if z < 14 else spot, 1.0]
	return build(cubes, 0.5, Vector3(0.5, 1.0, 5.0), 16.0)

static func _moth() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var plate := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, wing: float) -> void:
		for q in [a, b, c, a, c, d]:
			st.set_color(col)
			st.set_uv(Vector2(absf(q.x), wing))
			st.add_vertex(q)
	var light := Color(1.0, 0.95, 0.75); var deep := Color(0.62, 0.5, 0.95); var body := Color(0.3, 0.24, 0.42)
	for s in [-1.0, 1.0]:
		plate.call(Vector3(s * 0.03, 0, -0.16), Vector3(s * 0.4, 0, -0.24), Vector3(s * 0.4, 0, 0.02), Vector3(s * 0.03, 0, 0.02), light, 1.0)
		plate.call(Vector3(s * 0.4, 0, -0.24), Vector3(s * 0.48, 0, -0.2), Vector3(s * 0.48, 0, -0.02), Vector3(s * 0.4, 0, 0.02), deep, 1.0)
		plate.call(Vector3(s * 0.03, 0, 0.02), Vector3(s * 0.3, 0, 0.02), Vector3(s * 0.26, 0, 0.22), Vector3(s * 0.03, 0, 0.16), light * 0.85, 1.0)
	plate.call(Vector3(-0.05, 0.03, -0.24), Vector3(0.05, 0.03, -0.24), Vector3(0.05, 0.03, 0.2), Vector3(-0.05, 0.03, 0.2), body, 0.0)
	plate.call(Vector3(0, -0.05, -0.24), Vector3(0, 0.07, -0.24), Vector3(0, 0.07, 0.2), Vector3(0, -0.05, 0.2), body, 0.0)
	return st.commit()
