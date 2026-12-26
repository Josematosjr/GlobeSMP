class_name SkinArt
extends RefCounted
## Paints and reads character pictures, 256x256, in four squares of 128:
##   top left      colour of the body and its close-fitting clothes, in the familiar skin layout at double detail
##   top right     height of the same pixels: white sticks out, black sinks in
##   bottom left   shine of the same pixels: red metal, green gloss, blue glow
##   bottom right  colours of everything worn on top: hair, coat, cape, straps. Its last row holds the Look.
## Older 128x128 pictures still load: they keep their painted clothes and hair and have no layers on top.

const W := 256
const H := 128 ## start of the right and lower squares
## Colour patches for layers, in 1/16 block units inside the bottom right square.
const PATCH := {
	"hair": Rect2(0, 0, 16, 16), "c1": Rect2(16, 0, 16, 16), "c2": Rect2(32, 0, 16, 16), "c3": Rect2(48, 0, 16, 16),
	"dark": Rect2(0, 16, 16, 16), "metal": Rect2(16, 16, 16, 16), "neck": Rect2(32, 16, 16, 16), "back": Rect2(48, 16, 16, 16),
	"skin": Rect2(0, 32, 16, 16), "white": Rect2(16, 32, 16, 16), "grey": Rect2(32, 32, 16, 16), "orange": Rect2(48, 32, 16, 16),
	"cape": Rect2(0, 48, 16, 15), "emblem": Rect2(16, 48, 8, 8), "glow": Rect2(24, 48, 8, 8), "blue": Rect2(32, 48, 8, 8), "straw": Rect2(40, 48, 8, 8), "glass": Rect2(48, 48, 8, 8), "gold": Rect2(56, 48, 8, 8),
	"tips": Rect2(16, 56, 16, 7), "leather": Rect2(32, 56, 16, 7), "shirt": Rect2(48, 56, 16, 7),
	"hat": Rect2(-32, -64, 16, 16), "hat2": Rect2(-16, -64, 16, 16)} ## these two lie in the unused part of the upper left square
const EXPRESSIONS := ["calm", "worried", "sad", "shocked", "determined", "asleep"]

const DEFAULT := Look.DEFAULT
static func random_look(s: int) -> Dictionary: return Look.random(s)

static var _b: PackedByteArray
static var _lock := Mutex.new()
static var _tiles: PackedFloat32Array ## soft patchwork shading, 128x128

## Rect of each side of a limb in 64x64 layout units.
static func side(part: String, n: String) -> Rect2:
	var p: Array = Avatar.PARTS[part]
	var u: Vector2 = p[1]
	var d: Vector3 = p[0]
	match n:
		"front": return Rect2(u.x + d.z, u.y + d.z, d.x, d.y)
		"back": return Rect2(u.x + d.z * 2 + d.x, u.y + d.z, d.x, d.y)
		"right": return Rect2(u.x, u.y + d.z, d.z, d.y)
		"left": return Rect2(u.x + d.z + d.x, u.y + d.z, d.z, d.y)
		"top": return Rect2(u.x + d.z, u.y, d.x, d.z)
	return Rect2(u.x + d.z + d.x, u.y, d.x, d.z)

# ------------------------------------------------------------------ pixels
static func _px(x: int, y: int, c: Color, hgt := 0.5, metal := 0.0, smooth := 0.12, glow := 0.0, flat := false) -> void:
	var k := 1.0 if flat else _tiles[y * 128 + x]
	var i := (y * W + x) * 4
	_b[i] = mini(255, int(c.r * k * 255.0))
	_b[i + 1] = mini(255, int(c.g * k * 255.0))
	_b[i + 2] = mini(255, int(c.b * k * 255.0))
	_b[i + 3] = 255
	i += H * 4
	var g := int(hgt * 255.0)
	_b[i] = g; _b[i + 1] = g; _b[i + 2] = g
	i += (H * W - H) * 4
	_b[i] = int(metal * 255.0); _b[i + 1] = int(smooth * 255.0); _b[i + 2] = int(glow * 255.0)

## Fills part of one side of a limb. Numbers are 1/16 block units from the side's top left corner.
static func _fill(part: String, s: String, x0: float, y0: float, x1: float, y1: float, c: Color, hgt := 0.5, metal := 0.0, smooth := 0.12, glow := 0.0) -> void:
	var r := side(part, s)
	for y in range(int((r.position.y + maxf(0, y0)) * 2), int((r.position.y + minf(r.size.y, y1)) * 2)):
		for x in range(int((r.position.x + maxf(0, x0)) * 2), int((r.position.x + minf(r.size.x, x1)) * 2)): _px(x, y, c, hgt, metal, smooth, glow)

## A ring right around a limb.
static func _band(part: String, y0: float, y1: float, c: Color, hgt := 0.5, metal := 0.0, smooth := 0.12, glow := 0.0) -> void:
	for s in ["front", "back", "right", "left"]: _fill(part, s, 0, y0, 99, y1, c, hgt, metal, smooth, glow)
	if y0 <= 0: _fill(part, "top", 0, 0, 99, 99, c, hgt, metal, smooth, glow)
	if y1 >= 12: _fill(part, "bottom", 0, 0, 99, 99, c, hgt, metal, smooth, glow)

static func _start() -> void:
	if _tiles.is_empty():
		_tiles.resize(128 * 128)
		for y in 128: for x in 128:
			var row := (y + 3) / 7
			var a := Tex.h((x + row * 5) / 9, row, 21)
			var b := Tex.h((x + 1) / 4, (y + 1) / 3, 22)
			_tiles[y * 128 + x] = snappedf(0.95 + 0.085 * a + (0.045 if b > 0.86 else 0.0) - (0.04 if b < 0.1 else 0.0), 0.02)
	_b = PackedByteArray()
	_b.resize(W * W * 4)
	for q in [[0, 0, 0, 0, 0], [H, 0, 128, 128, 128], [0, H, 0, 25, 0], [H, H, 0, 0, 0]]:
		var line := PackedByteArray()
		for x in 128: line.append_array([q[2], q[3], q[4], 255])
		for y in 128: for i in 512: _b[((q[1] + y) * W + q[0]) * 4 + i] = line[i]

static func _finish() -> Image: return Image.create_from_data(W, W, false, Image.FORMAT_RGBA8, _b)

# ------------------------------------------------------------------ a whole person
static func paint(look: Dictionary, mood := "calm") -> Image:
	var o := Look.fix(look)
	_lock.lock() # also used from other threads
	_start()
	var skin := Look.tone(o)
	for p in Avatar.PARTS: _band(p, 0, 12, skin, 0.5, 0.0, 0.22)
	_marks(o, skin)
	_clothes(o, skin)
	_head(o, skin, mood)
	_patches(o, skin)
	var im := _finish()
	_lock.unlock()
	return im

static func _marks(o: Dictionary, skin: Color) -> void:
	if o.marks == 0: return
	var c := skin.lerp(Color(Look.MARK_C[o.mark_c]), 0.55)
	for p in ["head", "arm_r", "arm_l", "torso"]:
		for s in ["front", "back", "right", "left", "top"]:
			var r := side(p, s)
			for y in int(r.size.y * 2): for x in int(r.size.x * 2):
				var on := false
				var gx := x + int(r.position.x * 2)
				match int(o.marks):
					1: on = (x + y / 3 + int(Tex.h(gx / 7, y / 8, 4) * 5)) % 7 == 0 and Tex.h(gx / 6, y / 5, 5) > 0.42
					2: on = y % 6 < 2 and (s != "front" or x < 3 or x > int(r.size.x * 2) - 4)
					3: on = Tex.h(gx, y, 6) > 0.86 and y > 5
					4: on = Tex.h(gx / 3, y / 2, 7) > 0.84 or (Tex.h(gx / 2, y / 3, 8) > 0.9)
					5: on = absf(sin(gx * 0.42 + sin(y * 0.38) * 2.1) + cos(y * 0.31 + gx * 0.12)) < 0.28
					6: on = p == "head" and s == "front" and y in [10, 11] and (x < 5 or x > 10)
				if on: _px(int(r.position.x * 2) + x, int(r.position.y * 2) + y, c, 0.55, 0.0, 0.3)

static func _head(o: Dictionary, skin: Color, mood: String) -> void:
	var hair := Color(Look.HAIR_C[o.hair_c])
	if o.hair > 0: # hair close to the skin, so nothing shows through between the locks above it
		var k := hair if o.hair != 15 else skin.lerp(hair, 0.55)
		_fill("head", "top", 0, 0, 8, 8, k, 0.6, 0, 0.3)
		_fill("head", "back", 0, 0, 8, 6.0, k, 0.6, 0, 0.3)
		for s in ["right", "left"]:
			_fill("head", s, 0, 0, 8, 2.5, k, 0.6, 0, 0.3)
			_fill("head", s, 0 if s == "right" else 4.5, 2.5, 3.5 if s == "right" else 8.0, 5.5, k, 0.6, 0, 0.3)
		_fill("head", "front", 0, 0, 8, 1.0, k, 0.6, 0, 0.3)
	var f := side("head", "front").position * 2
	var put := func(x: int, y: int, c: Color, hgt := 0.5, smooth := 0.25) -> void: _px(int(f.x) + x, int(f.y) + y, c, hgt, 0.0, smooth, 0.0, true)
	for x in 16: put.call(x, 15, skin.darkened(0.1))
	# eyes: white outside, iris towards the nose
	var iris := Color(Look.EYES[o.eyes])
	var tall := {"shocked": 4, "asleep": 1}.get(mood, 3) as int
	for m in 2:
		for i in 4:
			var x := 2 + i if m == 0 else 13 - i
			for j in tall:
				var y := 10 - tall + j
				var c := Color(0.93, 0.91, 0.93) if i < 2 else (iris.darkened(0.62) if (i == 3 and j == 1) or (j == 0 and tall > 1) else iris.lightened(0.05 * j))
				if mood == "asleep": c = skin.darkened(0.45)
				put.call(x, y, c, 0.45, 0.85)
		if o.gender and mood != "asleep": # lashes, longer at the outer corner
			var lash := Color("#1f161c").lerp(hair, 0.15)
			for i in 4: put.call(2 + i if m == 0 else 13 - i, 10 - tall, lash, 0.8)
			put.call(1 if m == 0 else 14, 9 - tall, lash, 0.8)
		# brows
		if o.brows < 4:
			var bc := (hair if o.hair_c not in [6, 7] else hair.darkened(0.45)).darkened(0.45)
			for i in 5:
				var x := 1 + i if m == 0 else 14 - i
				var y := 5
				match mood:
					"worried": y += [1, 0, 0, -1, -1][i]
					"sad": y += [1, 1, 0, -1, -1][i]
					"shocked": y -= 2
					"determined": y += [-1, 0, 0, 1, 1][i]
					_: y += 1 if i > 3 and o.brows == 1 else 0
				if o.brows == 3 and i == 0: continue
				if o.gender: # one fine line, a little higher than a man's
					if i < 4 or o.brows == 1: put.call(x, y - 1 + int(i == 0 and o.brows == 2), bc.lerp(skin, 0.25), 0.8)
					if o.brows == 1: put.call(x, y - 2, bc.lerp(skin, 0.25), 0.8)
					continue
				put.call(x, y, bc, 0.9)
				if o.brows == 1 or (o.brows == 0 and i > 0 and mood != "sad"): put.call(x, y - 1, bc, 0.9)
	put.call(7, 11, skin.darkened(0.05), 0.75)
	put.call(8, 11, skin.darkened(0.05), 0.75)
	var lip := skin.darkened(0.42)
	if o.lips: lip = skin.lerp(Color(Look.LIP_C[o.lips]), 0.85)
	match mood:
		"shocked":
			for y in range(12, 15): for x in range(6, 10): put.call(x, y, Color(0.2, 0.09, 0.1) if y > 12 else Color(0.9, 0.87, 0.87), 0.3)
		"worried":
			for x in range(6, 10): put.call(x, 13, lip, 0.35)
			put.call(5, 14, lip, 0.35); put.call(10, 14, lip, 0.35)
			for x in range(6, 10): put.call(x, 14, lip.darkened(0.4), 0.3)
		"sad":
			for x in range(6, 10): put.call(x, 13, lip, 0.35)
			put.call(5, 14, lip, 0.35); put.call(10, 14, lip, 0.35)
		_:
			for x in range(6, 10): put.call(x, 13, lip, 0.35)
			if o.mouth == 1: put.call(5, 12, lip, 0.35); put.call(10, 12, lip, 0.35)
			elif o.mouth == 2: put.call(5, 13, lip, 0.35); put.call(10, 13, lip, 0.35)
			elif o.mouth == 3: put.call(10, 12, lip, 0.35)
	if o.beard > 0:
		var bc := skin.lerp(hair, 0.4 if o.beard == 1 else 1.0)
		for y in range(11, 16): for x in 16:
			if y < 14 and x > 3 and x < 12 and not (y == 12 and x > 4 and x < 11): continue
			if y == 13 and x > 5 and x < 10: continue
			put.call(x, y, bc.darkened(0.08 * ((x + y) % 2)), 0.75)
		for s in ["right", "left"]: _fill("head", s, 4.0 if s == "right" else 0.0, 5.5, 8.0 if s == "right" else 4.0, 8, bc, 0.7)

# ------------------------------------------------------------------ close-fitting clothes
static func _clothes(o: Dictionary, skin: Color) -> void:
	var c1 := Color(Look.DYES[o.c1])
	var c2 := Color(Look.DYES[o.c2])
	var c3 := Color(Look.DYES[o.c3])
	var dark := Color("#2b2730").lerp(c2, 0.25)
	var boot := Color("#3a302f").lerp(c2, 0.2)
	# shirt, sleeve colour and length, glove (alpha 0 for bare hands), trousers, boots
	var t: Array = [
		[c1, c1, 4.5, Color.TRANSPARENT, c2, boot], [dark, dark, 9.0, dark.darkened(0.25), dark.lightened(0.05), dark.darkened(0.2)],
		[c1, c1, 9.0, c2.darkened(0.2), c1, c2.darkened(0.2)], [c2, c1, 6.0, c2.darkened(0.25), c2, c2.darkened(0.3)],
		[c1, c1, 8.5, Color.TRANSPARENT, c2, boot], [c3, c1, 7.0, Color.TRANSPARENT, c2, boot],
		[Color("#d9d2d6"), c1, 10.0, Color.TRANSPARENT, c2, dark], [c2, c2, 6.0, Color.TRANSPARENT, c2, c1.darkened(0.25)],
		[c2, c1, 8.0, Color.TRANSPARENT, c1.darkened(0.08), c1.darkened(0.2)], [c2, c2, 5.0, dark, c2.darkened(0.1), dark],
		[c2, c1, 9.5, Color.TRANSPARENT, c1, c2.darkened(0.25)],
		[c1, c1, 2.5, Color.TRANSPARENT, skin, c2], [c2, c1, 9.0, Color.TRANSPARENT, dark, dark.darkened(0.25)], [c1, c2, 9.5, Color.TRANSPARENT, c2.darkened(0.12), boot],
		[c2, c2, 5.0, Color.TRANSPARENT, c1, boot], [c1, skin, 1.0, Color.TRANSPARENT, c1, c3], [c1, skin, 1.0, Color.TRANSPARENT, c1.darkened(0.1), c3],
		[c1, c1, 10.0, Color.TRANSPARENT, c2, c2.darkened(0.2)], [c1, c1, 10.0, Color.TRANSPARENT, c2, c3],
		[c1, c1, 10.0, dark.darkened(0.2), c2, dark.darkened(0.25)], [dark, c1, 9.5, Color.TRANSPARENT, dark.lightened(0.05), dark.darkened(0.2)], [c2, c1, 10.0, c2.darkened(0.2), c2, boot],
		[c1, c1, 10.0, Color.TRANSPARENT, c2, c2.darkened(0.2)], [Color("#d9d2d6"), c1, 10.0, c2.darkened(0.1), c2, boot], [c2, c1, 9.5, Color.TRANSPARENT, c3.darkened(0.45), boot],
		[c2, c1, 10.0, dark, dark.lightened(0.05), c2]][o.outfit]
	_band("torso", 0, 12, t[0], 0.5)
	for a in ["arm_r", "arm_l"]:
		_band(a, 0, t[2], t[1], 0.55)
		if t[2] < 9.0: _band(a, t[2] - 0.5, t[2], t[1].darkened(0.18), 0.65)
		if t[3].a > 0:
			_band(a, 8.5, 12, t[3], 0.6)
			_band(a, 8.0, 8.5, t[3].lightened(0.18), 0.75)
	for l in ["leg_r", "leg_l"]:
		_band(l, 0, 9, t[4], 0.5)
		_band(l, 6.0, 6.5, t[4].darkened(0.16), 0.35)
		_band(l, 9, 12, t[5], 0.6)
		_band(l, 9, 9.5, t[5].lightened(0.14), 0.75)
		_band(l, 11.5, 12, t[5].darkened(0.35), 0.75)
	# seams on the chest
	var seam: Color = t[0].darkened(0.2)
	match int(o.outfit):
		0:
			_fill("torso", "front", 2.5, 0, 5.5, 0.5, c3, 0.7)
			_fill("torso", "front", 0, 11, 8, 12, t[0].darkened(0.12))
		1, 2, 9:
			for s in ["front", "back"]:
				_fill("torso", s, 3.5, 0, 4.5, 9, seam, 0.3)
				_fill("torso", s, 0, 4.5, 8, 5, seam, 0.3)
				_fill("torso", s, 1.5, 7.5, 6.5, 8, seam, 0.3)
			for l in ["leg_r", "leg_l"]:
				_band(l, 6.5, 8.0, c1 if o.outfit == 1 else c2, 0.7)
				if o.outfit == 1: _band(l, 7.5, 8.0, c3, 0.7)
				_fill(l, "front", 1.5, 0.5, 2, 5, t[4].darkened(0.14), 0.35)
			if o.outfit == 2:
				for x in [1.0, 5.5]: _fill("torso", "front", x, 2, x + 1.5, 3, c3.lightened(0.25), 0.7, 0, 0.8, 0.9)
		3, 7:
			for s in ["front", "back"]: for x in [1.0, 5.5]: _fill("torso", s, x, 0, x + 1.5, 10, c1 if o.outfit == 7 else c3.darkened(0.35), 0.75)
			for l in ["leg_r", "leg_l"]: _band(l, 6.0, 8.0, c1, 0.7)
			_band("torso", 5.0, 5.5, seam, 0.35)
		4: _fill("torso", "front", 3.5, 0, 4.5, 12, c2, 0.4)
		5:
			_fill("torso", "front", 3, 0, 5, 1.5, skin, 0.35, 0, 0.22)
			_fill("torso", "front", 3.5, 1.5, 4.5, 10, seam, 0.35)
		6:
			_fill("torso", "front", 3.5, 0, 4.5, 7, c3, 0.8)
			_fill("torso", "front", 3, 0, 5, 1, c3.darkened(0.1), 0.85)
		8:
			for s in ["front", "back"]: _fill("torso", s, 3, 3, 5, 12, c2.lightened(0.12), 0.6)
			for l in ["leg_r", "leg_l"]: _band(l, 6, 8, c2, 0.6)
			for a in ["arm_r", "arm_l"]: _band(a, 6.5, 8.5, c2, 0.7)
		10:
			for s in ["front", "back"]: for x in [1.0, 6.0]: _fill("torso", s, x, 0, x + 1.0, 12, c3, 0.75, 0.3, 0.4)
			for a in ["arm_r", "arm_l"]: _band(a, 6.5, 7.5, c3, 0.75, 0.3, 0.4)
			for l in ["leg_r", "leg_l"]: _band(l, 7, 7.5, c3, 0.7, 0.3, 0.4)
		11, 16: # open at the neck
			for s in ["front", "back"]: _fill("torso", s, 2, 0, 6, 1.5 if o.outfit == 11 else 1.0, skin, 0.4, 0, 0.22)
			if o.outfit == 16: for a in ["arm_r", "arm_l"]: _band(a, 6.0, 12, c1, 0.6)
			else: # small flowers on the cloth
				for q in [[1, 4], [5, 3], [3, 7], [6.5, 6.5], [1.5, 9.5], [5, 10]]: for s in ["front", "back"]: _fill("torso", s, q[0], q[1], q[0] + 0.5, q[1] + 0.5, c2, 0.7)
		12:
			_fill("torso", "front", 3.5, 1, 4.5, 11, c2.darkened(0.12), 0.4)
			for y in [2.5, 5.0, 7.5]: _fill("torso", "front", 3.75, y, 4.25, y + 0.5, c3, 0.9)
		13, 17, 18:
			for i in 5: _fill("torso", "front", 2.0 + i * 0.5, i, 3.0 + i * 0.5, i + 1.0, c3, 0.75)
			for i in 3: _fill("torso", "front", 5.0 - i * 0.5, i, 6.0 - i * 0.5, i + 1.0, c3, 0.75)
			for a in ["arm_r", "arm_l"]: _band(a, t[2] - 0.75, t[2], c3, 0.7)
		14:
			for y in [1.0, 3.0, 5.0]: _band("torso", y, y + 0.75, c2.lerp(c3, 0.35), 0.5)
		15:
			for l in ["leg_r", "leg_l"]: for s in ["right", "left"]: _fill(l, s, 1.5, 0, 2.5, 9, c2, 0.6)
			for s in ["right", "left"]: _fill("torso", s, 1.5, 0, 2.5, 12, c2, 0.6)
			_band("torso", 7.5, 9.0, c2, 0.6)
		19: # the front of a uniform is closed, with two rows of buttons
			_fill("torso", "front", 0, 11, 8, 12, c3, 0.6)
			for a in ["arm_r", "arm_l"]: _band(a, 7.5, 8.5, c3, 0.7)
			for l in ["leg_r", "leg_l"]: for s in ["right", "left"]: _fill(l, s, 1.75, 0, 2.25, 9, c3, 0.6)
		20: _fill("torso", "front", 3.75, 0, 4.25, 9, c3, 0.7)
		22:
			for a in ["arm_r", "arm_l"]: _band(a, 9.0, 10.0, c3, 0.7)
			for i in 14: _fill("torso", ["front", "back"][i % 2], Tex.h(i, 1, 51) * 7.5, Tex.h(i, 2, 51) * 11.5, Tex.h(i, 1, 51) * 7.5 + 0.5, Tex.h(i, 2, 51) * 11.5 + 0.5, c3.lightened(0.3), 0.6, 0, 0.5, 0.5)
		23: for q in [[2, 0, 3, 5], [5, 0, 6, 5]]: _fill("torso", "front", q[0], q[1], q[2], q[3], c3, 0.7)
	if o.neck == 4:
		var gold := Color("#e8b548")
		for q in [[0.5, 0], [1, 1], [1.5, 1.5], [2, 2], [2.5, 2.5], [3, 3], [3.5, 3], [4, 3], [4.5, 3], [5, 2.5], [5.5, 2], [6, 1.5], [6.5, 1], [7, 0], [3.5, 3.5], [4, 3.5], [3.5, 4], [4, 4]]: _fill("torso", "front", q[0], q[1], q[0] + 0.5, q[1] + 0.5, gold, 1.0, 1.0, 0.85)

# ------------------------------------------------------------------ colours for the layers on top
static func _patch(id: String, c: Color) -> void:
	var r: Rect2 = PATCH[id]
	for y in range(int(r.position.y * 2), int(r.end.y * 2)): for x in range(int(r.position.x * 2), int(r.end.x * 2)): _dot(x, y, c, _tiles[posmod(y, 128) * 128 + posmod(x, 128)])
static func _dot(x: int, y: int, c: Color, k := 1.0) -> void:
	var i := ((y + H) * W + x + H) * 4 # x and y may be negative, see PATCH
	_b[i] = mini(255, int(c.r * k * 255.0)); _b[i + 1] = mini(255, int(c.g * k * 255.0)); _b[i + 2] = mini(255, int(c.b * k * 255.0)); _b[i + 3] = 255

static func _patches(o: Dictionary, skin: Color) -> void:
	var c1 := Color(Look.DYES[o.c1])
	var c2 := Color(Look.DYES[o.c2])
	var c3 := Color(Look.DYES[o.c3])
	var hair := Color(Look.HAIR_C[o.hair_c])
	var back := Color(Look.DYES[o.back_c])
	var gold := Color(Look.DYES[o.trim]) if o.has("trim") else Color("#e8b548") # people of the black market wear no gold
	for q in [["hair", hair], ["tips", hair.lightened(0.16)], ["c1", c1], ["c2", c2], ["c3", c3], ["dark", Color("#2b2730").lerp(c2, 0.25)], ["metal", Color("#8f8b98")], ["neck", Color(Look.DYES[o.neck_c])], ["back", back],
		["skin", skin], ["white", Color("#d6d6de")], ["grey", Color("#565566")], ["orange", Color("#e0802e")], ["glow", Color(Look.DEAD[o.dead][1]) if o.has("dead") else c3.lightened(0.2)], ["blue", Color("#4fc4ff")], ["straw", Color("#d8b25c")], ["glass", Color("#16233f")], ["gold", gold],
		["leather", Color("#6a4836")], ["shirt", Color("#d9d2d6")], ["hat", Color(Look.DYES[o.head_c])], ["hat2", Color(Look.DYES[o.head_c]).lightened(0.22)]]: _patch(q[0], q[1])
	# hair runs in strands
	var r: Rect2 = PATCH.hair
	for y in 32: for x in 32:
		var k := 0.92 + 0.16 * Tex.h(x / 3, y / 13, 31)
		_dot(int(r.position.x * 2) + x, int(r.position.y * 2) + y, hair, snappedf(k, 0.02))
	if o.outfit in [22, 24]: _pattern(o.outfit, c1, c2, c3)
	r = PATCH.emblem
	if o.crest: for y in 16: for x in 16:
		var c := Crest.at(o.crest - 1, o.crest_a, o.crest_b, x, y)
		_dot(int(r.position.x * 2) + x, int(r.position.y * 2) + y, c if c.a else c1 if o.outfit in Look.NATION.outfit else Color("#2b2730"))
	else: for y in 16: for x in 16: _dot(int(r.position.x * 2) + x, int(r.position.y * 2) + y, c2.darkened(0.2) if c1.get_luminance() > 0.35 and _emblem(o.emblem, (x - 7.5) / 7.0, (y - 7.5) / 7.0) else (c3 if _emblem(o.emblem, (x - 7.5) / 7.0, (y - 7.5) / 7.0) else c1), 1.0)
	r = PATCH.cape
	var line := gold if o.has("trim") else Color("#d9b26a") if back.get_luminance() < 0.5 else back.darkened(0.4)
	for y in 30: for x in 32:
		var edge := x < 2 or x > 29 or y > 27
		var on: bool = not o.crest and _emblem(o.emblem, (x - 15.5) / 8.5, (y - 12.0) / 6.4)
		var c := Crest.at(o.crest - 1, o.crest_b, o.crest_a, x - 8, y - 5) if o.crest and o.back == 6 else Color.TRANSPARENT # colours changed over, so it stands out from the cloth
		_dot(int(r.position.x * 2) + x, int(r.position.y * 2) + y, c if c.a else line if edge else (Color("#d8cfe0") if on else back), 1.0 if on else _tiles[y * 128 + x])
	# the look itself
	var b := Look.bytes(o)
	var sum := 7
	for v in b: sum = (sum * 31 + v) % 251
	b = PackedByteArray([71, 76, 66, Look.VERSION, b.size(), sum]) + b
	while b.size() % 3: b.append(0)
	for i in b.size() / 3:
		var p := ((W - 1) * W + H + i) * 4
		for j in 3: _b[p + j] = b[i * 3 + j]
		_b[p + 3] = 255

## Cloth that isn't of one colour: gold stars on the night, or patches sewn together.
static func _pattern(outfit: int, c1: Color, c2: Color, c3: Color) -> void:
	var r: Rect2 = PATCH.c1
	var at := Vector2i(r.position * 2)
	if outfit == 24:
		for y in 32: for x in 32:
			var k := int(Tex.h(x / 8 + (y / 8) % 2, y / 8, 61) * 5.0)
			var c: Color = [c1, c2, c3, c1.lightened(0.18), c1.darkened(0.2)][k]
			if (x % 8 == 0 and y % 2 == 0) or (y % 8 == 0 and x % 2 == 0): c = c.lightened(0.35) # stitches
			_dot(at.x + x, at.y + y, c, _tiles[y * 128 + x])
		return
	for i in 11:
		var x := int(Tex.h(i, 1, 62) * 29.0) + 1
		var y := int(Tex.h(i, 2, 62) * 29.0) + 1
		_dot(at.x + x, at.y + y, c3.lightened(0.35))
		if i % 3 == 0: for q in [[1, 0], [-1, 0], [0, 1], [0, -1]]: _dot(at.x + x + q[0], at.y + y + q[1], c3)

static func _emblem(kind: int, x: float, y: float) -> bool:
	match kind:
		1: # a ringed planet
			var r := Vector2(x, y).length()
			var v := Vector2(x, y).rotated(0.5)
			var e := Vector2(v.x / 1.0, v.y / 0.36).length()
			var ring := e > 0.8 and e < 1.08
			return ring or (r < 0.62 and (r > 0.42 or Vector2(x - 0.2, y - 0.2).length() > 0.5) and (e > 1.2 or v.y < 0))
		2:
			var a := fposmod(atan2(x, -y), TAU / 5.0) - TAU / 10.0
			return Vector2(x, y).length() < lerpf(0.42, 0.98, absf(a) / (TAU / 10.0))
		3: return y < 0.6 and y > -0.75 + absf(x + 0.15) * 1.5 or (y < 0.6 and y > -0.2 + absf(x - 0.5) * 1.6)
	return false

# ------------------------------------------------------------------ reading
## The Look stored in a picture, or an empty dictionary when there is none.
static func read(im: Image) -> Dictionary:
	if im.get_width() != W: return {}
	var get_px := func(i: int) -> Color: return im.get_pixel(H + i, W - 1)
	var a: Color = get_px.call(0)
	if a.r8 != 71 or a.g8 != 76 or a.b8 != 66: return {}
	a = get_px.call(1)
	var n := a.g8
	var b := PackedByteArray()
	for i in ceili(n / 3.0):
		var p: Color = get_px.call(2 + i)
		b.append_array([p.r8, p.g8, p.b8])
	b.resize(n)
	var sum := 7
	for v in b: sum = (sum * 31 + v) % 251
	return Look.from_bytes(b) if sum == a.b8 else {}

## Turns any picture a player may have into one the game can draw: [image, look, whether layers are worn].
static func open(png: PackedByteArray) -> Array:
	var im := Image.new()
	if png.is_empty() or im.load_png_from_buffer(png) != OK or im.get_width() != im.get_height() or im.get_width() not in [64, 128, W]: return [paint(Look.DEFAULT), Look.DEFAULT.duplicate(), true]
	return from_image(im)

static func from_image(im: Image) -> Array:
	im.convert(Image.FORMAT_RGBA8)
	var o := read(im)
	if not o.is_empty(): return [im, o, true]
	# painted before layers existed, or a classic skin: neutral height and shine where missing, spare colours for gear
	var big := paint(Look.DEFAULT)
	if im.get_width() == 64:
		big.fill_rect(Rect2i(H, 0, H, H), Color(0.5, 0.5, 0.5))
		big.fill_rect(Rect2i(0, H, H, H), Color(0, 0.12, 0))
		im.resize(H, H, Image.INTERPOLATE_NEAREST)
		big.blit_rect(im, Rect2i(0, 0, H, H), Vector2i.ZERO)
	else:
		im.resize(W, W, Image.INTERPOLATE_NEAREST)
		big.blit_rect(im, Rect2i(0, 0, W, H), Vector2i.ZERO)
		big.blit_rect(im, Rect2i(0, H, H, H), Vector2i(0, H))
	return [big, Look.DEFAULT.duplicate(), false]
