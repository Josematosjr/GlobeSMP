class_name Ferry
## The flight of a called ship: it lifts off along its nose, sweeps round in one long banked curve, comes in fast and
## high, circles down around whoever called it, lifts its nose and settles on its feet. One movement from start to end.
## The server works out one plan and sends it; server and games then read the same plan at the same moment, so
## the ship moves smoothly for everyone without a stream of positions.
##
## Why it can't hit anything: blocks only exist below height 256. All land within the ship's full width of the way is
## measured, and the way stays above it; wherever the ground isn't loaded it stays above 262. Only the last blocks go
## straight down, over ground that was checked. Plans are made again if a block appears in the way (see ShipServer).

const TOP := 262.0 ## above every possible block
const ROOM := 6.0
const STEP := 2.0 ## blocks between the points the way is planned with
const DT := 0.1 ## seconds between the points that are sent
const LOAD := 128.0 ## how far around the landing place the land should be loaded, so it can come down in a wide curve
const LANE := 340.0 ## and along the way it comes, so it can come in low
const LOAD_FROM := 80.0 ## and around where it starts
const JOIN := 900.0 ## longer trips skip the middle, which nobody can see
const SPEED := 230.0
const ACC := 60.0
const SIDE := 130.0 ## how hard it may turn
const UP := 1.7 ## steepest climb and descent
const DOWN := 0.95
const WAIT := 7.0 ## where it hovers a moment, blocks above the ground
const SPOOL := 0.5 ## engines start, and stop

## from and to are [x, y, z] of the feet. air: starts in flight, with `v` blocks a second. sky: comes down from orbit,
## from is only a direction. see: [x, z] of who is watching, it circles around them. faces: ways it should face at the end.
static func make(w: GlobeWorld, pl: Dictionary, id: String, item: String, from: Array, yaw: float, to: Array, now: float, air := false, sky := false, v := 0.0, see := [], faces := []) -> Dictionary:
	var r := Ships.radius(item)
	var a := Vector2(Space.wrap_dx(pl, from[0] - to[0]), from[2] - to[2]) # everything is measured from the landing place
	var far := a.length()
	var eye := Vector2(Space.wrap_dx(pl, see[0] - to[0]), see[1] - to[2]) if see.size() == 2 else Vector2.ZERO
	var p := {"id": id, "b": pl.index, "item": item, "t0": now, "from": from.duplicate(), "to": to.duplicate(), "air": air, "sky": sky, "hold": 0.0}
	var tops := {}
	var legs := []
	if sky or far > JOIN:
		var dir := (-a / far) if far > 1 else Vector2(0, -1)
		if not sky: # away, until it is out of sight
			var out := _curve(a, _angle(yaw), 60.0, a + dir * 260.0, dir.angle(), 0.0, 0, 0)
			if out.is_empty(): out = _line(a, a + dir * 260.0)
			legs.append(_rise(w, pl, to, out, from[1], air, INF, r, tops))
		var gate := -dir * 820.0
		var way := _approach(w, pl, to, gate, dir.angle(), 0.0, eye, faces, 262.0 - to[1])
		legs.append(_rise(w, pl, to, way, 640.0 if sky else 300.0, true, to[1], r, tops))
	elif far < 6.0: legs.append(_rise(w, pl, to, _line(a, Vector2.ZERO), from[1], true, to[1], r, tops))
	else: legs.append(_rise(w, pl, to, _approach(w, pl, to, a, _angle(yaw), clampf(far * 0.3, 8.0, 60.0), eye, faces, maxf(from[1], TOP if far > 260 else 0.0) - to[1]), from[1], air, to[1], r, tops))
	# when it is where
	var pos := PackedVector3Array()
	p.cut = 0 # the first point after the part that is skipped
	for i in legs.size():
		if i > 0: p.cut = pos.size()
		var first: bool = i == 0 and not sky
		pos.append_array(_timed(legs[i], v if first else SPEED, i == legs.size() - 1, first and not air))
	p.pos = pos
	_turns(p, yaw)
	p.wait = 0
	for i in range(pos.size() - 1, -1, -1):
		p.wait = i
		if pos[i].y > WAIT: break
	p.spool = 0.0 if air or sky else SPOOL
	p.time = p.spool + (pos.size() - 1) * DT + SPOOL
	return p

## A short flight along given points [Vector3 in the world], the last one where it lands: into the station's hangar and out
## again. v: speed at the start, 0 to lift off from where it stands facing yaw.
static func along(pl: Dictionary, id: String, item: String, pts: Array, now: float, v := 0.0, yaw := 0.0) -> Dictionary:
	var to: Vector3 = pts[-1]
	var line := PackedVector3Array()
	for q: Vector3 in pts: line.append(q - to)
	var way := _timed(_round(_round(_even(line), 3), 3), v, true, v <= 0.0, 14.0, 7.0) # calmly, there are people
	var p := {"id": id, "b": pl.index, "item": item, "t0": now, "from": [pts[0].x, pts[0].y, pts[0].z], "to": [to.x, to.y, to.z], "air": v > 0.0, "sky": false, "hold": 0.0, "cut": 0, "pos": way}
	if v > 0.0: yaw = atan2(-(pts[1].x - pts[0].x), -(pts[1].z - pts[0].z))
	_turns(p, yaw)
	p.wait = 0
	for i in range(way.size() - 1, -1, -1):
		p.wait = i
		if way[i].y > WAIT: break
	p.spool = SPOOL if v <= 0.0 else 0.0
	p.time = p.spool + (way.size() - 1) * DT + SPOOL
	return p

# ------------------------------------------------------------------ the curve on the map
## Turning angle on the map of a yaw: 0 is east, a quarter turn is south.
static func _angle(yaw: float) -> float: return atan2(-cos(yaw), -sin(yaw))
static func _dir(a: float) -> Vector2: return Vector2(cos(a), sin(a))

static func _line(a: Vector2, b: Vector2) -> Dictionary: return {"a": a, "b": b, "len": a.distance_to(b)}

## A turn, a straight stretch and another turn. s0, s1: which way each turns, 0 for whichever is shorter. {} if they don't fit.
static func _curve(a: Vector2, a0: float, r0: float, b: Vector2, a1: float, r1: float, s0: int, s1: int) -> Dictionary:
	var best := {}
	for x: int in ([-1, 1] if s0 == 0 else [s0]):
		for y: int in ([-1, 1] if s1 == 0 else [s1]):
			var c0 := a + _dir(a0).orthogonal() * -x * r0
			var c1 := b + _dir(a1).orthogonal() * -y * r1
			var d := c1 - c0
			var k: float = y * r1 - x * r0
			if absf(k) >= d.length(): continue
			var mid := d.angle() - asin(k / d.length())
			var t0 := _sweep((mid - a0) * x) if r0 > 0 else 0.0 # no turn at an end that can face anywhere
			var t1 := _sweep((a1 - mid) * y) if r1 > 0 else 0.0
			var p0 := c0 - _dir(mid).orthogonal() * -x * r0
			var p1 := c1 - _dir(mid).orthogonal() * -y * r1
			var l := t0 * r0 + p0.distance_to(p1) + t1 * r1
			if best.is_empty() or l < best.len: best = {"a": a, "b": b, "len": l, "a0": a0, "r0": r0, "s0": x, "t0": t0, "p0": p0, "p1": p1, "mid": mid, "r1": r1, "s1": y, "t1": t1}
	return best

static func _sweep(a: float) -> float:
	a = fposmod(a, TAU)
	return 0.0 if a > TAU - 0.02 else a

static func _on(c: Dictionary, s: float) -> Vector2:
	if not c.has("mid"): return c.a.lerp(c.b, s / maxf(c.len, 0.001))
	var l0: float = c.t0 * c.r0
	if s < l0: return _arc(c.a, c.a0, c.r0, c.s0, s)
	s -= l0
	var l1: float = c.p0.distance_to(c.p1)
	if s < l1: return c.p0 + _dir(c.mid) * s
	s -= l1
	return _arc(c.p1, c.mid, c.r1, c.s1, minf(s, c.t1 * c.r1)) if c.r1 > 0 else c.b

static func _arc(from: Vector2, a: float, r: float, side: int, s: float) -> Vector2:
	var c := from + _dir(a).orthogonal() * -side * r
	return c - _dir(a + side * s / r).orthogonal() * -side * r

## The best of many ways in: a wide turn around the one who watches, over low ground, long enough to come down gently.
static func _approach(w: GlobeWorld, pl: Dictionary, to: Array, a: Vector2, a0: float, r0: float, eye: Vector2, faces: Array, drop: float) -> Dictionary:
	var all := []
	var ends := faces.map(func(y): return _angle(y)) if not faces.is_empty() else range(16).map(func(i): return TAU * i / 16.0)
	var wide := clampf(a.length() * 0.3, 8.0, 62.0)
	for a1: float in ends:
		for r1: float in [wide, wide * 0.7, wide * 0.45]:
			for s0 in [-1, 1]:
				for s1 in [-1, 1]:
					var c := _curve(a, a0, r0, Vector2.ZERO, a1, r1, s0, s1)
					if c.is_empty(): continue
					var turns: float = c.t0 + c.t1
					c.cost = c.len * 0.5 + maxf(0.0, turns - 4.4) * 120.0 + maxf(0.0, 1.3 - c.t1) * 60.0 + (wide - r1) * 0.8
					c.cost += maxf(0.0, drop / DOWN - c.len) * 1.5
					if eye != Vector2.ZERO: c.cost += (eye - _dir(a1).orthogonal() * -s1 * r1).length() * 0.6 # they stand inside the turn
					all.append(c)
	all.sort_custom(func(x, y): return x.cost < y.cost)
	var best := {}
	for i in mini(20, all.size()):
		var c: Dictionary = all[i]
		var need := WAIT
		var s: float = maxf(0.0, c.len - 300.0)
		while s < c.len - 4.0:
			var at := _on(c, s)
			var f := Ships.floor_at(w, pl, int(floor(to[0] + at.x)), clampi(int(floor(to[2] + at.y)), 0, pl.depth - 1))
			need = maxf(need, (f if f >= 0 else TOP) + ROOM - to[1] - (c.len - s) * DOWN)
			s += 7.0
		c.cost += (need - WAIT) * 3.0
		if best.is_empty() or c.cost < best.cost: best = c
	return best if not best.is_empty() else _line(a, Vector2.ZERO)

# ------------------------------------------------------------------ how high
## Highest thing in a square of 4 by 4 columns.
static func _cell(w: GlobeWorld, pl: Dictionary, to: Array, x: int, z: int, tops: Dictionary) -> float:
	var k := Vector2i(x, z)
	if tops.has(k): return tops[k]
	var top := -1.0
	var ox := int(floor(to[0])) + x * 4
	var oz := int(floor(to[2])) + z * 4
	for i in 16:
		var f := Ships.floor_at(w, pl, ox + (i & 3), clampi(oz + (i >> 2), 0, pl.depth - 1))
		top = maxf(top, f if f >= 0 else TOP)
	tops[k] = top
	return top

## The way as points in space, from the landing place. y0: where it starts. end: height of the ground at the end, INF: none.
static func _rise(w: GlobeWorld, pl: Dictionary, to: Array, c: Dictionary, y0: float, air: bool, end: float, r: float, tops: Dictionary) -> PackedVector3Array:
	var n := maxi(2, int(ceil(c.len / STEP)) + 1)
	var gap: float = c.len / (n - 1)
	var flat := PackedVector2Array()
	var least := PackedFloat32Array() # never below this
	var h := PackedFloat32Array()
	var reach := r + 1.6
	var a := _on(c, 0.0)
	var b := _on(c, c.len)
	var fx: float = to[0] - floorf(to[0])
	var fz: float = to[2] - floorf(to[2])
	for i in n:
		var at := _on(c, i * gap)
		flat.append(at)
		var top := -1.0
		var x0 := int(floor((at.x + fx - reach) / 4.0))
		var x1 := int(floor((at.x + fx + reach) / 4.0))
		var z0 := int(floor((at.y + fz - reach) / 4.0))
		var z1 := int(floor((at.y + fz + reach) / 4.0))
		for z in range(z0, z1 + 1): for x in range(x0, x1 + 1): top = maxf(top, _cell(w, pl, to, x, z, tops))
		top = minf(TOP, top + ROOM)
		if end != INF and at.distance_to(b) < 0.7: top = minf(top, end + WAIT) # straight down from here
		if not air and at.distance_to(a) < 0.7: top = minf(top, y0 + 5.0)
		least.append(top)
	for i in n:
		var u := i * gap
		var want := maxf(least[i], y0 + (0.0 if air else 5.0 + u * 0.35) if i * 2 < n or end == INF else 0.0)
		if end != INF: # a glide that is flat where it is fast and at the very end
			var left: float = c.len - u
			var glide := end + WAIT + minf(left * 0.3, 36.0) + maxf(0.0, left - 380.0) * 0.5 # low over the heads, then around
			if i * 2 >= n: want = glide
		h.append(maxf(want, least[i]))
	h[0] = maxf(h[0], y0 + (0.0 if air else 5.0))
	for i in range(1, n): h[i] = maxf(h[i], h[i - 1] - DOWN * gap)
	for i in range(n - 2, -1, -1): h[i] = maxf(h[i], h[i + 1] - UP * gap)
	h = _soften(h, 10)
	var out := PackedVector3Array()
	var y := y0
	while y < h[0] - 0.5: # straight up
		out.append(Vector3(flat[0].x, y - to[1], flat[0].y))
		y += STEP
	for i in n: out.append(Vector3(flat[i].x, maxf(h[i], least[i]) - to[1], flat[i].y))
	if end != INF:
		y = h[n - 1] - STEP
		while y > end + 0.5:
			out.append(Vector3(b.x, y - to[1], b.y))
			y -= STEP
		out.append(Vector3(b.x, end - to[1], b.y))
	return _round(_round(_even(out), 3), 3)

static func _soften(h: PackedFloat32Array, most: int) -> PackedFloat32Array: # widen the peaks, then average over the same width
	var n := h.size()
	var a := h.duplicate()
	var b := h.duplicate()
	for i in n:
		var k := mini(most, mini(i, n - 1 - i))
		for j in range(i - k, i + k + 1): if h[j] > a[i]: a[i] = h[j]
	for i in n:
		var k := mini(most, mini(i, n - 1 - i))
		var s := 0.0
		for j in range(i - k, i + k + 1): s += a[j]
		b[i] = s / (k * 2 + 1)
	return b

## The same line with points the same distance apart.
static func _even(l: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array([l[0]])
	var over := 0.0
	for i in range(1, l.size()):
		var d := l[i].distance_to(l[i - 1])
		var s := STEP - over
		while s < d:
			out.append(l[i - 1].lerp(l[i], s / d))
			s += STEP
		over = d - (s - STEP)
	if out[-1].distance_to(l[-1]) < STEP * 0.5 and out.size() > 1: out[-1] = l[-1]
	else: out.append(l[-1])
	return out

static func _round(l: PackedVector3Array, most: int) -> PackedVector3Array:
	var n := l.size()
	var out := l.duplicate()
	for i in n:
		var k := mini(most, mini(i, n - 1 - i))
		var s := Vector3.ZERO
		for j in range(i - k, i + k + 1): s += l[j]
		out[i] = s / (k * 2 + 1)
	return out

# ------------------------------------------------------------------ how fast
## Points DT seconds apart: as fast as the turns allow, soft at the ground.
static func _timed(l: PackedVector3Array, v0: float, lands: bool, lifts: bool, top := SPEED, acc := ACC) -> PackedVector3Array:
	var n := l.size()
	if n < 2: l.append(l[0]); n = 2
	var s := PackedFloat32Array([0.0])
	for i in range(1, n): s.append(s[i - 1] + maxf(0.001, l[i].distance_to(l[i - 1])))
	var all := s[n - 1]
	var v := PackedFloat32Array()
	for i in n:
		var most := top
		var k := mini(4, mini(i, n - 1 - i))
		if k > 0:
			var bend := (l[i] - l[i - k]).angle_to(l[i + k] - l[i])
			if bend > 0.002:
				var wide := (s[i + k] - s[i - k]) * 0.5 / bend
				most = minf(most, minf(sqrt(SIDE * wide), 2.2 * wide))
			if absf(l[i + k].y - l[i - k].y) > (s[i + k] - s[i - k]) * 0.95: most = minf(most, 42.0) # straight up or down
		if lifts: most = minf(most, 2.4 + s[i] * 2.2)
		if lands:
			var left := all - s[i]
			most = minf(most, 1.4 + left * 1.25)
			most = minf(most, 4.0 + absf(left - WAIT) * 1.6)
		v.append(most)
	if not lifts: v[0] = minf(v[0], maxf(v0, 2.0))
	for i in range(1, n): v[i] = minf(v[i], sqrt(v[i - 1] * v[i - 1] + 2.0 * acc * (s[i] - s[i - 1])))
	for i in range(n - 2, -1, -1): v[i] = minf(v[i], sqrt(v[i + 1] * v[i + 1] + 2.0 * acc * (s[i + 1] - s[i])))
	var out := PackedVector3Array()
	var t := 0.0
	var next := 0.0
	for i in range(1, n):
		var len_ := (s[i] - s[i - 1]) * 2.0 / (v[i] + v[i - 1])
		while next < t + len_:
			var u := (next - t) / len_ # evenly faster or slower between two points
			var way := (v[i - 1] * u + (v[i] - v[i - 1]) * u * u * 0.5) * len_
			out.append(l[i - 1].lerp(l[i], clampf(way / (s[i] - s[i - 1]), 0.0, 1.0)))
			next += DT
		t += len_
	out.append(l[n - 1])
	return out

## Which way it faces: along its way, leaning into turns, nose down when it dives and up when it brakes.
static func _turns(p: Dictionary, yaw0: float) -> void:
	var l: PackedVector3Array = p.pos
	var n := l.size()
	var yaw := PackedFloat32Array()
	var pitch := PackedFloat32Array()
	var roll := PackedFloat32Array()
	yaw.resize(n); pitch.resize(n); roll.resize(n)
	var cut: int = p.cut
	for e in ([[0, n]] if cut == 0 else [[0, cut], [cut, n]]):
		var last := INF
		for i in range(e[0], e[1]): # hovering: keep the last direction
			var d := (l[mini(e[1] - 1, i + 1)] - l[maxi(e[0], i - 1)]) / DT * 0.5
			var flat := Vector2(d.x, d.z).length()
			if flat > 2.5:
				var y := atan2(-d.x, -d.z)
				if last == INF:
					for j in range(e[0], i): yaw[j] = y
					last = y
				last += wrapf(y - last, -PI, PI) * smoothstep(2.0, 9.0, flat)
			yaw[i] = last if last != INF else yaw0
			pitch[i] = clampf(atan2(d.y, maxf(flat, 1.0)), -0.62, 0.75) * smoothstep(10.0, 60.0, d.length()) * smoothstep(2.0, 20.0, flat)
			if i > e[0] and i < e[1] - 1: # braking lifts the nose
				var slow := (l[i] - l[i - 1]).length() - (l[i + 1] - l[i]).length()
				pitch[i] += clampf(slow / DT / DT / ACC, 0.0, 1.0) * 0.24 * (1.0 - smoothstep(50.0, 130.0, d.length()))
		if e[0] == 0 and not p.sky and last != INF: # from how it stood
			var off := wrapf(yaw[0] - yaw0, -PI, PI)
			for i in range(0, mini(e[1], 16)): yaw[i] -= off * (1.0 - smoothstep(0.0, 15.0, float(i)))
		var bank := PackedFloat32Array()
		bank.resize(n)
		for i in range(e[0] + 1, e[1] - 1): bank[i] = clampf(atan((yaw[i + 1] - yaw[i - 1]) / DT * 0.5 * l[i + 1].distance_to(l[i - 1]) / DT * 0.5 / 34.0), -1.15, 1.15)
		var tilt := pitch.duplicate()
		for i in range(e[0], e[1]): # nothing snaps
			var k := mini(5, mini(i - e[0], e[1] - 1 - i))
			var s := 0.0
			var u := 0.0
			for j in range(i - k, i + k + 1):
				s += bank[j]
				u += tilt[j]
			roll[i] = s / (k * 2 + 1)
			pitch[i] = u / (k * 2 + 1)
	p.yaws = yaw
	p.pitch = pitch
	p.roll = roll
	p.yaw = yaw[n - 1]

# ------------------------------------------------------------------ reading a plan
## Seconds along the way, without the time it spent waiting above somebody's head.
static func _clock(p: Dictionary, now: float) -> float:
	var t: float = now - p.t0 - p.spool
	var w: float = p.wait * DT
	return t if t < w else maxf(w, t - p.hold)

## A point of the way in the world.
static func _world(p: Dictionary, v: Vector3) -> Array: return [p.to[0] + v.x, p.to[1] + v.y, p.to[2] + v.z]

## Everything about the ship at one moment: pos, q, yaw, push, boost, up, gear, speed, done, and part: 0 starting its
## engines, 1 lifting off, 3 on its way, 4 about to go down, 5 going down, 6 on the ground.
static func at(p: Dictionary, now: float) -> Dictionary:
	var l: PackedVector3Array = p.pos
	var n := l.size()
	var t := _clock(p, now)
	var cut: int = p.cut
	var f := clampf(t / DT, 0.0, n - 1.0)
	var i := mini(int(f), n - 2)
	if i == cut - 1 and cut > 0: # over the part nobody sees
		i = cut
		f = float(cut)
	var u := f - i
	var a: int = cut if i >= cut else 0
	var b: int = n if i >= cut or cut == 0 else cut
	var m0 := (l[i + 1] - l[maxi(a, i - 1)]) * (0.5 if i > a else 1.0)
	var m1 := (l[mini(b - 1, i + 2)] - l[i]) * (0.5 if i + 2 < b else 1.0)
	var pos := l[i] * (2 * u * u * u - 3 * u * u + 1) + m0 * (u * u * u - 2 * u * u + u) + l[i + 1] * (3 * u * u - 2 * u * u * u) + m1 * (u * u * u - u * u)
	var v0 := l[i].distance_to(l[maxi(a, i - 1)]) / DT if i > a else l[i + 1].distance_to(l[i]) / DT
	var v1 := l[i + 1].distance_to(l[i]) / DT
	var speed := lerpf(v0, v1, u)
	var harder := clampf((v1 - v0) / DT / ACC, -1.0, 1.0)
	var fast := smoothstep(6.0, 55.0, speed)
	var o := {"done": now >= p.t0 + p.time + p.hold, "speed": speed, "part": 3, "boost": 0.0}
	var left := (n - 1 - f) * DT
	o.up = 1.0 - fast * 0.9
	o.push = clampf(0.45 + harder * 0.55, 0.12, 1.0) * maxf(0.2, fast)
	if harder > -0.15: o.boost = smoothstep(70.0, 190.0, speed)
	o.gear = smoothstep(3.2, 1.6, left)
	var first := cut == 0 or i < cut
	if first and not p.air and not p.sky:
		o.gear = maxf(o.gear, 1.0 - smoothstep(0.8, 2.0, f * DT))
		if t <= 0.0:
			o.part = 0
			o.up = clampf(1.0 + t / maxf(0.01, p.spool), 0.0, 1.0) * 0.9
		elif Vector2(l[0].x - pos.x, l[0].z - pos.z).length() < 3.0: o.part = 1
	if i >= p.wait - 6 and left > 0.0: o.part = 4 if i <= p.wait else 5
	if left <= 0.0:
		o.part = 6
		o.up = 0.6 * clampf(1.0 - (t - (n - 1) * DT) / SPOOL, 0.0, 1.0)
		o.push = 0.0
		o.speed = 0.0
	elif left < 1.5: o.up *= 0.75
	var pitch := lerpf(p.pitch[i], p.pitch[i + 1], u)
	var roll := lerpf(p.roll[i], p.roll[i + 1], u)
	if speed < 12.0 and o.part in [1, 4, 5]: # a hovering ship is never quite still
		var still := minf(1.0, left) * 0.012
		roll += sin(now * 1.7) * still
		pitch += sin(now * 1.3) * still
	o.pos = _world(p, pos)
	o.yaw = lerp_angle(p.yaws[i], p.yaws[i + 1], u)
	o.q = Quaternion(Basis(Vector3.UP, o.yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll))
	return o

## Would a block here be in the way of the rest of the trip?
static func blocks_way(p: Dictionary, pl: Dictionary, now: float, x: int, y: int, z: int) -> bool:
	if y > TOP + 2: return false
	var l: PackedVector3Array = p.pos
	var r := Ships.radius(p.item) + 1.5
	var high: float = Ships.spec(p.item).high + 2.0
	var at_ := Vector2(Space.wrap_dx(pl, x + 0.5 - p.to[0]), z + 0.5 - p.to[2])
	var dy: float = y - p.to[1]
	for i in range(clampi(int(_clock(p, now) / DT), 0, l.size() - 2), l.size() - 1):
		if i == p.cut - 1: continue
		var a := l[i]
		var b := l[i + 1]
		if dy > maxf(a.y, b.y) + high or dy < minf(a.y, b.y) - 1.5: continue
		if dy < -0.5 and i > p.wait: continue # the ground it stands on
		if Geometry2D.get_closest_point_to_segment(at_, Vector2(a.x, a.z), Vector2(b.x, b.z)).distance_to(at_) < r: return true
	return false
