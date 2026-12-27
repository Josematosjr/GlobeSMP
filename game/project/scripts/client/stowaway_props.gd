class_name StowawayProps
extends RefCounted
## Shapes that come and go on the freighter: duct covers, evidence, blocks of ice. All the rest is freighter_look.gd.

const KIND := {"route": "#4FA8FF", "code": "#8AB4FF", "gauge": "#5CE1FF", "cables": "#FFA63D", "sort": "#7BE07B", "carry": "#C98BFF"}

static var _mats := {}
static func mat(c: Color, glow := false) -> StandardMaterial3D:
	var k := c.to_html() + str(glow)
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.75
		if glow: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_BACK
		_mats[k] = m
	return _mats[k]

static func _box(st: SurfaceTool, at: Vector3, size: Vector3, tilt := 0.0) -> void:
	var b := BoxMesh.new()
	b.size = size
	st.append_from(b, 0, Transform3D(Basis(Vector3.RIGHT, tilt), at))
static func _mesh(parts: Array) -> ArrayMesh: ## [[material, [[place, size, tilt], ...]], ...]
	var m := ArrayMesh.new()
	for p in parts:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for b in p[1]: _box(st, b[0], b[1], b[2] if b.size() > 2 else 0.0)
		st.set_material(p[0])
		st.commit(m)
	return m

static var _made := {}
static func duct() -> ArrayMesh:
	if not _made.has("d"):
		var bars := []
		for i in 5: bars.append([Vector3(0, 0.05, -0.36 + i * 0.18), Vector3(0.84, 0.05, 0.07)])
		_made.d = _mesh([[mat(Color("#8C97B8")), [[Vector3(-0.47, 0.04, 0), Vector3(0.1, 0.08, 1.04)], [Vector3(0.47, 0.04, 0), Vector3(0.1, 0.08, 1.04)], [Vector3(0, 0.04, -0.47), Vector3(1.04, 0.08, 0.1)], [Vector3(0, 0.04, 0.47), Vector3(1.04, 0.08, 0.1)]] + bars], [mat(Color("#070A14"), true), [[Vector3(0, 0.012, 0), Vector3(0.9, 0.01, 0.9)]]]])
	return _made.d

## Hangs over a piece of evidence: a diamond of frost over a patch of rime.
static func evidence() -> ArrayMesh:
	if not _made.has("e"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var top := Vector3(0, 1.5, 0)
		var low := Vector3(0, 0.95, 0)
		for i in 4:
			var a := Vector3(sin(i * PI / 2), 0, cos(i * PI / 2)) * 0.18 + Vector3(0, 1.25, 0)
			var b := Vector3(sin((i + 1) * PI / 2), 0, cos((i + 1) * PI / 2)) * 0.18 + Vector3(0, 1.25, 0)
			for v in [top, b, a, low, a, b]: st.add_vertex(v)
		for i in 9: _box(st, Vector3(sin(i * 2.4), 0.012, cos(i * 2.4)) * Vector3(0.12 + i * 0.05, 1, 0.12 + i * 0.05), Vector3(0.16, 0.02, 0.1))
		st.set_material(mat(Color("#BFEFFF"), true))
		_made.e = st.commit()
	return _made.e

static func ice() -> ArrayMesh:
	if not _made.has("i"): _made.i = _mesh([
		[mat(Color(0.55, 0.86, 1.0, 0.42)), [[Vector3(0, 1.02, 0), Vector3(1.15, 2.04, 0.95)]]],
		[mat(Color(0.86, 0.96, 1.0)), [[Vector3(-0.5, 0.1, 0.42), Vector3(0.4, 0.2, 0.34)], [Vector3(0.52, 0.14, -0.34), Vector3(0.36, 0.28, 0.4)], [Vector3(0.44, 0.08, 0.5), Vector3(0.24, 0.16, 0.22)], [Vector3(-0.3, 2.06, -0.2), Vector3(0.4, 0.1, 0.4)]]]])
	return _made.i
