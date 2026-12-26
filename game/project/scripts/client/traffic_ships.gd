class_name TrafficShips
extends RefCounted
## Ships that only other people fly, and the colours their owners paint them in. Built like those in vehicle.gd.

const PAINT := [ # light plates, stripes
	[Color("b9b4b2"), Color("e07a2c")], [Color("c9d2d6"), Color("2fa39b")], [Color("cfc7b8"), Color("b63a45")], [Color("8f97a6"), Color("dba936")],
	[Color("d6d8dc"), Color("3d6fc6")], [Color("a89fb4"), Color("7d57c4")], [Color("6f7a70"), Color("9ec24a")]]
static var painted := {}

## The model in one of the liveries.
static func dressed(kind: String, livery: int) -> Vehicle:
	var n := Vehicle.new().build(kind)
	if livery % PAINT.size() == 0 or kind == "npc_manta": return n
	for i in n.get_children():
		if i is MeshInstance3D and i.mesh.get_surface_count() > 0 and i.mesh.surface_get_material(0) == Hull.paint(): i.mesh = _repaint(i.mesh, livery)
	return n

static func _repaint(m: ArrayMesh, livery: int) -> ArrayMesh:
	var k := [m, livery]
	if painted.has(k): return painted[k]
	var a := m.surface_get_arrays(0)
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	for i in c.size():
		if c[i].a < 0.75: continue
		for q in [[Hull.LIGHT, 0], [Hull.ORANGE, 1]]:
			var d: Color = c[i] - q[0]
			if absf(d.r) + absf(d.g) + absf(d.b) < 0.03:
				c[i] = Color(PAINT[livery % PAINT.size()][q[1]], c[i].a)
				break
	a[Mesh.ARRAY_COLOR] = c
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	out.surface_set_material(0, Hull.paint())
	painted[k] = out
	return out

## Freighter: a cab, a long spine with two rows of containers, and an engine house with three engines.
static func barge() -> Dictionary:
	var h := Hull.new()
	h.loft([[-18.6, 2.6, 1.6, 2.4, 0, 0.3], [-17.6, 4.2, 2.8, 2.6, 0, 0.5], [-13.6, 4.8, 3.2, 2.7, 0, 0.5], [-12.6, 4.0, 2.6, 2.7, 0, 0.4]], Hull.LIGHT)
	h.loft([[-17.9, 2.8, 0.5, 4.0, 0, 0.1], [-16.9, 3.4, 1.3, 4.4, 0, 0.3], [-14.6, 3.6, 1.5, 4.5, 0, 0.3]], Color("2b5f80"), Hull.GLASS)
	h.loft([[-14.8, 3.9, 1.7, 4.5, 0, 0.35], [-13.2, 3.9, 1.7, 4.5, 0, 0.35], [-12.6, 3.0, 1.2, 4.3, 0, 0.3]], Hull.ORANGE)
	h.loft([[-12.8, 1.7, 1.5, 2.6, 0, 0.2], [11.6, 1.7, 1.5, 2.6, 0, 0.2]], Hull.DARK)
	h.box(Vector3(0.9, 6.0, -13.6), Vector3(0.1, 1.5, 0.1), Hull.DARK, 0.0)
	h.lamp(Vector3(0.9, 6.8, -13.6), Vector3(0.16, 0.16, 0.16), Color(1.0, 0.3, 0.2))
	var tones := [Hull.ORANGE, Color("c9c3b4"), Color("5f7f8c"), Hull.MID, Color("a8563a")]
	for i in 5:
		var z := -9.6 + i * 4.6
		h.box(Vector3(0, 2.6, z + 2.3), Vector3(5.4, 0.5, 0.4), Hull.MID, 0.05)
		for y in 2:
			h.box(Vector3(0, 1.0 + y * 3.2, z), Vector3(2.7, 1.3 if y == 0 else 2.0, 4.1), tones[(i * 2 + y) % 5], 0.09)
	h.loft([[10.8, 5.6, 3.4, 2.7, 0, 0.5], [11.6, 7.0, 4.4, 2.8, 0, 0.7], [16.4, 7.0, 4.4, 2.8, 0, 0.7], [17.2, 5.8, 3.4, 2.7, 0, 0.5]], Hull.MID)
	h.loft([[12.6, 7.1, 4.5, 2.8, 0, 0.72], [13.6, 7.1, 4.5, 2.8, 0, 0.72]], Hull.ORANGE)
	Vehicle._engine(h, Vector3(0, 3.4, 19.0), 2.3, 2.1, 2.6)
	h.pair(func() -> void:
		h.lamp(Vector3(1.5, 2.2, -17.7), Vector3(0.5, 0.4, 0.2))
		h.box(Vector3(2.42, 2.7, -15.4), Vector3(0.1, 0.35, 3.0), Hull.ORANGE, 0.0)
		for i in 5:
			var z := -9.6 + i * 4.6
			h.box(Vector3(2.75, 2.6, z), Vector3(2.5, 2.4, 4.1), tones[(i * 3 + 1) % 5], 0.1)
			for k in 3: h.box(Vector3(2.75, 2.6, z - 1.3 + k * 1.3), Vector3(2.58, 2.48, 0.12), Hull.DARK, 0.0)
		h.slab(Vector3(3.2, 2.8, 11.8), Vector3(3.2, 2.8, 16.6), 0.35, Vector3(9.0, 1.7, 14.4), Vector3(9.0, 1.7, 17.4), 0.2, Hull.LIGHT)
		h.slab(Vector3(6.9, 2.32, 13.6), Vector3(6.9, 2.32, 16.9), 0.31, Vector3(7.9, 2.12, 14.0), Vector3(7.9, 2.12, 17.0), 0.27, Hull.ORANGE)
		h.lamp(Vector3(9.05, 1.7, 15.9), Vector3(0.12, 0.3, 1.4), Color(1.0, 0.25, 0.15))
		Vehicle._engine(h, Vector3(2.7, 2.1, 18.6), 1.9, 1.8, 2.2))
	return {"body": h.mesh(), "jets": [[Vector3(0, 3.4, 19.05), 0.95], [Vector3(2.7, 2.1, 18.65), 0.75], [Vector3(-2.7, 2.1, 18.65), 0.75]]}

## Racer: a needle with forward wings and one big engine.
static func dart() -> Dictionary:
	var h := Hull.new()
	h.loft([[-4.9, 0.3, 0.2, 1.2, 0, 0.05], [-3.0, 0.9, 0.6, 1.25, 0, 0.18], [0.6, 1.5, 1.05, 1.35, 0, 0.3], [2.6, 1.3, 1.1, 1.4, 0, 0.3]], Hull.LIGHT)
	h.loft([[-3.1, 0.93, 0.63, 1.25, 0, 0.18], [-2.7, 1.02, 0.7, 1.27, 0, 0.2]], Hull.ORANGE)
	h.loft([[-2.3, 0.5, 0.1, 1.62, 0, 0.04], [-1.4, 0.8, 0.6, 1.8, 0, 0.2], [-0.2, 0.8, 0.7, 1.9, 0, 0.22]], Color("2f7fae"), Hull.GLASS)
	h.loft([[-0.3, 0.92, 0.8, 1.88, 0, 0.24], [0.4, 0.86, 0.76, 1.86, 0, 0.22], [2.4, 0.5, 0.4, 1.86, 0, 0.12]], Hull.ORANGE)
	Vehicle._engine(h, Vector3(0, 1.4, 4.1), 1.35, 1.25, 1.9)
	h.pair(func() -> void:
		h.slab(Vector3(0.6, 1.35, 0.9), Vector3(0.6, 1.35, 2.7), 0.1, Vector3(3.3, 1.0, -0.7), Vector3(3.3, 1.0, 0.3), 0.06, Hull.DARK)
		h.slab(Vector3(1.5, 1.33, 0.55), Vector3(1.5, 1.33, 1.9), 0.06, Vector3(2.5, 1.2, 0.0), Vector3(2.5, 1.2, 1.0), 0.05, Hull.ORANGE)
		h.box(Vector3(3.34, 1.0, -0.2), Vector3(0.14, 0.3, 1.6), Hull.LIGHT, 0.04)
		h.lamp(Vector3(3.34, 1.0, -1.02), Vector3(0.12, 0.14, 0.06))
		h.slab(Vector3(0.4, 1.8, 2.0), Vector3(0.4, 1.8, 3.4), 0.07, Vector3(1.1, 2.9, 3.3), Vector3(1.1, 2.9, 3.9), 0.05, Hull.LIGHT, Vector3(0.85, -0.5, 0)))
	return {"body": h.mesh(), "jets": [[Vector3(0, 1.4, 4.12), 0.55]]}

## Visitors: a wide, dark wing like a ray, with glowing seams and a tail. Nobody knows who flies them.
static func manta() -> Dictionary:
	var h := Hull.new()
	var skin := Color("33504f")
	var back := Color("22363c")
	var rim := Color("5d8f82")
	var light := Color(0.42, 1.0, 0.7)
	h.loft([[-4.4, 0.9, 0.3, 1.2, 0, 0.12], [-3.2, 2.2, 0.9, 1.3, 0, 0.36], [-0.5, 3.0, 1.35, 1.4, 0, 0.5], [2.6, 2.0, 1.0, 1.4, 0, 0.4], [4.4, 0.8, 0.5, 1.4, 0, 0.2]], skin)
	h.loft([[-3.3, 0.8, 0.16, 1.82, 0, 0.06], [-2.2, 1.4, 0.7, 1.95, 0, 0.3], [-0.4, 1.2, 0.8, 2.05, 0, 0.32], [1.2, 0.5, 0.3, 1.98, 0, 0.12]], Color(0.12, 0.42, 0.36), Hull.GLASS)
	h.loft([[4.3, 0.34, 0.3, 1.42, 0, 0.1], [9.2, 0.1, 0.1, 1.75, 0, 0.03]], back)
	h.lamp(Vector3(0, 1.76, 9.3), Vector3(0.22, 0.22, 0.3), light)
	h.pair(func() -> void:
		h.lamp(Vector3(0.62, 1.32, -4.05), Vector3(0.5, 0.1, 0.24), light)
		h.slab(Vector3(1.0, 1.45, -3.0), Vector3(1.0, 1.45, 3.2), 0.42, Vector3(4.6, 1.75, -2.2), Vector3(4.6, 1.75, 1.6), 0.26, skin)
		h.slab(Vector3(4.6, 1.75, -2.2), Vector3(4.6, 1.75, 1.6), 0.26, Vector3(8.4, 0.85, 1.6), Vector3(8.4, 0.85, 2.8), 0.07, back)
		h.slab(Vector3(1.0, 1.5, -3.3), Vector3(1.0, 1.5, -2.9), 0.3, Vector3(4.6, 1.78, -2.5), Vector3(4.6, 1.78, -2.1), 0.2, rim)
		h.slab(Vector3(4.6, 1.78, -2.5), Vector3(4.6, 1.78, -2.1), 0.2, Vector3(8.5, 0.86, 1.4), Vector3(8.5, 0.86, 1.8), 0.08, rim)
		for i in 3:
			var x := 1.9 + i * 1.15
			h.slab(Vector3(x, 1.87 + i * 0.03, -1.7 + i * 0.25), Vector3(x, 1.87 + i * 0.03, 1.9 - i * 0.2), 0.05, Vector3(x + 0.16, 1.87 + i * 0.03, -1.6 + i * 0.25), Vector3(x + 0.16, 1.87 + i * 0.03, 1.8 - i * 0.2), 0.05, light, Vector3.UP, Hull.GLOW)
		h.slab(Vector3(5.2, 1.82, -0.9), Vector3(5.2, 1.82, -0.7), 0.06, Vector3(7.9, 1.12, 1.7), Vector3(7.9, 1.12, 1.9), 0.05, light, Vector3.UP, Hull.GLOW)
		h.drum(Vector3(2.6, 0.98, 0.2), Vector3.UP, 0.75, 0.3, 8, back)
		h.drum(Vector3(2.6, 0.82, 0.2), Vector3.UP, 0.5, 0.08, 8, light, -1.0, Hull.GLOW))
	return {"body": h.mesh(), "jets": [[Vector3(1.5, 1.45, 3.2), 0.3], [Vector3(-1.5, 1.45, 3.2), 0.3]]}
