extends RefCounted
## Dishes on the table, drawn once for every number of servings left: "lasagna@4" calls lasagna(m, 4). With 0 it is the
## one serving on a plate, see dining.gd. How to draw a shape: Models.Maker. Same language as the furniture: few chunky
## parts with bevelled edges, clear warm colours, one fresh accent.

const L := Color("e6e1d8")
const PALE := Color("f4f1ea")
const STEEL := Color("a9aeb8")
const DARK := Color("3b3a46")
const BOARD := Color("b98a55")
const BOARD2 := Color("8f6238")
const RED := Color("c23a2c")
const RED2 := Color("8f2620")
const SAUCE := Color("b8351f")
const TOMATO := Color("d8432c")
const CHEESE := Color("f4c44f")
const CRUST := Color("d9954a")
const CRUST2 := Color("b56f2e")
const DOUGH := Color("eec984")
const MEAT := Color("8f4a28")
const MEAT2 := Color("6e3520")
const PINK := Color("c9705a")
const GREEN := Color("5f9e42")
const GREEN2 := Color("3f7a38")
const CARROT := Color("ef8a2c")
const POTATO := Color("e3b45c")
const CREAM := Color("fbeef0")
const ROSE := Color("f0a4b4")
const BERRY := Color("d02a4a")
const STAR := Color("f6c62e")
const STAR2 := Color("fbe28a")
const FISH := Color("d98a52")
const FISH2 := Color("f0c08a")
const LEMON := Color("f7dd4a")
const P := Models.PLAIN
const WOOD := Models.WOOD

# ---------------------------------------------------------------- helpers
## A slice of something round, from one angle to the other (in turns of the whole), standing between y0 and y1.
## cut: which of the two cut sides can be seen, 1 the first, 2 the second.
func _slice(m: Models.Maker, a0: float, a1: float, r0: float, r: float, y0: float, y1: float, col: Color, cut := 3, steps := 2, top := true, side := Color.TRANSPARENT, slope := 0.0) -> void:
	var at := func(a: float, q: float, y: float) -> Vector3: return Vector3(sin(a * TAU) * q, y, cos(a * TAU) * q)
	var wall := col if side == Color.TRANSPARENT else side
	for i in steps:
		var a: float = lerpf(a0, a1, float(i) / steps)
		var b: float = lerpf(a0, a1, float(i + 1) / steps)
		if top: m.face([at.call(a, r0, y1), at.call(b, r0, y1), at.call(b, r, y1 - slope), at.call(a, r, y1 - slope)] if r0 > 0.01 else [Vector3(0, y1, 0), at.call(b, r, y1 - slope), at.call(a, r, y1 - slope)], Vector3.UP, col)
		m.face([at.call(a, r, y0), at.call(b, r, y0), at.call(b, r, y1 - slope), at.call(a, r, y1 - slope)], at.call((a + b) * 0.5, 1.0, 0.0), col.darkened(0.08) if side == Color.TRANSPARENT else side)
	if cut & 1: m.face([at.call(a0, r0, y0), at.call(a0, r, y0), at.call(a0, r, y1 - slope), at.call(a0, r0, y1)], at.call(a0 - 0.25, 1.0, 0.0), wall)
	if cut & 2: m.face([at.call(a1, r0, y0), at.call(a1, r, y0), at.call(a1, r, y1 - slope), at.call(a1, r0, y1)], at.call(a1 + 0.25, 1.0, 0.0), wall)

## Where on a round dish something lies.
func _at(a: float, r: float) -> Vector2: return Vector2(sin(a * TAU) * r, cos(a * TAU) * r)

## Which cut sides of slice i are open when n of all are left. They go one after the other from the last.
func _open(i: int, n: int, all: int) -> int: return 0 if n == all else (1 if i == 0 else 0) | (2 if i == n - 1 else 0)

func _spot(m: Models.Maker, x: float, y: float, z: float, w: float, h: float, d: float, col: Color) -> void: m.bar(x - w * 0.5, y, z - d * 0.5, x + w * 0.5, y + h, z + d * 0.5, col)

func _plate(m: Models.Maker, y := 0.0, r := 4.6) -> void:
	m.post(0, y, 0, r * 0.62, 0.4, L, 10)
	m.post(0, y + 0.4, 0, r * 0.7, 0.5, PALE, 10, r)

func _leaf(m: Models.Maker, x: float, y: float, z: float, w := 1.6) -> void: m.bar(x - w * 0.5, y, z - w * 0.35, x + w * 0.5, y + 0.35, z + w * 0.35, GREEN)

# ---------------------------------------------------------------- the table
func table_setting(m: Models.Maker) -> void:
	m.mat = Models.CLOTH
	m.block(-7, 0, -3.4, 7, 0.25, 7, Color("c96a4a"), 0.1)
	m.mat = P
	m.t = Transform3D(Basis(), Vector3(0, 0.25, 1.8))
	_plate(m)
	m.t = Transform3D()
	m.bar(-6.3, 0.25, -1.4, -5.9, 0.55, 4.6, STEEL)
	m.bar(-6.6, 0.25, -2.4, -5.6, 0.55, -1.2, STEEL)
	m.bar(5.7, 0.25, -2.4, 6.3, 0.55, 1.6, STEEL)
	m.bar(5.75, 0.25, 1.6, 6.2, 0.65, 4.6, DARK)
	m.post(4.6, 0.25, -5.6, 1.2, 2.8, Color("5aa6b8"), 8, 1.5)

func meal_plate(m: Models.Maker) -> void:
	m.mat = P
	_plate(m)
	m.post(0, 0.86, 0, 3.1, 0.06, L, 10)

func meal_fork(m: Models.Maker) -> void: # stands on its handle
	m.mat = P
	m.block(-0.35, 0, -0.2, 0.35, 5.6, 0.2, STEEL, 0.1)
	m.block(-1.0, 5.4, -0.2, 1.0, 6.4, 0.2, STEEL, 0.15)
	for x in [-0.8, 0.0, 0.8]: m.bar(x - 0.2, 6.4, -0.15, x + 0.2, 8.4, 0.15, STEEL)

func meal_pot(m: Models.Maker) -> void: # with its lid on
	m.mat = P
	m.post(0, 0, 0, 3.3, 3.8, RED, 10, 3.5)
	m.post(0, 3.8, 0, 3.7, 0.5, RED2, 10)
	m.post(0, 4.3, 0, 3.4, 0.9, RED, 10, 1.6)
	m.post(0, 5.2, 0, 0.7, 0.8, DARK, 6)
	for x in [-1, 1]: m.block(x * 3.2, 2.4, -1, x * 4.8, 3.2, 1, RED2, 0.2)

# ---------------------------------------------------------------- the dishes
func lasagna(m: Models.Maker, n: int) -> void:
	m.mat = P
	var piece := func(x: float, z: float, w: float, d: float, y: float, k: int) -> void:
		if n < 6 and k >= n - 3 or n == 0: # its layers show where it was cut
			for i in 4: m.bar(x, y + i * 0.6, z, x + w, y + 0.6 + i * 0.6, z + d, SAUCE if i % 2 else DOUGH)
		m.block(x, y + 2.4, z, x + w, y + 3.1, z + d, CHEESE, 0.35)
		_spot(m, x + w * (0.3 if k % 2 else 0.68), y + 3.0, z + d * 0.34, 1.3, 0.25, 1.0, CRUST)
		_spot(m, x + w * (0.72 if k % 2 else 0.3), y + 3.0, z + d * 0.7, 1.1, 0.25, 0.8, SAUCE)
	if n == 0: return piece.call(-1.9, -1.9, 3.8, 3.8, 0.9, 0)
	m.block(-7, 0, -5.2, 7, 0.9, 5.2, RED, 0.3)
	m.bar(-6.2, 0.9, -4.4, 6.2, 1.0, 4.4, Color("d99a86"))
	for z in [-1, 1]: m.block(-7, 0.4, z * 5.2, 7, 4.2, z * 4.3, RED, 0.35)
	for x in [-1, 1]:
		m.block(x * 7, 0.4, -5.2, x * 6.1, 4.2, 5.2, RED, 0.35)
		m.block(x * 6.9, 2.6, -2, x * 8, 3.5, 2, RED2, 0.3)
	for i in n: # the back row stays longest
		var x := -6.0 + (i % 3) * 4.03
		piece.call(x, -4.2 if i < 3 else 0.05, 3.9, 4.1, 1.0, i)
	if n < 6:
		m.t = Transform3D(Basis(Vector3.BACK, -0.5) * Basis(Vector3.UP, 0.2), Vector3(4.6, 1.3, 2.0))
		m.bar(-1.3, 0, -1.4, 1.3, 0.35, 1.4, STEEL)
		m.bar(1.2, 0.1, -0.3, 6, 0.5, 0.3, BOARD2)
		m.t = Transform3D()

func pizza(m: Models.Maker, n: int) -> void:
	m.mat = P
	var slice := func(a: float, r: float, y: float, cut: int, k: int) -> void:
		_slice(m, a, a + 0.125, 0.0, r * 0.88, y, y + 0.6, CHEESE, cut, 1, true, DOUGH)
		_slice(m, a, a + 0.125, r * 0.86, r, y, y + 1.1, CRUST, cut, 2, true, CRUST2 if cut == 0 else CRUST, 0.35)
		for q in [[0.036, 0.68], [0.088, 0.5]]:
			var o := _at(a + q[0], r * q[1])
			m.post(o.x, y + 0.6, o.y, r * 0.1, 0.22, TOMATO, 6)
		var g := _at(a + (0.03 if k % 2 else 0.09), r * 0.46)
		_leaf(m, g.x, y + 0.6, g.y, 1.1)
	if n == 0:
		m.t = Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.6, 0, -2.8))
		slice.call(-0.0625, 6.4, 0.9, 3, 0)
		m.t = Transform3D()
		return
	m.mat = WOOD
	m.post(0, 0, 0, 7.5, 0.7, BOARD, 14)
	m.mat = P
	for i in n: slice.call(i * 0.125, 7.0, 0.7, _open(i, n, 8), i)

func berry_cake(m: Models.Maker, n: int) -> void:
	m.mat = P
	var slice := func(a: float, y: float, cut: int) -> void:
		var h := 0.0
		for q in [[1.5, DOUGH], [0.45, BERRY], [1.5, DOUGH]]: # what one sees where it is cut
			if cut: _slice(m, a, a + 0.125, 0.0, 5.0, y + h, y + h + q[0], q[1], cut, 1, false)
			h += q[0]
		_slice(m, a, a + 0.125, 0.0, 5.3, y, y + h + 0.7, CREAM, 0, 2, true, ROSE)
		if cut: _slice(m, a, a + 0.125, 0.0, 5.3, y + h, y + h + 0.7, CREAM, cut, 1, false, CREAM)
		_slice(m, a, a + 0.125, 4.4, 5.6, y + h + 0.6, y + h + 1.2, PALE, cut, 2, true, PALE, 0.2)
		var o := _at(a + 0.0625, 4.0)
		m.post(o.x, y + h + 0.7, o.y, 0.85, 1.3, BERRY, 6, 0.35)
	if n == 0:
		m.t = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.4, 0, -2.4))
		slice.call(-0.0625, 0.9, 3)
		m.t = Transform3D()
		return
	m.post(0, 0, 0, 2.6, 0.5, L, 10)
	m.post(0, 0.5, 0, 1.0, 1.2, L, 8)
	m.post(0, 1.7, 0, 5.4, 0.5, PALE, 12, 6.4)
	for i in n: slice.call(i * 0.125, 2.2, _open(i, n, 8))
	if n == 8: m.post(0, 6.3, 0, 1.0, 1.3, BERRY, 6, 0.4)

func star_tart(m: Models.Maker, n: int) -> void:
	m.mat = P
	var slice := func(a: float, y: float, cut: int) -> void:
		var w := 1.0 / 6
		_slice(m, a, a + w, 0.0, 5.5, y, y + 1.3, STAR, cut, 2, true, DOUGH)
		_slice(m, a, a + w, 5.3, 6.3, y, y + 1.9, CRUST, cut, 3, true, CRUST2, 0.3)
		var o := _at(a + w * 0.5, 3.5)
		for i in 5: # a slice of star fruit
			var g := TAU * i / 5
			m.face([Vector3(o.x, y + 1.62, o.y), Vector3(o.x + sin(g - 0.63) * 0.7, y + 1.62, o.y + cos(g - 0.63) * 0.7), Vector3(o.x + sin(g) * 1.7, y + 1.5, o.y + cos(g) * 1.7), Vector3(o.x + sin(g + 0.63) * 0.7, y + 1.62, o.y + cos(g + 0.63) * 0.7)], Vector3.UP, STAR2)
	if n == 0:
		m.t = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.4, 0, -2.8)) * Transform3D(Basis.from_scale(Vector3(0.95, 1, 0.95)), Vector3.ZERO)
		slice.call(-1.0 / 12, 0.9, 3)
		m.t = Transform3D()
		return
	m.post(0, 0, 0, 6.0, 0.4, STEEL, 12, 6.4)
	for i in n: slice.call(i / 6.0, 0.4, _open(i, n, 6))
	if n == 6: m.post(0, 1.7, 0, 0.8, 0.4, BERRY, 6)

func roast_dinner(m: Models.Maker, n: int) -> void:
	m.mat = P
	var carrot := func(x: float, y: float, z: float, a: float) -> void:
		var was: Transform3D = m.t
		m.t = was * Transform3D(Basis(Vector3.UP, a), Vector3(x, y, z))
		m.block(-1.5, 0, -0.45, 1.3, 0.9, 0.45, CARROT, 0.25)
		m.bar(1.3, 0.3, -0.25, 2.0, 0.6, 0.25, GREEN)
		m.t = was
	if n == 0:
		for i in 2: m.block(-2.4 + i * 1.5, 0.9, -2.3, -1.1 + i * 1.5, 3.2 - i * 0.7, 0.9, MEAT if i == 0 else PINK, 0.3)
		m.block(0.9, 0.9, -1.6, 2.9, 2.5, 0.3, POTATO, 0.5)
		return carrot.call(0.2, 0.9, 2.1, 0.3)
	m.block(-7.4, 0, -4.4, 7.4, 0.5, 4.4, L, 0.2)
	m.block(-8, 0.5, -5.2, 8, 1.1, 5.2, PALE, 0.4)
	for q in [[-6.2, -3.6], [-3, -4.1], [0.6, -4.1], [4, -4.0], [-5.6, 3.7], [5.8, 3.4]]: _leaf(m, q[0], 1.1, q[1], 2.4)
	var long := 1.4 + n * 1.35 # the roast is cut from the right
	m.block(-5.6, 1.1, -2.7, -5.6 + long, 6.0, 2.5, MEAT, 1.2)
	m.block(-5.0, 5.4, -1.7, -5.9 + long, 6.6, 1.5, CRUST2, 0.5)
	for i in mini(n, 4): m.bar(-4.7 + i * 1.7, 6.4, -1.4, -4.2 + i * 1.7, 6.75, 1.2, MEAT2)
	if n < 6:
		m.block(-5.75 + long, 1.5, -2.1, -5.45 + long, 5.4, 1.9, PINK, 0.12)
		m.t = Transform3D(Basis(Vector3.UP, -0.2), Vector3(6.2, 1.1, 0))
		m.bar(-0.35, 0, -4.6, 0.35, 0.35, 0.4, STEEL)
		m.block(-0.45, 0, 0.4, 0.45, 0.7, 3.4, BOARD2, 0.15)
		m.t = Transform3D()
	else: m.block(3.6, 1.1, -1.8, 6.4, 3.4, 0.8, POTATO, 0.6)
	for i in mini(n, 3): m.block(-6.6 + i * 2.9, 1.1, 2.4, -4.5 + i * 2.9, 2.9, 4.3, POTATO if i % 2 else Color("d9a24a"), 0.5)
	for i in mini(n, 3): carrot.call(-4.8 + i * 3.8, 1.1, -3.8, 0.25 - i * 0.2)

func stew_pot(m: Models.Maker, n: int) -> void:
	m.mat = P
	var broth := Color("a85a26")
	var bits := func(y: float, r: float, all: int) -> void:
		for i in all:
			var o := _at(i * 0.29 + 0.05, r * (0.7 if i % 2 else 0.35))
			_spot(m, o.x, y - 0.25, o.y, 1.5, 0.75, 1.3, [CARROT, MEAT, POTATO, GREEN][i % 4])
	if n == 0:
		m.post(0, 0.9, 0, 1.9, 1.9, Color("5aa6b8"), 10, 3.2)
		m.post(0, 2.55, 0, 2.8, 0.3, broth, 10)
		return bits.call(2.95, 2.6, 5)
	m.post(0, 0, 0, 5.2, 0.5, Color("8a6a48"), 10)
	m.drum(Vector3(0, 3.1, 0), Vector3.UP, 5.6, 5.2, 12, DARK, 6.2)
	for i in 12: # the rim, and the inside down to the stew
		_slice(m, i / 12.0, (i + 1) / 12.0, 5.3, 6.5, 5.7, 6.5, Color("4c4b5a"), 0, 1)
		var a := _at(i / 12.0, 5.3)
		var b := _at((i + 1) / 12.0, 5.3)
		m.face([Vector3(a.x, 6.5, a.y), Vector3(b.x, 6.5, b.y), Vector3(b.x, 5.7, b.y), Vector3(a.x, 5.7, a.y)], -Vector3(a.x + b.x, 0, a.y + b.y), DARK)
	m.post(0, 5.72, 0, 5.3, 0.05, broth if n == 4 else broth.darkened(0.12 * (4 - n)), 12)
	bits.call(5.9, 4.6, 2 + n * 2)
	for x in [-1, 1]: m.block(x * 6.0, 4.3, -1.6, x * 7.9, 5.3, 1.6, RED2, 0.3)
	m.t = Transform3D(Basis(Vector3.BACK, -0.45), Vector3(2.4, 5.6, -1.4))
	m.bar(-0.35, 0, -0.35, 0.35, 5.6, 0.35, BOARD)
	m.t = Transform3D()

func fish_platter(m: Models.Maker, n: int) -> void:
	m.mat = P
	var fish := func() -> void: # lies along z, its head at the front
		m.block(-1.15, 0, -2.6, 1.15, 1.5, 2.2, FISH, 0.5)
		m.bar(-0.85, 0.1, 2.0, 0.85, 1.25, 3.6, FISH2)
		m.bar(-1.3, 0.35, -4.2, 1.3, 0.95, -3.1, FISH2)
		m.bar(-0.5, 0.35, -3.2, 0.5, 1.0, -2.4, FISH)
		for i in 2: m.bar(-0.95, 1.46, -1.4 + i * 1.7, 0.95, 1.62, -0.9 + i * 1.7, MEAT)
		for x in [-1, 1]: m.bar(x * 0.75, 0.8, 2.7, x * 0.92, 1.1, 3.0, DARK)
	if n == 0:
		m.t = Transform3D(Basis(Vector3.UP, 0.7) * Basis.from_scale(Vector3.ONE * 0.85), Vector3(0, 0.95, 0))
		fish.call()
		m.t = Transform3D()
		m.post(2.2, 0.95, -1.9, 0.9, 0.4, LEMON, 8)
		return
	m.block(-7.2, 0, -4.4, 7.2, 0.4, 4.4, L, 0.2)
	m.block(-7.8, 0.4, -5.2, 7.8, 0.9, 5.2, Color("7fb6c4"), 0.4)
	m.block(-7.1, 0.9, -4.5, 7.1, 1.0, 4.5, PALE, 0.05)
	for i in 7: _leaf(m, -6 + i * 2, 1.0, -3.6 if i % 2 else 3.4, 2.4)
	for i in n:
		m.t = Transform3D(Basis(Vector3.UP, 0.12 if i % 2 else -0.05), Vector3(-5.3 + i * 3.5, 1.2, 0))
		fish.call()
	m.t = Transform3D()
	for i in 4 - n: # where a fish was
		m.post(5.2 - i * 3.5, 1.0, 0.6, 1.1, 0.35, LEMON, 8)
		m.post(5.2 - i * 3.5, 1.35, 0.6, 0.8, 0.04, Color("fdf3b0"), 8)

func pancakes(m: Models.Maker, n: int) -> void:
	m.mat = P
	var stack := func(all: int, y: float) -> void:
		for i in all:
			var o := _at(i * 0.37, 0.28)
			m.post(o.x, y + i * 0.78, o.y, 3.9, 0.74, CRUST if i % 2 or i == all - 1 else DOUGH, 10, 3.55)
		var top := y + all * 0.78
		m.post(0, top - 0.04, 0, 2.7, 0.16, Color("9c5418"), 8)
		for q in [0.1, 0.42, 0.75]: # syrup runs down
			var d := _at(q, 3.4)
			m.block(d.x - 0.55, top - 1.5, d.y - 0.55, d.x + 0.55, top + 0.08, d.y + 0.55, Color("9c5418"), 0.2)
		m.block(-0.9, top + 0.1, -0.9, 0.9, top + 0.9, 0.9, Color("fbe48a"), 0.25)
	if n == 0:
		m.t = Transform3D(Basis.from_scale(Vector3(0.78, 1, 0.78)), Vector3.ZERO)
		stack.call(2, 0.95)
		m.t = Transform3D()
		return
	_plate(m, 0.0, 6.2)
	stack.call(n * 2 - (1 if n == 4 else 0), 0.9)
	for q in [0.2, 0.55, 0.9]:
		var o := _at(q, 4.9)
		m.post(o.x, 0.9, o.y, 0.55, 0.9, BERRY, 6, 0.3)

func sandwiches(m: Models.Maker, n: int) -> void:
	m.mat = P
	var half := func() -> void: # a triangle that stands on its long side
		var x := -1.5
		for q in [[0.75, DOUGH, 0.0], [0.35, GREEN, 0.25], [0.5, MEAT, 0.0], [0.4, CHEESE, 0.2], [0.35, TOMATO, 0.0], [0.75, DOUGH, 0.0]]:
			var a := [Vector3(x, 0, -2.7 - q[2]), Vector3(x, 0, 2.7 + q[2]), Vector3(x, 3.9 + q[2], 0)]
			var b := a.map(func(v: Vector3) -> Vector3: return v + Vector3(q[0], 0, 0))
			var skin: Color = CRUST if q[1] == DOUGH else q[1]
			m.face(a, Vector3.LEFT, q[1])
			m.face(b, Vector3.RIGHT, q[1])
			m.face([a[1], a[2], b[2], b[1]], Vector3(0, 1, 1), skin)
			m.face([a[0], a[2], b[2], b[0]], Vector3(0, 1, -1), skin)
			x += q[0]
	if n == 0:
		m.t = Transform3D(Basis(Vector3.UP, 0.5) * Basis.from_scale(Vector3.ONE * 0.85), Vector3(0, 0.9, 0))
		half.call()
		m.t = Transform3D()
		return
	m.mat = WOOD
	m.block(-6.6, 0, -4.4, 6.6, 0.9, 4.4, BOARD, 0.3)
	m.block(6.4, 0.1, -1, 7.8, 0.8, 1, BOARD2, 0.2)
	m.mat = P
	for i in n:
		m.t = Transform3D(Basis(Vector3.UP, 0.1 if i % 2 else -0.1), Vector3(-4.7 + i * 3.15, 0.9, 0))
		half.call()
	m.t = Transform3D()
	for i in 4 - n: _leaf(m, 4.7 - i * 3.1, 0.9, 0.5, 1.4)
