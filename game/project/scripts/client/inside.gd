class_name Inside
extends Curved
## What a ship looks like from inside, in the ship's own metres and within its real hull: smooth panels, soft furniture, warm
## lamps. One mesh and one draw call; the light is worked out in inside.gdshader. The room of a large ship belongs to deck.gd.

const PANEL := Color("625d5e")
const PANEL2 := Color("423f49")
const DARKER := Color("2e2b34")
const RIB := Color("827b7a")
const FLOOR := Color("4b464e")
const WOOD := Color("7e583b")
const WOOD2 := Color("5c412f")
const CREAM := Color("e9dfce")
const COVER := Color(1, 1, 1, 0.76) ## cloth in the colours its owner chose, see CLOTHS
const SOFA := Color(1, 1, 1, 0.7)
const LEAF := Color("5f9a48")
const LEAF2 := Color("3f7a3c")
const WARM := Color(1.0, 0.76, 0.44)
const TEAL := Color(0.36, 0.88, 1.0)
static var made := {} ## item -> [mesh, material]

var shade := PackedFloat32Array() ## for every corner of the BODY parts, how much light reaches it
var solids := []
var plain := false ## cloth and wood have no seams of plates

const CLOTHS := {"ember": [Color("ad6039"), Color("35508f")], "ocean": [Color("2f7f95"), Color("d8c9a4")], "forest": [Color("5b7d45"), Color("b5813f")], "dusk": [Color("7a5aa0"), Color("c0587a")]}
const LIGHTS := {"warm": [Color(1.0, 0.8, 0.6), 1.0], "bright": [Color(1.25, 1.2, 1.15), 1.1], "dim": [Color(0.2, 0.15, 0.12), 0.25]}
static var _task := {} ## item -> number of the thread that builds it
static var _work := {} ## item -> what it builds

## Builds the room of this craft beside the game, so that nobody waits at the door. True: it is there.
static func prepare(item: String) -> bool:
	if made.has(item): return true
	if not has(item): return false
	if not _task.has(item):
		var h := _new(item)
		_work[item] = h
		_task[item] = WorkerThreadPool.add_task(func() -> void: h.arrays = h._all(item), true) # ahead of the pictures of the planets: whoever gets in waits for it
	if not WorkerThreadPool.is_task_completed(_task[item]): return false
	of(item)
	return true

const ROOMS := { ## where light comes in and where the lamps are: place and how much. box: nothing small flies through this
	"ship_pelican": {"panes": [Vector4(-1.7, 2.6, -0.9, 0.75), Vector4(1.7, 2.6, -0.2, 0.5), Vector4(0, 4.3, -5.4, 1.1)], "lamps": Deck.PLANS.ship_pelican.lamps, "box": AABB(Vector3(-1.7, 1.34, -7.0), Vector3(3.4, 3.2, 11.2))},
	"ship_heron": {"panes": [Vector4(0, 3.3, -3.8, 1.0)], "box": AABB(Vector3(-1.4, 1.3, -5.4), Vector3(2.8, 2.1, 6.4)),
		"lamps": [Vector4(0, 3.2, -0.95, 1.0), Vector4(1.45, 2.42, -0.72, 0.5), Vector4(-1.7, 2.16, -0.2, 0.5), Vector4(1.74, 2.5, -0.2, 0.4), Vector4(-1.4, 2.72, -1.4, 0.35), Vector4(0.12, 2.3, 0.75, 0.5), Vector4(0, 1.45, -2.5, 0.25), Vector4(0, 2.6, -4.1, 0.2)]},
	"ship_wren": {"panes": [Vector4(0, 2.2, -1.5, 0.8)], "box": AABB(Vector3(-0.7, 1.0, -3.2), Vector3(1.4, 1.4, 4.1)),
		"lamps": [Vector4(0, 2.05, 0.35, 0.5), Vector4(-0.3, 2.0, 0.65, 0.35), Vector4(0, 1.5, -1.7, 0.3), Vector4(0, 1.75, -0.6, 0.2)]}}
static func has(item: String) -> bool: return ROOMS.has(item)
static func _new(item: String) -> Inside: return Inside.new() if Deck.has(item) else InsideSmall.new()

## [mesh, material], waits for it if it must.
static func of(item: String) -> Array:
	if made.has(item): return made[item]
	var h: Inside = _work.get(item)
	if h: WorkerThreadPool.wait_for_task_completion(_task[item])
	else:
		h = _new(item)
		h.arrays = h._all(item)
	_work.erase(item)
	_task.erase(item)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/inside.gdshader")
	m.set_shader_parameter("sheet", Curved.sheet())
	var lamps: Array = ROOMS[item].lamps
	m.set_shader_parameter("lamps", lamps)
	m.set_shader_parameter("lamp_count", lamps.size())
	m.set_shader_parameter("panes", ROOMS[item].panes)
	m.set_shader_parameter("pane_count", ROOMS[item].panes.size())
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, h.arrays)
	mesh.surface_set_material(0, m)
	made[item] = [mesh, m]
	furnish(item, {})
	return made[item]

## The light and the cloth its owner chose.
static func furnish(item: String, room: Dictionary) -> void:
	var m: ShaderMaterial = made[item][1]
	var cloth: Array = CLOTHS[room.get("cloth", "ember")]
	m.set_shader_parameter("cloth_a", cloth[0])
	m.set_shader_parameter("cloth_b", cloth[1])
	var l: Array = LIGHTS[room.get("light", "warm")]
	m.set_shader_parameter("lamp_tone", l[0])
	m.set_shader_parameter("glow", l[1])

var arrays := []
func _all(item: String) -> Array:
	match item:
		"ship_pelican": _pelican()
	return _room()

func _room() -> Array:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	for m in 3: for i in c[m].size(): c[m][i] = Color(c[m][i], [c[m][i].a if c[m][i].a < 0.8 else 1.0 if c[m][i].a < 0.95 else 0.88, 0.5, 0.0][m])
	arr[Mesh.ARRAY_VERTEX] = v[0] + v[1] + v[2]
	arr[Mesh.ARRAY_NORMAL] = n[0] + n[1] + n[2]
	arr[Mesh.ARRAY_COLOR] = c[0] + c[1] + c[2]
	arr[Mesh.ARRAY_TEX_UV] = u[0] + u[1] + u[2]
	var dim := PackedVector2Array()
	for i in v[0].size(): dim.append(Vector2(_corner_light(v[0][i], n[0][i]), 0))
	for i in v[1].size() + v[2].size(): dim.append(Vector2.ONE)
	arr[Mesh.ARRAY_TEX_UV2] = dim
	return arr

## Darker close to things that stand in the way.
func _corner_light(p: Vector3, o: Vector3) -> float:
	var k := 1.0
	var q := p + o * 0.09
	for b in solids:
		var d := q.distance_to(q.clamp(b[0], b[1]))
		if d < 0.24: k *= lerpf(0.62, 1.0, d / 0.24)
	return maxf(k, 0.4)

# ------------------------------------------------------------------ pieces
## A box with round edges, shaded smoothly: six faces, twelve edges and eight corners. fine: pieces along its longest side.
func soft(at: Vector3, size: Vector3, r: float, col: Color, m := BODY, fine := 1) -> void:
	var h := size * 0.5
	var least := minf(size.x, minf(size.y, size.z))
	if plain and col.a > 0.8: col.a = 0.9
	if least < 0.032: return box(at, size, col, 0.0, m)
	r = minf(r, least * 0.49)
	var k := h - Vector3.ONE * r
	const Z := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var long := size.max_axis_index()
	for a in 3:
		var b := (a + 1) % 3
		var d := (a + 2) % 3
		if long == d: # the pieces go along b
			b = d
			d = (a + 1) % 3
		var count := fine if long == b else 1
		for s in [-1.0, 1.0]:
			var o := Vector3.ZERO
			o[a] = s
			for i in count:
				var ps := []
				var uv := []
				for e in [[i, -1.0], [i + 1, -1.0], [i + 1, 1.0], [i, 1.0]]:
					var p := Vector3.ZERO
					p[a] = h[a] * s
					p[b] = lerpf(-k[b], k[b], float(e[0]) / count)
					p[d] = k[d] * e[1]
					ps.append(at + p)
					uv.append(Vector2(p[b], p[d]))
				quad(ps, [o, o, o, o], uv, col, m)
			var q := (a + 1) % 3 # the edges between this face and the next
			var w := (a + 2) % 3
			for s2 in [-1.0, 1.0]:
				var o2 := Vector3.ZERO
				o2[q] = s2
				var many := fine if long == w else 1
				for i in many:
					var ps := []
					for e in [[0, i], [0, i + 1], [1, i + 1], [1, i]]:
						var p := Vector3.ZERO
						p[a] = (h[a] if e[0] == 0 else k[a]) * s
						p[q] = (k[q] if e[0] == 0 else h[q]) * s2
						p[w] = lerpf(-k[w], k[w], float(e[1]) / many)
						ps.append(at + p)
					quad(ps, [o, o, o2, o2], Z, col, m)
	if r < 0.02: return
	for x in [-1.0, 1.0]: for y in [-1.0, 1.0]: for z in [-1.0, 1.0]:
		var c0 := at + Vector3(k.x * x, k.y * y, k.z * z)
		var ox := Vector3(x, 0, 0); var oy := Vector3(0, y, 0); var oz := Vector3(0, 0, z)
		quad([c0 + ox * r, c0 + oy * r, c0 + oz * r, c0 + oz * r], [ox, oy, oz, oz], Z, col, m)

## Drops what a ship drawn from outside has within this body: the ends of rings and the undersides of what stands on it.
static func hollow(h: Hull, sec: Array, z0: float, z1: float, under := -INF) -> void:
	for m in 3:
		var from := [h.v[m], h.n[m], h.c[m], h.u[m]]
		var keep := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
		for i in range(0, h.v[m].size(), 3):
			var p: Vector3 = (h.v[m][i] + h.v[m][i + 1] + h.v[m][i + 2]) / 3.0
			if p.z > z0 and p.z < z1 and p.y < under and h.n[m][i].y < -0.3 and absf(p.x) < at(sec, p.z)[1] * 1.05: continue
			var out := [_out(sec, z0, z1, h.v[m][i]), _out(sec, z0, z1, h.v[m][i + 1]), _out(sec, z0, z1, h.v[m][i + 2])]
			if not out.has(true): continue
			if h.coarse or not out.has(false): # far away nobody sees into it
				for k in 4: for e in 3: keep[k].append(from[k][i + e])
				continue
			# cut along the skin: what is left has three or four corners
			var ring := []
			for e in 3:
				var f := (e + 1) % 3
				if out[e]: ring.append([i + e, i + e, 0.0])
				if out[e] == out[f]: continue
				var lo := 0.0
				var hi := 1.0
				for step in 7:
					var mid := (lo + hi) * 0.5
					if _out(sec, z0, z1, h.v[m][i + e].lerp(h.v[m][i + f], mid)) == out[e]: lo = mid
					else: hi = mid
				ring.append([i + e, i + f, hi if out[f] else lo])
			for t in range(1, ring.size() - 1):
				for c in [ring[0], ring[t], ring[t + 1]]:
					for k in 4: keep[k].append(from[k][c[0]].lerp(from[k][c[1]], c[2]))
		h.v[m] = keep[0]
		h.n[m] = keep[1]
		h.c[m] = keep[2]
		h.u[m] = keep[3]

## Divides what reaches over this skin into smaller pieces, so that hollow cuts closer along it.
static func finer(h: Hull, sec: Array, z0: float, z1: float) -> void:
	if h.coarse: return
	for m in 3:
		var from := [h.v[m], h.n[m], h.c[m], h.u[m]]
		var keep := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
		for i in range(0, h.v[m].size(), 3):
			var out := [0, 1, 2].map(func(e: int) -> bool: return _out(sec, z0, z1, h.v[m][i + e]))
			var parts := [[0, 0], [1, 1], [2, 2]] if out[0] == out[1] and out[1] == out[2] else [[0, 0], [0, 1], [0, 2], [0, 1], [1, 1], [1, 2], [0, 2], [1, 2], [2, 2], [0, 1], [1, 2], [0, 2]]
			for q in parts: for k in 4: keep[k].append(from[k][i + q[0]].lerp(from[k][i + q[1]], 0.5))
		h.v[m] = keep[0]
		h.n[m] = keep[1]
		h.c[m] = keep[2]
		h.u[m] = keep[3]

static func _out(sec: Array, z0: float, z1: float, p: Vector3) -> bool: ## outside of the skin, or on it
	if p.z <= z0 or p.z >= z1: return true
	var s := at(sec, p.z)
	var y: float = p.y - s[4]
	return pow(absf(p.x) / s[1], s[6]) + pow(absf(y) / (s[2] if y > 0 else s[3]), s[6]) > 0.97

## The hull from inside, between two angles (0 on top, 1 below) on one side. holes: [z0, z1, a0, a1] that stay open.
func liner(sec: Array, z0: float, z1: float, a0: float, a1: float, col, grow := -0.1, holes := [], step := 0.4) -> void:
	var zs := _cuts(z0, z1, step, holes, 0)
	var aa := _cuts(a0, a1, 0.05, holes, 2)
	var sgn := 1.0
	var row := func(z: float) -> Array:
		return aa.map(func(a: float) -> Array: return [on(sec, z, a * sgn, grow), -_normal(sec, clampf(z, sec[0][0] + 0.05, sec[-1][0] - 0.05), a * sgn), Vector2(a * 4.0, z)])
	var last: Array = row.call(zs[0])
	for k in range(1, zs.size()):
		var now: Array = row.call(zs[k])
		var zm: float = (zs[k - 1] + zs[k]) * 0.5
		for i in aa.size() - 1:
			var am: float = (aa[i] + aa[i + 1]) * 0.5
			if holes.any(func(h): return zm > h[0] and zm < h[1] and am > h[2] and am < h[3]): continue
			var f := [last[i], last[i + 1], now[i + 1], now[i]]
			quad(f.map(func(q): return q[0]), f.map(func(q): return q[1]), f.map(func(q): return q[2]), Curved._tone(col, zm, on(sec, zm, am, grow).y))
		last = now
static func _cuts(lo: float, hi: float, step: float, holes: Array, at: int) -> Array:
	var out := []
	var count := maxi(1, ceili((hi - lo) / step))
	for i in count + 1: out.append(lerpf(lo, hi, float(i) / count))
	for h in holes: for q in [h[at], h[at + 1]]: if q > lo and q < hi: out.append(q)
	out.sort()
	var clean := [out[0]]
	for q in out: if q - clean[-1] > 0.004: clean.append(q)
	return clean

## A frame that runs around the inside of the hull.
func rib(sec: Array, z: float, w: float, high: float, a0: float, a1: float, col: Color, grow := -0.1) -> void:
	var count := maxi(2, ceili(absf(a1 - a0) / 0.045))
	for i in count:
		var p := []
		for e in [[i, z - w / 2], [i + 1, z - w / 2], [i + 1, z + w / 2], [i, z + w / 2]]:
			var a := lerpf(a0, a1, float(e[0]) / count)
			p.append([on(sec, z, a, grow - high), -_normal(sec, z, a), on(sec, z, a, grow + 0.01), e[1]])
		var at := func(q: Array, deep: bool) -> Vector3:
			var o: Vector3 = q[2] if deep else q[0]
			o.z = q[3]
			return o
		quad(p.map(func(q): return at.call(q, false)), p.map(func(q): return q[1]), [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], col)
		for s in [[0, 1, -1.0], [3, 2, 1.0]]:
			var o := Vector3(0, 0, s[2])
			quad([at.call(p[s[0]], false), at.call(p[s[1]], false), at.call(p[s[1]], true), at.call(p[s[0]], true)], [o, o, o, o], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], col.darkened(0.15))

## The angle on the hull where it has this height.
static func angle(sec: Array, z: float, y: float, grow := -0.1) -> float:
	var lo := 0.0
	var hi := 1.0
	for i in 22:
		var a := (lo + hi) * 0.5
		if on(sec, z, a, grow).y > y: lo = a
		else: hi = a
	return lo

## A flat floor of plates, finely divided so the light on it is soft.
func ground(from: Vector3, to: Vector3, step: float, tone: Callable) -> void:
	var nx := maxi(1, roundi((to.x - from.x) / step))
	var nz := maxi(1, roundi((to.z - from.z) / step))
	for i in nx: for k in nz:
		var x0 := lerpf(from.x, to.x, float(i) / nx); var x1 := lerpf(from.x, to.x, float(i + 1) / nx)
		var z0 := lerpf(from.z, to.z, float(k) / nz); var z1 := lerpf(from.z, to.z, float(k + 1) / nz)
		var o := Vector3.UP
		quad([Vector3(x0, from.y, z0), Vector3(x1, from.y, z0), Vector3(x1, from.y, z1), Vector3(x0, from.y, z1)], [o, o, o, o], [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)], tone.call((x0 + x1) * 0.5, (z0 + z1) * 0.5))

func up(at: Vector3, prof: Array, sides := 14, wide := 1.0) -> void: ## a turned part that stands: [height, radius, colour, material]
	var was := t
	t = was * Transform3D(Basis(Vector3.RIGHT, -PI / 2), at)
	turn(Vector3.ZERO, prof.map(func(q): return [q[0], q[1], Color(q[2], 0.9)] + q.slice(3)), sides, wide)
	t = was

## A leaf that hangs or stands: a bent, pointed blade.
func leaf(at: Vector3, dir: Vector3, l: float, w: float, bend: float, col: Color) -> void:
	var side := dir.cross(Vector3.UP).normalized() if absf(dir.y) < 0.98 else Vector3.RIGHT
	var p := at
	var d := dir.normalized()
	var last := [p, p, d]
	for i in range(1, 5):
		var f := i / 4.0
		p += d * l / 4.0
		d = (d + Vector3(0, -bend / 4.0, 0)).normalized()
		var k := side * w * 0.5 * sin(minf(1.0, f * 0.9 + 0.12) * PI) * (1.0 if i < 4 else 0.05)
		var now := [p - k, p + k, d]
		var o := side.cross(d).normalized()
		if o.y < 0: o = -o
		for s in [1.0, -1.0]: quad([last[0], last[1], now[1], now[0]], [o * s, o * s, o * s, o * s], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], Color(col.darkened(0.0 if s > 0 else 0.12), 0.9))
		last = now

func plant(at: Vector3, r: float, count: int, seed_: int, hangs := 0.5, tall := 0.5) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	for i in count:
		var a := TAU * (i + g.randf() * 0.7) / count
		leaf(at + Vector3(cos(a), 0, sin(a)) * r * 0.15, Vector3(cos(a) * 0.8, tall + g.randf() * 0.6, sin(a) * 0.8), r * g.randf_range(0.8, 1.25), r * 0.34, hangs * g.randf_range(0.8, 1.6) * 2.0, [LEAF, LEAF2, Color("7db257")][i % 3])

func pot(at: Vector3, r: float, col: Color, seed_: int) -> void:
	up(at, [[0.0, r * 0.62, col], [r * 1.0, r * 0.95, col], [r * 1.02, r * 1.05, col.lightened(0.15)], [r * 1.2, r * 1.05, col.lightened(0.15)], [r * 1.2, r * 0.8, Color("4a3428")], [r * 1.1, 0.0, Color("4a3428")]], 12)
	plant(at + Vector3(0, r * 1.1, 0), r * 2.3, 11, seed_)

func lamp_on(at: Vector3) -> void: ## a lamp for a table
	up(at, [[0.0, 0.075, WOOD2], [0.02, 0.075, WOOD2], [0.05, 0.03, WOOD2], [0.1, 0.055, Color("b8623a")], [0.15, 0.05, Color("b8623a")], [0.2, 0.014, WOOD2], [0.24, 0.014, WOOD2]], 10)
	up(at, [[0.21, 0.125, Color(1.0, 0.82, 0.58), GLOW], [0.36, 0.082, Color(1.0, 0.9, 0.7), GLOW], [0.36, 0.0, Color(1.0, 0.95, 0.8), GLOW]], 14)

func lantern(at: Vector3, side: float) -> void: ## on a wall
	soft(at + Vector3(-side * 0.02, 0, 0), Vector3(0.04, 0.26, 0.14), 0.015, DARKER)
	soft(at + Vector3(-side * 0.09, 0.1, 0), Vector3(0.12, 0.03, 0.13), 0.012, DARKER)
	soft(at + Vector3(-side * 0.09, -0.1, 0), Vector3(0.12, 0.03, 0.13), 0.012, DARKER)
	soft(at + Vector3(-side * 0.09, 0, 0), Vector3(0.085, 0.17, 0.09), 0.03, WARM.lightened(0.25), GLOW)

func strip(at: Vector3, size: Vector3, col := WARM) -> void: ## a light behind a cover
	soft(at + Vector3(0, 0.02, 0), size + Vector3(0.07, 0.03, 0.07), 0.02, DARKER)
	soft(at, size, minf(size.x, size.z) * 0.2, col.lightened(0.2), GLOW)

func books(at: Vector3, l: float, axis: int, seed_: int) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var x := 0.0
	while x < l - 0.05:
		var w := g.randf_range(0.028, 0.05)
		var h := g.randf_range(0.16, 0.225)
		var p := at + Vector3(0, h / 2, 0)
		p[axis] += x + w / 2
		var size := Vector3(0.15, h, 0.15)
		size[axis] = w - 0.004
		soft(p, size, 0.008, [Color("a8443a"), Color("3f6f8f"), Color("d1a04a"), Color("4f7a50"), Color("8a5a8a"), CREAM][g.randi() % 6])
		x += w
		if g.randf() < 0.16: x += 0.05

func crate(at: Vector3, size: Vector3, col: Color) -> void:
	soft(at, size, 0.035, col)
	for s in [-1.0, 1.0]: soft(at + Vector3(0, 0, s * size.z * 0.3), size * Vector3(1, 1, 0) + Vector3(0.03, 0.03, 0.055), 0.015, DARKER)
	soft(at + Vector3(-size.x * 0.5 - 0.01, 0, 0), Vector3(0.025, 0.09, 0.14), 0.01, RIB)
	soft(at + Vector3(-size.x * 0.5 - 0.022, 0.015, 0), Vector3(0.012, 0.025, 0.06), 0.004, WARM, GLOW)

func chair(at: Vector3, turn_: float, col: Color) -> void: ## the pilot's, seat at `at`
	var was := t
	t = was * Transform3D(Basis(Vector3.UP, turn_), at)
	up(Vector3(0, -0.46, 0), [[0.0, 0.24, DARKER], [0.04, 0.2, DARKER], [0.06, 0.06, PANEL2], [0.4, 0.06, PANEL2]], 12)
	soft(Vector3(0, 0, 0), Vector3(0.5, 0.13, 0.5), 0.06, col)
	soft(Vector3(0, 0.4, 0.27), Vector3(0.48, 0.74, 0.13), 0.06, col)
	soft(Vector3(0, 0.42, 0.205), Vector3(0.28, 0.56, 0.05), 0.024, Color("c06a2c"))
	soft(Vector3(0, 0.86, 0.27), Vector3(0.3, 0.17, 0.11), 0.05, col.lightened(0.1))
	for s in [-1.0, 1.0]: soft(Vector3(s * 0.29, 0.19, 0.03), Vector3(0.08, 0.06, 0.36), 0.028, DARKER)
	t = was

# ------------------------------------------------------------------ the Pelican
func _pelican() -> void:
	var plan: Dictionary = Deck.PLANS.ship_pelican
	solids = plan.solid.filter(func(b): return b[1].y < 3.7 and b[0].y >= 1.0 and not (absf(b[0].x) > 1.6 and absf(b[1].x) > 1.6 and b[1].x * b[0].x > 0))
	var hull := ShipShapes.PELICAN_HULL
	var top := ShipShapes.PELICAN_GLASS.slice(0, 4) # behind the glass the ceiling comes down to the roof of the room
	top += [[-2.7, 1.13, 0.98, 0.3, 3.58, 0, 2.8], [-1.9, 1.05, 0.58, 0.3, 3.6, 0, 2.8], [-1.2, 0.8, 0.07, 0.3, 3.6, 0, 2.6]]
	const F := Deck.LOW
	const C := Deck.HIGH
	var tone := func(z: float, y: float) -> Color:
		if y > 3.3: return PANEL2
		if y < 1.95 if z > -2.4 else y < 2.9: return PANEL2
		return PANEL if fposmod(z + 9.0, 1.1) > 0.02 else DARKER
	var side := func(z: float) -> float: # the angle on the hull where the canopy begins
		var wide: float = at(top, z)[1] - 0.05
		var a := 0.0
		while on(hull, z, a, -0.1).x < wide and a < 0.45: a += 0.004
		return a
	# the hull around the room and the bridge. On top it opens into the canopy.
	for s in [1.0, -1.0]:
		flip = s < 0
		var holes := []
		for w in plan.windows: if w[0] == s: holes.append([w[1], w[2], angle(hull, w[1], w[4]), angle(hull, w[1], w[3])])
		var low := angle(hull, 0.0, F - 0.02)
		liner(hull, -1.25, 4.2, 0.0, low, tone, -0.1, holes)
		for k in 12: # beside the canopy
			var z0 := lerpf(-7.0, -1.25, k / 12.0)
			var z1 := lerpf(-7.0, -1.25, (k + 1) / 12.0)
			_strip(hull, z0, z1, maxf(side.call(z0) - 0.015, 0.0), maxf(side.call(z1) - 0.015, 0.0), angle(hull, z0, F - 0.02), angle(hull, z1, F - 0.02), tone, holes)
		# from the hull up to the glass, and the roof behind the glass
		liner(top, -3.62, -1.22, 0.0, 0.36, PANEL2, -0.05, [], 0.2)
		liner(top, -3.62, -1.22, 0.36, 0.56, PANEL, -0.05, [], 0.2)
		for z in [-6.1, -4.9, -3.6]: rib(top, z, 0.09, 0.03, 0.0, 0.52, RIB, -0.01)
		rib(top, -2.4, 0.07, 0.03, 0.0, 0.5, RIB, -0.05)
		rib(hull, -1.24, 0.12, 0.11, 0.0, angle(hull, -1.24, 3.2) if s < 0 else low, RIB, -0.02) # over the seam between the two ceilings
		_rail(top, -6.9, -1.25, 0.5, 0.05, DARKER)
		_rail(top, -6.6, -3.6, 0.17, 0.025, RIB)
		for z in [-2.36, 0.36 if s < 0 else 0.62, 1.42, 2.55, 3.75]: rib(hull, z, 0.1, 0.05, side.call(z) if z < -1.2 else 0.0, low, RIB)
		_rail(hull, -2.3, 4.1, angle(hull, 0.0, F + 0.05), 0.05, DARKER)
		_rail(hull, -2.3, 4.1, 0.29, 0.035, RIB)
	flip = false
	for w in plan.windows: _window(hull, w)
	# floors and steps
	var plates := func(x: float, z: float) -> Color:
		return FLOOR.darkened(0.12) if (floori(z / 0.8 + 50.0) + floori(x / 0.85 + 50.0)) % 2 else FLOOR
	var planks := func(x: float, z: float) -> Color:
		return Color(WOOD2.lerp(WOOD, 0.25 + 0.25 * sin(floorf(x / 0.17) * 12.9 + floorf((z + floorf(x / 0.17) * 0.61) / 1.1) * 4.1)), 0.9)
	ground(Vector3(-1.74, F, -2.6), Vector3(1.74, F, 1.4), 0.17, planks)
	ground(Vector3(-1.74, F, 1.4), Vector3(1.74, F, 4.2), 0.2, plates)
	ground(Vector3(-1.74, C, -6.6), Vector3(1.74, C, -3.15), 0.22, plates)
	for i in 4:
		var y := lerpf(F, C, (i + 1) / 4.0)
		var z := -2.25 - i * 0.3
		soft(Vector3(0, y - 0.14, z - 0.16), Vector3(1.17, 0.28, 0.33), 0.03, PANEL2, BODY, 4)
		soft(Vector3(0, y - 0.05, z + 0.012), Vector3(0.96, 0.02, 0.02), 0.006, WARM, GLOW)
	# planters beside the steps, green down to the floor
	for s in [-1.0, 1.0]:
		soft(Vector3(s * 1.15, 1.95, -2.82), Vector3(1.16, 1.25, 1.0), 0.05, PANEL2, BODY, 3)
		soft(Vector3(s * 1.15, 2.6, -2.8), Vector3(1.18, 0.16, 1.02), 0.05, RIB, BODY, 3)
		soft(Vector3(s * 1.15, 2.665, -2.8), Vector3(1.0, 0.06, 0.82), 0.02, Color("4a3428"))
		for i in 5: plant(Vector3(s * (0.8 + 0.2 * i), 2.68, -2.55 - 0.13 * (i % 3)), 0.3, 8, 40 + i + int(s) * 9, 0.75, 0.35)
		soft(Vector3(s * 0.66, 2.2, -2.3), Vector3(0.05, 0.05, 0.05), 0.02, DARKER)
		_facing(Vector3(s * 1.0, 2.05, -2.32))
	# lights in the roof
	for z in [-1.55, 0.1, 2.0, 3.2]: strip(Vector3(0, 3.555, z), Vector3(0.34, 0.03, 0.8))
	strip(Vector3(0, 4.33, -2.95), Vector3(0.2, 0.03, 0.6))
	for s in [-1.0, 1.0]: pipe([Vector3(s * 0.62, 3.52, -1.2), Vector3(s * 0.62, 3.52, 1.25), Vector3(s * 0.62, 3.52, 4.1)], 0.035, WOOD2 if s < 0 else RIB)
	plain = true
	_lounge()
	plain = false
	_back(hull)
	_bridge()

func _facing(at: Vector3) -> void: ## a lantern that looks back into the room
	soft(at, Vector3(0.14, 0.26, 0.04), 0.015, DARKER)
	for y in [-0.1, 0.1]: soft(at + Vector3(0, y, 0.07), Vector3(0.13, 0.03, 0.12), 0.012, DARKER)
	soft(at + Vector3(0, 0, 0.07), Vector3(0.09, 0.17, 0.085), 0.03, WARM.lightened(0.25), GLOW)

## Part of the hull whose upper edge follows the canopy. Next to each other such parts share their corners, so no light gets through:
## where this side has a window (the first of holes), everything is divided at its edges.
func _strip(sec: Array, z0: float, z1: float, a0: float, a1: float, b0: float, b1: float, tone: Callable, holes: Array) -> void:
	var h: Array = holes[0] if holes.size() else []
	if h.size() and h[0] > z0 + 0.01 and h[0] < z1 - 0.01: # the window begins in here
		var f: float = (h[0] - z0) / (z1 - z0)
		_strip(sec, z0, h[0], a0, lerpf(a0, a1, f), b0, lerpf(b0, b1, f), tone, holes)
		_strip(sec, h[0], z1, lerpf(a0, a1, f), a1, lerpf(b0, b1, f), b1, tone, holes)
		return
	var divide := func(a: float, b: float) -> Array:
		if h.is_empty(): return range(10).map(func(i: int) -> float: return lerpf(a, b, i / 9.0))
		return range(4).map(func(i: int) -> float: return lerpf(a, h[2], i / 4.0)) + range(3).map(func(i: int) -> float: return lerpf(h[2], h[3], i / 3.0)) + range(6).map(func(i: int) -> float: return lerpf(h[3], b, i / 5.0))
	var front: Array = divide.call(a0, b0)
	var back: Array = divide.call(a1, b1)
	var open: bool = h.size() and h[0] < z1 - 0.01 and h[1] > z0 + 0.01
	for i in front.size() - 1:
		if open and i >= 4 and i < 7: continue
		var p := []
		for e in [[z0, front[i]], [z0, front[i + 1]], [z1, back[i + 1]], [z1, back[i]]]: p.append([on(sec, e[0], e[1], -0.1), -_normal(sec, e[0], e[1]), Vector2(e[1] * 4.0, e[0])])
		quad(p.map(func(q): return q[0]), p.map(func(q): return q[1]), p.map(func(q): return q[2]), tone.call((z0 + z1) * 0.5, (p[0][0].y + p[1][0].y) * 0.5))

## A rail along the hull at one angle.
func _rail(sec: Array, z0: float, z1: float, a: float, r: float, col: Color) -> void:
	var pts := []
	var count := maxi(1, ceili((z1 - z0) / 0.7))
	for i in count + 1: pts.append(on(sec, lerpf(z0, z1, float(i) / count), a, -0.11))
	pipe(pts, r, col)

func _window(hull: Array, w: Array) -> void:
	var x: float = on(hull, w[1], angle(hull, w[1], (w[3] + w[4]) * 0.5), -0.1).x * w[0]
	var z: float = (w[1] + w[2]) * 0.5
	var y: float = (w[3] + w[4]) * 0.5
	for e in [w[1], w[2]]: soft(Vector3(x + w[0] * 0.02, y, e), Vector3(0.17, w[4] - w[3] + 0.14, 0.09), 0.035, RIB)
	soft(Vector3(x + w[0] * 0.02, w[3] - 0.01, z), Vector3(0.2, 0.09, w[2] - w[1] + 0.09), 0.035, RIB, BODY, 4)
	soft(Vector3(x - w[0] * 0.0, w[4] + 0.01, z), Vector3(0.17, 0.09, w[2] - w[1] + 0.09), 0.035, RIB, BODY, 4)
	for k in range(1, 3 if w[2] - w[1] > 1.6 else 2):
		var at := lerpf(w[1], w[2], k / (3.0 if w[2] - w[1] > 1.6 else 2.0))
		soft(Vector3(x + w[0] * 0.04, y, at), Vector3(0.06, w[4] - w[3], 0.035), 0.012, DARKER)

func _lounge() -> void:
	const F := Deck.LOW
	# bed under the large window
	soft(Vector3(-1.23, F + 0.14, -1.25), Vector3(0.94, 0.28, 2.02), 0.05, WOOD2, BODY, 3)
	soft(Vector3(-1.23, F + 0.03, -1.25), Vector3(0.86, 0.03, 1.94), 0.01, WARM, GLOW)
	soft(Vector3(-1.24, F + 0.35, -1.25), Vector3(0.86, 0.2, 1.92), 0.08, CREAM, BODY, 3)
	soft(Vector3(-1.24, F + 0.39, -0.93), Vector3(0.92, 0.17, 1.3), 0.075, COVER, BODY, 4)
	soft(Vector3(-1.24, F + 0.45, -1.5), Vector3(0.93, 0.08, 0.22), 0.035, COVER.lightened(0.25), BODY, 2)
	soft(Vector3(-1.24, F + 0.44, -0.42), Vector3(0.94, 0.1, 0.3), 0.045, Color("c9793a"), BODY, 2)
	soft(Vector3(-1.02, F + 0.49, -1.95), Vector3(0.36, 0.14, 0.27), 0.065, Color("f2ece0"))
	soft(Vector3(-1.44, F + 0.49, -1.95), Vector3(0.36, 0.14, 0.27), 0.065, Color("f2ece0"))
	soft(Vector3(-1.24, F + 0.55, -1.8), Vector3(0.3, 0.13, 0.2), 0.06, Color("c9793a"))
	soft(Vector3(-1.23, F + 0.35, -2.25), Vector3(0.98, 0.7, 0.08), 0.035, WOOD, BODY, 2)
	# nightstand
	soft(Vector3(-1.47, F + 0.27, 0.06), Vector3(0.46, 0.54, 0.44), 0.035, WOOD)
	for y in [0.16, 0.38]:
		soft(Vector3(-1.235, F + y, 0.06), Vector3(0.02, 0.18, 0.36), 0.008, WOOD.lightened(0.12))
		soft(Vector3(-1.22, F + y, 0.06), Vector3(0.025, 0.02, 0.1), 0.008, DARKER)
	lamp_on(Vector3(-1.48, F + 0.54, 0.04))
	soft(Vector3(-1.36, F + 0.555, 0.2), Vector3(0.12, 0.03, 0.09), 0.008, Color("a8443a"))
	# shelf with books, a model and things from journeys
	for y in [0.02, 0.5, 0.98, 1.46, 1.94]: soft(Vector3(-1.53, F + y, 0.86), Vector3(0.34, 0.035, 0.9), 0.012, WOOD, BODY, 2)
	for z in [0.42, 1.3]: soft(Vector3(-1.53, F + 0.98, z), Vector3(0.36, 1.98, 0.04), 0.014, WOOD2, BODY, 2)
	soft(Vector3(-1.69, F + 0.98, 0.86), Vector3(0.02, 1.9, 0.86), 0.006, WOOD2.darkened(0.25), BODY, 3)
	books(Vector3(-1.52, F + 0.52, 0.47), 0.5, 2, 3)
	books(Vector3(-1.52, F + 1.0, 0.75), 0.5, 2, 8)
	pot(Vector3(-1.5, F + 0.52, 1.13), 0.075, Color("c9793a"), 5)
	up(Vector3(-1.5, F + 1.0, 0.6), [[0.0, 0.05, DARKER], [0.03, 0.05, DARKER], [0.035, 0.02, DARKER], [0.06, 0.02, DARKER]], 10)
	ball(Vector3(-1.5, F + 1.17, 0.6), 0.105, Color("4f93c9"), Color("6fae5c"))
	for z in Deck.PLANS.ship_pelican.shelf: up(Vector3(z.x, z.y - 0.02, z.z), [[0.0, 0.1, WOOD2], [0.02, 0.1, WOOD2], [0.02, 0.085, Color("d9a941")], [0.021, 0.0, Color("5a3a2a")]], 14) # for what the crew brings home
	soft(Vector3(-1.53, F + 0.24, 0.66), Vector3(0.24, 0.3, 0.34), 0.03, Color("b98a58"))
	soft(Vector3(-1.53, F + 0.24, 1.07), Vector3(0.24, 0.3, 0.34), 0.03, Color("8a6a4a"))
	# sofa for three under the other window
	soft(Vector3(1.4, F + 0.16, 0.23), Vector3(0.7, 0.24, 2.14), 0.05, WOOD2, BODY, 4)
	for k in 3:
		var z: float = Deck.PLANS.ship_pelican.seats[2 + k][0].z
		soft(Vector3(1.34, F + 0.35, z), Vector3(0.62, 0.2, 0.63), 0.075, SOFA, BODY, 2)
		soft(Vector3(1.61, F + 0.56, z), Vector3(0.2, 0.36, 0.62), 0.085, SOFA.darkened(0.08), BODY, 2)
	for z in [-0.82, 1.24]: soft(Vector3(1.38, F + 0.36, z), Vector3(0.68, 0.36, 0.14), 0.065, SOFA.darkened(0.08))
	soft(Vector3(1.6, F + 0.755, 0.21), Vector3(0.23, 0.03, 0.4), 0.012, COVER) # a blanket over the back
	soft(Vector3(1.5, F + 0.6, 0.21), Vector3(0.02, 0.3, 0.4), 0.008, COVER)
	lantern(Vector3(1.69, F + 1.36, 1.2), 1.0)
	# rug, woven in rings
	var c0 := Vector3(0.08, F + 0.006, -1.05)
	for i in 7:
		var r0 := 0.66 - i * 0.094
		up(c0 + Vector3(0, i * 0.0012, 0), [[0.0, r0, [COVER, CREAM, COVER.lightened(0.0), COVER.darkened(0.1), SOFA, COVER, CREAM][i]], [0.0, maxf(0.0, r0 - 0.1), CREAM]], 30)
	# the table with the picture of the ship
	up(Vector3(0, F, 0.3), [[0.0, 0.24, DARKER], [0.05, 0.22, DARKER], [0.09, 0.1, PANEL2], [0.6, 0.1, PANEL2], [0.66, 0.29, RIB], [0.74, 0.32, RIB], [0.78, 0.31, DARKER], [0.78, 0.23, TEAL, GLOW], [0.782, 0.2, Color("16384a")], [0.782, 0.0, Color("16384a")]], 22)
	for i in 6: soft(Vector3(cos(i * TAU / 6) * 0.27, F + 0.785, 0.3 + sin(i * TAU / 6) * 0.27), Vector3(0.03, 0.012, 0.03), 0.004, WARM if i % 2 else TEAL, GLOW)
	# the airlock: two leaves with a window each, a bright frame
	soft(Vector3(1.72, F + 1.0, -1.58), Vector3(0.14, 2.06, 1.0), 0.05, RIB, BODY, 3)
	for s in [-1.0, 1.0]:
		soft(Vector3(1.66, F + 0.98, -1.58 + s * 0.215), Vector3(0.12, 1.9, 0.42), 0.04, PANEL2, BODY, 3)
		soft(Vector3(1.595, F + 1.38, -1.58 + s * 0.2), Vector3(0.02, 0.4, 0.22), 0.009, Color("1d3b52"))
		soft(Vector3(1.6, F + 0.45, -1.58 + s * 0.2), Vector3(0.02, 0.5, 0.24), 0.009, Color("c06a2c"))
		soft(Vector3(1.6, F + 0.98, -1.58 + s * 0.05), Vector3(0.05, 0.24, 0.025), 0.01, RIB)
	soft(Vector3(1.6, F + 2.03, -1.58), Vector3(0.06, 0.045, 0.6), 0.015, Color(0.45, 1.0, 0.6), GLOW)
	soft(Vector3(1.64, F + 1.15, -0.99), Vector3(0.05, 0.2, 0.12), 0.015, DARKER)
	soft(Vector3(1.61, F + 1.18, -0.99), Vector3(0.012, 0.07, 0.07), 0.004, TEAL, GLOW)
	soft(Vector3(1.3, F + 0.012, -1.58), Vector3(0.62, 0.024, 0.9), 0.01, DARKER, BODY, 2)
	# lights on a string over the bed, a hanging plant
	var pts := []
	for i in 13: pts.append(Vector3(-1.5, 3.26 - 0.1 * sin(PI * fposmod(i / 6.0, 1.0)), -2.2 + i * 0.205))
	pipe(pts, 0.006, DARKER)
	for i in 13: soft(pts[i] - Vector3(0, 0.035, 0), Vector3(0.045, 0.055, 0.045), 0.02, [WARM.lightened(0.3), Color(1.0, 0.62, 0.42), Color(0.7, 0.9, 1.0)][i % 3], GLOW)
	for q in [Vector3(1.2, 3.42, -0.95), Vector3(1.3, 3.42, 0.95), Vector3(-1.15, 3.42, 0.3)]: hang(q)
	# pictures
	soft(Vector3(1.66, F + 1.72, 0.84), Vector3(0.03, 0.34, 0.44), 0.012, WOOD2)
	soft(Vector3(1.64, F + 1.72, 0.84), Vector3(0.015, 0.27, 0.37), 0.004, Color("2c3e78"))
	soft(Vector3(1.63, F + 1.75, 0.79), Vector3(0.012, 0.13, 0.13), 0.006, Color("e8934a"))

func hang(at: Vector3) -> void:
	pipe([at + Vector3(0, 0.1, 0), at - Vector3(0, 0.16, 0)], 0.007, DARKER)
	up(at - Vector3(0, 0.27, 0), [[0.0, 0.03, Color("c9793a")], [0.02, 0.07, Color("c9793a")], [0.1, 0.1, Color("c9793a")], [0.12, 0.1, CREAM], [0.12, 0.05, Color("4a3428")], [0.1, 0.0, Color("4a3428")]], 12)
	plant(at - Vector3(0, 0.16, 0), 0.27, 16, int(at.z * 100), 1.35, 0.3)
	plant(at - Vector3(0, 0.15, 0), 0.17, 9, int(at.z * 50), 0.8, 0.7)

func mug(at: Vector3, col: Color) -> void:
	up(at, [[0.0, 0.034, col], [0.085, 0.038, col], [0.085, 0.031, col], [0.07, 0.03, Color("4a2c1c")], [0.07, 0.0, Color("4a2c1c")]], 10)
	pipe([at + Vector3(0.034, 0.066, 0), at + Vector3(0.062, 0.055, 0), at + Vector3(0.06, 0.03, 0), at + Vector3(0.034, 0.02, 0)], 0.007, col)

func ball(at: Vector3, r: float, sea: Color, land: Color) -> void:
	var prof := []
	for i in 9:
		var g := PI * i / 8.0
		prof.append([-cos(g) * r, sin(g) * r, land if i in [2, 5] else sea])
	up(at, prof, 14)

func crystal(at: Vector3, h: float, col: Color) -> void:
	up(at, [[0.0, h * 0.2, col.darkened(0.25)], [h * 0.65, h * 0.26, col], [h, 0.0, col.lightened(0.3)]], 5)
	up(at + Vector3(0, 0, h * 0.3), [[0.0, h * 0.14, col.darkened(0.25)], [h * 0.4, h * 0.17, col], [h * 0.62, 0.0, col.lightened(0.3)]], 5)

func _back(hull: Array) -> void:
	const F := Deck.LOW
	# the arch between the rooms
	for s in [-1.0, 1.0]:
		soft(Vector3(s * 1.2, F + 1.12, 1.41), Vector3(0.94, 2.3, 0.16), 0.03, PANEL, BODY, 4)
		soft(Vector3(s * 0.77, F + 1.05, 1.41), Vector3(0.12, 2.1, 0.24), 0.05, RIB, BODY, 3)
		soft(Vector3(s * 0.705, F + 1.05, 1.41), Vector3(0.012, 1.7, 0.03), 0.004, WARM, GLOW)
	soft(Vector3(0, F + 2.14, 1.41), Vector3(1.66, 0.2, 0.24), 0.06, RIB, BODY, 3)
	# galley
	soft(Vector3(-1.4, F + 0.42, 2.25), Vector3(0.58, 0.84, 1.44), 0.03, PANEL2, BODY, 3)
	soft(Vector3(-1.39, F + 0.87, 2.25), Vector3(0.64, 0.06, 1.48), 0.025, WOOD, BODY, 4)
	for k in 3:
		soft(Vector3(-1.1, F + 0.45, 1.78 + k * 0.47), Vector3(0.025, 0.62, 0.43), 0.01, CREAM.darkened(0.12))
		soft(Vector3(-1.08, F + 0.66, 1.78 + k * 0.47), Vector3(0.03, 0.025, 0.16), 0.01, WOOD2)
	soft(Vector3(-1.4, F + 0.905, 1.8), Vector3(0.4, 0.02, 0.36), 0.008, DARKER) # stove
	for x in [-0.09, 0.09]: up(Vector3(-1.4 + x, F + 0.916, 1.8), [[0.0, 0.065, Color(1.0, 0.42, 0.16), GLOW], [0.003, 0.05, DARKER], [0.003, 0.0, DARKER]], 14)
	up(Vector3(-1.49, F + 0.92, 1.8), [[0.0, 0.07, Color("b84f3a")], [0.08, 0.085, Color("b84f3a")], [0.13, 0.05, Color("b84f3a")], [0.14, 0.015, DARKER], [0.17, 0.018, DARKER], [0.17, 0.0, DARKER]], 14) # kettle
	soft(Vector3(-1.4, F + 0.9, 2.35), Vector3(0.38, 0.02, 0.4), 0.008, Color("8c949c"))
	pipe([Vector3(-1.62, F + 0.9, 2.35), Vector3(-1.62, F + 1.1, 2.35), Vector3(-1.54, F + 1.15, 2.35), Vector3(-1.47, F + 1.1, 2.35)], 0.014, RIB)
	soft(Vector3(-1.55, F + 1.62, 2.25), Vector3(0.32, 0.46, 1.44), 0.03, CREAM.darkened(0.12), BODY, 3)
	for k in 3: soft(Vector3(-1.385, F + 1.45, 1.78 + k * 0.47), Vector3(0.025, 0.025, 0.14), 0.01, WOOD2)
	for k in 2: soft(Vector3(-1.387, F + 1.62, 2.01 + k * 0.47), Vector3(0.006, 0.44, 0.012), 0.002, DARKER)
	soft(Vector3(-1.52, F + 1.375, 2.25), Vector3(0.1, 0.02, 1.3), 0.006, WARM.lightened(0.2), GLOW)
	mug(Vector3(-1.32, F + 0.9, 2.67), Color("4f7f8c"))
	mug(Vector3(-1.45, F + 0.9, 2.75), Color("c9793a"))
	pot(Vector3(-1.56, F + 0.9, 2.86), 0.06, CREAM, 12)
	# lockers for suits
	for k in 2:
		var z := 3.32 + k * 0.52
		soft(Vector3(-1.4, F + 0.98, z), Vector3(0.6, 1.96, 0.5), 0.04, [Color("c06a2c"), PANEL][k], BODY, 3)
		soft(Vector3(-1.095, F + 0.98, z), Vector3(0.02, 1.76, 0.4), 0.008, [Color("cf7a38"), PANEL.lightened(0.1)][k], BODY, 2)
		for y in 4: soft(Vector3(-1.08, F + 1.5 + y * 0.07, z), Vector3(0.012, 0.025, 0.24), 0.004, DARKER)
		soft(Vector3(-1.075, F + 0.95, z + 0.14), Vector3(0.03, 0.18, 0.03), 0.012, DARKER)
		soft(Vector3(-1.078, F + 1.2, z + 0.13), Vector3(0.012, 0.04, 0.04), 0.004, TEAL, GLOW)
	# a bench for four with belts, drawers of the hold below
	soft(Vector3(1.42, F + 0.19, 2.785), Vector3(0.6, 0.32, 2.5), 0.03, PANEL2, BODY, 5)
	soft(Vector3(1.4, F + 0.37, 2.785), Vector3(0.68, 0.05, 2.52), 0.02, RIB, BODY, 5)
	for k in 4:
		var z: float = Deck.PLANS.ship_pelican.seats[5 + k][0].z
		soft(Vector3(1.113, F + 0.2, z), Vector3(0.025, 0.25, 0.55), 0.01, [Color("c9793a"), Color("7d8a94")][k % 2])
		soft(Vector3(1.095, F + 0.25, z), Vector3(0.03, 0.025, 0.18), 0.01, DARKER)
		soft(Vector3(1.35, F + 0.42, z), Vector3(0.52, 0.09, 0.55), 0.04, SOFA.darkened(0.05), BODY, 2)
		soft(Vector3(1.665, F + 0.86, z), Vector3(0.09, 0.74, 0.53), 0.035, SOFA.darkened(0.12), BODY, 2)
		soft(Vector3(1.64, F + 1.31, z), Vector3(0.11, 0.17, 0.32), 0.045, SOFA.darkened(0.05))
		for q in [-0.13, 0.13]: soft(Vector3(1.612, F + 0.87, z + q), Vector3(0.012, 0.7, 0.045), 0.004, DARKER)
		soft(Vector3(1.606, F + 0.72, z), Vector3(0.02, 0.05, 0.3), 0.006, DARKER)
		soft(Vector3(1.6, F + 0.72, z), Vector3(0.024, 0.07, 0.07), 0.01, Color("c9793a"))
	for k in 4: # flat lockers on the wall above, so that nobody bumps their head
		var z: float = Deck.PLANS.ship_pelican.seats[5 + k][0].z
		soft(Vector3(1.665, F + 1.66, z), Vector3(0.1, 0.38, 0.56), 0.03, [Color("4f7f8c"), Color("c9793a"), Color("d6d3cf"), Color("4f7f8c")][k], BODY, 2)
		soft(Vector3(1.608, F + 1.53, z), Vector3(0.025, 0.03, 0.2), 0.01, DARKER)
	soft(Vector3(1.64, F + 1.885, 2.785), Vector3(0.14, 0.05, 2.46), 0.015, DARKER, BODY, 4)
	soft(Vector3(1.6, F + 1.855, 2.785), Vector3(0.04, 0.02, 2.2), 0.008, WARM.lightened(0.2), GLOW)
	# the back: a door to the engines
	var wall := func(x: float, y: float) -> Color: return PANEL2 if y < 1.95 or y > 3.3 else PANEL
	for i in 14: for k in 9:
		var o := Vector3(0, 0, -1)
		var x0 := -1.76 + i * 3.52 / 14; var x1 := x0 + 3.52 / 14
		var y0 := F + k * 2.3 / 9; var y1 := y0 + 2.3 / 9
		quad([Vector3(x0, y0, 4.14), Vector3(x1, y0, 4.14), Vector3(x1, y1, 4.14), Vector3(x0, y1, 4.14)], [o, o, o, o], [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)], wall.call(x0, (y0 + y1) / 2))
	soft(Vector3(0, F + 1.0, 4.12), Vector3(1.1, 2.04, 0.14), 0.06, RIB, BODY, 3)
	soft(Vector3(0, F + 0.97, 4.06), Vector3(0.88, 1.86, 0.1), 0.04, DARKER, BODY, 3)
	for s in [-1.0, 1.0]: soft(Vector3(s * 0.21, F + 0.97, 4.02), Vector3(0.4, 1.76, 0.06), 0.03, Color("9c6d3a"), BODY, 2)
	for k in 5: soft(Vector3(0, F + 0.3 + k * 0.07, 3.985), Vector3(0.62, 0.028, 0.012), 0.005, DARKER)
	turn(Vector3(0, F + 1.38, 3.985), [[0.03, 0.17, RIB], [-0.01, 0.17, RIB], [-0.015, 0.13, Color(0.35, 0.8, 1.0), GLOW], [-0.016, 0.0, Color(0.8, 0.95, 1.0), GLOW]], 18)
	soft(Vector3(0, F + 1.92, 4.0), Vector3(0.5, 0.04, 0.05), 0.012, Color(1.0, 0.55, 0.2), GLOW)

func _bridge() -> void:
	const C := Deck.HIGH
	chair(Vector3(0, C + 0.5, -4.26), 0.0, CREAM.darkened(0.15))
	for s in [-1.0, 1.0]: # a seat for the crew, and consoles along the sides
		chair(Vector3(s * 0.8, C + 0.6, -3.7), 0.0, CREAM.darkened(0.22))
		soft(Vector3(s * 1.1, C + 0.99, -4.3), Vector3(0.42, 0.22, 0.05), 0.02, DARKER)
		soft(Vector3(s * 1.1, C + 0.99, -4.272), Vector3(0.36, 0.165, 0.006), 0.002, Color(0.03, 0.12, 0.2), GLOW)
		for q in 4: soft(Vector3(s * 1.1 - 0.12 + q * 0.08, C + 0.95 + 0.02 * ((q * 5 + int(s)) % 3), -4.267), Vector3(0.045, 0.03 + 0.04 * ((q * 5 + int(s)) % 3), 0.004), 0.001, [TEAL, Color(1.0, 0.7, 0.3)][q % 2], GLOW)
		soft(Vector3(s * 1.36, C + 0.4, -5.02), Vector3(0.78, 0.8, 1.66), 0.06, PANEL2, BODY, 4)
		soft(Vector3(s * 1.34, C + 0.83, -5.02), Vector3(0.84, 0.07, 1.7), 0.03, RIB, BODY, 4)
		soft(Vector3(s * 0.965, C + 0.42, -5.02), Vector3(0.012, 0.5, 1.4), 0.004, DARKER)
		soft(Vector3(s * 0.955, C + 0.1, -5.02), Vector3(0.02, 0.025, 1.55), 0.006, WARM, GLOW)
		for k in 3:
			var at := Vector3(s * 1.3, C + 0.89, -5.56 + k * 0.52)
			soft(at, Vector3(0.44, 0.045, 0.48), 0.015, DARKER)
			soft(at + Vector3(0, 0.024, 0), Vector3(0.37, 0.006, 0.4), 0.002, Color(0.03, 0.12, 0.2), GLOW)
			for q in 4: soft(at + Vector3(-0.1 + 0.05 * (q % 2), 0.028, -0.13 + q * 0.085), Vector3(0.1 + 0.09 * ((q * 7 + k) % 3) * 0.5, 0.004, 0.025), 0.001, [TEAL, Color(1.0, 0.7, 0.3), TEAL.darkened(0.4)][(q + k) % 3], GLOW)
		for k in 5: soft(Vector3(s * 1.0, C + 0.88, -5.5 + k * 0.08), Vector3(0.05, 0.03, 0.045), 0.01, [WARM, TEAL, Color(1.0, 0.35, 0.2)][k % 3], GLOW)
		pot(Vector3(s * 1.53, C + 0.87, -4.32), 0.06, [Color("4f7f8c"), Color("c9793a")][int(s > 0)], 21 + int(s))
	mug(Vector3(0.98, C + 0.87, -4.42), Color("c9793a"))
	# in front of the dash up to the glass
	soft(Vector3(0, 3.46, -6.35), Vector3(1.9, 0.07, 1.5), 0.03, DARKER, BODY, 4)
	soft(Vector3(0, 2.95, -5.62), Vector3(2.0, 1.1, 0.1), 0.03, DARKER, BODY, 3)
