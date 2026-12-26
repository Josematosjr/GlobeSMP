class_name Hull
extends RefCounted
## Builds chunky, bevelled, panelled shapes in code and joins them into one mesh, so a whole ship is a few draw calls.
## Every part is flat shaded. Colours sit in the vertices; one small pixel texture adds plates and seams.

enum {BODY, GLASS, GLOW}
const LIGHT := Color("b9b4b2")
const MID := Color("8e8a94")
const DARK := Color("4a4854")
const BLACK := Color("23222c")
const ORANGE := Color("e07a2c")
const AMBER := Color(1.0, 0.68, 0.22)
const BLUE := Color(0.3, 0.72, 1.0)

var v := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
var n := [PackedVector3Array(), PackedVector3Array(), PackedVector3Array()]
var c := [PackedColorArray(), PackedColorArray(), PackedColorArray()]
var u := [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
var t := Transform3D()
var flip := false
var grain := 0.25 ## panel pictures per metre
static var look: ShaderMaterial
static var rough := false ## builds the version seen from far away: big shapes only, no bevels
var coarse := rough ## the same for this one: rooms are built on a thread meanwhile

## A flat face. Points go around the edge either way; out says which side is the outside.
func face(p: Array, out: Vector3, col: Color, m := BODY) -> void:
	var q: Array = p.map(func(a: Vector3) -> Vector3:
		var b := t * a
		return Vector3(-b.x, b.y, b.z) if flip else b)
	var o := t.basis * out
	if flip: o.x = -o.x
	var nn: Vector3 = (q[2] - q[0]).cross(q[3 % q.size()] - q[1]) if q.size() > 3 else (q[1] - q[0]).cross(q[2] - q[0])
	if nn.length_squared() < 1e-10: return
	if nn.dot(o) < 0:
		nn = -nn
		q.reverse()
	nn = nn.normalized()
	var a := nn.abs()
	for i in range(1, q.size() - 1):
		for k in [0, i + 1, i]:
			var w: Vector3 = q[k]
			v[m].append(w)
			n[m].append(nn)
			c[m].append(col)
			u[m].append((Vector2(w.z, w.y) if a.x > a.y and a.x > a.z else (Vector2(w.x, w.z) if a.y > a.z else Vector2(w.x, w.y))) * grain)

static func ring(s: Array) -> Array: # [z, width, height, y, x, chamfer]
	var w: float = s[1] * 0.5
	var h: float = s[2] * 0.5
	var y: float = s[3]
	var x: float = s[4] if s.size() > 4 else 0.0
	var k: float = minf(s[5] if s.size() > 5 else 0.12, minf(w, h) * 0.98)
	return [Vector3(x + w - k, y + h, s[0]), Vector3(x + w, y + h - k, s[0]), Vector3(x + w, y - h + k, s[0]), Vector3(x + w - k, y - h, s[0]),
		Vector3(x - w + k, y - h, s[0]), Vector3(x - w, y - h + k, s[0]), Vector3(x - w, y + h - k, s[0]), Vector3(x - w + k, y + h, s[0])]

## A body along Z through bevelled rectangles: [z, width, height, y, x, chamfer].
func loft(sec: Array, col: Color, m := BODY) -> void:
	if coarse:
		if absf(sec[-1][0] - sec[0][0]) < 0.45: return
		if sec.size() > 3: sec = [sec[0], sec[sec.size() / 2], sec[-1]]
	for k in sec.size() - 1:
		var a := ring(sec[k])
		var b := ring(sec[k + 1])
		var mid := (Vector3(sec[k][4] if sec[k].size() > 4 else 0.0, sec[k][3], sec[k][0]) + Vector3(sec[k + 1][4] if sec[k + 1].size() > 4 else 0.0, sec[k + 1][3], sec[k + 1][0])) * 0.5
		if coarse:
			for i in 4: face([a[i * 2], a[(i * 2 + 2) % 8], b[(i * 2 + 2) % 8], b[i * 2]], (a[i * 2] + a[(i * 2 + 2) % 8]) * 0.5 - mid * Vector3(1, 1, 0) - Vector3(0, 0, a[0].z), col, m)
			continue
		for i in 8:
			var j := (i + 1) % 8
			face([a[i], a[j], b[j], b[i]], (a[i] + a[j] + b[i] + b[j]) * 0.25 - mid, col, m)
	if coarse: return
	face(ring(sec[0]), Vector3(0, 0, -1), col, m)
	face(ring(sec[-1]), Vector3(0, 0, 1), col, m)

func box(at: Vector3, size: Vector3, col: Color, k := 0.07, m := BODY) -> void:
	var z0 := at.z - size.z * 0.5
	var z1 := at.z + size.z * 0.5
	k = minf(k, minf(size.x, minf(size.y, size.z)) * 0.45)
	if coarse and size[size.max_axis_index()] < 0.9: return
	if k < 0.012 or coarse:
		var h := size * 0.5
		for a in 3: for s in [-1.0, 1.0]:
			var o := Vector3.ZERO
			o[a] = s
			var e := Vector3.ZERO
			e[(a + 1) % 3] = h[(a + 1) % 3]
			var g := Vector3.ZERO
			g[(a + 2) % 3] = h[(a + 2) % 3]
			var mid := at + o * h[a]
			face([mid - e - g, mid + e - g, mid + e + g, mid - e + g], o, col, m)
	else: loft([[z0, size.x - k * 2, size.y - k * 2, at.y, at.x, 0.001], [z0 + k, size.x, size.y, at.y, at.x, k], [z1 - k, size.x, size.y, at.y, at.x, k], [z1, size.x - k * 2, size.y - k * 2, at.y, at.x, 0.001]], col, m)

## A plate between two edges, for wings and fins. Each edge: [front, back] points, and a thickness.
func slab(a0: Vector3, a1: Vector3, ta: float, b0: Vector3, b1: Vector3, tb: float, col: Color, up := Vector3.UP, m := BODY) -> void:
	var p := [a0 + up * ta, a1 + up * ta, b1 + up * tb, b0 + up * tb]
	var q := [a0 - up * ta, a1 - up * ta, b1 - up * tb, b0 - up * tb]
	var mid := (a0 + a1 + b0 + b1) * 0.25
	face(p, up, col, m)
	face(q, -up, col, m)
	for i in 4:
		var j := (i + 1) % 4
		face([p[i], p[j], q[j], q[i]], (p[i] + p[j] + q[i] + q[j]) * 0.25 - mid, col, m)

## A flat-sided drum around an axis.
func drum(at: Vector3, axis: Vector3, r: float, h: float, sides: int, col: Color, r2 := -1.0, m := BODY) -> void:
	if r2 < 0: r2 = r
	if coarse:
		if maxf(r * 2.0, h) < 0.9: return
		sides = mini(sides, 5)
	var s := axis.normalized()
	var a := s.cross(Vector3.UP if absf(s.y) < 0.9 else Vector3.RIGHT).normalized()
	var b := s.cross(a)
	var lo := []
	var hi := []
	for i in sides:
		var g := TAU * (i + 0.5) / sides
		var d := a * cos(g) + b * sin(g)
		lo.append(at - s * h * 0.5 + d * r)
		hi.append(at + s * h * 0.5 + d * r2)
	for i in sides:
		var j := (i + 1) % sides
		face([lo[i], lo[j], hi[j], hi[i]], (lo[i] + lo[j] + hi[i] + hi[j]) * 0.25 - at, col, m)
	face(lo, -s, col, m)
	face(hi, s, col, m)

## Runs f for the right side, then mirrored for the left.
func pair(f: Callable) -> void:
	f.call()
	flip = not flip
	f.call()
	flip = not flip

func lamp(at: Vector3, size: Vector3, col := AMBER) -> void: box(at, size, col, 0.0, GLOW)

func mesh() -> ArrayMesh:
	var out := ArrayMesh.new()
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	for m in 3:
		for i in c[m].size(): c[m][i] = Color(c[m][i], 0.88 if m == BODY and self is Curved else 1.0 - 0.5 * m) # tells the shader what it is
	arr[Mesh.ARRAY_VERTEX] = v[0] + v[1] + v[2]
	if arr[Mesh.ARRAY_VERTEX].is_empty(): return out
	arr[Mesh.ARRAY_NORMAL] = n[0] + n[1] + n[2]
	arr[Mesh.ARRAY_COLOR] = c[0] + c[1] + c[2]
	arr[Mesh.ARRAY_TEX_UV] = u[0] + u[1] + u[2]
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out.surface_set_material(0, paint())
	return out

func node(at := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh()
	i.position = at
	return i

## Adds another mesh made here, moved and scaled.
func join(o: Hull, at: Vector3, k := 1.0) -> void:
	for m in 3:
		for i in o.v[m].size():
			v[m].append(o.v[m][i] * k + at)
			n[m].append(o.n[m][i])
			c[m].append(o.c[m][i])
			u[m].append(o.u[m][i] * k)

static func paint() -> ShaderMaterial:
	if look == null:
		look = ShaderMaterial.new()
		look.shader = preload("res://shaders/hull.gdshader")
		look.set_shader_parameter("plates", plates())
		look.set_shader_parameter("sheet", Curved.sheet())
		var im := Image.new()
		im.load_png_from_buffer(FileAccess.get_file_as_bytes("res://data/decals.map"))
		im.generate_mipmaps()
		look.set_shader_parameter("emblems", ImageTexture.create_from_image(im))
	return look

## Panel lines and worn plates, 16 pixels to a metre like the blocks.
static func plates() -> ImageTexture:
	var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var cells := [Rect2i(0, 0, 64, 64)]
	var done := []
	while not cells.is_empty():
		var q: Rect2i = cells.pop_back()
		var along := q.size.x >= q.size.y if q.size.x != q.size.y else r.randf() < 0.5
		var big := maxi(q.size.x, q.size.y)
		if big <= 14 or (big <= 34 and r.randf() < 0.5):
			done.append(q)
			continue
		var cut := r.randi_range(big / 3, big - big / 3)
		if along: cells.append_array([Rect2i(q.position, Vector2i(cut, q.size.y)), Rect2i(q.position + Vector2i(cut, 0), Vector2i(q.size.x - cut, q.size.y))])
		else: cells.append_array([Rect2i(q.position, Vector2i(q.size.x, cut)), Rect2i(q.position + Vector2i(0, cut), Vector2i(q.size.x, q.size.y - cut))])
	for q: Rect2i in done:
		var base := r.randf_range(0.8, 0.95)
		var slots := r.randf() < 0.12
		for y in q.size.y: for x in q.size.x:
			var k := base + r.randf_range(-0.025, 0.025)
			if x == 0 or y == 0: k = 0.6
			elif x == 1 or y == 1: k = minf(1.0, base + 0.09)
			elif slots and y % 3 == 0 and x > 2 and x < q.size.x - 2: k = 0.45
			elif (x == 3 or x == q.size.x - 2) and (y == 3 or y == q.size.y - 2) and q.size.x > 8 and q.size.y > 8: k = base - 0.2
			im.set_pixel(q.position.x + x, q.position.y + y, Color(k, k, k))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)
