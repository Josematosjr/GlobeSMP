extends RefCounted
## Builds chunky bevelled pieces into one mesh: pods, windows, ships, rocks. Colour is per piece.
## `at` moves and turns everything added after it is set.

var at := Transform3D.IDENTITY
var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var u := PackedVector2Array()
const QUADS := [ # corner indices of a box: bit 0 x, bit 1 y, bit 2 z
	[1, 3, 7, 5, 0], [0, 4, 6, 2, 0], [2, 6, 7, 3, 1], [0, 1, 5, 4, 1], [4, 5, 7, 6, 2], [0, 2, 3, 1, 2]]
const EDGES := [[0, 1, 1, 2], [2, 3, 1, 2], [4, 5, 1, 2], [6, 7, 1, 2], [0, 2, 0, 2], [1, 3, 0, 2], [4, 6, 0, 2], [5, 7, 0, 2], [0, 4, 0, 1], [1, 5, 0, 1], [2, 6, 0, 1], [3, 7, 0, 1]]

func _poly(p: Array, mid: Vector3, col: Color, uv: Vector2) -> void:
	var w := []
	for q in p: w.append(at * (q as Vector3))
	var nn: Vector3 = (w[1] - w[0]).cross(w[2] - w[0])
	if nn.length_squared() < 1e-14: return
	nn = nn.normalized()
	var o: Vector3 = w[0] - at * mid
	var flip := nn.dot(o) > 0.0 # Godot draws clockwise faces
	if not flip: nn = -nn
	for i in range(1, w.size() - 1):
		for k in ([0, i + 1, i] if flip else [0, i, i + 1]):
			v.append(w[k]); n.append(nn); c.append(col); u.append(uv)

## size, centre, colour, then options: b bevel, glow, gloss, top (x and z scale of the upper end), lean (shift of the upper end), rot
func box(size: Vector3, pos: Vector3, col: Color, o := {}) -> void:
	var e := size * 0.5
	var b: float = minf(o.get("b", 0.03), minf(e.x, minf(e.y, e.z)) * 0.9)
	var top: Vector2 = o.get("top", Vector2.ONE)
	var lean: Vector3 = o.get("lean", Vector3.ZERO)
	var uv := Vector2(o.get("glow", 0.0), o.get("gloss", 0.15))
	var r: Basis = Basis.from_euler(o.rot) if o.has("rot") else Basis.IDENTITY
	var pts := []
	for i in 8:
		var s := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		var three := []
		for a in 3:
			var q := e - Vector3.ONE * b
			q[a] = e[a]
			q *= s
			var k := (q.y / e.y + 1.0) * 0.5
			q.x *= lerpf(1.0, top.x, k)
			q.z *= lerpf(1.0, top.y, k)
			three.append(r * (q + lean * k) + pos)
		pts.append(three)
	var mid := r * (lean * 0.5) + pos
	for f in QUADS: _poly([pts[f[0]][f[4]], pts[f[1]][f[4]], pts[f[2]][f[4]], pts[f[3]][f[4]]], mid, col, uv)
	if b < 0.004: return
	for g in EDGES: _poly([pts[g[0]][g[2]], pts[g[1]][g[2]], pts[g[1]][g[3]], pts[g[0]][g[3]]], mid, col, uv)
	for i in 8: _poly([pts[i][0], pts[i][1], pts[i][2]], mid, col, uv)

## Flat-sided tube along Y from [y, half width x, half width z] rings.
func hull(rings: Array, sides: int, col: Color, o := {}) -> void:
	var uv := Vector2(o.get("glow", 0.0), o.get("gloss", 0.2))
	var turn: float = o.get("turn", PI / sides)
	var skip: Array = o.get("skip", [])
	var pt := func(k: int, i: int) -> Vector3:
		var a := TAU * i / sides + turn
		return Vector3(cos(a) * rings[k][1], rings[k][0], sin(a) * rings[k][2])
	for k in rings.size() - 1:
		var mid := Vector3(0, (rings[k][0] + rings[k + 1][0]) * 0.5, 0)
		for i in sides:
			if [k, i] in skip: continue
			var shade: Color = col.lightened(0.05) if (i + k) % 2 else col
			_poly([pt.call(k, i), pt.call(k, i + 1), pt.call(k + 1, i + 1), pt.call(k + 1, i)], mid, shade, uv)
	for k in ([] if o.get("open", false) else [0, rings.size() - 1]):
		var p := []
		for i in sides: p.append(pt.call(k, i))
		_poly(p, Vector3(0, (rings[0][0] + rings[-1][0]) * 0.5, 0), col, uv)

## A convex piece with random corners, for rubble and asteroids.
func rock(size: float, pos: Vector3, col: Color, rng: RandomNumberGenerator, o := {}) -> void:
	for i in 5:
		var s := Vector3(rng.randf_range(0.5, 1.0), rng.randf_range(0.5, 1.0), rng.randf_range(0.5, 1.0)) * size
		var off := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * size * 0.42
		var q := o.duplicate()
		q.b = size * 0.09
		q.rot = Vector3(rng.randi() % 4, rng.randi() % 4, rng.randi() % 4) * PI * 0.5 + Vector3.ONE * rng.randf_range(-0.2, 0.2)
		box(s, pos + off, col * rng.randf_range(0.75, 1.2), q)

func mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = u
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
