class_name StowawayProps
extends RefCounted
## The shapes that stand in the freighter besides its blocks: consoles, panels, duct covers, the bell, blocks of ice.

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
## Stands on a block of trim that is one high. Its front is +z, the origin on the floor in the middle of the block.
static func console(col: Color) -> ArrayMesh:
	var k := "c" + col.to_html()
	if not _made.has(k): _made[k] = _mesh([
		[mat(Color("#2A3350")), [[Vector3(0, 1.06, 0), Vector3(1.04, 0.12, 1.04)], [Vector3(0, 1.5, -0.3), Vector3(0.96, 0.78, 0.16), -0.22], [Vector3(-0.42, 1.18, 0.3), Vector3(0.1, 0.14, 0.4)], [Vector3(0.42, 1.18, 0.3), Vector3(0.1, 0.14, 0.4)]]],
		[mat(col, true), [[Vector3(0, 1.52, -0.21), Vector3(0.8, 0.56, 0.06), -0.22]]],
		[mat(col.darkened(0.62), true), [[Vector3(0, 1.6, -0.175), Vector3(0.62, 0.05, 0.03), -0.22], [Vector3(-0.12, 1.5, -0.18), Vector3(0.38, 0.05, 0.03), -0.22], [Vector3(0.06, 1.4, -0.2), Vector3(0.5, 0.05, 0.03), -0.22]]],
		[mat(Color("#DDE6FF")), [[Vector3(-0.2, 1.14, 0.24), Vector3(0.12, 0.05, 0.12)], [Vector3(0, 1.14, 0.24), Vector3(0.12, 0.05, 0.12)], [Vector3(0.2, 1.14, 0.24), Vector3(0.12, 0.05, 0.12)]]]])
	return _made[k]

static func panel(what: String) -> ArrayMesh:
	var k := "p" + what
	if not _made.has(k):
		var col := Color("#FFA63D") if what == "lights" else Color("#5CE1FF")
		_made[k] = _mesh([
			[mat(Color("#39425F")), [[Vector3(0, 1.55, -0.2), Vector3(1.0, 1.1, 0.4)]]],
			[mat(col), [[Vector3(0, 2.02, 0.02), Vector3(1.0, 0.08, 0.06)], [Vector3(0, 1.08, 0.02), Vector3(1.0, 0.08, 0.06)]] + ([[Vector3(-0.25, 1.55, 0.08), Vector3(0.12, 0.4, 0.12)], [Vector3(0, 1.55, 0.08), Vector3(0.12, 0.4, 0.12)], [Vector3(0.25, 1.55, 0.08), Vector3(0.12, 0.4, 0.12)]] if what == "lights" else [[Vector3(0, 1.55, 0.12), Vector3(0.7, 0.12, 0.1)], [Vector3(0, 1.55, 0.12), Vector3(0.12, 0.7, 0.1)], [Vector3(0, 1.55, 0.06), Vector3(0.2, 0.2, 0.2)]])]])
	return _made[k]

static func duct() -> ArrayMesh:
	if not _made.has("d"):
		var bars := []
		for i in 5: bars.append([Vector3(0, 0.05, -0.36 + i * 0.18), Vector3(0.84, 0.05, 0.07)])
		_made.d = _mesh([[mat(Color("#8C97B8")), [[Vector3(-0.47, 0.04, 0), Vector3(0.1, 0.08, 1.04)], [Vector3(0.47, 0.04, 0), Vector3(0.1, 0.08, 1.04)], [Vector3(0, 0.04, -0.47), Vector3(1.04, 0.08, 0.1)], [Vector3(0, 0.04, 0.47), Vector3(1.04, 0.08, 0.1)]] + bars], [mat(Color("#070A14"), true), [[Vector3(0, 0.012, 0), Vector3(0.9, 0.01, 0.9)]]]])
	return _made.d

static func bell() -> ArrayMesh:
	if not _made.has("b"): _made.b = _mesh([
		[mat(Color("#39425F")), [[Vector3(0, 0.06, 0), Vector3(0.7, 0.12, 0.7)]]],
		[mat(Color("#FF5A4A"), true), [[Vector3(0, 0.2, 0), Vector3(0.44, 0.18, 0.44)]]],
		[mat(Color("#FFD27A")), [[Vector3(-0.32, 0.2, 0), Vector3(0.06, 0.24, 0.6)], [Vector3(0.32, 0.2, 0), Vector3(0.06, 0.24, 0.6)]]]])
	return _made.b

static func ice() -> ArrayMesh:
	if not _made.has("i"): _made.i = _mesh([
		[mat(Color(0.55, 0.86, 1.0, 0.42)), [[Vector3(0, 1.02, 0), Vector3(1.15, 2.04, 0.95)]]],
		[mat(Color(0.86, 0.96, 1.0)), [[Vector3(-0.5, 0.1, 0.42), Vector3(0.4, 0.2, 0.34)], [Vector3(0.52, 0.14, -0.34), Vector3(0.36, 0.28, 0.4)], [Vector3(0.44, 0.08, 0.5), Vector3(0.24, 0.16, 0.22)], [Vector3(-0.3, 2.06, -0.2), Vector3(0.4, 0.1, 0.4)]]]])
	return _made.i
