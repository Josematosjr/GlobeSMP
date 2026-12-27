class_name Flight
extends RefCounted
## Flying a ship from the keyboard. It goes straight up first, hovers, then W brings the speed; landing is the
## same backwards. Moving the mouse turns the ship, more in space than over land; with the right button held it looks around.
## autopilot.gd flies to a planet, a moon or the station when R is held.
##
## The station uses: dock(pad, done), undock(), landed, busy, station_land. See the notes at those names.

enum {GROUND, LIFT, FLY, LAND}
const RISE := 14.0 ## blocks straight up before the engines take over
const HOVER := 3.0 ## closest a flying ship comes to the ground
const PAD_REACH := 180.0 ## landing within this distance of a landing pad brings the ship onto it
const CLIMB := 34.0 ## fastest climb over something in the way
const NOSE_DOWN := -0.85
const NOSE_UP := 1.25
const MOUSE := Vector2(1.7, 1.25) ## how fast a full push of the mouse turns the ship right and up, rad/s
const MOUSE_SPACE := Vector2(2.6, 2.3) ## the same in open space, where nothing is near

var p ## the player at the controls
var mode := GROUND
var landed: bool: get = _landed
var busy: bool: get = _busy ## taking off or landing by itself
var station_land := Callable() ## set by the station: called when the pilot wants to land there
var rates := Vector3.ZERO ## how fast the nose goes up, right, and rolls, in rad/s
var slide := Vector2.ZERO ## hovering sideways and up, blocks per second
var acc := 0.0 ## change of speed, blocks per second each second
var top := 90.0 ## the fastest allowed right now
var stick := Vector2.ZERO ## what the mouse asks for, goes back to the middle by itself
var aim := Quaternion.IDENTITY ## where the ship points in space, without the bank in turns
var push := 0.0 ## engine power for the flames, 0..1
var boost := 0.0
var up := 0.0
var gear := 1.0
var height := 0.0 ## above the ground, for the display
var lifted := 0.0 ## how far the ship raised its own nose over a hill, given back afterwards
var warned := 0.0 ## the ground is being avoided, 0..1
var auto := Autopilot.new()
var guest := false ## a driver flies and the player only looks around, see part_ride.gd
var _limit := INF ## how fast the autopilot may go
var _straight := false ## and whether the nose points where it wants to go
var _off := 1.0 ## 1 when it does, 0 at a right angle
var hold := INF ## with the cruise on: the speed to keep, INF for as fast as it goes
var hold_boost := false
var _t := 0.0
var _goal := 0.0
var _from := 0.0
var _legs: Array = []
var _done := Callable()
var _armed := false
var _idle := 0.0

func setup(player) -> void:
	p = player
	auto.p = player
	auto.f = self

func _landed() -> bool: return mode == GROUND
func _busy() -> bool: return mode == LIFT or mode == LAND
func item() -> String: return p.c.ents.ships.get(p.veh, {}).get("item", "ship_wren")

func enter(air: bool) -> void:
	mode = FLY if air else GROUND
	gear = 0.0 if air else 1.0
	up = 1.0 if air else 0.0
	rates = Vector3.ZERO
	slide = Vector2.ZERO
	stick = Vector2.ZERO
	acc = 0.0
	push = 0.0
	boost = 0.0
	aim = p.q
	lifted = 0.0
	auto.reset()
	_armed = false
	_legs.clear()
	_done = Callable()
	p.landing = -1.0

# ------------------------------------------------------------------ orders
## Straight up from the ground or a pad. The pilot has the controls about 14 blocks up.
func undock() -> void:
	if mode != GROUND: return
	var goal: float = p.l.y + RISE
	if p.view.body >= 0 and p.planet().kind != "station":
		var at: Array = p.pos()
		if not Ships.open_above(p.world(), at, p.yaw, item()):
			p.c.ui.tip("Something is above the ship. Clear the way up first.")
			_armed = false
			return
		var hi := 0.0 # clear of whatever stands close by
		for z in range(-22, 23, 2): for x in range(-22, 23, 2): hi = maxf(hi, _top(int(floor(at[0])) + x, int(floor(at[2])) + z))
		goal = clampf(hi + 5.0, goal, goal + 26.0)
	mode = LIFT
	p.landing = 0.0
	_t = 0.0
	_from = p.l.y
	_goal = goal
	slide = Vector2.ZERO
	p.c.sfx.play("boom", -8, 1.7)

## Flies to a pad by itself and lands. pad: pos is the touchdown point, dir points away from the station.
func dock(pad: Dictionary, done := Callable()) -> void:
	if mode == GROUND: return
	var to := Vector3(pad.pos[0], pad.pos[1], pad.pos[2])
	var at: Array = p.pos()
	_legs = []
	var way := Station.route(p.world(), Vector3(at[0], at[1], at[2]), pad)
	for i in way.size(): _legs.append({"to": [way[i].x, way[i].y, way[i].z], "v": 46.0, "turn": true, "pass": 22.0 if i < way.size() - 1 and Vector2(way[i].x - 256.0, way[i].z - 256.0).length() > Station.ROUND - 1.0 else 0.0})
	_legs.append({"to": [to.x, to.y + 13.0, to.z], "v": 17.0, "yaw": pad.yaw, "gear": 1.0})
	_legs.append({"to": pad.pos.duplicate(), "v": 6.0, "yaw": pad.yaw, "gear": 1.0, "down": true})
	_go(done)

func _go(done: Callable) -> void:
	auto.stop()
	_done = done
	mode = LAND
	p.landing = 0.0
	p.cruise = false
	p.vel = _fwd() * p.speed + Vector3.UP * slide.y + Basis(Vector3.UP, p.yaw).x * slide.x

## Where F brings the ship down when it is this close: at the stop of the job first, whatever else is near, else on a landing pad.
func place_to_land(reach: float) -> Dictionary:
	for n in ["part_jobs", "part_garage"]:
		var part = p.c.get_node_or_null(n)
		var q: Dictionary = part.landing(p, reach) if part else {}
		if not q.is_empty(): return q
	return {}

## F while flying.
func land() -> void:
	if mode != FLY: return
	if p.view.body < 0:
		p.c.ui.tip("Land on a planet or at the station to get out.")
		return
	var pl: Dictionary = p.planet()
	if pl.kind == "station":
		if station_land.is_valid(): station_land.call()
		else: p.c.ui.tip("Fly closer to a landing pad.")
		return
	var at: Array = p.pos()
	var f := Basis(Vector3.UP, p.yaw) * Vector3.FORWARD * clampf(p.speed * 1.1 - 6.0, 0.0, 80.0) # a slow ship goes straight down
	var taken := []
	for s in p.c.ents.ships.values(): if s.b == p.view.body and s.id != p.veh: taken.append([s.pos[0], s.pos[2], Ships.radius(s.item)])
	for q in p.c.ents.people.values(): if q.b == p.view.body and q.veh == "": taken.append([q.pos[0], q.pos[2], 1.5])
	var garage: ClientPart = p.c.get_node_or_null("part_garage")
	var pad := place_to_land(PAD_REACH)
	if height > 170.0 and pl.kind != "belt" and pad.is_empty(): # with a pad it is known where to go, also over a deep valley
		p.c.ui.tip("Fly lower to land.")
		return
	if garage: for q in garage.pads.values() + Pads.yards(p.view.body): if q.b == p.view.body: taken.append([q.pos[0], q.pos[2], Pads.half(q.item).y + 0.5])
	var to: Array = pad.pos.duplicate() if not pad.is_empty() else Ships.find_spot(p.world(), pl, at[0] + f.x, at[2] + f.z, item(), 0.0, 96.0, 0.0, taken, p.l.y - height if height < INF else -99.0, p.l.y)
	if to.is_empty():
		p.c.ui.tip("No level, open ground here. Try another place." if pl.kind != "belt" else "Fly over a large asteroid with a level top to land.")
		return
	if pl.kind == "belt" and to[1] > p.l.y - 1.0:
		p.c.ui.tip("Fly higher, over the top of the asteroid, to land.")
		return
	# above everything between here and there
	var r := Ships.radius(item())
	var d := Vector2(Space.wrap_dx(pl, to[0] - at[0]), to[2] - at[2])
	var n := maxi(1, int(ceil(d.length() / 2.0)))
	var side := d.orthogonal().normalized()
	var hi: float = to[1]
	for i in n + 1:
		var c := Vector2(at[0], at[2]) + d * i / n
		var k := -r
		while k <= r:
			hi = maxf(hi, _top(int(floor(c.x + side.x * k)), int(floor(c.y + side.y * k))))
			k += 2.0
	hi += 2.0
	# down all the way: it only climbs when something on the way is higher than the ship
	var down := {"to": to, "v": 24.0, "gear": 1.0, "down": true}
	_legs = [{"to": [to[0], clampf(p.l.y, hi, hi + 4.0), to[2]], "v": maxf(24.0, p.speed), "over": hi}, down]
	if pad.is_empty() and d.length() < 1.5 and p.speed < 8.0: _legs.pop_front()
	if not pad.is_empty(): # in line with the pad
		_legs[0].yaw = pad.yaw + roundf(wrapf(p.yaw - pad.yaw, -PI, PI) / (PI / 2)) * PI / 2
		down.yaw = _legs[0].yaw
	_go(Callable())

# ------------------------------------------------------------------ every frame
func step(v: Dictionary, dt: float) -> void:
	stick *= exp(-4.0 * dt)
	_measure()
	if mode == FLY: auto.step(dt)
	else: auto.let_go()
	match mode:
		GROUND: _ground(dt)
		LIFT: _lift(dt)
		LAND: _land(dt)
		FLY:
			if p.view.body < 0: _space(v, dt)
			else: _air(v, dt)

func _measure() -> void:
	height = INF
	if p.view.body >= 0 and p.planet().kind != "station":
		var at: Array = p.pos()
		height = p.l.y - _top(int(floor(at[0])), int(floor(at[2])))

func _key(k: Key) -> float: return 0.0 if guest else p.down(k)

func _ground(dt: float) -> void:
	p.vel = Vector3.ZERO
	p.speed = 0.0
	acc = 0.0
	up = move_toward(up, 0.0, dt * 1.4)
	push = move_toward(push, 0.0, dt * 2.0)
	boost = 0.0
	gear = 1.0
	_level(dt)
	var go := _key(KEY_W) + _key(KEY_SPACE) > 0
	if not go: _armed = true
	elif _armed: undock()

func _lift(dt: float) -> void:
	_t += dt
	up = move_toward(up, 1.0, dt * 1.5)
	p.shake = maxf(p.shake, 0.05 * up)
	_level(dt)
	if _t < 0.7: return
	var left: float = _goal - p.l.y
	slide.y = move_toward(slide.y, minf(9.5, sqrt(maxf(0.0, left) * 9.0) + 0.3), 5.5 * dt)
	p.l.y += slide.y * dt
	p.vel = Vector3(0, slide.y, 0)
	var done: float = p.l.y - _from
	gear = 1.0 - smoothstep(3.5, 9.0, done)
	if left < 0.35 or (done > 10.0 and left < 5.0 and _key(KEY_W) > 0): _free()

func _free() -> void:
	mode = FLY
	p.landing = -1.0
	p.speed = maxf(0.0, p.vel.dot(_fwd()))
	aim = p.q

func _land(dt: float) -> void:
	p.landing += dt
	var pl: Dictionary = p.planet()
	if pl.kind != "station" and (_key(KEY_W) > 0 or _key(KEY_SPACE) > 0) and p.landing > 0.4:
		_legs.clear() # the pilot changed their mind
		_free()
		return
	var leg: Dictionary = _legs[0]
	var to: Vector3 = p.view.loc(leg.to)
	var d: Vector3 = to - p.l
	var dist := d.length()
	var flat := Vector2(d.x, d.z).length()
	var brake := 13.0
	if leg.get("down", false):
		brake = 4.0
		p.vel = p.vel.move_toward(d.normalized() * clampf(sqrt(2.0 * brake * dist * 0.8), 0.7, leg.v), 12.0 * dt)
		if absf(p.vel.y) * dt > dist: p.vel = d / maxf(dt, 0.001)
	else:
		brake = maxf(brake, p.vel.length_squared() / (2.0 * maxf(dist, 1.0)) * 1.1)
		p.vel = p.vel.move_toward(d.normalized() * (leg.v if leg.get("pass", 0.0) > 0 else minf(leg.v, sqrt(2.0 * brake * dist * 0.75))), brake * 1.6 * dt)
		if leg.has("over"):
			if p.vel.length() > 25.0 and Vector2(p.vel.x, p.vel.z).normalized().dot(Vector2(d.x, d.z).normalized()) < 0.9: _guard(dt, false) # not on the way that land() looked at yet
			if p.l.y < leg.over: p.vel.y = maxf(p.vel.y, minf(CLIMB, (leg.over - p.l.y) * 2.0))
			elif p.vel.y > 0: p.vel.y = minf(p.vel.y, maxf(0.0, leg.to[1] - p.l.y)) # no higher than needed
	p.l += p.vel * dt
	p.speed = Vector2(p.vel.x, p.vel.z).length()
	var far := smoothstep(6.0, 30.0, p.speed)
	up = move_toward(up, 1.0 - far * 0.7, dt * 2.0)
	push = move_toward(push, far * 0.4, dt * 2.0)
	boost = move_toward(boost, 0.0, dt * 2.0)
	gear = move_toward(gear, leg.get("gear", 0.0), dt * 0.7)
	var turn: float = p.yaw
	if leg.has("yaw"): turn = leg.yaw
	elif leg.get("turn", false) and flat > 12: turn = atan2(-d.x, -d.z)
	var e := wrapf(turn - p.yaw, -PI, PI)
	rates.y = lerpf(rates.y, clampf(-e * 1.8, -1.1, 1.1), 1.0 - exp(-4 * dt))
	p.yaw -= rates.y * dt
	p.pitch = lerpf(p.pitch, 0.1 * far, 1.0 - exp(-2.6 * dt)) # nose a little up while braking
	p.roll = lerpf(p.roll, -rates.y * 0.35 * far, 1.0 - exp(-3 * dt))
	_turned()
	if dist < (0.03 if leg.get("down", false) else maxf(1.2, leg.get("pass", 0.0))):
		if leg.get("yaw") != null and absf(e) > 0.06 and _legs.size() > 1: return # finish the turn first
		_legs.pop_front()
		if _legs.is_empty(): _touch(to)

func _touch(to: Vector3) -> void:
	p.l = to
	p.vel = Vector3.ZERO
	p.speed = 0.0
	mode = GROUND
	p.landing = -1.0
	_armed = false
	p.shake = maxf(p.shake, 0.16)
	p.c.sfx.play("stone", -4, 0.45)
	p.send()
	var f := _done
	_done = Callable()
	if f.is_valid(): f.call()

func _level(dt: float) -> void:
	rates = rates.lerp(Vector3.ZERO, 1.0 - exp(-4 * dt))
	p.pitch = lerpf(p.pitch, 0.0, 1.0 - exp(-4 * dt))
	p.roll = lerpf(p.roll, 0.0, 1.0 - exp(-4 * dt))
	_turned()

func _turned() -> void:
	p.yaw = wrapf(p.yaw, -PI, PI)
	p.q = Quaternion(Basis(Vector3.UP, p.yaw) * Basis(Vector3.RIGHT, p.pitch) * Basis(Vector3.BACK, p.roll)).normalized()
	aim = p.q

func _fwd() -> Vector3: return Basis(Vector3.UP, p.yaw) * Basis(Vector3.RIGHT, p.pitch) * Vector3.FORWARD

# ------------------------------------------------------------------ speed
## The cruise on: the ship keeps the speed it has now, boost included. W and S change it.
func keep_speed() -> void:
	p.cruise = true
	hold_boost = boost > 0.5
	hold = p.speed if p.speed > 3.0 and p.speed < top * 0.9 and _key(KEY_W) == 0 else INF

func _throttle(dt: float, most: float, v: Dictionary) -> void:
	top = most
	var can: bool = v.get("boost", false)
	var fast: bool = can and _key(KEY_SHIFT) > 0
	var f := _key(KEY_W) - _key(KEY_S)
	var share := 1.0
	var more := boosts()
	if auto.on:
		auto.pace = clampf(auto.pace + f * 0.5 * dt, 0.1, 1.0)
		fast = can and _straight and not auto.stopping and auto.pace > 0.6
		f = 1.0
	elif p.cruise:
		fast = fast or can and hold_boost
		var all := most * (more if fast else 1.0)
		if f > 0:
			hold = minf(hold, all) + all * 0.45 * dt
			if hold >= all: hold = INF
			hold_boost = hold_boost or fast
		elif f < 0:
			hold = minf(minf(hold, all), p.speed + all * 0.1) - all * 0.6 * dt
			hold_boost = hold_boost and hold > most
			if hold < 3.0: p.cruise = false
		if p.cruise:
			f = 1.0
			share = minf(1.0, hold / all)
	elif fast and f == 0: f = 1.0
	if fast: top *= more
	if auto.on:
		top *= auto.pace
		if not _straight: top = minf(top, maxf(top * 0.3, absf(p.speed) if _off > 0 else 0.0)) # turns without losing its speed
		top = minf(top, _limit)
		if auto.inside and not _straight: top = minf(top, 3.0) # among towers it turns on the spot
	var want := top * share * f if f >= 0 else -minf(9.0, top * 0.1)
	var strong := 0.9
	if f == 0: strong = 0.35 # coasts down gently to a hover
	elif f < 0: strong = 1.5
	elif p.speed < 25: strong = 0.9 * lerpf(0.45, 1.0, clampf(p.speed / 25.0, 0, 1)) # the push builds up
	if absf(p.speed) > top: strong = 4.0 if not auto.stopping else 1.2
	acc = lerpf(acc, (want - p.speed) * strong, 1.0 - exp(-(14.0 if absf(p.speed) > top else 5.0) * dt))
	p.speed += acc * dt
	if f == 0 and absf(p.speed) < 0.15: p.speed = 0.0
	push = lerpf(push, clampf(0.28 + 0.72 * f, 0.0, 1.0) if f > 0 else 0.16 * float(p.speed > 4), 1.0 - exp(-5 * dt))
	boost = lerpf(boost, 1.0 if fast and f > 0 and want > most * 0.9 else 0.0, 1.0 - exp(-4 * dt))
	p.c.ents.ships[p.veh].top = top

## How much faster the boost makes it: little without fuel, but never nothing.
func boosts() -> float: return 1.7 if Refit.tank(p.c.ents.ships.get(p.veh, {})) > 0.0 else 1.0 + 0.7 * float(Refit.book().fuel.sip)

## How hard the speed is felt, about -1 to 1.
func felt() -> float: return clampf(acc / maxf(40.0, top * 0.6), -1.0, 1.0)

# ------------------------------------------------------------------ over a planet or at the station
func _air(v: Dictionary, dt: float) -> void:
	var station: bool = Space.flat(p.planet())
	var alt: float = p.l.y - Space.SEA
	var most: float
	if p.planet().kind == "belt": most = Space.ship_speed(v, 0.0, false)
	elif station:
		var at: Array = p.pos()
		most = 50.0 + maxf(0.0, Space.dist(Space.to_space(p.planet(), at[0], at[1], at[2], 0), Space.POS.meridian) - 380.0) * 0.14
	else:
		most = Space.ship_speed(v, alt, false)
		most *= 1.0 - 0.5 * drag(alt)
	var way := _follow(dt)
	_throttle(dt, most, v)
	var fast := smoothstep(16.0, 48.0, p.speed)
	var turn := clampf(_key(KEY_D) - _key(KEY_A) + _key(KEY_RIGHT) - _key(KEY_LEFT), -1, 1)
	var rise := _key(KEY_SPACE) - _key(KEY_C)
	var nose := _key(KEY_UP) - _key(KEY_DOWN)
	var slip := _key(KEY_E) - _key(KEY_Q)
	var quick := 1.0 - exp(-lerpf(4.2, 8.0, clampf(stick.length() * 4.0, 0, 1)) * dt) # the mouse is felt at once
	var agile: float = v.get("agile", 1.0) # only by hand: the autopilot flies every ship alike
	rates.y = lerpf(rates.y, (turn * lerpf(1.25, 0.8, fast) + stick.x * MOUSE.x) * agile, quick)
	var tilt := (clampf(rise * fast + nose, -1, 1) * 0.8 + stick.y * MOUSE.y) * agile
	if way != Vector3.ZERO: # by itself: turn there and climb out of the air
		var e := wrapf(atan2(-way.x, -way.z) - p.yaw, -PI, PI) if Vector2(way.x, way.z).length() > 0.05 else 0.0
		rates.y = lerpf(rates.y, clampf(-e * 1.6, -0.9, 0.9), 1.0 - exp(-4.2 * dt))
		var up_to := asin(clampf(way.y, -1, 1)) if station or auto.to in Autopilot.OWN and p.view.body == int(auto.spot(auto.to).get("b", -1)) else clampf(asin(clampf(way.y, -1, 1)), 0.7, 1.15)
		tilt = clampf((up_to - p.pitch) * 1.8, -0.8, 0.8)
		fast = 1.0
	if absf(tilt) < 0.02 and absf(p.pitch) < 0.05: tilt = -p.pitch * 1.4 # nearly level: finish it
	tilt -= p.pitch * (1.0 - fast) * 1.6 # hovering ships stay flat
	if absf(rise * fast + nose) > 0.1: lifted = 0.0 # the pilot decides
	elif lifted > 0 and warned < 0.4 and absf(stick.y) < 0.05: # past the hill: back to where the pilot had the nose
		var d := minf(lifted, 0.7 * dt)
		lifted -= d
		p.pitch -= d
		if p.pitch > 0: tilt = minf(tilt, 0.0)
	if p.pitch < NOSE_DOWN: tilt = maxf(tilt, 0.75)
	elif p.pitch > NOSE_UP: tilt = minf(tilt, -0.75)
	rates.x = lerpf(rates.x, tilt, quick)
	p.yaw -= rates.y * dt
	p.pitch += rates.x * dt
	if p.pitch > NOSE_DOWN - 0.03 and p.pitch < NOSE_UP + 0.03: p.pitch = clampf(p.pitch, NOSE_DOWN, NOSE_UP)
	slide.x = lerpf(slide.x, slip * 15.0, 1.0 - exp(-2.8 * dt))
	slide.y = lerpf(slide.y, rise * (1.0 - fast) * 14.0, 1.0 - exp(-2.8 * dt))
	p.roll = lerp_angle(p.roll, -rates.y * lerpf(0.2, 0.85, fast) - slide.x * 0.012, 1.0 - exp(-4 * dt))
	_turned()
	up = move_toward(up, maxf(1.0 - smoothstep(12.0, 42.0, p.speed), absf(rise) * (1.0 - fast)), dt * 1.5)
	gear = move_toward(gear, 0.0, dt * 0.7)
	p.vel = _fwd() * p.speed + Vector3.UP * slide.y + Basis(Vector3.UP, p.yaw).x * slide.x
	if not station: _guard(dt, true)
	if p.speed < 6 and slide.length() < 1: # never quite still in the air
		_idle += dt
		p.vel.y += cos(_idle * 1.4) * 0.12
	var m: Vector3 = p.vel * dt
	if (p.l.y < 262 or station) and _solid(p.l) and _solid(p.l + m):
		if p.world().overlaps(p.view.ox, p.view.oz, p.l, 1.9, Ships.spec(item()).high * 0.8): p.l.y += 12.0 * dt # inside something that has just appeared: out of the top
		var o: PackedFloat32Array = p.world().move(p.view.ox, p.view.oz, p.l, 1.9, Ships.spec(item()).high * 0.8, m)
		if o[3] != 0 or o[5] != 0 or (o[4] != 0 and absf(p.vel.y) > 12):
			if p.speed > 20:
				p.shake = 0.35
				p.c.sfx.play("stone", 0, 0.5)
			p.speed *= exp(-6.0 * dt)
		p.l = Vector3(o[0], o[1], o[2])
	else: p.l += m
	p._borders()

## False over land that is still being loaded. The game takes such land for solid; for a fast ship that would be a wall
## in the open air that holds it at a few blocks per second. _guard keeps it high enough there.
func _solid(at: Vector3) -> bool:
	var w: GlobeWorld = p.world()
	if Space.flat(p.planet()): # its blocks repeat every 512 like the land of a planet, but only the first copy is there
		var x: float = p.view.ox + at.x
		if x < 2.0 or x > p.planet().width - 2.0: return false
	for x in [-1.9, 1.9]: for z in [-1.9, 1.9]: if not w.is_loaded(p.view.ox + int(floor(at.x + x)), p.view.oz + int(floor(at.z + z))): return false
	return true

## 0..1: how thick the edge of the air feels. Strongest about halfway between the ground and space.
static func drag(alt: float) -> float: return smoothstep(1500.0, 2600.0, alt) * (1.0 - smoothstep(4600.0, 5800.0, alt))

func _top(x: int, z: int) -> float:
	var w: GlobeWorld = p.world()
	var t := w.top_y(x, z)
	if t >= 0: return Ships.floor_at(w, p.planet(), x, z, p.l.y)
	if Space.sunk(p.planet(), p.l.y): return float(w.height_at(x, z, p.l.y)) + 14.0
	t = int(w.height(x, z)) + 14 # not loaded yet: allow for trees
	return maxf(t + 1.0, Space.SEA + 0.9) if p.planet().get("liquid") else t + 1.0

## Looks ahead along the flight and lifts the ship over hills, trees and buildings in time.
func _guard(dt: float, nose: bool) -> void:
	warned = move_toward(warned, 0.0, dt * 1.5)
	if p.l.y > 900 and p.vel.y > -60 or p.l.y > 2600: return
	var at: Array = p.pos()
	var r := Ships.radius(item())
	var flat := Vector2(p.vel.x, p.vel.z)
	var v := flat.length()
	var dir := flat / v if v > 0.5 else Vector2(-sin(p.yaw), -cos(p.yaw))
	var side := dir.orthogonal() * r * 0.8
	var reach := r + clampf(v * 2.6, 0.0, 260.0)
	var most := INF
	var climb := -INF
	var s := -r * 0.8
	while s <= reach:
		var hi := 0.0
		for k in [-1.0, 0.0, 1.0]: hi = maxf(hi, _top(int(floor(at[0] + dir.x * s + side.x * k)), int(floor(at[2] + dir.y * s + side.y * k))))
		var room := maxf(0.0, s - r)
		var rise: float = hi + HOVER + minf(3.0, v * 0.06) - p.l.y
		if rise > 0:
			climb = maxf(climb, rise / maxf(0.35, room / maxf(v, 1.0)))
			most = minf(most, maxf(2.0 if rise < 1.0 else 0.0, room * CLIMB * 0.8 / rise))
		else: climb = maxf(climb, rise * 1.1 - (room / maxf(v, 1.0)) * CLIMB) # how fast it may still come down
		s += maxf(2.0, reach / 36.0)
	climb = minf(climb, CLIMB)
	if p.vel.y < climb:
		warned = move_toward(warned, 1.0, dt * 4.0)
		p.vel.y = climb
		if nose and v > 12:
			var was: float = p.pitch
			p.pitch = move_toward(p.pitch, clampf(atan2(climb, v), -0.6, 0.7), 1.3 * dt)
			lifted = clampf(lifted + p.pitch - was, 0.0, 0.8)
		slide.y = maxf(slide.y, 0.0)
	if v > most:
		p.vel.x *= most / v
		p.vel.z *= most / v
		if nose: p.speed = minf(p.speed, maxf(most, p.speed - 90.0 * dt))

# ------------------------------------------------------------------ in space
func _space(v: Dictionary, dt: float) -> void:
	var here: Array = p.pos()
	var na := INF
	for q in Data.planets: if not Space.flat(q): na = minf(na, Space.altitude(q, here))
	var most := Space.ship_speed(v, na, true)
	for q in Data.planets: if Space.flat(q): most = minf(most, 95.0 + Space.outside(q, here) * 0.4)
	if p.c.get_node_or_null("part_jobs"): most = minf(most, p.c.get_node_or_null("part_jobs").cap()) # slow among the rocks of a meteor shower
	var way := _follow(dt)
	_throttle(dt, most, v)
	var want := Vector3(clampf(_key(KEY_SPACE) - _key(KEY_C) + _key(KEY_UP) - _key(KEY_DOWN), -1, 1) * 0.95 + stick.y * MOUSE_SPACE.y,
		clampf(_key(KEY_D) - _key(KEY_A) + _key(KEY_RIGHT) - _key(KEY_LEFT), -1, 1) * 1.05 + stick.x * MOUSE_SPACE.x, (_key(KEY_E) - _key(KEY_Q)) * 1.5) * float(v.get("agile", 1.0))
	if way != Vector3.ZERO:
		var d := Basis(aim).transposed() * way
		var off := Vector2(d.x, d.y).normalized() * minf(acos(clampf(-d.z, -1, 1)) * 2.0, 1.2) if Vector2(d.x, d.y).length() > 0.0005 else Vector2(0, 1.2 if d.z > 0 else 0.0)
		var u := Basis(aim).transposed() * Vector3.UP
		want = Vector3(off.y, off.x, clampf(atan2(u.x, u.y), -0.5, 0.5) if _straight and Vector2(u.x, u.y).length() > 0.2 else 0.0) # and arrives upright
	elif want.length() < 0.05: want += _course(here)
	rates = rates.lerp(want, 1.0 - exp(-lerpf(3.6, 8.0, clampf(stick.length() * 4.0, 0, 1)) * dt))
	aim = (aim * Quaternion(Vector3.UP, -rates.y * dt) * Quaternion(Vector3.RIGHT, rates.x * dt) * Quaternion(Vector3.BACK, -rates.z * dt)).normalized()
	p.roll = lerpf(p.roll, -rates.y * 0.6, 1.0 - exp(-4 * dt))
	p.q = (aim * Quaternion(Vector3.BACK, p.roll)).normalized()
	slide = slide.lerp(Vector2.ZERO, 1.0 - exp(-3 * dt))
	up = move_toward(up, 0.0, dt)
	gear = move_toward(gear, 0.0, dt * 0.7)
	warned = 0.0
	p.vel = Basis(aim) * Vector3.FORWARD * p.speed
	p.l += p.vel * dt
	p._borders()

## With the autopilot on: the direction to fly, in the ship's own frame of the world it is in. Zero without it.
func _follow(dt: float) -> Vector3:
	if not auto.on: return Vector3.ZERO
	var o := auto.steer(dt)
	_limit = o.most
	if p.view.body >= 0: # over a world the nose can't go straight up or down
		var flat := Vector2(o.dir.x, o.dir.z)
		var tilt := clampf(asin(clampf(o.dir.y, -1, 1)), NOSE_DOWN + 0.05, NOSE_UP - 0.05)
		if flat.length() < 0.01: flat = Vector2(-sin(p.yaw), -cos(p.yaw))
		flat = flat.normalized() * cos(tilt)
		o.dir = Vector3(flat.x, sin(tilt), flat.y)
	_off = (Basis(aim) * Vector3.FORWARD).dot(o.dir)
	_straight = _off > 0.97 or p.view.body >= 0 and not Space.flat(p.planet()) and p.pitch > 0.5
	return o.dir

## Flying almost straight at a place: hold the course to it, so nobody has to correct by hand.
func _course(here: Array) -> Vector3:
	if p.speed < 60: return Vector3.ZERO
	var inv := Basis(aim).transposed()
	for q in Data.planets:
		var d := inv * Space.diff(Space.POS[q.id], here)
		var dist := d.length()
		if d.z > 0 or (q.kind == "station" and dist > 400000.0): continue
		var off := Vector2(d.x, d.y).length() / dist
		var size: float = 0.0 if Space.flat(q) else float(q.radius) / dist
		if off < 0.12 + size * 0.3 and size < 0.5: return Vector3(d.y / dist, d.x / dist, 0) * 1.6
	return Vector3.ZERO

## What everyone else needs to draw the ship: turn, engines, boost, lifters, gear.
func attitude() -> Array: return [p.q.x, p.q.y, p.q.z, p.q.w, snappedf(push, 0.01), snappedf(boost, 0.01), snappedf(up, 0.01), snappedf(gear, 0.01)]
