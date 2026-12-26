class_name Ferry
## The flight of a called ship: straight up, a turn in the air, a fast flight, then straight down.
## The server works out one plan and sends it; server and games then read the same plan at the same moment, so
## the ship moves smoothly for everyone without a stream of positions.
##
## Why it can't hit anything: blocks only exist below height 256. The way is checked block by block for the ship's
## full width near both ends; wherever the ground isn't loaded the ship stays above 262. Plans are made again if
## a block appears in the way (see ShipServer).

const STEP := 4.0
const TOP := 262.0 ## above every possible block
const NEAR := 160.0 ## how far from each end the ground is checked
const SHOWN := 1800.0 ## longer trips skip the middle, which nobody can see
const SLOPE := 0.75
const SPEED := 190.0
const ACC := 38.0
const ROOM := 5.0

## from and to are [x, y, z] of the feet. air: starts in flight. sky: comes down from orbit, from is only a direction.
static func make(w: GlobeWorld, pl: Dictionary, id: String, item: String, from: Array, yaw: float, to: Array, now: float, air := false, sky := false) -> Dictionary:
	var d := Vector2(Space.wrap_dx(pl, to[0] - from[0]), to[2] - from[2])
	var full := d.length()
	var dir := d / full if full > 0.5 else Vector2(-sin(yaw), -cos(yaw))
	var way := 1300.0 if sky else minf(full, SHOWN)
	var r := Ships.radius(item)
	var n := maxi(2, int(ceil(way / STEP)) + 1)
	var gap := way / (n - 1)
	var h := PackedFloat32Array()
	h.resize(n)
	for i in n: h[i] = TOP
	var p := {"id": id, "b": pl.index, "item": item, "t0": now, "from": from.duplicate(), "to": to.duplicate(), "dir": dir, "way": way, "gap": gap,
		"yaw0": yaw, "yaw": atan2(-dir.x, -dir.y), "air": air, "sky": sky, "hold": 0.0, "h": h}
	# highest block under each stretch, over the whole width of the ship
	var top := PackedFloat32Array()
	top.resize(n)
	for i in n: top[i] = -1.0
	for e in ([1] if sky else [0, 1]): # every column under the first and the last stretch
		var at: Array = [from, to][e]
		var s0 := -r - 1.0 if e == 0 else way - NEAR
		var s1 := NEAR if e == 0 else way + r + 1.0
		var back := 0.0 if e == 0 else way
		var side := Vector2(-dir.y, dir.x) * (r + 0.8)
		var a0 := dir * (s0 - back)
		var a1 := dir * (s1 - back)
		var ex := int(floor(at[0]))
		var ez := int(floor(at[2]))
		for z in range(int(floor(minf(a0.y, a1.y) - absf(side.y))) - 1, int(ceil(maxf(a0.y, a1.y) + absf(side.y))) + 2):
			for x in range(int(floor(minf(a0.x, a1.x) - absf(side.x))) - 1, int(ceil(maxf(a0.x, a1.x) + absf(side.x))) + 2):
				var q := Vector2(ex + x + 0.5 - at[0], ez + z + 0.5 - at[2])
				if absf(q.cross(dir)) > r + 0.8: continue
				var s := q.dot(dir) + back
				if s < s0 or s > s1: continue
				var f := Ships.floor_at(w, pl, ex + x, clampi(ez + z, 0, pl.depth - 1))
				if f < 0: f = TOP
				for k in range(clampi(int(floor((s - r - 1.0) / gap)), 0, n - 1), clampi(int(ceil((s + r + 1.0) / gap)), 0, n - 1) + 1): top[k] = maxf(top[k], f)
	for i in n:
		var d0 := i * gap
		if (d0 <= NEAR - r - 2 and not sky) or d0 >= way - NEAR + r + 2: h[i] = minf(TOP, top[i] + ROOM)
	h[0] = maxf(h[0], from[1] + (0.0 if air else 14.0)) if not sky else TOP
	h[n - 1] = maxf(h[n - 1], to[1] + 14.0)
	# ease the climb, never below what was just measured
	for i in range(1, n): h[i] = maxf(h[i], h[i - 1] - SLOPE * gap)
	for i in range(n - 2, -1, -1): h[i] = maxf(h[i], h[i + 1] - SLOPE * gap)
	for pass_ in 2: h = _soften(h, clampi(int(24.0 / gap), 1, 6))
	p.h = h
	# how long each part takes
	var up := h[0] - float(from[1])
	var down := h[n - 1] - float(to[1])
	var turn := absf(wrapf(p.yaw - yaw, -PI, PI))
	var peak := minf(SPEED, sqrt(way * ACC))
	p.peak = peak
	p.go = [0.0 if air or sky else 1.2, 0.0 if sky else (1.8 + up / (7.0 + up * 0.06) if up > 0.5 else 0.0), 0.0 if sky else (0.7 + turn / 1.5 if turn > 0.05 else 0.2),
		way / SPEED + SPEED / ACC * 0.5 if sky else peak / ACC * 2.0 + (way - peak * peak / ACC) / peak, 0.6, 2.0 + down / (6.0 + down * 0.06), 0.8]
	var t := 0.0
	for q in p.go: t += q
	p.time = t
	return p

static func _soften(h: PackedFloat32Array, k: int) -> PackedFloat32Array: # widen the peaks, then average over the same width: never lower than before
	var n := h.size()
	var a := h.duplicate()
	var b := h.duplicate()
	for i in n:
		for j in range(maxi(0, i - k), mini(n, i + k + 1)): a[i] = maxf(a[i], h[j])
	for i in n:
		var s := 0.0
		for j in range(-k, k + 1): s += a[clampi(i + j, 0, n - 1)]
		b[i] = s / (k * 2 + 1)
	return b

## Ground position (x, z) at a distance along the shown way.
static func spot(p: Dictionary, s: float) -> Vector2:
	if p.sky or s > p.way * 0.5: return Vector2(p.to[0], p.to[2]) - (p.dir as Vector2) * (p.way - s)
	return Vector2(p.from[0], p.from[2]) + (p.dir as Vector2) * s

static func height(p: Dictionary, s: float) -> float:
	var h: PackedFloat32Array = p.h
	var k := clampf(s / p.gap, 0, h.size() - 1.001)
	var y := lerpf(h[int(k)], h[int(k) + 1], k - int(k))
	return y + 460.0 * pow(1.0 - s / p.way, 2.0) if p.sky else y

static func ease_(u: float) -> float: return smoothstep(0.0, 1.0, u)

## Everything about the ship at one moment: pos, q, push, boost, up, gear, hot, part (which leg), done.
static func at(p: Dictionary, now: float) -> Dictionary:
	var t: float = now - p.t0
	var go: Array = p.go
	var o := {"part": 0, "push": 0.0, "boost": 0.0, "up": 0.0, "gear": 0.0 if p.air or p.sky else 1.0, "done": false, "speed": 0.0}
	var y: float = p.from[1]
	var yaw: float = p.yaw0
	var s := 0.0
	var pitch := 0.0
	var roll := 0.0
	if p.sky: yaw = p.yaw
	for i in 7:
		o.part = i
		if i == 5: t = maxf(0.0, t - p.hold)
		var len_: float = go[i]
		var u := clampf(t / len_, 0, 1) if len_ > 0 else 1.0
		match i:
			0: o.up = u * 0.7 if len_ > 0 else 1.0
			1:
				y = lerpf(p.from[1], height(p, 0), ease_(u))
				o.up = 1.0
				if not p.air: o.gear = 1.0 - smoothstep(0.3, 0.8, u)
				pitch = 0.035 * sin(u * PI)
			2:
				var turn := wrapf(p.yaw - p.yaw0, -PI, PI)
				yaw = p.yaw0 + turn * ease_(u)
				roll = clampf(turn, -1, 1) * 0.3 * sin(u * PI)
				o.up = 1.0
				o.push = 0.25 * u
			3:
				var tt := clampf(t, 0, len_)
				var v := 0.0
				var acc := 0.0
				if p.sky:
					var brake := SPEED / ACC
					var left := len_ - tt
					v = SPEED if left > brake else left * ACC
					s = p.way - (left * left * ACC * 0.5 if left < brake else SPEED * SPEED / ACC * 0.5 + (left - brake) * SPEED)
					acc = 0.0 if left > brake else -1.0
				else:
					var ramp: float = p.peak / ACC
					if tt < ramp:
						v = tt * ACC
						s = v * tt * 0.5
						acc = 1.0
					elif tt > len_ - ramp:
						v = (len_ - tt) * ACC
						s = p.way - v * (len_ - tt) * 0.5
						acc = -1.0
					else:
						v = p.peak
						s = p.peak * ramp * 0.5 + (tt - ramp) * p.peak
				s = clampf(s, 0, p.way)
				o.speed = v
				y = height(p, s)
				var fast := smoothstep(4.0, 50.0, v)
				pitch = clampf(atan2(height(p, minf(p.way, s + 6.0)) - height(p, maxf(0.0, s - 6.0)), 12.0), -0.7, 0.7) * fast
				if acc < 0: pitch += 0.16 * smoothstep(0.0, 1.0, minf(v, 60.0) / 60.0) * (1.0 - smoothstep(60.0, SPEED, v))
				o.push = (1.0 if acc > 0 else (0.75 if acc == 0 else 0.12)) * maxf(0.35, fast)
				o.boost = smoothstep(60.0, SPEED, v) if acc >= 0 else 0.0
				o.up = 1.0 - fast
				o.gear = 0.0
				if len_ - tt < 2.2: o.gear = smoothstep(2.2, 0.6, len_ - tt)
			4:
				s = p.way
				yaw = p.yaw
				y = height(p, s)
				o.up = 1.0
				o.gear = 1.0
			5:
				s = p.way
				var e := 1.0 - pow(1.0 - u, 1.7) # quick at first, soft at the ground
				y = lerpf(height(p, s), p.to[1], lerpf(ease_(u), e, u))
				o.up = 1.0 - 0.35 * u
			6: o.up = 0.65 * (1.0 - u)
		if i >= 3: yaw = p.yaw
		if t < len_: break
		t -= len_
		if i == 6: o.done = true
	var g := spot(p, s) if s > 0 or p.sky else Vector2(p.from[0], p.from[2])
	o.pos = [g.x, y, g.y]
	if p.item != "" and o.up > 0.3 and o.part in [1, 2, 4, 5]: # a hovering ship is never quite still
		roll += sin(now * 1.7) * 0.012
		pitch += sin(now * 1.3) * 0.01
	o.yaw = yaw
	o.q = Quaternion(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll))
	return o

## Would a block here be in the way of the rest of the trip?
static func blocks_way(p: Dictionary, pl: Dictionary, now: float, x: int, y: int, z: int) -> bool:
	var r := Ships.radius(p.item) + 1.5
	var high: float = Ships.spec(p.item).high + 2.0
	var o := at(p, now)
	if o.done: return false
	for e in [p.from, p.to]: # the two shafts
		if e == p.from and (p.sky or o.part > 2): continue
		if Vector2(Space.wrap_dx(pl, x + 0.5 - e[0]), z + 0.5 - e[2]).length() < r and y >= e[1] - 0.5 and y < height(p, 0.0 if e == p.from else p.way) + high: return true
	if y > TOP or o.part > 4: return false
	var d: Vector2 = p.dir
	for e in ([p.to] if p.sky else [p.from, p.to]):
		var q := Vector2(Space.wrap_dx(pl, x + 0.5 - e[0]), z + 0.5 - e[2])
		var s: float = q.dot(d) + (p.way if e == p.to else 0.0)
		if absf(q.cross(d)) < r and s > -r and s < p.way + r:
			var low := INF
			var top := 0.0
			for k in [-r, 0.0, r]:
				var g := height(p, clampf(s + k, 0, p.way))
				low = minf(low, g)
				top = maxf(top, g)
			if y > low - 2.0 and y < top + high: return true
	return false
