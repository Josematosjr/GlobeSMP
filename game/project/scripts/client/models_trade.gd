extends "res://scripts/client/models_home.gd"
## Market stalls, signs, crates and the tools of the trades. The list is in design/tools/make_market.py.

const RED := Color("b8403c")
const CREAM := Color("eee3cc")
const NAVY := Color("365fa6")
const LEATHER := Color("8a4a32")
const IRON := Color("565c68")
const GOLD := Color("f0b93c")

# ---------------------------------------------------------------- the stall itself
## One block of striped cloth. Where no other awning follows there is a hem of small flags, and at corners a post.
func awning(m: Models.Maker) -> void:
	m.mat = CLOTH
	for i in 4:
		m.tint = 1 if i % 2 == 0 else 0
		m.bar(-8 + i * 4, 11.6, -8, -4 + i * 4, 12.8, 8, W if i % 2 == 0 else CREAM)
	for q in [["back", -1], ["front", 1]]:
		m.part("", q[0])
		for i in 4:
			m.tint = 1 if i % 2 == 0 else 0
			var col := Color(0.9, 0.9, 0.9) if i % 2 == 0 else CREAM.darkened(0.08)
			var x := -8.0 + i * 4
			m.bar(x, 9.2, q[1] * 8.0, x + 4, 11.6, q[1] * 7.4, col)
			m.bar(x + 0.8, 8.0, q[1] * 7.95, x + 3.2, 9.2, q[1] * 7.45, col)
	for q in [["left", -1], ["right", 1]]:
		m.part("", q[0])
		m.tint = 1
		m.bar(q[1] * 7.98, 9.2, -7.4, q[1] * 7.4, 11.6, 7.4, Color(0.84, 0.84, 0.84))
		for i in 4: m.bar(q[1] * 7.95, 8.0, -7.2 + i * 4, q[1] * 7.45, 9.2, -4.8 + i * 4, Color(0.84, 0.84, 0.84))
	m.tint = 0
	m.mat = WOOD
	for q in ["left back", "right back", "left front", "right front"]: # over the fence below it, or a hanging frame
		m.part("", q)
		m.bar(-1.6, 0, -1.6, 1.6, 11.6, 1.6, WALNUT)

func market_counter(m: Models.Maker) -> void:
	m.mat = WOOD
	m.bar(-8, 0, -5.6, 8, 1.2, 5.6, BLACK)
	m.bar(-8, 1.2, -6, 8, 12.8, 6, WALNUT)
	m.block(-8, 12.8, -7, 8, 14.8, 7, OAK, 0.0)
	for i in 4: m.bar(-7.6 + i * 4, 2, 6, -4.4 + i * 4, 12, 6.5, Color("946a42"))
	m.bar(-8, 10.4, 6.5, 8, 11.4, 6.9, OAK)
	m.bar(-8, 2.6, 6.5, 8, 3.6, 6.9, OAK)
	for q in [["left", -1], ["right", 1]]:
		m.part("", q[0])
		m.bar(q[1] * 8, 0, -6.4, q[1] * 6.6, 12.8, 7.1, OAK)

## Somebody's own shop: a cloth over the front, a box for the coins and a slate for the prices.
func trade_counter(m: Models.Maker) -> void:
	m.mat = WOOD
	m.bar(-7.8, 0, -5.6, 7.8, 1.2, 5.6, BLACK)
	m.bar(-8, 1.2, -6, 8, 12.8, 6, WALNUT)
	m.block(-8, 12.8, -7, 8, 14.8, 7, OAK, 0.0)
	for x in [-1, 1]: m.bar(x * 8, 0, 6, x * 6.4, 12.8, 7, OAK)
	m.bar(-6.4, 1.2, 6, 6.4, 2.4, 6.8, OAK)
	m.mat = PLAIN
	for i in 8: # the cloth, in stripes, with a hem that hangs in points
		var col := Color("d8493f") if i % 2 == 0 else Color("f4ead6")
		m.bar(-4.8 + i * 1.2, 14.8, -7.1, -3.6 + i * 1.2, 15.1, 7.2, col)
		m.bar(-4.8 + i * 1.2, 6.6 if i % 2 == 0 else 7.6, 7.0, -3.6 + i * 1.2, 15.1, 7.4, col)
	m.mat = PLATE
	m.block(5, 14.8, -5.4, 7.6, 17, -2.6, Color("caa24a"), 0.3)
	m.bar(5.8, 17, -4.4, 6.8, 17.25, -3.6, BLACK)
	m.mat = WOOD
	m.slab(Vector3(-7.4, 14.8, -4.6), Vector3(-5.2, 14.8, -5.6), 0.3, Vector3(-7.4, 18.4, -5.4), Vector3(-5.2, 18.4, -6.4), 0.3, Color("2b2f3a"), Vector3(0.4, 0, 1))

# ---------------------------------------------------------------- tools of the trades
func anvil(m: Models.Maker) -> void:
	m.mat = WOOD
	m.post(0, 0, 0, 5.4, 5, WALNUT, 10)
	m.mat = PLATE
	m.drum(Vector3(0, 3.6, 0), Vector3.UP, 5.6, 0.7, 10, DARK)
	m.block(-4.4, 5, -3.6, 4.4, 6.6, 3.6, IRON, 0.5)
	m.block(-2.4, 6.6, -2.4, 2.4, 9.6, 2.4, IRON, 0.4)
	m.block(-4.6, 9.6, -3.4, 5, 13.6, 3.4, IRON, 0.5)
	m.bar(-4.2, 13.5, -3, 4.6, 13.8, 3, STEEL)
	m.drum(Vector3(-6.3, 12, 0), Vector3(-1, 0, 0), 1.8, 3.6, 8, IRON, 0.5)
	m.block(5, 11.6, -2.6, 7.2, 13.6, 2.6, IRON, 0.3)
	m.mat = WOOD # the hammer that was left on it
	m.bar(0.4, 13.9, -0.5, 6.4, 14.7, 0.4, OAK)
	m.mat = PLATE
	m.block(-1.4, 13.8, -1.8, 0.6, 15.4, 1.8, STEEL, 0.3)

func grindstone(m: Models.Maker) -> void:
	m.mat = WOOD
	for x in [-1, 1]:
		for z in [-1, 1]: m.slab(Vector3(x * 4.6 - 0.7, 0, z * 5.6), Vector3(x * 4.6 + 0.7, 0, z * 5.6), 0.6, Vector3(x * 4.6 - 0.7, 8, 0), Vector3(x * 4.6 + 0.7, 8, 0), 0.6, WALNUT, Vector3(0, 0, 1))
		m.bar(x * 5.4, 7, -1.4, x * 3.8, 9.4, 1.4, OAK)
	m.mat = PLAIN
	m.drum(Vector3(0, 8.6, 0), Vector3.RIGHT, 5.6, 3.6, 12, MID)
	m.drum(Vector3(0, 8.6, 0), Vector3.RIGHT, 4.2, 4, 12, L)
	m.mat = PLATE
	m.drum(Vector3(0, 8.6, 0), Vector3.RIGHT, 0.7, 13, 6, STEEL)
	m.bar(6.2, 4.8, -0.5, 7, 9.2, 0.5, STEEL)
	m.bar(6.4, 4.4, -0.7, 8, 5.6, 0.7, WALNUT)

func barber_chair(m: Models.Maker) -> void:
	m.post(0, 0, 0, 5.4, 1, DARK, 10)
	m.post(0, 1, 0, 1.6, 5, STEEL, 8)
	m.drum(Vector3(0, 2.6, 0), Vector3.UP, 2.4, 1, 8, BRASS)
	m.block(-6, 5.8, -5.4, 6, 7.2, 6, L, 0.4)
	m.mat = CLOTH
	m.soft(-5.4, 7, -4.8, 5.4, 9.4, 6, RED, 0.9)
	m.soft(-5.4, 9, -7, 5.4, 18, -4.6, RED, 0.9)
	m.soft(-3.2, 18.8, -6.8, 3.2, 21.6, -4.8, RED, 0.8)
	m.mat = PLATE
	m.bar(-0.8, 17.8, -6.4, 0.8, 19, -5.4, STEEL)
	for x in [-1, 1]:
		m.bar(x * 6.6, 7, -3.4, x * 5.8, 12, -2.4, STEEL)
		m.block(x * 7, 12, -5, x * 5.4, 13.4, 3.4, LEATHER, 0.4)
	m.block(-3.6, 1.4, 5.6, 3.6, 2.4, 7.8, STEEL, 0.3)
	m.bar(-0.7, 2, 3, 0.7, 6, 6, STEEL)

func barber_pole(m: Models.Maker) -> void:
	m.post(0, 0, 0, 3.4, 1.2, DARK, 8)
	m.post(0, 1.2, 0, 1.2, 6, STEEL, 6)
	m.post(0, 7, 0, 3.2, 1.4, BRASS, 10)
	for i in 5: # turns of colour
		for k in 6:
			var a := k * TAU / 6 + i * 0.42
			var b := a + TAU / 6
			var col: Color = [RED, PALE, NAVY, PALE, RED, PALE][k]
			var y := 8.4 + i * 2.4
			var p := [Vector3(sin(a) * 2.6, y, cos(a) * 2.6), Vector3(sin(b) * 2.6, y, cos(b) * 2.6), Vector3(sin(b + 0.42) * 2.6, y + 2.4, cos(b + 0.42) * 2.6), Vector3(sin(a + 0.42) * 2.6, y + 2.4, cos(a + 0.42) * 2.6)]
			m.face([p[0], p[1], p[2]], Vector3(sin((a + b) * 0.5), 0, cos((a + b) * 0.5)), col, Hull.GLOW)
			m.face([p[0], p[2], p[3]], Vector3(sin((a + b) * 0.5 + 0.42), 0, cos((a + b) * 0.5 + 0.42)), col, Hull.GLOW)
	m.post(0, 20.4, 0, 3.2, 1.2, BRASS, 10)
	m.post(0, 21.6, 0, 2, 2, BRASS, 8, 0.7)

func tailor_dummy(m: Models.Maker) -> void:
	m.post(0, 0, 0, 4.2, 1, WALNUT, 8)
	m.post(0, 1, 0, 0.7, 8, BRASS, 6)
	m.mat = CLOTH
	m.soft(-3.6, 8.4, -2.4, 3.6, 12, 2.4, Color("5a4a8a"), 1.0)
	m.soft(-3, 11.6, -2, 3, 15, 2, Color("5a4a8a"), 0.8)
	m.soft(-4.2, 14.6, -2.5, 4.2, 20, 2.5, Color("5a4a8a"), 1.1)
	m.bar(-4.5, 17.6, 1.4, -2.2, 20.3, 2.8, GOLD)
	m.bar(4.5, 17.6, 1.4, 2.2, 20.3, 2.8, GOLD)
	m.bar(-3.2, 12.4, -2.2, 3.2, 13.4, 2.2, GOLD)
	m.mat = WOOD
	m.post(0, 20, 0, 1.5, 1.6, OAK, 8)
	m.post(0, 21.6, 0, 1.9, 0.9, WALNUT, 8, 1.2)
	m.mat = PLAIN
	m.bar(-0.6, 15, 2.5, 0.4, 19.6, 2.9, GOLD.lightened(0.3)) # a tape measure
	m.bar(-4.4, 20, -0.4, 4.4, 20.4, 0.6, GOLD.lightened(0.3))

func cloth_shelf(m: Models.Maker) -> void:
	m.mat = WOOD
	m.bar(-8, 0, -8, 8, 30, -7, WALNUT)
	for x in [-1, 1]: m.bar(x * 8, 0, -7, x * 7, 30, 1, WALNUT)
	for y in [0.0, 9.4, 18.8, 28.6]: m.bar(-7.8, y, -7, 7.8, y + 1.4, 1, OAK)
	m.mat = CLOTH
	var cols := [RED, GOLD, NAVY, Color("4d8449"), Color("74509e"), CREAM, Color("de7a30"), Color("36949c"), Color("e294ae")]
	for i in 3:
		for k in 3:
			var x := -4.6 + k * 4.6
			var y: float = [1.4, 10.8, 20.2][i]
			m.drum(Vector3(x, y + 2.1, -2.8), Vector3(0, 0, 1), 2.1, 7.6, 7, cols[(i * 3 + k * 2) % 9])
			if k < 2: m.drum(Vector3(x + 2.3, y + 5.4, -2.8), Vector3(0, 0, 1), 1.7, 7, 6, cols[(i * 4 + k + 4) % 9])

func keg(m: Models.Maker) -> void:
	m.mat = WOOD
	for z in [-5, 4]: m.bar(-6, 0, z, 6, 2.6, z + 1.6, WALNUT)
	m.drum(Vector3(0, 8.2, 0), Vector3(0, 0, 1), 6.6, 13.6, 12, Color("9a6a3c"))
	m.drum(Vector3(0, 8.2, 7), Vector3(0, 0, 1), 5.4, 0.5, 12, OAK)
	m.mat = PLATE
	for z in [-5.4, 0, 5.4]: m.drum(Vector3(0, 8.2, z), Vector3(0, 0, 1), 7, 1, 12, IRON)
	m.drum(Vector3(0, 5, 8), Vector3(0, 0, 1), 0.7, 2.2, 6, BRASS)
	m.bar(-0.4, 5, 8.2, 0.4, 7, 8.9, BRASS)

func tool_rack(m: Models.Maker) -> void:
	m.mat = WOOD
	for y in [3, 11]: m.bar(-7.6, y, -8, 7.6, y + 1.8, -7, WALNUT)
	m.bar(-5.4, 3.2, -6.8, -4.4, 12.6, -5.9, OAK) # hammer
	m.bar(-0.9, 2.4, -6.8, 0.1, 9, -5.9, OAK) # saw
	m.bar(4, 2.4, -6.8, 5, 10.4, -5.9, OAK) # axe
	m.mat = PLATE
	m.block(-6.8, 11.6, -7, -3, 14, -5.4, STEEL, 0.3)
	m.bar(-2.2, 8.6, -6.6, 1.6, 14.6, -6.1, STEEL)
	m.block(3.2, 10, -6.9, 7.2, 14, -5.8, STEEL, 0.3)

# ---------------------------------------------------------------- goods
func _crate(m: Models.Maker, col := OAK) -> void:
	m.mat = WOOD
	m.bar(-6.6, 0, -5.6, 6.6, 1, 5.6, col.darkened(0.3))
	for z in [-1, 1]: for y in [0.6, 3.6]: m.bar(-7, y, z * 6, 7, y + 2.4, z * 5.2, col)
	for x in [-1, 1]: for y in [0.6, 3.6]: m.bar(x * 7, y, -5.2, x * 6.2, y + 2.4, 5.2, col.darkened(0.12))
	m.bar(-6.2, 1, -5.2, 6.2, 4.4, 5.2, col.darkened(0.5))
func _basket(m: Models.Maker) -> void:
	m.mat = WOOD
	m.block(-6.4, 0, -5.4, 6.4, 4.6, 5.4, Color("b98a4c"), 1.4)
	m.bar(-7, 4, -6, 7, 5.4, -5, Color("9a6f38"))
	m.bar(-7, 4, 5, 7, 5.4, 6, Color("9a6f38"))
	for x in [-1, 1]: m.bar(x * 7, 4, -5, x * 6, 5.4, 5, Color("9a6f38"))
func goods_fruit(m: Models.Maker) -> void:
	_crate(m)
	m.mat = PLAIN
	for i in 9: m.soft(-5.9 + (i % 3) * 4.1, 4.2 + (i % 2) * 0.4, -5.0 + int(i / 3.0) * 3.4, -2.3 + (i % 3) * 4.1, 7.4 + (i % 2) * 0.4, -1.6 + int(i / 3.0) * 3.4, [Color("c8392f"), Color("d9562f"), Color("8fb43a")][(i * 2 + int(i / 3.0)) % 3], 0.9)
	for q in [[-1.6, -1.4], [1.7, 1.2]]: m.soft(q[0] - 1.4, 6.8, q[1] - 1.4, q[0] + 1.4, 9.4, q[1] + 1.4, Color("d8433a"), 0.8)
func goods_bread(m: Models.Maker) -> void:
	_basket(m)
	m.mat = PLAIN
	for i in 4: m.soft(-6 + i * 3, 4, -4.6, -3.2 + i * 3, 7.4 + (i % 2) * 0.5, 4.6, Color("c98f4a").lightened(0.08 * (i % 2)), 1.0)
	for i in 3: m.soft(-4.4, 7.4, -3.8 + i * 2.8, 4.4, 9.6, -1.4 + i * 2.8, Color("b9773a"), 0.9)
func goods_fish(m: Models.Maker) -> void:
	_crate(m, Color("7d96a6"))
	m.mat = PLAIN
	m.bar(-6, 4.4, -5, 6, 5.4, 5, Color("dcecf4"))
	for i in 5:
		var x := -4.8 + i * 2.4
		m.soft(x - 1, 5.2, -3.6 + (i % 2), x + 1, 6.9, 2.4 + (i % 2), [Color("6f9cb8"), Color("e08a5a"), Color("8fb0c4")][i % 3], 0.6)
		m.bar(x - 1.2, 5.6, -5 + (i % 2), x + 1.2, 6.4, -3.6 + (i % 2), Color("5b86a4"))
		m.bar(x - 1.05, 6.2, 1.2 + (i % 2), x + 1.05, 6.7, 1.8 + (i % 2), BLACK)
func goods_greens(m: Models.Maker) -> void:
	_crate(m)
	m.mat = PLAIN
	for i in 4: m.soft(-6 + i * 1.7, 4.4, -4.8, -4.5 + i * 1.7, 6.2 + (i % 2) * 0.6, 3.4, Color("e07a2c"), 0.5)
	for i in 4: m.bar(-5.9 + i * 1.7, 5, 3.2, -4.7 + i * 1.7, 6.6, 5, LEAF)
	for q in [[3.2, -2.6], [3.6, 2.2]]: m.soft(q[0] - 2.4, 4.2, q[1] - 2.3, q[0] + 2.4, 8.6, q[1] + 2.3, Color("7fbf4d"), 1.4)
	m.soft(-1.6, 6.2, -2, 1.4, 8.4, 0.8, Color("c9a46a"), 0.8)
func goods_cloth(m: Models.Maker) -> void:
	_basket(m)
	m.mat = CLOTH
	var cols := [RED, GOLD, Color("4d8449"), NAVY, CREAM, Color("74509e")]
	for i in 6: m.block(-5.6 + (i % 3) * 3.8, 4 + int(i / 3.0) * 1.9, -4.4, -2.1 + (i % 3) * 3.8, 6.4 + int(i / 3.0) * 1.9, 4.4, cols[i], 0.4)
func goods_ore(m: Models.Maker) -> void:
	_crate(m, WALNUT)
	m.mat = PLAIN
	for i in 7:
		var x := -4.6 + (i % 3) * 4.4 + (i % 2) * 0.6
		var z := -3.4 + int(i / 3.0) * 3.2
		m.block(x - 2, 4, z - 1.7, x + 2, 6.8 + (i % 3) * 0.7, z + 1.7, MID.darkened(0.12 * (i % 2)), 1.0)
		m.bar(x - 0.8, 6.6 + (i % 3) * 0.7, z - 0.7, x + 0.6, 7.2 + (i % 3) * 0.7, z + 0.7, [ORANGE, GOLD, Color("d9a066")][i % 3])
func goods_gems(m: Models.Maker) -> void:
	m.mat = WOOD
	m.block(-7, 0, -5.6, 7, 2, 5.6, WALNUT, 0.4)
	m.mat = CLOTH
	m.bar(-6.2, 2, -4.8, 6.2, 2.6, 4.8, Color("3a2d5a"))
	m.mat = PLAIN
	for i in 8: m.drum(Vector3(-4.6 + (i % 4) * 3.05, 3.4, -2.3 + int(i / 4.0) * 4.6), Vector3.UP, 1.2, 1.6, 6, [Color("e0405a"), Color("4f8fff"), Color("4fd08a"), Color("f2f6ff"), Color("ffb84a"), Color("b07aff")][i % 6], 0.6)
func goods_parts(m: Models.Maker) -> void:
	_crate(m, Color("8b93a0"))
	m.mat = PLATE
	for i in 3: m.drum(Vector3(-4 + i * 4, 6, -2.4), Vector3(0, 0, 1), 1.9, 2.4, 8, [Color("cf7a3a"), STEEL, Color("cf7a3a")][i])
	m.block(-5, 4.4, 0.6, -0.4, 7.6, 4.6, Color("36949c"), 0.4)
	m.post(3, 4.4, 2.6, 2.2, 3, GOLD, 8)
	m.light(-3.6, 7.6, 1.8, -1.8, 7.9, 3.4, BLUE)
func goods_flowers(m: Models.Maker) -> void:
	m.post(0, 0, 0, 4, 6, STEEL, 10, 4.8)
	m.mat = PLAIN
	for i in 9:
		var a := i * 2.4
		var r := 0.4 + 0.45 * i
		var x := cos(a) * r
		var z := sin(a) * r
		var h := 11.5 - r * 0.7
		m.bar(x - 0.2, 5.6, z - 0.2, x + 0.2, h, z + 0.2, LEAF)
		m.soft(x - 1.3, h - 0.4, z - 1.3, x + 1.3, h + 1.7, z + 1.3, [Color("e294ae"), Color("f2d34a"), Color("b0508c"), PALE, Color("e0603a")][i % 5], 0.7)
func goods_books(m: Models.Maker) -> void:
	_crate(m)
	m.mat = PLAIN
	for i in 6:
		var x := -5.6 + i * 1.95
		m.bar(x, 3, -3.6, x + 1.7, 8.4 + (i * 7 % 3) * 0.5, 3.6, [RED, NAVY, Color("4d8449"), GOLD, Color("74509e"), LEATHER][i])
		m.bar(x + 0.3, 8.2, -3.2, x + 1.4, 8.6 + (i * 7 % 3) * 0.5, 3.4, PALE)

# ---------------------------------------------------------------- signs: an arm from the wall behind, the board hangs below it
func _sign(m: Models.Maker, col := WALNUT) -> void:
	m.mat = PLATE
	m.bar(-0.5, 13.8, -8, 0.5, 14.8, 7.4, IRON)
	m.block(-1.4, 11.6, -8, 1.4, 15.6, -7.2, IRON, 0.2)
	m.bar(-0.3, 10, -8, 0.3, 14, -7.4, IRON)
	for z in [-4.4, 5.6]: m.bar(-0.2, 12, z - 0.2, 0.2, 14, z + 0.2, IRON)
	m.mat = WOOD
	m.block(-0.8, 0.4, -5.8, 0.8, 12.2, 7, col, 0.3)
	m.bar(-1.1, 11.2, -6, 1.1, 12.4, 7.2, OAK)
	m.bar(-1.1, 0.2, -6, 1.1, 1.4, 7.2, OAK)
	m.mat = PLAIN
## A picture on both sides of the board: boxes [z0, y0, z1, y1, colour], as seen from the left.
func _draw(m: Models.Maker, list: Array) -> void:
	for q in list: for s in [-1, 1]: m.bar(s * 0.8, q[1], q[0], s * 1.3, q[3], q[2], q[4])
func sign_bread(m: Models.Maker) -> void:
	_sign(m)
	_draw(m, [[-4, 4, 5.2, 8.4, Color("d99c50")], [-3, 8.4, 4.2, 9.4, Color("e8b468")], [-2, 5.4, -1.2, 9, Color("f4d494")], [0.6, 5.4, 1.4, 9, Color("f4d494")], [3, 5.4, 3.8, 9, Color("f4d494")]])
func sign_mug(m: Models.Maker) -> void:
	_sign(m)
	_draw(m, [[-3, 2.6, 2.4, 7.8, GOLD], [-3.6, 7.8, 3, 9.8, PALE], [2.4, 6.6, 4.4, 7.6, L], [3.6, 3.8, 4.6, 7.6, L], [2.4, 3.6, 4.4, 4.6, L]])
func sign_anvil(m: Models.Maker) -> void:
	_sign(m)
	_draw(m, [[-4, 7, 4.6, 9.4, STEEL], [-1.4, 4.4, 2.2, 7, STEEL], [-3, 2.8, 3.8, 4.4, STEEL], [-5, 7.8, -4, 9.2, STEEL]])
func sign_needle(m: Models.Maker) -> void:
	_sign(m)
	_draw(m, [[-3.6, 3, 0.4, 9.4, RED], [-4.2, 2.6, 1, 3.6, CREAM], [-4.2, 8.8, 1, 9.8, CREAM], [2.4, 2.6, 3.1, 9.8, L], [0.4, 5, 2.4, 5.6, RED]])
func sign_scissors(m: Models.Maker) -> void:
	_sign(m)
	_draw(m, [[-2.6, 6, -1.4, 10, L], [2.4, 6, 3.6, 10, L], [-1.4, 5, 0.2, 7, L], [0.8, 5, 2.4, 7, L], [0, 4.4, 1, 5.6, GOLD], [-2.6, 2.4, 0, 4.6, RED], [1, 2.4, 3.6, 4.6, RED]])
func sign_fish(m: Models.Maker) -> void:
	_sign(m, Color("3f6a84"))
	_draw(m, [[-3.4, 4, 3, 8.6, Color("8fc4de")], [3, 5.2, 4.2, 7.4, Color("8fc4de")], [4.2, 3.6, 5.6, 9, Color("8fc4de")], [-2.4, 6.6, -1.4, 7.6, BLACK]])
func sign_saw(m: Models.Maker) -> void:
	_sign(m)
	_draw(m, [[-4.4, 5, 2.6, 8, L], [-4.4, 4.2, -3.4, 5, L], [-2.4, 4.2, -1.4, 5, L], [-0.4, 4.2, 0.6, 5, L], [1.6, 4.2, 2.6, 5, L], [2.6, 3.8, 5.4, 9, ORANGE]])
func sign_apple(m: Models.Maker) -> void:
	_sign(m)
	_draw(m, [[-2.8, 3, 3.8, 8, Color("d8433a")], [-2, 2.4, 3, 8.6, Color("d8433a")], [0.2, 8.4, 0.9, 10.4, WALNUT.darkened(0.4)], [0.9, 9, 3, 10.2, LEAF]])
func sign_gem(m: Models.Maker) -> void:
	_sign(m, Color("4a3a6a"))
	_draw(m, [[-3, 6.4, 4, 9, Color("8fe0ff")], [-2, 4.8, 3, 6.4, Color("5cc0ee")], [-0.8, 3, 1.8, 4.8, Color("3f9ad0")], [-1.6, 7.4, 0, 8.6, PALE]])
func sign_book(m: Models.Maker) -> void:
	_sign(m)
	_draw(m, [[-4, 3.4, 0.2, 9, PALE], [1, 3.4, 5.2, 9, PALE], [0.2, 3, 1, 8.6, NAVY], [-3.2, 7, -0.6, 7.6, MID], [-3.2, 5.4, -0.6, 6, MID], [1.8, 7, 4.4, 7.6, MID], [1.8, 5.4, 4.4, 6, MID]])
func sign_gear(m: Models.Maker) -> void:
	_sign(m, Color("3a4350"))
	_draw(m, [[-2.2, 3.4, 3.4, 9, GOLD], [-3.4, 5, -2.2, 7.4, GOLD], [3.4, 5, 4.6, 7.4, GOLD], [-0.6, 9, 1.8, 10.2, GOLD], [-0.6, 2.2, 1.8, 3.4, GOLD]])
func sign_pick(m: Models.Maker) -> void:
	_sign(m)
	_draw(m, [[0, 2.4, 1.2, 9.6, OAK], [-3.6, 7.8, 4.8, 9.4, STEEL], [-4.6, 6.2, -3.2, 8.4, STEEL], [4.4, 6.2, 5.8, 8.4, STEEL]])
func sign_coin(m: Models.Maker) -> void:
	_sign(m)
	_draw(m, [[-2.6, 3.4, 3.8, 9.2, GOLD], [-1.8, 2.6, 3, 10, GOLD], [0.2, 4.4, 1, 8.2, Color("a8741c")]])
