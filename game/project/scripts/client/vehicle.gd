class_name Vehicle
extends Node3D
## Smooth, non-blocky craft built in code: loft hulls, wings, glass, engines with thrust light.

var flames: Array[MeshInstance3D] = []
var flame_mat: StandardMaterial3D
var kind := ""
var data := {}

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

static func plate(pts: Array, thick: float) -> ArrayMesh: # flat polygon in xz, given clockwise from above
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var up := Vector3.UP * thick * 0.5
	for i in range(1, pts.size() - 1):
		for v in [pts[0] + up, pts[i] + up, pts[i + 1] + up, pts[0] - up, pts[i + 1] - up, pts[i] - up]: st.add_vertex(v)
	for i in pts.size():
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[(i + 1) % pts.size()]
		for v in [a + up, a - up, b - up, a + up, b - up, b + up]: st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func add(mesh: Mesh, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, scl := Vector3.ONE) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = m
	i.position = pos
	i.rotation = rot
	i.scale = scl
	add_child(i)
	return i

static func cyl(r1: float, r2: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r1; c.bottom_radius = r2; c.height = h; c.radial_segments = 20
	return c

func jet(pos: Vector3, r: float) -> void:
	add(cyl(r, r * 1.15, r * 2.2), mat(Color(0.18, 0.19, 0.23), 0.7, 0.35), pos, Vector3(PI / 2, 0, 0))
	add(cyl(r * 0.8, r * 0.8, 0.05), flame_mat, pos + Vector3(0, 0, r * 1.12), Vector3(PI / 2, 0, 0))
	flames.append(add(cyl(0.02, r * 0.75, r * 6), flame_mat, pos + Vector3(0, 0, r * 4), Vector3(PI / 2, 0, 0)))

func build(item: String) -> Vehicle:
	kind = item
	data = Data.item(item).get("vehicle", {"kind": "pod"}) if item != "pod" else {"kind": "pod"}
	flame_mat = StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.albedo_color = Color(0.45, 0.85, 1.0)
	flame_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var white := mat(Color(0.86, 0.89, 0.92))
	var dark := mat(Color(0.23, 0.25, 0.3), 0.6)
	var accent := mat(Color(0.95, 0.5, 0.18), 0.2)
	match item:
		"ship_heron":
			white = mat(Color(0.75, 0.85, 0.88))
			accent = mat(Color(0.15, 0.62, 0.62), 0.2)
			add(loft([[-6.5, 0.3, 0.25, 1.4], [-5, 1.0, 0.8, 1.5], [-1, 1.7, 1.3, 1.7], [3, 1.6, 1.3, 1.8], [5, 1.0, 0.9, 1.9]]), white)
			add(loft([[-5.2, 0.4, 0.2, 2.0], [-4, 0.9, 0.65, 2.3], [-1.6, 1.1, 0.7, 2.7], [0, 0.6, 0.2, 2.9]]), glass())
			for s in [-1, 1]:
				var w := [Vector3(1.2 * s, 1.6, -1.5), Vector3(6.2 * s, 1.2, 2.2), Vector3(6.2 * s, 1.2, 3.6), Vector3(1.2 * s, 1.6, 3.4)]
				if s < 0: w.reverse()
				add(plate(w, 0.22), white)
				add(plate([Vector3(5.6, 0, -1), Vector3(6.4, 0, -0.4), Vector3(6.4, 0, 2.4), Vector3(5.6, 0, 2.4)], 0.5), accent, Vector3(0 if s > 0 else -12.0, 1.3, 1.6))
				jet(Vector3(2.2 * s, 1.6, 4.2), 0.62)
			jet(Vector3(0, 2.0, 5.2), 0.5)
		"ship_pelican":
			white = mat(Color(0.82, 0.8, 0.74))
			accent = mat(Color(0.85, 0.65, 0.15), 0.2)
			add(loft([[-6, 0.8, 0.6, 1.8], [-5, 1.6, 1.3, 1.9], [-2.5, 1.9, 1.7, 2.1]]), white)
			add(loft([[-2.8, 1.8, 1.6, 2.1], [-2, 2.7, 2.1, 2.3], [5, 2.7, 2.1, 2.3], [6, 2.0, 1.6, 2.4]], 20, 5.0), dark)
			for z in [-1, 1, 3, 5]: add(loft([[z - 0.15, 2.8, 2.2, 2.3], [z + 0.15, 2.8, 2.2, 2.3]], 20, 5.0), accent)
			add(loft([[-5.9, 0.6, 0.3, 2.4], [-5, 1.3, 0.7, 2.8], [-3.4, 1.5, 0.8, 3.1], [-2.6, 1.0, 0.3, 3.4]]), glass())
			for s in [-1, 1]: for y in [1.2, 3.4]: jet(Vector3(3.2 * s, y, 4.8), 0.8)
		"rover":
			add(loft([[-2.0, 0.8, 0.25, 0.85], [-1.6, 1.0, 0.38, 0.9], [1.7, 1.0, 0.4, 0.95], [2.0, 0.8, 0.3, 0.95]], 20, 4.5), accent)
			add(loft([[-0.9, 0.7, 0.1, 1.4], [-0.3, 0.85, 0.55, 1.6], [0.9, 0.85, 0.55, 1.6], [1.4, 0.7, 0.2, 1.4]], 20, 4.0), glass())
			for s in [-1, 1]:
				for z in [-1.35, 0.0, 1.35]:
					add(cyl(0.45, 0.45, 0.4), mat(Color(0.12, 0.12, 0.14), 0.0, 0.9), Vector3(1.15 * s, 0.45, z), Vector3(0, 0, PI / 2))
					add(cyl(0.2, 0.2, 0.44), white, Vector3(1.15 * s, 0.45, z), Vector3(0, 0, PI / 2))
		"otter":
			white = mat(Color(0.95, 0.72, 0.2), 0.1)
			add(loft([[-2.6, 0.2, 0.15, 0.8], [-1.8, 0.85, 0.5, 0.8], [0.8, 1.0, 0.65, 0.85], [2.2, 0.5, 0.4, 0.95]]), white)
			add(loft([[-1.8, 0.4, 0.2, 1.2], [-1.0, 0.8, 0.6, 1.4], [0.3, 0.8, 0.6, 1.5], [1.0, 0.4, 0.2, 1.4]]), glass())
			for s in [-1, 1]: add(loft([[-1.4, 0.1, 0.1, 0.35], [-1.0, 0.25, 0.25, 0.35], [1.6, 0.25, 0.25, 0.35], [2.0, 0.1, 0.1, 0.35]]), dark, Vector3(1.0 * s, 0, 0))
			jet(Vector3(0, 0.9, 2.2), 0.3)
		"pod":
			white = mat(Color(0.55, 0.53, 0.52), 0.6, 0.6)
			add(loft([[-1.7, 0.5, 0.5, 0], [-1.3, 1.2, 1.2, 0], [0.6, 1.5, 1.5, 0], [1.5, 1.5, 1.5, 0], [1.8, 0.9, 0.9, 0]]), white, Vector3(0, 1.0, 0), Vector3(-0.35, 0, 0.12))
			add(loft([[-1.2, 0.3, 0.2, 0.9], [-0.7, 0.7, 0.35, 1.05], [0.2, 0.7, 0.35, 1.25], [0.6, 0.3, 0.1, 1.3]]), glass(), Vector3(0, 1.0, 0), Vector3(-0.35, 0, 0.12))
			add(loft([[1.0, 1.56, 1.56, 0], [1.25, 1.56, 1.56, 0]]), accent, Vector3(0, 1.0, 0), Vector3(-0.35, 0, 0.12))
			add(cyl(1.4, 1.5, 0.25), dark, Vector3(0, 0.25, 1.9), Vector3(1.1, 0, 0))
		_: # the Wren
			add(loft([[-4.2, 0.22, 0.18, 1.05], [-3.4, 0.55, 0.4, 1.1], [-1.2, 0.95, 0.72, 1.2], [1.4, 1.0, 0.75, 1.3], [2.9, 0.6, 0.5, 1.4]]), white)
			add(loft([[-2.6, 0.25, 0.12, 1.5], [-1.9, 0.55, 0.42, 1.7], [-0.5, 0.65, 0.5, 1.9], [0.7, 0.3, 0.15, 2.0]]), glass())
			add(loft([[0.5, 0.35, 0.2, 2.0], [1.6, 0.4, 0.3, 2.0], [3.0, 0.2, 0.2, 1.9]]), dark)
			for s in [-1, 1]:
				var w := [Vector3(0.8 * s, 1.2, -0.8), Vector3(4.3 * s, 0.95, 1.3), Vector3(4.3 * s, 0.95, 2.2), Vector3(0.8 * s, 1.2, 2.2)]
				if s < 0: w.reverse()
				add(plate(w, 0.16), white)
				var tip := [Vector3(3.3 * s, 1.1, 0.72), Vector3(4.34 * s, 1.02, 1.32), Vector3(4.34 * s, 1.02, 2.21), Vector3(3.3 * s, 1.1, 2.21)]
				if s < 0: tip.reverse()
				add(plate(tip, 0.2), accent)
				add(plate([Vector3(0, 0, 0), Vector3(0.9, 0, 1.1), Vector3(0.9, 0, 1.6), Vector3(0, 0, 1.4)], 0.12), accent, Vector3(0.5 * s, 1.6, 1.4), Vector3(0, 0, PI / 2 - 0.35 * s))
				jet(Vector3(1.25 * s, 1.15, 2.1), 0.42)
				add(cyl(0.07, 0.07, 0.9), dark, Vector3(0.9 * s, 0.4, 1.0))
			add(cyl(0.07, 0.07, 0.8), dark, Vector3(0, 0.4, -2.4))
	thrust(0.0)
	return self

func thrust(k: float) -> void:
	for f in flames:
		f.visible = k > 0.02
		f.scale = Vector3(1, maxf(0.01, k * randf_range(0.85, 1.1)), 1)
	flame_mat.albedo_color = Color(0.45, 0.85, 1.0) * (0.3 + 0.7 * k)
