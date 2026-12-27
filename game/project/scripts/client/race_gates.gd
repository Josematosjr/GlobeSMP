class_name RaceGates
extends Node3D
## The gates of a race course. A gate is one mesh with two materials, dark metal and light; the next one to pass
## is amber, the one after it blue, the others are only hinted at. A gate that was just passed flashes green.

const NEXT := Color("#FFA63D")
const LATER := Color("#4FA8FF")
const GOOD := Color("#5CF29A")
var track: Race
var nodes: Array = []
var glow: Array = []
var flash := {} ## gate -> seconds left
var next := 0
var last := false ## the next one is the finish
var t := 0.0

func setup(r: Race) -> void:
	track = r
	for i in r.gates.size():
		var g: Dictionary = r.gates[i]
		var n := MeshInstance3D.new()
		n.mesh = _mesh(r.course.kind, r.kind.reach, i == 0)
		var metal := StandardMaterial3D.new()
		metal.vertex_color_use_as_albedo = true
		metal.vertex_color_is_srgb = true
		metal.roughness = 0.6
		var light := StandardMaterial3D.new()
		light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		light.vertex_color_use_as_albedo = true
		light.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		light.cull_mode = BaseMaterial3D.CULL_DISABLED
		n.set_surface_override_material(0, metal)
		n.set_surface_override_material(1, light)
		n.rotation.y = Race.turn_of(g.n)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		nodes.append(n)
		glow.append(light)

func passed(i: int) -> void: flash[i % nodes.size()] = 1.2

func step(dt: float, place: Callable) -> void:
	t += dt
	for i in nodes.size():
		var g: Dictionary = track.gates[i]
		var n: MeshInstance3D = nodes[i]
		n.position = place.call(g.p)
		var steps := posmod(i - next, nodes.size())
		var c := Color(LATER, 0.2)
		if flash.has(i):
			flash[i] -= dt
			c = Color(GOOD, clampf(flash[i], 0.2, 1.0))
			if flash[i] <= 0.0: flash.erase(i)
		elif steps == 0: c = Color(NEXT if not last else Color.WHITE, 0.8 + 0.2 * sin(t * 6.0))
		elif steps == 1: c = Color(LATER, 0.75)
		n.visible = steps < 4 or i == 0 or flash.has(i)
		glow[i].albedo_color = c

# ------------------------------------------------------------------ shapes
static var _made := {}
static func _mesh(kind: String, r: float, start: bool) -> ArrayMesh:
	var k := "%s %s" % [kind, start]
	if _made.has(k): return _made[k]
	var a := SurfaceTool.new()
	var b := SurfaceTool.new()
	a.begin(Mesh.PRIMITIVE_TRIANGLES)
	b.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark := Color("#2B3A66")
	var pale := Color("#8FA3C8")
	if kind == "air": # a ring of eight thick pieces that hangs in the air
		for i in 8:
			var w := TAU * (i + 0.5) / 8
			var at := Vector3(cos(w), sin(w), 0) * r
			var turn := Basis(Vector3.BACK, w)
			var half := r * tan(PI / 8)
			_box(a, at, turn, Vector3(1.1, half * 0.97, 1.5), pale if i % 2 else dark)
			_box(a, at + turn.x * 1.3, turn, Vector3(0.5, half * 0.45, 1.0), dark if i % 2 else pale)
			_box(b, at - turn.x * 1.25, turn, Vector3(0.22, half * 0.9, 0.9), Color.WHITE)
		if start: _flag(b, Vector3(0, r + 5.0, 0), 22, 3, 1.5)
	else: # two towers with a beam, or two buoys
		for s in [-1.0, 1.0]:
			var x: float = s * r
			if kind == "sea":
				_box(a, Vector3(x, 0.2, 0), Basis(Vector3.UP, PI / 4), Vector3(2.2, 0.9, 2.2), Color("#E2703A"))
				_box(a, Vector3(x, 0.2, 0), Basis(), Vector3(2.2, 0.85, 2.2), Color("#F4F1EA"))
			_box(a, Vector3(x, 1.0, 0), Basis(), Vector3(1.1, 5.0, 1.1), dark)
			_box(a, Vector3(x, 6.6, 0), Basis(), Vector3(0.8, 1.2, 0.8), pale)
			for y in 3: _box(b, Vector3(x - s * 1.15, 1.2 + y * 1.9, 0), Basis(), Vector3(0.1, 0.7, 0.55), Color.WHITE)
			_box(b, Vector3(x, 26.0, 0), Basis(), Vector3(0.16, 18.0, 0.16), Color(1, 1, 1, 0.35)) # seen from afar
		_box(a, Vector3(0, 8.3, 0), Basis(), Vector3(r + 0.8, 0.5, 0.6), dark)
		_box(b, Vector3(0, 7.65, 0), Basis(), Vector3(r - 0.6, 0.14, 0.4), Color.WHITE)
		if start: _flag(b, Vector3(0, 10.0, 0), 20, 2, 1.0)
		else: for s in [-1.0, 0.0, 1.0]: # which way it goes
			for q in [-1.0, 1.0]: _box(b, Vector3(s * 3.4, 9.7 + q * 0.0, 0) + Vector3(q * 0.55, 0, 0), Basis(Vector3.BACK, q * 0.75), Vector3(0.22, 0.95, 0.2), Color.WHITE)
	a.generate_normals()
	b.generate_normals()
	_made[k] = b.commit(a.commit())
	return _made[k]

static func _flag(st: SurfaceTool, at: Vector3, many: int, rows: int, size: float) -> void: ## black and white squares
	for x in many: for y in rows: _box(st, at + Vector3((x - (many - 1) / 2.0) * size, y * size, 0), Basis(), Vector3(size, size, 0.3) / 2, Color.WHITE if (x + y) % 2 else Color(0.03, 0.04, 0.08))

static func _box(st: SurfaceTool, at: Vector3, turn: Basis, half: Vector3, c: Color) -> void:
	for f in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.FORWARD, Vector3.RIGHT], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = n.cross(u)
		var q := [n + u + v, n + u - v, n - u - v, n - u + v].map(func(e): return at + turn * (e * half))
		st.set_color(c)
		for i in [0, 2, 1, 0, 3, 2]: st.add_vertex(q[i])
