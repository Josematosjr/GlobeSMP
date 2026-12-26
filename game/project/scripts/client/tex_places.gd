class_name TexPlaces
extends RefCounted
## Block pictures for ruins, towns and landmarks. Called by Tex.draw for the patterns it does not know.

## The colour of one pixel. m: soft patches 0 to 1, r: fine grain 0 to 1.
static func px(l: Dictionary, x: int, y: int, s: int, m: float, r: float) -> Color:
	var c: Color = l.color
	var k := 1.0
	match l.pattern:
		"slab": # cast concrete: big plates with stains running down
			k = 0.93 + 0.1 * m + 0.03 * r
			if y == 0: k *= 1.08
			if y == 15 or x == 15: k *= 0.82
			if Tex.h(x, 2, s) > 0.78: k *= 1.0 - 0.012 * y
		"asphalt", "asphalt_line":
			k = 0.86 + 0.16 * r + 0.1 * m
			if absf(Tex.soft(x, y, s + 3, 4) - 0.5) < 0.035: k *= 0.66
			if l.pattern == "asphalt_line" and x in [7, 8] and r > 0.2: return Tex.sh(l.line, 0.8 + 0.2 * r)
		"paving":
			var o := 0 if y < 8 else 4
			k = 0.92 + 0.12 * Tex.h((x + o) / 8 % 2, y / 8, s) + 0.05 * r
			if y % 8 == 7 or (x + o) % 8 == 7: k = 0.7
		"ashlar": # two courses of large cut stones
			var o := 0 if y < 8 else 6
			var bx := (x + o) % 16
			k = 0.92 + 0.12 * Tex.h(bx / 10, y / 8, s) + 0.05 * r + 0.05 * m
			if y % 8 == 0: k *= 1.07
			if y % 8 == 7 or bx in [9, 15]: k *= 0.74
		"banded":
			k = 0.84 + 0.26 * Tex.soft(3, (y + int(m * 3.0)) % 16, s, 8) + 0.05 * r
		"carved":
			var q := Vector2(x % 8 - 3.5, y % 8 - 3.5).length()
			k = 0.94 + 0.05 * r
			if q > 2.2 and q < 3.4: k = 0.76
			elif q < 1.1: k = 1.1
			if y == 0 or y == 15: k = 1.08 if y == 0 else 0.72
		"marble":
			k = 0.97 + 0.03 * r
			if absf(Tex.soft(x, (y + x) % 16, s, 4) - 0.5) < 0.04: k = 0.87
			if y == 15 or x == 15: k *= 0.9
		"inlay":
			k = 0.97 + 0.03 * r
			var q := absi(x - 8) + absi(y - 8)
			if q in [5, 6] or x == 0 or y == 0: return Tex.sh(l.line, 0.9 + 0.2 * r)
		"sheet": # riveted plates
			k = 0.94 + 0.08 * m + 0.03 * r
			if y == 0: k = 1.1
			if y == 15 or x == 15: k = 0.76
			if x in [2, 12] and y in [2, 12]: k = 0.72
		"rust":
			k = 0.75 + 0.4 * m + 0.14 * r
			if m > 0.62: c = c.lerp(Color(0.72, 0.4, 0.2), 0.4)
		"ribbed":
			k = [1.08, 1.0, 0.82, 0.92][x % 4] * (0.96 + 0.05 * r)
			if y in [0, 15]: k = 0.7
			if Tex.soft(x, y, s + 8, 4) > 0.74: c = Color(0.45, 0.26, 0.16)
		"lattice":
			var bar := y < 2 or y > 13 or x < 2 or x > 13 or absi(x - y) < 2 or absi(15 - x - y) < 2
			if not bar: return Color(0, 0, 0, 0)
			k = 0.86 + 0.2 * r + (0.12 if y < 2 else 0.0)
		"window": # a grid of tall panes in a frame
			var f := x in [0, 7, 8, 15] or y in [0, 15] or y == 10
			if f: return Tex.sh(l.frame, 0.86 + 0.14 * r)
			k = 0.86 + 0.3 * Tex.h(x / 8, y / 10, s) + (0.22 if (x + y) % 16 in [3, 4] else 0.0)
		"pane":
			if x in [0, 1, 7, 8, 14, 15] or y in [0, 1, 7, 8, 14, 15]: return Tex.sh(l.frame, 0.8 + 0.3 * r)
			k = 0.92 + 0.12 * Tex.h(x / 8, y / 8, s)
		"solar":
			if x % 8 == 0 or y % 8 == 0: return Tex.sh(l.line, 0.8 + 0.2 * r)
			k = 0.85 + 0.35 * (x % 8 + y % 8) / 14.0
		"hazard":
			if ((x + y) / 4) % 2 == 0: return Tex.sh(l.line, 0.9 + 0.2 * r)
			k = 0.92 + 0.1 * r
		"tiles":
			var o := 0 if (y / 4) % 2 == 0 else 2
			k = [1.0, 1.08, 0.96, 0.74][(x + o) % 4] * (0.93 + 0.12 * Tex.h((x + o) / 4, y / 4, s))
			if y % 4 == 3: k *= 0.72
		"thatch":
			k = 0.74 + 0.36 * Tex.h(x, y / 5, s) + (0.0 if y % 8 != 7 else -0.18)
		"plaster":
			k = 0.95 + 0.06 * m + 0.02 * r
			if Tex.soft(x, y, s + 6, 4) > 0.8: k *= 0.86
		"timber":
			if x < 3 or x > 12 or y < 3 or y > 12: return Tex.sh(l.line, 0.85 + 0.25 * Tex.h(x / 2, y / 5, s))
			k = 0.95 + 0.06 * m
		"awning":
			if (x / 4) % 2 == 0: c = l.line
			k = 0.94 + 0.06 * r - (0.12 if y > 13 else 0.0)
		"lantern":
			var q := maxf(absf(x - 7.5), absf(y - 7.5))
			k = 1.18 - 0.03 * q
			if y in [0, 15] or x in [0, 15]: return Color(0.23, 0.16, 0.12)
			if x in [5, 10]: k = 0.86
		_: k = 1.0
	if l.has("moss") and Tex.soft(x, y, s + 21, 4) * 0.75 + 0.25 * Tex.h(x, y, s + 4) + (0.1 if y < 5 else 0.0) > 0.58: return Tex.sh(l.moss, 0.78 + 0.36 * r)
	return Tex.sh(c, k)

## Trailing ivy: three strands with leaves on both sides.
static func vines(im: Image, c: Color, s: int) -> void:
	for b in 4:
		var x := 2 + b * 4 + int(Tex.h(b, 1, s) * 2)
		for y in 16:
			if y % 5 == 0: x = clampi(x + int(Tex.h(b, y, s) * 3) - 1, 1, 14)
			im.set_pixel(x, y, Tex.sh(c, 0.6))
			for side: int in [-1, 1]:
				if Tex.h(x + side, y, s + b) > 0.42: im.set_pixel(clampi(x + side, 0, 15), y, Tex.sh(c, 0.75 + 0.5 * Tex.h(y, b * side, s)))
