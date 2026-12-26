class_name Tex
extends RefCounted
## Hands out block textures and item icons. The pictures are painted by design/tools/make_textures.py; the station's
## and the loot chests' are drawn in station_art.gd and tex_loot.gd, and a block nobody painted gets a plain one.

static var array_: Texture2DArray
static var small_: Texture2DArray
static var icons := {}
static var faces: Array = [] ## Image per layer, made when first asked for: see face()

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
	# a block that has no painted face yet
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	if l.pattern == "plant": TexPlaces.vines(im, l.color, s)
	else: for y in 16: for x in 16: im.set_pixel(x, y, TexPlaces.px(l, x, y, s, soft(x, y, s, 4), h(x, y, s)))
	return im

## The painted faces from design/tools/make_textures.py: "block.face" -> all its sizes from 16 to 1, one after the other.
static var art := {}
const FACE := 1364 ## bytes of one face: (256 + 64 + 16 + 4 + 1) * 4
static func _load_art() -> void:
	var raw := FileAccess.get_file_as_bytes("res://data/blocks.art.map").decompress_dynamic(16000000, FileAccess.COMPRESSION_GZIP)
	if raw.size() < 4: return
	var n := raw.decode_u32(0)
	var head: Dictionary = JSON.parse_string(raw.slice(4, 4 + n).get_string_from_utf8())
	for i in head.faces.size():
		art[head.faces[i]] = raw.slice(4 + n + i * FACE, 4 + n + (i + 1) * FACE)
		if head.loose[i]: loose[head.faces[i]] = true

static var loose := {} ## faces that the ground shaders may slide and mirror from block to block
## One bit per layer, 32 to a number: is it in loose? With turf: is it the top of turf, with more pictures right after it?
static func loose_bits(turf := false) -> PackedInt32Array:
	if art.is_empty(): _load_art()
	var out := PackedInt32Array()
	out.resize(32)
	for i in Data.layers.size():
		var l: Dictionary = Data.layers[i]
		if art.has("%s.grass_a" % l.id) and l.pattern == "grass_top" if turf else loose.has("%s.%s" % [l.id, l.pattern]): out[i >> 5] |= 1 << (i & 31)
	return out
## The same for blocks that each show as a cube of their own.
static func stout_bits() -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(32)
	for i in Data.layers.size(): if Data.layers[i].pattern in ["stone", "cobble", "ore", "log", "leaves", "noise", "soil"]: out[i >> 5] |= 1 << (i & 31)
	return out
## The same for painted windows, which light up at night.
static func glass_bits() -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(32)
	for i in Data.layers.size(): if Data.layers[i].pattern in ["window", "pane"] and not String(Data.layers[i].id).ends_with("_lit"): out[i >> 5] |= 1 << (i & 31)
	return out

## low: half as sharp, a quarter of the memory.
static func blocks(low := false) -> Texture2DArray:
	if low and small_: return small_
	if not low and array_: return array_
	if art.is_empty(): _load_art()
	var list: Array[Image] = []
	for i in Data.layers.size(): list.append(_layer(i, low))
	var out := Texture2DArray.new()
	out.create_from_images(list)
	if low: small_ = out
	else: array_ = out
	return out

static func _layer(i: int, low: bool) -> Image:
	var l: Dictionary = Data.layers[i]
	var key: String = "%s.%s" % [l.id, l.pattern]
	if art.has(key): return Image.create_from_data(8, 8, true, Image.FORMAT_RGBA8, art[key].slice(1024)) if low else Image.create_from_data(16, 16, true, Image.FORMAT_RGBA8, art[key])
	var im := draw(l, i * 31 + 7)
	# keep colour under holes, so distant mip levels don't darken
	var av: Color = l.color
	for y in 16: for x in 16: if im.get_pixel(x, y).a == 0.0: im.set_pixel(x, y, Color(av.r * 0.85, av.g * 0.85, av.b * 0.85, 0.0))
	if low: im.shrink_x2()
	im.generate_mipmaps()
	return im

## One face as a picture. Alpha says how much a pixel shines (see make_textures.py), so it is taken out here.
static func face(i: int) -> Image:
	if faces.is_empty(): faces.resize(Data.layers.size())
	if not faces[i]:
		if art.is_empty(): _load_art()
		var im := _layer(i, false)
		im.clear_mipmaps()
		for y in 16:
			for x in 16:
				var c := im.get_pixel(x, y)
				if c.a > 0: im.set_pixel(x, y, Color(c, 1.0))
		faces[i] = im
	return faces[i]

# ------------------------------------------------------------------ items
## Pictures and models painted by design/tools/make_items.py: "item" -> [first byte, packed size, faces, is it a flat drawing].
static var item_art := {}
static var item_file: PackedByteArray
static var models := {}
const PIC := 64

static func _item(id: String) -> PackedByteArray:
	if item_art.is_empty():
		for part in [""] + Data.PARTS: # each part of the game can bring pictures of its own items
			var file := "res://data/items%s.art.map" % ("." + part if part != "" else "")
			if not FileAccess.file_exists(file): continue
			var o := item_file.size()
			item_file.append_array(FileAccess.get_file_as_bytes(file))
			var at := o + 4 + item_file.decode_u32(o)
			for q in JSON.parse_string(item_file.slice(o + 4, at).get_string_from_utf8()):
				item_art[q[0]] = [at, int(q[2]), int(q[1]), bool(q[3])]
				at += int(q[2])
	if not item_art.has(id): return PackedByteArray()
	var i: Array = item_art[id]
	return item_file.slice(i[0], i[0] + i[1]).decompress(PIC * PIC * 4 + i[2] * 8, FileAccess.COMPRESSION_DEFLATE)

static func icon(id: String) -> Texture2D:
	if icons.has(id): return icons[id]
	var it: Dictionary = Data.item(id)
	if it.is_empty(): return null
	var t: Texture2D
	var tool := ToolArt.has(id)
	var raw := PackedByteArray() if tool else _item(id)
	if tool: t = ImageTexture.create_from_image(ToolArt.icon(id))
	elif raw.size(): t = ImageTexture.create_from_image(Image.create_from_data(PIC, PIC, false, Image.FORMAT_RGBA8, raw.slice(0, PIC * PIC * 4)))
	elif it.has("block") and Data.blocks[it.block].shape == "model": t = Models.icon(it.block)
	elif it.has("block") and Data.blocks[it.block].shape in ["cube", "liquid"]: t = _cube(Data.blocks[it.block])
	elif it.has("block"):
		var im: Image = face(Data.blocks[it.block].layer_side).duplicate()
		im.resize(48, 48, Image.INTERPOLATE_NEAREST)
		t = ImageTexture.create_from_image(im)
	else: # an item nobody painted yet: a plain lump of its colour
		var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		for y in 16:
			for x in 16: if Vector2(x - 7.5, y - 7.5).length() < 5.6: im.set_pixel(x, y, sh(Color(it.get("color", "#aaaaaa")), 1.25 - 0.045 * (x + y) * 0.7))
		im.resize(64, 64, Image.INTERPOLATE_NEAREST)
		t = ImageTexture.create_from_image(im)
	icons[id] = t
	return t

## The item as a small solid thing to hold, one block wide, coloured at its corners. Null for cubes and unpainted items.
const SIDES := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
const LIGHT := [0.78, 0.86, 1.1, 0.55, 1.0, 0.7]
static func model(id: String) -> ArrayMesh:
	if models.has(id): return models[id]
	var raw := _item(id)
	if raw.is_empty(): return null
	var n: int = item_art[id][2]
	var at := PIC * PIC * 4
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var col := PackedColorArray()
	pos.resize(n * 6); nor.resize(n * 6); col.resize(n * 6)
	for i in n:
		var f := raw[at]
		var p := Vector3(raw[at + 1], raw[at + 2], raw[at + 3])
		var size := Vector3(1, raw[at + 4], 1) if f < 2 else Vector3(raw[at + 4], 1, 1)
		var c := Color8(raw[at + 5], raw[at + 6], raw[at + 7])
		var k: float = LIGHT[f]
		c = Color(minf(1, c.r * k), minf(1, c.g * k), minf(1, c.b * k))
		at += 8
		var d: Vector3 = SIDES[f]
		var u := [Vector3.BACK, Vector3.RIGHT, Vector3.RIGHT][f >> 1] as Vector3
		var v := [Vector3.UP, Vector3.BACK, Vector3.UP][f >> 1] as Vector3
		var o := p + d.max(Vector3.ZERO) * size
		u *= size; v *= size
		var q := [o, o + u, o + u + v, o + v]
		var order := [0, 1, 2, 0, 2, 3] if u.cross(v).dot(d) < 0 else [0, 2, 1, 0, 3, 2]
		for j in 6:
			pos[i * 6 + j] = q[order[j]] / 16.0 - Vector3(0.5, 0.5, 0.5)
			nor[i * 6 + j] = d
			col[i * 6 + j] = c
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pos; a[Mesh.ARRAY_NORMAL] = nor; a[Mesh.ARRAY_COLOR] = col
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	models[id] = m
	return m

static func _cube(b: Dictionary) -> Texture2D:
	var top := face(b.layer_top)
	var side := face(b.layer_side)
	var im := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		for x in 48:
			var px := x - 24.0 + 0.5
			var py := y - 2.0
			# top diamond: 44 wide, 22 high
			var u := (px / 22.0 + py / 11.0) * 0.5
			var v := (py / 11.0 - px / 22.0) * 0.5
			var c := Color(0, 0, 0, 0)
			if u >= 0 and u < 1 and v >= 0 and v < 1: c = sh(top.get_pixel(int(u * 16), int(v * 16)), 1.12)
			elif px < 0 and px >= -22:
				var fy := (py - 11.0 - (px + 22.0) * 0.5) / 22.0
				if fy >= 0 and fy < 1: c = sh(side.get_pixel(int((px + 22) / 22 * 16), int(fy * 16)), 0.86)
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
