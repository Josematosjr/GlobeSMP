class_name BoatShape
extends RefCounted
## The Gull, an open boat: a smooth hull with a sharp bow, a wooden deck, a low windscreen, a seat at the wheel and a bench
## for three, and two motors at the stern. y 0 is the keel, the water reaches up to DRAFT. Also what is built onto it at its
## dock (built) and the harpoon gun on the bow, which turns by itself (gun). The seats belong to the shape: SEATS.

const W := Curved.WHITE
const G := Curved.GREY
const S := Curved.STEEL
const N := Curved.NIGHT
const O := Hull.ORANGE
const WOOD := Color("a8794c")
const SEAM := Color("5d4030")
const ICE := Color(0.62, 0.9, 1.0)

const DRAFT := 0.42 ## how deep it lies in the water
const FLOOR := 0.52 ## the deck people stand on
const BOW := Vector3(0, 1.52, -2.35) ## where the harpoon gun turns
const SEATS := [Vector3(0, 0.98, 0.42), Vector3(-0.66, 0.92, 1.78), Vector3(0.66, 0.92, 1.78), Vector3(0, 0.92, 1.78)] ## the first is the wheel

## The lines of the hull: [z, keel, half width and height of the chine, half width and height of the edge].
const LINES := [[-3.95, 1.16, 0.015, 1.2, 0.05, 1.5], [-3.72, 0.66, 0.1, 0.86, 0.36, 1.48], [-3.2, 0.27, 0.36, 0.64, 0.78, 1.42], [-2.4, 0.08, 0.68, 0.48, 1.1, 1.33],
	[-1.2, 0.0, 0.95, 0.37, 1.29, 1.23], [0.4, 0.0, 1.05, 0.32, 1.35, 1.15], [2.0, 0.0, 1.05, 0.31, 1.33, 1.11], [3.3, 0.02, 1.0, 0.31, 1.24, 1.1]]
const STERN := 3.3
const CABIN := -1.15 ## the foredeck ends here
const RIM := 0.17

## Which seat of this boat somebody has, -1 when it is no boat or they aren't in it.
static func seat(v: Dictionary, peer: int) -> int:
	if v.is_empty() or not Refit.is_boat(v.item): return -1
	return 0 if v.pilot == peer else (mini(v.crew.find(peer) + 1, SEATS.size() - 1) if peer in v.crew else -1)
static func sits(n: int) -> Transform3D: return Transform3D(Basis(), SEATS[n] - Vector3(0, 0.5, 0))

## A point of the outer skin. u: 0 keel, 1 chine, 2 edge.
static func skin(z: float, u: float, grow := 0.0) -> Vector3:
	var q := Curved.at(LINES, z)
	if u <= 1.0:
		var k := u * 0.985
		return Vector3(q[2] * u + grow * 0.3 * u, lerpf(q[1], q[3], pow(k, 1.15)) - grow * (1.0 - u * 0.4), z)
	var t := u - 1.0
	return Vector3(lerpf(q[2] + 0.045 * minf(1.0, q[2] * 4.0), q[4], pow(t, 1.35 if z < -1.5 else 1.1)) + grow, lerpf(q[3] + 0.015, q[5], t), z)

## A surface through a function of z and u, smooth between the steps, facing out.
static func sheet(h: Curved, f: Callable, zs: Array, us: Array, col, out: Vector3) -> void:
	var rows := []
	for z: float in zs:
		var row := []
		for u: float in us:
			var p: Vector3 = f.call(z, u)
			var o := ((f.call(minf(z + 0.03, zs[-1]), u) - f.call(maxf(z - 0.03, zs[0]), u)) as Vector3).cross(f.call(z, minf(u + 0.02, us[-1])) - f.call(z, maxf(u - 0.02, us[0])))
			o = o.normalized() if o.length_squared() > 1e-14 else out
			row.append([p, o if o.dot(out) > 0.0 else -o, Vector2(p.x + p.y, z)])
		rows.append(row)
	for k in zs.size() - 1: for i in us.size() - 1:
		var q := [rows[k][i], rows[k][i + 1], rows[k + 1][i + 1], rows[k + 1][i]]
		h.quad(q.map(func(e): return e[0]), q.map(func(e): return e[1]), q.map(func(e): return e[2]), col if col is Color else col.call((zs[k] + zs[k + 1]) * 0.5, (us[i] + us[i + 1]) * 0.5))

static func steps(a: float, b: float, n: int) -> Array: return range(n + 1).map(func(i): return lerpf(a, b, float(i) / n))

## A box with round edges.
static func soft(h: Curved, at: Vector3, size: Vector3, col: Color, square := 6.0) -> void:
	var x := size.x * 0.5
	var y := size.y * 0.5
	var z := size.z * 0.5
	var e := minf(0.06, z * 0.4)
	h.body([[at.z - z, x - e, y - e, y - e, at.y, at.x, square], [at.z - z + e * 0.4, x - e * 0.25, y - e * 0.25, y - e * 0.25, at.y, at.x, square], [at.z - z + e, x, y, y, at.y, at.x, square],
		[at.z + z - e, x, y, y, at.y, at.x, square], [at.z + z - e * 0.4, x - e * 0.25, y - e * 0.25, y - e * 0.25, at.y, at.x, square], [at.z + z, x - e, y - e, y - e, at.y, at.x, square]], col, 16, 3.0)

static func gull() -> Dictionary:
	var h := Curved.new()
	var far := h.coarse
	var zs := [-3.95, -2.4, 0.4, STERN] if far else [-3.95, -3.85, -3.72, -3.5, -3.2, -2.8, -2.4, -1.8, -1.2, -0.4, 0.4, 1.2, 2.0, 2.7, STERN]
	h.pair(func() -> void:
		# outer skin
		sheet(h, func(z, u): return skin(z, u), zs, [0.0, 1.0] if far else [0.0, 0.5, 1.0], N, Vector3(0.3, -1, 0))
		sheet(h, func(z, u): return skin(z, u), zs, [1.0, 2.0] if far else [1.0, 1.14, 1.3, 1.5, 1.62, 1.78, 2.0], func(_z, u): return O if u > 1.62 and u < 1.78 else (N if u < 1.14 else W), Vector3(1, 0.1, 0))
		# edge all around with a rubber bar outside
		sheet(h, func(z, u):
			var q := Curved.at(LINES, z)
			return Vector3(maxf(0.0, float(q[4]) - RIM * u), float(q[5]) + 0.035 * sin(minf(1.0, u * 4.0) * PI * 0.5), z), zs, [0.0, 1.0] if far else [0.0, 0.12, 0.25, 1.0], W, Vector3.UP)
		if far: return
		sheet(h, func(z, u):
			var q := Curved.at(LINES, z)
			return Vector3(float(q[4]) + sin(u * PI) * 0.055, float(q[5]) + 0.01 - u * 0.11, z), zs, [0.0, 0.3, 0.7, 1.0], S, Vector3(1, 0, 0))
		# inside
		var inner := steps(CABIN, STERN - 0.35, 6)
		sheet(h, func(z, u):
			var q := Curved.at(LINES, z)
			return Vector3(lerpf(float(q[4]) - RIM, float(q[2]) - 0.02, u), lerpf(float(q[5]) + 0.035, FLOOR, u), z), inner, [0.0, 0.42, 0.5, 1.0], func(_z, u): return O if u > 0.42 and u < 0.5 else Color("bdb9b6"), Vector3(-1, 0.2, 0))
		# wooden deck
		for i in 7:
			var a := i * 0.15
			for q in [[a + 0.012, a + 0.15, WOOD if i % 2 else WOOD.lightened(0.05)], [a, a + 0.012, SEAM]]:
				sheet(h, func(z, u): return Vector3(minf(lerpf(q[0], q[1], u), float(Curved.at(LINES, z)[2]) - 0.02), FLOOR, z), [CABIN, 0.2, 1.6, STERN - 0.35], [0.0, 1.0], q[2], Vector3.UP))
	# foredeck, a little arched, with a hatch and an orange mark
	var fore := [-3.95, -2.4, CABIN] if far else [-3.95, -3.7, -3.4, -3.0, -2.5, -2.0, -1.5, CABIN]
	var arch := func(z: float, u: float, up := 0.0) -> Vector3:
		var q := Curved.at(LINES, z)
		var half := maxf(0.0, float(q[4]) - RIM)
		return Vector3(u * half, float(q[5]) + 0.035 + 0.14 * (1.0 - u * u) * minf(1.0, half * 1.4) + up, z)
	h.pair(func() -> void:
		sheet(h, func(z, u): return arch.call(z, u), fore, [0.0, 1.0] if far else [0.0, 0.3, 0.6, 0.85, 1.0], W, Vector3.UP)
		if far: return
		sheet(h, func(z, u): return arch.call(z, 0.34 + u * 0.2, 0.012), [-3.1, -2.6, -2.0, -1.45], [0.0, 1.0], O, Vector3.UP)
		h.box(Vector3(0.62, 1.5, -2.15), Vector3(0.07, 0.09, 0.3), S, 0.02) # cleats
		h.box(Vector3(1.24, 1.21, 2.6), Vector3(0.07, 0.09, 0.3), S, 0.02)
		h.lamp(Vector3(0.62, 1.29, -3.42), Vector3(0.05, 0.07, 0.24), Color(1.0, 0.86, 0.5))
		# rail around the bow
		h.pipe([Vector3(0.0, 1.82, -3.78), Vector3(0.32, 1.81, -3.55), Vector3(0.68, 1.76, -3.0), Vector3(0.95, 1.66, -2.3), Vector3(1.1, 1.36, -1.75)], 0.026, S)
		for q in [[0.32, 1.81, -3.55], [0.68, 1.76, -3.0], [0.95, 1.66, -2.3]]: h.pipe([Vector3(q[0], q[1], q[2]), Vector3(q[0] - 0.03, 1.42, q[2] + 0.02)], 0.02, S))
	# stern
	h.pair(func() -> void:
		var q := Curved.at(LINES, STERN)
		var o := [Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK]
		var z2 := [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]
		h.quad([Vector3(0, q[1], STERN), Vector3(q[2], q[3], STERN), Vector3(q[2], q[3] + 0.02, STERN), Vector3(0, q[3] + 0.02, STERN)], o, z2, N)
		h.quad([Vector3(0, q[3] + 0.02, STERN), Vector3(q[2] + 0.04, q[3] + 0.02, STERN), Vector3(q[4], q[5], STERN), Vector3(0, q[5], STERN)], o, z2, W))
	h.box(Vector3(0, 0.82, STERN - 0.2), Vector3(2.2, 0.64, 0.36), W, 0.06)
	h.box(Vector3(0, 1.15, STERN - 0.2), Vector3(2.3, 0.05, 0.42), WOOD, 0.015)
	h.box(Vector3(0, 0.9, STERN + 0.02), Vector3(1.5, 0.3, 0.05), O, 0.01)
	# bulkhead and console
	h.box(Vector3(0, 0.95, CABIN + 0.02), Vector3(2.12, 0.86, 0.1), Color("bdb9b6"), 0.02)
	soft(h, Vector3(0, 1.0, CABIN + 0.24), Vector3(1.25, 0.72, 0.5), G)
	h.slab(Vector3(-0.52, 1.36, CABIN + 0.1), Vector3(-0.52, 1.22, CABIN + 0.52), 0.02, Vector3(0.52, 1.36, CABIN + 0.1), Vector3(0.52, 1.22, CABIN + 0.52), 0.02, N)
	if not far:
		for x in [-0.3, 0.0, 0.3]: h.slab(Vector3(x - 0.11, 1.375, CABIN + 0.16), Vector3(x - 0.11, 1.275, CABIN + 0.42), 0.012, Vector3(x + 0.11, 1.375, CABIN + 0.16), Vector3(x + 0.11, 1.275, CABIN + 0.42), 0.012, Color(0.36, 0.88, 1.0), Vector3(0, 0.95, 0.3), Hull.GLOW)
		var ring := range(13).map(func(i: int) -> Vector3: return Vector3(sin(TAU * i / 12.0) * 0.2, 1.17 + cos(TAU * i / 12.0) * 0.17, CABIN + 0.66 - cos(TAU * i / 12.0) * 0.1))
		h.pipe(ring, 0.024, N)
		h.pipe([ring[3], ring[9]], 0.018, S)
		h.pipe([Vector3(0, 1.17, CABIN + 0.66), Vector3(0, 1.08, CABIN + 0.45)], 0.03, S)
	_screen(h)
	# the seat at the wheel
	h.drum(Vector3(0, 0.66, SEATS[0].z), Vector3.UP, 0.09, 0.3, 10, S)
	h.drum(Vector3(0, FLOOR + 0.03, SEATS[0].z), Vector3.UP, 0.24, 0.05, 14, N)
	_chair(h, Vector3(0, 0.88, SEATS[0].z), 0.58)
	# the bench, with lockers below
	soft(h, Vector3(0, 0.68, 1.86), Vector3(2.02, 0.32, 0.62), Color("cfccc8"))
	for x in [-0.66, 0.0, 0.66]:
		_chair(h, Vector3(x, 0.84, 1.8), 0.62)
		h.box(Vector3(x, 0.7, 1.545), Vector3(0.24, 0.035, 0.03), O, 0.01)
	# the arch behind, with lamps and an antenna
	for k in 2:
		var z := 2.36 + k * 0.42
		h.pipe([Vector3(1.24, 1.12, z + 0.1), Vector3(1.2, 1.7, z), Vector3(1.02, 2.2, z - 0.1), Vector3(0.7, 2.38, z - 0.16), Vector3(0, 2.44, z - 0.18), Vector3(-0.7, 2.38, z - 0.16), Vector3(-1.02, 2.2, z - 0.1), Vector3(-1.2, 1.7, z), Vector3(-1.24, 1.12, z + 0.1)], 0.05, W if k == 0 else S)
	h.body([[2.06, 0.86, 0.02, 0.05, 2.44, 0.0, 5.0], [2.16, 0.94, 0.06, 0.05, 2.45, 0.0, 5.0], [2.62, 0.94, 0.06, 0.05, 2.45, 0.0, 5.0], [2.78, 0.84, 0.02, 0.05, 2.44, 0.0, 5.0]], W, 16, 0.6)
	h.lamp(Vector3(0, 2.44, 2.05), Vector3(0.9, 0.05, 0.03), Color(1.0, 0.86, 0.5))
	h.box(Vector3(0, 2.52, 2.4), Vector3(1.2, 0.02, 0.1), O, 0.0)
	h.pipe([Vector3(0.7, 2.48, 2.56), Vector3(0.76, 3.5, 2.8)], 0.014, N)
	h.lamp(Vector3(0.76, 3.52, 2.8), Vector3(0.05, 0.06, 0.05), Color(1.0, 0.25, 0.15))
	for x in [-0.46, 0.46]: motor(h, x, 1.0)
	return {"body": h.mesh(), "gun_at": BOW}

static func _screen(h: Curved) -> void:
	var n := 4 if h.coarse else 12
	var at := func(i: float, up: float) -> Vector3:
		var a := lerpf(-1.62, 1.62, i / n)
		return Vector3(sin(a) * lerpf(1.02, 0.94, up), lerpf(1.3 + 0.13 * cos(a), 1.62 + 0.02 * cos(a), up), CABIN - 0.02 - cos(a) * lerpf(0.52, 0.2, up))
	for i in n:
		var p := [at.call(i, 0.0), at.call(i + 1, 0.0), at.call(i + 1, 1.0), at.call(i, 1.0)]
		var o := ((p[1] - p[0]) as Vector3).cross(p[3] - p[0]).normalized()
		if o.z > 0.0: o = -o
		for s in [1.0, -1.0]: h.quad(p, [o * s, o * s, o * s, o * s], [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN], Curved.PANE if s > 0 else Curved.PANE.lightened(0.15), Hull.GLASS)
	if h.coarse: return
	h.pipe(range(n + 1).map(func(i): return at.call(i, 1.0)), 0.022, S)
	h.pipe(range(n + 1).map(func(i): return at.call(i, 0.02)), 0.028, N)
	for i in [0, 4, 8, 12]: h.pipe([at.call(i, 0.0), at.call(i, 1.0)], 0.018, S)

## Cushion and back, white with an orange seam. at: the top of what it stands on.
static func _chair(h: Curved, at: Vector3, wide: float) -> void:
	soft(h, at + Vector3(0, 0.04, 0), Vector3(wide, 0.14, 0.52), Color("e9e5df"), 4.0)
	soft(h, at + Vector3(0, 0.36, 0.3), Vector3(wide, 0.56, 0.13), Color("e9e5df"), 4.0)
	soft(h, at + Vector3(0, 0.36, 0.225), Vector3(wide * 0.62, 0.36, 0.05), O, 4.0)

## An outboard motor at the stern. big: 1 as it comes.
static func motor(h: Curved, x: float, big: float, tone := W) -> void:
	var z := STERN + 0.28
	var y := 1.12
	h.body([[z - 0.26 * big, 0.12 * big, 0.12 * big, 0.12, y + 0.05, x, 3.0], [z - 0.16 * big, 0.19 * big, 0.27 * big, 0.2, y + 0.05, x, 3.4], [z + 0.12 * big, 0.21 * big, 0.31 * big, 0.2, y + 0.05, x, 3.4], [z + 0.3 * big, 0.17 * big, 0.2 * big, 0.17, y + 0.04, x, 3.2], [z + 0.36 * big, 0.08 * big, 0.08 * big, 0.08, y + 0.04, x, 3.0]],
		func(_z: float, a: float) -> Color: return tone if a < 0.44 else (O if a < 0.56 else N), 18, 0.14)
	h.body([[z - 0.14, 0.09, 0.4, 0.42, y - 0.42, x, 4.0], [z + 0.1, 0.1, 0.4, 0.42, y - 0.42, x, 4.0], [z + 0.22, 0.03, 0.4, 0.42, y - 0.42, x, 3.0]], S, 12, 0.2)
	h.box(Vector3(x, y - 0.2, STERN + 0.06), Vector3(0.24, 0.34, 0.12), N, 0.03)
	h.box(Vector3(x, y - 0.72, z + 0.06), Vector3(0.34, 0.03, 0.44), S, 0.01)
	h.turn(Vector3(x, y - 0.9, z + 0.26), [[-0.44, 0.0, N], [-0.36, 0.07, N], [-0.05, 0.09, O], [0.02, 0.17 * big, N], [0.16, 0.17 * big, N], [0.16, 0.13 * big, ICE, Hull.GLOW], [0.1, 0.0, ICE, Hull.GLOW]], 12)
	h.lamp(Vector3(x, y + 0.16, z + 0.345 * big), Vector3(0.16, 0.03, 0.03), ICE)

# ------------------------------------------------------------------ what is built on at the dock
## levels: motor, plates, locker, harpoon. The gun itself is gun().
static func built(h: Curved, levels: Array) -> void:
	_motors(h, levels[0])
	_plates(h, levels[1])
	_lockers(h, levels[2])
	if levels[3] > 0:
		h.turn_up(BOW - Vector3(0, 0.1, 0), [[-0.02, 0.0, S], [-0.02, 0.36, S], [0.03, 0.34, S], [0.05, 0.2, N], [0.1, 0.17, N]], 16)

static func _motors(h: Curved, n: int) -> void:
	if n < 1: return
	var z := STERN + 0.28
	for x in [-0.46, 0.46]: # an air scoop on each and a pipe out of it
		h.body([[z - 0.2, 0.1, 0.09, 0.05, 1.46, x, 4.0], [z - 0.02, 0.12, 0.1, 0.05, 1.46, x, 4.0], [z + 0.24, 0.05, 0.03, 0.04, 1.4, x, 3.0]], O, 12, 0.2)
		h.box(Vector3(x, 1.48, z - 0.205), Vector3(0.15, 0.1, 0.02), Hull.BLACK, 0.0)
		var s := signf(x)
		h.pipe([Vector3(x + s * 0.18, 1.2, z - 0.05), Vector3(x + s * 0.32, 1.2, z + 0.04), Vector3(x + s * 0.34, 1.12, z + 0.3), Vector3(x + s * 0.34, 1.16, z + 0.5)], 0.045, S)
	if n < 2: return
	motor(h, 0.0, 1.28, Color("4a5568"))
	if n < 3: return
	for x in [-0.46, 0.0, 0.46]:
		var up := 0.12 if x == 0.0 else 0.0
		h.wing([[Vector3(x, 1.42 + up, z + 0.0), 0.42, 0.05], [Vector3(x, 1.8 + up, z + 0.26), 0.24, 0.03]], O, Vector3.RIGHT, Hull.BODY, 1)
		h.box(Vector3(x, 1.2 + up, z + 0.02), Vector3(0.46 + up * 1.2, 0.035, 0.4), ICE, 0.0, Hull.GLOW)

## Steel over the skin, from z0 to z1 and u0 to u1.
static func _plate(h: Curved, z0: float, z1: float, u0: float, u1: float, high: float, col: Color) -> void:
	var zs := steps(z0, z1, maxi(1, ceili((z1 - z0) / 0.35)))
	var us := steps(u0, u1, 3)
	sheet(h, func(z, u): return skin(z, u, high), zs, us, col, Vector3(1, 0, 0))
	for u in [u0, u1]: sheet(h, func(z, k): return skin(z, u, high * k), zs, [0.0, 1.0], col.darkened(0.2), Vector3(0, 1 if u == u1 else -1, 0))
	for z in [z0, z1]:
		for i in 3:
			var o := Vector3(0, 0, 1 if z == z1 else -1)
			h.quad([skin(z, us[i]), skin(z, us[i + 1]), skin(z, us[i + 1], high), skin(z, us[i], high)], [o, o, o, o], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], col.darkened(0.2))
	for z in [z0 + 0.09, z1 - 0.09]: for u in [u0 + 0.1, u1 - 0.1]: h.box(skin(z, u, high), Vector3(0.05, 0.05, 0.05), N, 0.015) # bolts

static func _plates(h: Curved, n: int) -> void:
	if n < 1: return
	h.pair(func() -> void:
		_plate(h, -3.6, -2.55, 1.16, 1.58, 0.05, S)
		_plate(h, -2.45, -1.5, 1.16, 1.58, 0.05, S)
		if n < 2: return
		for i in 3: _plate(h, -1.4 + i * 1.32, -0.18 + i * 1.32, 1.16, 1.6, 0.06, S.lightened(0.08) if i % 2 else S)
		h.pipe(steps(-3.3, 3.1, 10).map(func(z): return skin(z, 1.86, 0.085)), 0.045, O)
		if n < 3: return
		for i in 5: h.box(skin(-1.0 + i * 0.95, 1.86, 0.14), Vector3(0.12, 0.2, 0.34), N, 0.04)
		_plate(h, -3.62, -1.55, 1.64, 1.96, 0.055, Color("4a5568")))
	if n > 2: # a ram at the stem
		h.wing([[Vector3(0, 0.42, -3.72), 0.75, 0.16], [Vector3(0, 0.95, -4.16), 0.85, 0.2], [Vector3(0, 1.4, -4.04), 0.45, 0.14]], S, Vector3.RIGHT)

static func _lockers(h: Curved, n: int) -> void:
	if n < 1: return
	h.pair(func() -> void: # boxes along the sides, beside the wheel
		soft(h, Vector3(0.84, 0.74, 0.35), Vector3(0.4, 0.42, 1.5), Color("4f7f8c"))
		for z in [-0.1, 0.8]: h.box(Vector3(0.84, 0.74, z), Vector3(0.43, 0.45, 0.07), O, 0.015))
	if n < 2: return
	soft(h, Vector3(0, 2.68, 2.42), Vector3(1.5, 0.36, 0.72), G) # on the arch
	for x in [-0.45, 0.45]: h.box(Vector3(x, 2.68, 2.42), Vector3(0.09, 0.39, 0.75), O, 0.015)
	if n < 3: return
	h.pair(func() -> void: # barrels outside at the stern
		for z in [1.35, 2.15]:
			h.turn(Vector3(1.62, 1.12, z), [[-0.36, 0.0, G], [-0.36, 0.2, G], [-0.3, 0.24, O], [-0.22, 0.24, W], [0.22, 0.24, O], [0.3, 0.24, G], [0.36, 0.2, G], [0.36, 0.0, G]], 14)
			h.pipe([Vector3(1.34, 1.18, z), Vector3(1.6, 0.86, z), Vector3(1.88, 1.05, z)], 0.03, S))

static var _guns := {}
## The harpoon gun, pointing ahead, with its turning point at 0, 0, 0.
static func gun(n: int) -> ArrayMesh:
	if _guns.has(n): return _guns[n]
	var h := Curved.new()
	h.box(Vector3(0, 0.08, 0), Vector3(0.16, 0.2, 0.2), N, 0.03)
	h.pair(func() -> void: h.box(Vector3(0.1, 0.18, -0.02), Vector3(0.04, 0.2, 0.2), S, 0.01))
	var many := [0.0] if n < 3 else [-0.075, 0.075]
	for x in many:
		h.turn(Vector3(x, 0.24, 0), [[0.36, 0.0, N], [0.34, 0.07, N], [0.1, 0.075, O], [0.02, 0.075, S], [-0.5, 0.06, S], [-0.52, 0.075, N], [-0.62, 0.075, N], [-0.62, 0.045, N]], 12)
		h.turn(Vector3(x, 0.24, -0.62), [[-0.52, 0.0, W], [-0.4, 0.045, W], [-0.38, 0.02, S], [0.1, 0.02, S]], 8)
		for s in [-1.0, 1.0]: h.slab(Vector3(x, 0.24, -1.04), Vector3(x, 0.24, -0.98), 0.012, Vector3(x + s * 0.085, 0.24, -0.9), Vector3(x + s * 0.07, 0.24, -0.86), 0.006, W)
	h.pipe([Vector3(-0.13, 0.2, 0.36), Vector3(0.13, 0.2, 0.36)], 0.028, N) # handles
	h.pair(func() -> void: h.pipe([Vector3(0.13, 0.2, 0.36), Vector3(0.15, 0.32, 0.42)], 0.028, O))
	if n > 1: # a drum with the line
		h.t = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0.02, -0.26))
		h.turn(Vector3.ZERO, [[-0.12, 0.0, S], [-0.12, 0.12, S], [-0.09, 0.12, WOOD.lightened(0.2)], [-0.09, 0.09, WOOD.lightened(0.2)], [0.09, 0.09, S], [0.09, 0.12, S], [0.12, 0.12, S], [0.12, 0.0, S]], 14)
		h.t = Transform3D()
	if n > 2: h.lamp(Vector3(0, 0.33, -0.2), Vector3(0.05, 0.03, 0.4), ICE)
	_guns[n] = h.mesh()
	return _guns[n]

## Where each part is, for the signs at the dock.
static func spot(what: String) -> Vector3:
	match what:
		"motor": return Vector3(0.46, 1.3, STERN + 0.4)
		"plates": return Vector3(-1.2, 0.9, -1.9)
		"locker": return Vector3(0.9, 0.95, 0.4)
		"harpoon": return BOW + Vector3(0, 0.3, 0)
		"paint": return Vector3(-1.36, 1.0, 1.2)
		"hull": return Vector3(-1.3, 0.8, 0.0)
	return Vector3(0, 1.9, 0)
