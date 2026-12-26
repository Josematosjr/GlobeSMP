class_name Traffic
extends RefCounted
## Other people's ships that pass by. The server makes a plan near a player and sends it once; every game then works out
## where each ship is from the time, so all of them see the same. Nobody can board or hit these ships, and they are
## never saved.
##
## A plan is {id, t0, b, base, along, up, path, ships}: path holds points DT seconds apart around base. b is a world,
## where up is the y axis, or -1 for space, where up is given. along is a direction, or zero: a player who flies fast is
## joined for a moment, so the whole plan moves on in that direction as fast as they do. Only they see it.
## ships is a list of [model, livery, right, up, seconds behind, dance]; all of them fly along the same path.

const DT := 0.25
const STEP := 8.0
const SAFE := 268.0 ## above every possible block
const ROOM := 9.0
const RANGE := 3200.0 ## how far away they are still drawn
const SHIPS := {
	"ship_wren": {"half": 4.7, "long": 5.2, "loud": 1.0}, "ship_heron": {"half": 6.6, "long": 7.2, "loud": 1.3}, "ship_pelican": {"half": 7.6, "long": 9.6, "loud": 1.6},
	"npc_barge": {"half": 9.5, "long": 19.0, "loud": 2.3}, "npc_manta": {"half": 8.4, "long": 6.0, "loud": 0.9}, "npc_dart": {"half": 3.4, "long": 4.6, "loud": 0.8}}
## Who flies together. speed: blocks a second at the closest point.
const CASTS := {
	"scout": {"weight": 3.0, "speed": 165.0},
	"patrol": {"weight": 3.0, "speed": 150.0},
	"trader": {"weight": 2.5, "speed": 95.0},
	"convoy": {"weight": 2.0, "speed": 80.0},
	"chase": {"weight": 1.5, "speed": 185.0},
	"visitors": {"weight": 1.5, "speed": 140.0},
}
const LIVERIES := 7

## The ships of a cast. Dance: 0 steady, 1 rolls around its neighbour, 2 glides from side to side.
static func crew(cast: String, r: RandomNumberGenerator) -> Array:
	var c := r.randi() % LIVERIES
	match cast:
		"patrol": return [["ship_wren", c, 0.0, 0.0, 0.0, 0], ["ship_wren", c, 17.0, -2.0, 0.13, 0], ["ship_wren", c, -17.0, -2.0, 0.13, 0]]
		"trader": return [[["ship_heron", "ship_pelican"][r.randi() % 2], c, 0.0, 0.0, 0.0, 0]]
		"convoy": return [["npc_barge", c, 0.0, 0.0, 0.0, 0], ["npc_dart", c, 27.0, 3.0, 0.1, 2], ["npc_dart", c, -27.0, 3.0, 0.3, 2]]
		"chase": return [["npc_dart", c, 0.0, 0.0, 0.0, 1], ["ship_wren", (c + 3) % LIVERIES, 0.0, 0.0, 0.32, 1]]
		"visitors":
			var out := [["npc_manta", 0, 0.0, 0.0, 0.0, 2]]
			if r.randf() < 0.5: out.append_array([["npc_manta", 0, 24.0, 5.0, 0.25, 2], ["npc_manta", 0, -24.0, 5.0, 0.25, 2]])
			return out
	return [["ship_wren", c, 0.0, 0.0, 0.0, 0]]

static func pick(r: RandomNumberGenerator) -> String:
	var all := 0.0
	for k in CASTS: all += CASTS[k].weight
	var at := r.randf() * all
	for k in CASTS:
		at -= CASTS[k].weight
		if at <= 0.0: return k
	return "scout"

static func wide(ships: Array) -> float:
	var most := 0.0
	for s: Array in ships: most = maxf(most, absf(s[2]) + maxf(SHIPS[s[0]].half, SHIPS[s[0]].long) + (5.0 if s[5] == 2 else 10.0 if s[5] == 1 else 0.0))
	return most

# ------------------------------------------------------------------ making a plan
## Over the land: in on a wide curve, down over the heads, and away again. See the server part for `eye`: {pos, yaw, vel}.
## miss is filled with the columns of land that aren't loaded; the ships stay above everything there.
static func over(w: GlobeWorld, pl: Dictionary, eye: Dictionary, cast: String, r: RandomNumberGenerator, miss := {}) -> Dictionary:
	var ships := crew(cast, r)
	var half := wide(ships)
	var at: Array = eye.pos
	var high: bool = at[1] > SAFE + 60.0 # a player in the air
	if high and Vector2(eye.vel.x, eye.vel.z).length() > 40.0: return beside(pl.index, at, Vector3(eye.vel.x, 0, eye.vel.z), Vector3.UP, ships, CASTS[cast].speed, r)
	var look := Vector2(-sin(eye.yaw), -cos(eye.yaw))
	var side := look.orthogonal() * (1.0 if r.randf() < 0.5 else -1.0)
	var along := (side + look * r.randf_range(-0.55, 0.35)).normalized() # across what the player looks at
	var near := look * (half + r.randf_range(30.0, 75.0))
	var bend := r.randf_range(0.10, 0.24) * (1.0 if r.randf() < 0.6 else -1.0)
	var out := along.orthogonal()
	if out.dot(look) > 0: out = -out # bends around the player, or away
	const LONG := 1700.0
	var n := int(LONG * 2.0 / STEP) + 1
	var l := PackedVector3Array()
	var low := maxf(at[1] + r.randf_range(26.0, 48.0), 0.0)
	for i in n:
		var s := -LONG + i * STEP
		var p := near + along * s + out * bend * s * s / LONG
		var z: float = at[2] + p.y
		if z < 300.0 or z > pl.depth - 300.0: return {} # too close to a pole
		var far := smoothstep(140.0, 900.0, absf(s))
		var y: float
		if high: y = at[1] + lerpf(24.0 if cast == "convoy" else 14.0, 90.0, far)
		else:
			y = lerpf(low, SAFE + 70.0, far)
			var need := SAFE
			if absf(s) < 520.0:
				need = -INF
				for step in [0.0, STEP * 0.5]:
					var q := -half
					while q <= half:
						var c: Vector2 = p + along * step + along.orthogonal() * q
						var f := Ships.floor_at(w, pl, int(floor(at[0] + c.x)), clampi(int(floor(at[2] + c.y)), 0, pl.depth - 1))
						need = maxf(need, f + ROOM if f >= 0 else SAFE)
						if f < 0: miss[Vector2i(int(floor(at[0] + c.x)) >> 5, int(floor(at[2] + c.y)) >> 5)] = true
						q += 3.0
			y = maxf(y, need)
		l.append(Vector3(p.x, y, p.y))
	if not high: l = _smooth(l, 0.5)
	var base := [at[0], 0.0, at[2]]
	return _plan(pl.index, base, Vector3.UP, l, CASTS[cast].speed, 0.68, ships)

## In space: across the bow of a player who drifts, or up from behind and past one who flies.
static func space(eye: Dictionary, cast: String, r: RandomNumberGenerator) -> Dictionary:
	var ships := crew(cast, r)
	var half := wide(ships)
	var v: Vector3 = eye.vel
	var up: Vector3 = eye.get("up", Vector3.UP)
	var plan := {}
	if v.length() > 40.0: plan = beside(-1, eye.pos, v, up, ships, CASTS[cast].speed, r)
	else:
		v = Vector3.ZERO
		var ahead: Vector3 = eye.look
		var right := ahead.cross(up).normalized()
		var l := PackedVector3Array()
		var sign_ := 1.0 if r.randf() < 0.5 else -1.0
		var lift := r.randf_range(16.0, 40.0)
		var bend := r.randf_range(0.12, 0.3)
		var tilt := r.randf_range(-0.12, 0.12)
		for i in 501:
			var s := -2000.0 + i * STEP
			l.append(ahead * (half + 55.0 + bend * s * s / 2000.0) + right * sign_ * s + up * (lift + s * tilt))
		plan = _plan(-1, eye.pos.duplicate(), up, l, CASTS[cast].speed * 1.35, 0.62, ships)
	for i in range(0, plan.path.size(), 4): # never through a world or the station
		var at_ := []
		for k in 3: at_.append(plan.base[k] + v[k] * i * DT + plan.path[i][k])
		for q in Data.planets: if Space.altitude(q, at_) < (260.0 if q.kind == "station" else 300.0 if q.kind == "belt" else Space.TOP - Space.SEA - 300.0): return {}
	return plan

## From behind somebody who flies: they draw level, stay a moment and leave.
static func beside(b: int, at_: Array, v: Vector3, up: Vector3, ships: Array, speed: float, r: RandomNumberGenerator) -> Dictionary:
	var ahead := v.normalized()
	if absf(ahead.dot(up)) > 0.9: up = ahead.cross(Vector3.RIGHT if absf(ahead.x) < 0.9 else Vector3.UP).normalized()
	var right := ahead.cross(up).normalized() * (1.0 if r.randf() < 0.5 else -1.0)
	up = right.cross(ahead) * signf(right.cross(ahead).dot(up))
	var l := PackedVector3Array()
	var gap := wide(ships) + r.randf_range(14.0, 24.0)
	for i in int(1200.0 / STEP):
		var s := -490.0 + i * STEP
		l.append(ahead * (s + 40.0) + right * (gap + pow(absf(s) / 600.0, 2.0) * 90.0) + up * (12.0 + maxf(0.0, s) * 0.07))
	var plan := _plan(b, at_.duplicate(), up, l, 11.0, 0.5, ships, 1.0 + speed / 8.0)
	plan.along = ahead
	return plan

## Around the station: in from far away, slowly past the side where the player is, and out again.
static func station(eye: Dictionary, cast: String, r: RandomNumberGenerator) -> Dictionary:
	var ships := crew(cast, r)
	var d := Vector2(eye.pos[0] - 256.0, eye.pos[2] - 256.0)
	var a0 := d.angle() if d.length() > 40.0 else r.randf() * TAU
	var way := 1.0 if r.randf() < 0.5 else -1.0
	var wide_ := 330.0 + wide(ships) + r.randf_range(0.0, 45.0)
	var turn := r.randf_range(0.8, 1.35)
	var y: float = clampf(eye.pos[1] - 100.0, -30.0, 90.0) + r.randf_range(4.0, 30.0)
	var l := PackedVector3Array()
	const OUT := 2400.0
	var n := int((OUT * 2.0 + turn * 2.0 * wide_) / STEP)
	for i in n:
		var s := i * STEP - OUT - turn * wide_
		var a := a0 + way * clampf(s / wide_, -turn, turn)
		var p := Vector2.from_angle(a) * wide_
		var over_ := absf(s) - turn * wide_
		if over_ > 0: p += Vector2.from_angle(a + way * signf(s) * PI / 2) * over_
		l.append(Vector3(p.x, y + maxf(0.0, over_) * 0.12 * (1.0 if a0 > 0 else -0.6), p.y))
	return _plan(-1, Space.POS.meridian.duplicate(), Vector3.UP, l, minf(75.0, CASTS[cast].speed * 0.5), 0.6, ships, 4.0)

## Widens the hills of the path and takes the corners off, so nothing climbs or dives harder than `most`.
static func _smooth(l: PackedVector3Array, most: float) -> PackedVector3Array:
	var n := l.size()
	var h := PackedFloat32Array()
	for v in l: h.append(v.y)
	for i in range(1, n): h[i] = maxf(h[i], h[i - 1] - most * STEP)
	for i in range(n - 2, -1, -1): h[i] = maxf(h[i], h[i + 1] - most * STEP)
	const K := 9
	var top := h.duplicate()
	for i in n: for j in range(maxi(0, i - K), mini(n, i + K + 1)): top[i] = maxf(top[i], h[j])
	for i in n:
		var a := maxi(0, i - K)
		var b := mini(n, i + K + 1)
		var s := 0.0
		for j in range(a, b): s += top[j]
		l[i].y = s / (b - a)
	return l

## Points at equal times: slow where it passes, faster before, and off with all it has after `leave` of the way.
static func _plan(b: int, base: Array, up: Vector3, l: PackedVector3Array, v: float, leave: float, ships: Array, rush := 1.9) -> Dictionary:
	var n := l.size()
	var out := PackedVector3Array()
	var t := 0.0
	var next := 0.0
	for i in n - 1:
		var k := float(i) / (n - 1)
		var now := v * (1.0 + (rush - 1.0) * (0.55 * (1.0 - smoothstep(0.1, 0.42, k)) + 1.3 * smoothstep(leave, 1.0, k)))
		var len_ := l[i].distance_to(l[i + 1]) / now
		while next <= t + len_:
			out.append(l[i].lerp(l[i + 1], (next - t) / len_))
			next += DT
		t += len_
	return {"b": b, "base": base, "along": Vector3.ZERO, "up": up, "path": out, "ships": ships}

# ------------------------------------------------------------------ reading a plan
static func length(p: Dictionary) -> float: return (p.path.size() - 3) * DT + 1.0

static func _on(l: PackedVector3Array, t: float) -> Vector3:
	var f := clampf(t / DT, 0.0, l.size() - 1.001)
	var i := int(f)
	var n := l.size() - 1
	return l[i].cubic_interpolate(l[mini(i + 1, n)], l[maxi(i - 1, 0)], l[mini(i + 2, n)], f - i)

## Ship number i at one moment: {on, pos, q, speed, push, boost}. pos is in the coordinates of plan.b, speed without that of the player it joined.
static func at(p: Dictionary, i: int, now: float) -> Dictionary:
	var s: Array = p.ships[i]
	var l: PackedVector3Array = p.path
	var t: float = now - p.t0 - s[4]
	var end := (l.size() - 1) * DT
	if t < 0.4 or t > end - 0.4: return {"on": false}
	var up: Vector3 = p.up
	const E := 0.35
	var c := _on(l, t)
	var v0 := (c - _on(l, t - E)) / E
	var v1 := (_on(l, t + E) - c) / E
	var v := (v0 + v1) * 0.5
	var push := (v1 - v0) / E
	var dir := v.normalized()
	var right := dir.cross(up).normalized()
	var bank := clampf(atan(push.dot(right) / 26.0), -1.05, 1.05)
	var roll := bank
	var o := Vector2(s[2], s[3])
	var id: float = hash(p.id) % 1000 + i * 2.1
	match int(s[5]):
		1: # the two roll around each other
			var a := t * 1.25 + (0.0 if i == 0 else PI * 0.7)
			o += Vector2(cos(a) * 9.0, sin(a) * 6.0)
			roll += cos(a) * 0.7
		2:
			o += Vector2(sin(t * 0.9 + id) * 4.0, cos(t * 0.7 + id) * 1.6)
			roll += cos(t * 0.9 + id) * 0.28
		_: o += Vector2(sin(now * 0.8 + id), cos(now * 0.63 + id)) * 0.7
	var pos := c + right * o.x + right.cross(dir) * o.y
	var w := []
	for k in 3: w.append(p.base[k] + pos[k])
	var gain := push.dot(dir)
	return {"on": true, "pos": w, "q": Basis.looking_at(dir, up.rotated(dir, roll)).get_rotation_quaternion(), "speed": v.length(), "push": clampf(0.55 + gain * 0.012, 0.3, 1.0), "boost": smoothstep(4.0, 26.0, gain)}
