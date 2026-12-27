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
	near_r = 250.0 if item in ["ship_heron", "ship_pelican", "npc_barge", "npc_manta", "taxi_liner", "post_freighter"] else 150.0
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

static var painted := {} ## [mesh, light, mark] -> the same mesh in other colours

## Paints the light plates and the stripes in other colours. The first call after build().
func dress(light: Color, mark: Color) -> void:
	for i in get_children():
		if not (i is MeshInstance3D and i.mesh and i != bow and i.mesh.get_surface_count() > 0 and i.mesh.surface_get_material(0) == Hull.paint()): continue
		if not i.has_meta("plain"): i.set_meta("plain", i.mesh)
		var m: ArrayMesh = i.get_meta("plain")
		var k := [m, light, mark]
		if not painted.has(k): painted[k] = _coat(m, light, mark)
		i.mesh = painted[k]

static func _coat(m: ArrayMesh, light: Color, mark: Color) -> ArrayMesh:
	var a := m.surface_get_arrays(0)
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	for i in c.size():
		if c[i].a < 0.75: continue # glass and lamps
		for q in [[Hull.LIGHT, light], [Curved.WHITE, light], [Hull.ORANGE, mark]]:
			var d: Color = c[i] - q[0]
			if absf(d.r) + absf(d.g) + absf(d.b) < 0.03:
				c[i] = Color(q[1], c[i].a)
				break
	a[Mesh.ARRAY_COLOR] = c
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	out.surface_set_material(0, Hull.paint())
	return out

## What its owner had done at a shipyard: the paint, and what was bolted on (ship_kit.gd).
func wear(fit: Dictionary) -> void:
	_emblem(fit)
	var id: String = Refit.look(fit, "paint")
	var levels: Array = Refit.parts(kind).map(func(k: String) -> int: return clampi(int(fit.get(k, 0)), 0, 3))
	var lamps: String = Refit.look(fit, "lights")
	var now := "%s %s %s" % [id, levels, lamps]
	if now == get_meta("worn", "white [0, 0, 0, 0] none") or body == null: return
	set_meta("worn", now)
	body.mesh = ShipKit.with(kind, built[kind].body, built[kind], levels)
	if lamps != "none": body.mesh = ShipKit.lit(kind, body.mesh, Color(Refit.looks("lights")[lamps].color))
	body.set_meta("plain", body.mesh)
	if data.get("kind", "") == "boat": _arm(levels[-1])
	if id == "white" and not has_meta("painted"): return
	set_meta("painted", true)
	var q: Dictionary = Refit.book().paints.get(id, Refit.book().paints.white)
	dress(Color(q.hull), Color(q.mark))

var trail := "" ## what it leaves behind in flight, drawn by trails.gd
## The picture on its sides and wings, and the colour of its engines.
func _emblem(fit: Dictionary) -> void:
	var now := "%s %s %s" % [fit.get("decal"), fit.get("trail"), fit.get("paint")]
	if now == get_meta("emblem", "<null> <null> <null>") or body == null: return
	set_meta("emblem", now)
	var o: Dictionary = Refit.looks("decal").get(Refit.look(fit, "decal"), {})
	var at: Array = ShipKit.EMBLEM.get(kind, [])
	var on: bool = o.has("cell") and not at.is_empty()
	for i in get_children(): if i is MeshInstance3D and (i == body or i.visibility_range_begin > 0.0):
		var ink := Color(Refit.looks("paint").get(Refit.look(fit, "paint"), Refit.looks("paint").white).mark).srgb_to_linear()
		i.set_instance_shader_parameter("side", Vector4(o.cell + 1.0, at[0][0], at[0][1], at[0][2]) if on else Vector4.ZERO)
		i.set_instance_shader_parameter("top", Vector4(1.0, at[1][0], at[1][1], at[1][2]) if on else Vector4.ZERO)
		i.set_instance_shader_parameter("ink", Vector4(ink.r, ink.g, ink.b, o.get("wide", 1.0)))
	trail = Refit.look(fit, "trail")
	if trail == "none": trail = ""
	var c := Color(Refit.looks("trail")[trail].color).srgb_to_linear() if trail else Color.BLACK
	for f in [plumes, lifts]: if f: f.set_instance_shader_parameter("tint", Vector4(c.r, c.g, c.b, 1.0 if trail else 0.0))

var bow: MeshInstance3D ## the harpoon gun of a boat, which turns by itself
func _arm(n: int) -> void:
	if bow == null and n > 0:
		bow = _inst(null)
		bow.position = BoatShape.BOW
		bow.visibility_range_end = near_r
	if bow: bow.mesh = BoatShape.gun(n) if n > 0 else null

## Where the shots of a ship leave its guns.
static func guns(item: String) -> Array:
	if not built.has(item): built[item] = _shape(item)
	return built[item].get("guns", [Vector3(0, 1.5, -4)])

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
	Hull.rough = false
	var s := _parts(item)
	Hull.rough = true
	s.far = _parts(item).body
	Hull.rough = false
	if s.has("gear"):
		var h := Curved.new()
		for g in s.gear: h.join(s.leg, g[0], g[2])
		s.legs = h.mesh()
	return s

static func _parts(item: String) -> Dictionary:
	match item:
		"ship_heron": return ShipShapes.heron()
		"ship_pelican": return ShipShapes.pelican()
		"taxi_cab": return TaxiShips.cab()
		"taxi_liner": return TaxiShips.liner()
		"post_courier", "post_freighter", "medic_ambulance", "repair_tug", "survey_scout": return TaxiShips.service(item)
		"rover": return _rover()
		"otter": return _otter()
		"gull": return BoatShape.gull()
		"hovercraft": return _hover()
		"npc_barge": return TrafficShips.barge()
		"npc_dart": return TrafficShips.dart()
		"npc_manta": return TrafficShips.manta()
	return ShipShapes.wren()

## A square engine: dark housing, light collar, glowing throat. Returns where the exhaust starts.
static func _engine(h: Hull, at: Vector3, w: float, hgt: float, l: float, shell := Hull.DARK) -> void:
	h.loft([[at.z - l, w * 0.8, hgt * 0.8, at.y, at.x, 0.12], [at.z - l + 0.25, w, hgt, at.y, at.x, 0.14], [at.z - 0.45, w, hgt, at.y, at.x, 0.14]], shell)
	h.loft([[at.z - 0.6, w * 1.08, hgt * 1.08, at.y, at.x, 0.14], [at.z - 0.35, w * 1.08, hgt * 1.08, at.y, at.x, 0.14]], Hull.MID)
	h.loft([[at.z - 0.4, w * 0.9, hgt * 0.9, at.y, at.x, 0.12], [at.z - 0.02, w * 0.8, hgt * 0.8, at.y, at.x, 0.1]], Hull.BLACK)
	h.box(Vector3(at.x, at.y, at.z), Vector3(w * 0.6, hgt * 0.6, 0.05), Color(0.45, 0.8, 1.0), 0.0, Hull.GLOW)
	for i in 3: h.box(Vector3(at.x, at.y + hgt * 0.51, at.z - l + 0.5 + i * (l - 1.1) / 3.0), Vector3(w * 0.7, 0.05, 0.12), Hull.BLACK, 0.0)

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
