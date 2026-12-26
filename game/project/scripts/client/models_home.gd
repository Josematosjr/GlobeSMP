extends RefCounted
## The furniture collection. How to draw a shape: see Models.Maker. Same language as the ships: chunky bevelled parts,
## dark feet, few colours, an orange or amber accent for the eye.

const W := Color.WHITE ## for parts that take the block's own colour
const L := Color("d6d2cc")
const PALE := Color("eceae4")
const MID := Color("8e8a94")
const DARK := Color("4a4854")
const BLACK := Color("23222c")
const ORANGE := Color("e07a2c")
const AMBER := Color(1.0, 0.72, 0.30)
const WARM := Color(1.0, 0.86, 0.62)
const BLUE := Color(0.30, 0.72, 1.0)
const OAK := Color("b08350")
const WALNUT := Color("7b5234")
const BRASS := Color("cf9d45")
const STEEL := Color("a3a8b2")
const LEAF := Color("5b9a4a")
const LEAF2 := Color("3f7a44")
const SOIL := Color("4b3527")
const CLAY := Color("b9653c")
const PANE := Color("2b4a5c")

const PLATE := Models.PLATE
const WOOD := Models.WOOD
const CLOTH := Models.CLOTH
const PLAIN := Models.PLAIN

func _legs(m: Models.Maker, x: float, z: float, h: float, w: float, col: Color) -> void:
	for a in [-1, 1]: for b in [-1, 1]: m.bar(a * x, 0, b * z, a * (x - w), h, b * (z - w), col)

# ---------------------------------------------------------------- seats
func chair(m: Models.Maker) -> void:
	m.mat = WOOD
	m.tint = 1
	_legs(m, 5.5, 5.5, 6.5, 2, Color(0.72, 0.72, 0.72))
	m.block(-6, 6.5, -6, 6, 8.5, 6, W)
	for x in [-1, 1]: m.block(x * 6, 8.5, -6, x * 4, 18, -4, Color(0.86, 0.86, 0.86), 0.4)
	m.block(-6.5, 15.5, -6.3, 6.5, 19.5, -3.7, W)
	m.bar(-4, 11, -5.6, 4, 13, -4.6, Color(0.86, 0.86, 0.86))
	m.tint = 0
	m.mat = CLOTH
	m.soft(-5, 8.5, -3.8, 5, 9.8, 5, ORANGE, 0.6)

func bar_stool(m: Models.Maker) -> void:
	m.post(0, 0, 0, 5, 1, DARK)
	m.post(0, 1, 0, 1.1, 10, STEEL, 6)
	m.drum(Vector3(0, 4.5, 0), Vector3.UP, 3.6, 0.8, 8, BRASS)
	m.mat = WOOD
	m.post(0, 11, 0, 5, 1.2, WALNUT)
	m.mat = CLOTH
	m.post(0, 12.2, 0, 5.2, 1.4, ORANGE, 8, 4.4)

func bench(m: Models.Maker) -> void:
	m.mat = WOOD
	for z in [-5, -1.6, 1.8]: m.block(-8, 6.5, z, 8, 8, z + 3, OAK, 0.4)
	for y in [10.5, 14]: m.block(-8, y, -6.4, 8, y + 2.6, -5.2, OAK, 0.3)
	m.mat = PLATE
	for s in [["left", -1], ["right", 1]]:
		m.part("", s[0])
		var x: float = s[1]
		m.bar(x * 7.4, 0, -5.4, x * 5.4, 6.5, -3.4, DARK)
		m.bar(x * 7.4, 0, 2.4, x * 5.4, 6.5, 4.4, DARK)
		m.bar(x * 7.2, 8, -6.6, x * 5.6, 17, -5.2, DARK)
		m.block(x * 7.6, 10.5, -5.4, x * 5.6, 11.8, 4.8, DARK, 0.3)
		m.bar(x * 7.2, 8, 3.2, x * 6, 10.5, 4.4, DARK)

func office_chair(m: Models.Maker) -> void:
	for i in 5:
		var d := Vector3(sin(i * TAU / 5), 0, cos(i * TAU / 5))
		m.slab(Vector3(-0.7, 1.6, 0).rotated(Vector3.UP, i * TAU / 5), Vector3(0.7, 1.6, 0).rotated(Vector3.UP, i * TAU / 5), 0.6, d * 6 + Vector3(-0.7, 1.2, 0).rotated(Vector3.UP, i * TAU / 5), d * 6 + Vector3(0.7, 1.2, 0).rotated(Vector3.UP, i * TAU / 5), 0.5, DARK)
	m.post(0, 1.5, 0, 1, 5.5, STEEL, 6)
	m.block(-5, 6.6, -5, 5, 7.6, 5, BLACK, 0.3)
	for x in [-1, 1]:
		m.bar(x * 6.2, 7, -1, x * 5.2, 11.4, 1, BLACK)
		m.block(x * 6.8, 11.4, -3, x * 5, 12.4, 3.4, DARK, 0.3)
	m.bar(-1, 7, -6.4, 1, 12, -5.4, BLACK)
	m.mat = CLOTH
	m.soft(-5.4, 7.6, -5, 5.4, 9.8, 5.4, L, 0.8)
	m.soft(-5, 11, -6.2, 5, 21, -4, L, 0.9)
	m.bar(-5.05, 18.2, -4.2, 5.05, 19.2, -3.95, ORANGE)

func armchair(m: Models.Maker) -> void:
	_legs(m, 6.8, 6, 2, 2, BLACK)
	m.mat = CLOTH
	m.tint = 1
	m.block(-7.4, 2, -7, 7.4, 6, 6.6, Color(0.78, 0.78, 0.78))
	m.soft(-7.4, 6, -7.4, 7.4, 17, -3.4, W, 1.4)
	for x in [-1, 1]: m.soft(x * 7.8, 3, -6.4, x * 4.8, 11, 6.8, Color(0.92, 0.92, 0.92), 1.1)
	m.soft(-4.8, 6, -3.8, 4.8, 9, 7, W, 1)
	m.tint = 0
	m.soft(-3, 9, -3.6, 3, 14, -1.8, ORANGE, 0.8)

func sofa(m: Models.Maker) -> void:
	m.mat = CLOTH
	m.tint = 1
	m.block(-8, 2, -7, 8, 6, 6.6, Color(0.78, 0.78, 0.78), 0.0)
	m.soft(-7.9, 6, -7.4, 7.9, 16.5, -3.4, W, 1.3)
	m.soft(-7.9, 6, -3.6, 7.9, 9, 7, W, 0.9)
	for s in [["left", -1], ["right", 1]]:
		var x: float = s[1]
		m.part("", s[0])
		m.soft(x * 8, 3, -6.8, x * 5.2, 11.6, 7.2, Color(0.9, 0.9, 0.9), 1.1)
		m.tint = 0
		m.mat = PLATE
		for z in [-6, 4.2]: m.bar(x * 7.2, 0, z, x * 5.2, 2, z + 2, BLACK)
		m.mat = CLOTH
		m.tint = 1
	m.part("", "left")
	m.tint = 0
	m.soft(-5, 9, -3.6, 0, 13.6, -1.8, L, 0.8)

# ---------------------------------------------------------------- tables
func table(m: Models.Maker) -> void:
	m.t = Transform3D(Basis.from_scale(Vector3(1, 16 / 15.0, 1)), Vector3.ZERO) # the top is level with the next block
	m.mat = WOOD
	m.tint = 1
	m.block(-8, 13, -8, 8, 15, 8, W, 0.0)
	for q in [["left", "back", -1, -1], ["right", "back", 1, -1], ["left", "front", -1, 1], ["right", "front", 1, 1]]:
		m.part("", q[0] + " " + q[1])
		m.block(q[2] * 7, 0, q[3] * 7, q[2] * 4.6, 13, q[3] * 4.6, Color(0.74, 0.74, 0.74), 0.4)
	for q in [["back", -1], ["front", 1]]:
		m.part("", q[0])
		m.bar(-7, 11, q[1] * 6.4, 7, 13, q[1] * 5.2, Color(0.84, 0.84, 0.84))
	for q in [["left", -1], ["right", 1]]:
		m.part("", q[0])
		m.bar(q[1] * 6.4, 11, -7, q[1] * 5.2, 13, 7, Color(0.84, 0.84, 0.84))

func coffee_table(m: Models.Maker) -> void:
	m.mat = WOOD
	m.block(-7.6, 5.6, -6, 7.6, 7.2, 6, WALNUT)
	m.bar(-6, 2.2, -4.6, 6, 3, 4.6, OAK)
	m.mat = PLATE
	_legs(m, 6.6, 5, 5.6, 1.2, BLACK)
	m.block(-1.6, 7.2, -1.6, 1.6, 8, 1.6, L, 0.3)
	m.mat = PLAIN
	m.bar(-6, 7.2, 1.2, -2.8, 7.8, 4.6, ORANGE)
	m.bar(-5.8, 7.8, 1.4, -3, 8.3, 4.4, L)

func round_table(m: Models.Maker) -> void:
	m.t = Transform3D(Basis.from_scale(Vector3(1, 16 / 14.1, 1)), Vector3.ZERO) # the top is level with the next block
	m.post(0, 0, 0, 5, 1.2, DARK, 8, 4)
	m.post(0, 1.2, 0, 1.3, 11.3, DARK, 6)
	m.post(0, 12.5, 0, 7.6, 1.6, PALE, 12)
	m.post(0, 12.2, 0, 7.2, 0.4, ORANGE, 12)

func game_table(m: Models.Maker) -> void: # two by two, low enough to look down on the cards
	m.post(8, 0, 8, 8, 1.2, DARK, 8, 6.5)
	m.post(8, 1.2, 8, 2.6, 8.4, DARK, 8)
	m.mat = WOOD
	m.post(8, 9.4, 8, 15.4, 2.2, WALNUT, 16, 15.8)
	m.mat = PLATE
	m.post(8, 11.5, 8, 14.2, 0.2, BRASS, 16)
	m.mat = CLOTH
	m.post(8, 11.6, 8, 13.7, 0.3, Color("26305e"), 16)
	m.mat = PLATE
	m.post(8, 11.8, 8, 1.7, 0.6, DARK, 8)
	m.post(8, 12.4, 8, 1.15, 2.4, WARM, 6, -1.0, Hull.GLOW)
	for x in [-1.5, 1.1]: for z in [-1.5, 1.1]: m.bar(8 + x, 12.2, 8 + z, 8.4 + x, 15, 8.4 + z, DARK)
	m.post(8, 14.8, 8, 1.9, 0.7, DARK, 8, 0.8)

func game_stool(m: Models.Maker) -> void: # comes with whoever sits down
	m.post(0, 0, 0, 4.6, 0.9, DARK, 8, 3.6)
	m.post(0, 0.9, 0, 1.2, 5.2, STEEL, 6)
	m.mat = WOOD
	m.post(0, 6.0, 0, 5.4, 1.0, WALNUT, 10)
	m.mat = CLOTH
	m.post(0, 7.0, 0, 5.2, 1.1, ORANGE, 10, 4.6)

func desk(m: Models.Maker) -> void: # two wide, to the right
	m.t = Transform3D(Basis.from_scale(Vector3(1, 16 / 14.2, 1)), Vector3.ZERO)
	m.mat = WOOD
	m.block(-8, 12.6, -7.4, 24, 14.2, 7.4, WALNUT, 0.4)
	m.mat = PLATE
	m.block(13, 0.6, -6.6, 23, 12.6, 6.4, L, 0.5)
	for y in [1.4, 5.1, 8.8]:
		m.block(13.6, y, 6.2, 22.4, y + 3.2, 7, PALE, 0.2)
		m.bar(16.6, y + 1.6, 7, 19.4, y + 2.2, 7.5, ORANGE)
	m.bar(-7, 0, -6.4, -5.4, 12.6, 6.4, DARK)
	m.block(3, 14.2, -4.6, 9, 14.8, -1.8, DARK, 0.2)
	m.bar(5.4, 14.8, -4, 6.6, 17, -3.2, DARK)
	m.block(-0.5, 16.4, -3.4, 12.5, 24.4, -2.4, BLACK, 0.3)
	m.light(0, 17, -2.4, 12, 23.8, -2.3, Color(0.10, 0.24, 0.42))
	m.light(0.8, 22, -2.3, 6, 22.8, -2.25, BLUE)
	m.light(0.8, 20.4, -2.3, 8.4, 21, -2.25, Color(0.2, 0.45, 0.7))
	m.light(0.8, 19, -2.3, 4.6, 19.6, -2.25, AMBER)
	m.block(1.5, 14.2, 1, 10.5, 14.8, 4.2, DARK, 0.2)
	m.mat = PLAIN
	m.post(-4.5, 14.2, 2, 1.1, 2.4, ORANGE, 6)

# ---------------------------------------------------------------- beds
func bed(m: Models.Maker) -> void: # the head is one cell behind the foot
	m.mat = WOOD
	m.block(-7.8, 2.4, -22.6, 7.8, 5.4, 7.4, WALNUT, 0.5)
	m.block(-8, 0, -24, 8, 15.4, -21.6, WALNUT, 0.7)
	m.bar(-6.4, 7, -21.6, 6.4, 13.4, -21.2, OAK)
	m.block(-8, 0, 6.4, 8, 8.4, 8, WALNUT, 0.5)
	m.mat = CLOTH
	m.soft(-7.4, 5, -21.6, 7.4, 8.6, 6.4, PALE, 0.8)
	for x in [-1, 1]: m.soft(x * 7, 8.2, -21, x * 0.5, 10.8, -15.6, PALE, 1)
	m.tint = 1
	m.soft(-7.9, 4.6, -13, 7.9, 9.6, 6.7, W, 0.9)
	m.soft(-8, 5.4, -14.4, 8, 10.2, -10.6, Color(0.82, 0.82, 0.82), 0.8)
	m.tint = 0
	m.mat = PLATE
	m.light(-1.2, 11.6, -21.3, 1.2, 12.4, -21.1, AMBER)

func cot(m: Models.Maker) -> void:
	for x in [-1, 1]:
		m.block(x * 8, 4, -8, x * 6.6, 5.4, 8, STEEL, 0.3)
		for z in [-1, 1]: m.bar(x * 7.8, 0, z * 7, x * 6.6, 4, z * 5.6, DARK)
	m.mat = CLOTH
	m.bar(-6.8, 4.2, -7.6, 6.8, 5, 7.6, L)
	m.tint = 1
	m.soft(-6.6, 5, -4, 6.6, 7.4, 7.8, W, 0.8)
	m.tint = 0
	m.soft(-5, 5, -7.8, 5, 7.6, -4.2, PALE, 0.8)
	m.bar(-6.7, 5.6, -2.4, 6.7, 7.5, -1.2, ORANGE)

# ---------------------------------------------------------------- storage
func _cabinet(m: Models.Maker, y0: float, y1: float, z0: float, col: Color, front: Color) -> void:
	m.block(-8, y0, z0, 8, y1, 6.6, col, 0.4)
	for x in [-1, 1]:
		m.block(x * 7.6, y0 + 0.8, 6.4, x * 0.2, y1 - 0.8, 7.4, front, 0.3)
		m.bar(x * 1.6, (y0 + y1) * 0.5 - 1.5, 7.4, x * 0.9, (y0 + y1) * 0.5 + 1.5, 7.9, BRASS)

func nightstand(m: Models.Maker) -> void:
	m.t = Transform3D(Basis.from_scale(Vector3(1, 16 / 14.2, 1)), Vector3.ZERO) # the top is level with the next block
	m.mat = WOOD
	_legs(m, 6.6, 5.6, 3, 1.6, BLACK)
	m.block(-7, 3, -7, 7, 13, 6, WALNUT, 0.4)
	m.block(-7.5, 13, -7.5, 7.5, 14.2, 6.8, OAK, 0.4)
	for y in [3.8, 8.4]:
		m.block(-6.2, y, 5.8, 6.2, y + 3.9, 6.8, OAK, 0.3)
		m.bar(-1.4, y + 1.7, 6.8, 1.4, y + 2.4, 7.4, BRASS)

func dresser(m: Models.Maker) -> void:
	m.mat = WOOD
	m.block(-7.8, 1.6, -7.6, 7.8, 14.4, 6.2, WALNUT, 0.4)
	m.block(-8, 14.4, -8, 8, 16, 7, OAK, 0.4)
	m.bar(-7, 0, -7, 7, 1.6, 5.4, BLACK)
	for y in [2.4, 6.4, 10.4]:
		m.block(-7.2, y, 6, 7.2, y + 3.6, 7, OAK, 0.3)
		for x in [-1, 1]: m.bar(x * 4.6, y + 1.5, 7, x * 2.6, y + 2.2, 7.6, BRASS)

func wardrobe(m: Models.Maker) -> void:
	m.mat = WOOD
	m.bar(-7, 0, -7, 7, 1.6, 5.4, BLACK)
	m.block(-7.8, 1.6, -7.8, 7.8, 30, 6, WALNUT, 0.5)
	m.block(-8, 30, -8, 8, 31.8, 7, OAK, 0.5)
	for x in [-1, 1]:
		m.block(x * 7.3, 2.6, 5.8, x * 0.2, 29.2, 7, OAK, 0.3)
		m.bar(x * 6.2, 18, 6.9, x * 1.4, 27.6, 7.2, WALNUT)
		m.bar(x * 6.2, 4.2, 6.9, x * 1.4, 15.8, 7.2, WALNUT)
		m.bar(x * 1.1, 14.6, 7, x * 0.5, 18.4, 7.8, BRASS)

func locker(m: Models.Maker) -> void:
	m.block(-7.6, 0, -7.6, 7.6, 31.4, 6, MID, 0.5)
	m.block(-6.8, 1.4, 5.8, 6.8, 30.4, 7, L, 0.4)
	for y in [24, 25.6, 27.2]: m.bar(-3.6, y, 6.95, 3.6, y + 0.8, 7.1, BLACK)
	m.bar(-6.8, 20.4, 6.9, 6.8, 21.8, 7.15, ORANGE)
	m.block(3.4, 13.6, 7, 5.2, 17.4, 7.8, DARK, 0.2)
	m.light(3.8, 16.2, 7.8, 4.8, 16.9, 7.9, Color(0.35, 1.0, 0.55))

func _books(m: Models.Maker, y: float, z: float, seed_: int) -> void:
	var cols := [Color("a8483c"), Color("3f6ea8"), L, ORANGE, Color("4f8a5b"), Color("6b4f8f"), BRASS]
	var x := -6.2
	var i := seed_
	m.mat = PLAIN
	while x < 5.0:
		var w: float = 1.3 + float((i * 5) % 4) * 0.35
		m.bar(x, y, z - 3.4, x + w, y + 4.2 + float((i * 3) % 5) * 0.3, z, cols[i % 7])
		x += w + (1.6 if i % 5 == 3 else 0.12)
		i += 1

func bookcase(m: Models.Maker) -> void:
	m.mat = WOOD
	m.bar(-8, 0, -8, 8, 32, -6.8, WALNUT)
	for x in [-1, 1]: m.block(x * 8, 0, -7, x * 6.6, 32, 0, OAK, 0.3)
	for y in [0, 7.7, 15.4, 23.1, 30.8]: m.bar(-6.6, y, -7, 6.6, y + 1.2, -0.3, OAK)
	for i in 4:
		if i != 2: _books(m, 1.2 + i * 7.7, -1.2, i * 3 + 1)
	m.mat = PLAIN
	m.post(-3.6, 16.6, -3.6, 1.8, 3, CLAY, 6, 2.2)
	m.post(-3.6, 19.4, -3.6, 2.6, 2.6, LEAF, 6, 1.2)
	m.block(1, 16.6, -5, 5, 20, -4, BRASS, 0.3)

func wall_shelf(m: Models.Maker) -> void:
	m.mat = WOOD
	m.block(-8, 7, -8, 8, 8.4, -1.6, OAK, 0.3)
	m.mat = PLATE
	for x in [-1, 1]:
		m.bar(x * 6, 4.4, -8, x * 5, 7, -7.2, BLACK)
		m.bar(x * 6, 6, -7.2, x * 5, 7, -3, BLACK)
	m.mat = PLAIN
	m.bar(-6.6, 8.4, -6.6, -5.2, 13.2, -3, Color("a8483c"))
	m.bar(-5.1, 8.4, -6.6, -3.9, 12.4, -3, Color("3f6ea8"))
	m.bar(-3.8, 8.4, -6.6, -2.2, 13.6, -3, L)
	m.post(3.6, 8.4, -4.8, 1.5, 2.4, PALE, 6, 1.9)
	m.post(3.6, 10.6, -4.8, 2.4, 2.8, LEAF, 6, 1)

# ---------------------------------------------------------------- kitchen
func _top(m: Models.Maker) -> void:
	m.mat = PLAIN
	m.block(-8, 14, -8, 8, 16, 8, PALE, 0.0)
	m.mat = PLATE
func kitchen_counter(m: Models.Maker) -> void:
	m.bar(-8, 0, -7, 8, 1.6, 5, BLACK)
	_cabinet(m, 1.6, 14, -8, MID, L)
	_top(m)
func kitchen_sink(m: Models.Maker) -> void:
	m.bar(-8, 0, -7, 8, 1.6, 5, BLACK)
	_cabinet(m, 1.6, 14, -8, MID, L)
	m.mat = PLAIN
	m.bar(-8, 14, -8, 8, 16, -4.6, PALE)
	m.bar(-8, 14, 5, 8, 16, 8, PALE)
	for x in [-1, 1]: m.bar(x * 8, 14, -4.6, x * 5.6, 16, 5, PALE)
	m.mat = PLATE
	m.bar(-5.6, 12.6, -4.6, 5.6, 14.2, 5, STEEL)
	m.bar(-5.4, 14.2, -4.4, 5.4, 14.8, 4.8, Color("3d7fc0"))
	m.block(-0.8, 16, -7, 0.8, 21, -5.6, STEEL, 0.3)
	m.block(-0.8, 20, -5.6, 0.8, 21.2, -1.4, STEEL, 0.3)
	m.bar(-0.6, 18.8, -2.4, 0.6, 20, -1.4, STEEL)
	m.bar(1.6, 16, -6.8, 2.6, 17.4, -5.8, ORANGE)
func stove(m: Models.Maker) -> void: _stove(m, false)
func stove_lit(m: Models.Maker) -> void: _stove(m, true)
func _stove(m: Models.Maker, lit: bool) -> void:
	m.bar(-7.4, 0, -7, 7.4, 1.6, 5, BLACK)
	m.block(-8, 1.6, -8, 8, 15, 6.8, L, 0.4)
	m.block(-8, 15, -8, 8, 16, 7.4, BLACK, 0.2)
	for x in [-1, 1]: for z in [-4, 3]: m.post(x * 3.8, 16, z, 2.4, 0.4, DARK, 8)
	if lit: m.post(-3.8, 16.4, 3, 1.5, 0.15, ORANGE, 8, -1, Hull.GLOW)
	m.block(-6.6, 3, 6.6, 6.6, 10.6, 7.6, DARK, 0.3)
	if lit:
		m.light(-5, 4.4, 7.6, 5, 8.8, 7.7, Color(0.95, 0.42, 0.1))
		for x in [-3.2, 0.2, 3.0]: m.light(x - 0.9, 4.4, 7.7, x + 0.9, 6.4 + absf(x) * 0.3, 7.8, Color(1.0, 0.78, 0.3))
	else: m.bar(-5, 4.4, 7.6, 5, 8.8, 7.7, BLACK)
	m.block(-6, 11, 7.4, 6, 11.8, 8, STEEL, 0.2)
	for i in 4: m.block(-6 + i * 3.4, 12.6, 6.6, -4.2 + i * 3.4, 14.2, 7.6, ORANGE if i == 0 else BLACK, 0.2)
	m.block(-8, 16, -8, 8, 20, -6.8, L, 0.3)
	m.light(-2, 17.4, -6.8, 2, 18.8, -6.7, BLUE)
func fridge(m: Models.Maker) -> void:
	m.bar(-7, 0, -7, 7, 1, 5, BLACK)
	m.block(-7.6, 1, -7.8, 7.6, 31.4, 5.4, L, 0.7)
	m.block(-7.6, 1.6, 5.4, 7.6, 19, 7.2, PALE, 0.6)
	m.block(-7.6, 19.6, 5.4, 7.6, 31, 7.2, PALE, 0.6)
	for y in [[12, 18], [20.6, 26]]: m.block(-6.6, y[0], 7.2, -5.4, y[1], 8, STEEL, 0.25)
	m.light(1.6, 25, 7.2, 5, 27, 7.3, BLUE)
	m.bar(-7.65, 19, 5.6, 7.65, 19.6, 7, ORANGE)
func wall_cabinet(m: Models.Maker) -> void:
	m.block(-8, 2, -8, 8, 16, -1.4, MID, 0.4)
	for x in [-1, 1]:
		m.block(x * 7.6, 2.8, -1.6, x * 0.2, 15.2, -0.6, L, 0.3)
		m.bar(x * 1.6, 3.8, -0.6, x * 0.9, 6.8, -0.1, BRASS)
	m.light(-5, 1.8, -4, 5, 2, -2.8, WARM)

# ---------------------------------------------------------------- bathroom
func bathtub(m: Models.Maker) -> void: # two wide, to the right
	m.mat = PLAIN
	m.block(-7.6, 1.4, -7, 23.6, 5, 7, PALE, 0.8)
	m.block(-7.6, 4, 5, 23.6, 11, 7.4, PALE, 0.8)
	m.block(-7.6, 4, -7.4, 23.6, 11, -5, PALE, 0.8)
	m.block(-7.8, 4, -7.4, -5.4, 11, 7.4, PALE, 0.8)
	m.block(21.4, 4, -7.4, 23.8, 11, 7.4, PALE, 0.8)
	m.bar(-5.6, 5, -5.2, 21.6, 8.6, 5.2, Color("4a9fd0"))
	m.soft(-5, 8.2, -4.4, 1, 10, 0, W, 0.8)
	m.soft(-3.6, 8.2, 0.4, 0.4, 9.6, 3.6, W, 0.7)
	m.mat = PLATE
	for x in [-5, 19]: for z in [-5, 3.4]: m.bar(x, 0, z, x + 2, 1.4, z + 1.6, BRASS)
	m.block(20.8, 11, -0.8, 22.4, 14.4, 0.8, BRASS, 0.3)
	m.block(17.6, 13.2, -0.7, 21, 14.4, 0.7, BRASS, 0.3)
func toilet(m: Models.Maker) -> void:
	m.mat = PLAIN
	m.block(-3, 0, -4, 3, 5, 4.4, PALE, 0.6)
	m.block(-4.8, 5, -4.4, 4.8, 8, 6.8, PALE, 1)
	m.soft(-5, 8, -4.4, 5, 9.4, 7, W, 0.6)
	m.block(-6, 7, -8, 6, 16.4, -4.2, PALE, 0.7)
	m.mat = PLATE
	m.block(-6.4, 16.4, -8, 6.4, 17.4, -4, L, 0.3)
	m.bar(-1, 17.4, -6.6, 1, 17.9, -5.4, ORANGE)
func basin(m: Models.Maker) -> void:
	m.mat = PLAIN
	m.block(-2, 0, -6, 2, 10, -2, PALE, 0.6)
	m.block(-7, 10, -8, 7, 12, 5, PALE, 0.7)
	m.bar(-7, 12, -8, 7, 14, -4.4, PALE)
	m.bar(-7, 12, 3.4, 7, 14, 5, PALE)
	for x in [-1, 1]: m.bar(x * 7, 12, -4.4, x * 5.4, 14, 3.4, PALE)
	m.bar(-5.4, 12, -4.4, 5.4, 12.8, 3.4, Color("4a9fd0"))
	m.mat = PLATE
	m.block(-0.7, 14, -7, 0.7, 17.4, -5.8, BRASS, 0.3)
	m.bar(-0.7, 16.4, -5.8, 0.7, 17.4, -2.8, BRASS)
func mirror(m: Models.Maker) -> void:
	m.block(-6.6, 0.6, -8, 6.6, 15.4, -7, WALNUT, 0.4)
	m.block(-5.6, 1.6, -7, 5.6, 14.4, -6.8, Color("7fa4b8"), 0.0, Hull.GLASS)
	m.light(-5.2, 14.5, -7, 5.2, 15.1, -6.7, WARM)

# ---------------------------------------------------------------- light
func _shade(m: Models.Maker, x: float, y: float, z: float, r: float, h: float, on: bool) -> void:
	m.post(x, y, z, r, h, WARM if on else L, 8, r * 0.66, Hull.GLOW if on else Hull.BODY)
	m.post(x, y - 0.3, z, r * 1.04, 0.6, ORANGE, 8)
func _floor_lamp(m: Models.Maker, on: bool) -> void:
	m.post(0, 0, 0, 4.4, 1.2, DARK, 8, 3.6)
	m.post(0, 1.2, 0, 0.7, 21.8, BRASS, 6)
	m.mat = CLOTH
	_shade(m, 0, 22, 0, 5.4, 7, on)
func floor_lamp(m: Models.Maker) -> void: _floor_lamp(m, false)
func floor_lamp_on(m: Models.Maker) -> void: _floor_lamp(m, true)
func _table_lamp(m: Models.Maker, on: bool) -> void:
	m.post(0, 0, 0, 3, 0.8, DARK, 8)
	m.post(0, 0.8, 0, 2.2, 4.4, Color("3f6ea8"), 8, 1)
	m.mat = CLOTH
	_shade(m, 0, 6, 0, 4.4, 5.6, on)
func table_lamp(m: Models.Maker) -> void: _table_lamp(m, false)
func table_lamp_on(m: Models.Maker) -> void: _table_lamp(m, true)
func _pendant(m: Models.Maker, on: bool) -> void:
	m.post(0, 15.2, 0, 2.2, 0.8, DARK, 6)
	m.post(0, 8, 0, 0.35, 7.2, BLACK, 4)
	m.post(0, 3.4, 0, 6, 4.6, DARK, 10, 1.6)
	m.post(0, 3.2, 0, 6.1, 0.6, ORANGE, 10)
	m.post(0, 2.4, 0, 3.4, 0.9, WARM if on else L, 8, -1, Hull.GLOW if on else Hull.BODY)
func pendant_lamp(m: Models.Maker) -> void: _pendant(m, false)
func pendant_lamp_on(m: Models.Maker) -> void: _pendant(m, true)
func _wall_lamp(m: Models.Maker, on: bool) -> void:
	m.block(-2.4, 4, -8, 2.4, 12, -7, DARK, 0.3)
	m.block(-0.8, 6, -7, 0.8, 7.4, -3.6, BRASS, 0.2)
	m.block(-2.6, 6.6, -6, 2.6, 7.4, -1, DARK, 0.2)
	m.block(-2.1, 7.4, -5.5, 2.1, 12.4, -1.5, WARM if on else L, 0.4, Hull.GLOW if on else Hull.BODY)
	m.block(-2.7, 12.4, -6.1, 2.7, 13.4, -0.9, DARK, 0.4)
func wall_lamp(m: Models.Maker) -> void: _wall_lamp(m, false)
func wall_lamp_on(m: Models.Maker) -> void: _wall_lamp(m, true)
func _ceiling(m: Models.Maker, on: bool) -> void:
	m.block(-7, 14.4, -7, 7, 16, 7, L, 0.4)
	m.block(-5.6, 13.8, -5.6, 5.6, 14.5, 5.6, Color(0.92, 0.96, 1.0) if on else MID, 0.0, Hull.GLOW if on else Hull.BODY)
	for x in [-1, 1]: m.bar(x * 6.4, 14, -2, x * 5.8, 14.5, 2, ORANGE)
func ceiling_light(m: Models.Maker) -> void: _ceiling(m, false)
func ceiling_light_on(m: Models.Maker) -> void: _ceiling(m, true)
func _chandelier(m: Models.Maker, on: bool) -> void:
	m.post(0, 15, 0, 2, 1, BRASS, 6)
	m.post(0, 7, 0, 0.5, 8, BRASS, 4)
	m.post(0, 4.6, 0, 1.6, 2.6, BRASS, 6, 0.8)
	for i in 6:
		var a := i * TAU / 6
		var d := Vector3(sin(a), 0, cos(a))
		var w := Vector3(cos(a), 0, -sin(a)) * 0.4
		m.slab(Vector3(0, 6, 0) - w, Vector3(0, 6, 0) + w, 0.4, d * 6 + Vector3(0, 5.6, 0) - w, d * 6 + Vector3(0, 5.6, 0) + w, 0.4, BRASS)
		m.post(d.x * 6, 5.8, d.z * 6, 1.1, 0.6, BRASS, 6)
		m.post(d.x * 6, 6.4, d.z * 6, 0.6, 2.6, PALE, 5)
		if on: m.post(d.x * 6, 9, d.z * 6, 0.6, 1.8, AMBER, 5, 0.1, Hull.GLOW)
func chandelier(m: Models.Maker) -> void: _chandelier(m, false)
func chandelier_on(m: Models.Maker) -> void: _chandelier(m, true)
func fairy_lights(m: Models.Maker) -> void:
	var last := Vector3(-8, 14, -7.5)
	var cols := [AMBER, BLUE, Color(1.0, 0.4, 0.35), Color(0.45, 1.0, 0.55)]
	for i in range(1, 9):
		var x := -8.0 + i * 2
		var p := Vector3(x, 14.0 - 4.5 * (1.0 - pow(x / 8.0, 2)), -7.5)
		m.slab(last, last + Vector3(0, 0, 0.4), 0.15, p, p + Vector3(0, 0, 0.4), 0.15, BLACK)
		if i < 8: m.block(p.x - 0.55, p.y - 1.7, -7.8, p.x + 0.55, p.y - 0.2, -6.8, cols[i % 4], 0.3, Hull.GLOW)
		last = p
func _flames(m: Models.Maker, y: float, z: float, k: float) -> void:
	for q in [[-2.6, 0, 1.6, 4.6, Color(1.0, 0.45, 0.08)], [2.4, 0.6, 1.6, 4, Color(1.0, 0.45, 0.08)], [0, -0.4, 2.2, 6.6, Color(1.0, 0.62, 0.14)], [0.2, 0.9, 1.2, 4.2, Color(1.0, 0.86, 0.4)]]:
		m.post(q[0] * k, y, z + q[1] * k, q[2] * k, q[3] * k, q[4], 5, 0.1, Hull.GLOW)
func _fireplace(m: Models.Maker, on: bool) -> void:
	m.mat = PLAIN
	var st := Color("7d7a80")
	m.block(-8, 0, -8, 8, 2, 7.6, DARK, 0.4)
	for x in [-1, 1]:
		m.block(x * 8, 2, -7.6, x * 5, 13, 4.6, st, 0.5)
		m.bar(x * 8.05, 5.4, -7.4, x * 4.9, 5.8, 4.7, DARK)
		m.bar(x * 8.05, 9.2, -7.4, x * 4.9, 9.6, 4.7, DARK)
	m.bar(-5, 2, -8, 5, 13, -6, BLACK)
	m.block(-8, 11, -7.6, 8, 14, 4.6, st, 0.5)
	m.mat = WOOD
	m.block(-8, 14, -8, 8, 16, 6, WALNUT, 0.5)
	for q in [[-3.4, 2, -2.4, 3.4, 3.8, -0.6], [-3.4, 2, 0.2, 3.4, 3.8, 2], [-1, 3.6, -3, 1, 5.2, 2.4]]: m.block(q[0], q[1], q[2], q[3], q[4], q[5], Color("5a3b26"), 0.4)
	if on: _flames(m, 4.2, -0.4, 0.5) # the moving flames around these are in flames.gd
func fireplace(m: Models.Maker) -> void: _fireplace(m, false)
func fireplace_on(m: Models.Maker) -> void: _fireplace(m, true)
func _fire_pit(m: Models.Maker, on: bool) -> void:
	m.mat = PLAIN
	for i in 8:
		var a := (i + 0.5) * TAU / 8
		m.block(sin(a) * 6 - 1.8, 0, cos(a) * 6 - 1.8, sin(a) * 6 + 1.8, 3 + (i % 3) * 0.4, cos(a) * 6 + 1.8, Color("8a868c") if i % 2 else Color("6f6b74"), 0.7)
	m.post(0, 0, 0, 5, 0.8, BLACK)
	m.mat = WOOD
	m.block(-4, 0.8, -1, 4, 2.6, 1, Color("5a3b26"), 0.4)
	m.block(-1, 2.2, -4, 1, 4, 4, Color("6b4630"), 0.4)
	if on: _flames(m, 2.6, 0, 0.6)
func fire_pit(m: Models.Maker) -> void: _fire_pit(m, false)
func fire_pit_on(m: Models.Maker) -> void: _fire_pit(m, true)

# ---------------------------------------------------------------- torch, furnace and chest
func _torch(m: Models.Maker) -> void:
	m.mat = WOOD
	m.block(-1, 0, -1, 1, 8.4, 1, OAK, 0.25)
	m.mat = CLOTH
	m.block(-1.5, 7.2, -1.5, 1.5, 9.4, 1.5, Color("5b3a2c"), 0.4)
	m.mat = PLAIN
	m.block(-1.7, 9.2, -1.7, 1.7, 11.6, 1.7, Color(1.0, 0.55, 0.12), 0.6, Hull.GLOW)
	m.block(-1.0, 11.2, -1.0, 1.0, 13, 1.0, Color(1.0, 0.84, 0.36), 0.5, Hull.GLOW)
func torch(m: Models.Maker) -> void: _torch(m)
func torch_wall(m: Models.Maker) -> void:
	m.block(-1.6, 3.6, -8, 1.6, 7, -7, DARK, 0.3)
	m.block(-0.7, 4.6, -7.4, 0.7, 6, -4.6, DARK, 0.2)
	m.t = Transform3D(Basis(Vector3.RIGHT, 0.40), Vector3(0, 3, -6.6))
	_torch(m)

func _furnace(m: Models.Maker, on: bool) -> void:
	m.mat = PLAIN
	var st := Color("8b8d96")
	var pale := Color("a5a7ae")
	var deep := Color("6c6e79")
	m.block(-8, 0, -8, 8, 2.6, 8, deep, 0.5)
	m.block(-7.7, 2.6, -7.7, 7.7, 13.4, 5, st, 0.3)
	m.block(-8, 13.2, -8, 8, 16, 8, pale, 0.6)
	for x in [-1, 1]: # pillars of two stones each, and one large stone in every side
		m.block(x * 8, 2.6, 8, x * 5, 7.4, 3, st, 0.5)
		m.block(x * 8, 7.4, 8, x * 5, 13.2, 3, Color("969aa3"), 0.5)
		m.block(x * 7.4, 4, -6, x * 8, 8.6, 1, deep.lerp(st, 0.5), 0.3)
		m.block(x * 7.4, 9.4, -3.4, x * 8, 12.4, 2, pale, 0.3)
	m.block(-5, 11, 4, 5, 13.2, 7.4, deep, 0.4)
	m.bar(-5, 2.6, 4.9, 5, 11, 5.1, BLACK)
	m.block(-4.4, 2.6, 5, -1.2, 4.2, 7, Color("3a3136"), 0.0)
	m.block(-0.8, 2.6, 5, 2, 4.8, 7, Color("453a3c"), 0.0)
	m.block(2.2, 2.6, 5, 4.6, 4, 7, Color("3a3136"), 0.0)
	m.bar(-3, 15, -5, 3, 16.03, 1, BLACK) # the hole for the smoke
	if on:
		m.bar(-5, 2.6, 5.1, 5, 11, 5.15, Color("5a2413"))
		m.light(-4.4, 2.8, 5.15, 4.4, 5.4, 5.3, Color(0.95, 0.38, 0.08))
		for q in [[-3.1, 1.3, 8.2], [0.0, 1.7, 10.2], [3.0, 1.3, 7.4]]:
			m.block(q[0] - q[1], 4, 5.3, q[0] + q[1], q[2], 6.4, Color(1.0, 0.50, 0.10), 0.4, Hull.GLOW)
			m.block(q[0] - q[1] * 0.5, 4, 6.2, q[0] + q[1] * 0.5, q[2] - 2, 6.9, Color(1.0, 0.82, 0.34), 0.0, Hull.GLOW)
	for x in [-2.5, 0, 2.5]: m.bar(x - 0.35, 2.6, 7.2, x + 0.35, 11, 7.6, DARK)
func furnace(m: Models.Maker) -> void: _furnace(m, false)
func furnace_on(m: Models.Maker) -> void: _furnace(m, true)

func chest_box(m: Models.Maker) -> void:
	m.mat = WOOD
	m.block(-6.6, 0.8, -6.4, 6.6, 8.6, 6.2, Color("a86f3c"), 0.4)
	m.bar(-5.6, 8.6, -5.4, 5.6, 8.66, 5.2, Color("2a1c14"))
	m.mat = PLATE
	m.block(-6.9, 0, -6.6, 6.9, 1.6, 6.5, DARK, 0.3)
	for x in [-1, 1]: m.block(x * 5.4, 0.6, -6.55, x * 3.6, 8.5, 6.6, DARK, 0.2)
func chest_lid(m: Models.Maker) -> void:
	m.mat = WOOD
	m.block(-6.9, 8.6, -6.6, 6.9, 12.8, 6.5, Color("bd8149"), 1.2, Hull.BODY, true)
	m.mat = PLATE
	for x in [-1, 1]: m.block(x * 5.4, 8.5, -6.6, x * 3.6, 13, 6.8, DARK, 0.9, Hull.BODY, true)
	m.block(-1.6, 6.4, 6.3, 1.6, 10.4, 7.4, BRASS, 0.4, Hull.BODY, true)
	m.bar(-0.45, 7.2, 7.4, 0.45, 8.7, 7.5, BLACK)
func chest(m: Models.Maker) -> void:
	chest_box(m)
	chest_lid(m)

## Chests with a lock: painted in one colour for each kind, with a sign that glows on the front.
const LOCKED := {"private": [Color("2b63b4"), Color("3f82da"), Color("8fd8ff")], "friends": [Color("c0641f"), Color("e58534"), Color("ffe08a")],
	"nation": [Color("5b3aa2"), Color("7c55cc"), Color("e0c2ff")], "keyed": [Color("5f6675"), Color("828b9c"), Color("ffcf5e")]}
func _locked_box(m: Models.Maker, kind: String) -> void:
	var q: Array = LOCKED[kind]
	m.mat = PLAIN
	m.block(-6.6, 0.8, -6.4, 6.6, 8.6, 6.2, q[0], 0.4)
	m.bar(-5.6, 8.6, -5.4, 5.6, 8.66, 5.2, Color("1c1a26"))
	m.mat = PLATE
	m.block(-6.9, 0, -6.6, 6.9, 1.6, 6.5, DARK, 0.3)
	for x in [-1, 1]:
		m.block(x * 7, 0.6, 6.7, x * 5, 8.5, 4.6, DARK, 0.3)
		m.block(x * 7, 0.6, -6.7, x * 5, 8.5, -4.6, DARK, 0.3)
func _locked_lid(m: Models.Maker, kind: String) -> void:
	var q: Array = LOCKED[kind]
	m.mat = PLAIN
	m.block(-6.9, 8.6, -6.6, 6.9, 12.6, 6.5, q[1], 1.2, Hull.BODY, true)
	m.mat = PLATE
	for x in [-1, 1]: m.block(x * 7.1, 8.5, -6.7, x * 5, 12.9, 6.8, DARK, 0.9, Hull.BODY, true)
	m.block(-2.9, 5.0, 6.3, 2.9, 11.2, 7.4, DARK, 0.5, Hull.BODY, true)
	var glow: Color = q[2]
	match kind:
		"private": # a padlock
			m.light(-1.5, 6.0, 7.4, 1.5, 8.3, 7.6, glow)
			for x in [-1.1, 0.7]: m.light(x, 8.3, 7.4, x + 0.4, 9.6, 7.55, glow)
			m.light(-1.1, 9.6, 7.4, 1.1, 10.0, 7.55, glow)
		"friends": # two people
			for x in [-1.2, 1.2]:
				m.light(x - 0.55, 8.6, 7.4, x + 0.55, 9.8, 7.6, glow)
				m.light(x - 0.9, 6.2, 7.4, x + 0.9, 8.1, 7.6, glow)
		"nation": # a flag
			m.light(-1.7, 5.8, 7.4, -1.2, 10.4, 7.6, glow)
			m.light(-1.2, 7.8, 7.4, 1.8, 10.2, 7.6, glow)
		"keyed": # a keyhole in brass
			m.block(-2.2, 5.6, 7.3, 2.2, 10.6, 7.6, BRASS, 0.3, Hull.BODY, true)
			m.bar(-0.8, 8.0, 7.6, 0.8, 9.6, 7.7, BLACK)
			m.bar(-0.4, 6.4, 7.6, 0.4, 8.0, 7.7, BLACK)
func chest_private_box(m: Models.Maker) -> void: _locked_box(m, "private")
func chest_private_lid(m: Models.Maker) -> void: _locked_lid(m, "private")
func chest_private(m: Models.Maker) -> void:
	_locked_box(m, "private")
	_locked_lid(m, "private")
func chest_friends_box(m: Models.Maker) -> void: _locked_box(m, "friends")
func chest_friends_lid(m: Models.Maker) -> void: _locked_lid(m, "friends")
func chest_friends(m: Models.Maker) -> void:
	_locked_box(m, "friends")
	_locked_lid(m, "friends")
func chest_nation_box(m: Models.Maker) -> void: _locked_box(m, "nation")
func chest_nation_lid(m: Models.Maker) -> void: _locked_lid(m, "nation")
func chest_nation(m: Models.Maker) -> void:
	_locked_box(m, "nation")
	_locked_lid(m, "nation")
func chest_keyed_box(m: Models.Maker) -> void: _locked_box(m, "keyed")
func chest_keyed_lid(m: Models.Maker) -> void: _locked_lid(m, "keyed")
func chest_keyed(m: Models.Maker) -> void:
	_locked_box(m, "keyed")
	_locked_lid(m, "keyed")

# ---------------------------------------------------------------- plants and decoration
func _leaves(m: Models.Maker, y: float, n: int, long: float, tall: float, w: float, turn := 0.0) -> void:
	m.mat = PLAIN
	for i in n:
		var a := i * TAU / n + turn
		var d := Vector3(sin(a), 0, cos(a))
		var s := Vector3(cos(a), 0, -sin(a)) * w
		var c := LEAF if i % 2 else LEAF2
		var p := Vector3(0, y, 0)
		var q := p + d * long * 0.55 + Vector3(0, tall, 0)
		var e := p + d * long + Vector3(0, tall * 0.55, 0)
		for up in [1.0, -1.0]:
			m.face([p - s * 0.3, p + s * 0.3, q + s, q - s], Vector3(0, up, 0) - d * 0.3 * up, c)
			m.face([q - s, q + s, e], Vector3(0, up, 0) + d * 0.3 * up, c.lightened(0.12))
func _pot(m: Models.Maker, r: float, h: float, col: Color) -> void:
	m.mat = PLAIN
	m.post(0, 0, 0, r * 0.72, h, col, 8, r)
	m.post(0, h - 0.8, 0, r * 1.12, 1.4, col.lightened(0.1), 8)
	m.post(0, h + 0.4, 0, r * 0.85, 0.35, SOIL, 8)
func potted_plant(m: Models.Maker) -> void:
	_pot(m, 3.4, 5, CLAY)
	_leaves(m, 5.4, 7, 6.4, 5.4, 1.5)
	_leaves(m, 5.8, 4, 3.4, 8, 1.2, 0.4)
func tall_plant(m: Models.Maker) -> void:
	_pot(m, 4.6, 6.4, L)
	m.bar(-4.7, 2.4, -4.7, 4.7, 3.2, 4.7, ORANGE)
	m.post(0, 6.6, 0, 0.7, 13, WALNUT, 5, 0.5)
	_leaves(m, 12, 6, 7.4, 6, 1.9)
	_leaves(m, 18, 6, 7.4, 6.4, 1.9, 0.5)
	_leaves(m, 19.4, 4, 3.6, 10, 1.5, 0.2)
func hanging_plant(m: Models.Maker) -> void:
	m.post(0, 15.4, 0, 1.2, 0.6, DARK, 6)
	for i in 3:
		var a := i * TAU / 3
		m.slab(Vector3(-0.15, 15.4, 0), Vector3(0.15, 15.4, 0), 0.15, Vector3(sin(a) * 3.2 - 0.15, 8.8, cos(a) * 3.2), Vector3(sin(a) * 3.2 + 0.15, 8.8, cos(a) * 3.2), 0.15, BLACK, Vector3(0, 0, 1))
	m.mat = PLAIN
	m.post(0, 5.4, 0, 2.2, 3.4, PALE, 8, 3.4)
	_leaves(m, 8.8, 7, 6, 2.4, 1.3)
	for i in 6:
		var a := i * TAU / 6 + 0.3
		var h := 3.0 + (i * 7 % 5)
		m.bar(sin(a) * 4 - 0.7, 8.6 - h, cos(a) * 4 - 0.7, sin(a) * 4 + 0.7, 9, cos(a) * 4 + 0.7, LEAF if i % 2 else LEAF2)
func vase(m: Models.Maker) -> void:
	m.mat = PLAIN
	m.post(0, 0, 0, 1.6, 1.6, Color("3f6ea8"), 8, 2.8)
	m.post(0, 1.6, 0, 2.8, 3, Color("3f6ea8"), 8, 2.6)
	m.post(0, 2.6, 0, 2.86, 0.8, PALE, 8)
	m.post(0, 4.6, 0, 2.6, 1.8, Color("3f6ea8"), 8, 1.1)
	m.post(0, 6.4, 0, 1.1, 0.8, Color("3f6ea8"), 8, 1.5)
	for q in [[-1.4, 13, 0.6, Color("e8506a")], [1.6, 12, -0.4, Color("f2c14b")], [0.2, 14.4, -1, PALE]]:
		m.bar(q[0] * 0.5 - 0.15, 6.8, q[2] * 0.5 - 0.15, q[0] * 0.8 + 0.15, q[1], q[2] * 0.8 + 0.15, LEAF2)
		m.post(q[0], q[1], q[2], 1.6, 1.2, q[3], 6, 1)
		m.post(q[0], q[1] + 1.2, q[2], 0.6, 0.3, BRASS, 5)

func _frame(m: Models.Maker, back: Color) -> void:
	m.mat = WOOD
	m.block(-7.4, 1.4, -8, 7.4, 14.6, -7, WALNUT, 0.3)
	m.mat = PLAIN
	m.bar(-6.4, 2.4, -7, 6.4, 13.6, -6.9, back)
func _paint(m: Models.Maker, list: Array) -> void: # [x0, y0, x1, y1, colour], drawn over each other
	var z := -6.86
	for q in list:
		m.bar(q[0], q[1], -7, q[2], q[3], z, q[4])
		z += 0.04
func picture_planet(m: Models.Maker) -> void:
	_frame(m, Color("141b38"))
	_paint(m, [[-3, 4.4, 3, 10.4, Color("3d7fc0")], [-2, 3.6, 2, 11.2, Color("3d7fc0")], [-4, 5.6, 4, 9.2, Color("3d7fc0")], [-2.4, 6.4, 0.6, 9, LEAF], [0.6, 5.2, 2.6, 6.6, LEAF], [-5.4, 11.4, -4.8, 12, W], [3.6, 11.8, 4.2, 12.4, W], [4.8, 4, 5.4, 4.6, AMBER], [-5.2, 3.6, -4.7, 4.1, W]])
func picture_mountains(m: Models.Maker) -> void:
	_frame(m, Color("f0b06a"))
	_paint(m, [[2, 9, 4.6, 11.6, Color("fff0c0")], [-6.4, 2.4, 6.4, 6, Color("7a5a86")], [-5, 6, 0, 8, Color("7a5a86")], [-4, 8, -1.4, 9.6, Color("7a5a86")], [-3.2, 9.6, -2.2, 10.6, PALE], [1, 6, 5.4, 7.2, Color("7a5a86")], [-6.4, 2.4, 6.4, 4, Color("3f5f50")]])
func picture_ship(m: Models.Maker) -> void:
	_frame(m, Color("23405f"))
	_paint(m, [[-6.4, 2.4, 6.4, 4, Color("8a5a3c")], [-1, 5, 1, 12, L], [-1.8, 5.4, 1.8, 9.4, L], [-4.4, 5.4, 4.4, 6.8, MID], [-4.4, 5, -3.4, 8.4, ORANGE], [3.4, 5, 4.4, 8.4, ORANGE], [-0.6, 9.4, 0.6, 11, PANE], [-0.8, 4, 0.8, 5, AMBER]])
func picture_abstract(m: Models.Maker) -> void:
	_frame(m, PALE)
	_paint(m, [[-5.4, 3.4, -0.6, 9, Color("3f6ea8")], [0, 3.4, 5.4, 6, ORANGE], [0, 6.6, 2.4, 12.6, BLACK], [3, 6.6, 5.4, 9.4, BRASS], [-5.4, 9.6, -2.4, 12.6, Color("a8483c")]])
func wall_clock(m: Models.Maker) -> void: # the hands are drawn by part_home.gd
	m.drum(Vector3(0, 8, -7.4), Vector3(0, 0, 1), 6, 1.2, 12, DARK)
	m.mat = PLAIN
	m.drum(Vector3(0, 8, -6.7), Vector3(0, 0, 1), 5.2, 0.4, 12, PALE)
	for i in 12:
		var a := i * TAU / 12
		m.bar(sin(a) * 4.4 - 0.25, 8 + cos(a) * 4.4 - 0.25, -6.5, sin(a) * 4.4 + 0.25, 8 + cos(a) * 4.4 + 0.25, -6.4, ORANGE if i % 3 == 0 else MID)
func desk_globe(m: Models.Maker) -> void:
	m.post(0, 0, 0, 3.2, 1, WALNUT, 8, 2.6)
	m.post(0, 1, 0, 0.5, 2, BRASS, 5)
	m.mat = PLAIN
	for q in [[3.2, 1.6, 1.8, 3.4], [4.8, 2.2, 3.4, 3.9], [7, 2.2, 3.9, 3.4], [9.2, 1.6, 3.4, 1.8]]: m.post(0, q[0], 0, q[2], q[1], Color("3d7fc0"), 8, q[3])
	for q in [[-2.4, 7, 2.4, 1.6, 2.4], [1.4, 5, 2.8, 2.4, 1.6], [2.6, 7.6, -1.6, 1.4, 2], [-2.8, 5.2, -2, 1.6, 2.4]]: m.block(q[0] - q[3], q[1], q[2] - 1.4, q[0] + q[3], q[1] + q[4], q[2] + 1.4, LEAF, 0.4)
	m.mat = PLATE
	m.bar(-0.3, 10.8, -0.3, 0.3, 12.2, 0.3, BRASS)
	m.block(3.9, 2.4, -0.4, 4.6, 10, 0.4, BRASS, 0.1)
func holo_globe(m: Models.Maker) -> void:
	m.post(0, 0, 0, 6.4, 2, DARK, 8, 5.4)
	m.post(0, 1.6, 0, 5.8, 0.6, ORANGE, 8)
	m.post(0, 2, 0, 3.4, 0.6, BLUE, 8, -1, Hull.GLOW)
	for i in 6:
		var y := 5.0 + i * 1.6
		var r := 5.2 * sqrt(maxf(0.05, 1.0 - pow((y + 0.2 - 9.2) / 5.4, 2)))
		for k in 10:
			if (k * 3 + i * 5) % 7 in [0, 1, 4]: continue
			var a := k * TAU / 10 + i * 0.2
			m.block(sin(a) * r - 0.75, y, cos(a) * r - 0.75, sin(a) * r + 0.75, y + 0.5, cos(a) * r + 0.75, BLUE if (k + i) % 3 else Color(0.6, 0.95, 1.0), 0.0, Hull.GLOW)
func wall_screen(m: Models.Maker) -> void:
	m.block(-8, 1, -8, 8, 15, -6.6, BLACK, 0.5)
	m.light(-7.2, 1.8, -6.6, 7.2, 14.2, -6.5, Color(0.06, 0.13, 0.28))
	for q in [[-6.4, 11.6, -0.6, 13, BLUE], [-6.4, 9.6, 2.4, 10.2, Color(0.2, 0.42, 0.66)], [-6.4, 8.2, 0.6, 8.8, Color(0.2, 0.42, 0.66)], [-6.4, 2.8, -4.8, 5.4, AMBER], [-4, 2.8, -2.4, 6.6, AMBER], [-1.6, 2.8, 0, 4.4, AMBER], [3, 3.4, 6.4, 6.8, Color(0.2, 0.7, 0.5)]]: m.light(q[0], q[1], -6.5, q[2], q[3], -6.4, q[4])
func book_stack(m: Models.Maker) -> void:
	m.mat = PLAIN
	for q in [[-4, 0, -3, 4, 1.6, 3, Color("3f6ea8")], [-3.4, 1.6, -2.6, 3.8, 3, 2.8, Color("a8483c")], [-3.6, 3, -2.8, 2.8, 4.2, 2.4, ORANGE]]:
		m.bar(q[0], q[1], q[2], q[3], q[4], q[5], q[6])
		m.bar(q[0] + 0.4, q[1] + 0.25, q[5], q[3] + 0.05, q[4] - 0.25, q[5] + 0.05, PALE)
	m.bar(-2.4, 4.2, -2, 2.4, 4.5, 1.4, PALE)
func tea_set(m: Models.Maker) -> void:
	m.mat = WOOD
	m.block(-6.4, 0, -4.4, 6.4, 0.8, 4.4, WALNUT, 0.2)
	m.mat = PLAIN
	m.post(-2.4, 0.8, -0.6, 2, 1.6, PALE, 8, 2.8)
	m.post(-2.4, 2.4, -0.6, 2.8, 2, PALE, 8, 1.6)
	m.post(-2.4, 4.4, -0.6, 0.6, 0.8, ORANGE, 5)
	m.slab(Vector3(0, 2, -1), Vector3(0, 2, -0.2), 0.5, Vector3(2, 4.2, -1), Vector3(2, 4.2, -0.2), 0.35, PALE)
	for q in [[3.6, 2], [0.8, 2.8], [4, -2.6]]:
		m.post(q[0], 0.8, q[1], 1.6, 0.3, PALE, 8)
		m.post(q[0], 1.1, q[1], 0.8, 1.4, PALE, 8, 1.2)
		m.post(q[0], 2.3, q[1], 0.9, 0.22, Color("8a5a2c"), 8)
func piano(m: Models.Maker) -> void: # two wide, to the right
	m.block(-7.6, 1, -7.6, 23.6, 19.6, -1, BLACK, 0.5)
	m.block(-8, 19.6, -8, 24, 21, 0, DARK, 0.4)
	m.block(-7.6, 9.4, -1, 23.6, 11.4, 6, BLACK, 0.4)
	for x in [-7.4, 21.8]: m.bar(x, 0, 3.4, x + 1.6, 9.4, 5.2, BLACK)
	m.bar(-7.6, 0, -7, 23.6, 1, -1.6, DARK)
	m.mat = PLAIN
	m.bar(-6, 11.4, 0.8, 22, 12, 5.6, PALE)
	for i in 13: if i % 7 not in [2, 6]: m.bar(-4.6 + i * 2.0, 12, 0.8, -3.4 + i * 2.0, 12.5, 3.6, BLACK)
	m.mat = PLATE
	m.bar(3, 13.2, -1, 13, 13.6, 0.4, BRASS)
	m.mat = PLAIN
	m.bar(4, 13.6, -0.8, 7.8, 18, -0.6, PALE)
	m.bar(8.2, 13.6, -0.8, 12, 18, -0.6, PALE)
	m.mat = PLATE
	for x in [7, 8.6]: m.bar(x, 1.2, -1, x + 0.8, 1.8, 1.6, BRASS)
func telescope(m: Models.Maker) -> void:
	for i in 3:
		var a := i * TAU / 3 + 0.5
		m.slab(Vector3(-0.5, 10, 0), Vector3(0.5, 10, 0), 0.5, Vector3(sin(a) * 6 - 0.5, 0, cos(a) * 6), Vector3(sin(a) * 6 + 0.5, 0, cos(a) * 6), 0.5, WALNUT, Vector3(0, 0, 1))
	m.post(0, 9.6, 0, 1.4, 1.6, BRASS, 6)
	var d := Vector3(0, 0.62, -0.78).normalized()
	m.drum(Vector3(0, 13, 0) + d * 3.4, d, 2, 9, 8, L)
	m.drum(Vector3(0, 13, 0) + d * 8.2, d, 2.5, 1.4, 8, ORANGE)
	m.drum(Vector3(0, 13, 0) + d * 9, d, 2, 0.3, 8, PANE, -1, Hull.GLASS)
	m.drum(Vector3(0, 13, 0) - d * 2.4, d, 1.3, 3, 8, DARK)
func arcade(m: Models.Maker) -> void:
	m.block(-7, 0, -7.6, 7, 11, 5, BLACK, 0.4)
	m.block(-7, 11, -7.6, 7, 29, -1.6, BLACK, 0.4)
	for x in [-1, 1]: m.block(x * 7.8, 0, -7.8, x * 6.8, 30, -0.6, ORANGE, 0.3)
	m.block(-7, 25, -2, 7, 30, 1.4, DARK, 0.4)
	m.light(-6, 26, 1.4, 6, 29, 1.5, AMBER)
	m.light(-5.6, 14.4, -1.6, 5.6, 23.6, -1.5, Color(0.05, 0.10, 0.25))
	for q in [[-4, 21, -2, 22.4, Color(0.45, 1.0, 0.55)], [-1, 21, 1, 22.4, Color(0.45, 1.0, 0.55)], [2, 21, 4, 22.4, Color(0.45, 1.0, 0.55)], [-0.3, 18, 0.3, 19.4, W], [-1, 15.4, 1, 16.4, BLUE]]: m.light(q[0], q[1], -1.5, q[2], q[3], -1.4, q[4])
	m.block(-7, 11, -1.6, 7, 12.4, 6, DARK, 0.4)
	m.post(-3.6, 12.4, 2.6, 0.4, 2, STEEL, 5)
	m.post(-3.6, 14, 2.6, 1, 1.4, Color("d8433a"), 6)
	for q in [[1, 2, Color(1.0, 0.4, 0.35)], [3.4, 1.4, BLUE], [2.4, 4, AMBER]]: m.post(q[0], 12.4, q[1], 0.8, 0.6, q[2], 6, -1, Hull.GLOW)
	m.light(-1.6, 5, 5, 1.6, 7.4, 5.1, Color(0.5, 0.2, 0.08))
func aquarium(m: Models.Maker) -> void:
	m.mat = WOOD
	m.block(-8, 0, -6, 8, 3, 6, WALNUT, 0.4)
	m.mat = PLAIN
	m.bar(-7.4, 3, -5.4, 7.4, 4.2, 5.4, Color("e0cf9a"))
	m.block(-7.4, 4.2, -5.4, 7.4, 12.6, 5.4, Color(0.10, 0.30, 0.46), 0.0, Hull.GLOW)
	for q in [[-4, 8, ORANGE], [2.6, 10, BRASS], [3.6, 6.4, Color("e8506a")]]:
		m.light(q[0] - 1.2, q[1] - 0.7, 5.4, q[0] + 1.2, q[1] + 0.7, 5.6, q[2])
		m.light(q[0] + 1.2, q[1] - 0.9, 5.4, q[0] + 2, q[1] + 0.9, 5.6, q[2])
		m.light(q[0] - 0.9, q[1], 5.6, q[0] - 0.5, q[1] + 0.4, 5.65, Color(0.02, 0.02, 0.03))
	for x in [-6, -1, 5.6]: m.light(x, 4.2, 5.4, x + 0.7, 7.4, 5.5, Color(0.15, 0.5, 0.25))
	m.mat = PLATE
	for x in [-1, 1]: for z in [-1, 1]: m.bar(x * 7.8, 3, z * 5.8, x * 7, 13, z * 5, DARK)
	m.block(-8, 12.6, -6, 8, 14, 6, DARK, 0.4)
func trophy(m: Models.Maker) -> void:
	m.mat = WOOD
	m.block(-3, 0, -3, 3, 2, 3, WALNUT, 0.3)
	m.mat = PLATE
	m.post(0, 2, 0, 1.8, 0.8, BRASS, 8, 0.8)
	m.post(0, 2.8, 0, 0.7, 2, BRASS, 6)
	m.post(0, 4.8, 0, 1.2, 4.4, BRASS, 8, 3.2)
	for x in [-1, 1]:
		m.bar(x * 4.4, 6.4, -0.4, x * 2.4, 7, 0.4, BRASS)
		m.bar(x * 4.4, 6.4, -0.4, x * 3.8, 8.8, 0.4, BRASS)
	m.light(-0.8, 0.6, 3, 0.8, 1.4, 3.1, AMBER)

# ---------------------------------------------------------------- cloth
func rug(m: Models.Maker) -> void:
	m.mat = CLOTH
	m.tint = 1
	m.bar(-8, 0, -8, 8, 0.7, 8, W)
	for q in [["left", -1], ["right", 1]]:
		m.part("", q[0])
		m.tint = 0
		m.bar(q[1] * 7.4, 0.7, -8, q[1] * 6.2, 0.8, 8, PALE)
	for q in [["back", -1], ["front", 1]]:
		m.part("", q[0])
		m.bar(-8, 0.7, q[1] * 7.4, 8, 0.8, q[1] * 6.2, PALE)
func _curtain(m: Models.Maker, open: bool) -> void:
	m.part("", "up")
	m.mat = WOOD
	m.block(-8, 14.6, -7, 8, 15.6, -6, WALNUT, 0.2)
	m.part()
	m.mat = CLOTH
	m.tint = 1
	for i in 8:
		var x := -8.0 + i * 2
		if open:
			if i in [2, 3, 4, 5]: continue
		var z := -7.2 if i % 2 else -6.2
		m.bar(x, 0, z, x + 2, 15.4, z + 1.2, W if i % 2 else Color(0.84, 0.84, 0.84))
func curtain(m: Models.Maker) -> void: _curtain(m, false)
func curtain_open(m: Models.Maker) -> void: _curtain(m, true)

# ---------------------------------------------------------------- doors: the hinge is on the left, "right" is mirrored
const SWING := Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(-13, 0, 0)) ## a quarter turn around the hinge
func _way(m: Models.Maker, open: bool, right: bool) -> void:
	m.flip = right
	m.t = SWING if open else Transform3D()
func _knob(m: Models.Maker, col := BRASS) -> void:
	for z in [[8, 8.7], [5, 4.3]]:
		m.bar(4.8, 13.4, z[0], 6.8, 17.4, z[0] + (0.25 if z[1] > 5 else -0.25), DARK)
		m.block(5.2, 14.8, z[0], 6.4, 16, z[1], col, 0.2)
func _door(m: Models.Maker) -> void:
	m.mat = WOOD
	m.tint = 1
	m.block(-8, 0, 5, 8, 32, 8, Color(0.8, 0.8, 0.8), 0.3)
	for z in [[8, 8.35], [5, 4.65]]:
		for q in [[2, 11], [13.4, 19], [21.4, 30]]: m.bar(-5.8, q[0], z[0], -0.6 if q[0] != 13.4 else 3.6, q[1], z[1], W)
		for q in [[2, 11], [21.4, 30]]: m.bar(0.6, q[0], z[0], 5.8, q[1], z[1], W)
	m.tint = 0
	m.mat = PLATE
	_knob(m)
	for y in [4, 26]: m.bar(-8.05, y, 4.9, -6.4, y + 2, 8.1, DARK)
func _glass_door(m: Models.Maker) -> void:
	for x in [-1, 1]: m.block(x * 8, 0, 5.4, x * 6, 32, 7.8, DARK, 0.3)
	for q in [[0, 3], [29.6, 32]]: m.bar(-6, q[0], 5.4, 6, q[1], 7.8, DARK)
	m.block(-6, 3, 6.2, 6, 29.6, 7, Color("2d5266"), 0.0, Hull.GLASS)
	for z in [[7.8, 9], [5.4, 4.2]]: m.block(3.6, 11, z[0], 4.8, 20, z[1], ORANGE, 0.2)
func _iron_door(m: Models.Maker) -> void:
	m.block(-8, 0, 5, 8, 32, 8, L, 0.4)
	for z in [[8, 8.5], [5, 4.5]]:
		m.bar(-6.2, 2, z[0], 6.2, 12.6, z[1], MID)
		m.bar(-6.2, 14, z[0], 6.2, 15.6, z[1], ORANGE)
		m.bar(-4, 20, z[0], 4, 28, z[1], DARK)
		m.block(-3, 21, z[0], 3, 27, z[1] + (0.1 if z[1] > 5 else -0.1), PANE, 0.0, Hull.GLASS)
		for x in [-1, 1]: for y in [1, 30.4]: m.bar(x * 7.2, y, z[0], x * 6.4, y + 0.8, z[1], DARK)
	_knob(m, STEEL)
func door(m: Models.Maker) -> void: _door(m)
func door_open(m: Models.Maker) -> void: _way(m, true, false); _door(m)
func door_right(m: Models.Maker) -> void: _way(m, false, true); _door(m)
func door_right_open(m: Models.Maker) -> void: _way(m, true, true); _door(m)
func glass_door(m: Models.Maker) -> void: _glass_door(m)
func glass_door_open(m: Models.Maker) -> void: _way(m, true, false); _glass_door(m)
func glass_door_right(m: Models.Maker) -> void: _way(m, false, true); _glass_door(m)
func glass_door_right_open(m: Models.Maker) -> void: _way(m, true, true); _glass_door(m)
func iron_door(m: Models.Maker) -> void: _iron_door(m)
func iron_door_open(m: Models.Maker) -> void: _way(m, true, false); _iron_door(m)
func iron_door_right(m: Models.Maker) -> void: _way(m, false, true); _iron_door(m)
func iron_door_right_open(m: Models.Maker) -> void: _way(m, true, true); _iron_door(m)
func _hull_frame(m: Models.Maker) -> void: # two wide, slides into its frame
	m.block(-8, 0, -4, -6, 32, 4, DARK, 0.5)
	m.block(22, 0, -4, 24, 32, 4, DARK, 0.5)
	m.block(-6, 30, -4, 22, 32, 4, DARK, 0.4)
	m.bar(-6, 0, -3, 22, 0.6, 3, DARK)
	for z in [[4, 4.2], [-4, -4.2]]: m.light(4, 30.6, z[0], 12, 31.4, z[1], AMBER)
func _leaf(m: Models.Maker, x0: float, x1: float, inner: float) -> void:
	m.block(x0, 0.6, -1.8, x1, 30, 1.8, L, 0.4)
	for z in [[1.8, 2.3], [-1.8, -2.3]]:
		m.bar(x0 + 1.4, 3, z[0], x1 - 1.4, 11, z[1], MID)
		m.bar(x0 + 0.2, 13, z[0], x1 - 0.2, 14.6, z[1], ORANGE)
		m.block(x0 + 3, 19, z[0], x1 - 3, 26, z[1], PANE, 0.0, Hull.GLASS)
		m.bar(inner - 0.5, 0.8, z[0], inner + 0.5, 29.8, z[1], BLACK)
func hull_door(m: Models.Maker) -> void:
	_hull_frame(m)
	_leaf(m, -6, 8, 7.4)
	_leaf(m, 8, 22, 8.6)
func hull_door_open(m: Models.Maker) -> void:
	_hull_frame(m)
	for x in [-1, 1]:
		m.block(8 + x * 14, 0.6, -1.8, 8 + x * 12, 30, 1.8, L, 0.3)
		for z in [[1.8, 2.3], [-1.8, -2.3]]: m.bar(8 + x * 13.8, 13, z[0], 8 + x * 12.1, 14.6, z[1], ORANGE)

const UP := Transform3D(Basis(Vector3.RIGHT, Vector3(0, 0, -1), Vector3.UP), Vector3(0, 8, -5)) ## a trapdoor that stands up
func _trap(m: Models.Maker, open: bool, high: bool, iron: bool) -> void:
	m.t = UP if open else Transform3D(Basis(), Vector3(0, 13 if high else 0, 0))
	m.mat = PLATE if iron else WOOD
	m.tint = 0 if iron else 1
	m.block(-8, 0, -8, 8, 3, 8, L if iron else Color(0.8, 0.8, 0.8), 0.3, Hull.BODY, true)
	for y in [[3, 3.3], [0, -0.3]]:
		if y[1] < 0 and not open and not high: continue
		for x in [-1, 1]: for z in [-1, 1]: m.bar(x * 6.4, y[0], z * 6.4, x * 0.7, y[1], z * 0.7, MID if iron else W)
	m.tint = 0
	m.mat = PLATE
	for x in [-1, 1]: m.bar(x * 6, 3, -8, x * 4, 3.4, -5.4, DARK)
	m.block(-1.4, 3, 5.4, 1.4, 3.8, 6.4, ORANGE if iron else BRASS, 0.2)
func trapdoor(m: Models.Maker) -> void: _trap(m, false, false, false)
func trapdoor_open(m: Models.Maker) -> void: _trap(m, true, false, false)
func trapdoor_high(m: Models.Maker) -> void: _trap(m, false, true, false)
func iron_trapdoor(m: Models.Maker) -> void: _trap(m, false, false, true)
func iron_trapdoor_open(m: Models.Maker) -> void: _trap(m, true, false, true)
func iron_trapdoor_high(m: Models.Maker) -> void: _trap(m, false, true, true)

# ---------------------------------------------------------------- fences, rails, ladders
const SIDES := [["right", 0.0], ["front", -PI / 2], ["left", PI], ["back", PI / 2]]
func _arms(m: Models.Maker, f: Callable) -> void: ## f draws the arm to the right
	for s in SIDES:
		m.part(s[0])
		m.t = Transform3D(Basis(Vector3.UP, s[1]), Vector3.ZERO)
		f.call()
	m.t = Transform3D()
func fence(m: Models.Maker) -> void:
	m.mat = WOOD
	m.tint = 1
	m.block(-2, 0, -2, 2, 15, 2, Color(0.82, 0.82, 0.82), 0.0)
	m.block(-2.6, 15, -2.6, 2.6, 16.6, 2.6, W, 0.6)
	_arms(m, func(): for y in [5, 10.6]: m.bar(2, y, -1, 8, y + 2.6, 1, W))
func _gate(m: Models.Maker, open: bool) -> void:
	m.mat = WOOD
	m.tint = 1
	for x in [-1, 1]:
		m.block(x * 8, 3, -1.4, x * 6, 16, 1.4, Color(0.82, 0.82, 0.82), 0.3)
		if open:
			for y in [5, 10.6]: m.bar(x * 7.8, y, -1.4, x * 6.4, y + 2.6, -8, W)
			m.bar(x * 7.7, 5, -8, x * 6.5, 14, -6.6, Color(0.9, 0.9, 0.9))
		else:
			for y in [5, 10.6]: m.bar(x * 6, y, -0.8, x * 0.2, y + 2.6, 0.8, W)
			m.bar(x * 2.4, 5, -0.9, x * 0.2, 14, 0.9, Color(0.9, 0.9, 0.9))
	m.tint = 0
	m.mat = PLATE
	if not open: for z in [[0.9, 1.4], [-0.9, -1.4]]: m.bar(-1.4, 8.6, z[0], 1.4, 9.8, z[1], DARK)
func gate(m: Models.Maker) -> void: _gate(m, false)
func gate_open(m: Models.Maker) -> void: _gate(m, true)
func railing(m: Models.Maker) -> void:
	m.block(-1.2, 0, -1.2, 1.2, 15, 1.2, DARK, 0.0)
	m.block(-1.7, 15, -1.7, 1.7, 16.4, 1.7, ORANGE, 0.4)
	_arms(m, func():
		m.block(1.2, 13.4, -1, 8, 15, 1, L, 0.3)
		for y in [4, 8.6]: m.bar(1.2, y, -0.5, 8, y + 0.9, 0.5, MID))
func glass_railing(m: Models.Maker) -> void:
	m.block(-1, 0, -1, 1, 15.4, 1, STEEL, 0.0)
	_arms(m, func():
		m.block(1, 14.2, -0.9, 8, 15.4, 0.9, L, 0.3)
		m.block(1, 1.6, -0.3, 8, 14.2, 0.3, Color("2d5266"), 0.0, Hull.GLASS)
		m.bar(1, 0.6, -0.7, 8, 1.6, 0.7, DARK))
func iron_bars(m: Models.Maker) -> void:
	m.bar(-0.7, 0, -0.7, 0.7, 16, 0.7, DARK)
	_arms(m, func():
		for x in [3.2, 6.6]: m.bar(x - 0.5, 0, -0.5, x + 0.5, 16, 0.5, DARK)
		for y in [1, 14]: m.bar(0.7, y, -0.4, 8, y + 1, 0.4, MID))
func ladder(m: Models.Maker) -> void:
	m.mat = WOOD
	m.tint = 1
	for x in [-1, 1]: m.bar(x * 6.6, 0, -8, x * 5, 16, -6.4, Color(0.82, 0.82, 0.82))
	for y in [1.4, 5.4, 9.4, 13.4]: m.bar(-5, y, -7.6, 5, y + 1.3, -6.6, W)
func iron_ladder(m: Models.Maker) -> void:
	for x in [-1, 1]: m.bar(x * 6.2, 0, -7.4, x * 5, 16, -6.2, DARK)
	for y in [1.4, 5.4, 9.4, 13.4]: m.bar(-5, y, -7.2, 5, y + 0.9, -6.4, ORANGE if y == 5.4 else STEEL)
