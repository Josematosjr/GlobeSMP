class_name Models
extends RefCounted
## Shapes of all blocks with "shape": "model": furniture, doors, pads. A shape is a function with the same name in
## client/models_<part>.gd (part: one of Data.PARTS), found by itself: func chair(m: Models.Maker) -> void.
## The C++ core joins them into the land, so a room full of furniture costs one draw call for each 32 blocks.
## Each shape is built facing south (+z) as if placed by somebody who looks north. Units are sixteenths of a block,
## x and z from -8 to 8 with 0 in the middle of the cell, y from 0 at the floor.

const WIDE := 1.45 ## how far the lid of a chest opens. A little less than upright, so a wall behind it hides nothing.
enum {LAMP, PLATE, WOOD, CLOTH, PLAIN, GLASS} ## materials. The first is as bright as its colour, the others are lit.

class Maker extends Hull:
	const LINKS := {"right": 1, "left": 2, "up": 4, "down": 8, "front": 16, "back": 32}
	var parts := []
	var mat := PLATE ## material of the shapes that follow
	var tint := 0 ## 1 or 2: the shapes that follow are multiplied with that colour of the block. Draw them in white and greys.
	func _init() -> void: part()
	## What follows is only there when the neighbours on these sides are joined ("left right") or not joined.
	func part(joined := "", apart := "") -> void:
		parts.append({"need": _sides(joined), "not": _sides(apart), "pos": PackedVector3Array(), "nor": PackedVector3Array(), "col": PackedColorArray(), "tint": PackedByteArray()})
	func _sides(s: String) -> int:
		var k := 0
		for q in s.split(" ", false): k |= LINKS[q]
		return k
	func face(p: Array, out: Vector3, col: Color, m := BODY) -> void:
		var q: Array = p.map(func(a: Vector3) -> Vector3:
			var b := t * a
			return Vector3(-b.x, b.y, b.z) if flip else b)
		var o := t.basis * out
		if flip: o.x = -o.x
		var nn: Vector3 = (q[2] - q[0]).cross(q[3] - q[1]) if q.size() > 3 else (q[1] - q[0]).cross(q[2] - q[0])
		if nn.length_squared() < 1e-6: return
		if nn.dot(o) < 0:
			nn = -nn
			q.reverse()
		nn = nn.normalized()
		var d: Dictionary = parts[-1]
		col.a = [mat, GLASS, LAMP][m] / 255.0
		for i in range(1, q.size() - 1):
			for k in [0, i + 1, i]:
				d.pos.append((q[k] + Vector3(8, 0, 8)) / 16.0)
				d.nor.append(nn)
				d.col.append(col)
				d.tint.append(tint)
	## A box between two corners with bevelled edges. Its underside is flat, soft() rounds that as well.
	func block(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, col: Color, k := 0.6, m := BODY, under := false) -> void:
		var a := Vector3(minf(x0, x1), minf(y0, y1), minf(z0, z1))
		var b := Vector3(maxf(x0, x1), maxf(y0, y1), maxf(z0, z1))
		k = minf(k, minf(b.x - a.x, minf(b.y - a.y, b.z - a.z)) * 0.45)
		var lo := k if under else 0.0
		var mid := (a + b) * 0.5
		var P := func(x: float, y: float, z: float) -> Vector3: return Vector3(b.x if x > 0 else a.x, b.y if y > 0 else a.y, b.z if z > 0 else a.z)
		var put := func(pts: Array) -> void:
			var c := Vector3.ZERO
			for q in pts: c += q
			face(pts, c / pts.size() - mid, col, m)
		# the six sides, drawn in by the bevel
		for s in [-1.0, 1.0]:
			put.call([P.call(s, 1, 1) + Vector3(0, -k, -k), P.call(s, 1, -1) + Vector3(0, -k, k), P.call(s, -1, -1) + Vector3(0, lo, k), P.call(s, -1, 1) + Vector3(0, lo, -k)])
			put.call([P.call(1, 1, s) + Vector3(-k, -k, 0), P.call(-1, 1, s) + Vector3(k, -k, 0), P.call(-1, -1, s) + Vector3(k, lo, 0), P.call(1, -1, s) + Vector3(-k, lo, 0)])
			if s > 0 or t.basis.y.y < 0.99 or absf((t * a).y) > 0.01: # nobody sees what lies flat on the floor
				var i := k if s > 0 or under else 0.0
				put.call([P.call(1, s, 1) + Vector3(-i, 0, -i), P.call(-1, s, 1) + Vector3(i, 0, -i), P.call(-1, s, -1) + Vector3(i, 0, i), P.call(1, s, -1) + Vector3(-i, 0, i)])
		if k < 0.05: return
		for x in [-1.0, 1.0]: for z in [-1.0, 1.0]: # upright edges
			var e: Vector3 = P.call(x, 1, z) + Vector3(0, -k, 0)
			var f: Vector3 = P.call(x, -1, z) + Vector3(0, lo, 0)
			put.call([e + Vector3(-x * k, 0, 0), e + Vector3(0, 0, -z * k), f + Vector3(0, 0, -z * k), f + Vector3(-x * k, 0, 0)])
		for y in [1.0, -1.0] if under else [1.0]:
			for s in [-1.0, 1.0]:
				var ex: Vector3 = P.call(s, y, 1)
				var ez: Vector3 = P.call(s, y, -1)
				put.call([ex + Vector3(-s * k, 0, -k), ez + Vector3(-s * k, 0, k), ez + Vector3(0, -y * k, k), ex + Vector3(0, -y * k, -k)])
				ex = P.call(1, y, s)
				ez = P.call(-1, y, s)
				put.call([ex + Vector3(-k, 0, -s * k), ez + Vector3(k, 0, -s * k), ez + Vector3(k, -y * k, 0), ex + Vector3(-k, -y * k, 0)])
			for x in [-1.0, 1.0]: for z in [-1.0, 1.0]:
				var e: Vector3 = P.call(x, y, z)
				put.call([e + Vector3(-x * k, 0, -z * k), e + Vector3(0, -y * k, -z * k), e + Vector3(-x * k, -y * k, 0)])
	func soft(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, col: Color, k := 1.2, m := BODY) -> void: block(x0, y0, z0, x1, y1, z1, col, k, m, true)
	## Small parts: a plain box.
	func bar(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, col: Color, m := BODY) -> void: block(x0, y0, z0, x1, y1, z1, col, 0.0, m)
	func light(x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, col := AMBER) -> void: block(x0, y0, z0, x1, y1, z1, col, 0.0, GLOW)
	## An upright round thing standing at y0.
	func post(x: float, y0: float, z: float, r: float, h: float, col: Color, sides := 8, r2 := -1.0, m := BODY) -> void: drum(Vector3(x, y0 + h * 0.5, z), Vector3.UP, r, h, sides, col, r2, m)

static var made := {} ## name -> parts
static var makers: Array = []

static func parts(name: String) -> Array:
	if made.has(name): return made[name]
	if makers.is_empty():
		for p in Data.PARTS:
			var path := "res://scripts/client/models_%s.gd" % p
			if ResourceLoader.exists(path): makers.append(load(path).new())
	var m := Maker.new()
	var call_ := name.split("@") # "lasagna@4" is func lasagna(m, 4): one shape in several sizes
	for q in makers:
		if q.has_method(call_[0]):
			if call_.size() > 1: q.call(call_[0], m, int(call_[1]))
			else: q.call(name, m)
			made[name] = m.parts.filter(func(d): return not d.pos.is_empty())
			return made[name]
	if name != "": push_error("No shape named " + name)
	return []

## Hands all shapes to the core. Once, before the first world is drawn.
static func send() -> void: GlobeWorld.set_models(Data.models.map(func(n): return {"parts": parts(n)}))

static func triangles(name: String) -> int: return parts(name).reduce(func(k, d): return k + d.pos.size() / 3, 0)

## A block as a mesh of its own, such as a door that is swinging, for the same shader as the land. links: see Maker.LINKS.
## shape: only this part of it, such as the lid of a chest.
static func mesh(id: int, links := 0, light := Vector2.ONE, shape := "") -> ArrayMesh:
	var b: Dictionary = Data.blocks[id]
	var out := ArrayMesh.new()
	var pos := PackedVector3Array()
	var col := PackedColorArray()
	var more := PackedByteArray()
	for d in parts(shape if shape else b.get("model", "")):
		if (links & d.need) != d.need or links & d.get("not"): continue
		pos.append_array(d.pos)
		for i in d.col.size():
			var c: Color = d.col[i]
			col.append(Color(Color(b.tints[d.tint[i] - 1]) * c, c.a) if d.tint[i] else c)
			var n: Vector3 = d.nor[i] / (absf(d.nor[i].x) + absf(d.nor[i].y) + absf(d.nor[i].z))
			var o := Vector2(n.x, n.z)
			if n.y < 0: o = Vector2((1 - absf(n.z)) * (-1 if n.x < 0 else 1), (1 - absf(n.x)) * (-1 if n.z < 0 else 1))
			more.append_array([roundi((o.x * 0.5 + 0.5) * 254), roundi((o.y * 0.5 + 0.5) * 254), int(light.x * 255), int(light.y * 255)])
	if pos.is_empty(): return out
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_CUSTOM0] = more
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return out

const SHADE := [0.80, 0.62, 1.10, 0.5, 0.96, 0.6] ## +x -x +y -y +z -z, light for pictures and things in the hand
## All triangles of a block with their colours, shaded, in blocks around the middle of its floor: {"pos", "nor", "col"}.
static func solid(id: int, links := 0) -> Dictionary:
	var b: Dictionary = Data.blocks[id]
	var out := {"pos": PackedVector3Array(), "nor": PackedVector3Array(), "col": PackedColorArray()}
	if b.has("cut"):
		_cut(b, links, out)
		return out
	var mid := Vector3(0.5, 0, 0.5)
	for d in parts(b.get("model", "")):
		if (links & d.need) != d.need or links & d.get("not"): continue
		for i in d.pos.size():
			var n: Vector3 = d.nor[i]
			var c: Color = d.col[i]
			var glow := c.a8 == LAMP
			if d.tint[i]: c *= Color(b.tints[d.tint[i] - 1])
			var k: float = n.x * n.x * SHADE[0 if n.x > 0 else 1] + n.y * n.y * SHADE[2 if n.y > 0 else 3] + n.z * n.z * SHADE[4 if n.z > 0 else 5]
			if not glow: c = Color(c.r * k, c.g * k, c.b * k)
			out.pos.append(d.pos[i] - mid)
			out.nor.append(n)
			out.col.append(Color(c, 1))
	return out

## Stairs and slabs: their boxes, coloured from the pictures of the block they are cut from.
static func _cut(b: Dictionary, links: int, out: Dictionary) -> void:
	for x in b.boxes:
		if x.size() > 6 and (links & int(x[6])) != int(x[6]): continue
		for f in 6:
			var a := f >> 1
			var u: int = [2, 0, 0][a]
			var v: int = [1, 2, 1][a]
			var im := Tex.face(b.layer_top if a == 1 else b.layer_side)
			var n := Vector3.ZERO
			n[a] = -1 if f & 1 else 1
			for i in range(int(x[u]), ceili(x[u + 3])): for j in range(int(x[v]), ceili(x[v + 3])):
				var c := im.get_pixel(clampi(i, 0, 15), clampi(j if a == 1 else 15 - j, 0, 15))
				if c.a < 0.4: continue
				var q := []
				for e in [[0, 0], [1, 0], [1, 1], [0, 1]]:
					var p := Vector3.ZERO
					p[a] = x[a] if f & 1 else x[a + 3]
					p[u] = i + e[0]
					p[v] = j + e[1]
					q.append(p / 16.0 - Vector3(0.5, 0, 0.5))
				var back: bool = (q[1] - q[0]).cross(q[2] - q[0]).dot(n) > 0
				for e in [0, 2, 1, 0, 3, 2] if back else [0, 1, 2, 0, 2, 3]:
					out.pos.append(q[e])
					out.nor.append(n)
					out.col.append(Color(c.r * SHADE[f], c.g * SHADE[f], c.b * SHADE[f]))

## Neighbours to show in a picture, so a fence is not just a post.
static func _links(b: Dictionary) -> int: return 3 if b.has("join") and (b.get("tall", false) or b.join in ["pane", "energy_barrier"]) else 0

static func icon(id: int, size := 64) -> Texture2D:
	var s := solid(id, _links(Data.blocks[id]))
	return ImageTexture.create_from_image(Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, GlobeWorld.draw_icon(s.pos, s.col, size)))

## To hold in the hand: about one block large, whatever its size, coloured at the corners.
static var held_made := {}
static func held(id: int) -> ArrayMesh:
	if held_made.has(id): return held_made[id]
	var s := solid(id, _links(Data.blocks[id]))
	var box := AABB(s.pos[0], Vector3.ZERO)
	for p in s.pos: box = box.expand(p)
	var k := 1.0 / maxf(0.5, box.size[box.size.max_axis_index()])
	var mid := box.get_center()
	for i in s.pos.size(): s.pos[i] = (s.pos[i] - mid) * k
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = s.pos
	arr[Mesh.ARRAY_NORMAL] = s.nor
	arr[Mesh.ARRAY_COLOR] = s.col
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	held_made[id] = m
	return m

## Fine structure of the materials, 16 pixels to a block: plates, wood, cloth, plain.
static var _grain: Texture2DArray
static func grain() -> Texture2DArray:
	if _grain: return _grain
	var list: Array[Image] = [Hull.plates().get_image()]
	list[0].convert(Image.FORMAT_L8)
	for y in 64: for x in 64: # softer than on a ship: people stand right in front of it
		var v := lerpf(0.97, list[0].get_pixel(x, y).r, 0.4)
		list[0].set_pixel(x, y, Color(v, v, v))
	list[0].generate_mipmaps()
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for k in 3:
		var im := Image.create(64, 64, false, Image.FORMAT_L8)
		var row := []
		for y in 64: row.append(r.randf_range(-0.05, 0.05))
		for y in 64: for x in 64:
			var v := 0.95
			match k:
				0: # boards of eight pixels with streaks along them
					var board := y / 8
					v = 0.9 + row[board] * 0.8 + row[y] * 0.9 + (0.05 if posmod(x + board * 23, 32) < 11 and y % 3 == 0 else 0.0) + r.randf_range(-0.012, 0.012)
					if y % 8 == 0: v = 0.72
				1: v = 0.93 + (0.035 if (x + y) % 2 == 0 else -0.035) + r.randf_range(-0.03, 0.03)
				2: v = 0.96 + r.randf_range(-0.02, 0.02)
			im.set_pixel(x, y, Color(v, v, v))
		im.generate_mipmaps()
		list.append(im)
	_grain = Texture2DArray.new()
	_grain.create_from_images(list)
	return _grain
