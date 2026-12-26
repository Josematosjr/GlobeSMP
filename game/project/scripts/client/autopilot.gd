class_name Autopilot
extends RefCounted
## Hold R while the nose points at a planet, a moon or the station: a ring closes around it, and then the ship
## turns there, boosts and warps, flies around whatever is in the way, and stops close by. Tapping R holds the speed.
## Any steering key, braking or another tap of R gives the ship back.

const TAP := 0.25 ## seconds: shorter than this is a tap
const LOCK := 1.3 ## seconds to lock on
const CONE := 0.075 ## how far the nose may point past the edge of a place, in rad
const CLOSE := 9000.0 ## stops this high above a planet or moon
const CLOSE_STATION := 900.0 ## and this far from the middle of the station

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
	p.c.sfx.play("place", -8, 0.8)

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
				if seen == "": lock = 0.0
				else:
					lock = minf(1.0, lock + dt / LOCK)
					if lock >= 1.0: go(seen)
		else:
			if _held < TAP:
				if on: stop()
				else: p.cruise = not p.cruise
			_held = -1.0
	if not holding and not on: lock = move_toward(lock, 0.0, dt * 3.0)
	if on and p.down(KEY_S) + p.down(KEY_A) + p.down(KEY_D) + p.down(KEY_Q) + p.down(KEY_E) + p.down(KEY_SPACE) + p.down(KEY_C) + p.down(KEY_UP) + p.down(KEY_DOWN) + p.down(KEY_LEFT) + p.down(KEY_RIGHT) > 0: stop()

func go(id: String) -> void:
	to = id
	seen = ""
	lock = 0.0
	_done = true
	holding = false
	stopping = false
	p.cruise = false
	f.stick = Vector2.ZERO
	p.c.sfx.play("boom", -9, 1.9)

# ------------------------------------------------------------------ where things are
func _here() -> Array:
	var at: Array = p.pos()
	return at if p.view.body < 0 else Space.to_space(p.planet(), at[0], at[1], at[2], p.view.time)

## Space directions to the directions the ship steers in.
func _turn() -> Basis:
	if p.view.body < 0: return Basis()
	var at: Array = p.pos()
	return Space.basis(p.planet(), at[0], at[2], p.view.time).transposed()

static func size(q: Dictionary) -> float: return 240.0 if q.kind == "station" else float(q.radius)
static func close(q: Dictionary) -> float: return CLOSE_STATION if q.kind == "station" else float(q.radius) + CLOSE

## The place the nose points at, or "".
func ahead() -> String:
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
		if q.id == but.id or q.kind == "station": continue
		var c := Space.diff(Space.POS[q.id], here)
		var t := c.dot(dir)
		if t > 0 and t < dist and (c - dir * t).length() < size(q) * 0.99: return true
	return false

## The way to fly now, in space directions: straight there, or past the edge of what is in between.
func way(here: Array, goal: Dictionary) -> Vector3:
	var d := Space.diff(Space.POS[goal.id], here)
	var dist := d.length()
	var dir := d / dist
	for q in Data.planets:
		if q.id == goal.id: continue
		var c := Space.diff(Space.POS[q.id], here)
		var far := c.length()
		var r := 420.0
		if q.kind != "station": # wide around planets, where a ship is fast
			r = minf(maxf(float(q.radius) * 1.45, float(q.radius) + Space.TOP + 1500.0), Space.dist(Space.POS[q.id], Space.POS[goal.id]) * 0.93)
		if far >= r and (c.dot(dir) <= 0 or c.dot(dir) > dist): continue
		var least := asin(r / far) if far >= r else PI / 2 + clampf((r - far) / (r * 0.12), 0.0, 1.0) * 0.7 # too close: outward as well
		c /= far
		if c.angle_to(dir) >= least: continue
		var side := dir - c * dir.dot(c)
		side = side.normalized() if side.length() > 0.001 else c.cross(Vector3.UP).normalized()
		return c * cos(least) + side * sin(least)
	return dir

# ------------------------------------------------------------------ flying
## Turn rates that bring the nose onto the way, in rad/s: up, right. Also says how fast it may go.
func steer(dt: float) -> Dictionary:
	var goal: Dictionary = Space.planet(to)
	var here := _here()
	left = Space.dist(here, Space.POS[to]) - close(goal)
	if left < (30.0 if goal.kind == "station" else 350.0): stopping = true
	if stopping and absf(p.speed) < 3.0:
		p.c.ui.tip("%s is right ahead. The ship is yours." % goal.name)
		p.c.sfx.play("place", -4, 1.2)
		to = ""
		stopping = false
	var dir := _turn() * (Space.diff(Space.POS[goal.id], here).normalized() if stopping else way(here, goal))
	return {"dir": dir, "most": 0.0 if stopping else maxf(left, 0.0) * 0.6 + 12.0}
