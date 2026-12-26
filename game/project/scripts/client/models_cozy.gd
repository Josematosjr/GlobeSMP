extends RefCounted
## Furniture that does something: things to sink into, to swing in, to soak in, and plush animals. Same language as
## models_home.gd. How to draw a shape: Models.Maker. Parts that move on their own are shapes of their own, see
## client/part_cozy.gd: "hanging_chair" is "hanging_chair_frame" and "hanging_chair_seat" together.

const W := Color.WHITE
const PALE := Color("f4f1ea")
const CREAM := Color("eadfc8")
const DARK := Color("3a3743")
const BLACK := Color("23222c")
const OAK := Color("b98a55")
const OAK2 := Color("9a6d3f")
const WALNUT := Color("7b5234")
const WALNUT2 := Color("63402a")
const CANE := Color("cda067")
const CANE2 := Color("a87a45")
const ORANGE := Color("e07a2c")
const BRASS := Color("cf9d45")
const WATER := Color("4fc3dc")
const WATER2 := Color("8fe3ee")
const FOAM := Color("e9fbff")

const PLATE := Models.PLATE
const WOOD := Models.WOOD
const CLOTH := Models.CLOTH
const PLAIN := Models.PLAIN

# ---------------------------------------------------------------- to sink into
func bean_bag(m: Models.Maker) -> void: # a drop of cloth with a hollow for whoever falls into it
	m.mat = CLOTH
	m.tint = 1
	var low := Color(0.80, 0.80, 0.80)
	m.drum(Vector3(0, 1.3, 0.2), Vector3.UP, 6.3, 2.6, 12, low, 7.7)
	m.drum(Vector3(0, 3.9, 0.2), Vector3.UP, 7.7, 2.6, 12, Color(0.92, 0.92, 0.92), 7.2)
	m.drum(Vector3(0, 5.7, 0.1), Vector3(0, 1, 0.12), 7.2, 1.4, 12, W, 5.6)
	m.drum(Vector3(0, 7.0, -2.6), Vector3(0, 1, -0.30), 6.4, 3.4, 12, Color(0.96, 0.96, 0.96), 5.7)
	m.drum(Vector3(0, 10.0, -3.6), Vector3(0, 1, -0.30), 5.7, 3.2, 12, W, 4.0)
	m.drum(Vector3(0, 12.2, -4.2), Vector3(0, 1, -0.30), 4.0, 1.6, 12, W, 1.6)
	m.tint = 0
	m.drum(Vector3(0, 13.2, -4.8), Vector3(0, 1, -0.22), 1.2, 1.0, 6, PALE, 0.8)
	m.soft(-1.0, 13.6, -5.8, 1.0, 14.6, -4.4, ORANGE, 0.3) # the loop to carry it by

func hanging_chair_frame(m: Models.Maker) -> void: # two high: a foot, a bow and the hook
	m.mat = PLATE
	m.drum(Vector3(0, 0.6, 0), Vector3.UP, 7.6, 1.2, 11, DARK, 7.0)
	var at := [Vector3(0, 1, -6.6), Vector3(0, 9, -7.7), Vector3(0, 20, -7.7), Vector3(0, 27, -6.4), Vector3(0, 30.6, -3.4), Vector3(0, 31.4, 0.6)]
	for i in at.size() - 1: _pipe(m, at[i], at[i + 1], 0.85, DARK)
	m.drum(Vector3(0, 30.6, 0.2), Vector3.UP, 0.5, 1.6, 6, BRASS)

func hanging_chair_seat(m: Models.Maker) -> void: # an egg of cane around two cushions
	m.mat = PLATE
	m.drum(Vector3(0, 28.7, 0.2), Vector3.UP, 0.3, 3.2, 5, BRASS)
	m.mat = WOOD
	m.drum(Vector3(0, 26.9, 0.0), Vector3.UP, 1.8, 0.9, 8, CANE2, 0.7)
	var rings := [[6.8, 4.4], [10.5, 7.1], [17.5, 7.3], [23.4, 4.7], [26.7, 1.4]] # height, radius
	var staves := 7
	for i in staves:
		var a := lerpf(0.17, 0.83, float(i) / (staves - 1)) * TAU
		var edge := i == 0 or i == staves - 1
		for k in rings.size() - 1: _cane(m, a, rings[k], rings[k + 1], 0.75 if edge else 0.45, CANE2 if edge else CANE)
	for r in [[13.0, 7.25], [18.6, 7.0]]: # the hoops
		for i in staves - 1:
			var a := lerpf(0.17, 0.83, float(i) / (staves - 1)) * TAU
			var b := lerpf(0.17, 0.83, float(i + 1) / (staves - 1)) * TAU
			var p := Vector3(sin(a) * r[1], r[0], cos(a) * r[1])
			var q := Vector3(sin(b) * r[1], r[0], cos(b) * r[1])
			_strip(m, p, q, Vector3(0, 0.4, 0), ((p + q) * Vector3(1, 0, 1)).normalized(), CANE)
	m.drum(Vector3(0, 7.2, 0.2), Vector3.UP, 4.0, 1.4, 12, CANE2, 6.2)
	m.mat = CLOTH
	m.drum(Vector3(0, 9.2, 0.4), Vector3.UP, 6.1, 2.6, 12, PALE, 5.4)
	m.soft(-4.6, 10.2, -6.0, 4.6, 19, -3.4, PALE, 1.2)
	m.soft(-4.8, 10.4, -3.6, -0.4, 14.6, -1.9, ORANGE, 0.8)

func hanging_chair(m: Models.Maker) -> void:
	hanging_chair_frame(m)
	hanging_chair_seat(m)

func _pipe(m: Models.Maker, a: Vector3, b: Vector3, r: float, col: Color) -> void: m.drum((a + b) * 0.5, b - a, r, a.distance_to(b) + r * 0.5, 6, col)

## One piece of a stave of the egg, between two rings.
func _cane(m: Models.Maker, a: float, p: Array, q: Array, w: float, col: Color) -> void:
	var side := Vector3(cos(a), 0, -sin(a)) * w
	var out := Vector3(sin(a), 0, cos(a))
	var lo: Vector3 = out * p[1] + Vector3.UP * p[0]
	var hi: Vector3 = out * q[1] + Vector3.UP * q[0]
	_strip(m, lo, hi, side, out, col)

## A flat strip from p to q without its ends, which nobody sees: a third fewer triangles than a slab.
func _strip(m: Models.Maker, p: Vector3, q: Vector3, side: Vector3, out: Vector3, col: Color) -> void:
	var o := out * 0.3
	m.face([p - side + o, p + side + o, q + side + o, q - side + o], out, col)
	m.face([p - side - o, p + side - o, q + side - o, q - side - o], -out, col)
	for x in [-1.0, 1.0]: m.face([p + side * x - o, p + side * x + o, q + side * x + o, q + side * x - o], side * x, col * Color(0.9, 0.9, 0.9))

func rocking_chair(m: Models.Maker) -> void: # stands on two bows
	m.mat = WOOD
	for x in [-5.6, 5.6]:
		var bow := []
		for i in 6: # part of a circle around a point 22 above the floor
			var a := lerpf(-0.40, 0.36, i / 5.0)
			bow.append(Vector3(x, 22.0 - cos(a) * 21.4, sin(a) * 21.4))
		for i in 5: m.slab(bow[i] - Vector3(0.7, 0, 0), bow[i] + Vector3(0.7, 0, 0), 0.6, bow[i + 1] - Vector3(0.7, 0, 0), bow[i + 1] + Vector3(0.7, 0, 0), 0.6, WALNUT2)
		m.block(x - 0.7, 1.0, 4.6, x + 0.7, 12.4, 6.0, WALNUT, 0.3)
		m.slab(Vector3(x - 0.7, 1.4, -5.4), Vector3(x + 0.7, 1.4, -5.4), 0.7, Vector3(x - 0.7, 21.6, -7.4), Vector3(x + 0.7, 21.6, -7.4), 0.7, WALNUT, Vector3.BACK)
		m.block(x - 1.1, 12.2, -6.0, x + 1.1, 13.4, 6.8, WALNUT, 0.4)
	m.block(-5.4, 7.0, -5.8, 5.4, 8.2, 5.8, WALNUT, 0.3)
	for y in [[20.0, -7.2], [15.0, -6.7]]: m.slab(Vector3(-5.2, y[0], y[1]), Vector3(5.2, y[0], y[1]), 0.5, Vector3(-5.2, y[0] + 2.0, y[1] - 0.2), Vector3(5.2, y[0] + 2.0, y[1] - 0.2), 0.5, OAK, Vector3.BACK)
	m.mat = CLOTH
	m.soft(-4.9, 8.1, -5.0, 4.9, 10.2, 5.6, Color("b8463a"), 0.8)
	m.soft(-4.4, 10.2, -6.0, 4.4, 18.6, -4.4, Color("b8463a"), 0.7)
	m.soft(-5.0, 9.7, 1.4, 5.0, 10.5, 3.0, CREAM, 0.2) # stripes of a blanket
	m.soft(-5.0, 9.7, 3.8, 5.0, 10.5, 4.6, CREAM, 0.2)

func sun_lounger(m: Models.Maker) -> void: # two long: the head is one cell behind the foot
	m.mat = WOOD
	for x in [-6.4, 6.4]:
		m.block(x - 0.8, 3.6, -22, x + 0.8, 5.2, 7.4, OAK2, 0.3)
		for z in [-20.6, 5.2]: m.block(x - 0.7, 0, z, x + 0.7, 3.6, z + 1.6, OAK2, 0.2)
	for i in 6: m.block(-6.6, 5.0, -8.0 + i * 2.6, 6.6, 5.9, -6.2 + i * 2.6, OAK, 0.2)
	m.slab(Vector3(-6.4, 5.6, -8.6), Vector3(6.4, 5.6, -8.6), 0.45, Vector3(-6.4, 14.2, -20.6), Vector3(6.4, 14.2, -20.6), 0.45, OAK, Vector3(0, 0.8, 0.6))
	for x in [-4.6, 4.6]: m.slab(Vector3(x - 0.5, 4.6, -19.6), Vector3(x + 0.5, 4.6, -19.6), 0.4, Vector3(x - 0.5, 12.6, -18.4), Vector3(x + 0.5, 12.6, -18.4), 0.4, OAK2, Vector3.BACK)
	m.mat = CLOTH
	m.soft(-5.8, 5.8, -8.4, 5.8, 7.4, 6.8, PALE, 0.6)
	m.slab(Vector3(-5.8, 6.8, -8.2), Vector3(5.8, 6.8, -8.2), 0.8, Vector3(-5.8, 15.0, -19.8), Vector3(5.8, 15.0, -19.8), 0.8, PALE, Vector3(0, 0.8, 0.6))
	m.slab(Vector3(-4.6, 13.2, -16.4), Vector3(4.6, 13.2, -16.4), 0.8, Vector3(-4.6, 16.0, -20.0), Vector3(4.6, 16.0, -20.0), 0.8, ORANGE, Vector3(0, 0.8, 0.6))
	for z in [-4.0, 0.0, 4.0]: m.bar(-5.9, 7.1, z, 5.9, 7.5, z + 1.2, WATER)

func hot_tub(m: Models.Maker) -> void: # two by two, to the right and to the front
	m.mat = WOOD
	for r in [[-7.4, -7.4, 23.4, -5], [-7.4, 21, 23.4, 23.4], [-7.4, -5, -5, 21], [21, -5, 23.4, 21]]: m.bar(r[0], 0, r[1], r[2], 12, r[3], WALNUT2)
	for i in 8: # boards all around, a little uneven like real wood
		var x := -7.4 + i * 3.87
		var col: Color = [OAK2, WALNUT, OAK2, Color("a57748"), WALNUT, OAK2, WALNUT, OAK2][i]
		for w in 4:
			var spin := Basis(Vector3.UP, w * PI / 2)
			var mid := Vector3(8, 0, 8)
			var q := []
			for e in [[x + 0.2, 0], [x + 3.67, 0], [x + 3.67, 12], [x + 0.2, 12]]: q.append(mid + spin * (Vector3(e[0], e[1], 23.65) - mid))
			m.face(q, spin * Vector3.BACK, col)
	for r in [[-8, -8, 24, -4.4], [-8, 20.4, 24, 24], [-8, -4.4, -4.4, 20.4], [20.4, -4.4, 24, 20.4]]: m.block(r[0], 11.6, r[1], r[2], 13.2, r[3], OAK, 0.4)
	m.mat = PLATE
	for y in [2.6, 8.6]:
		for z in [-8.0, 23.6]: m.bar(-7.9, y, z, 23.9, y + 0.9, z + 0.4, DARK)
		for x in [-8.0, 23.6]: m.bar(x, y, -7.9, x + 0.4, y + 0.9, 23.9, DARK)
	m.mat = PLAIN
	m.block(-4.6, 9.8, -4.6, 20.6, 10.6, 20.6, WATER, 0.0)
	for q in [[2, 2, 2.2], [13, 4, 1.6], [6, 13, 1.8], [15, 14, 2.4], [9, 8, 1.4]]: m.drum(Vector3(q[0], 10.65, q[1]), Vector3.UP, q[2], 0.14, 8, WATER2)
	for q in [[4.6, 5.4], [11, 11.4], [16.6, 8.6]]: m.drum(Vector3(q[0], 10.75, q[1]), Vector3.UP, 0.8, 0.2, 6, FOAM)
	for q in [[-4.5, 8], [20.5, 8]]: m.light(q[0] - 0.2, 8.0, q[1] - 1.2, q[0] + 0.2, 11.4, q[1] + 1.2, Color(1.0, 0.86, 0.6))
	m.mat = CLOTH
	m.soft(20.6, 13.2, 14.0, 23.8, 14.6, 20.0, PALE, 0.5) # a towel on the rim
	m.soft(20.8, 14.6, 14.6, 23.6, 15.6, 19.4, ORANGE, 0.4)
	m.mat = WOOD
	m.block(-6.6, 0, 24, 6.6, 4.6, 28, OAK2, 0.3) # the step

func picnic_table(m: Models.Maker) -> void: # two wide, three deep: bench, table, bench
	m.mat = WOOD
	for i in 4: m.block(-7.8, 14.2, 8.2 + i * 4.0, 23.8, 16, 11.8 + i * 4.0, OAK if i % 2 else Color("c29661"), 0.3)
	for z in [-5.8, 29.4]:
		m.block(-7.8, 7.4, z, 23.8, 9.0, z + 4.0, OAK, 0.3)
		m.block(-7.8, 7.4, z + 4.3, 23.8, 9.0, z + 8.3, Color("c29661"), 0.3)
	for x in [-3.4, 17.6]:
		m.block(x, 5.6, -5.0, x + 1.8, 7.4, 37.0, OAK2, 0.3)
		m.block(x, 12.4, 8.8, x + 1.8, 14.2, 23.2, OAK2, 0.3)
		m.slab(Vector3(x - 0.1, 0, 2.6), Vector3(x + 1.9, 0, 2.6), 0.9, Vector3(x - 0.1, 14.0, 11.4), Vector3(x + 1.9, 14.0, 11.4), 0.9, WALNUT, Vector3.BACK)
		m.slab(Vector3(x - 0.1, 0, 29.4), Vector3(x + 1.9, 0, 29.4), 0.9, Vector3(x - 0.1, 14.0, 20.6), Vector3(x + 1.9, 14.0, 20.6), 0.9, WALNUT, Vector3.BACK)
	m.mat = CLOTH
	m.bar(4.4, 16, 8.2, 11.6, 16.2, 23.8, PALE) # the runner
	for z in [8.2, 13.4, 18.6]: m.bar(4.4, 16.1, z, 11.6, 16.3, z + 2.6, Color("c8483c"))

func parasol(m: Models.Maker) -> void: # two high, its shade reaches over the blocks around it
	m.mat = PLATE
	m.drum(Vector3(0, 1.0, 0), Vector3.UP, 5.0, 2.0, 10, DARK, 4.2)
	m.mat = WOOD
	m.drum(Vector3(0, 16, 0), Vector3.UP, 0.8, 29, 7, OAK)
	m.drum(Vector3(0, 32.6, 0), Vector3.UP, 0.9, 1.6, 6, OAK2, 0.3)
	m.mat = CLOTH
	for i in 8:
		var a := (i - 0.5) * TAU / 8.0
		var b := (i + 0.5) * TAU / 8.0
		var out := Vector3(sin(i * TAU / 8.0), 0, cos(i * TAU / 8.0))
		var col := ORANGE if i % 2 else PALE
		var p := Vector3(sin(a), 0, cos(a))
		var q := Vector3(sin(b), 0, cos(b))
		var top := Vector3(0, 32, 0)
		var p1 := p * 13.0 + Vector3(0, 28.6, 0)
		var q1 := q * 13.0 + Vector3(0, 28.6, 0)
		var p2 := p * 21.0 + Vector3(0, 24.6, 0)
		var q2 := q * 21.0 + Vector3(0, 24.6, 0)
		m.face([top, p1, q1], out + Vector3.UP * 3.0, col)
		m.face([p1, p2, q2, q1], out + Vector3.UP * 2.0, col)
		m.face([p2, p2 - Vector3(0, 2.2, 0), q2 - Vector3(0, 2.2, 0), q2], out, col * Color(0.88, 0.88, 0.88))
		m.face([top - Vector3(0, 0.6, 0), p1 - Vector3(0, 0.6, 0), q1 - Vector3(0, 0.6, 0)], -out * 0.3 - Vector3.UP, col * Color(0.72, 0.72, 0.72))
		m.face([p1 - Vector3(0, 0.6, 0), p2 - Vector3(0, 0.6, 0), q2 - Vector3(0, 0.6, 0), q1 - Vector3(0, 0.6, 0)], -out * 0.3 - Vector3.UP, col * Color(0.72, 0.72, 0.72))
		m.face([p2 - out * 0.4, p2 - out * 0.4 - Vector3(0, 2.2, 0), q2 - out * 0.4 - Vector3(0, 2.2, 0), q2 - out * 0.4], -out, col * Color(0.6, 0.6, 0.6))

# ---------------------------------------------------------------- the aquarium, when its fish come up to eat
const FISHES := [[ORANGE, Color("ffd9a0")], [BRASS, Color("fff0b8")], [Color("e8506a"), Color("ffc2cf")]]
func aquarium_tank(m: Models.Maker) -> void: # as "aquarium" in models_home.gd, without its fish
	m.mat = WOOD
	m.block(-8, 0, -6, 8, 3, 6, WALNUT, 0.4)
	m.mat = PLAIN
	m.bar(-7.4, 3, -5.4, 7.4, 4.2, 5.4, Color("e0cf9a"))
	m.block(-7.4, 4.2, -5.4, 7.4, 12.6, 5.4, Color(0.10, 0.30, 0.46), 0.0, Hull.GLOW)
	for x in [-6, -1, 5.6]: m.light(x, 4.2, 5.4, x + 0.7, 7.4, 5.5, Color(0.15, 0.5, 0.25))
	m.mat = PLATE
	for x in [-1, 1]: for z in [-1, 1]: m.bar(x * 7.8, 3, z * 5.8, x * 7, 13, z * 5, Color("4a4854"))
	m.block(-8, 12.6, -6, 8, 14, 6, Color("4a4854"), 0.4)

func aquarium_fish(m: Models.Maker, n: int) -> void: # around the middle of the floor, looks to the left
	var c: Array = FISHES[n]
	m.light(-1.2, -0.7, -0.1, 1.2, 0.7, 0.1, c[0])
	m.light(1.2, -0.9, -0.08, 2, 0.9, 0.08, c[0])
	m.light(-0.2, -0.7, -0.12, 0.4, 0.7, 0.12, c[1])
	m.light(-0.9, 0, -0.14, -0.5, 0.4, 0.14, Color(0.02, 0.02, 0.03))

# ---------------------------------------------------------------- plush animals: they sit and look at you
func _eyes(m: Models.Maker, y: float, z: float, wide: float, s := 0.45) -> void:
	for x in [-wide, wide]: m.drum(Vector3(x, y, z), Vector3.BACK, s, 0.4, 7, BLACK)

## A round body with four paws and a head, for the ones that sit.
func _sitting(m: Models.Maker, col: Color, belly: Color, paw: Color) -> void:
	m.mat = CLOTH
	m.drum(Vector3(0, 1.4, 0), Vector3.UP, 3.0, 2.8, 10, col, 3.3)
	m.drum(Vector3(0, 4.0, -0.1), Vector3.UP, 3.3, 2.4, 10, col, 2.2)
	m.drum(Vector3(0, 2.7, 2.7), Vector3(0, 0.12, 1), 2.1, 1.9, 8, belly, 1.4)
	for x in [-1, 1]:
		m.drum(Vector3(x * 2.4, 1.2, 3.2), Vector3(x * 0.25, 0, 1), 1.3, 3.0, 8, col, 1.2)
		m.drum(Vector3(x * 2.8, 1.2, 4.8), Vector3(x * 0.25, 0, 1), 0.9, 0.3, 7, paw)
		m.drum(Vector3(x * 3.2, 3.6, 0.9), Vector3(x * 0.7, -0.9, 0.6), 1.0, 3.0, 7, col, 0.8)

func plush_bear(m: Models.Maker) -> void:
	var fur := Color("a8703f")
	var pale := Color("e3bd8a")
	_sitting(m, fur, pale, pale)
	m.soft(-3.2, 5.2, -2.6, 3.2, 10.4, 2.4, fur, 1.4)
	for x in [-1, 1]:
		m.drum(Vector3(x * 2.9, 10.2, -0.2), Vector3.BACK, 1.4, 1.2, 8, fur)
		m.drum(Vector3(x * 2.9, 10.2, 0.45), Vector3.BACK, 0.8, 0.3, 7, pale)
	m.drum(Vector3(0, 6.9, 2.6), Vector3.BACK, 1.6, 1.4, 8, pale, 1.2)
	m.drum(Vector3(0, 7.5, 3.4), Vector3.BACK, 0.6, 0.4, 6, BLACK)
	_eyes(m, 8.5, 2.45, 1.6)
	m.soft(-2.0, 4.7, 1.9, -0.2, 6.0, 2.9, Color("c8483c"), 0.3) # a bow tie
	m.soft(0.2, 4.7, 1.9, 2.0, 6.0, 2.9, Color("c8483c"), 0.3)

func plush_rabbit(m: Models.Maker) -> void:
	var fur := Color("ece7f0")
	var pink := Color("f0a9bb")
	_sitting(m, fur, W, pink)
	m.soft(-2.9, 5.2, -2.4, 2.9, 10.0, 2.2, fur, 1.4)
	for x in [-1, 1]:
		m.soft(x * 1.9 - 0.9, 9.4, -1.0, x * 1.9 + 0.9, 15.4 if x < 0 else 13.0, 0.4, fur, 0.5)
		m.soft(x * 1.9 - 0.45, 10.2, 0.2, x * 1.9 + 0.45, 14.6 if x < 0 else 12.8, 0.6, pink, 0.2)
	m.soft(1.0, 12.4, -0.9, 2.8, 13.6, 3.0, fur, 0.4) # one ear hangs over
	m.drum(Vector3(0, 7.2, 2.3), Vector3.BACK, 0.5, 0.5, 6, pink)
	_eyes(m, 8.2, 2.25, 1.5)
	m.soft(-1.8, 4.6, 1.8, 1.8, 5.6, 2.8, Color("6fa8d8"), 0.3)

func plush_fox(m: Models.Maker) -> void:
	var fur := Color("e07a34")
	_sitting(m, fur, PALE, BLACK)
	m.soft(-3.1, 5.2, -2.4, 3.1, 9.9, 2.2, fur, 1.3)
	for x in [-1, 1]:
		m.drum(Vector3(x * 2.1, 11.0, -0.4), Vector3(x * 0.12, 1, 0), 1.4, 2.8, 4, fur, 0.2)
		m.soft(x * 3.2, 5.4, 0.6, x * 1.3, 7.6, 2.6, PALE, 0.4)
	m.drum(Vector3(0, 6.9, 3.0), Vector3.BACK, 1.4, 2.4, 6, fur, 0.7)
	m.drum(Vector3(0, 7.1, 4.3), Vector3.BACK, 0.55, 0.5, 6, BLACK)
	_eyes(m, 8.3, 2.25, 1.6)
	m.drum(Vector3(3.4, 1.8, -2.8), Vector3(0.9, 0.35, -0.3), 1.2, 3.4, 8, fur, 1.9)
	m.drum(Vector3(5.6, 2.7, -3.5), Vector3(0.9, 0.35, -0.3), 1.9, 1.8, 8, PALE, 0.6)

func plush_penguin(m: Models.Maker) -> void:
	var coat := Color("39465e")
	m.mat = CLOTH
	m.drum(Vector3(0, 2.2, 0), Vector3.UP, 3.0, 4.4, 10, coat, 3.7)
	m.drum(Vector3(0, 6.2, 0), Vector3.UP, 3.7, 3.6, 10, coat, 3.2)
	m.drum(Vector3(0, 9.4, 0), Vector3.UP, 3.2, 2.8, 10, coat, 1.8)
	m.soft(-2.4, 0.8, 2.2, 2.4, 6.6, 3.8, PALE, 0.9)
	for x in [-1, 1]:
		m.drum(Vector3(x * 1.4, 8.5, 3.05), Vector3(x * 0.35, 0.15, 1), 1.35, 0.5, 9, PALE)
		m.drum(Vector3(x * 3.9, 4.6, 0.2), Vector3(x * 0.4, -1, 0), 1.0, 4.4, 6, coat, 0.6)
		m.soft(x * 2.9, 0, 1.6, x * 0.4, 1.0, 4.8, ORANGE, 0.3)
	m.drum(Vector3(0, 7.4, 4.1), Vector3.BACK, 0.9, 1.4, 6, ORANGE, 0.3)
	_eyes(m, 8.5, 3.35, 1.35)
	m.drum(Vector3(0, 6.4, 0), Vector3.UP, 3.9, 1.1, 10, Color("c8483c")) # a scarf
	m.soft(1.4, 3.2, 3.2, 2.9, 6.4, 4.3, Color("c8483c"), 0.3)

func plush_whale(m: Models.Maker) -> void:
	var skin := Color("5b93c9")
	m.mat = CLOTH
	m.soft(-3.8, 0.8, -4.2, 3.8, 7.2, 5.2, skin, 1.9)
	m.soft(-3.4, 0, -3.2, 3.4, 2.4, 5.4, PALE, 0.9)
	m.drum(Vector3(0, 4.0, -5.0), Vector3(0, 0.35, -1), 2.8, 3.4, 8, skin, 1.0)
	for x in [-1, 1]:
		m.soft(x * 0.2, 4.9, -8.0, x * 3.4, 6.2, -5.8, skin, 0.5)
		m.drum(Vector3(x * 4.4, 1.6, 0.8), Vector3(x, -0.35, -0.3), 1.3, 2.6, 6, skin, 0.6)
		m.drum(Vector3(x * 2.6, 3.3, 5.1), Vector3.BACK, 0.7, 0.3, 7, Color("f0a9bb"))
	_eyes(m, 4.4, 5.2, 2.3)
	for x in [-1, 1]: m.drum(Vector3(x * 0.8, 8.4, 0.4), Vector3(x * 0.5, 1, 0), 0.5, 2.4, 6, FOAM, 0.9)

func plush_visitor(m: Models.Maker) -> void: # somebody from far away
	var skin := Color("7fd08a")
	_sitting(m, Color("5a4f8c"), Color("8c80c4"), skin)
	m.soft(-4.0, 5.4, -2.6, 4.0, 10.8, 2.4, skin, 1.7)
	for x in [-1, 1]:
		m.drum(Vector3(x * 1.9, 8.2, 2.5), Vector3(x * 0.2, 0, 1), 1.35, 0.6, 9, BLACK, 1.1)
		m.drum(Vector3(x * 1.9 + 0.4, 8.7, 2.9), Vector3.BACK, 0.4, 0.3, 6, W)
		m.drum(Vector3(x * 1.8, 11.8, -0.2), Vector3(x * 0.35, 1, 0), 0.35, 2.4, 5, skin)
		m.light(x * 2.3 - 0.6, 12.8, -0.8, x * 2.3 + 0.6, 14.0, 0.4, Color(1.0, 0.84, 0.4))
	m.bar(-0.9, 6.3, 2.35, 0.9, 6.7, 2.6, Color("3d7a4a"))
