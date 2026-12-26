class_name StationArt
extends RefCounted
## Textures of the station's own blocks, patterns that start with "st_".
## Alpha tells the station's shaders how much a pixel glows: 1 is not at all, 0.5 is fully.

const DIM := 1.0
const LIT := 0.5

static func draw(l: Dictionary, s: int) -> Image:
	if l.pattern == "stone": return _all("st_plate", Color("5A5762"), s) # top of the terminal
	return _all(l.pattern, l.color, s)

static func _all(pattern: String, c: Color, s: int) -> Image:
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16: im.set_pixel(x, y, _pixel(pattern, c, x, y, s))
	return im

static func _pixel(pattern: String, c: Color, x: int, y: int, s: int) -> Color:
	var r := Tex.h(x, y, s)
	var m := Tex.soft(x, y, s, 4)
	var k := 1.0
	var a := DIM
	var edge := mini(mini(x, y), mini(15 - x, 15 - y))
	match pattern:
		"furnace": # the exchange terminal: a screen with a rising line over a keyboard
			if edge == 0: return Color(0.16, 0.18, 0.26, DIM)
			if y > 10: k = 0.42 + 0.2 * float(x % 3 == 1 and y in [12, 14]); return Color(k * 0.6, k * 0.66, k * 0.85, DIM)
			if y == 10: return Color(0.10, 0.11, 0.17, DIM)
			var line := 8 - int(x * 0.38 + 1.6 * sin(x * 1.1))
			if y == line: return Color(1.0, 0.8, 0.38, LIT)
			return Color(0.05, 0.2 + 0.16 * float(y > line), 0.34 + 0.2 * float(y > line), 0.62 if y > line else 0.8)
		"st_hull": # worn smooth metal. The seams between big plates come from the shader
			k = 0.95 + 0.05 * r + 0.10 * m
			if y > 11 and Tex.h(x, 3, s) > 0.7: k *= 0.93
			if Tex.h(x, y / 2, s + 1) > 0.965: k *= 0.86
		"glass": # clear, with a few glints
			return Color(0.75, 0.9, 1.0, DIM if x - y == 13 else 0.0)
		"st_plate": # heavy riveted plate
			k = 0.94 + 0.07 * r + 0.06 * m
			if x == 0 or y == 0: k = 1.18
			if x == 15 or y == 15: k = 0.7
			if (x in [2, 13]) and (y in [2, 13]): k = 1.3
			if y in [7, 8] and x > 3 and x < 12: k = 0.78 if y == 7 else 1.12
		"st_window": # warm panes behind a dark frame
			var frame := x == 0 or y == 0 or x == 15 or y == 15 or x == 7 or x == 8 or y == 10
			if frame: return Color(0.19, 0.17, 0.22, DIM)
			c = Color("FFB04E").lerp(Color("FFD28A"), 1.0 - y / 15.0)
			k = 0.78 + 0.2 * (1.0 - y / 15.0) + 0.1 * m
			if y > 10 and Tex.h(x / 2, 7, s) > 0.55: k *= 0.6
			a = LIT
		"st_strip": # a tube of light, joined to its neighbours
			k = 1.0 - 0.10 * absf(x - 7.5) / 7.5 - 0.06 * float(y == 0)
			c = c.lerp(Color.WHITE, 0.16 if x in [6, 7, 8, 9] else 0.0)
			a = LIT
		"st_lantern":
			if edge == 0 or x in [5, 10]: return Color(0.36, 0.23, 0.14, DIM)
			c = c.lerp(Color(1, 0.95, 0.75), clampf(1.0 - Vector2(x - 7.5, y - 7.5).length() / 8.0, 0, 1))
			a = LIT
		"st_tile": # large floor stones with fine joints
			k = 0.95 + 0.04 * r + 0.09 * m
			if x == 0 or y == 0: k = 0.76
			if x == 1 or y == 1: k = 1.06
			if x + y == 6 + s % 9: k *= 0.95
		"st_grate":
			k = 1.1 - 0.05 * r if (x % 4 == 0 or y % 4 == 0) else 0.55
		"st_bark":
			k = 0.74 + 0.34 * Tex.h(x, y / 4, s) * (0.6 + 0.4 * Tex.h(x, 1, s))
			if x % 5 == 1: k *= 0.74
			if Tex.h(x / 2, y / 5, s + 3) > 0.975: return Color(0.55, 0.36, 0.85, 0.75)
		"st_moss":
			k = 0.8 + 0.2 * m + 0.2 * r
			if Tex.h(x, y, s + 5) > 0.95: return Color(0.76, 0.6, 1.0, 0.8)
	return Color(clampf(c.r * k, 0, 1), clampf(c.g * k, 0, 1), clampf(c.b * k, 0, 1), a)
