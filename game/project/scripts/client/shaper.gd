class_name Shaper
extends RefCounted
## Builds animals and tools the way Figure builds people: blocks with soft edges, one mesh, one small painted picture.
## Everything is a "loft": a chain of rectangles along a line, each tied to one or two bones. After all shapes are added,
## finish() finds a place in the picture for every face and paints it. Lengths are in blocks; front is +z, y is up.
## Safe to use in another thread.

enum {RIGHT, LEFT, TOP, BOTTOM, START, END}
var width := 32 ## of the picture; it is square and grows up to WIDEST
const WIDEST := 256
var px := 1.0 / 16.0 ## the shape's own dot, in blocks: one dot in the picture where a style doesn't ask for finer ones
var unit := 0.032 ## how wide the soft edges are
var tris := 0
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _t := PackedFloat32Array()
var _u := PackedVector2Array() ## first inside the face, then in the picture
var _c := PackedColorArray()
var _e := PackedFloat32Array()
var _b := PackedInt32Array()
var _w := PackedFloat32Array()
var _i := PackedInt32Array()
var _extra := PackedInt32Array() ## triangles only seen from near
var _stand := PackedInt32Array() ## triangles only seen from far away
var only := 0 ## what is added now is seen 0 always, 1 only from near (a detail), 2 only from far away (something plain in its place), see mesh
var _of := PackedInt32Array() ## which face a corner belongs to
var faces: Array = [] ## [length, breadth, style, side, points along it, breadth direction, half breadth]
var spots: Array = [] ## Rect2i of every face in the picture
var dots := 0.0 ## dots per block that did fit

## One rectangle of a loft: middle, half width (along x), half height, bone, second bone and its share.
static func at(x: float, y: float, z: float, hw: float, hh: float, b := 0, b2 := -1, k := 0.0) -> Array:
	return [Vector3(x, y, z), hw, hh, b, b if b2 < 0 else b2, k]

## style: see Coat. o: xf Transform3D, bev share of rounding 0..1, caps "both|start|end|none", twin: bone distance of a
## mirrored copy on the other side (-1 none), up: a fixed height direction for all rectangles, so that feet stand flat,
## wing: for what reaches sideways, like fins: half width is then the depth of the fin and half height its thickness, at any slant;
## wing 2: the depth is measured straight from front to back, so that the pieces of a broad wing meet without a gap,
## skip: sides nobody can see, [RIGHT, BOTTOM ...], to save triangles.
func loft(style: Dictionary, s: Array, o := {}) -> void:
	var xf: Transform3D = o.get("xf", Transform3D.IDENTITY)
	var bev: float = o.get("bev", 0.0)
	var caps: String = o.get("caps", "both")
	var twin: int = o.get("twin", -1)
	var n := s.size()
	var dir := []
	var ups := []
	var run := [0.0]
	for i in n:
		var d: Vector3 = (s[mini(i + 1, n - 1)][0] - s[maxi(i - 1, 0)][0]).normalized()
		if o.has("up"): d = Vector3.RIGHT.cross(o.up).normalized() * (1.0 if d.dot(Vector3.RIGHT.cross(o.up)) > 0.0 else -1.0)
		dir.append(d)
		ups.append((Vector3.UP - (d * d.y if o.wing == 1 else Vector3.ZERO)).normalized() if o.has("wing") else o.up if o.has("up") else (d.cross(Vector3.RIGHT).normalized() if absf(d.x) < 0.9 else Vector3.UP))
		if i: run.append(run[i - 1] + s[i][0].distance_to(s[i - 1][0]))
	var long: float = maxf(run[-1], 0.001)
	var hw := 0.001
	var hh := 0.001
	for q in s:
		hw = maxf(hw, q[1])
		hh = maxf(hh, q[2])
	var line := []
	for q in s: line.append(xf * q[0])
	var side: Array = [] # per ring: x direction
	for i in n: side.append(Vector3.FORWARD * signf(dir[i].x) if o.get("wing", 0) == 2 else ups[i].cross(dir[i]).normalized() if absf(dir[i].x) >= 0.9 or o.has("wing") else Vector3.RIGHT)
	var skip: Array = o.get("skip", [])
	var ids := [-1, -1, -1, -1]
	for f in 4: # right, left, top, bottom
		if f in skip: continue
		var sg := 1.0 if f in [RIGHT, TOP] else -1.0
		var flat := f < 2
		var ways := []
		for i in n: ways.append((xf.basis * (ups[i] if flat else side[i])).normalized())
		var id := _face([long, (hh if flat else hw) * 2.0, style, f, line, ways, hh if flat else hw, run])
		ids[f] = id
		var q := []
		for i in n:
			var h: float = s[i][2] if flat else s[i][1] # half breadth here
			var out: float = s[i][1] if flat else s[i][2]
			var cut := minf(s[i][1], s[i][2]) * bev
			var a: Vector3 = ups[i] if flat else side[i]
			var m: Vector3 = (side[i] if flat else ups[i]) * sg
			var lean := 0.0 # the face leans where the shape gets thinner
			var i0 := maxi(i - 1, 0)
			var i1 := mini(i + 1, n - 1)
			if run[i1] > run[i0]: lean = -((s[i1][1] if flat else s[i1][2]) - (s[i0][1] if flat else s[i0][2])) / (run[i1] - run[i0])
			var nn: Vector3 = (m + dir[i] * clampf(lean, -2.0, 2.0)).normalized()
			q.append([s[i][0] + m * out, a, h - cut, nn, dir[i], h])
		for mirror in 2 if twin >= 0 else 1:
			var before := 0
			for i in n:
				var r: Array = q[i]
				var ex: float = run[i] - long * 0.5
				var c0 := _corner(xf, r[0] - r[1] * r[2], r[3], r[4], r[1], Vector2(run[i] / long, 0.5 - 0.5 * r[2] / (hh if flat else hw)), style, s[i], id, Vector4(ex, -r[5], long * 0.5, r[5] if bev == 0.0 else 99.0), 0.0, mirror, twin)
				_corner(xf, r[0] + r[1] * r[2], r[3], r[4], r[1], Vector2(run[i] / long, 0.5 + 0.5 * r[2] / (hh if flat else hw)), style, s[i], id, Vector4(ex, r[5], long * 0.5, r[5] if bev == 0.0 else 99.0), 0.0, mirror, twin)
				if i: _quad(before, before + 1, c0 + 1, c0)
				before = c0
	if bev > 0.0: # really rounded edges between the four sides
		for e in 4:
			var sx := 1.0 if e < 2 else -1.0
			var sy := 1.0 if e % 2 == 0 else -1.0
			var id: int = ids[TOP if sy > 0 else BOTTOM]
			if id < 0: continue
			for mirror in 2 if twin >= 0 else 1:
				var before := 0
				for i in n:
					var cut := minf(s[i][1], s[i][2]) * bev
					var x: Vector3 = side[i] * sx
					var y: Vector3 = ups[i] * sy
					var uv := Vector2(run[i] / long, 0.5 + 0.49 * sx * (s[i][1] - cut) / hw)
					var c0 := _corner(xf, s[i][0] + x * s[i][1] + y * (s[i][2] - cut), x, dir[i], y, uv, style, s[i], id, Vector4(0, 0, 99, 99), 0.6, mirror, twin)
					_corner(xf, s[i][0] + x * (s[i][1] - cut) + y * s[i][2], y, dir[i], x, uv, style, s[i], id, Vector4(0, 0, 99, 99), 0.6, mirror, twin)
					if i: _quad(before, before + 1, c0 + 1, c0)
					before = c0
	for e in 2: # ends
		if caps == "none" or (caps == "end" and e == 0) or (caps == "start" and e == 1): continue
		var i := 0 if e == 0 else n - 1
		var x: Vector3 = side[i]
		var y: Vector3 = ups[i]
		var a: float = s[i][1]
		var b: float = s[i][2]
		if a < 0.002 or b < 0.002: continue
		var m: Vector3 = dir[i] * (-1.0 if e == 0 else 1.0)
		var id := _face([a * 2.0, b * 2.0, style, START + e, [xf * (s[i][0] - x * a), xf * (s[i][0] + x * a)], [xf.basis * y, xf.basis * y], b, [0.0, a * 2.0]])
		var cut := minf(a, b) * bev
		var ring := [Vector2(-a, -b), Vector2(a, -b), Vector2(a, b), Vector2(-a, b)] if bev == 0.0 else [Vector2(cut - a, -b), Vector2(a - cut, -b), Vector2(a, cut - b), Vector2(a, b - cut), Vector2(a - cut, b), Vector2(cut - a, b), Vector2(-a, b - cut), Vector2(-a, cut - b)]
		for mirror in 2 if twin >= 0 else 1:
			var first := -1
			for p in ring:
				var c := _corner(xf, s[i][0] + x * p.x + y * p.y, m, x, y, Vector2(0.5 + 0.49 * p.x / a, 0.5 + 0.49 * p.y / b), style, s[i], id, Vector4(p.x, p.y, a, b), 0.0, mirror, twin)
				if first < 0: first = c
			for j in range(1, ring.size() - 1): _tri(first, first + j, first + j + 1)

## One flat picture lying on something, for eyes. p is its middle, n where it looks, up its height direction.
func plate(style: Dictionary, p: Vector3, n: Vector3, up: Vector3, w: float, h: float, bone: int, twin := -1) -> void:
	var x := up.cross(n).normalized()
	up = n.cross(x).normalized()
	var id := _face([w, h, style, END, [p - x * w * 0.5, p + x * w * 0.5], [up, up], h * 0.5, [0.0, w]])
	var r := at(p.x, p.y, p.z, w, h, bone)
	for mirror in 2 if twin >= 0 else 1:
		var c := 0
		for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			c = _corner(Transform3D.IDENTITY, p + x * (q.x - 0.5) * w + up * (q.y - 0.5) * h, n, x, up, q, style, r, id, Vector4(0, 0, 99, 99), 0.0, mirror, twin)
		_quad(c - 3, c - 2, c - 1, c)

func box(style: Dictionary, p: Vector3, size: Vector3, bone := 0, turn := Vector3.ZERO, o := {}) -> void:
	o = o.duplicate()
	o.xf = Transform3D(Basis.from_euler(turn), p)
	var h := size * 0.5
	loft(style, [at(0, 0, -h.z, h.x, h.y, bone), at(0, 0, h.z, h.x, h.y, bone)], o)

func _face(f: Array) -> int:
	faces.append(f)
	return faces.size() - 1

func _corner(xf: Transform3D, p: Vector3, n: Vector3, t: Vector3, b: Vector3, uv: Vector2, style: Dictionary, r: Array, id: int, e: Vector4, edge: float, mirror: int, twin: int) -> int:
	p = xf * p
	n = (xf.basis * n).normalized()
	t = xf.basis * t
	b = xf.basis * b
	if mirror:
		p.x = -p.x; n.x = -n.x; t.x = -t.x; b.x = -b.x
	t = (t - n * n.dot(t)).normalized()
	_v.append(p)
	_n.append(n)
	_t.append(t.x); _t.append(t.y); _t.append(t.z); _t.append(1.0 if n.cross(t).dot(b) > 0 else -1.0)
	_u.append(uv)
	var s: Array = style.get("shine", [0.0, 0.1, 0.0])
	_c.append(Color(s[0], s[1], s[2], edge))
	_e.append(e.x / unit if e.z < 90 else 0.0); _e.append(e.y / unit if e.w < 90 else 0.0)
	_e.append(e.z / unit if e.z < 90 else 99.0); _e.append(e.w / unit if e.w < 90 else 99.0)
	var jump := twin if mirror else 0
	_b.append(r[3] + (jump if r[3] >= first_twin else 0)); _b.append(r[4] + (jump if r[4] >= first_twin else 0)); _b.append(0); _b.append(0)
	_w.append(1.0 - r[5]); _w.append(r[5]); _w.append(0.0); _w.append(0.0)
	_of.append(id)
	return _v.size() - 1
var first_twin := 0 ## bones below this number stay the same on both sides

func _tri(a: int, b: int, c: int) -> void:
	var g := (_v[b] - _v[a]).cross(_v[c] - _v[a])
	if g.length_squared() < 1e-14: return
	if only < 2: tris += 1
	var turned := g.dot(_n[a] + _n[b] + _n[c]) > 0.0
	var q := [a, c, b] if turned else [a, b, c]
	match only:
		1: _extra.append_array(q)
		2: _stand.append_array(q)
		_: _i.append_array(q)
func _quad(a: int, b: int, c: int, d: int) -> void:
	_tri(a, b, c)
	_tri(a, c, d)

## Gives every face its place in the picture, as finely as it fits.
func finish() -> void:
	dots = 1.0 / px
	while not _pack():
		if width < WIDEST: width *= 2
		else: dots *= 0.93
	for i in _u.size():
		var r: Rect2i = spots[_of[i]]
		_u[i] = (Vector2(r.position) + Vector2(0.08, 0.08) + _u[i].clampf(0.0, 1.0) * (Vector2(r.size) - Vector2(0.16, 0.16))) / width

func _pack() -> bool:
	var sizes := []
	var order := []
	for i in faces.size():
		var f: Array = faces[i]
		var k: float = f[2].get("fine", 1.0) * dots
		sizes.append(Vector2i(clampi(int(round(f[0] * k)), 1, width), clampi(int(round(f[1] * k)), 1, width)))
		order.append(i)
	order.sort_custom(func(a, b): return sizes[a].y > sizes[b].y)
	spots.resize(faces.size())
	var x := 0
	var y := 0
	var tall := 0
	for i in order:
		var s: Vector2i = sizes[i]
		if x + s.x > width:
			x = 0
			y += tall
			tall = 0
		tall = maxi(tall, s.y)
		if y + s.y > width: return false
		spots[i] = Rect2i(x, y, s.x, s.y)
		x += s.x
	return true

func arrays(bones := true) -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_TANGENT] = _t
	a[Mesh.ARRAY_TEX_UV] = _u
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_CUSTOM0] = _e
	a[Mesh.ARRAY_INDEX] = _i + _extra
	if bones:
		a[Mesh.ARRAY_BONES] = _b
		a[Mesh.ARRAY_WEIGHTS] = _w
	return a

## The triangles that stay when it is far away, or {} if there are no details. For mesh().
func plain() -> Dictionary: return {px * 0.8: _i + _stand} if _extra or _stand else {}
func far_tris() -> int: return (_i.size() + _stand.size()) / 3 ## what is left of it far away

## less: from plain(). The engine itself changes to it once a dot of the shape is smaller than a dot on the screen: about 35 blocks
## away for a cow and 130 for a whale, sooner on a small screen. Same corners, same picture, still one draw.
static func mesh(a: Array, less := {}) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], less, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m
