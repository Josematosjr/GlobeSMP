class_name Vehicle
extends Node3D
## Ships, the rover, the submarine and the escape pod, in the official art style: chunky bevelled plates,
## light grey over dark, orange stripes, amber lamps and blue engines. Shapes are built once per kind and shared.

static var built := {} ## item -> {body, gear, wheel, jets, legs, wheels}
static var glow: ShaderMaterial

var kind := ""
var data := {}
var body: MeshInstance3D
var legs: MeshInstance3D
var near_r := 150.0
var wheels: Array[Node3D] = []
var plumes: MeshInstance3D
var lifts: MeshInstance3D
var prop: Node3D
var mast: Node3D
var gear := 1.0
var flames: Array[MeshInstance3D] = [] ## single jets, for the pod
var push := 0.0
var spin := 0.0

# ------------------------------------------------------------------ simple pieces, also used elsewhere
static func mat(c: Color, metal := 0.35, rough := 0.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m
static func glass() -> StandardMaterial3D:
	var m := mat(Color(0.35, 0.75, 0.9, 0.45), 0.3, 0.05)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

## Rounded hull from cross sections: [z, half width, half height, y centre]
static func loft(sec: Array, n := 20, power := 2.6) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var ring := func(s: Array, i: int) -> Vector3:
		var a := TAU * i / n
		var c := cos(a); var v := sin(a)
		return Vector3(signf(c) * pow(absf(c), 2.0 / power) * s[1], s[3] + signf(v) * pow(absf(v), 2.0 / power) * s[2], s[0])
	for k in sec.size() - 1:
		for i in n:
			var a: Vector3 = ring.call(sec[k], i)
			var b: Vector3 = ring.call(sec[k], (i + 1) % n)
			var c: Vector3 = ring.call(sec[k + 1], (i + 1) % n)
			var d: Vector3 = ring.call(sec[k + 1], i)
			for v in [a, c, b, a, d, c]: st.add_vertex(v)
	for e in [0, sec.size() - 1]:
		var mid := Vector3(0, sec[e][3], sec[e][0])
		for i in n:
			var a: Vector3 = ring.call(sec[e], i)
			var b: Vector3 = ring.call(sec[e], (i + 1) % n)
			for v in ([mid, a, b] if e == 0 else [mid, b, a]): st.add_vertex(v)
	st.index()
	st.generate_normals()
	return st.commit()

static func cyl(r1: float, r2: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r1; c.bottom_radius = r2; c.height = h; c.radial_segments = 20
	return c

func add(mesh: Mesh, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = m
	i.position = pos
	i.rotation = rot
	i.scale = scl
	add_child(i)
	return i

# ------------------------------------------------------------------ building
func build(item: String) -> Vehicle:
	kind = item
	data = Data.item(item).get("vehicle", {"kind": "pod"}) if item != "pod" else {"kind": "pod"}
	if item == "pod":
		_pod()
		return self
	if not built.has(item): built[item] = _shape(item)
	var s: Dictionary = built[item]
	near_r = 250.0 if item in ["ship_heron", "ship_pelican", "npc_barge", "npc_manta"] else 150.0
	body = _inst(s.body)
	body.visibility_range_end = near_r
	var far := _inst(s.far)
	far.visibility_range_begin = near_r
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if s.has("legs"):
		legs = _inst(s.legs)
		legs.visibility_range_end = near_r
	for w in s.get("wheels", []):
		var n := Node3D.new()
		n.position = w
		var m := _inst(s.wheel, n)
		if w.x < 0: m.rotation.y = PI
		wheels.append(n)
		add_child(n)
	if s.has("jets"): plumes = _flames(s, "jets")
	if s.has("lifts"): lifts = _flames(s, "lifts")
	if s.has("prop"):
		prop = Node3D.new()
		prop.position = s.prop_at
		_inst(s.prop, prop)
		add_child(prop)
	if s.has("mast"):
		mast = Node3D.new()
		mast.position = s.mast_at
		_inst(s.mast, mast)
		add_child(mast)
	thrust(0.0)
	return self

func _inst(m: Mesh, p: Node3D = null) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	(p if p else self).add_child(i)
	return i

func _flames(s: Dictionary, k: String) -> MeshInstance3D:
	if not s.has(k + "_mesh"): s[k + "_mesh"] = _beam_mesh(s[k], k == "lifts")
	var i := _inst(s[k + "_mesh"])
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3(-12, -14, -12), Vector3(24, 26, 60))
	return i

## One mesh with a flame at every [place, radius].
static func _beam_mesh(at: Array, down: bool) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var x := PackedInt32Array(); var u := PackedVector2Array(); var u2 := PackedVector2Array()
	const A := 10
	const R := [[0.0, 1.0], [0.06, 1.06], [0.3, 0.86], [1.0, 0.3]]
	for j in at:
		var o := v.size()
		for r in R:
			for i in A + 1:
				var a := TAU * i / A
				var d := Vector3(cos(a), 0, sin(a)) if down else Vector3(cos(a), sin(a), 0)
				v.append(j[0] + d * r[1] * j[1])
				n.append(d)
				u.append(Vector2(r[0], j[1]))
				u2.append(Vector2(float(down), 0))
		for k in R.size() - 1:
			for i in A:
				var a: int = o + k * (A + 1) + i
				x.append_array([a, a + 1, a + A + 2, a, a + A + 2, a + A + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_INDEX] = x; arr[Mesh.ARRAY_TEX_UV] = u; arr[Mesh.ARRAY_TEX_UV2] = u2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	if glow == null:
		glow = ShaderMaterial.new()
		glow.shader = preload("res://shaders/plume.gdshader")
	m.surface_set_material(0, glow)
	return m

static func _shape(item: String) -> Dictionary:
	var s := _parts(item)
	Hull.rough = true
	s.far = _parts(item).body
	Hull.rough = false
	if s.has("gear"):
		var h := Hull.new()
		for g in s.gear: h.join(s.leg, g[0], g[2])
		s.legs = h.mesh()
	return s

static func _parts(item: String) -> Dictionary:
	match item:
		"ship_heron": return _heron()
		"ship_pelican": return _pelican()
		"rover": return _rover()
		"otter": return _otter()
		"hovercraft": return _hover()
		"npc_barge": return TrafficShips.barge()
		"npc_dart": return TrafficShips.dart()
		"npc_manta": return TrafficShips.manta()
	return _wren()

## A square engine: dark housing, light collar, glowing throat. Returns where the exhaust starts.
static func _engine(h: Hull, at: Vector3, w: float, hgt: float, l: float, shell := Hull.DARK) -> void:
	h.loft([[at.z - l, w * 0.8, hgt * 0.8, at.y, at.x, 0.12], [at.z - l + 0.25, w, hgt, at.y, at.x, 0.14], [at.z - 0.45, w, hgt, at.y, at.x, 0.14]], shell)
	h.loft([[at.z - 0.6, w * 1.08, hgt * 1.08, at.y, at.x, 0.14], [at.z - 0.35, w * 1.08, hgt * 1.08, at.y, at.x, 0.14]], Hull.MID)
	h.loft([[at.z - 0.4, w * 0.9, hgt * 0.9, at.y, at.x, 0.12], [at.z - 0.02, w * 0.8, hgt * 0.8, at.y, at.x, 0.1]], Hull.BLACK)
	h.box(Vector3(at.x, at.y, at.z), Vector3(w * 0.6, hgt * 0.6, 0.05), Color(0.45, 0.8, 1.0), 0.0, Hull.GLOW)
	for i in 3: h.box(Vector3(at.x, at.y + hgt * 0.51, at.z - l + 0.5 + i * (l - 1.1) / 3.0), Vector3(w * 0.7, 0.05, 0.12), Hull.BLACK, 0.0)

static func _leg() -> Hull:
	var h := Hull.new()
	h.box(Vector3(0, 0.62, 0), Vector3(0.22, 0.9, 0.26), Hull.DARK, 0.04)
	h.box(Vector3(0, 0.36, 0), Vector3(0.15, 0.6, 0.17), Hull.LIGHT, 0.03)
	h.box(Vector3(0, 0.07, 0), Vector3(0.5, 0.14, 0.72), Hull.DARK, 0.05)
	h.box(Vector3(0, 0.15, 0), Vector3(0.34, 0.06, 0.4), Hull.ORANGE, 0.02)
	return h

## Interceptor: long nose, blue canopy, two raked fins, pods on the wing tips.
static func _wren() -> Dictionary:
	var h := Hull.new()
	# spine and nose
	h.loft([[-5.1, 0.7, 0.42, 1.12, 0, 0.12], [-4.75, 0.95, 0.56, 1.14, 0, 0.16]], Hull.LIGHT)
	h.box(Vector3(0, 1.12, -5.1), Vector3(0.52, 0.2, 0.06), Hull.BLUE, 0.0, Hull.GLOW)
	h.loft([[-4.72, 0.86, 0.48, 1.13, 0, 0.14], [-4.6, 0.86, 0.48, 1.13, 0, 0.14]], Hull.BLACK)
	h.loft([[-4.62, 1.02, 0.6, 1.15, 0, 0.18], [-2.9, 1.5, 0.86, 1.28, 0, 0.24], [-2.75, 1.5, 0.86, 1.28, 0, 0.24]], Hull.LIGHT)
	h.loft([[-2.78, 1.4, 0.76, 1.28, 0, 0.2], [-2.62, 1.42, 0.78, 1.29, 0, 0.2]], Hull.BLACK)
	h.loft([[-2.64, 1.62, 0.94, 1.31, 0, 0.26], [-0.4, 2.0, 1.12, 1.42, 0, 0.3], [2.4, 2.0, 1.12, 1.45, 0, 0.3], [3.5, 1.5, 0.9, 1.5, 0, 0.26]], Hull.MID)
	h.loft([[-4.2, 0.7, 0.3, 0.86], [-2.6, 1.15, 0.4, 0.86], [2.6, 1.4, 0.44, 0.88], [3.3, 0.9, 0.3, 1.0]], Hull.DARK)
	h.box(Vector3(0, 1.5, -3.9), Vector3(0.36, 0.1, 0.9), Hull.DARK, 0.03)
	# canopy
	h.loft([[-3.05, 0.6, 0.1, 1.72, 0, 0.04], [-2.2, 0.95, 0.62, 1.9, 0, 0.22], [-1.0, 1.08, 0.92, 2.02, 0, 0.28], [-0.1, 1.04, 0.92, 2.04, 0, 0.28]], Color("2f7fae"), Hull.GLASS)
	h.loft([[-2.24, 1.01, 0.68, 1.9, 0, 0.23], [-2.12, 1.03, 0.72, 1.91, 0, 0.23]], Hull.LIGHT)
	h.loft([[-1.12, 1.13, 0.96, 2.01, 0, 0.29], [-0.98, 1.14, 0.98, 2.02, 0, 0.29]], Hull.LIGHT)
	h.loft([[-0.22, 1.16, 1.0, 2.03, 0, 0.3], [0.35, 1.2, 1.0, 2.03, 0, 0.3], [0.45, 1.2, 0.98, 2.02, 0, 0.3]], Hull.ORANGE)
	h.loft([[0.42, 1.14, 0.94, 2.0, 0, 0.28], [1.7, 1.05, 0.74, 1.95, 0, 0.24], [3.0, 0.7, 0.4, 1.95, 0, 0.14]], Hull.LIGHT)
	h.box(Vector3(0, 2.38, 1.2), Vector3(0.3, 0.12, 1.1), Hull.DARK, 0.03)
	h.pair(func() -> void:
		# side plates, stripes and intakes
		h.box(Vector3(0.95, 1.4, -1.35), Vector3(0.26, 0.6, 1.8), Hull.LIGHT, 0.07)
		h.box(Vector3(1.05, 1.36, -1.55), Vector3(0.16, 0.16, 1.1), Hull.ORANGE, 0.02)
		h.box(Vector3(0.72, 1.3, -3.5), Vector3(0.12, 0.2, 1.0), Hull.ORANGE, 0.02)
		h.loft([[-0.5, 0.5, 0.72, 1.35, 1.15, 0.1], [0.1, 0.66, 0.9, 1.4, 1.18, 0.12], [2.2, 0.7, 0.96, 1.45, 1.18, 0.14]], Hull.LIGHT)
		h.box(Vector3(1.16, 1.36, -0.5), Vector3(0.34, 0.5, 0.06), Hull.BLACK, 0.0)
		h.lamp(Vector3(1.54, 1.52, 0.75), Vector3(0.05, 0.12, 0.7))
		# wing: dark core with light plates on top
		h.slab(Vector3(1.2, 1.42, -0.1), Vector3(1.2, 1.42, 2.6), 0.13, Vector3(3.95, 1.24, 1.05), Vector3(3.95, 1.24, 2.75), 0.09, Hull.DARK)
		h.slab(Vector3(1.35, 1.6, 0.12), Vector3(1.35, 1.6, 1.45), 0.06, Vector3(3.6, 1.4, 1.05), Vector3(3.6, 1.4, 1.8), 0.05, Hull.LIGHT)
		h.slab(Vector3(1.35, 1.59, 1.58), Vector3(1.35, 1.59, 2.42), 0.05, Vector3(3.6, 1.39, 1.9), Vector3(3.6, 1.39, 2.6), 0.04, Hull.MID)
		h.slab(Vector3(2.7, 1.52, 0.72), Vector3(2.7, 1.52, 1.62), 0.035, Vector3(3.1, 1.485, 0.86), Vector3(3.1, 1.485, 1.7), 0.035, Hull.ORANGE)
		h.box(Vector3(2.3, 1.18, 1.35), Vector3(0.9, 0.22, 1.1), Hull.DARK, 0.05)
		# wing tip pod
		h.loft([[-0.2, 0.34, 0.4, 1.22, 4.18, 0.08], [0.15, 0.52, 0.62, 1.24, 4.18, 0.1], [0.75, 0.52, 0.62, 1.24, 4.18, 0.1]], Hull.ORANGE)
		h.loft([[0.74, 0.46, 0.56, 1.24, 4.18, 0.08], [0.84, 0.46, 0.56, 1.24, 4.18, 0.08]], Hull.BLACK)
		h.loft([[0.84, 0.54, 0.66, 1.24, 4.18, 0.1], [2.7, 0.54, 0.66, 1.24, 4.18, 0.1], [3.05, 0.4, 0.46, 1.24, 4.18, 0.08]], Hull.LIGHT)
		h.lamp(Vector3(4.18, 1.22, -0.21), Vector3(0.22, 0.24, 0.04))
		h.box(Vector3(4.18, 1.62, 1.8), Vector3(0.18, 0.24, 1.1), Hull.MID, 0.05)
		h.lamp(Vector3(4.18, 1.24, 3.06), Vector3(0.2, 0.2, 0.04), Color(1.0, 0.25, 0.15))
		# raked fin
		h.slab(Vector3(1.05, 1.9, 1.5), Vector3(1.05, 1.9, 3.4), 0.1, Vector3(1.62, 3.05, 2.9), Vector3(1.62, 3.05, 3.9), 0.07, Hull.LIGHT, Vector3(0.9, -0.42, 0))
		h.slab(Vector3(1.47, 2.7, 2.52), Vector3(1.47, 2.7, 3.76), 0.11, Vector3(1.64, 3.08, 2.95), Vector3(1.64, 3.08, 3.93), 0.09, Hull.ORANGE, Vector3(0.9, -0.42, 0))
		_engine(h, Vector3(1.02, 1.5, 4.55), 1.02, 0.96, 2.3))
	return {"body": h.mesh(), "leg": _leg(), "gear": [[Vector3(0, 0, -2.9), 0.75, 0.85], [Vector3(1.25, 0, 1.7), 0.85, 0.95], [Vector3(-1.25, 0, 1.7), 0.85, 0.95]],
		"jets": [[Vector3(1.02, 1.5, 4.56), 0.36], [Vector3(-1.02, 1.5, 4.56), 0.36]],
		"lifts": [[Vector3(0, 0.72, -2.4), 0.26], [Vector3(2.3, 1.06, 1.35), 0.32], [Vector3(-2.3, 1.06, 1.35), 0.32]]}

## Explorer: heavy shoulders, sensor nose, dorsal turret, broad wings with engine blocks.
static func _heron() -> Dictionary:
	var h := Hull.new()
	h.loft([[-6.9, 1.35, 0.72, 1.5, 0, 0.2], [-6.5, 1.5, 0.86, 1.52, 0, 0.22]], Hull.DARK)
	h.box(Vector3(0, 1.5, -6.92), Vector3(1.0, 0.4, 0.08), Hull.BLUE, 0.0, Hull.GLOW)
	h.pair(func() -> void: h.lamp(Vector3(0.76, 1.52, -6.62), Vector3(0.06, 0.26, 0.26), Hull.BLUE))
	h.loft([[-6.5, 1.45, 0.8, 1.52, 0, 0.2], [-6.35, 1.45, 0.8, 1.52, 0, 0.2]], Hull.BLACK)
	h.loft([[-6.38, 1.6, 0.95, 1.55, 0, 0.26], [-4.3, 2.3, 1.45, 1.75, 0, 0.36]], Hull.MID)
	h.loft([[-4.32, 2.2, 1.35, 1.75, 0, 0.3], [-4.1, 2.2, 1.35, 1.76, 0, 0.3]], Hull.BLACK)
	h.loft([[-4.12, 2.5, 1.6, 1.8, 0, 0.4], [-1.6, 3.0, 2.0, 1.95, 0, 0.45], [-1.5, 3.0, 2.0, 1.95, 0, 0.45]], Hull.LIGHT)
	h.loft([[-1.52, 2.8, 1.85, 1.95, 0, 0.4], [-1.3, 2.8, 1.85, 1.95, 0, 0.4]], Hull.BLACK)
	h.loft([[-1.32, 3.2, 2.15, 2.0, 0, 0.5], [3.2, 3.2, 2.2, 2.05, 0, 0.5], [4.6, 2.5, 1.7, 2.1, 0, 0.4]], Hull.MID)
	h.loft([[-5.4, 1.1, 0.4, 1.0], [-3.8, 1.8, 0.5, 0.98], [3.4, 2.2, 0.6, 0.95], [4.4, 1.6, 0.4, 1.1]], Hull.DARK)
	# canopy
	h.loft([[-5.4, 0.9, 0.1, 2.0, 0, 0.04], [-4.4, 1.4, 0.7, 2.35, 0, 0.26], [-3.2, 1.6, 1.0, 2.55, 0, 0.34], [-2.3, 1.55, 1.0, 2.62, 0, 0.34]], Color("2b5f80"), Hull.GLASS)
	for q in [[-4.5, 1.46, 0.74, 2.34], [-3.3, 1.66, 1.03, 2.54]]: h.loft([[q[0], q[1], q[2], q[3], 0, 0.3], [q[0] + 0.16, q[1] + 0.03, q[2] + 0.04, q[3] + 0.01, 0, 0.3]], Hull.DARK)
	h.box(Vector3(0, 3.02, -3.3), Vector3(0.2, 0.12, 2.0), Hull.DARK, 0.03)
	h.loft([[-2.42, 1.8, 1.12, 2.62, 0, 0.36], [-1.2, 2.0, 1.16, 2.7, 0, 0.36], [1.4, 1.9, 0.9, 2.8, 0, 0.3]], Hull.LIGHT)
	# dorsal turret
	h.box(Vector3(0, 3.36, 0.6), Vector3(1.5, 0.3, 1.9), Hull.DARK, 0.08)
	h.loft([[-0.35, 0.9, 0.7, 3.75, 0, 0.12], [0.0, 1.3, 0.95, 3.85, 0, 0.18], [1.5, 1.3, 0.95, 3.85, 0, 0.18], [1.8, 1.0, 0.7, 3.8, 0, 0.14]], Hull.MID)
	h.box(Vector3(0, 3.78, -0.36), Vector3(0.6, 0.42, 0.08), Color("2f6d92"), 0.0, Hull.GLASS)
	h.loft([[0.5, 1.36, 1.0, 3.86, 0, 0.2], [0.95, 1.36, 1.0, 3.86, 0, 0.2]], Hull.ORANGE)
	h.box(Vector3(0.4, 4.5, 1.3), Vector3(0.07, 0.5, 0.07), Hull.DARK, 0.0)
	h.pair(func() -> void:
		# cheek boxes with lamps
		h.loft([[-4.5, 0.6, 0.6, 1.35, 1.35, 0.1], [-4.1, 0.95, 0.85, 1.4, 1.4, 0.12], [-2.2, 1.0, 0.95, 1.45, 1.5, 0.14]], Hull.MID)
		h.lamp(Vector3(1.4, 1.52, -4.34), Vector3(0.5, 0.12, 0.24))
		h.lamp(Vector3(1.9, 1.3, -3.4), Vector3(0.05, 0.16, 0.8))
		h.box(Vector3(1.82, 1.75, -3.2), Vector3(0.26, 0.1, 1.5), Hull.ORANGE, 0.02)
		# shoulders
		h.loft([[-1.6, 0.9, 1.1, 2.2, 1.7, 0.18], [-1.1, 1.2, 1.5, 2.25, 1.75, 0.22], [2.4, 1.2, 1.5, 2.3, 1.75, 0.22], [3.4, 0.8, 1.0, 2.2, 1.65, 0.18]], Hull.LIGHT)
		h.box(Vector3(1.8, 3.02, 0.8), Vector3(0.7, 0.1, 1.9), Hull.ORANGE, 0.03)
		h.box(Vector3(1.8, 3.05, 2.2), Vector3(0.6, 0.1, 0.5), Hull.DARK, 0.02)
		h.lamp(Vector3(2.36, 2.45, -0.3), Vector3(0.05, 0.14, 0.9))
		# wing
		h.slab(Vector3(2.1, 1.9, -0.7), Vector3(2.1, 1.9, 3.2), 0.24, Vector3(5.3, 1.75, 0.4), Vector3(5.3, 1.75, 3.3), 0.18, Hull.DARK)
		h.slab(Vector3(2.35, 2.2, -0.45), Vector3(2.35, 2.2, 1.6), 0.09, Vector3(5.0, 2.0, 0.45), Vector3(5.0, 2.0, 1.8), 0.08, Hull.LIGHT)
		h.slab(Vector3(2.35, 2.19, 1.75), Vector3(2.35, 2.19, 3.0), 0.08, Vector3(5.0, 1.99, 1.95), Vector3(5.0, 1.99, 3.1), 0.07, Hull.MID)
		h.slab(Vector3(2.5, 2.24, -0.52), Vector3(2.5, 2.24, -0.2), 0.08, Vector3(4.95, 2.04, 0.36), Vector3(4.95, 2.04, 0.66), 0.07, Hull.ORANGE)
		h.lamp(Vector3(3.3, 1.86, -0.32), Vector3(0.2, 0.2, 0.12))
		h.box(Vector3(3.6, 1.5, 1.4), Vector3(1.4, 0.3, 1.6), Hull.DARK, 0.06)
		# wing block
		h.loft([[-0.5, 0.8, 0.8, 1.8, 5.75, 0.12], [-0.1, 1.05, 1.05, 1.82, 5.75, 0.16], [0.7, 1.05, 1.05, 1.82, 5.75, 0.16]], Hull.MID)
		h.lamp(Vector3(5.75, 1.8, -0.52), Vector3(0.5, 0.46, 0.06))
		h.loft([[0.68, 0.92, 0.92, 1.82, 5.75, 0.12], [0.84, 0.92, 0.92, 1.82, 5.75, 0.12]], Hull.BLACK)
		h.loft([[0.82, 1.1, 1.1, 1.84, 5.75, 0.16], [2.2, 1.1, 1.1, 1.84, 5.75, 0.16]], Hull.LIGHT)
		h.loft([[2.18, 1.14, 1.14, 1.84, 5.75, 0.16], [2.5, 1.14, 1.14, 1.84, 5.75, 0.16]], Hull.ORANGE)
		_engine(h, Vector3(5.75, 1.84, 4.3), 0.95, 0.95, 1.8)
		h.slab(Vector3(5.9, 2.35, 1.2), Vector3(5.9, 2.35, 2.9), 0.09, Vector3(6.1, 3.15, 2.2), Vector3(6.1, 3.15, 3.2), 0.07, Hull.LIGHT, Vector3(1, -0.2, 0))
		_engine(h, Vector3(1.15, 2.1, 6.4), 1.5, 1.4, 2.6))
	return {"body": h.mesh(), "leg": _leg(), "gear": [[Vector3(0, 0, -4.4), 0.9, 1.15], [Vector3(2.3, 0, 2.4), 1.0, 1.3], [Vector3(-2.3, 0, 2.4), 1.0, 1.3]],
		"jets": [[Vector3(1.15, 2.1, 6.42), 0.54], [Vector3(-1.15, 2.1, 6.42), 0.54], [Vector3(5.75, 1.84, 4.32), 0.34], [Vector3(-5.75, 1.84, 4.32), 0.34]],
		"lifts": [[Vector3(0, 0.78, -3.6), 0.36], [Vector3(3.6, 1.34, 1.4), 0.5], [Vector3(-3.6, 1.34, 1.4), 0.5]]}

## Hauler: a long box of a ship with a raised bridge, orange containers and four engines.
static func _pelican() -> Dictionary:
	var h := Hull.new()
	# nose block
	h.loft([[-9.4, 2.2, 1.8, 2.2, 0, 0.25], [-9.1, 2.6, 2.2, 2.2, 0, 0.3], [-7.6, 2.7, 2.3, 2.25, 0, 0.32]], Hull.LIGHT)
	h.box(Vector3(0, 2.2, -9.42), Vector3(1.3, 1.1, 0.1), Hull.BLACK, 0.02)
	h.box(Vector3(0, 2.2, -9.47), Vector3(1.0, 0.8, 0.06), Hull.DARK, 0.0)
	h.loft([[-7.62, 2.4, 2.0, 2.25, 0, 0.25], [-7.35, 2.4, 2.0, 2.25, 0, 0.25]], Hull.BLACK)
	h.loft([[-7.38, 2.9, 2.5, 2.3, 0, 0.36], [-3.0, 3.1, 2.6, 2.35, 0, 0.36]], Hull.MID)
	h.loft([[-3.02, 2.8, 2.3, 2.35, 0, 0.3], [-2.75, 2.8, 2.3, 2.35, 0, 0.3]], Hull.BLACK)
	h.loft([[-2.78, 3.4, 2.7, 2.4, 0, 0.4], [6.4, 3.4, 2.7, 2.4, 0, 0.4], [7.4, 2.8, 2.2, 2.4, 0, 0.36]], Hull.MID)
	h.loft([[-8.6, 1.6, 0.4, 1.05], [-7.0, 2.2, 0.6, 1.0], [6.0, 2.6, 0.7, 0.98], [7.0, 1.8, 0.5, 1.1]], Hull.DARK)
	h.box(Vector3(0, 3.52, -7.9), Vector3(1.5, 0.3, 1.8), Hull.DARK, 0.07)
	h.box(Vector3(0, 3.7, -8.2), Vector3(0.7, 0.2, 0.7), Hull.MID, 0.05)
	# bridge
	h.loft([[-6.2, 1.4, 0.12, 3.6, 0, 0.05], [-5.6, 1.9, 0.9, 3.95, 0, 0.26], [-4.6, 2.1, 1.25, 4.1, 0, 0.32], [-3.9, 2.1, 1.25, 4.1, 0, 0.32]], Color("2b5f80"), Hull.GLASS)
	h.loft([[-5.7, 1.98, 0.95, 3.94, 0, 0.27], [-5.52, 2.02, 1.0, 3.96, 0, 0.28]], Hull.LIGHT)
	h.loft([[-4.7, 2.18, 1.3, 4.1, 0, 0.33], [-4.52, 2.18, 1.3, 4.1, 0, 0.33]], Hull.LIGHT)
	h.loft([[-4.0, 2.4, 1.45, 4.1, 0, 0.36], [-2.4, 2.4, 1.45, 4.1, 0, 0.36], [-2.1, 2.1, 1.2, 4.0, 0, 0.3]], Hull.LIGHT)
	h.loft([[-3.4, 2.46, 1.5, 4.1, 0, 0.36], [-3.0, 2.46, 1.5, 4.1, 0, 0.36]], Hull.ORANGE)
	h.box(Vector3(0.7, 5.2, -2.7), Vector3(0.08, 0.9, 0.08), Hull.DARK, 0.0)
	h.lamp(Vector3(0.7, 5.68, -2.7), Vector3(0.12, 0.1, 0.12), Color(1.0, 0.3, 0.2))
	# containers on the back
	for z in 3:
		for x in 2:
			var at := Vector3(-0.78 + x * 1.56, 4.42, -0.95 + z * 1.95)
			h.box(at, Vector3(1.46, 1.3, 1.82), Hull.ORANGE if (x + z) % 3 != 1 else Color("c9c3b4"), 0.07)
			for r in 3: h.box(at + Vector3(0, 0, -0.55 + r * 0.55), Vector3(1.52, 1.35, 0.08), Color("a8540f") if (x + z) % 3 != 1 else Hull.MID, 0.0)
	h.box(Vector3(0, 3.78, 1.0), Vector3(3.3, 0.14, 6.2), Hull.DARK, 0.03)
	# engine block tower
	h.loft([[4.9, 2.4, 1.5, 4.3, 0, 0.3], [5.3, 2.9, 2.0, 4.4, 0, 0.36], [7.4, 2.9, 2.0, 4.4, 0, 0.36], [7.8, 2.4, 1.6, 4.3, 0, 0.3]], Hull.MID)
	h.loft([[5.9, 2.98, 2.08, 4.4, 0, 0.38], [6.4, 2.98, 2.08, 4.4, 0, 0.38]], Hull.ORANGE)
	h.box(Vector3(0, 5.55, 6.2), Vector3(1.4, 0.4, 1.6), Hull.DARK, 0.1)
	h.pair(func() -> void:
		h.lamp(Vector3(1.12, 2.2, -9.24), Vector3(0.16, 1.2, 0.1))
		h.box(Vector3(1.36, 3.1, -8.4), Vector3(0.12, 0.3, 1.2), Hull.ORANGE, 0.02)
		# side modules
		h.loft([[-7.1, 0.7, 1.6, 2.4, 1.6, 0.12], [-6.8, 0.95, 1.9, 2.42, 1.66, 0.16], [-3.4, 0.95, 1.9, 2.42, 1.66, 0.16]], Hull.LIGHT)
		h.box(Vector3(2.12, 2.4, -5.1), Vector3(0.1, 0.9, 2.3), Hull.DARK, 0.02)
		for i in 3: h.lamp(Vector3(2.17, 2.55, -5.85 + i * 0.75), Vector3(0.05, 0.34, 0.4))
		h.box(Vector3(2.14, 1.82, -5.1), Vector3(0.1, 0.16, 2.6), Hull.ORANGE, 0.0)
		h.loft([[-2.4, 0.9, 1.8, 2.4, 1.85, 0.16], [-2.0, 1.2, 2.2, 2.45, 1.95, 0.2], [2.6, 1.2, 2.2, 2.45, 1.95, 0.2], [3.0, 1.0, 1.9, 2.45, 1.9, 0.18]], Hull.LIGHT)
		h.box(Vector3(2.56, 2.7, 0.3), Vector3(0.1, 0.24, 3.4), Hull.ORANGE, 0.02)
		h.lamp(Vector3(2.58, 2.1, -0.6), Vector3(0.05, 0.16, 1.4))
		# stub wing
		h.slab(Vector3(2.4, 2.2, 1.4), Vector3(2.4, 2.2, 5.8), 0.36, Vector3(5.8, 2.1, 2.4), Vector3(5.8, 2.1, 5.8), 0.3, Hull.DARK)
		h.slab(Vector3(2.7, 2.64, 1.65), Vector3(2.7, 2.64, 3.8), 0.1, Vector3(5.6, 2.48, 2.5), Vector3(5.6, 2.48, 4.0), 0.09, Hull.LIGHT)
		h.slab(Vector3(2.7, 2.63, 3.95), Vector3(2.7, 2.63, 5.6), 0.09, Vector3(5.6, 2.47, 4.15), Vector3(5.6, 2.47, 5.6), 0.08, Hull.LIGHT)
		h.slab(Vector3(4.7, 2.62, 2.2), Vector3(4.7, 2.62, 5.5), 0.06, Vector3(5.2, 2.6, 2.35), Vector3(5.2, 2.6, 5.5), 0.06, Hull.ORANGE)
		h.lamp(Vector3(3.6, 2.12, 1.62), Vector3(0.24, 0.34, 0.2))
		h.box(Vector3(4.2, 1.7, 3.8), Vector3(1.9, 0.4, 2.2), Hull.DARK, 0.08)
		h.loft([[1.5, 1.2, 1.3, 2.15, 6.4, 0.16], [1.9, 1.5, 1.6, 2.17, 6.4, 0.2], [3.0, 1.5, 1.6, 2.17, 6.4, 0.2]], Hull.MID)
		h.lamp(Vector3(6.4, 2.15, 1.48), Vector3(0.7, 0.8, 0.08))
		h.loft([[2.98, 1.56, 1.66, 2.17, 6.4, 0.2], [5.0, 1.56, 1.66, 2.17, 6.4, 0.2]], Hull.LIGHT)
		h.loft([[4.4, 1.62, 1.72, 2.17, 6.4, 0.2], [4.8, 1.62, 1.72, 2.17, 6.4, 0.2]], Hull.ORANGE)
		_engine(h, Vector3(6.4, 2.17, 7.2), 1.35, 1.35, 2.3)
		_engine(h, Vector3(1.25, 2.35, 9.1), 1.8, 1.8, 2.7))
	return {"body": h.mesh(), "leg": _leg(), "gear": [[Vector3(0.9, 0, -6.6), 0.95, 1.25], [Vector3(-0.9, 0, -6.6), 0.95, 1.25], [Vector3(2.6, 0, 3.0), 1.1, 1.6], [Vector3(-2.6, 0, 3.0), 1.1, 1.6]],
		"jets": [[Vector3(1.25, 2.35, 9.12), 0.66], [Vector3(-1.25, 2.35, 9.12), 0.66], [Vector3(6.4, 2.17, 7.22), 0.48], [Vector3(-6.4, 2.17, 7.22), 0.48]],
		"lifts": [[Vector3(0, 0.75, -6.0), 0.5], [Vector3(4.2, 1.48, 3.8), 0.66], [Vector3(-4.2, 1.48, 3.8), 0.66]]}

## Six fat wheels, a white cab with a sloped nose, orange flanks and a camera mast.
static func _rover() -> Dictionary:
	var h := Hull.new()
	h.loft([[-2.35, 1.5, 0.4, 1.0, 0, 0.1], [-2.1, 1.75, 0.5, 1.0, 0, 0.12], [2.2, 1.7, 0.5, 1.0, 0, 0.12]], Hull.DARK)
	h.loft([[-2.5, 1.9, 0.34, 1.12, 0, 0.08], [-2.25, 2.05, 0.46, 1.16, 0, 0.1], [-2.0, 2.05, 0.46, 1.18, 0, 0.1]], Color("8f8470"))
	h.pair(func() -> void:
		h.lamp(Vector3(0.68, 1.15, -2.5), Vector3(0.42, 0.26, 0.08), Color(1.0, 0.82, 0.42)))
	h.box(Vector3(0, 1.14, -2.5), Vector3(0.7, 0.16, 0.06), Hull.BLACK, 0.0)
	# cab
	h.loft([[-2.2, 1.9, 0.36, 1.42, 0, 0.1], [-1.1, 2.0, 1.0, 1.72, 0, 0.16], [0.3, 2.0, 1.12, 1.78, 0, 0.2]], Hull.LIGHT)
	h.slab(Vector3(-0.72, 1.66, -2.0), Vector3(-0.72, 2.24, -1.06), 0.03, Vector3(0.72, 1.66, -2.0), Vector3(0.72, 2.24, -1.06), 0.03, Color("24323f"), Vector3(0, 0.85, -0.52), Hull.GLASS)
	h.loft([[-0.95, 1.4, 0.2, 2.36, 0, 0.08], [-0.6, 1.5, 0.46, 2.46, 0, 0.1], [0.5, 1.5, 0.46, 2.46, 0, 0.1]], Hull.LIGHT)
	h.box(Vector3(0, 2.48, -0.83), Vector3(1.16, 0.24, 0.1), Color("24323f"), 0.02, Hull.GLASS)
	h.box(Vector3(0, 2.72, 0.1), Vector3(1.0, 0.08, 0.7), Hull.MID, 0.02)
	# body
	h.loft([[0.28, 1.8, 0.95, 1.72, 0, 0.12], [0.45, 1.8, 0.95, 1.72, 0, 0.12]], Hull.BLACK)
	h.loft([[0.42, 2.06, 1.1, 1.8, 0, 0.18], [2.2, 2.06, 1.0, 1.78, 0, 0.18], [2.45, 1.8, 0.8, 1.76, 0, 0.14]], Hull.LIGHT)
	h.box(Vector3(0, 2.4, 1.4), Vector3(1.3, 0.16, 1.4), Hull.DARK, 0.04)
	h.pair(func() -> void:
		h.box(Vector3(1.03, 1.52, -0.75), Vector3(0.08, 0.3, 1.7), Hull.ORANGE, 0.02)
		h.box(Vector3(1.04, 2.0, 1.35), Vector3(0.1, 0.24, 1.9), Hull.ORANGE, 0.02)
		h.box(Vector3(1.05, 1.62, 1.2), Vector3(0.08, 0.42, 1.0), Hull.DARK, 0.02)
		h.box(Vector3(1.01, 1.98, -0.42), Vector3(0.06, 0.42, 0.72), Color("24323f"), 0.0, Hull.GLASS)
		h.lamp(Vector3(1.09, 1.72, 2.05), Vector3(0.05, 0.14, 0.24))
		h.lamp(Vector3(0.62, 1.7, 2.46), Vector3(0.3, 0.16, 0.05), Color(1.0, 0.2, 0.1))
		h.box(Vector3(0.84, 2.62, -0.35), Vector3(0.18, 0.2, 0.26), Hull.ORANGE, 0.03)
		# suspension arms and mudguards
		for z in [-1.55, 0.15, 1.75]:
			h.box(Vector3(1.05, 0.84, z), Vector3(0.6, 0.18, 0.24), Hull.BLACK, 0.03)
			h.box(Vector3(1.42, 1.24, z), Vector3(0.62, 0.08, 1.02), Hull.MID, 0.02))
	var w := Hull.new()
	w.drum(Vector3(0.0, 0, 0), Vector3.RIGHT, 0.52, 0.52, 12, Hull.BLACK)
	for i in 12:
		w.t = Transform3D(Basis(Vector3.RIGHT, TAU * (i + 0.5) / 12), Vector3.ZERO)
		w.box(Vector3(-0.13 if i % 2 else 0.13, 0.54, 0), Vector3(0.3, 0.12, 0.17), Color("2a2a33"), 0.02)
	w.t = Transform3D()
	w.drum(Vector3(0.25, 0, 0), Vector3.RIGHT, 0.34, 0.08, 8, Hull.LIGHT)
	w.drum(Vector3(0.28, 0, 0), Vector3.RIGHT, 0.24, 0.08, 8, Hull.DARK)
	w.drum(Vector3(0.31, 0, 0), Vector3.RIGHT, 0.09, 0.1, 6, Hull.ORANGE)
	for i in 4:
		w.t = Transform3D(Basis(Vector3.RIGHT, TAU * i / 4.0), Vector3.ZERO)
		w.box(Vector3(0.31, 0.17, 0), Vector3(0.05, 0.2, 0.07), Hull.MID, 0.0)
	var m := Hull.new()
	m.box(Vector3(0, 0.28, 0), Vector3(0.14, 0.56, 0.14), Hull.DARK, 0.02)
	m.box(Vector3(0, 0.6, 0), Vector3(0.34, 0.14, 0.3), Hull.BLACK, 0.03)
	m.pair(func() -> void:
		m.box(Vector3(0.36, 0.72, 0), Vector3(0.52, 0.42, 0.46), Hull.LIGHT, 0.05)
		m.box(Vector3(0.36, 0.72, -0.23), Vector3(0.36, 0.28, 0.05), Hull.BLACK, 0.0)
		m.box(Vector3(0.36, 0.72, -0.26), Vector3(0.16, 0.16, 0.03), Color("2f6d92"), 0.0, Hull.GLASS))
	m.box(Vector3(0, 1.1, 0.1), Vector3(0.06, 0.9, 0.06), Hull.DARK, 0.0)
	m.box(Vector3(0, 1.56, 0.1), Vector3(0.36, 0.16, 0.16), Hull.MID, 0.03)
	var at := []
	for z in [-1.55, 0.15, 1.75]: for x in [1.42, -1.42]: at.append(Vector3(x, 0.6, z))
	return {"body": h.mesh(), "wheel": w.mesh(), "wheels": at, "mast": m.mesh(), "mast_at": Vector3(0, 2.44, 0.95)}

## Low and wide: a rubber skirt all around, an orange nose, a small glass cabin and two fans at the back.
static func _hover() -> Dictionary:
	var h := Hull.new()
	# skirt and deck
	h.loft([[-2.5, 1.5, 0.3, 0.42, 0, 0.1], [-2.15, 2.5, 0.46, 0.42, 0, 0.16], [-1.5, 3.1, 0.5, 0.42, 0, 0.18], [2.0, 3.1, 0.5, 0.42, 0, 0.18], [2.4, 2.7, 0.4, 0.42, 0, 0.16]], Hull.BLACK)
	h.loft([[-2.42, 1.3, 0.16, 0.74, 0, 0.05], [-2.0, 2.3, 0.26, 0.76, 0, 0.08], [-1.4, 2.9, 0.28, 0.76, 0, 0.08], [2.0, 2.9, 0.28, 0.76, 0, 0.08], [2.3, 2.5, 0.2, 0.76, 0, 0.06]], Hull.DARK)
	for i in 5: h.box(Vector3(0, 0.42, -1.1 + i * 0.75), Vector3(3.16, 0.4, 0.1), Color("2f2e3a"), 0.0)
	# nose
	h.loft([[-2.3, 0.9, 0.2, 0.9, 0, 0.06], [-1.9, 1.5, 0.42, 1.0, 0, 0.12], [-0.9, 1.8, 0.72, 1.14, 0, 0.18]], Hull.ORANGE)
	h.box(Vector3(0, 1.3, -1.6), Vector3(0.34, 0.1, 0.9), Hull.LIGHT, 0.03)
	h.box(Vector3(0, 0.94, -2.3), Vector3(0.6, 0.08, 0.05), Hull.BLACK, 0.0)
	# cabin
	h.loft([[-1.35, 1.2, 0.12, 1.42, 0, 0.05], [-0.75, 1.5, 0.66, 1.62, 0, 0.2], [0.35, 1.5, 0.74, 1.66, 0, 0.22]], Color("2f7fae"), Hull.GLASS)
	h.loft([[-0.84, 1.56, 0.7, 1.62, 0, 0.21], [-0.7, 1.58, 0.74, 1.63, 0, 0.22]], Hull.LIGHT)
	h.loft([[0.22, 1.62, 0.84, 1.62, 0, 0.22], [0.5, 1.62, 0.84, 1.62, 0, 0.22], [1.3, 1.4, 0.6, 1.44, 0, 0.16]], Hull.LIGHT)
	h.loft([[0.3, 1.66, 0.88, 1.62, 0, 0.22], [0.42, 1.66, 0.88, 1.62, 0, 0.22]], Hull.ORANGE)
	h.loft([[-0.95, 1.75, 0.6, 1.1, 0, 0.12], [1.5, 1.75, 0.6, 1.1, 0, 0.12]], Hull.MID)
	h.box(Vector3(0.4, 2.2, 0.6), Vector3(0.05, 0.5, 0.05), Hull.DARK, 0.0)
	h.pair(func() -> void:
		h.lamp(Vector3(0.62, 0.98, -2.02), Vector3(0.3, 0.16, 0.1), Color(1.0, 0.82, 0.42))
		# side boxes, rails and lifters
		h.box(Vector3(1.16, 1.0, 0.1), Vector3(0.5, 0.34, 1.9), Hull.LIGHT, 0.07)
		h.box(Vector3(1.42, 1.0, 0.1), Vector3(0.05, 0.14, 1.5), Hull.ORANGE, 0.0)
		h.lamp(Vector3(1.43, 0.78, -0.9), Vector3(0.05, 0.08, 0.5), Color(0.36, 0.88, 1.0))
		h.lamp(Vector3(1.43, 0.78, 1.0), Vector3(0.05, 0.08, 0.5), Color(0.36, 0.88, 1.0))
		# fan in a ring
		h.box(Vector3(0.78, 1.15, 1.75), Vector3(0.3, 0.6, 0.5), Hull.DARK, 0.05)
		for i in 10:
			var a := TAU * i / 10.0
			h.t = Transform3D(Basis(Vector3.BACK, a), Vector3(0.78, 1.55, 1.95))
			h.box(Vector3(0, 0.62, 0), Vector3(0.42, 0.1, 0.62), Hull.LIGHT if i % 5 else Hull.ORANGE, 0.02)
		for i in 3:
			h.t = Transform3D(Basis(Vector3.BACK, TAU * i / 3.0), Vector3(0.78, 1.55, 2.0))
			h.slab(Vector3(-0.06, 0.05, -0.05), Vector3(0.06, 0.05, 0.05), 0.02, Vector3(-0.14, 0.56, -0.08), Vector3(0.14, 0.56, 0.08), 0.02, Hull.MID, Vector3(0.5, 0, 1))
		h.t = Transform3D()
		h.drum(Vector3(0.78, 1.55, 1.98), Vector3.BACK, 0.16, 0.3, 8, Hull.DARK)
		h.box(Vector3(0.78, 1.55, 2.42), Vector3(0.06, 1.0, 0.36), Hull.ORANGE, 0.02)
		h.lamp(Vector3(1.2, 0.8, 2.34), Vector3(0.28, 0.1, 0.05), Color(1.0, 0.2, 0.1)))
	return {"body": h.mesh(), "jets": [[Vector3(0.78, 1.55, 2.1), 0.3], [Vector3(-0.78, 1.55, 2.1), 0.3]],
		"lifts": [[Vector3(1.0, 0.24, -1.3), 0.3], [Vector3(-1.0, 0.24, -1.3), 0.3], [Vector3(1.0, 0.24, 1.3), 0.3], [Vector3(-1.0, 0.24, 1.3), 0.3]]}

## A blue submarine with a big nose window, lamps, a conning tower and side planes.
static func _otter() -> Dictionary:
	var blue := Color("3f86a6")
	var deep := Color("24506b")
	var gold := Color("d9952a")
	var h := Hull.new()
	h.loft([[-3.3, 1.5, 0.7, 1.15, 0, 0.3], [-2.9, 2.0, 1.2, 1.3, 0, 0.44], [-2.2, 2.2, 1.6, 1.42, 0, 0.55], [-1.5, 2.25, 1.7, 1.45, 0, 0.58]], Color("2f7391"), Hull.GLASS)
	h.loft([[-3.42, 1.7, 0.42, 0.86, 0, 0.16], [-3.1, 2.12, 0.56, 0.84, 0, 0.2], [-1.4, 2.36, 0.66, 0.86, 0, 0.24]], deep)
	h.pair(func() -> void: h.lamp(Vector3(0.56, 0.9, -3.44), Vector3(0.3, 0.2, 0.08), Color(1.0, 0.86, 0.5)))
	h.lamp(Vector3(0, 0.88, -3.42), Vector3(0.4, 0.09, 0.05), Color(0.8, 0.75, 0.5))
	for q in [[-2.55, 2.16, 1.48, 1.38, 0.52], [-1.62, 2.34, 1.76, 1.45, 0.6]]: h.loft([[q[0], q[1], q[2], q[3], 0, q[4]], [q[0] + 0.14, q[1] + 0.04, q[2] + 0.04, q[3], 0, q[4]]], blue)
	h.box(Vector3(0, 1.9, -2.5), Vector3(0.18, 0.5, 1.2), deep, 0.04)
	h.loft([[-1.5, 2.36, 1.8, 1.46, 0, 0.6], [0.3, 2.4, 1.85, 1.46, 0, 0.6]], blue)
	h.loft([[0.28, 2.2, 1.7, 1.46, 0, 0.55], [0.42, 2.2, 1.7, 1.46, 0, 0.55]], Hull.BLACK)
	h.loft([[0.4, 2.42, 1.87, 1.46, 0, 0.6], [0.75, 2.42, 1.87, 1.46, 0, 0.6]], gold)
	h.loft([[0.74, 2.36, 1.8, 1.46, 0, 0.6], [2.2, 2.1, 1.6, 1.46, 0, 0.55], [3.0, 1.2, 1.0, 1.46, 0, 0.34]], blue)
	h.loft([[-1.0, 1.7, 0.4, 0.52, 0, 0.1], [1.8, 1.6, 0.4, 0.55, 0, 0.1]], deep)
	# deck, tower and fin
	h.box(Vector3(0, 2.38, 0.4), Vector3(1.3, 0.22, 3.2), deep, 0.06)
	h.loft([[-1.25, 0.9, 0.34, 2.52, 0, 0.08], [-0.95, 1.2, 0.5, 2.6, 0, 0.12], [0.1, 1.2, 0.5, 2.6, 0, 0.12]], gold)
	h.box(Vector3(0, 2.62, -1.12), Vector3(0.8, 0.22, 0.3), Color("24323f"), 0.03, Hull.GLASS)
	h.loft([[0.1, 0.9, 0.6, 2.7, 0, 0.12], [1.3, 0.9, 0.6, 2.7, 0, 0.12]], blue)
	h.slab(Vector3(0, 2.95, 0.35), Vector3(0, 2.95, 1.25), 0.14, Vector3(0, 3.75, 0.75), Vector3(0, 3.75, 1.35), 0.11, deep, Vector3.RIGHT)
	h.slab(Vector3(0, 2.1, 2.2), Vector3(0, 2.1, 3.1), 0.09, Vector3(0, 2.75, 2.8), Vector3(0, 2.75, 3.4), 0.07, blue, Vector3.RIGHT)
	h.pair(func() -> void:
		h.box(Vector3(1.18, 1.5, -0.6), Vector3(0.1, 0.42, 1.2), deep, 0.02)
		for i in 2: h.lamp(Vector3(1.24, 1.55, -0.9 + i * 0.6), Vector3(0.04, 0.2, 0.28), Color(1.0, 0.75, 0.35))
		h.box(Vector3(1.12, 1.3, 1.45), Vector3(0.12, 0.16, 1.2), gold, 0.02)
		h.slab(Vector3(1.0, 1.0, -0.2), Vector3(1.0, 1.0, 0.9), 0.09, Vector3(2.2, 0.86, 0.25), Vector3(2.2, 0.86, 1.0), 0.06, blue)
		h.slab(Vector3(1.9, 0.92, 0.12), Vector3(1.9, 0.92, 1.0), 0.09, Vector3(2.24, 0.88, 0.25), Vector3(2.24, 0.88, 1.02), 0.08, gold)
		h.slab(Vector3(0.5, 1.46, 2.4), Vector3(0.5, 1.46, 3.2), 0.07, Vector3(1.4, 1.46, 2.85), Vector3(1.4, 1.46, 3.4), 0.05, blue)
		h.box(Vector3(0.7, 0.14, 0.4), Vector3(0.2, 0.28, 2.6), Hull.DARK, 0.05))
	h.drum(Vector3(0, 1.46, 3.35), Vector3.BACK, 0.62, 0.3, 10, deep, 0.7)
	var p := Hull.new()
	p.drum(Vector3.ZERO, Vector3.BACK, 0.14, 0.4, 8, gold)
	for i in 4:
		p.t = Transform3D(Basis(Vector3.BACK, TAU * i / 4.0), Vector3.ZERO)
		p.slab(Vector3(-0.1, 0.1, -0.08), Vector3(0.1, 0.1, 0.08), 0.02, Vector3(-0.16, 0.55, -0.1), Vector3(0.16, 0.55, 0.1), 0.02, gold, Vector3(0.5, 0, 1))
	return {"body": h.mesh(), "prop": p.mesh(), "prop_at": Vector3(0, 1.46, 3.55)}

## The pod from the opening film, leaning in the ground with its door open.
func _pod() -> void:
	const Props := preload("res://scripts/client/intro/props.gd")
	if not pod_mesh:
		pod_mesh = [Props.pod(), Props.pod_door()]
		pod_mat = ShaderMaterial.new()
		pod_mat.shader = load("res://shaders/pod.gdshader")
	var lean := Basis(Vector3(1, 0, 0.6).normalized(), -0.2)
	for i in 2:
		var m := MeshInstance3D.new()
		m.mesh = pod_mesh[i]
		m.material_override = pod_mat
		m.transform = Transform3D(lean, Vector3(0, -0.35, 0)) if i == 0 else Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, -1.52), Vector3(0.9, 0.42, 4.6))
		add_child(m)
static var pod_mesh := []
static var pod_mat: ShaderMaterial

## A single jet with its flame, for shapes that are not built with Hull.
func jet(pos: Vector3, r: float) -> void:
	add(cyl(r, r * 1.15, r * 2.2), mat(Color(0.18, 0.19, 0.23), 0.7, 0.35), pos, Vector3(PI / 2, 0, 0))
	var f := mat(Color(0.45, 0.85, 1.0))
	f.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	add(cyl(r * 0.8, r * 0.8, 0.05), f, pos + Vector3(0, 0, r * 1.12), Vector3(PI / 2, 0, 0))
	flames.append(add(cyl(0.02, r * 0.75, r * 6), f, pos + Vector3(0, 0, r * 4), Vector3(PI / 2, 0, 0)))

# ------------------------------------------------------------------ moving parts
## k main engines 0..1, boost 0..1, up lift thrusters 0..1, hot 0..1 while the air burns.
func thrust(k: float, boost := 0.0, up := 0.0, hot := 0.0) -> void:
	push = k
	for f in flames:
		f.visible = k > 0.02
		f.scale = Vector3(1, 0.3 + k * 1.2, 1)
	if plumes: _flame(plumes, (5.0 + 9.0 * k + 26.0 * boost) * k, 0.45 + 0.75 * k + 0.5 * boost, hot)
	if lifts: _flame(lifts, 7.0 * up, up * 0.9, hot)

func _flame(n: MeshInstance3D, l: float, power: float, hot: float) -> void:
	n.visible = l > 0.05
	if not n.visible: return
	n.set_instance_shader_parameter("size", l * randf_range(0.94, 1.04))
	n.set_instance_shader_parameter("power", power)
	n.set_instance_shader_parameter("hot", hot)

## 1 gear down, 0 folded into the hull.
func set_gear(g: float) -> void:
	if absf(g - gear) < 0.001 or legs == null: return
	gear = g
	legs.visible = g > 0.02
	legs.position.y = (1.0 - smoothstep(0.0, 1.0, g)) * 1.1

## Wheels, propeller and camera mast. dist is how far the craft moved this frame, steer -1 to 1.
func roll(dt: float, dist: float, steer := 0.0) -> void:
	spin = fposmod(spin + dist, 1000.0)
	for i in wheels.size():
		var s: float = steer * 0.42 * [1.0, 0.0, -0.6][i / 2]
		wheels[i].rotation.y = lerpf(wheels[i].rotation.y, s, 1.0 - exp(-9 * dt))
		wheels[i].get_child(0).rotation.x = spin / 0.6 * (1.0 if wheels[i].position.x < 0 else -1.0)
	if prop: prop.rotation.z += dist * 3.0 + dt * push * 6.0
	if mast: mast.rotation.y = lerpf(mast.rotation.y, steer * 0.6 + sin(Time.get_ticks_msec() * 0.0004) * 0.35, 1.0 - exp(-3 * dt))
