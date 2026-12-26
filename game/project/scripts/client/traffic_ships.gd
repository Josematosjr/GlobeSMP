class_name TrafficShips
extends RefCounted
## Ships that only other people fly, and the colours their owners paint them in. Built like those in vehicle.gd.

const PAINT := [ # light plates, stripes
	[Color("b9b4b2"), Color("e07a2c")], [Color("c9d2d6"), Color("2fa39b")], [Color("cfc7b8"), Color("b63a45")], [Color("8f97a6"), Color("dba936")],
	[Color("d6d8dc"), Color("3d6fc6")], [Color("a89fb4"), Color("7d57c4")], [Color("6f7a70"), Color("9ec24a")]]
## The model in one of the liveries.
static func dressed(kind: String, livery: int) -> Vehicle:
	var n := Vehicle.new().build(kind)
	if livery % PAINT.size() != 0 and kind != "npc_manta": n.dress(PAINT[livery % PAINT.size()][0], PAINT[livery % PAINT.size()][1])
	return n

## Freighter: a round cab, a long spine with tanks and containers, and an engine house with three engines.
static func barge() -> Dictionary:
	var h := Curved.new()
	var cab := [[-18.8, 0.5, 0.3, 0.3, 2.4, 0, 2.6], [-18.2, 1.7, 1.0, 1.0, 2.5, 0, 3.0], [-16.4, 2.4, 1.6, 1.5, 2.7, 0, 3.4], [-13.4, 2.4, 1.6, 1.5, 2.7, 0, 3.6], [-12.4, 1.5, 1.0, 1.0, 2.7, 0, 3.2]]
	h.body(cab, func(z: float, a: float) -> Color: return Curved.NIGHT if z < -18.0 else ShipShapes.coat(z, a), 20, 0.9, [-18.0], [-15.6, -13.6])
	h.plate(cab, -17.6, -16.2, -0.34, 0.34, Hull.ORANGE)
	ShipShapes.canopy(h, [[-17.0, 0.1, 0.05, 0.05, 3.9, 0, 2.3], [-16.2, 1.2, 0.8, 0.2, 3.95, 0, 2.7], [-14.6, 1.5, 1.25, 0.3, 4.1, 0, 2.9], [-13.4, 1.3, 1.0, 0.3, 4.1, 0, 2.8], [-12.4, 0.6, 0.3, 0.3, 4.0, 0, 2.5]], -14.3, [-15.8])
	h.box(Vector3(0.9, 5.7, -13.6), Vector3(0.08, 1.6, 0.08), Curved.STEEL, 0.0)
	h.lamp(Vector3(0.9, 6.55, -13.6), Vector3(0.16, 0.16, 0.16), Color(1.0, 0.3, 0.2))
	h.body([[-12.6, 0.85, 0.75, 0.75, 2.6, 0, 5.0], [11.4, 0.85, 0.75, 0.75, 2.6, 0, 5.0]], Curved.NIGHT, 16, 6.0)
	var tones := [Hull.ORANGE, Curved.WHITE, Color("4f7f8c"), Curved.GREY, Color("a8563a")]
	for i in 5:
		var z := -9.6 + i * 4.6
		if not Hull.rough: h.box(Vector3(0, 2.6, z + 2.3), Vector3(5.4, 0.4, 0.3), Curved.STEEL, 0.05)
		if i % 2 == 0: # a tank on top
			h.turn(Vector3(0, 4.35, z), [[-2.1, 0.0, Curved.GREY], [-2.0, 0.6, Curved.GREY], [-1.5, 1.05, Curved.WHITE], [-0.4, 1.12, Hull.ORANGE], [0.4, 1.12, Curved.WHITE], [1.5, 1.05, Curved.GREY], [2.0, 0.6, Curved.GREY], [2.1, 0.0, Curved.GREY]], 16)
		else: _crate(h, Vector3(0, 4.35, z), 1.4, 1.0, tones[(i * 2 + 1) % 5])
	var tail := [[10.6, 2.2, 1.3, 1.3, 2.7, 0, 3.4], [11.8, 3.4, 2.1, 2.1, 2.8, 0, 3.6], [15.6, 3.4, 2.1, 2.1, 2.8, 0, 3.6], [17.2, 2.7, 1.7, 1.6, 2.7, 0, 3.2]]
	h.body(tail, func(z: float, a: float) -> Color: return Hull.ORANGE if z > 12.6 and z < 13.5 else ShipShapes.coat(z, a), 22, 0.9, [12.6, 13.5], [14.6])
	h.jet(Vector3(0, 3.5, 19.6), 1.15, 3.2)
	h.pair(func() -> void:
		h.lamp(Vector3(1.0, 2.3, -18.3), Vector3(0.5, 0.2, 0.3))
		h.plate(cab, -16.2, -13.8, 0.36, 0.52, Hull.ORANGE, 0.05)
		for i in 5: _crate(h, Vector3(2.7, 2.6, -9.6 + i * 4.6), 1.3, 1.25, tones[(i * 3 + 1) % 5])
		h.wing([[Vector3(3.0, 2.8, 11.6), 5.2, 0.7], [Vector3(9.0, 1.7, 14.6), 2.9, 0.3]], func(s: float, x: float, top: bool) -> Color:
			if x < 0.09: return Curved.STEEL
			if s > 0.66: return Hull.ORANGE if top else Curved.NIGHT
			return (Curved.WHITE if x < 0.66 else Curved.GREY) if top else Curved.NIGHT)
		h.lamp(Vector3(9.02, 1.75, 16.0), Vector3(0.08, 0.2, 1.4), Color(1.0, 0.25, 0.15))
		h.jet(Vector3(2.6, 2.1, 19.0), 0.95, 2.8))
	return {"body": h.mesh(), "jets": [[Vector3(0, 3.5, 19.5), 0.75], [Vector3(2.6, 2.1, 18.95), 0.62], [Vector3(-2.6, 2.1, 18.95), 0.62]]}

static func _crate(h: Curved, at: Vector3, w: float, high: float, col: Color) -> void:
	if Hull.rough: # far away a plain box will do
		h.box(at, Vector3(w * 2, high * 2, 4.0), col, 0.0)
		return
	h.body([[at.z - 2.05, w * 0.93, high * 0.93, high * 0.93, at.y, at.x, 7.0], [at.z - 1.95, w, high, high, at.y, at.x, 7.0], [at.z + 1.95, w, high, high, at.y, at.x, 7.0], [at.z + 2.05, w * 0.93, high * 0.93, high * 0.93, at.y, at.x, 7.0]], col, 16, 3.0, [], [at.z - 0.8, at.z + 0.8])

## Racer: a needle with forward wings and one big engine.
static func dart() -> Dictionary:
	var h := Curved.new()
	var hull := [[-5.0, 0.03, 0.02, 0.02, 1.2, 0, 2.1], [-4.2, 0.2, 0.13, 0.12, 1.22, 0, 2.2], [-2.6, 0.46, 0.32, 0.28, 1.27, 0, 2.4], [0.4, 0.78, 0.56, 0.5, 1.36, 0, 2.5], [2.4, 0.76, 0.62, 0.6, 1.4, 0, 2.2]]
	h.body(hull, ShipShapes.coat, 22, 0.4, [], [-3.0, 0.9])
	h.plate(hull, -4.0, -3.1, -0.4, 0.4, Hull.ORANGE)
	ShipShapes.canopy(h, [[-2.5, 0.03, 0.02, 0.02, 1.56, 0, 2.2], [-1.9, 0.3, 0.24, 0.1, 1.6, 0, 2.3], [-0.9, 0.42, 0.55, 0.2, 1.68, 0, 2.3], [0.0, 0.4, 0.55, 0.2, 1.74, 0, 2.3], [2.8, 0.1, 0.16, 0.1, 1.95, 0, 2.2]], -0.2, [-1.2])
	h.jet(Vector3(0, 1.4, 4.4), 0.7, 2.4)
	h.pair(func() -> void:
		h.plate(hull, -2.4, 0.6, 0.34, 0.52, Hull.ORANGE, 0.03)
		h.wing([[Vector3(0.5, 1.35, 0.8), 2.2, 0.26], [Vector3(2.0, 1.18, 0.0), 1.6, 0.15], [Vector3(3.3, 1.0, -0.9), 1.0, 0.08]], func(s: float, x: float, top: bool) -> Color:
			if x < 0.09: return Curved.STEEL
			return (Hull.ORANGE if s > 0.5 and s < 0.84 else Curved.WHITE) if top else Curved.NIGHT)
		h.turn(Vector3(3.32, 1.0, -0.4), [[-1.0, 0.0, Curved.NIGHT], [-0.8, 0.09, Curved.WHITE], [0.4, 0.1, Curved.NIGHT], [0.9, 0.0, Curved.NIGHT]], 10)
		h.wing([[Vector3(0.4, 1.8, 2.2), 1.5, 0.12], [Vector3(1.15, 2.95, 3.4), 0.7, 0.06]], func(s: float, _x: float, _top: bool) -> Color: return Hull.ORANGE if s > 0.6 else Curved.WHITE, Vector3(0.85, -0.5, 0)))
	return {"body": h.mesh(), "jets": [[Vector3(0, 1.4, 4.35), 0.46]]}

## Visitors: a wide, dark wing like a ray, with glowing seams and a tail. Nobody knows who flies them.
static func manta() -> Dictionary:
	var h := Curved.new()
	var hide := Color("2f4c4d")
	var dark := Color("1c2f35")
	var rim := Color("5d8f82")
	var light := Color(0.42, 1.0, 0.7)
	var hull := [[-4.5, 0.2, 0.06, 0.06, 1.2, 0, 2.2], [-3.6, 1.0, 0.3, 0.3, 1.25, 0, 2.2], [-0.8, 1.6, 0.72, 0.62, 1.4, 0, 2.2], [2.4, 1.1, 0.52, 0.5, 1.42, 0, 2.2], [5.0, 0.3, 0.2, 0.2, 1.5, 0, 2.1], [9.2, 0.04, 0.04, 0.04, 1.8, 0, 2.0]]
	h.body(hull, func(_z: float, a: float) -> Color: return hide if a < 0.55 else dark, 24, 0.45)
	h.body([[-3.3, 0.05, 0.02, 0.02, 1.66, 0, 2.1], [-2.2, 0.6, 0.42, 0.1, 1.72, 0, 2.2], [-0.6, 0.56, 0.56, 0.1, 1.9, 0, 2.2], [1.4, 0.06, 0.1, 0.05, 2.0, 0, 2.1]], Color(0.12, 0.42, 0.36), 18, 0.3, [], [], Hull.GLASS)
	h.lamp(Vector3(0, 1.8, 9.3), Vector3(0.18, 0.18, 0.3), light)
	h.pair(func() -> void:
		h.lamp(Vector3(0.55, 1.24, -4.0), Vector3(0.4, 0.07, 0.24), light)
		var skin := func(s: float, x: float, top: bool) -> Color: return rim if x < 0.09 else ((hide if s < 0.62 else dark) if top else dark)
		h.wing([[Vector3(0.8, 1.42, -3.2), 6.4, 1.1], [Vector3(2.8, 1.66, -2.9), 5.4, 0.74], [Vector3(4.8, 1.72, -2.1), 4.0, 0.46], [Vector3(6.8, 1.4, -0.4), 2.6, 0.24], [Vector3(8.6, 0.8, 1.9), 1.0, 0.08]], skin)
		h.wing([[Vector3(1.4, 2.03, -1.6), 3.0, 0.04], [Vector3(3.4, 2.02, -1.4), 2.2, 0.04]], light, Vector3.UP, Hull.GLOW, 1)
		for i in 3: h.lamp(Vector3(4.2 + i * 0.95, 1.94 - i * i * 0.06, 0.1 + i * 0.5), Vector3(0.09, 0.05, 1.5 - i * 0.3), light)
		h.t = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(2.6, 1.15, 0.2))
		h.turn(Vector3.ZERO, [[-0.1, 0.8, dark], [0.12, 0.74, dark], [0.2, 0.5, light, Hull.GLOW], [0.16, 0.0, light, Hull.GLOW]], 16)
		h.t = Transform3D())
	return {"body": h.mesh(), "jets": [[Vector3(1.5, 1.45, 3.3), 0.3], [Vector3(-1.5, 1.45, 3.3), 0.3]]}
