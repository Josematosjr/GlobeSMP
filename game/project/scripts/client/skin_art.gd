class_name SkinArt
extends RefCounted
## Paints and reads character pictures. See skin.gdshader for the 128x128 layout.

const TONES := ["#f6d7bd", "#e8b98f", "#c98d5e", "#9c6540", "#6e4429", "#4a2d1c", "#8fd0c6", "#b7a3e8"]
const HAIRS := ["#1d1a1a", "#4a2f1f", "#8a5a2e", "#d9b46a", "#b5452c", "#e6e6ea", "#4d78d8", "#d45aa8"]
const CLOTH := ["#d7503f", "#e88b32", "#e8c33d", "#4caf63", "#2fa8a0", "#3f7fd9", "#7a55c7", "#e9ecf1", "#8a909c", "#2b2f3a"]
const HAIR_STYLES := ["Short", "Long", "Buzz", "Mohawk", "None"]
const TOPS := ["Plain", "Stripes", "Jacket", "Armor", "Sash"]
const EXTRAS := ["None", "Gold chain", "Glow visor", "Earrings"]
const DEFAULT := {"tone": 1, "hair": 1, "hair_style": 0, "eyes": 5, "top": 5, "top_style": 2, "top2": 7, "pants": 9, "shoes": 8, "extra": 0}

static func random_look(s: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return {"tone": r.randi() % 6, "hair": r.randi() % 8, "hair_style": r.randi() % 4, "eyes": r.randi() % 7, "top": r.randi() % 10, "top_style": r.randi() % 5, "top2": r.randi() % 10, "pants": 5 + r.randi() % 5, "shoes": r.randi() % 10, "extra": r.randi() % 4}

## Rect of each side of a limb in the 64x64 layout.
static func side(part: String, n: String) -> Rect2i:
	var p: Array = Avatar.PARTS[part]
	var u: Vector2 = p[1]
	var d: Vector3 = p[0]
	match n:
		"front": return Rect2i(u.x + d.z, u.y + d.z, d.x, d.y)
		"back": return Rect2i(u.x + d.z * 2 + d.x, u.y + d.z, d.x, d.y)
		"right": return Rect2i(u.x, u.y + d.z, d.z, d.y)
		"left": return Rect2i(u.x + d.z + d.x, u.y + d.z, d.z, d.y)
		"top": return Rect2i(u.x + d.z, u.y, d.x, d.z)
	return Rect2i(u.x + d.z + d.x, u.y, d.x, d.z)

static func paint(o: Dictionary) -> Image:
	var im := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	im.fill_rect(Rect2i(64, 0, 64, 64), Color(0.5, 0.5, 0.5))
	im.fill_rect(Rect2i(0, 64, 64, 64), Color(0, 0.1, 0))
	im.fill_rect(Rect2i(64, 64, 64, 64), Color(0, 0, 0))
	var tone := Color(TONES[o.tone % TONES.size()])
	var hair := Color(HAIRS[o.hair % HAIRS.size()])
	var top := Color(CLOTH[o.top % CLOTH.size()])
	var top2 := Color(CLOTH[o.top2 % CLOTH.size()])
	var pants := Color(CLOTH[o.pants % CLOTH.size()])
	var shoes := Color(CLOTH[o.shoes % CLOTH.size()])
	# px writes colour, height, metal, smooth, glow for one pixel
	var px := func(x: int, y: int, c: Color, hgt := 0.5, metal := 0.0, smooth := 0.1, glow := 0.0) -> void:
		var k := 0.95 + 0.08 * Tex.h(x, y, 11)
		im.set_pixel(x, y, Color(minf(1, c.r * k), minf(1, c.g * k), minf(1, c.b * k)))
		im.set_pixel(x + 64, y, Color(hgt, hgt, hgt))
		im.set_pixel(x, y + 64, Color(metal, smooth, glow))
	var fill := func(r: Rect2i, c: Color, hgt := 0.5, metal := 0.0, smooth := 0.1, glow := 0.0) -> void:
		for y in range(r.position.y, r.end.y): for x in range(r.position.x, r.end.x): px.call(x, y, c, hgt, metal, smooth, glow)
	var sides := ["front", "back", "right", "left", "top", "bottom"]
	for s in sides:
		fill.call(side("head", s), tone, 0.5, 0.0, 0.25)
		var r := side("torso", s)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var fy := y - r.position.y
				var fx := x - r.position.x
				match int(o.top_style):
					1: px.call(x, y, top if fy / 2 % 2 == 0 else top2, 0.5)
					2:
						var open: bool = s == "front" and fx in [3, 4]
						px.call(x, y, top2 if open else top, 0.35 if open else 0.6, 0.0, 0.2)
					3:
						var plate: bool = fy % 4 != 3
						px.call(x, y, top if plate else top.darkened(0.4), 0.7 if plate else 0.3, 0.85, 0.7)
					4: px.call(x, y, top2 if s in ["front", "back"] and absi((fx if s == "front" else 7 - fx) - fy * 2 / 3) < 2 else top, 0.5)
					_: px.call(x, y, top, 0.5)
				if fy == 11 and s not in ["top", "bottom"]: px.call(x, y, Color(0.3, 0.2, 0.12) if fx not in [3, 4] or s != "front" else Color(0.95, 0.8, 0.35), 0.65, 0.0 if fx not in [3, 4] else 1.0, 0.6)
		for a in ["arm_r", "arm_l"]:
			var q := side(a, s)
			for y in range(q.position.y, q.end.y):
				for x in range(q.position.x, q.end.x):
					var fy := y - q.position.y
					var skin: bool = s == "bottom" or (s != "top" and fy >= (9 if o.top_style != 0 else 4))
					if skin: px.call(x, y, tone, 0.45, 0.0, 0.25)
					elif o.top_style == 1 and fy / 2 % 2: px.call(x, y, top2)
					elif o.top_style == 3: px.call(x, y, top, 0.65, 0.85, 0.7)
					else: px.call(x, y, top, 0.55)
		for l in ["leg_r", "leg_l"]:
			var q := side(l, s)
			for y in range(q.position.y, q.end.y):
				for x in range(q.position.x, q.end.x):
					var shoe: bool = s == "bottom" or (s != "top" and y - q.position.y >= 9)
					px.call(x, y, shoes if shoe else pants, 0.65 if shoe else 0.5, 0.0, 0.4 if shoe else 0.1)
	# face
	var f := side("head", "front")
	var eye := Color(CLOTH[o.eyes % CLOTH.size()])
	for e in [1, 5]:
		px.call(f.position.x + e + (0 if e == 1 else 1), f.position.y + 4, Color.WHITE, 0.5, 0, 0.8)
		px.call(f.position.x + e + (1 if e == 1 else 0), f.position.y + 4, eye.darkened(0.25), 0.5, 0, 0.9)
	px.call(f.position.x + 3, f.position.y + 5, tone.darkened(0.12), 0.8)
	px.call(f.position.x + 4, f.position.y + 5, tone.darkened(0.12), 0.8)
	for x in range(3, 5): px.call(f.position.x + x, f.position.y + 6, tone.darkened(0.35), 0.4)
	# hair
	var st := int(o.hair_style)
	if st != 4:
		var low: int = [3, 7, 1, 0, 0][st]
		for s in ["top", "back", "left", "right", "front"]:
			var r := side("head", s)
			for y in range(r.position.y, r.end.y):
				for x in range(r.position.x, r.end.x):
					var fy := y - r.position.y
					var fx := x - r.position.x
					var on := false
					if st == 3: on = (s == "top" and fx in [3, 4]) or (s in ["front", "back"] and fx in [3, 4] and fy < (1 if s == "front" else 6))
					elif s == "top": on = true
					elif s == "front": on = fy < (2 if st != 2 else 1) or (st == 1 and fx in [0, 7])
					elif s == "back": on = fy < low + 2
					else: on = fy < low + (1 if Tex.h(fx, 2, 3) > 0.5 else 0)
					if on: px.call(x, y, hair.lerp(hair.lightened(0.15), Tex.h(x, 1, 5)), 0.6 + 0.35 * Tex.h(x, y / 2, 9), 0.0, 0.45)
	match int(o.extra):
		1:
			var r := side("torso", "front")
			for q in [[1, 0], [2, 1], [3, 2], [4, 2], [5, 1], [6, 0], [3, 3], [4, 3]]: px.call(r.position.x + q[0], r.position.y + q[1], Color(1, 0.82, 0.3), 1.0, 1.0, 0.9)
		2:
			for x in 8: px.call(f.position.x + x, f.position.y + 4, Color(0.3, 0.95, 1.0), 0.9, 0.2, 0.9, 1.0)
		3:
			for s in ["left", "right"]:
				var r := side("head", s)
				px.call(r.position.x + 4, r.position.y + 6, Color(1, 0.85, 0.35), 1.0, 1.0, 0.95)
	return im
