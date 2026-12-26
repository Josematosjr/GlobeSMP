extends "res://scripts/client/models_home.gd"
## Wardrobes, mirrors and rails: where people change clothes. Same language as the other furniture.

const GLASS1 := Color("8fb4c8")
const GLASS2 := Color("b4d2de")
const GLASS3 := Color("dcebf0")
const RED := Color("a8433c")
const NAVY := Color("33507e")
const SAND := Color("d3b98c")
const MOSS := Color("5d7a4c")
const PLUM := Color("7a4a7c")

## A mirror seen from the front: a cool pane with two bright streaks running across it.
func _mirror(m: Models.Maker, x0: float, y0: float, x1: float, y1: float, z: float) -> void:
	m.mat = PLAIN
	m.bar(x0, y0, z - 0.4, x1, y1, z, GLASS1)
	var w := x1 - x0
	var h := y1 - y0
	for q in [[0.10, 0.34, GLASS2], [0.42, 0.52, GLASS2], [0.16, 0.24, GLASS3]]: # slanted bands, cut to the pane
		var a: float = y0 + h * (0.28 + q[0] * 0.7)
		var b: float = y0 + h * (0.28 + q[1] * 0.7)
		var rise := minf(w * 0.7, h * 0.28)
		var zz := z + (0.06 if q[2] == GLASS3 else 0.03)
		m.face([Vector3(x0, a, zz), Vector3(x1, a + rise, zz), Vector3(x1, b + rise, zz), Vector3(x0, b, zz)], Vector3(0, 0, 1), q[2])

## A coat, dress or shirt on a hanger, seen from its side edge, so many fit on a rail.
func _hang(m: Models.Maker, x: float, top: float, long: float, w: float, z: float, col: Color, half := 3.6, slim := false) -> void:
	m.mat = CLOTH
	if slim: m.bar(x, top - long, z - half, x + w, top - 1.2, z + half, col)
	else: m.block(x, top - long, z - half, x + w, top - 1.2, z + half, col, 0.5)
	m.bar(x + 0.2, top - 1.6, z - half * 0.55, x + w - 0.2, top - 0.6, z + half * 0.55, col.darkened(0.18))
	m.mat = PLATE
	m.bar(x + w * 0.5 - 0.15, top - 0.6, z - 0.15, x + w * 0.5 + 0.15, top + 0.7, z + 0.15, STEEL)

func _shoe(m: Models.Maker, x: float, y: float, z: float, col: Color) -> void:
	m.mat = PLAIN
	m.bar(x, y, z - 2.2, x + 1.7, y + 1.1, z + 2.2, col)
	m.bar(x, y + 1.1, z - 2.2, x + 1.7, y + 2.2, z - 0.2, col)

func mirror_wardrobe(m: Models.Maker) -> void: # two wide, to the right
	m.mat = WOOD
	m.bar(-7, 0, -7, 23, 1.6, 5, BLACK)
	m.block(-7.8, 1.6, -7.8, 23.8, 29.6, 5.2, WALNUT, 0.5)
	m.block(-8, 29.6, -8, 24, 31.8, 7, OAK, 0.5)
	for q in [[-7.4, 8.4, 5.9], [7.6, 23.4, 6.6]]:
		m.mat = PLATE
		m.block(q[0], 2.2, q[2] - 0.8, q[1], 29.2, q[2], L, 0.3)
		_mirror(m, q[0] + 1, 3.2, q[1] - 1, 28.2, q[2] + 0.15)
	m.mat = PLATE
	m.block(6.6, 13, 6.6, 7.4, 18, 7.2, BRASS, 0.2)
	m.block(8.8, 13, 6.6, 9.6, 18, 7.3, BRASS, 0.2)
	m.light(-5, 29.3, 5.6, 21, 29.7, 6.6, WARM)

func armoire(m: Models.Maker) -> void:
	for a in [-1, 1]: for b in [-1, 1]: m.post(a * 6, 0, b * 5 - 0.8, 1.3, 2.4, BRASS, 6, 0.8)
	m.mat = WOOD
	m.block(-7.6, 2.2, -7.6, 7.6, 4.4, 6.6, WALNUT, 0.5)
	m.block(-7, 4.4, -7.2, 7, 27, 5.6, WALNUT, 0.4)
	for x in [-1, 1]:
		m.block(x * 6.7, 5, 5.4, x * 0.15, 26.4, 6.5, Color("8f6240"), 0.4)
		m.block(x * 5.7, 6.4, 6.4, x * 1.2, 13.4, 7, WALNUT, 0.3)
		m.block(x * 5.7, 14.8, 6.4, x * 1.2, 22.4, 7, WALNUT, 0.3)
		m.block(x * 4.8, 22.4, 6.4, x * 1.2, 24.4, 7, WALNUT, 0.3) # the panel ends in a step, like a carved arch
		m.block(x * 7.6, 4.4, 4.8, x * 6.6, 27, 6.6, OAK, 0.3)
	m.block(-7.9, 27, -7.8, 7.9, 28.8, 7.2, OAK, 0.5)
	m.block(-6, 28.8, -6, 6, 30.2, 6.2, WALNUT, 0.4)
	m.block(-3, 30.2, -4, 3, 31.6, 5.6, OAK, 0.4)
	m.mat = PLATE
	m.drum(Vector3(0, 30, 6.3), Vector3(0, 0, 1), 1.1, 0.6, 8, BRASS)
	for x in [-1, 1]:
		m.drum(Vector3(x * 1.0, 14.1, 6.9), Vector3(0, 0, 1), 0.6, 0.9, 6, BRASS)
		for y in [8, 20]: m.bar(x * 6.9, y, 6.4, x * 6.5, y + 2, 6.9, BRASS)

func open_closet(m: Models.Maker) -> void: # two wide, to the right
	m.mat = WOOD
	m.bar(-8, 0, -8, 24, 1.6, 6, WALNUT)
	m.bar(-7.4, 1.6, -8, 23.4, 30, -7.2, Color("8f6240"))
	for x in [-8.0, 9.6, 22.6]: m.bar(x, 1.6, -8, x + 1.4, 30, 6, OAK)
	m.block(-8, 30, -8, 24, 31.8, 6.6, OAK, 0.5)
	# left: a rail with long and short things, a shelf for shoes
	m.mat = PLATE
	m.drum(Vector3(1.5, 26.6, -1), Vector3(1, 0, 0), 0.45, 16.4, 6, BRASS)
	for q in [[-5.8, 17.0, 2.0, NAVY], [-3.2, 15.5, 1.8, SAND], [-0.8, 18.5, 2.1, RED], [2.0, 13.0, 1.7, PALE], [4.3, 16.5, 2.0, MOSS]]: _hang(m, q[0], 26, q[1], q[2], -1, q[3], 3.6, true)
	for q in [[-5.6, WALNUT], [-3.4, WALNUT], [0.4, BLACK], [2.6, BLACK], [5.6, RED]]: _shoe(m, q[0], 1.6, 1.6, q[1])
	# right: shelves with folded clothes, a hat and two drawers
	m.mat = WOOD
	for y in [10.0, 17.0, 23.6]: m.bar(11, y, -7.2, 22.6, y + 1, 5.4, OAK)
	for y in [1.8, 6.0]:
		m.bar(11.2, y, -7, 22.4, y + 3.8, 5.6, WALNUT)
		m.bar(15.6, y + 1.6, 5.6, 18, y + 2.3, 6.2, BRASS)
	m.mat = CLOTH
	for q in [[11.8, 11, 4, [NAVY, PALE, SAND]], [17.4, 11, 4, [MOSS, RED]], [12, 18, 4.2, [PLUM, PALE]]]:
		for i in q[3].size(): m.bar(q[0] + i * 0.15, q[1] + i * 1.5, -4, q[0] + q[2] - i * 0.1, q[1] + i * 1.5 + 1.4, 3.4 - i * 0.2, q[3][i])
	m.post(19.4, 18, 0, 2.8, 0.6, SAND, 8)
	m.post(19.4, 18.6, 0, 1.6, 2, SAND, 6, 1.4)
	m.mat = PLATE
	m.bar(12.4, 24.6, -4, 21, 28.4, 3, Color("8a5a3c")) # a suitcase
	for x in [14.2, 18.4]: m.bar(x, 24.5, 2.8, x + 0.8, 28.5, 3.3, BRASS)
	m.light(-6.4, 29.6, 3.6, 9.4, 30, 4.6, WARM)
	m.light(11.2, 29.6, 3.6, 22.4, 30, 4.6, WARM)

func suit_locker(m: Models.Maker) -> void:
	m.block(-7.8, 0, -7.8, 7.8, 31.6, 4.6, MID, 0.8)
	m.bar(-6, 2.6, 4.4, 6, 28.6, 4.7, Color("1c2634"))
	for x in [-1, 1]:
		m.block(x * 7.8, 0.6, 4.4, x * 5.4, 31, 7, L, 0.6)
		m.light(x * 5.4, 4, 5, x * 5.0, 27.4, 5.6, BLUE)
	m.block(-7.8, 28, 4.4, 7.8, 31.6, 7, L, 0.6)
	m.block(-7.8, 0, 4.4, 7.8, 3.2, 7, L, 0.6)
	m.bar(-7.85, 21, 4, -5.6, 22.4, 7.1, ORANGE)
	m.bar(7.85, 21, 4, 5.6, 22.4, 7.1, ORANGE)
	m.light(-2, 29.4, 7, 2, 30.2, 7.1, BLUE)
	# the suit behind the opening
	m.mat = CLOTH
	m.soft(-3, 12.6, 4.6, 3, 20.4, 6.4, PALE, 0.7)
	for x in [-1, 1]:
		m.soft(x * 4.6, 12, 4.6, x * 3.1, 20, 6, PALE, 0.5)
		m.soft(x * 2.8, 4, 4.6, x * 0.3, 12.6, 6.2, PALE, 0.5)
		m.soft(x * 2.9, 3.2, 4.6, x * 0.3, 5.6, 6.8, DARK, 0.4)
	m.mat = PLATE
	m.block(-1.7, 15, 6.2, 1.7, 17.6, 6.9, DARK, 0.2)
	m.light(-1.1, 16.4, 6.9, -0.3, 17, 7, BLUE)
	m.bar(0.3, 16.4, 6.8, 1.1, 17, 7, ORANGE)
	m.block(-2.6, 20.8, 4.6, 2.6, 26, 6.6, PALE, 1.0)
	m.block(-1.9, 21.8, 6.4, 1.9, 24.8, 7, PANE, 0.4)

func clothes_rail(m: Models.Maker) -> void:
	for x in [-1, 1]:
		m.block(x * 7.2, 1.4, -4.6, x * 6.2, 2.6, 4.6, DARK, 0.2)
		for z in [-1, 1]: m.drum(Vector3(x * 6.7, 0.8, z * 4), Vector3(1, 0, 0), 0.8, 0.8, 6, BLACK)
		m.post(x * 6.7, 2.6, 0, 0.5, 23, STEEL, 6)
	m.drum(Vector3(0, 25.4, 0), Vector3(1, 0, 0), 0.5, 14.4, 6, STEEL)
	m.mat = WOOD
	m.block(-6.2, 3, -4, 6.2, 4, 4, OAK, 0.2)
	for q in [[-5.4, 15.5, 1.9, ORANGE], [-3.0, 17.5, 2.0, NAVY], [-0.6, 13.0, 1.8, PALE], [1.7, 18.0, 2.0, RED], [4.1, 14.5, 1.8, MOSS]]: _hang(m, q[0], 24.8, q[1], q[2], 0, q[3], 4)
	_shoe(m, -4.6, 4, 0.4, WALNUT)
	_shoe(m, -2.4, 4, 0.4, WALNUT)
	m.mat = PLAIN
	m.block(1.4, 4, -2.4, 5.4, 6.4, 2.4, SAND, 0.3)

func vanity_table(m: Models.Maker) -> void:
	m.mat = PLAIN
	_legs(m, 7, 5.8, 9, 1.4, BRASS)
	m.block(-7.4, 6.8, -6.6, 7.4, 10.8, 6, PALE, 0.4)
	m.block(-8, 10.8, -7, 8, 12, 7, L, 0.4)
	m.mat = PLATE
	m.block(-5.6, 7.4, 5.8, 5.6, 10.2, 6.5, L, 0.3)
	m.bar(-1.4, 8.6, 6.5, 1.4, 9.2, 7, BRASS)
	m.block(-6.6, 13, -6.8, 6.6, 28.6, -5.4, PALE, 0.7)
	m.bar(-2, 12, -6.6, 2, 13, -5.4, BRASS)
	_mirror(m, -4.8, 14.8, 4.8, 26.8, -5.1)
	for y in [15.2, 18.9, 22.6, 26.3]: for x in [-5.7, 5.7]: m.light(x - 0.6, y - 0.6, -5.4, x + 0.6, y + 0.6, -4.6, WARM)
	for x in [-3.2, 0, 3.2]: m.light(x - 0.6, 27.2, -5.4, x + 0.6, 28.3, -4.6, WARM)
	m.mat = PLAIN # small things on top
	m.post(-5.4, 12, 0, 0.9, 2.2, Color("c9607a"), 6)
	m.post(-5.4, 14.2, 0, 0.4, 0.9, BRASS, 5)
	m.post(-3.2, 12, 2, 0.7, 1.6, Color("6fb0c8"), 6)
	m.block(3, 12, -0.6, 6.4, 13.6, 2.4, PLUM, 0.3)

func standing_mirror(m: Models.Maker) -> void:
	m.mat = WOOD
	for x in [-1, 1]:
		m.block(x * 6.2, 0, -4, x * 4.8, 1.4, 4, WALNUT, 0.3)
		m.bar(x * 6, 1.4, -0.7, x * 5, 20, 0.7, WALNUT)
		m.mat = PLATE
		m.drum(Vector3(x * 5.4, 18, 0), Vector3(1, 0, 0), 0.9, 1.8, 6, BRASS)
		m.mat = WOOD
	m.block(-4.8, 2.4, -0.9, 4.8, 28.6, 0.7, OAK, 0.5)
	m.block(-3, 28.4, -0.8, 3, 29.8, 0.6, OAK, 0.4)
	_mirror(m, -3.7, 3.6, 3.7, 27.4, 1.0)

func wall_mirror(m: Models.Maker) -> void:
	m.drum(Vector3(0, 8, -7.5), Vector3(0, 0, 1), 6.4, 1, 14, BRASS)
	m.mat = PLAIN
	m.drum(Vector3(0, 8, -6.9), Vector3(0, 0, 1), 5.4, 0.3, 14, GLASS1)
	for q in [[-3.4, -1.2, GLASS2], [0.2, 1.0, GLASS2], [-2.8, -2.0, GLASS3]]:
		var z := -6.68 if q[2] == GLASS3 else -6.72
		m.face([Vector3(-4.1, 7 + q[0], z), Vector3(4.1, 7 + q[0] + 4, z), Vector3(4.1, 7 + q[1] + 4, z), Vector3(-4.1, 7 + q[1], z)], Vector3(0, 0, 1), q[2])
