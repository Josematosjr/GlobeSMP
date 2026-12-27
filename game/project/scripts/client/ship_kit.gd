class_name ShipKit
## What a shipyard bolts onto a ship, so everybody sees how it was built: guns with coolers and second barrels, nozzles and
## vanes on the engines, emitters of a stronger shield, and boxes for a larger hold. It is joined with the hull's mesh, so an
## upgraded ship costs no draw call more than a new one. Also says where on a ship each of these is, for the shipyard.

const N := Curved.NIGHT
const S := Curved.STEEL
const O := Hull.ORANGE
const MINT := Color(0.35, 1.0, 0.78)
const SUN := Color(1.0, 0.72, 0.25)
const ICE := Color(0.62, 0.9, 1.0)

## domes: [place, which way it looks] on the right side, the first of them come first. ring: hoops around the hull at step
## three, [z, half width, half height, middle]. boxes: what each step of the hold adds, [middle, size]. wide: radius of a gun.
const PLACES := {
	"ship_wren": {"wide": 0.085, "domes": [[Vector3(0.62, 1.88, 0.7), Vector3(0.5, 1, 0)], [Vector3(0.7, 0.98, -1.4), Vector3(0.8, -1, 0)], [Vector3(3.0, 1.34, 1.35), Vector3(0, 1, 0)], [Vector3(0.62, 1.42, -3.3), Vector3(1, 0.5, 0)]],
		"ring": [[-2.25, 1.12, 0.66, 1.3], [2.75, 1.85, 0.95, 1.5]],
		"boxes": [[[Vector3(0, 0.74, 0.55), Vector3(1.15, 0.34, 2.3)]], [[Vector3(1.05, 0.82, 0.8), Vector3(0.62, 0.36, 2.0)]], [[Vector3(0.0, 2.02, 2.35), Vector3(0.9, 0.34, 1.5)]]]},
	"ship_heron": {"wide": 0.1, "domes": [[Vector3(1.15, 3.0, -0.4), Vector3(0.5, 1, 0)], [Vector3(1.5, 1.2, -3.2), Vector3(0.9, -0.7, 0)], [Vector3(4.3, 2.3, 1.7), Vector3(0, 1, 0)], [Vector3(1.0, 2.35, -5.2), Vector3(0.9, 0.6, 0)]],
		"ring": [[-3.7, 1.75, 1.02, 1.95], [3.6, 2.25, 1.24, 2.15]],
		"boxes": [[[Vector3(0, 0.96, 0.8), Vector3(1.9, 0.44, 3.4)]], [[Vector3(2.35, 1.36, 0.9), Vector3(0.8, 0.56, 2.8)]], [[Vector3(0, 3.42, 3.3), Vector3(1.5, 0.5, 1.9)]]]},
	"ship_pelican": {"wide": 0.125, "domes": [[Vector3(1.0, 3.72, -3.0), Vector3(0.8, 0.8, 0)], [Vector3(1.55, 1.5, -5.6), Vector3(0.9, -0.6, 0)], [Vector3(4.9, 2.5, 3.2), Vector3(0, 1, 0)], [Vector3(1.3, 3.0, -7.4), Vector3(0.8, 0.8, 0)]],
		"ring": [[-3.9, 1.98, 1.44, 2.38], [4.55, 1.98, 1.44, 2.38]],
		"boxes": [[[Vector3(0, 0.96, 1.2), Vector3(2.3, 0.5, 5.2)]], [[Vector3(3.55, 1.36, 0.1), Vector3(1.0, 0.7, 2.4)]], [[Vector3(0, 5.32, 1.55), Vector3(2.1, 0.6, 4.4)]]]},
}
## Where an emblem goes: on both sides [z, y, half its height] and on the wings [x, z, half its height].
const EMBLEM := {"ship_wren": [[1.3, 1.62, 0.42], [2.2, 1.5, 0.62]], "ship_heron": [[-3.2, 1.95, 0.45], [3.2, 1.6, 0.9]], "ship_pelican": [[-5.2, 2.65, 0.7], [3.6, 4.5, 0.85]]}
## Rows of lights along both sides: [height, from z, to z].
const ROWS := {"ship_wren": [[1.0, -2.6, 2.4]], "ship_heron": [[1.5, -4.2, 3.4]], "ship_pelican": [[1.4, -5.6, 5.4]]}
static var _made := {}
static var _rows := {}

## Where a part of a ship is, seen from the ship: for the labels in the shipyard.
static func spot(item: String, what: String) -> Vector3:
	if Refit.is_boat(item): return BoatShape.spot(what)
	var p: Dictionary = PLACES.get(item, PLACES.ship_wren)
	var s: Dictionary = Vehicle.built.get(item, {})
	var o := Ships.spec(item)
	match what:
		"guns": return Vehicle.guns(item)[0] + Vector3(0, 0, 0.3)
		"engines": return s.jets[0][0] if s.has("jets") else Vector3(0, 1.5, o.long)
		"shield": return p.domes[0][0]
		"hold": return p.boxes[1][0][0]
		"paint": return Vector3(-o.half * 0.42, o.high * 0.42, 0.6)
		"hull": return Vector3(-p.ring[0][1], p.ring[0][3], p.ring[0][0])
	return o.eye + Vector3(0, 0.3, -0.6) # the way in

## A hull together with what was built into it. levels: guns, engines, shield, hold.
static func with(item: String, plain: ArrayMesh, shape: Dictionary, levels: Array) -> ArrayMesh:
	var boat := Refit.is_boat(item)
	if levels.max() == 0 or not boat and not PLACES.has(item): return plain
	var k := "%s %s" % [item, levels]
	if _made.has(k): return _made[k]
	var h := Curved.new()
	if boat: BoatShape.built(h, levels)
	else: _ship(h, PLACES[item], shape, levels)
	_made[k] = _join(plain, h)
	return _made[k]

static func _ship(h: Curved, p: Dictionary, shape: Dictionary, levels: Array) -> void:
	for at in shape.guns: _gun(h, at, p.wide, levels[0], signf(at.x) if absf(at.x) > 0.3 else signf(at.x) * 0.8)
	for q in shape.jets: _engine(h, q[0], q[1] / 0.6, levels[1])
	if levels[2] > 0: h.pair(func() -> void: for i in mini(levels[2] + 1, p.domes.size()): _dome(h, p.domes[i][0], p.domes[i][1], p.wide * (1.5 + 0.35 * levels[2]), levels[2]))
	if levels[2] > 2: for r in p.ring: _hoop(h, r)
	for i in levels[3]: for b in p.boxes[i]:
		if absf(b[0].x) < 0.05: _box(h, b[0], b[1], i)
		else: h.pair(func() -> void: _box(h, b[0], b[1], i))

## A hull with rows of lights that follow its sides, in one colour.
static func lit(item: String, m: ArrayMesh, col: Color) -> ArrayMesh:
	if not ROWS.has(item): return m
	var k := [item, m, col]
	if _made.has(k): return _made[k]
	if not _rows.has(item): # where the hull is there, found once by looking at it from the side
		var solid: TriangleMesh = Vehicle.built[item].body.generate_triangle_mesh()
		_rows[item] = ROWS.get(item, []).map(func(r: Array) -> Array:
			var out := []
			for i in 25:
				var hit := solid.intersect_ray(Vector3(12.0, r[0], lerpf(r[1], r[2], i / 24.0)), Vector3.LEFT)
				if hit: out.append(hit.position)
			return out)
	var h := Curved.new()
	for row: Array in _rows[item]: h.pair(func() -> void:
		for i in row.size() - 1:
			var a: Vector3 = row[i]
			var b: Vector3 = row[i + 1]
			if absf(a.x - b.x) > 0.5: continue # a step in the hull
			var up := Vector3(0.0, 0.028, 0.0)
			var out := Vector3(0.02, 0.0, 0.0)
			h.face([a + out - up, b + out - up, b + out + up, a + out + up], Vector3.RIGHT, col, Hull.GLOW))
	_made[k] = _join(m, h)
	return _made[k]

static func _join(plain: ArrayMesh, h: Curved) -> ArrayMesh:
	var a := plain.surface_get_arrays(0)
	var e := h.mesh().surface_get_arrays(0)
	var n: int = a[Mesh.ARRAY_VERTEX].size()
	for i in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV]: a[i] = a[i] + e[i]
	if a[Mesh.ARRAY_INDEX] != null:
		var more: PackedInt32Array = e[Mesh.ARRAY_INDEX] if e[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(e[Mesh.ARRAY_VERTEX].size()))
		for i in more.size(): more[i] += n
		a[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX] + more
	a[Mesh.ARRAY_TANGENT] = null
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	out.surface_set_material(0, Hull.paint())
	return out

static func _gun(h: Curved, at: Vector3, r: float, n: int, side: float) -> void:
	if n < 1: return
	var glow: Color = [MINT, MINT, SUN][n - 1]
	h.turn(at, [[-0.5, 0.0, N], [-0.46, r * 1.5, N], [-0.44, r * 2.1, S], [-0.3, r * 2.3, S], [-0.29, r * 1.7, glow, Hull.GLOW], [-0.18, r * 1.7, S], [-0.17, r * 2.3, S], [-0.04, r * 2.0, O], [0.02, r * 1.3, S]], 12)
	if n < 2: return
	for i in 6: h.turn(at, [[0.2 + i * 0.13, r, S], [0.2 + i * 0.13, r * 2.5, S], [0.25 + i * 0.13, r * 2.5, S], [0.25 + i * 0.13, r, S]], 10)
	h.turn(at + Vector3(side * r * 3.2, r * 0.8, 0.45), [[-0.42, 0.0, O], [-0.38, r * 0.9, O], [-0.2, r * 1.25, Curved.WHITE], [0.45, r * 1.25, G], [0.62, r * 0.8, G], [0.66, 0.0, G]], 10)
	if n < 3: return
	var two := at + Vector3(-side * r * 4.6, r * 0.6, 0.25)
	h.gun(two, 1.25, r)
	h.turn(two, [[-0.3, 0.0, N], [-0.28, r * 1.9, S], [-0.2, r * 1.9, SUN, Hull.GLOW], [-0.12, r * 1.9, S], [0.0, r * 1.5, S]], 12)
	h.box((at + two) * 0.5 + Vector3(0, 0, 0.62), Vector3(r * 6.0, r * 2.0, 0.34), N, 0.03)
	h.lamp((at + two) * 0.5 + Vector3(0, r * 1.25, 0.62), Vector3(r * 2.4, 0.03, 0.2), SUN)

const G := Curved.GREY

static func _engine(h: Curved, at: Vector3, r: float, n: int) -> void:
	if n < 1: return
	var glow: Color = [Hull.AMBER, ICE, ICE][n - 1]
	h.turn(at, [[-0.95, r * 0.98, S], [-0.9, r * 1.14, S], [-0.62, r * 1.16, S], [-0.61, r * 1.1, glow, Hull.GLOW], [-0.52, r * 1.1, S], [-0.51, r * 1.16, S], [-0.3, r * 1.1, N], [-0.28, r * 0.8, N]], 18)
	if n < 2: return
	h.turn(at, [[-0.12, r * 0.86, Curved.WHITE], [r * 0.25, r * 0.88, S], [r * 0.62, r * 0.72, O], [r * 0.7, r * 0.7, N], [r * 0.7, r * 0.62, N], [-0.1, r * 0.64, N]], 18)
	for i in 4:
		var a := PI / 4 + i * PI / 2
		var d := Vector3(cos(a), sin(a), 0)
		h.pipe([at + d * r * 1.12 + Vector3(0, 0, -1.25), at + d * r * 1.24 + Vector3(0, 0, -0.75), at + d * r * 0.95 + Vector3(0, 0, r * 0.1)], r * 0.07, O)
	if n < 3: return
	for i in 4:
		var a := i * PI / 2
		var d := Vector3(cos(a), sin(a), 0)
		var s := Vector3(-sin(a), cos(a), 0) * 0.03
		var one := [at + d * r * 1.1 + Vector3(0, 0, -0.95), at + d * r * 1.42 + Vector3(0, 0, -0.35), at + d * r * 1.36 + Vector3(0, 0, r * 0.5), at + d * r * 0.86 + Vector3(0, 0, r * 0.35)]
		h.face(one.map(func(v): return v + s), s.normalized(), Curved.WHITE)
		h.face(one.map(func(v): return v - s), -s.normalized(), Curved.WHITE)
		h.box(at + d * r * 1.4 + Vector3(0, 0, r * 0.08), Vector3(0.07, 0.07, 0.6), ICE, 0.0, Hull.GLOW)

static func _dome(h: Curved, at: Vector3, dir: Vector3, r: float, n: int) -> void:
	var was := h.t
	h.t = was * Transform3D(Basis(Quaternion(Vector3.BACK, dir.normalized())), at)
	var glow: Color = [Hull.BLUE, Hull.BLUE, ICE][n - 1]
	h.turn(Vector3.ZERO, [[-0.15, r * 1.5, N], [0.04, r * 1.45, S], [0.08, r * 1.2, S], [0.08, r * 1.0, N], [0.08 + r * 0.16, r * 1.0, glow, Hull.GLOW], [0.08 + r * 0.3, r * 1.0, glow, Hull.GLOW], [0.08 + r * 0.3, r * 1.08, S], [0.08 + r * 0.5, r * 0.98, S], [0.08 + r * 0.74, r * 0.6, S], [0.08 + r * 0.8, r * 0.22, glow, Hull.GLOW], [0.08 + r * 0.82, 0.0, glow, Hull.GLOW]], 16)
	h.t = was

## A hoop close around the hull that carries the strongest shield.
static func _hoop(h: Curved, r: Array) -> void:
	var pts := []
	for i in 19:
		var a := PI * 2.0 * i / 18.0
		pts.append(Vector3(signf(cos(a)) * pow(absf(cos(a)), 0.75) * (r[1] + 0.12), r[3] + signf(sin(a)) * pow(absf(sin(a)), 0.75) * (r[2] + 0.12), r[0]))
	h.pipe(pts, 0.075, N)
	for i in range(1, 18, 2): h.box((pts[i] + pts[i + 1]) * 0.5, Vector3(0.13, 0.13, 0.2), ICE, 0.0, Hull.GLOW)

## A cargo box with rounded edges, straps and a latch.
static func _box(h: Curved, at: Vector3, size: Vector3, i: int) -> void:
	var tone: Color = [G, Curved.WHITE, Color("4f7f8c")][i]
	var w := size.x / 2
	var u := size.y / 2
	var l := size.z / 2
	h.body([[at.z - l, w * 0.9, u * 0.86, u * 0.86, at.y, at.x, 6.0], [at.z - l + 0.07, w, u, u, at.y, at.x, 7.0], [at.z + l - 0.07, w, u, u, at.y, at.x, 7.0], [at.z + l, w * 0.9, u * 0.86, u * 0.86, at.y, at.x, 6.0]], tone, 16, 1.2)
	for z in [-0.55, 0.55]: h.box(at + Vector3(0, 0, z * l), Vector3(size.x + 0.05, size.y + 0.05, 0.12), O, 0.02)
	h.lamp(at + Vector3(0, 0, -l - 0.01), Vector3(minf(0.3, w), 0.05, 0.03), Hull.AMBER)
