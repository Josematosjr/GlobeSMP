class_name InsideSmall
extends Inside
## The Wren and the Heron from the pilot's seat: nobody walks around in there, but it is somebody's home. Everything lies
## within the real hull (ship_shapes.gd) and is seen from the seat, forward and over the shoulder.

func _all(item: String) -> Array:
	match item:
		"ship_wren": _wren()
		"ship_heron": _heron()
	return _room()

## The hull around the seat, open to the canopy, and the roof behind the glass. clear: where the glass ends, back: the wall behind.
func _shell(hull: Array, glass: Array, front: float, clear: float, back: float, floor_: float, frames: Array, frame := 0.09) -> void:
	var tone := func(z: float, y: float) -> Color:
		if y < floor_ + 0.42: return PANEL2
		return PANEL if fposmod(z + 9.0, 0.8) > 0.02 else DARKER
	var open := func(z: float) -> float: # where the hull meets the canopy
		var wide: float = at(glass, z)[1] - 0.04
		var a := 0.0
		while a < 0.45 and on(hull, z, a, -0.1).x < wide: a += 0.004
		return a
	for s in [1.0, -1.0]:
		flip = s < 0
		var n := ceili((back - front) / 0.3)
		for k in n:
			var z0 := lerpf(front, back, float(k) / n)
			var z1 := lerpf(front, back, float(k + 1) / n)
			_strip(hull, z0, z1, open.call(z0), open.call(z1), angle(hull, z0, floor_ - 0.02), angle(hull, z1, floor_ - 0.02), tone, [])
			pipe([Vector3(on(hull, z0, open.call(z0), -0.1).x, on(hull, z0, open.call(z0), -0.1).y + 0.01, z0), Vector3(on(hull, z1, open.call(z1), -0.1).x, on(hull, z1, open.call(z1), -0.1).y + 0.01, z1)], frame * 0.42, DARKER)
			var seal := [] # the rubber around the glass, over the edge of the skin
			for e in [[z0, 0.0], [z0, 0.13], [z1, 0.13], [z1, 0.0]]: seal.append(on(hull, e[0], open.call(e[0]) + e[1], 0.012))
			quad(seal, [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], DARKER)
		liner(glass, clear - 0.05, back, 0.0, 0.6, func(_z: float, _y: float) -> Color: return PANEL, -0.04, [], 0.25)
		for z in frames: rib(glass, z + 0.04, frame, 0.03, 0.0, 0.54, RIB, -0.01)
		rib(glass, clear, frame * 1.2, 0.045, 0.0, 0.54, RIB, -0.03)
	flip = false
	for o in [[hull, -0.09, 1.0, back, -1.0], [glass, -0.03, 0.62, back, -1.0], [hull, -0.09, 1.0, front, 1.0]]: # the walls behind and in front of the feet
		var way := Vector3(0, 0, o[4])
		for i in 24:
			var a := lerpf(-float(o[2]), float(o[2]), i / 24.0)
			var b := lerpf(-float(o[2]), float(o[2]), (i + 1) / 24.0)
			var p := on(o[0], o[3], a, o[1])
			var q := on(o[0], o[3], b, o[1])
			var low: float = floor_ - 0.02 if o[0] == hull else float(at(hull, back)[4]) + 0.3
			if maxf(p.y, q.y) <= low: continue
			var f := [Vector3(p.x, maxf(p.y, low), o[3]), Vector3(q.x, maxf(q.y, low), o[3]), Vector3(q.x, low, o[3]), Vector3(p.x, low, o[3])]
			quad(f, [way, way, way, way], f.map(func(e): return Vector2(e.x, e.y)), PANEL2)

## A string of small lights, hanging in bows.
func fairy(from: Vector3, to: Vector3, bows: int, sag := 0.07, size := 0.03) -> void:
	var pts := []
	var n := bows * 4
	for i in n + 1: pts.append(from.lerp(to, float(i) / n) - Vector3(0, sag * sin(PI * fposmod(i / 4.0, 1.0)), 0))
	pipe(pts, 0.004, DARKER)
	for i in n + 1: soft(pts[i] - Vector3(0, size * 0.7, 0), Vector3(size, size * 1.25, size), size * 0.42, [WARM.lightened(0.3), Color(1.0, 0.62, 0.42), Color(0.7, 0.9, 1.0)][i % 3], GLOW)

func photo(at_: Vector3, w: float, high: float, side: float, a: Color, b: Color) -> void: ## a picture on a side wall
	soft(at_, Vector3(0.02, high, w), 0.008, CREAM)
	soft(at_ - Vector3(side * 0.012, -high * 0.05, 0), Vector3(0.006, high * 0.72, w * 0.82), 0.002, a)
	soft(at_ - Vector3(side * 0.016, high * 0.12, 0), Vector3(0.004, high * 0.34, w * 0.82), 0.001, b)

func helmet(at_: Vector3, r: float) -> void:
	ball(at_ + Vector3(0, r, 0), r, CREAM, CREAM)
	soft(at_ + Vector3(0, r * 1.05, -r * 0.55), Vector3(r * 1.35, r * 0.85, r * 1.1), r * 0.38, Color("c98a2e"))
	soft(at_ + Vector3(0, r * 0.12, 0), Vector3(r * 1.7, r * 0.3, r * 1.7), r * 0.12, DARKER)

# ------------------------------------------------------------------ the Wren: a tight seat under glass
func _wren() -> void:
	const F := 0.98
	var hull: Array = ShipShapes.WREN_HULL
	var glass: Array = ShipShapes.WREN_GLASS
	_shell(hull, glass, -2.9, -0.15, 0.95, F, [-2.35], 0.07) # none beside the eyes
	ground(Vector3(-0.8, F, -2.9), Vector3(0.8, F, 0.95), 0.25, func(_x: float, _z: float) -> Color: return FLOOR)
	plain = true
	# the seat, low enough to look over
	soft(Vector3(0, F + 0.2, -1.05), Vector3(0.48, 0.14, 0.5), 0.06, SOFA)
	soft(Vector3(0, F + 0.48, -0.74), Vector3(0.48, 0.56, 0.13), 0.06, SOFA)
	soft(Vector3(0, F + 0.78, -0.72), Vector3(0.34, 0.09, 0.12), 0.04, COVER)
	plain = false
	# beside the arms
	for s in [-1.0, 1.0]:
		soft(Vector3(s * 0.52, F + 0.26, -1.15), Vector3(0.34, 0.54, 1.5), 0.05, PANEL2, BODY, 4)
		soft(Vector3(s * 0.52, F + 0.55, -1.15), Vector3(0.37, 0.05, 1.54), 0.022, RIB, BODY, 4)
		soft(Vector3(s * 0.342, F + 0.3, -1.15), Vector3(0.012, 0.02, 1.3), 0.004, WARM, GLOW)
	for k in 4: soft(Vector3(0.5, F + 0.59, -1.72 + k * 0.09), Vector3(0.06, 0.03, 0.05), 0.012, [WARM, TEAL, Color(1.0, 0.35, 0.2), TEAL][k], GLOW)
	for k in 3: soft(Vector3(0.6, F + 0.585, -1.7 + k * 0.12), Vector3(0.045, 0.02, 0.07), 0.008, [TEAL, WARM, TEAL][k], GLOW)
	mug(Vector3(0.52, F + 0.575, -1.25), Color("c9793a"))
	soft(Vector3(-0.53, F + 0.59, -1.6), Vector3(0.24, 0.02, 0.3), 0.006, CREAM) # a map, folded, with a pencil
	soft(Vector3(-0.53, F + 0.602, -1.6), Vector3(0.2, 0.006, 0.26), 0.002, Color("9fc0a8"))
	pipe([Vector3(-0.45, F + 0.615, -1.7), Vector3(-0.6, F + 0.615, -1.52)], 0.006, Color("d9a941"))
	pot(Vector3(-0.54, F + 0.575, -1.1), 0.05, Color("4f7f8c"), 31)
	# a little planet nods on its spring
	up(Vector3(-0.52, F + 0.575, -1.84), [[0.0, 0.03, DARKER], [0.012, 0.03, DARKER], [0.014, 0.006, RIB], [0.05, 0.006, RIB], [0.05, 0.0, RIB]], 8)
	ball(Vector3(-0.52, F + 0.655, -1.84), 0.034, Color("d9a941"), Color("c9793a"))
	pipe([Vector3(-0.572, F + 0.66, -1.84), Vector3(-0.52, F + 0.645, -1.79), Vector3(-0.468, F + 0.65, -1.84), Vector3(-0.52, F + 0.665, -1.89), Vector3(-0.572, F + 0.66, -1.84)], 0.005, CREAM)
	# behind the head: a bed for naps, as wide as the hull lets it be
	const B := 1.7
	soft(Vector3(0, B - 0.12, 0.2), Vector3(1.24, 0.24, 1.3), 0.05, PANEL2, BODY, 4)
	soft(Vector3(0, B - 0.06, -0.44), Vector3(1.0, 0.025, 0.02), 0.006, WARM, GLOW)
	plain = true
	soft(Vector3(0, B + 0.03, 0.18), Vector3(0.88, 0.1, 1.2), 0.045, CREAM, BODY, 4)
	soft(Vector3(0.02, B + 0.09, 0.0), Vector3(0.84, 0.08, 0.72), 0.038, COVER, BODY, 3)
	soft(Vector3(0.02, B + 0.105, -0.3), Vector3(0.86, 0.08, 0.16), 0.036, SOFA, BODY, 2)
	soft(Vector3(0.12, B + 0.15, 0.6), Vector3(0.44, 0.14, 0.26), 0.06, CREAM)
	soft(Vector3(-0.12, B + 0.2, 0.52), Vector3(0.24, 0.2, 0.1), 0.045, SOFA)
	plain = false
	books(Vector3(-0.42, B + 0.09, -0.2), 0.22, 2, 5)
	helmet(Vector3(0.3, B + 0.12, -0.22), 0.1)
	lamp_on(Vector3(-0.3, B + 0.06, 0.74))
	for s in [-1.0, 1.0]: fairy(Vector3(s * 0.5, 2.18, -0.1), Vector3(s * 0.3, 2.14, 0.9), 2, 0.05, 0.026)
	photo(Vector3(0.12, 2.0, 0.93), 0.02, 0.17, 1.0, CREAM, CREAM)
	soft(Vector3(0.0, 2.02, 0.93), Vector3(0.24, 0.18, 0.02), 0.008, CREAM)
	soft(Vector3(0.0, 2.03, 0.918), Vector3(0.2, 0.13, 0.006), 0.002, Color("35508f"))
	soft(Vector3(0.0, 1.995, 0.914), Vector3(0.2, 0.05, 0.004), 0.001, Color("c9793a"))

# ------------------------------------------------------------------ the Heron: a cabin behind the seat
func _heron() -> void:
	const F := 1.3
	var hull: Array = ShipShapes.HERON_HULL
	var glass: Array = ShipShapes.HERON_GLASS
	const END := 1.0
	_shell(hull, glass, -5.0, -2.1, END, F, [-4.5])
	for s in [1.0, -1.0]:
		flip = s < 0
		for z in [-2.1, -0.55, 0.9]: rib(hull, z, 0.09, 0.045, 0.16, 0.72, RIB)
		_rail(hull, -2.4, END, 0.7, 0.04, DARKER)
	flip = false
	ground(Vector3(-1.75, F, -2.35), Vector3(1.75, F, END), 0.17, func(x: float, z: float) -> Color:
		return Color(WOOD2.lerp(WOOD, 0.25 + 0.25 * sin(floorf(x / 0.17) * 12.9 + floorf((z + floorf(x / 0.17) * 0.61) / 1.1) * 4.1)), 0.9))
	ground(Vector3(-1.25, F, -4.9), Vector3(1.25, F, -2.35), 0.25, func(x: float, z: float) -> Color: return FLOOR.darkened(0.12) if (floori(z / 0.7 + 50.0) + floori(x / 0.8 + 50.0)) % 2 else FLOOR)
	soft(Vector3(0, F + 0.01, -2.35), Vector3(3.2, 0.03, 0.06), 0.01, WARM, GLOW)
	plain = true
	soft(Vector3(0, F + 0.46, -2.96), Vector3(0.54, 0.15, 0.54), 0.065, SOFA)
	soft(Vector3(0, F + 0.78, -2.64), Vector3(0.52, 0.62, 0.14), 0.065, SOFA)
	soft(Vector3(0, F + 1.07, -2.62), Vector3(0.36, 0.1, 0.12), 0.045, COVER)
	up(Vector3(0, F, -2.92), [[0.0, 0.24, DARKER], [0.04, 0.2, DARKER], [0.06, 0.06, PANEL2], [0.4, 0.06, PANEL2]], 12)
	plain = false
	for s in [-1.0, 1.0]: # beside the pilot
		soft(Vector3(s * 1.02, F + 0.36, -3.45), Vector3(0.62, 0.74, 1.7), 0.06, PANEL2, BODY, 4)
		soft(Vector3(s * 1.0, F + 0.76, -3.45), Vector3(0.68, 0.07, 1.74), 0.03, RIB, BODY, 4)
		soft(Vector3(s * 0.695, F + 0.1, -3.45), Vector3(0.02, 0.025, 1.5), 0.006, WARM, GLOW)
		for k in 2:
			var o := Vector3(s * 0.98, F + 0.815, -3.86 + k * 0.52)
			soft(o, Vector3(0.4, 0.045, 0.42), 0.015, DARKER)
			soft(o + Vector3(0, 0.024, 0), Vector3(0.34, 0.006, 0.35), 0.002, Color(0.03, 0.12, 0.2), GLOW)
			for q in 4: soft(o + Vector3(-0.08 + 0.05 * (q % 2), 0.028, -0.12 + q * 0.075), Vector3(0.09 + 0.08 * ((q * 7 + k) % 3) * 0.5, 0.004, 0.022), 0.001, [TEAL, Color(1.0, 0.7, 0.3), TEAL.darkened(0.4)][(q + k) % 3], GLOW)
	mug(Vector3(0.86, F + 0.8, -2.86), Color("c9793a"))
	pot(Vector3(-1.02, F + 0.8, -2.8), 0.075, Color("4f7f8c"), 21)
	plain = true
	# a bunk along the left side, with a shelf and lights over it
	soft(Vector3(-1.36, F + 0.18, -0.95), Vector3(0.86, 0.36, 2.1), 0.05, WOOD2, BODY, 4)
	soft(Vector3(-1.34, F + 0.42, -0.95), Vector3(0.8, 0.14, 2.02), 0.06, CREAM, BODY, 4)
	soft(Vector3(-1.33, F + 0.49, -1.2), Vector3(0.84, 0.12, 1.36), 0.055, COVER, BODY, 4)
	soft(Vector3(-1.33, F + 0.52, -0.62), Vector3(0.85, 0.09, 0.22), 0.04, COVER.lightened(0.0), BODY, 2)
	soft(Vector3(-1.33, F + 0.53, -1.66), Vector3(0.86, 0.09, 0.3), 0.04, SOFA, BODY, 2)
	soft(Vector3(-1.42, F + 0.56, -0.14), Vector3(0.5, 0.15, 0.32), 0.065, CREAM)
	soft(Vector3(-1.3, F + 0.62, -0.32), Vector3(0.3, 0.24, 0.12), 0.05, SOFA)
	soft(Vector3(-1.34, F + 0.42, 0.12), Vector3(0.86, 0.84, 0.07), 0.03, WOOD, BODY, 2)
	soft(Vector3(-1.66, F + 1.08, -1.05), Vector3(0.28, 0.035, 1.7), 0.012, WOOD, BODY, 3)
	plain = false
	books(Vector3(-1.64, F + 1.1, -1.82), 0.5, 2, 3)
	books(Vector3(-1.64, F + 1.1, -0.55), 0.3, 2, 9)
	pot(Vector3(-1.62, F + 1.1, -1.08), 0.07, Color("c9793a"), 5)
	ball(Vector3(-1.62, F + 1.21, -0.76), 0.09, Color("4f93c9"), Color("6fae5c"))
	fairy(Vector3(-1.46, F + 1.5, -1.95), Vector3(-1.5, F + 1.53, 0.7), 4, 0.08, 0.04)
	lantern(Vector3(-1.86, F + 0.86, -0.2), -1.0)
	# across from it a bench to work at, with maps and a kettle
	soft(Vector3(1.4, F + 0.38, -0.95), Vector3(0.74, 0.76, 1.9), 0.05, PANEL2, BODY, 4)
	plain = true
	soft(Vector3(1.38, F + 0.8, -0.95), Vector3(0.82, 0.07, 1.96), 0.03, WOOD, BODY, 4)
	for k in 3:
		soft(Vector3(1.025, F + 0.4, -1.55 + k * 0.6), Vector3(0.03, 0.56, 0.54), 0.012, [CREAM, WOOD.lightened(0.05), CREAM][k], BODY, 2)
		soft(Vector3(1.0, F + 0.58, -1.55 + k * 0.6), Vector3(0.03, 0.03, 0.2), 0.012, DARKER)
	plain = false
	soft(Vector3(1.32, F + 0.842, -1.35), Vector3(0.46, 0.008, 0.62), 0.003, Color("d8c79c"), BODY, 2) # a map with a course
	soft(Vector3(1.3, F + 0.848, -1.42), Vector3(0.24, 0.004, 0.2), 0.001, Color("7ba58c"))
	soft(Vector3(1.4, F + 0.848, -1.2), Vector3(0.14, 0.004, 0.16), 0.001, Color("7ba58c"))
	pipe([Vector3(1.2, F + 0.853, -1.55), Vector3(1.34, F + 0.853, -1.35), Vector3(1.42, F + 0.853, -1.14)], 0.005, Color("b84f3a"))
	for k in 2: pipe([Vector3(1.62, F + 0.87, -1.7 + k * 0.04), Vector3(1.64, F + 0.87, -1.05 + k * 0.1)], 0.026, [CREAM, Color("c9b487")][k])
	lamp_on(Vector3(1.58, F + 0.835, -0.72))
	up(Vector3(1.34, F + 0.835, -0.4), [[0.0, 0.07, Color("b84f3a")], [0.08, 0.085, Color("b84f3a")], [0.13, 0.05, Color("b84f3a")], [0.14, 0.015, DARKER], [0.17, 0.018, DARKER], [0.17, 0.0, DARKER]], 14)
	mug(Vector3(1.2, F + 0.835, -0.66), CREAM)
	mug(Vector3(1.24, F + 0.835, -0.2), Color("4f7f8c"))
	photo(Vector3(1.84, F + 1.22, -1.35), 0.5, 0.34, 1.0, Color("35508f"), Color("c9793a"))
	photo(Vector3(1.88, F + 1.2, -0.85), 0.24, 0.28, 1.0, Color("7ba58c"), Color("3f7a3c"))
	lantern(Vector3(1.9, F + 1.2, -0.2), 1.0)
	# a glass to look at far worlds with
	for k in 3: pipe([Vector3(1.32, F + 0.95, 0.5), Vector3(1.32 + cos(k * TAU / 3) * 0.3, F, 0.5 + sin(k * TAU / 3) * 0.3)], 0.018, WOOD2)
	pipe([Vector3(1.14, F + 0.92, 0.36), Vector3(1.38, F + 1.06, 0.54)], 0.05, Color("d9a941"))
	pipe([Vector3(1.38, F + 1.06, 0.54), Vector3(1.6, F + 1.19, 0.7)], 0.066, Color("c98a2e"))
	# the lockers and the door at the back
	for k in 2:
		var x := -1.5 + k * 0.52
		soft(Vector3(x, F + 0.8, 0.68), Vector3(0.5, 1.6, 0.5), 0.04, [Color("c06a2c"), PANEL][k], BODY, 3)
		soft(Vector3(x, F + 0.8, 0.42), Vector3(0.4, 1.4, 0.02), 0.008, [Color("cf7a38"), PANEL.lightened(0.1)][k], BODY, 2)
		for q in 4: soft(Vector3(x, F + 1.3 - q * 0.05, 0.405), Vector3(0.22, 0.016, 0.01), 0.003, DARKER)
	soft(Vector3(0.12, F + 0.86, END), Vector3(0.94, 1.76, 0.12), 0.05, RIB, BODY, 3)
	for s in [-1.0, 1.0]: soft(Vector3(0.12 + s * 0.2, F + 0.84, END - 0.06), Vector3(0.38, 1.58, 0.05), 0.03, Color("9c6d3a"), BODY, 2)
	for s in [-1.0, 1.0]: soft(Vector3(0.12 + s * 0.52, F + 0.86, END - 0.05), Vector3(0.025, 1.5, 0.02), 0.006, WARM, GLOW)
	soft(Vector3(0.12, F + 1.22, END - 0.09), Vector3(0.3, 0.2, 0.02), 0.009, Color("1d3b52"))
	# rug, greenery and the lamp in the roof
	for i in 6:
		var r0 := 0.62 - i * 0.1
		up(Vector3(0.02, F + 0.006 + i * 0.0012, -1.05), [[0.0, r0, [COVER, CREAM, COVER, SOFA, COVER, CREAM][i]], [0.0, maxf(0.0, r0 - 0.11), CREAM]], 28)
	hang(Vector3(0.68, 3.22, -1.75))
	hang(Vector3(-0.72, 3.16, 0.1))
	strip(Vector3(0, 3.36, -0.95), Vector3(0.26, 0.03, 0.8))
