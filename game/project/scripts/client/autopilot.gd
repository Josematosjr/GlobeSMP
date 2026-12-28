class_name Autopilot
extends RefCounted
## Hold R while the nose points at a planet, a moon or the station: a ring closes around it, and then the ship
## turns there, boosts and warps, flies around whatever is in the way, and stops close by. Tapping R holds the speed.
## The same works for the player's home, the little house on the screen: it flies around the world, down through the
## air and stops over the roof, close enough to land. W and S make it faster and slower on the way. Any steering key or
## another tap of R gives the ship back, at the speed it has. R never makes the ship slower: while it is held, and when
## there is nothing to fly to, the speed is kept.

const TAP := 0.25 ## seconds: shorter than this is a tap
const LOCK := 1.3 ## seconds to lock on
const CONE := 0.075 ## how far the nose may point past the edge of a place, in rad
const CLOSE := 9000.0 ## stops this high above a planet or moon
const CLOSE_STATION := 900.0 ## and this far from the middle of the station
const HOME := "home" ## stands for the player's home where a place is asked for
const JOB := "job" ## and this for where a passenger waits or wants to go, see part_jobs.gd
const OWN := [JOB, HOME]
const HOME_CONE := 0.055
const HOME_NEAR := 700.0 ## blocks: closer than this there is nothing to fly

var f: Flight
var p ## the pilot
var seen := "" ## the place in front of the nose
var lock := 0.0 ## 0..1 while locking on
var to := "" ## where the ship is flying by itself
var stopping := false
var left := 0.0 ## distance still to fly
var holding := false ## R is down for longer than a tap
var on: bool: get = _on
var _held := -1.0 ## seconds R has been down, -1 when it is up
var _done := false ## this press of R has locked on already
var _look := 0.0
var pace := 1.0 ## how much of the possible speed the pilot wants, 0.1 to 1
var inside := false ## among the towers of the station
var _out := Vector3.ZERO ## the free way out from among the towers of the station

func _on() -> bool: return to != ""

func reset() -> void:
	to = ""
	seen = ""
	lock = 0.0
	stopping = false
	holding = false
	_held = -1.0

func press() -> void:
	_held = 0.0
	_done = false

func stop() -> void:
	if to == "": return
	to = ""
	stopping = false
	if p.speed > 3.0: f.keep_speed()
	p.c.sfx.play("place", -8, 0.8)

## R counts again from its next press.
func let_go() -> void:
	_held = -1.0
	holding = false

# ------------------------------------------------------------------ the key
func step(dt: float) -> void:
	_look -= dt
	if _look <= 0 or _held >= TAP:
		_look = 0.2
		var s := "" if on else ahead()
		if s != seen: lock = 0.0
		seen = s
	holding = false
	if _held >= 0:
		if p.down(KEY_R) > 0:
			_held += dt
			if _held >= TAP and not _done and not on:
				holding = true
				if not p.cruise and p.speed > 3.0: f.keep_speed()
				if seen == "": lock = 0.0
				else:
					lock = minf(1.0, lock + dt / LOCK)
					if lock >= 1.0: go(seen)
		else:
			if _held < TAP:
				if on: stop()
				elif p.cruise: p.cruise = false
				else: f.keep_speed()
			_held = -1.0
	if not holding and not on: lock = move_toward(lock, 0.0, dt * 3.0)
	if on and f._key(KEY_A) + f._key(KEY_D) + f._key(KEY_Q) + f._key(KEY_E) + f._key(KEY_SPACE) + f._key(KEY_C) + f._key(KEY_UP) + f._key(KEY_DOWN) + f._key(KEY_LEFT) + f._key(KEY_RIGHT) > 0.25: stop()

func go(id: String) -> void:
	to = id
	seen = ""
	lock = 0.0
	_done = true
	holding = false
	stopping = false
	pace = 1.0
	inside = false
	p.cruise = false
	_out = Vector3.ZERO
	f.stick = Vector2.ZERO
	p.c.sfx.play("boom", -9, 1.9)

# ------------------------------------------------------------------ home
## Where the player wakes up, {b, pos}, or {} if there is none to fly to.
func home() -> Dictionary:
	var h: Dictionary = p.c.home
	if not h.has("pos") or int(h.get("b", -1)) < 0 or Space.flat(Data.planets[h.b]): return {}
	return h

func title(id: String) -> String: return "home" if id == HOME else (str(spot(JOB).get("name", "")) if id == JOB else str(Space.planet(id).name))

## One of the two places on a world the ship can fly to: {b, pos}.
func spot(id: String) -> Dictionary: return home() if id == HOME else (p.c.get_node_or_null("part_jobs").goal() if p.c.get_node_or_null("part_jobs") else {})

## From here to home over the ground, when flying in the air of the same world.
func _flat(h: Dictionary) -> Vector2:
	var at: Array = p.pos()
	return Vector2(Space.wrap_dx(p.planet(), h.pos[0] - at[0]), h.pos[2] - at[2])

func home_far(id := HOME) -> float:
	var h := spot(id)
	if h.is_empty(): return 0.0
	if p.view.body == h.b: return _flat(h).length()
	return Space.dist(_here(), Space.to_space(Data.planets[h.b], h.pos[0], h.pos[1], h.pos[2], p.view.time))

## The direction in which the screen shows home, as the ship sees it, or zero. Far away the little house stands beside
## its world, so that it and the world can be told apart; from close by it stands where home really is, or at the edge
## of the world when home is on the other side.
func mark(id := HOME) -> Vector3:
	var h := spot(id)
	if h.is_empty(): return Vector3.ZERO
	if p.view.body == h.b:
		var d := _flat(h)
		return Vector3.ZERO if d.length() < HOME_NEAR else Vector3(d.x, maxf(h.pos[1] - p.pos()[1], -0.5 * d.length()), d.y).normalized()
	var pl: Dictionary = Data.planets[h.b]
	var here := _here()
	var c := Space.diff(Space.POS[pl.id], here)
	var far := c.length()
	c /= far
	var wide := asin(clampf(float(pl.radius) / far, 0.0, 1.0))
	var up := (Vector3.UP - c * c.y).normalized()
	var beside := c * cos(wide + 0.115) + up * sin(wide + 0.115)
	var there := Space.diff(Space.to_space(pl, h.pos[0], h.pos[1], h.pos[2], p.view.time), here).normalized()
	var out: Vector3 = Space.basis(pl, h.pos[0], h.pos[2], p.view.time).y
	if out.dot(-there) < 0.05: # behind the edge
		var side := (out - c * c.dot(out)).normalized()
		there = c * cos(wide + 0.02) + side * sin(wide + 0.02)
	return _turn() * beside.slerp(there, smoothstep(0.1, 0.22, wide)).normalized()

## Where the ship should enter the air: a little to the side of home, the side it comes from, so it glides down.
static func gate(pl: Dictionary, home_: Array, here: Array, time: float) -> Array:
	var n := Space.basis(pl, home_[0], home_[2], time).y
	var c := Space.diff(here, Space.POS[pl.id]).normalized()
	var side := c - n * n.dot(c)
	side = side.normalized() if side.length() > 0.01 else n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
	var a := minf(5000.0 / float(pl.radius), 0.35)
	var v := (n * cos(a) + side * sin(a)) * (float(pl.radius) + 4000.0)
	var o: Array = Space.POS[pl.id]
	return [o[0] + v.x, o[1] + v.y, o[2] + v.z]

func _steer_home() -> Dictionary:
	var h := spot(to)
	if h.is_empty():
		stop()
		return {"dir": _ahead(), "most": 0.0}
	if p.view.body != h.b: # there through space
		var pl: Dictionary = Data.planets[h.b]
		var here := _here()
		var to_ := gate(pl, h.pos, here, p.view.time)
		left = Space.dist(here, to_)
		var dir := _turn() * way(here, pl, to_)
		return {"dir": _leave(dir) if p.view.body == Station.body() else dir, "most": maxf(left * 0.6, 1500.0)}
	var d := _flat(h)
	left = d.length()
	if left < 70.0: stopping = true
	if stopping:
		if absf(p.speed) < 3.0:
			p.c.sfx.play("place", -4, 1.2)
			stopping = false
			if to == JOB: # a taxi lands by itself
				to = ""
				f.land()
			else:
				to = ""
				p.c.ui.tip("You are home. The ship is yours, [key:F] lands.")
		return {"dir": _ahead(), "most": 0.0}
	var at: Array = p.pos()
	var ground: float = at[1] - f.height if f.height < INF else 200.0
	var y := minf(maxf(ground + 95.0 + left * 0.42, 290.0 if left > 600.0 else 0.0), 2600.0)
	var slope := clampf((y - at[1]) / clampf(left * 0.5, 60.0, 900.0), -1.0, 0.9)
	d = d.normalized()
	return {"dir": Vector3(d.x, slope, d.y).normalized(), "most": left * 0.42 + 14.0}

## Level, where the nose points.
func _ahead() -> Vector3:
	var n: Vector3 = Basis(f.aim) * Vector3.FORWARD
	return Vector3(n.x, 0, n.z).normalized() if p.view.body >= 0 else n

# ------------------------------------------------------------------ where things are
func _here() -> Array:
	var at: Array = p.pos()
	return at if p.view.body < 0 else Space.to_space(p.planet(), at[0], at[1], at[2], p.view.time)

## Space directions to the directions the ship steers in.
func _turn() -> Basis:
	if p.view.body < 0: return Basis()
	var at: Array = p.pos()
	return Space.basis(p.planet(), at[0], at[2], p.view.time).transposed()

static func size(q: Dictionary) -> float: return Space.size(q)
static func close(q: Dictionary) -> float: return CLOSE_STATION if q.kind == "station" else float(q.radius) + 900.0 if q.kind == "belt" else float(q.radius) + CLOSE

## The place the nose points at, HOME, or "".
func ahead() -> String:
	for id in OWN:
		var h := mark(id)
		if h != Vector3.ZERO and h.angle_to(Basis(f.aim) * Vector3.FORWARD) < HOME_CONE: return id
	var here := _here()
	var nose: Vector3 = _turn().transposed() * (Basis(f.aim) * Vector3.FORWARD)
	var best := ""
	var least := INF
	for q in Data.planets:
		if q.index == p.view.body: continue
		var d := Space.diff(Space.POS[q.id], here)
		var dist := d.length()
		if dist < close(q) * 1.15: continue
		var wide := asin(clampf(size(q) / dist, 0.0, 1.0))
		var off := nose.angle_to(d) - wide
		if off > CONE: continue
		var score := maxf(off, 0.0) + wide * 0.2 # a small one in front of a big one counts first
		if score < least and not _hidden(here, d / dist, dist, q):
			least = score
			best = q.id
	return best

func _hidden(here: Array, dir: Vector3, dist: float, but: Dictionary) -> bool:
	for q in Data.planets:
		if q.id == but.id or Space.flat(q): continue
		var c := Space.diff(Space.POS[q.id], here)
		var t := c.dot(dir)
		if t > 0 and t < dist and (c - dir * t).length() < size(q) * 0.99: return true
	return false

## Among the towers of the station: the free way out that is closest to where the ship wants to go.
func _leave(want: Vector3) -> Vector3:
	inside = false
	var at: Array = p.pos()
	var from := Vector3(at[0], at[1], at[2])
	if Vector2(from.x - 256.0, from.z - 256.0).length() > Station.ROUND + 20.0 or from.y > Station.HIGH + 20.0 or from.y < -60.0: return want
	inside = true
	if _out == Vector3.ZERO:
		var tries := []
		for e in [0.0, 0.35, 0.8, 1.1, -0.35, -0.7]: for i in 12: tries.append(Vector3(sin(i * TAU / 12) * cos(e), sin(e), cos(i * TAU / 12) * cos(e)))
		var mild := Vector3(want.x, clampf(want.y, -0.7, 0.85), want.z)
		tries.append(mild.normalized() if Vector2(want.x, want.z).length() > 0.3 else tries[0])
		tries.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.dot(want) > b.dot(want))
		_out = Vector3(0, 0.9, 0.44).normalized()
		for t in tries:
			if Station.clear(p.world(), from, from + t * 600.0):
				_out = t
				break
	return _out

## The way to fly now, in space directions: straight there, or past the edge of what is in between.
## spot: a point just above the goal's ground. The goal itself is in the way then while the spot is behind it.
func way(here: Array, goal: Dictionary, spot := []) -> Vector3:
	var d := Space.diff(spot if spot else Space.POS[goal.id], here)
	var dist := d.length()
	var dir := d / dist
	var best := dir
	var first := INF # the closest thing in the way decides
	for q in Data.planets:
		if q.id == goal.id and spot.is_empty(): continue
		var c := Space.diff(Space.POS[q.id], here)
		var far := c.length()
		var along := c.dot(dir)
		var r := 420.0
		if q.id == goal.id:
			if along <= 0 or along > dist: continue # over the horizon already
			var round_ := (-c).angle_to(Space.diff(spot, Space.POS[q.id]))
			r = float(q.radius) + Space.TOP + 800.0 + float(q.radius) * 0.4 * smoothstep(0.1, 1.2, round_) # wide and fast first, then in a spiral down
		elif q.kind == "belt": r = float(q.radius) * 1.15 # around the rocks
		elif q.kind != "station": # wide around planets, where a ship is fast
			r = minf(maxf(float(q.radius) * 1.45, float(q.radius) + Space.TOP + 1500.0), Space.dist(Space.POS[q.id], Space.POS[goal.id]) * 0.93)
		if far >= r and (along <= 0 or along > dist): continue
		if far < r: along = far - r
		if along > first: continue
		var least := asin(r / far) if far >= r else PI / 2 + clampf((r - far) / (r * 0.12), 0.0, 1.0) * 0.7 # too close: outward as well
		c /= far
		if c.angle_to(dir) >= least: continue
		var side := dir - c * dir.dot(c)
		side = side.normalized() if side.length() > 0.001 else c.cross(Vector3.UP).normalized()
		best = c * cos(least) + side * sin(least)
		first = along
	return best

# ------------------------------------------------------------------ flying
## Turn rates that bring the nose onto the way, in rad/s: up, right. Also says how fast it may go.
func steer(dt: float) -> Dictionary:
	inside = false
	if to in OWN: return _steer_home()
	var goal: Dictionary = Space.planet(to)
	var here := _here()
	left = Space.dist(here, Space.POS[to]) - (close(goal) if not (f.guest and goal.kind == "station") else 0.0) # a driver goes right in, see part_ride.gd
	if left < (30.0 if Space.flat(goal) else 350.0): stopping = true
	if stopping and absf(p.speed) < 3.0:
		p.c.ui.tip("%s is right ahead. The ship is yours." % goal.name)
		p.c.sfx.play("place", -4, 1.2)
		to = ""
		stopping = false
	var dir := _turn() * (Space.diff(Space.POS[goal.id], here).normalized() if stopping else way(here, goal))
	if p.view.body == Station.body(): dir = _leave(dir)
	return {"dir": dir, "most": 0.0 if stopping else maxf(left, 0.0) * 0.6 + 12.0}
