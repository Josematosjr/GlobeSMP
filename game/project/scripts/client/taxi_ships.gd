class_name TaxiShips
extends RefCounted
## The ships Meridian lends: the two taxis, white with orange stripes over a dark belly, a row of windows and a door on
## each side, a lit sign on the roof and one tall fin with the M. The other services fly the same two hulls in their own
## colour, with what they need on the roof and the sides: see service().
## Made like the ships in ship_shapes.gd, the same for every driver.

const W := Curved.WHITE
const G := Curved.GREY
const N := Curved.NIGHT
const O := Hull.ORANGE
const WARM := Color(1.0, 0.74, 0.36)

## The M of Meridian, flat on a wall that looks to +x. at: its middle, high: its height.
static func letter(h: Hull, at: Vector3, high: float, col: Color, m := Hull.BODY) -> void:
	if Hull.rough: return
	var w := high * 0.46
	var t := high * 0.1
	var x := Vector3(1, 0, 0)
	for s in [-1.0, 1.0]:
		h.slab(at + Vector3(0, -high * 0.5, s * w - t), at + Vector3(0, -high * 0.5, s * w + t), 0.02, at + Vector3(0, high * 0.5, s * w - t), at + Vector3(0, high * 0.5, s * w + t), 0.02, col, x, m)
		h.slab(at + Vector3(0.002, high * 0.5, s * w - t), at + Vector3(0.002, high * 0.5, s * w + t), 0.02, at + Vector3(0.002, -high * 0.2, -t), at + Vector3(0.002, -high * 0.2, t), 0.02, col, x, m)

## Windows along the side of a body, warm light behind some of them.
static func windows(h: Curved, sec: Array, from: float, wide: float, gap: float, count: int, a0: float, a1: float) -> void:
	h.plate(sec, from - 0.16, from + count * (wide + gap) - gap + 0.16, a0 - 0.035, a1 + 0.035, N, 0.03)
	for i in count:
		var z := from + i * (wide + gap)
		h.plate(sec, z, z + wide, a0, a1, Curved.PANE if i % 2 else Curved.PANE.lightened(0.12), 0.05, Hull.GLASS)

## The sign on the roof: dark, with a lit word in front and behind that reads as a bar from afar.
static func sign_(h: Curved, at: Vector3, w: float) -> void:
	h.box(at, Vector3(w, 0.3, 0.42), N, 0.06)
	for z in [-0.22, 0.22]: h.lamp(at + Vector3(0, 0.02, z), Vector3(w * 0.8, 0.16, 0.03), WARM)

## The small ship of every service of Meridian. o: "hue" of the stripes, "skin" of the body, "tip": where the wing ends,
## "windows", "fin", and what makes each one different: "roof" and "side", which draw on it (side: once, for both sides).
static func cab(o := {}) -> Dictionary:
	var hue: Color = o.get("hue", O)
	var skin: Color = o.get("skin", W)
	var tip: Vector3 = o.get("tip", Vector3(3.95, 1.24, 2.6))
	var h := Curved.new()
	var hull := [[-5.9, 0.06, 0.04, 0.04, 1.3, 0, 2.2], [-5.5, 0.5, 0.2, 0.18, 1.3, 0, 2.5], [-4.2, 1.05, 0.44, 0.4, 1.4, 0, 3.0], [-2.4, 1.5, 0.74, 0.62, 1.58, 0, 3.4], [0.0, 1.72, 0.98, 0.74, 1.72, 0, 3.6], [2.8, 1.66, 0.96, 0.72, 1.76, 0, 3.6], [4.3, 1.2, 0.74, 0.58, 1.8, 0, 3.2]]
	h.body(hull, func(z: float, a: float) -> Color: return N if z > 4.2 or a > 0.6 else (hue if z < -5.35 else skin), 28, 0.4, [-5.35, 4.2], [-3.9, 3.3])
	h.lamp(Vector3(0, 1.22, -5.78), Vector3(0.34, 0.07, 0.1), Hull.BLUE)
	var glass := [[-4.5, 0.05, 0.03, 0.03, 1.86, 0, 2.3], [-3.9, 0.66, 0.26, 0.2, 1.88, 0, 2.6], [-2.7, 0.98, 0.66, 0.3, 2.0, 0, 2.8], [-1.5, 1.04, 0.82, 0.3, 2.1, 0, 3.0], [0.8, 0.98, 0.78, 0.3, 2.2, 0, 3.0], [3.0, 0.62, 0.42, 0.3, 2.3, 0, 2.8], [3.9, 0.3, 0.16, 0.3, 2.34, 0, 2.6]]
	ShipShapes.canopy(h, glass, -1.55, [-3.3, -2.5], N)
	h.plate(glass, -1.2, 2.6, -0.1, 0.1, hue, 0.05)
	if o.has("roof"): o.roof.call(h)
	else: sign_(h, Vector3(0, 3.06, -0.5), 1.0)
	h.pair(func() -> void:
		h.plate(hull, -5.2, -1.9, 0.1, 0.2, hue, 0.035) # the stripe from the nose
		h.plate(hull, -5.0, -3.0, 0.42, 0.52, hue, 0.03)
		if o.has("side"): o.side.call(h, hull)
		if o.get("windows", true): windows(h, hull, -0.2, 0.62, 0.16, 3, 0.31, 0.44)
		# the door between two seams, with its handle and a lit step
		h.plate(hull, -1.75, -0.55, 0.26, 0.57, skin, 0.06)
		h.plate(hull, -1.55, -0.75, 0.31, 0.43, Curved.PANE, 0.085, Hull.GLASS)
		h.plate(hull, -1.0, -0.72, 0.475, 0.495, N, 0.085)
		h.plate(hull, -1.7, -0.6, 0.6, 0.625, WARM, 0.03, Hull.GLOW)
		h.plate(hull, -0.35, 2.4, 0.5, 0.56, hue, 0.05)
		# the engine house, dark with a white lid and a blue line
		var house := [[-0.6, 0.3, 0.26, 0.3, 1.42, 2.2, 3.4], [0.1, 0.52, 0.46, 0.44, 1.44, 2.2, 3.4], [2.6, 0.62, 0.56, 0.54, 1.5, 2.2, 3.0], [4.0, 0.58, 0.56, 0.56, 1.54, 2.15, 2.2]]
		h.body(house, func(z: float, a: float) -> Color: return Hull.BLACK if z < -0.56 else (skin if a < 0.36 else (G if a < 0.44 else N)), 22, 0.4, [-0.56], [0.7, 2.9])
		h.plate(house, 0.3, 2.7, -0.2, 0.2, hue, 0.04)
		h.lamp(Vector3(2.82, 1.42, 1.5), Vector3(0.05, 0.09, 1.7), Hull.BLUE)
		h.lamp(Vector3(2.6, 1.42, -0.18), Vector3(0.12, 0.1, 0.24), WARM)
		h.jet(Vector3(2.15, 1.54, 5.6), 0.6, 2.0, Curved.WHITE, hue)
		# a short wing that carries the lights
		h.wing([[Vector3(2.6, 1.42, 1.4), 2.6, 0.24], [tip, 1.5, 0.12]], func(s: float, x: float, top: bool) -> Color:
			if s > 0.72: return hue if top else N
			return skin if top and x < 0.66 else (G if top else N))
		h.lamp(tip + Vector3(0.03, 0.01, 0.8), Vector3(0.05, 0.07, 0.6), Color(1.0, 0.25, 0.15)))
	h.jet(Vector3(0, 1.84, 5.7), 0.78, 1.8, Curved.WHITE, hue)
	if o.get("fin", true): _fin(h, Vector3(0, 2.6, 2.3), 2.5, 1.7, 2.6, hue)
	return {"body": h.mesh(), "leg": ShipShapes.leg(), "gear": [[Vector3(0, 0, -3.3), 0.85, 0.95], [Vector3(1.5, 0, 2.2), 0.95, 1.05], [Vector3(-1.5, 0, 2.2), 0.95, 1.05]], "guns": [],
		"jets": [[Vector3(0, 1.84, 5.64), 0.5], [Vector3(2.15, 1.54, 5.54), 0.36], [Vector3(-2.15, 1.54, 5.54), 0.36]],
		"lifts": [[Vector3(0, 1.0, -3.0), 0.3], [Vector3(2.2, 0.96, 1.4), 0.38], [Vector3(-2.2, 0.96, 1.4), 0.38]]}

## One tall fin, white in front, a dark field with the M on both sides, orange at the tip.
static func _fin(h: Curved, at: Vector3, chord: float, high: float, back: float, hue := O) -> void:
	h.wing([[at, chord, 0.3], [at + Vector3(0, high, back * 0.62), chord * 0.62, 0.17]], func(s: float, x: float, _top: bool) -> Color:
		if s > 0.8: return hue
		return W if x < 0.16 else (N if x < 0.8 else G), Vector3.RIGHT, Hull.BODY, 6)
	h.pair(func() -> void: letter(h, at + Vector3(0.13, high * 0.42, back * 0.26 + chord * 0.43), high * 0.52, hue.lightened(0.12)))
	h.lamp(at + Vector3(0, high + 0.03, back * 0.62 + chord * 0.3), Vector3(0.08, 0.06, chord * 0.4), Color(1.0, 0.25, 0.15))

## The big one.
static func liner(o := {}) -> Dictionary:
	var hue: Color = o.get("hue", O)
	var skin: Color = o.get("skin", W)
	var h := Curved.new()
	var hull := [[-8.5, 0.08, 0.05, 0.05, 1.8, 0, 2.2], [-8.0, 0.7, 0.32, 0.28, 1.8, 0, 2.6], [-6.4, 1.45, 0.7, 0.6, 1.95, 0, 3.1], [-4.2, 1.95, 1.08, 0.86, 2.15, 0, 3.5], [-1.0, 2.15, 1.3, 1.0, 2.3, 0, 3.8], [4.0, 2.12, 1.28, 1.0, 2.35, 0, 3.8], [6.2, 1.5, 0.96, 0.8, 2.4, 0, 3.3]]
	h.body(hull, func(z: float, a: float) -> Color: return N if z > 6.05 or a > 0.6 else (hue if z < -7.8 else skin), 30, 0.5, [-7.8, 6.05], [-5.9, 4.7])
	h.lamp(Vector3(0, 1.7, -8.36), Vector3(0.5, 0.08, 0.1), Hull.BLUE)
	var glass := [[-6.9, 0.06, 0.03, 0.03, 2.6, 0, 2.3], [-6.1, 0.9, 0.36, 0.2, 2.64, 0, 2.6], [-4.6, 1.3, 0.86, 0.3, 2.8, 0, 2.8], [-3.0, 1.36, 1.04, 0.3, 2.95, 0, 3.0], [1.0, 1.26, 0.96, 0.3, 3.05, 0, 3.0], [4.4, 0.8, 0.5, 0.3, 3.15, 0, 2.8], [5.7, 0.36, 0.2, 0.3, 3.2, 0, 2.6]]
	ShipShapes.canopy(h, glass, -3.1, [-5.3, -4.3], N)
	h.plate(glass, -2.7, 3.9, -0.1, 0.1, hue, 0.05)
	if o.has("roof"): o.roof.call(h)
	else: sign_(h, Vector3(0, 4.12, -1.9), 1.4)
	h.pair(func() -> void:
		h.plate(hull, -7.6, -3.5, 0.1, 0.19, hue, 0.04)
		h.plate(hull, -7.2, -4.9, 0.42, 0.52, hue, 0.035)
		if o.has("side"): o.side.call(h, hull)
		if o.get("windows", true): windows(h, hull, -1.5, 0.74, 0.2, 6, 0.3, 0.42)
		h.plate(hull, -3.3, -1.85, 0.24, 0.57, skin, 0.07)
		h.plate(hull, -3.05, -2.1, 0.29, 0.42, Curved.PANE, 0.1, Hull.GLASS)
		h.plate(hull, -2.45, -2.1, 0.475, 0.495, N, 0.1)
		h.plate(hull, -3.2, -1.95, 0.6, 0.62, WARM, 0.03, Hull.GLOW)
		h.plate(hull, -1.6, 4.0, 0.48, 0.54, hue, 0.06)
		var house := [[-1.4, 0.36, 0.34, 0.36, 1.85, 2.9, 3.4], [-0.4, 0.68, 0.6, 0.58, 1.88, 2.9, 3.4], [3.6, 0.82, 0.76, 0.72, 1.95, 2.9, 3.0], [5.6, 0.76, 0.74, 0.74, 2.0, 2.85, 2.2]]
		h.body(house, func(z: float, a: float) -> Color: return Hull.BLACK if z < -1.35 else (skin if a < 0.36 else (G if a < 0.44 else N)), 22, 0.5, [-1.35], [0.4, 3.9])
		h.plate(house, -0.1, 3.8, -0.2, 0.2, hue, 0.05)
		h.lamp(Vector3(3.72, 1.86, 1.8), Vector3(0.05, 0.11, 2.6), Hull.BLUE)
		h.lamp(Vector3(3.42, 1.86, -0.8), Vector3(0.14, 0.12, 0.3), WARM)
		h.jet(Vector3(2.85, 2.0, 7.9), 0.8, 2.6, Curved.WHITE, hue)
		h.wing([[Vector3(3.5, 1.9, 1.8), 3.8, 0.32], [Vector3(5.4, 1.66, 3.6), 2.1, 0.16]], func(s: float, x: float, top: bool) -> Color:
			if s > 0.72: return hue if top else N
			return skin if top and x < 0.66 else (G if top else N))
		h.lamp(Vector3(5.44, 1.67, 4.7), Vector3(0.05, 0.08, 0.8), Color(1.0, 0.25, 0.15)))
	h.jet(Vector3(0, 2.46, 8.1), 1.02, 2.4, Curved.WHITE, hue)
	_fin(h, Vector3(0, 3.5, 3.6), 3.4, 1.75, 3.2, hue)
	return {"body": h.mesh(), "leg": ShipShapes.leg(), "gear": [[Vector3(0, 0, -5.2), 1.0, 1.25], [Vector3(2.0, 0, 3.2), 1.1, 1.4], [Vector3(-2.0, 0, 3.2), 1.1, 1.4]], "guns": [],
		"jets": [[Vector3(0, 2.46, 8.04), 0.66], [Vector3(2.85, 2.0, 7.84), 0.5], [Vector3(-2.85, 2.0, 7.84), 0.5]],
		"lifts": [[Vector3(0, 1.3, -4.6), 0.4], [Vector3(2.9, 1.3, 1.8), 0.52], [Vector3(-2.9, 1.3, 1.8), 0.52]]}

# ------------------------------------------------------------------ the other services
const BLUE := Color("3f7fd6")
const GREEN := Color("2fae7c")
const YELLOW := Color("f2b632")
const VIOLET := Color("8d5fd0")

static func service(item: String) -> Dictionary:
	match item:
		"post_courier": return cab({"hue": BLUE, "windows": false, "tip": Vector3(3.6, 1.3, 2.3), "roof": _rack.bind(Vector3(0, 2.86, 0.7), 1.0), "side": func(h: Curved, hull: Array) -> void: _hold(h, hull, -0.25, 2.5, 3)})
		"post_freighter": return liner({"hue": BLUE, "windows": false, "roof": _rack.bind(Vector3(0, 3.95, 0.6), 1.5), "side": func(h: Curved, hull: Array) -> void:
			_hold(h, hull, -1.5, 0.9, 3)
			_hold(h, hull, 1.3, 3.7, 3)})
		"medic_ambulance": return cab({"hue": GREEN, "tip": Vector3(3.8, 2.0, 3.1), "windows": false, "roof": _bar, "side": _healer})
		"repair_tug": return cab({"hue": YELLOW, "skin": Color("ffd15c"), "tip": Vector3(3.3, 1.3, 2.2), "windows": false, "fin": false, "roof": _crane, "side": _stripes})
		"survey_scout": return cab({"hue": VIOLET, "tip": Vector3(4.35, 1.5, 3.2), "roof": _ear, "side": _nose})
	return cab()

## Big doors in the side of the hold, with ribs and a lit step.
static func _hold(h: Curved, hull: Array, from: float, to: float, ribs: int) -> void:
	h.plate(hull, from, to, 0.2, 0.57, G, 0.05)
	h.plate(hull, from + 0.1, to - 0.1, 0.22, 0.55, W, 0.09)
	for i in ribs: h.plate(hull, from + (to - from) * (i + 0.5) / ribs - 0.06, from + (to - from) * (i + 0.5) / ribs + 0.06, 0.23, 0.54, BLUE, 0.13)
	h.plate(hull, from + 0.1, to - 0.1, 0.36, 0.4, BLUE, 0.12)
	h.plate(hull, from + 0.2, to - 0.2, 0.6, 0.622, WARM, 0.03, Hull.GLOW)

## Parcels under a net on the roof, and a blue lamp.
static func _rack(h: Curved, at: Vector3, k: float) -> void:
	h.box(at, Vector3(1.3, 0.1, 2.7) * k, N, 0.03)
	for s in [-1.0, 1.0]: h.box(at + Vector3(s * 0.66, 0.16, 0) * k, Vector3(0.07, 0.07, 2.7) * k, G, 0.02)
	for q in [[-0.28, 0.32, -0.9, 0.62, 0.54, 0.7, "b9814b"], [0.34, 0.26, -0.8, 0.5, 0.42, 0.6, "d9a868"], [0.05, 0.36, 0.0, 0.95, 0.62, 0.8, "a56c3c"], [-0.25, 0.26, 0.85, 0.6, 0.42, 0.66, "5f8fd0"], [0.35, 0.3, 0.8, 0.5, 0.5, 0.6, "b9814b"]]:
		h.box(at + Vector3(q[0], q[1], q[2]) * k, Vector3(q[3], q[4], q[5]) * k, Color(q[6]), 0.05)
		h.box(at + Vector3(q[0], q[1], q[2]) * k, Vector3(q[3] + 0.02, q[4] + 0.02, 0.09) * k, Color("f3ead8"), 0.0)
	h.lamp(at + Vector3(0, 0.12, -1.45) * k, Vector3(0.8, 0.12, 0.1) * k, Hull.BLUE)

## Lights across the roof, green and white.
static func _bar(h: Curved) -> void:
	h.box(Vector3(0, 3.0, -0.6), Vector3(1.9, 0.16, 0.5), N, 0.05)
	for s in [-1.0, 1.0]:
		h.lamp(Vector3(s * 0.62, 3.17, -0.6), Vector3(0.56, 0.24, 0.42), Color(0.25, 1.0, 0.62))
		h.lamp(Vector3(s * 0.2, 3.15, -0.6), Vector3(0.24, 0.2, 0.42), Color(0.9, 1.0, 0.96))
	h.box(Vector3(0, 2.98, 1.0), Vector3(0.9, 0.14, 1.2), G, 0.05)

static func _healer(h: Curved, hull: Array) -> void:
	h.plate(hull, -0.3, 2.4, 0.2, 0.47, Color("f7faf8"), 0.05) # a white field with a green plus, and one window
	h.plate(hull, 0.12, 0.42, 0.225, 0.445, GREEN, 0.08)
	h.plate(hull, -0.16, 0.7, 0.3, 0.37, GREEN, 0.08)
	h.plate(hull, 1.0, 2.2, 0.25, 0.41, N, 0.07)
	h.plate(hull, 1.08, 2.12, 0.265, 0.395, Curved.PANE.lightened(0.15), 0.09, Hull.GLASS)

## A crane that lies over the tail, with its hook, and two small fins.
static func _crane(h: Curved) -> void:
	h.box(Vector3(0, 2.96, 0.9), Vector3(1.0, 0.5, 1.0), N, 0.08)
	h.drum(Vector3(0, 3.3, 0.9), Vector3.UP, 0.42, 0.3, 12, G)
	var foot := Vector3(0, 3.45, 0.9)
	var head := Vector3(0, 4.15, 4.5)
	for s in [-1.0, 1.0]:
		h.pipe([foot + Vector3(s * 0.26, 0, 0), head + Vector3(s * 0.1, 0, 0)], 0.09, YELLOW)
		h.pipe([foot + Vector3(s * 0.26, 0.42, 0.1), head + Vector3(s * 0.1, 0.12, 0)], 0.06, YELLOW)
	for i in 6: h.box(foot.lerp(head, (i + 0.5) / 6.0) + Vector3(0, 0.16, 0), Vector3(0.5 - i * 0.05, 0.3 - i * 0.03, 0.08), N, 0.02)
	h.pipe([head, head + Vector3(0, -0.75, 0.1)], 0.035, N)
	h.box(head + Vector3(0, -0.85, 0.1), Vector3(0.16, 0.24, 0.3), O, 0.05)
	h.box(head, Vector3(0.34, 0.3, 0.3), N, 0.06)
	for s in [-1.0, 1.0]: h.lamp(Vector3(s * 0.62, 3.06, -0.5), Vector3(0.3, 0.26, 0.3), Hull.AMBER)
	h.pair(func() -> void: h.wing([[Vector3(2.2, 2.0, 2.7), 1.5, 0.2], [Vector3(2.45, 3.0, 3.6), 0.9, 0.1]], func(s: float, _x: float, _top: bool) -> Color: return N if s > 0.75 else YELLOW, Vector3.RIGHT, Hull.BODY, 5))

static func _stripes(h: Curved, hull: Array) -> void:
	for i in 7: h.plate(hull, -4.7 + i * 0.4, -4.5 + i * 0.4, 0.5, 0.58, N, 0.05)
	h.plate(hull, -0.3, 2.5, 0.24, 0.46, N, 0.05) # drawers for tools
	for i in 3: for k in 2:
		h.plate(hull, -0.2 + i * 0.9, 0.6 + i * 0.9, 0.255 + k * 0.1, 0.34 + k * 0.1, G, 0.08)
		h.plate(hull, 0.05 + i * 0.9, 0.35 + i * 0.9, 0.29 + k * 0.1, 0.305 + k * 0.1, YELLOW, 0.11)

## The dish that listens, on a neck behind the cabin.
static func _ear(h: Curved) -> void:
	h.drum(Vector3(0, 3.05, 0.6), Vector3.UP, 0.34, 0.5, 12, G)
	var old := h.t
	h.t = Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3(0, 3.5, 0.55))
	h.turn(Vector3.ZERO, [[-0.02, 0.0, G], [-0.1, 0.7, G], [-0.32, 1.0, VIOLET], [-0.36, 1.08, VIOLET], [-0.12, 0.85, W], [0.05, 0.5, W], [0.1, 0.0, W]], 20)
	h.pipe([Vector3(0, 0, 0), Vector3(0, 0, -0.75)], 0.04, N)
	h.lamp(Vector3(0, 0, -0.8), Vector3(0.16, 0.16, 0.16), WARM)
	h.t = old

## The nose is of glass, from above to below.
static func _nose(h: Curved, hull: Array) -> void:
	h.plate(hull, -5.3, -2.75, 0.24, 0.9, N, 0.04)
	for i in 3: h.plate(hull, -5.2 + i * 0.82, -4.46 + i * 0.82, 0.27, 0.86, Curved.PANE.lightened(0.08 * i), 0.07, Hull.GLASS)
