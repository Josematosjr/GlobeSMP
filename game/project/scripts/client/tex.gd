class_name Tex
extends RefCounted
## Draws every block texture and item icon from the colours in the data files, so new blocks need no art.

static var array_: Texture2DArray
static var small_: Texture2DArray
static var icons := {}
static var faces: Array = [] ## Image per layer

static func h(x: int, y: int, s: int) -> float:
	var n := (x * 374761393 + y * 668265263 + s * 974711) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0
static func sh(c: Color, k: float) -> Color: return Color(clampf(c.r * k, 0, 1), clampf(c.g * k, 0, 1), clampf(c.b * k, 0, 1), c.a)
static func soft(x: int, y: int, s: int, n: int) -> float: # tiling value noise, n cells across 16
	var fx := x * n / 16.0
	var fy := y * n / 16.0
	var ix := int(fx); var iy := int(fy)
	var tx := fx - ix; var ty := fy - iy
	return lerpf(lerpf(h(ix % n, iy % n, s), h((ix + 1) % n, iy % n, s), tx), lerpf(h(ix % n, (iy + 1) % n, s), h((ix + 1) % n, (iy + 1) % n, s), tx), ty)

static func draw(l: Dictionary, s: int) -> Image:
	if l.pattern.begins_with("st_") or l.id in ["exchange_terminal", "station_window"]: return StationArt.draw(l, s)
	if l.pattern == "loot": return TexLoot.draw(l, s)
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var c: Color = l.color
	for y in 16:
		for x in 16:
			var r := h(x, y, s)
			var m := soft(x, y, s, 4)
			var k := 1.0
			var o := c
			match l.pattern:
				"noise": k = 0.86 + 0.16 * r + 0.12 * m
				"stone", "ore": k = 0.88 + 0.2 * soft(x, y * 2 % 16, s, 4) + 0.06 * r
				"sand": k = 0.94 + 0.1 * r
				"snow": k = 0.965 + 0.04 * r
				"wool": k = 0.93 + 0.05 * float((x + y) % 2) + 0.04 * r
				"cobble":
					var row := y / 4
					var bx := (x + row * 3) % 16
					k = (0.82 + 0.34 * h(bx / 5, row, s)) * (0.95 + 0.08 * r)
					if y % 4 == 0 or bx % 5 == 0: k = 0.62
				"brick":
					var row := y / 4
					var bx := (x + (row % 2) * 4) % 16
					k = 0.95 + 0.1 * h(bx / 8, row, s) + 0.05 * r
					if y % 4 == 3 or bx % 8 == 7: k = 0.7
				"planks":
					var row := y / 4
					k = 0.93 + 0.1 * h(row, 3, s) + 0.06 * h(x / 3, y, s)
					if y % 4 == 3: k = 0.72
					if x == (row * 5 + 2) % 16: k *= 0.82
				"log": k = 0.78 + 0.3 * h(x, y / 5, s) * (0.6 + 0.4 * h(x, 1, s)) + (0.0 if x % 4 else -0.1)
				"log_top":
					var d := maxf(absf(x - 7.5), absf(y - 7.5))
					o = c.lerp(Color(0.85, 0.7, 0.48), 0.65) if d < 7 else c
					k = 0.9 + 0.13 * float(int(d) % 2) + 0.05 * r
				"grass_top": k = 0.88 + 0.12 * m + 0.14 * r
				"grass_side":
					k = 0.86 + 0.16 * r + 0.12 * m
					if y < 3 + int(h(x, 0, s) * 3.0):
						o = l.top
						k = 0.84 + 0.18 * r
				"leaves":
					k = 0.72 + 0.42 * r * m + 0.14 * r
					if h(x, y, s + 9) < 0.17: o.a = 0.0
				"glass":
					o = c if (x == 0 or y == 0 or x == 15 or y == 15) or (absi(x - y) < 1 and x > 2 and x < 7) else Color(0, 0, 0, 0)
				"ice": k = 0.95 + 0.1 * soft(x, y, s, 3) + (0.08 if (x + y * 2) % 11 == 0 else 0.0)
				"crystal":
					k = 0.7 + 0.25 * float((x + y) / 4 % 3) + 0.12 * float(absi(x - y) % 7 == 0)
				"metal":
					k = 0.97 + 0.04 * r
					if x == 0 or y == 0: k = 1.12
					if x == 15 or y == 15: k = 0.75
					if (x in [2, 13]) and (y in [2, 13]): k = 0.7
				"panel":
					k = 0.98 + 0.02 * r
					if x == 0 or y == 0: k = 0.78
					if x == 1 or y == 1: k = 1.08
					if y == 8 and x > 4 and x < 12: k = 0.85
				"lamp":
					k = 1.1 - 0.02 * maxf(absf(x - 7.5), absf(y - 7.5))
					if x == 0 or y == 0 or x == 15 or y == 15: k = 0.6
				"crate":
					k = 0.95 + 0.08 * h(x / 3, y, s)
					if x < 2 or y < 2 or x > 13 or y > 13: k = 0.72
					if absi(x - 8) < 2 and y in range(6, 10): o = Color(0.85, 0.75, 0.45)
				"furnace":
					k = 0.88 + 0.14 * r
					if x in range(3, 13) and y in range(8, 14):
						o = Color(1.0, 0.5 + 0.3 * r, 0.15) if y > 10 else Color(0.1, 0.1, 0.12)
						k = 1.0
					if y in range(3, 5) and x in range(3, 13): k = 0.55
				"table":
					k = 0.93 + 0.1 * h(x / 3, y, s)
					if y < 3: k = 0.75
					if x in [3, 4, 11, 12] and y > 4 and y < 12: k = 0.6
				"table_top":
					k = 0.95 + 0.06 * r
					if x % 5 == 0 or y % 5 == 0: k = 0.72
				"plant": o = Color(0, 0, 0, 0)
				_: o = TexPlaces.px(l, x, y, s, m, r)
			if l.pattern == "ore":
				var g := soft(x, y, s + 5, 5)
				if g > 0.64: o = l.ore; k = 0.9 + 0.25 * r
				elif g > 0.59: k *= 0.75
			var a := o.a
			o = sh(o, k)
			o.a = a
			im.set_pixel(x, y, o)
	if l.pattern == "plant": _plant(im, l, s)
	return im

static func _plant(im: Image, l: Dictionary, s: int) -> void:
	var c: Color = l.color
	var id: String = l.id
	var green := Color(0.36, 0.55, 0.26)
	if id.contains("vines"): return TexPlaces.vines(im, c, s)
	if id == "torch":
		for y in range(6, 16): for x in [7, 8]: im.set_pixel(x, y, sh(Color(0.5, 0.35, 0.18), 0.9 + 0.2 * h(x, y, s)))
		for y in range(3, 6): for x in range(6, 10): im.set_pixel(x, y, Color(1, 0.75 + 0.05 * y, 0.35))
		im.set_pixel(7, 2, Color(1, 0.95, 0.7)); im.set_pixel(8, 2, Color(1, 0.95, 0.7))
		return
	var flower: bool = id.contains("flower")
	var bush: bool = id.contains("bush")
	var crop: bool = id.contains("wheat") or id.contains("grain")
	var tall := 9 if id.contains("sprout") else 15
	if id == "dead_bush" or bush:
		for i in 26:
			var x := 2 + int(h(i, 1, s) * 12)
			var y := 4 + int(h(i, 2, s) * 11)
			for j in 3:
				var q := Vector2i(clampi(x + j % 2, 0, 15), clampi(y + j / 2, 0, 15))
				im.set_pixelv(q, sh(green if id != "dead_bush" else c, 0.7 + 0.5 * h(i, j, s)))
		for y in range(12, 16): im.set_pixel(8, y, Color(0.35, 0.25, 0.15))
		if id != "dead_bush":
			for i in 7:
				var x := 2 + int(h(i, 5, s) * 11)
				var y := 4 + int(h(i, 6, s) * 8)
				for q in [Vector2i(x, y), Vector2i(x + 1, y), Vector2i(x, y + 1), Vector2i(x + 1, y + 1)]: im.set_pixelv(q, sh(c, 1.0 + 0.2 * h(q.x, q.y, s)))
		return
	for b in (3 if flower else 8):
		var x := 2.0 + h(b, 1, s) * 12.0
		var lean := (h(b, 2, s) - 0.5) * 0.5
		var top := int(tall * (0.55 + 0.45 * h(b, 3, s)))
		for y in top:
			var px := clampi(int(x + lean * y), 0, 15)
			var col := (green if flower else c) if not crop or y < top - 5 else c
			if crop and y < top - 5: col = c.lerp(green, 0.5)
			im.set_pixel(px, 15 - y, sh(col, 0.65 + 0.5 * float(y) / top))
			if crop and y >= top - 5 and px < 15: im.set_pixel(px + 1, 15 - y, sh(c, 0.85 + 0.3 * h(px, y, s)))
		if flower:
			var px := clampi(int(x + lean * top), 1, 14)
			for q in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var v = Vector2i(px, 15 - top) + q
				if v.y >= 0: im.set_pixelv(v, Color(1, 0.95, 0.6) if q == Vector2i.ZERO else c)

## low: half as sharp, a quarter of the memory.
static func blocks(low := false) -> Texture2DArray:
	if low:
		if not small_:
			blocks()
			small_ = Texture2DArray.new()
			var half: Array[Image] = []
			for i in array_.get_layers():
				var im := array_.get_layer_data(i)
				im.clear_mipmaps()
				im.shrink_x2()
				im.generate_mipmaps()
				half.append(im)
			small_.create_from_images(half)
		return small_
	if array_: return array_
	var list: Array[Image] = []
	for i in Data.layers.size():
		var im := draw(Data.layers[i], i * 31 + 7)
		# keep colour under holes, so distant mip levels don't darken
		var av: Color = Data.layers[i].color
		for y in 16: for x in 16: if im.get_pixel(x, y).a == 0.0: im.set_pixel(x, y, Color(av.r * 0.85, av.g * 0.85, av.b * 0.85, 0.0))
		faces.append(im.duplicate())
		im.generate_mipmaps()
		list.append(im)
	array_ = Texture2DArray.new()
	array_.create_from_images(list)
	return array_

const ART := {
	"pickaxe": ["..HHHHH.....", ".HHHHHHH.....", "......SHH....", ".....S..HH...", "....S....HH..", "...S.....HH..", "..S.......H..", ".S........H..", "S............"],
	"axe": ["...HHH...", "..HHHHH..", "..HHHSH..", "...HS.H..", "...S.....", "..S......", ".S.......", "S........"],
	"shovel": [".....HHH", "....HHHH", "....HHHH", "....SHH.", "...S....", "..S.....", ".S......", "S......."],
	"sword": ["........HH", ".......HHH", "......HHH.", ".....HHH..", "....HHH...", ".S.HHH....", "..SHH.....", "..SS......", ".S..S.....", "S........."],
	"hoe": ["..HHHH", "..H.S.", "...S..", "..S...", ".S....", "S....."],
	"ingot": ["....LLLLLL", "...LHHHHHH", "..LHHHHHHD", ".LHHHHHHDD", "HHHHHHHDD.", "DDDDDDDD.."],
	"lump": ["...LHH...", "..LHHHHD.", ".LHHHDHHD", "LHHHHHHHD", "HHDHHHHDD", ".HHHHDDD.", "..DDDD..."],
	"gem": ["...LL...", "..LHHL..", ".LHHHHD.", "LHHHHHHD", "HHHHHHDD", ".HHHHDD.", "..HHDD..", "...DD..."],
	"stick": [".......SS", "......SS.", ".....SS..", "....SS...", "...SS....", "..SS.....", ".SS......", "SS......."],
	"food": ["....SS...", "...LHHH..", "..LHHHHH.", ".LHHHHHHD", ".HHHHHHHD", ".HHHHHHDD", "..HHHHDD.", "...DDDD.."],
	"seed": [".LH....", ".HD..LH", ".....HD", "..LH...", "..HD.LH", "LH...HD", "HD....."],
	"plate": ["LLLLLLLLL", "LHHHHHHHD", "LHDHHHDHD", "LHHHHHHHD", "LHHHHHHHD", "LHDHHHDHD", "LHHHHHHHD", "DDDDDDDDD"],
	"gear": ["...HH...", ".HHHHHH.", ".HH..HH.", "HH....HH", "HH....HH", ".HH..HH.", ".HHHHHH.", "...HH..."],
	"cell": ["..DDDD..", ".LHHHHD.", ".LHHHHD.", ".LWWWWD.", ".LHHHHD.", ".LWWWWD.", ".LHHHHD.", ".LHHHHD.", "..DDDD.."],
	"tank": ["...DD...", "..DDDD..", ".LHHHHD.", ".LHHHHD.", ".LHWWHD.", ".LHWWHD.", ".LHHHHD.", ".LHHHHD.", "..DDDD.."],
	"helmet": ["..LLLLLL..", ".LHHHHHHD.", "LHHHHHHHHD", "LHWWWWWWHD", "LHWWWWWWHD", "LHWWWWWWHD", ".LHHHHHHD.", "..DDDDDD.."],
	"suit": [".HH....HH.", "HHHHWWHHHH", "HHHHHHHHHH", "HH.HHHH.HH", "HH.HWWH.HH", "...HHHH...", "...HHHH...", "...HDDH...", "...HD.H...", "...HD.H..."],
	"part": ["HHHHHHHH", "HDDDDDDH", "HDWDDWDH", "HDDHHDDH", "HDDHHDDH", "HDWDDWDH", "HDDDDDDH", "HHHHHHHH"],
	"ship": [".....HH.....", "....LHHD....", "....LWWD....", "....LWWD....", "...LHHHHD...", "..LHHHHHHD..", ".LHHHHHHHHD.", "LHHDHHHHDHHD", "HD..HHHH..HD", "D...OHHO...D", "....O..O...."],
	"rover": ["..LLLLLL....", ".LWWWWWHD...", "LHHHHHHHHHHD", "HHHHHHHHHHHD", ".KK.....KK..", "KKKK...KKKK.", ".KK.....KK.."],
	"generic": ["..LLLL..", ".LHHHHD.", "LHHHHHHD", "LHHHHHHD", "LHHHHHHD", ".DHHHHD.", "..DDDD.."],
}

static func icon(id: String) -> Texture2D:
	if icons.has(id): return icons[id]
	var it: Dictionary = Data.item(id)
	var t: Texture2D
	if it.is_empty(): return null
	if it.has("block") and Data.blocks[it.block].shape == "cube": t = _cube(Data.blocks[it.block])
	elif it.has("block") and Data.blocks[it.block].shape == "cross":
		blocks()
		var im: Image = faces[Data.blocks[it.block].layer_side].duplicate()
		im.resize(48, 48, Image.INTERPOLATE_NEAREST)
		t = ImageTexture.create_from_image(im)
	else:
		var kind: String = it.get("icon", "generic")
		if it.has("vehicle"): kind = "ship" if it.vehicle.kind == "ship" else "rover"
		var rows: Array = ART.get(kind, ART.generic)
		var c := Color(it.get("color", "#aaaaaa"))
		var pal := {"H": c, "L": c.lightened(0.35), "D": c.darkened(0.35), "S": Color(0.45, 0.31, 0.17), "W": Color(0.6, 0.88, 1.0), "O": Color(1, 0.6, 0.2), "K": Color(0.12, 0.12, 0.14)}
		var w := 0
		for r in rows: w = maxi(w, r.length())
		var n := maxi(w, rows.size())
		var im := Image.create(n + 2, n + 2, false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] != ".": im.set_pixel(x + 1 + (n - w) / 2, y + 1 + (n - rows.size()) / 2, pal[rows[y][x]])
		# dark outline
		var o := im.duplicate()
		for y in n + 2:
			for x in n + 2:
				if im.get_pixel(x, y).a > 0: continue
				for q in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var v: Vector2i = Vector2i(x, y) + q
					if v.x >= 0 and v.y >= 0 and v.x < n + 2 and v.y < n + 2 and im.get_pixelv(v).a > 0:
						o.set_pixel(x, y, Color(0.05, 0.06, 0.09, 0.75))
						break
		o.resize((n + 2) * 4, (n + 2) * 4, Image.INTERPOLATE_NEAREST)
		t = ImageTexture.create_from_image(o)
	icons[id] = t
	return t

static func _cube(b: Dictionary) -> Texture2D:
	blocks()
	var top: Image = faces[b.layer_top]
	var side: Image = faces[b.layer_side]
	var im := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var px := x - 24.0 + 0.5
			var py := y - 2.0
			# top diamond: 44 wide, 22 high
			var u := (px / 22.0 + py / 11.0) * 0.5
			var v := (py / 11.0 - px / 22.0) * 0.5
			var c := Color(0, 0, 0, 0)
			if u >= 0 and u < 1 and v >= 0 and v < 1: c = top.get_pixel(int(u * 16), int(v * 16))
			elif px < 0 and px >= -22:
				var fy := (py - 11.0 - (px + 22.0) * 0.5) / 22.0
				if fy >= 0 and fy < 1: c = sh(side.get_pixel(int((px + 22) / 22 * 16), int(fy * 16)), 0.8)
			elif px >= 0 and px < 22:
				var fy := (py - 22.0 + px * 0.5) / 22.0
				if fy >= 0 and fy < 1: c = sh(side.get_pixel(int(px / 22 * 16), int(fy * 16)), 0.62)
			if c.a > 0: im.set_pixel(x, y, c)
	return ImageTexture.create_from_image(im)

static func cracks() -> Array:
	var out := []
	for st in 6:
		var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		for w in 3 + st * 2:
			var p := Vector2(8, 8)
			var d := Vector2.from_angle(w * 2.4 + 0.3)
			for i in 3 + st * 2:
				p += d.rotated((h(w, i, 3) - 0.5) * 1.6)
				if p.x < 0 or p.y < 0 or p.x >= 16 or p.y >= 16: break
				im.set_pixel(int(p.x), int(p.y), Color(0, 0, 0, 0.65))
		out.append(ImageTexture.create_from_image(im))
	return out
