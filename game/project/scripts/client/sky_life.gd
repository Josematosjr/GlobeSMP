class_name SkyLife
extends Node3D
## The peaceful giants of Aeris: sky whales that carry small gardens, cloud rays in schools, and glow moths. Where they are
## follows only from the server's clock and the place, so everybody sees the same whale and nothing is sent or saved.
## A whale can be stood on: deck() is the ground on its back.

const CELL := 1300.0 ## blocks: at most one whale lives in each square of this size
const FLOCK := 620.0 ## and one school of rays in each of these
const WHALES := [2, 3, 4, 6] ## per graphics level, how many are drawn
const RAYS := [4, 7, 11, 16]
const MOTHS := [10, 18, 30, 44]
const FAR := [1300.0, 1700.0, 2300.0, 3000.0]
## Animals in every way (Beast draws and moves them), only that no server has to know them.
const GIANTS := [
	{"id": "sky_whale", "body": "whale", "size": [17.0, 21.0, 74.0], "habitat": "air", "planet": "aeris", "color": "#2f4f9e", "sky": "#8ff0ff", "colors": ["#3c5fb4", "#f6f5ff", "#24377c", "#8db4f4"]},
	{"id": "cloud_ray", "body": "ray", "size": [12.0, 2.4, 11.0], "habitat": "air", "planet": "aeris", "color": "#8fb8f0", "sky": "#8ff0ff", "colors": ["#a9c6f7", "#ffffff", "#5b83d6"]}]
const BACK := Vector3(0, -9.6, 0) ## from the middle of a whale to the ground its feet would stand on
const STEPS := 96 ## points of a round trip at which the land below is looked up
const LONG := 25 ## blocks of garden on a back, and how wide it is
const WIDE := 15
const LOW := 146.0
const FLEET := 4.6 ## blocks a second

static var _models := {}
static var _garden := PackedFloat32Array() ## how high the ground there is above the middle of the whale, LONG rows of WIDE
var whales: Array[Beast] = []
var rays: Array[Beast] = []
var _shown := false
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
		_models.garden = _grow()
		_models.moth = _moth()
	moths.material_override = ShaderMaterial.new()
	moths.material_override.shader = preload("res://shaders/moths.gdshader")
	moths.custom_aabb = AABB(Vector3.ONE * -8192.0, Vector3.ONE * 16384.0)
	moths.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moths.visible = false
	add_child(moths)
	apply_quality()

func apply_quality() -> void:
	for q in [[whales, WHALES, -1], [rays, RAYS, -2]]:
		while q[0].size() > q[1][Quality.level]: q[0].pop_back().queue_free()
		while q[0].size() < q[1][Quality.level]:
			var n := Beast.new(q[2], q[0].size() + 1)
			n.visible = false
			if q[2] == -1:
				var g := MeshInstance3D.new()
				g.mesh = _models.garden
				g.material_override = ShaderMaterial.new()
				g.material_override.shader = preload("res://shaders/skylife.gdshader")
				n.add_child(g)
			else: n.set_far(true) # no shadows
			add_child(n)
			q[0].append(n)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _models.moth
	mm.instance_count = MOTHS[Quality.level]
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(randf(), randf(), randf(), fposmod(i * 0.618034, 1.0)))
	moths.multimesh = mm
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
	_shown = show_ and not low
	_show(v, whales, _near if _shown else [], eye, dt)
	_show(v, rays, _flocks if _shown else [], eye, dt)
	var many := 0.0
	if show_ and v.cave < 0.5 and v.weather.rain < 0.5: many = {"gloomwood": 1.0, "elderwood": 0.8, "blossom_vale": 0.7, "sunreed_plains": 0.4, "liftstone_reach": 0.5, "windmeadow": 0.4}.get(v.biome, 0.0) * (1.0 if low else clampf(1.25 - v.day * 1.1, 0.15, 1.0))
	moths.visible = many > 0.02 and eye.y < 260.0
	if moths.visible:
		moths.position = eye
		moths.multimesh.visible_instance_count = ceili(many * moths.multimesh.instance_count)
		moths.material_override.set_shader_parameter("home", Vector3(fposmod(v.ox + eye.x, 44.0), fposmod(eye.y, 15.0), fposmod(v.oz + eye.z, 44.0)))
		moths.material_override.set_shader_parameter("glow", lerpf(1.7, 1.0, v.day))

func _show(v: View, them: Array[Beast], list: Array, eye: Vector3, dt: float) -> void:
	var all := []
	for t in list:
		if t.whale: all.append([t, 0, place(t, clock)])
		else: for i in t.n: all.append([t, i, place(t, clock, 1.5 * ((i + 1) / 2) + 0.4 * (i % 3), (7.0 * ((i + 1) / 2)) * (1.0 if i % 2 else -1.0), sin(i * 2.4) * 2.4)])
	for q in all: q.append(v.loc([q[2][0], q[2][1], q[2][2]]))
	var pose: PackedStringArray = posed.get("whale" if them == whales else "rays", "").split(",", false)
	if pose.size() == 4 and all:
		var yaw := v.cam.global_basis.get_euler().y
		var turn := yaw + deg_to_rad(float(pose[3])) - float(all[0][2][3])
		var shift: Vector3 = eye + Basis(Vector3.UP, yaw) * Vector3(float(pose[0]), float(pose[1]), -float(pose[2]))
		var first: Vector3 = all[0][3]
		for q in all: if q[0] == all[0][0]:
			q[3] = shift + Basis(Vector3.UP, turn) * (q[3] - first)
			q[2][3] += turn
			q[2][4] = 0.1
	if all.size() > them.size(): all.sort_custom(func(a, b): return a[3].distance_squared_to(eye) < b[3].distance_squared_to(eye))
	for i in them.size():
		var n := them[i]
		n.visible = i < all.size() and n.dress(0)
		if not n.visible: continue
		var q: Array = all[i]
		var t: Dictionary = q[0]
		n.transform = Transform3D(stand(q[2], t), q[3])
		if t.whale: n.position += n.basis * BACK
		# far away they move in bigger steps: nobody sees it, and it costs next to nothing
		n.since += dt
		if n.since < clampf((q[3].distance_to(eye) - 160.0) / 9000.0, 0.0, 0.12): continue
		n.move(n.since, t.v * (0.5 if t.whale else 0.35), -t.way * (0.1 if t.whale else 0.35), null, 0.0)
		n.since = 0.0

static func tilt(at: Array, t: Dictionary) -> Basis: return Basis(Vector3.UP, at[3]) * Basis(Vector3.RIGHT, at[4] * 0.7) * Basis(Vector3.BACK, t.way * (0.05 if t.whale else 0.2))
static func stand(at: Array, t: Dictionary) -> Basis: return tilt(at, t) * Basis(Vector3.UP, PI) ## animals look along +z, travellers along -z

# ------------------------------------------------------------------ standing on a whale
## The ground of the garden at this spot of the back, seen from the middle of the whale. 0: there is none.
static func ground(x: float, z: float) -> float:
	var i := floori(x + WIDE * 0.5)
	var j := floori(z + LONG * 0.5)
	return _garden[j * WIDE + i] if i >= 0 and i < WIDE and j >= 0 and j < LONG else 0.0

## The back of a whale under these feet: {"y", "move": how it moves in a second, "turn"}, or {}.
func deck(v: View, feet: Vector3) -> Dictionary:
	if not _shown: return {}
	for t in _near:
		var was := place(t, _was)
		var old := v.loc([was[0], was[1], was[2]])
		if old.distance_squared_to(feet) > 1200.0: continue
		var q := stand(was, t).inverse() * (feet - old) # the spot on its back where the feet were a moment ago, and where that is now
		var y := ground(q.x, q.z)
		if y <= 0.0: continue
		var now := place(t, clock)
		var at := v.loc([now[0], now[1], now[2]])
		var b := stand(now, t)
		return {"y": (at + b * Vector3(q.x, y, q.z)).y, "move": at + b * q - feet, "turn": angle_difference(was[3], now[3])}
	return {}

# ------------------------------------------------------------------ what they are made of
## Cubes to a mesh: only faces one can see, and rows of one colour as one piece. cubes: Vector3i -> colour, mid: which cube is the middle.
static func build(cubes: Dictionary, mid: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
		var run := Vector3i(0, 1, 0) if f.y == 0 else Vector3i(1, 0, 0)
		var done := {}
		for p in cubes:
			if done.has(p) or cubes.has(p + f): continue
			var c: Color = cubes[p]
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
				st.set_color(c)
				st.add_vertex(q[i] - mid)
	st.index()
	return st.commit()

static func _paint(hex: String, glow := 0.0) -> Color: return Color(Color(hex).srgb_to_linear(), glow)

## The garden on a whale, seen from the ground under it (BACK): a hill of grass with a small ruin, trees, flowers and hanging moss.
static func _grow() -> ArrayMesh:
	var cubes := {}
	var grass := _paint("#86d873"); var lush := _paint("#74c868"); var moss := _paint("#4fa066"); var soil := _paint("#8a6b7e"); var pink := _paint("#ff9fd0"); var rose := _paint("#ffc4e2"); var trunk := _paint("#7a5670")
	var lift := _paint("#c98aff", 0.7); var stone := _paint("#efe8f8"); var old := _paint("#d3c9e8"); var gold := _paint("#ffcf6a", 0.35); var lamp := _paint("#ffe9a0", 1.0)
	var luck := func(x: int, z: int, n: int) -> float: return Coat.h(x + 50, z + 50, n)
	_garden.resize(LONG * WIDE)
	_garden.fill(0.0)
	var top := {}
	for z in range(-12, 13): for x in range(-7, 8):
		var edge: float = pow(absf(x) / 7.4, 2.6) + pow(absf(z) / 12.6, 2.6) + (luck.call(x, z, 1) - 0.5) * 0.22
		if edge > 1.0: continue
		var y := 16 + int(edge < 0.62) + int(edge < 0.2 and z < 3)
		top[Vector2i(x, z)] = y
		for q in range(14, y + 1): cubes[Vector3i(x, q, z)] = (grass if luck.call(x, z, 2) < 0.7 else lush) if q == y else soil
		_garden[(z + 12) * WIDE + x + 7] = y + 1.0 + BACK.y
	for p in top: # moss over the rim
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if top.has(p + d) or luck.call(p.x, p.y, 3 + d.x) < 0.42: continue
			var r: Vector2i = p + d
			for y in 1 + int(luck.call(r.x, r.y, 9) * 5.0): cubes[Vector3i(r.x, top[p] - y, r.y)] = moss
	var put := func(x: int, y: int, z: int, c: Color) -> void: cubes[Vector3i(x, top.get(Vector2i(x, z), 16) + y, z)] = c
	for q in [[4, 5, 4, 3], [-4, -8, 5, 3], [3, -9, 3, 2]]: # trees
		for y in range(1, q[2] + 1): put.call(q[0], y, q[1], trunk)
		var y0: int = top[Vector2i(q[0], q[1])] + q[2]
		for x in range(-q[3], q[3] + 1): for z in range(-q[3], q[3] + 1): for y in range(0, q[3] + 1):
			if Vector3(x, y * 1.25, z).length() > q[3] + 0.35 or (y == 0 and x == 0 and z == 0): continue
			cubes[Vector3i(q[0] + x, y0 + y, q[1] + z)] = rose if luck.call(x * 3 + y, z * 5 + q[0], 5) < 0.35 else pink
	# a gate, columns of different height and a path between them
	for z in range(-6, 9): if luck.call(1, z, 6) < 0.85: cubes[Vector3i(0, top[Vector2i(0, z)], z)] = old if z % 2 else stone
	for x in [-2, 2]:
		for y in range(1, 6): cubes[Vector3i(x, 17 + y, -3)] = stone
		cubes[Vector3i(x, 23, -3)] = gold
	for x in range(-3, 4): cubes[Vector3i(x, 24, -3)] = stone if absi(x) < 3 else old
	cubes[Vector3i(0, 25, -3)] = gold
	cubes[Vector3i(0, 23, -3)] = lamp
	for q in [[-3, 1, 4], [3, 1, 2], [-3, 5, 3], [-3, 9, 1], [2, 9, 3]]:
		for y in range(1, q[2] + 1): put.call(q[0], y, q[1], stone)
		put.call(q[0], q[2] + 1, q[1], gold if q[2] > 2 else old)
	for q in [[-5, 0, lift], [5, 0, pink], [-2, 7, rose], [1, -8, lift], [-1, 10, rose], [5, -4, pink], [-5, 4, rose], [1, 6, pink], [-1, -10, lift], [-5, -3, pink]]: if top.has(Vector2i(q[0], q[1])): put.call(q[0], 1, q[1], q[2])
	return build(cubes, Vector3(0.5, 0, 0.5))

static func _moth() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var plate := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, wing: float) -> void:
		for q in [a, b, c, a, c, d]:
			st.set_color(col.srgb_to_linear())
			st.set_uv(Vector2(absf(q.x), wing))
			st.add_vertex(q)
	# large wings in layers, gold at the root and rose at the edge, with a round eye on each; long feelers
	var gold := Color(1.0, 0.86, 0.5); var pale := Color(1.0, 0.95, 0.82); var rose := Color(1.0, 0.52, 0.72); var deep := Color(0.72, 0.34, 0.78); var body := Color(0.34, 0.24, 0.42)
	for s in [-1.0, 1.0]:
		var rows := func(list: Array, col: Color, y: float, wing := 1.0) -> void: # a wing from the body outwards: [x, front, back]
			for i in list.size() - 1: plate.call(Vector3(s * list[i][0], y, list[i][1]), Vector3(s * list[i + 1][0], y, list[i + 1][1]), Vector3(s * list[i + 1][0], y, list[i + 1][2]), Vector3(s * list[i][0], y, list[i][2]), col, wing)
		rows.call([[0.03, -0.14, 0.02], [0.2, -0.32, 0.05], [0.44, -0.42, 0.02], [0.58, -0.38, -0.12]], rose, 0.0)
		rows.call([[0.04, -0.11, 0.0], [0.2, -0.26, 0.02], [0.4, -0.33, -0.03]], gold, 0.012)
		rows.call([[0.44, -0.42, -0.3], [0.58, -0.38, -0.28]], deep, 0.014)
		rows.call([[0.3, -0.22, -0.1], [0.4, -0.24, -0.12]], pale, 0.024)
		rows.call([[0.03, 0.0, 0.14], [0.2, 0.03, 0.34], [0.36, 0.03, 0.3], [0.42, 0.08, 0.2]], rose, -0.01)
		rows.call([[0.04, 0.02, 0.1], [0.2, 0.05, 0.24], [0.32, 0.07, 0.22]], gold, 0.004)
		rows.call([[0.2, 0.3, 0.5], [0.25, 0.3, 0.52]], deep, -0.012)
		rows.call([[0.02, -0.26, -0.23], [0.1, -0.4, -0.38], [0.16, -0.46, -0.42]], gold, 0.05, 0.0)
	for q in [[0.05, -0.24, -0.1], [0.06, -0.1, 0.06], [0.04, 0.06, 0.24]]: # head, chest and tail
		var c: Color = [body, pale, body][int(q[1] > -0.2) + int(q[1] > 0.0)]
		plate.call(Vector3(-q[0], 0.04, q[1]), Vector3(q[0], 0.04, q[1]), Vector3(q[0], 0.04, q[2]), Vector3(-q[0], 0.04, q[2]), c, 0.0)
		plate.call(Vector3(0, -q[0], q[1]), Vector3(0, 0.07, q[1]), Vector3(0, 0.07, q[2]), Vector3(0, -q[0], q[2]), c.darkened(0.15), 0.0)
	return st.commit()
