class_name ShipShapes
extends RefCounted
## The three ships people build. Curved hulls in white over dark, orange marks, blue glass, round engines. The places
## of the guns, engines, legs and seats belong to the shape: ships.gd and vehicle.gd use them.

const W := Curved.WHITE
const G := Curved.GREY
const N := Curved.NIGHT
const O := Hull.ORANGE

## White on top, a grey side, dark below.
static func coat(z: float, a: float) -> Color: return W if a < 0.55 else (G if a < 0.7 else N)

## Glass with its frames and the fairing behind it, all from one line of sections.
static func canopy(h: Curved, sec: Array, back: float, frames: Array, tone := Hull.LIGHT) -> void:
	h.body(Curved.part(sec, sec[0][0], back), Curved.PANE, 18, 0.3, [], [], Hull.GLASS)
	h.body(Curved.part(sec, back, sec[-1][0]), W, 16, 0.5, [], [], Hull.BODY, 0.03)
	h.body(Curved.part(sec, back - 0.05, back + 0.13), O, 18, 0.2, [], [], Hull.BODY, 0.055)
	for f in frames: h.body(Curved.part(sec, f, f + 0.08), tone, 18, 0.1, [], [], Hull.BODY, 0.028)

## A leg with a shock absorber and a round foot, 1 metre high.
static func leg() -> Curved:
	var h := Curved.new()
	h.t = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)
	h.turn(Vector3.ZERO, [[0.0, 0.34, N], [0.05, 0.36, N], [0.12, 0.26, O], [0.17, 0.1, Curved.STEEL], [0.2, 0.065, Curved.STEEL], [0.62, 0.065, N], [0.64, 0.12, N], [1.1, 0.13, N]], 9)
	h.t = Transform3D()
	h.pipe([Vector3(0, 0.2, 0.12), Vector3(0, 0.66, 0.34), Vector3(0, 1.0, 0.3)], 0.045, G)
	return h

## Interceptor: a long nose, swept wings with a gun under each, two engines and raked fins.
static func wren() -> Dictionary:
	var h := Curved.new()
	var hull := WREN_HULL
	h.body(hull, func(z: float, a: float) -> Color: return N if z < -4.7 or z > 3.6 else coat(z, a), 24, 0.36, [-4.7], [-3.3, 1.2])
	h.plate(hull, -4.45, -3.42, -0.3, 0.3, O)
	h.plate(hull, 1.35, 3.3, -0.2, 0.2, G)
	var glass := WREN_GLASS
	canopy(h, glass, -0.15, [-2.35, -1.3])
	h.box(Vector3(0, 0.84, -2.6), Vector3(0.5, 0.16, 0.9), Curved.STEEL, 0.05) # sensor under the nose
	h.lamp(Vector3(0, 0.84, -3.06), Vector3(0.3, 0.08, 0.03), Hull.BLUE)
	h.pair(func() -> void:
		h.plate(hull, -3.15, -0.2, 0.3, 0.52, W)
		h.plate(hull, -3.0, -1.7, 0.54, 0.66, O, 0.03)
		# engine house with its intake
		var house := [[-0.9, 0.36, 0.34, 0.32, 1.42, 1.34, 4.0], [-0.2, 0.46, 0.44, 0.42, 1.44, 1.32, 3.6], [1.2, 0.56, 0.54, 0.52, 1.48, 1.18, 3.0], [2.5, 0.57, 0.57, 0.57, 1.5, 1.05, 2.1]]
		h.body(house, func(z: float, a: float) -> Color: return Hull.BLACK if z < -0.86 else coat(z, a), 20, 0.4, [-0.86], [0.35])
		h.plate(house, 0.5, 1.9, -0.05, 0.42, W)
		h.plate(house, -0.7, 0.25, 0.1, 0.45, O, 0.03)
		h.jet(Vector3(1.02, 1.5, 4.55), 0.6, 2.3)
		# wing, flap and winglet
		h.wing([[Vector3(1.0, 1.4, -0.9), 3.5, 0.32], [Vector3(2.5, 1.28, 0.45), 2.45, 0.2], [Vector3(4.1, 1.12, 1.45), 1.55, 0.11]], func(s: float, x: float, top: bool) -> Color:
			if x < 0.09: return Curved.STEEL
			if s > 0.66 and s < 0.84: return O if top else N
			if x > 0.66: return G if top else N
			return W if top else Curved.STEEL)
		h.wing([[Vector3(4.05, 1.12, 1.5), 1.45, 0.1], [Vector3(4.36, 1.3, 1.75), 1.25, 0.1], [Vector3(4.6, 1.95, 2.35), 0.75, 0.06]], func(s: float, _x: float, _top: bool) -> Color: return O if s > 0.7 else W, Vector3(-0.8, 0.5, 0))
		h.lamp(Vector3(4.63, 1.98, 3.0), Vector3(0.05, 0.05, 0.2), Color(1.0, 0.25, 0.15))
		# gun under the wing
		h.body([[-0.55, 0.1, 0.1, 0.1, 1.04, 2.45, 2.0], [-0.1, 0.2, 0.18, 0.2, 1.05, 2.45, 2.4], [1.3, 0.2, 0.2, 0.2, 1.06, 2.45, 2.4], [2.2, 0.06, 0.06, 0.06, 1.12, 2.45, 2.0]], G, 14, 0.35, [], [0.35])
		h.gun(Vector3(2.45, 1.04, -1.75), 1.5, 0.075)
		# fin
		h.wing([[Vector3(0.95, 1.85, 1.75), 1.9, 0.15], [Vector3(1.55, 3.15, 3.0), 0.95, 0.08]], func(s: float, x: float, _top: bool) -> Color: return O if s > 0.66 else (G if x > 0.66 else W), Vector3(0.9, -0.42, 0))
		h.lamp(Vector3(1.88, 1.5, 0.9), Vector3(0.03, 0.05, 0.6)))
	Inside.hollow(h, hull, -3.0, 1.0)
	Inside.hollow(h, glass, -3.0, 1.0, 1.72)
	return {"body": h.mesh(), "leg": leg(), "gear": [[Vector3(0, 0, -2.9), 0.75, 0.85], [Vector3(1.25, 0, 1.7), 0.85, 0.95], [Vector3(-1.25, 0, 1.7), 0.85, 0.95]],
		"guns": [Vector3(2.45, 1.04, -1.8), Vector3(-2.45, 1.04, -1.8)],
		"jets": [[Vector3(1.02, 1.5, 4.5), 0.36], [Vector3(-1.02, 1.5, 4.5), 0.36]],
		"lifts": [[Vector3(0, 0.72, -2.4), 0.26], [Vector3(2.3, 1.06, 1.35), 0.32], [Vector3(-2.3, 1.06, 1.35), 0.32]]}

## Explorer: a wide body with a big window, a turret on its back and engines at the ends of broad wings.
static func heron() -> Dictionary:
	var h := Curved.new()
	var hull := HERON_HULL
	h.body(hull, func(z: float, a: float) -> Color: return N if z < -6.45 or z > 4.9 else coat(z, a), 24, 0.5, [-6.45], [-4.7, -1.3, 2.4])
	h.lamp(Vector3(0, 1.62, -7.0), Vector3(0.34, 0.08, 0.1), Hull.BLUE)
	h.plate(hull, -6.2, -5.45, -0.42, 0.42, O)
	var glass := HERON_GLASS
	canopy(h, glass, -2.1, [-4.5, -3.35])
	# turret
	h.t = Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 3.3, 0.7))
	h.turn(Vector3.ZERO, [[0.0, 0.95, N], [0.25, 0.92, N], [0.26, 0.74, W], [0.62, 0.7, W], [0.86, 0.5, O], [0.98, 0.28, G], [1.02, 0.0, G]], 20)
	h.t = Transform3D()
	h.box(Vector3(0.42, 4.5, 1.5), Vector3(0.05, 0.7, 0.05), Curved.STEEL, 0.0)
	h.pair(func() -> void:
		h.gun(Vector3(0.26, 3.86, -1.25), 1.6, 0.08)
		h.plate(hull, -4.5, -1.5, 0.32, 0.53, W)
		h.plate(hull, -1.1, 2.2, 0.28, 0.5, W, 0.06)
		h.plate(hull, -4.3, -2.2, 0.55, 0.66, O, 0.03)
		h.plate(hull, 2.6, 4.4, 0.1, 0.4, G)
		h.lamp(Vector3(1.86, 1.62, -1.9), Vector3(0.04, 0.09, 0.8))
		h.wing([[Vector3(1.8, 2.1, -1.5), 5.2, 0.5], [Vector3(3.8, 2.0, -0.3), 4.2, 0.36], [Vector3(5.5, 1.9, 0.3), 3.2, 0.28]], func(s: float, x: float, top: bool) -> Color:
			if x < 0.09: return O if s < 0.7 else Curved.STEEL
			if x > 0.66: return G if top else N
			return W if top else Curved.STEEL)
		# engine at the end of the wing
		var pod := [[-1.7, 0.3, 0.28, 0.28, 1.86, 5.6, 2.0], [-1.45, 0.52, 0.5, 0.5, 1.87, 5.6, 2.2], [0.0, 0.7, 0.68, 0.68, 1.88, 5.6, 2.4], [2.2, 0.68, 0.68, 0.68, 1.9, 5.6, 2.0]]
		h.body(pod, func(z: float, a: float) -> Color: return Hull.BLACK if z < -1.66 else coat(z, a), 20, 0.45, [-1.66], [-0.9])
		h.plate(pod, -0.6, 1.6, -0.35, 0.35, W, 0.06)
		h.plate(pod, -0.4, 1.5, 0.42, 0.56, O, 0.03)
		h.jet(Vector3(5.6, 1.9, 4.3), 0.68, 2.3)
		h.wing([[Vector3(5.75, 2.4, 0.7), 2.3, 0.18], [Vector3(6.3, 3.7, 2.5), 1.1, 0.09]], func(s: float, x: float, _top: bool) -> Color: return O if s > 0.66 else (G if x > 0.66 else W), Vector3(0.92, -0.38, 0))
		h.lamp(Vector3(6.32, 3.72, 3.4), Vector3(0.05, 0.06, 0.3), Color(1.0, 0.25, 0.15))
		h.body([[1.6, 0.6, 0.5, 0.5, 2.15, 1.2, 3.0], [3.4, 0.86, 0.8, 0.8, 2.15, 1.25, 2.4], [4.2, 0.84, 0.84, 0.84, 2.15, 1.25, 2.0]], coat, 18, 0.5)
		h.jet(Vector3(1.25, 2.15, 6.5), 0.85, 2.5)
		h.pipe([Vector3(1.5, 1.1, -3.4), Vector3(1.75, 1.08, -1.0), Vector3(1.8, 1.1, 2.2)], 0.07, O))
	Inside.hollow(h, hull, -5.2, 1.05)
	Inside.hollow(h, glass, -5.2, 1.05, 2.6)
	return {"body": h.mesh(), "leg": leg(), "gear": [[Vector3(0, 0, -4.4), 0.9, 1.15], [Vector3(2.3, 0, 2.4), 1.0, 1.3], [Vector3(-2.3, 0, 2.4), 1.0, 1.3]],
		"guns": [Vector3(0.26, 3.86, -1.3), Vector3(-0.26, 3.86, -1.3)],
		"jets": [[Vector3(1.25, 2.15, 6.44), 0.54], [Vector3(-1.25, 2.15, 6.44), 0.54], [Vector3(5.6, 1.9, 4.24), 0.42], [Vector3(-5.6, 1.9, 4.24), 0.42]],
		"lifts": [[Vector3(0, 0.98, -3.6), 0.36], [Vector3(3.6, 1.6, 1.4), 0.5], [Vector3(-3.6, 1.6, 1.4), 0.5]]}

## Kept apart because the room inside follows them, see inside.gd.
const HERON_HULL := [[-7.1, 0.08, 0.05, 0.05, 1.7, 0, 2.2], [-6.7, 0.55, 0.28, 0.26, 1.7, 0, 2.5], [-5.2, 1.2, 0.62, 0.58, 1.8, 0, 2.9], [-3.0, 1.7, 0.92, 0.85, 1.95, 0, 3.1], [0.0, 2.15, 1.12, 1.02, 2.1, 0, 3.3], [3.2, 2.1, 1.08, 1.0, 2.15, 0, 3.3], [5.0, 1.4, 0.78, 0.72, 2.2, 0, 3.0]]
const HERON_GLASS := [[-5.5, 0.05, 0.03, 0.03, 2.3, 0, 2.2], [-4.85, 0.72, 0.42, 0.2, 2.32, 0, 2.4], [-3.4, 1.05, 0.95, 0.3, 2.42, 0, 2.5], [-2.2, 1.05, 1.02, 0.3, 2.5, 0, 2.5], [0.0, 0.86, 0.78, 0.3, 2.7, 0, 2.6], [3.4, 0.3, 0.2, 0.3, 3.05, 0, 2.3]]
const WREN_HULL := [[-5.15, 0.05, 0.03, 0.03, 1.14, 0, 2.2], [-4.85, 0.27, 0.15, 0.13, 1.15, 0, 2.4], [-3.7, 0.6, 0.33, 0.28, 1.2, 0, 2.7], [-2.0, 0.98, 0.5, 0.4, 1.3, 0, 3.0], [0.2, 1.3, 0.62, 0.5, 1.4, 0, 3.2], [2.4, 1.26, 0.58, 0.48, 1.45, 0, 3.2], [3.7, 0.86, 0.4, 0.36, 1.48, 0, 3.0]]
const WREN_GLASS := [[-3.25, 0.04, 0.02, 0.02, 1.6, 0, 2.2], [-2.75, 0.33, 0.2, 0.1, 1.62, 0, 2.3], [-1.5, 0.57, 0.6, 0.2, 1.68, 0, 2.3], [-0.3, 0.56, 0.68, 0.2, 1.72, 0, 2.3], [1.2, 0.34, 0.42, 0.2, 1.8, 0, 2.3], [2.9, 0.06, 0.08, 0.1, 1.9, 0, 2.2]]
const PELICAN_HULL := [[-9.5, 0.3, 0.2, 0.2, 2.1, 0, 2.4], [-9.1, 1.0, 0.7, 0.7, 2.15, 0, 2.8], [-7.6, 1.6, 1.12, 1.1, 2.25, 0, 3.2], [-3.4, 1.85, 1.32, 1.28, 2.4, 0, 4.0], [5.4, 1.85, 1.32, 1.28, 2.4, 0, 4.0], [7.4, 1.3, 1.0, 0.95, 2.4, 0, 3.4]]
const PELICAN_GLASS := [[-7.3, 0.08, 0.04, 0.04, 3.35, 0, 2.2], [-6.5, 0.9, 0.52, 0.2, 3.36, 0, 2.6], [-4.9, 1.2, 1.12, 0.3, 3.5, 0, 2.8], [-3.7, 1.2, 1.18, 0.3, 3.55, 0, 2.8], [-1.9, 1.05, 0.95, 0.3, 3.6, 0, 2.8], [-1.2, 0.8, 0.6, 0.3, 3.6, 0, 2.6]]

## Hauler: a round cab, a raised bridge, tanks and containers in a frame, and four heavy engines.
static func pelican() -> Dictionary:
	var h := Curved.new()
	var hull := PELICAN_HULL
	h.body(hull, func(z: float, a: float) -> Color: return N if z < -8.9 else coat(z, a) if z < -3.0 or z > 4.6 else (Curved.STEEL if a < 0.7 else N), 22, 0.7, [-8.9, -3.0, 4.6], [-6.6, -3.0, 4.6])
	h.plate(hull, -8.6, -7.0, -0.36, 0.36, O)
	var glass := PELICAN_GLASS
	canopy(h, glass, -3.55, [-6.1, -4.9])
	if not Hull.rough: h.box(Vector3(0.6, 5.1, -2.4), Vector3(0.06, 1.1, 0.06), Curved.STEEL, 0.0)
	if not Hull.rough: h.lamp(Vector3(0.6, 5.68, -2.4), Vector3(0.1, 0.1, 0.1), Color(1.0, 0.3, 0.2))
	# containers on the back, with rounded edges and ribs
	for z in 3:
		var tone: Color = [O, W, Color("4f7f8c")][z]
		var at := -0.1 + z * 1.62
		var crate := [[at - 0.74, 1.3, 0.62, 0.62, 4.3, 0, 7.0], [at - 0.68, 1.42, 0.7, 0.7, 4.3, 0, 7.0], [at + 0.68, 1.42, 0.7, 0.7, 4.3, 0, 7.0], [at + 0.74, 1.3, 0.62, 0.62, 4.3, 0, 7.0]]
		h.body(crate, tone, 16, 2.0, [], [at - 0.36, at + 0.36])
	# engine tower
	h.body([[4.5, 0.9, 0.5, 0.6, 4.2, 0, 3.4], [5.1, 1.4, 0.95, 0.9, 4.3, 0, 3.6], [6.9, 1.35, 0.9, 0.9, 4.3, 0, 3.6], [7.8, 0.7, 0.4, 0.6, 4.1, 0, 3.0]], func(z: float, a: float) -> Color: return O if z > 5.6 and z < 6.1 else coat(z, a), 18, 0.6, [5.6, 6.1], [5.3])
	# the windows and the door of the room inside
	for w in Deck.PLANS.ship_pelican.windows:
		var a0: float = Inside.angle(hull, w[1], w[4], 0.0) * w[0]
		var a1: float = Inside.angle(hull, w[1], w[3], 0.0) * w[0]
		h.plate(hull, w[1] - 0.12, w[2] + 0.12, a0 - 0.03 * w[0], a1 + 0.03 * w[0], N, 0.05)
		h.plate(hull, w[1], w[2], a0, a1, Curved.PANE, 0.08, Hull.GLASS)
	h.plate(hull, -2.12, -1.04, 0.2, 0.75, N, 0.03)
	h.plate(hull, -2.04, -1.12, 0.22, 0.73, W, 0.06)
	h.plate(hull, -1.82, -1.34, 0.33, 0.43, Curved.PANE, 0.075, Hull.GLASS)
	h.plate(hull, -2.04, -1.12, 0.6, 0.66, O, 0.07)
	if not Hull.rough: h.lamp(Curved.on(hull, -1.58, 0.17, 0.05), Vector3(0.06, 0.05, 0.5))
	h.pair(func() -> void:
		h.lamp(Vector3(0.62, 2.3, -9.3), Vector3(0.36, 0.12, 0.1))
		h.plate(hull, -6.4, -3.2, 0.3, 0.52, W, 0.06)
		h.plate(hull, -6.2, -3.6, 0.55, 0.66, O, 0.04)
		if not Hull.rough: h.gun(Vector3(1.25, 1.55, -9.3), 2.2, 0.1)
		# round tanks along the sides
		for z in [2.35]:
			h.turn(Vector3(2.62, 2.5, z), [[-1.35, 0.0, G], [-1.3, 0.45, G], [-1.05, 0.74, W], [-0.5, 0.8, W], [-0.35, 0.8, O], [0.35, 0.8, W], [1.05, 0.74, G], [1.3, 0.45, G], [1.35, 0.0, G]], 8 if Hull.rough else 14)
			if not Hull.rough: for k in [-0.8, 0.8]: h.turn(Vector3(2.62, 2.5, z + k), [[-0.06, 0.86, N], [0.06, 0.86, N]], 14)
		if not Hull.rough: h.pipe([Vector3(2.45, 3.4, 0.9), Vector3(2.45, 3.45, 4.4), Vector3(1.6, 3.9, 5.2)], 0.09, Curved.STEEL)
		h.wing([[Vector3(1.78, 2.2, 0.8), 5.6, 0.75], [Vector3(4.0, 2.15, 1.7), 4.6, 0.6], [Vector3(6.2, 2.1, 2.4), 3.6, 0.5]], func(s: float, x: float, top: bool) -> Color:
			if x < 0.09: return Curved.STEEL
			if s > 0.66 and s < 0.84: return O if top else N
			if x > 0.66: return G if top else N
			return W if top else Curved.STEEL)
		var pod := [[0.6, 0.5, 0.5, 0.5, 2.15, 6.3, 2.2], [0.95, 0.85, 0.82, 0.82, 2.15, 6.3, 2.4], [2.6, 1.02, 1.0, 1.0, 2.16, 6.3, 2.5], [4.6, 0.98, 0.98, 0.98, 2.17, 6.3, 2.0]]
		h.body(pod, func(z: float, a: float) -> Color: return Hull.BLACK if z < 0.64 else coat(z, a), 18, 0.6, [0.64], [1.6])
		h.plate(pod, 1.9, 4.2, -0.35, 0.35, W, 0.07)
		h.plate(pod, 1.9, 4.0, 0.42, 0.56, O, 0.04)
		h.jet(Vector3(6.3, 2.17, 7.3), 0.98, 2.9)
		h.lamp(Vector3(7.3, 2.2, 3.4), Vector3(0.04, 0.12, 0.7))
		h.body([[4.4, 0.7, 0.7, 0.7, 2.3, 1.2, 3.0], [6.0, 1.08, 1.08, 1.08, 2.35, 1.28, 2.2], [6.6, 1.06, 1.06, 1.06, 2.35, 1.28, 2.0]], coat, 18, 0.6)
		h.jet(Vector3(1.28, 2.35, 9.3), 1.06, 2.9))
	Inside.hollow(h, hull, -7.4, 4.3)
	Inside.finer(h, glass, -3.45, -1.1) # only after the cut above: what it adds lies a little inside of the hull
	Inside.hollow(h, glass, -7.2, -1.1, 3.62)
	return {"body": h.mesh(), "leg": leg(), "gear": [[Vector3(0.9, 0, -6.6), 0.95, 1.25], [Vector3(-0.9, 0, -6.6), 0.95, 1.25], [Vector3(2.6, 0, 3.0), 1.1, 1.6], [Vector3(-2.6, 0, 3.0), 1.1, 1.6]],
		"guns": [Vector3(1.25, 1.55, -9.4), Vector3(-1.25, 1.55, -9.4)],
		"jets": [[Vector3(1.28, 2.35, 9.24), 0.68], [Vector3(-1.28, 2.35, 9.24), 0.68], [Vector3(6.3, 2.17, 7.24), 0.62], [Vector3(-6.3, 2.17, 7.24), 0.62]],
		"lifts": [[Vector3(0, 1.02, -6.0), 0.5], [Vector3(4.2, 1.7, 3.8), 0.66], [Vector3(-4.2, 1.7, 3.8), 0.66]]}
