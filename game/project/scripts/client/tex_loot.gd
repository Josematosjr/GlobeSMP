class_name TexLoot
## Pictures of the loot chests: a wooden supply crate, an old banded chest and a sealed vault, each closed
## (with a glowing lock) and opened (dark inside, lock gone).

static func draw(l: Dictionary, s: int) -> Image:
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16: for x in 16: im.set_pixel(x, y, _top(l, x, y, s) if l.top else _side(l, x, y, s))
	return im

static func _bevel(x: int, y: int) -> float:
	if y == 0 or x == 0: return 1.22
	return 0.66 if y == 15 or x == 15 else 1.0

static func _wood(c: Color, x: int, y: int, s: int, plank: int) -> Color:
	var k := 0.92 + 0.12 * Tex.h(y / plank, 3, s) + 0.07 * Tex.h(x / 3, y, s)
	return Tex.sh(c, 0.6 if y % plank == plank - 1 else k)

static func _side(l: Dictionary, x: int, y: int, s: int) -> Color:
	var c: Color = l.color
	var trim: Color = l.trim
	var mid := absf(x - 7.5)
	match l.grade:
		"crate":
			var o := _wood(c, x, y, s, 4)
			if x < 2 or x > 13 or y < 2 or y > 13: o = Tex.sh(trim, _bevel(x, y) * (0.95 + 0.1 * Tex.h(x, y, s)))
			elif l.open:
				if y < 7: o = Color(0.07, 0.06, 0.07)
			else:
				if absi(x - y) < 2: o = Tex.sh(trim, 1.15 if x - y == 1 else 0.9)
				if mid < 3 and y in range(6, 10): o = Color("#ffc46b") if mid < 2 and y in [7, 8] else Tex.sh(trim, 0.6)
			return o
		"chest":
			var o := _wood(c, x, y, s, 3)
			if y == 5: o = Tex.sh(c, 0.4)
			if l.open and y in [4, 5, 6]: o = Color(0.06, 0.05, 0.06)
			if x in [2, 3, 12, 13] or y == 15 or y == 0: o = Tex.sh(trim, (0.72 if x in [3, 13] else 0.95) * (0.92 + 0.12 * Tex.h(x, y, s)))
			if mid < 2 and y in range(4, 10):
				o = Tex.sh(trim, 0.55 if y == 9 or mid > 1 else 1.0)
				if not l.open and mid < 1 and y in [6, 7]: o = Color("#fff0b8")
				if l.open and y < 7: o = Color(0.06, 0.05, 0.06)
			return Tex.sh(o, 0.8) if x in [0, 15] else o
	# vault
	var o := Tex.sh(c, _bevel(x, y) * (0.97 + 0.05 * Tex.h(x, y, s)))
	if x in [2, 13] and y in [2, 13]: o = Tex.sh(c, 1.5)
	var d := maxf(mid, absf(y - 7.5))
	if d < 5: o = Tex.sh(c, 0.72)
	if l.open:
		if d < 4: o = Color(0.05, 0.05, 0.08)
	else:
		var q := mid + absf(y - 7.5)
		if q < 4.5: o = trim.lerp(Color("#5ce1ff"), clampf(1.0 - q / 4.0, 0, 1))
		elif d < 4: o = Tex.sh(c, 0.9)
		if (y in [7, 8] and mid > 4.6 and mid < 7) or (x in [7, 8] and absf(y - 7.5) > 4.6 and absf(y - 7.5) < 7): o = trim
	return o

static func _top(l: Dictionary, x: int, y: int, s: int) -> Color:
	var c: Color = l.color
	var trim: Color = l.trim
	var edge := mini(mini(x, 15 - x), mini(y, 15 - y))
	if l.open and edge > 1: return Tex.sh(c, 0.16 + 0.05 * Tex.h(x, y, s)) if edge > 2 else Tex.sh(c, 0.45)
	match l.grade:
		"crate": return Tex.sh(trim, _bevel(x, y)) if edge < 2 else _wood(c, x, y, s, 4)
		"chest": return Tex.sh(trim, 0.95) if x in [2, 3, 12, 13] or edge == 0 else Tex.sh(_wood(c, x, y, s, 5), 1.1)
	if edge == 4 and (x + y) % 3 == 0: return trim
	return Tex.sh(c, _bevel(x, y) * (0.85 if edge in range(3, 6) else 1.05))
