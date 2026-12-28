class_name PlayerDrive
extends PlayerWalk
## At the controls: ships (flight.gd), rover and submersible, and the seamless change between planet, space
## and station. The camera is in chase.gd, what you see and hear around it in flight_fx.gd, cockpit.gd and flight_hud.gd.

var flight := Flight.new()
var chase := Chase.new()
var fx: FlightFx
var cabin: Cockpit
var dash: FlightHud
var steer := 0.0
var since := 0.0 ## seconds since getting in
var old_speed := 0.0
var felt := 0.0
var on_foot := 0 ## the view to go back to after getting out

func _setup_drive() -> void:
	flight.setup(self)
	chase.p = self
	fx = FlightFx.new()
	fx.setup(self)
	view.add_child(fx)
	cabin = Cockpit.new()
	cabin.setup(self)
	view.add_child(cabin)
	dash = FlightHud.new()
	dash.setup(self)

func board(id: String, is_pilot: bool, air := false) -> void:
	var s: Dictionary = c.ents.ships.get(id, {})
	if s.is_empty(): return
	var fresh := veh != id
	if veh == "":
		on_foot = third
		c.cine.queue.clear() # no discovery shots while at the controls
		if c.cine.mode == "discover": c.cine.input()
	if veh != id:
		on_deck = false
		bench = -1
	veh = id
	pilot = is_pilot
	fly = false
	if fresh:
		third = 1
		speed = 0.0
		cruise = false
		since = 0.0
		felt = 0.0
		steer = 0.0
		smooth_y = 0.0
		q = Quaternion(s.q[0], s.q[1], s.q[2], s.q[3]).normalized()
		_angles_from(Basis(q))
		drive_yaw = yaw
		if s.b != view.body: view.set_frame(s.b, s.pos)
		l = view.loc(s.pos)
		vel = Vector3.ZERO
		chase.reset()
		c.sfx.play("place", 0, 0.6)
	if fresh or is_pilot: flight.enter(air)

func leave() -> void:
	on_deck = false
	bench = -1
	if veh != "":
		yaw = atan2(view.cam.basis.z.x, view.cam.basis.z.z)
		third = on_foot
	veh = ""
	pilot = false
	pitch = 0.0
	roll = 0.0
	speed = 0.0
	landing = -1.0
	vel = Vector3.ZERO
	peak = l.y
	flight.mode = Flight.GROUND

## F: get out, or land first.
func exit_vehicle() -> void:
	if on_deck: return
	if veh == "": return
	if view.body < 0:
		c.ui.tip("Land on a planet or at the station to get out.")
		return
	if not pilot:
		Net.act("exit", [])
		return
	if flight.guest: return c.part("ride").stop()
	if veh_info().get("kind", "") == "ship":
		if flight.mode == Flight.FLY: flight.land()
		elif flight.mode == Flight.GROUND: step_out()
	else: step_out()

## Out of the craft to the first free place beside it.
func step_out() -> void:
	if veh_info().get("kind", "") == "hover": # down onto what it hovers over
		l.y = minf(l.y, _below(l) + 0.02) if l.y - _below(l) < 2.5 else l.y
		vel = Vector3.ZERO
	var s := Ships.spec(c.ents.ships[veh].item)
	var w := world()
	send()
	var swims: bool = Pads.WET.has(c.ents.ships[veh].item)
	for dry in ([true, false] if swims else [false]): # onto land where there is any
		for d in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			if not swims: break
			for y in [1.1, 0.1, 2.1] if dry else [0.4]:
				var p: Vector3 = l + Basis(Vector3.UP, drive_yaw) * Vector3(d.x * (s.half + (1.4 if dry else 0.7)), y, d.y * s.long * 0.8)
				if not w.overlaps(view.ox, view.oz, p, Game.HALF, Game.HEIGHT) and (w.overlaps(view.ox, view.oz, p + Vector3(0, -1.2, 0), Game.HALF, 1.0) if dry else liquid(p)): return _exit(view.absolute(p))
	for d in ([Vector2(1, 0), Vector2(1, 1), Vector2(1, -1)] if on_deck else []) + [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, 1)]: # the door of a room is on the right
		for y in [0.1, 1.1, 2.1, -0.9, -1.9, 3.1]:
			var p: Vector3 = l + Basis(Vector3.UP, yaw if veh_info().kind == "ship" else drive_yaw) * Vector3(d.x * (s.half * 0.75 + 0.9), y, d.y * (s.long + 0.9))
			if not w.overlaps(view.ox, view.oz, p, Game.HALF, Game.HEIGHT) and (y > 3 or w.overlaps(view.ox, view.oz, p + Vector3(0, -1.2, 0), Game.HALF, 1.0) or liquid(p)):
				_exit(view.absolute(p))
				return
	_exit(view.absolute(l + Vector3(0, s.high + 0.2, 0)))
func _exit(at: Array) -> void: Net.act("deck" if on_deck else "exit", (['out'] if on_deck else []) + at)

# ------------------------------------------------------------------ the room inside
## Up from the seat, or in through the door.
func walk_in(at: Vector3, yaw_: float) -> void:
	on_deck = true
	bench = -1
	deck = at
	head = Vector2(yaw_, 0.0)
	vel_deck = Vector3.ZERO
	third = 0
	flight.stick = Vector2.ZERO
	cruise = false
	send()

func sit_down() -> void:
	if not on_deck: return
	on_deck = false
	bench = -1
	third = 0
	since = 0.0
	chase.reset()
	send()

## Into a seat of the room, and up again.
func take_seat(i: int) -> void:
	var at: Array = Deck.seats(c.ents.ships[veh].item)[i]
	bench = i
	deck = at[0]
	head = Vector2(at[1], 0.0)
	vel_deck = Vector3.ZERO
	rested = 0.0
	send()
func get_up() -> void:
	if bench < 0: return
	var to: Vector3 = Deck.seats(c.ents.ships[veh].item)[bench][2]
	Net.act("deck", ["stand"])
	_lift = deck.y + Deck.SITS - to.y - Deck.EYE
	bench = -1
	deck = to
	third = 0
	send()

const PACE := 3.1
var rested := 0.0 ## seconds in the seat: the keys that led here don't lift them up again
var _lift := 0.0 ## a step the eyes still have to climb
var _tread := 0.0
func _walk_deck(dt: float) -> void:
	if bench >= 0:
		rested += dt
		_lift = lerpf(_lift, 0.0, 1.0 - exp(-11.0 * dt))
		if rested > 0.35 and c.playing() and [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SPACE].any(func(k): return Controls.down(k) > 0.3): get_up()
		return
	var item: String = c.ents.ships[veh].item
	var key := func(k: Key) -> float: return Controls.down(k) if c.playing() else 0.0
	var way := Vector2(key.call(KEY_D) - key.call(KEY_A), key.call(KEY_S) - key.call(KEY_W)).limit_length(1.0)
	var go := Basis(Vector3.UP, head.x) * Vector3(way.x, 0, way.y) * PACE * (1.45 if key.call(KEY_SHIFT) > 0 else 1.0)
	var was := deck
	var n := ceili(dt / 0.02)
	for i in n:
		var t := dt / n
		vel_deck = Vector3(lerpf(vel_deck.x, go.x, 1.0 - exp(-13.0 * t)), vel_deck.y - 20.0 * t, lerpf(vel_deck.z, go.z, 1.0 - exp(-13.0 * t)))
		var o := Deck.move(item, deck, vel_deck * t)
		if o[1] or vel_deck.y < 0.0 and absf(o[0].y - deck.y) < 0.0005: vel_deck.y = 4.6 if key.call(KEY_SPACE) > 0 and o[1] else 0.0
		if o[2] > 0.0: _lift -= o[0].y - deck.y
		deck = o[0]
	_lift = lerpf(_lift, 0.0, 1.0 - exp(-11.0 * dt))
	var far := Vector2(deck.x - was.x, deck.z - was.z).length()
	bob += far
	_tread += far
	_amp = lerpf(_amp, clampf(far / maxf(dt, 0.001) / PACE, 0.0, 1.0), 1.0 - exp(-7.0 * dt))
	if _tread > 1.5:
		_tread = 0.0
		c.sfx.play("wood" if deck.z < 1.4 and deck.y < 2.0 else "stone", -19, 0.7)

func _deck_camera() -> Transform3D:
	var b := Basis(q)
	var look := Basis(Vector3.UP, head.x) * Basis(Vector3.RIGHT, head.y)
	var e := deck + Vector3(0, (Deck.EYE if bench < 0 else Deck.SITS) + _lift, 0)
	if c.opt.bob and bench < 0:
		var a := bob * 1.75
		e += look.x * sin(a) * 0.022 * _amp + Vector3.UP * (0.5 - absf(cos(a))) * 0.03 * _amp
	return Transform3D(b * look, l + b * e)

func _drive(dt: float) -> void:
	var v := veh_info()
	if v.is_empty():
		leave()
		return
	if on_deck: _walk_deck(dt)
	since += dt
	if not pilot:
		var s: Dictionary = c.ents.ships[veh]
		if s.b != view.body: view.set_frame(s.b, s.pos)
		var was := l
		var t := view.loc(s.pos)
		l = t if l.distance_to(t) > 3000 else l.lerp(t, 1.0 - exp(-10 * dt))
		vel = vel.lerp((l - was) / maxf(dt, 0.001), 1.0 - exp(-4 * dt))
		speed = vel.length()
		q = q.slerp(Quaternion(s.q[0], s.q[1], s.q[2], s.q[3]).normalized(), 1.0 - exp(-10 * dt))
		_angles_from(Basis(q))
		if s.q.size() > 7:
			flight.push = s.q[4]; flight.boost = s.q[5]; flight.up = s.q[6]; flight.gear = s.q[7]
		return
	old_speed = speed
	match v.kind:
		"rover": _rover(v, dt)
		"submersible": _sub(v, dt)
		"hover": _hover(v, dt)
		"boat": _boat(v, dt)
		_: flight.step(v, dt)
	felt = flight.felt() if v.kind == "ship" else lerpf(felt, clampf((speed - old_speed) / maxf(dt, 0.001) / 14.0, -1, 1), 1.0 - exp(-6 * dt))
	var s: Dictionary = c.ents.ships[veh]
	s.b = view.body
	s.pos = pos()
	s.q = attitude()

func attitude() -> Array:
	var kind: String = veh_info().get("kind", "")
	if kind == "ship": return flight.attitude()
	if kind == "boat":
		var aim: Vector2 = c.part("boat").turned
		return [q.x, q.y, q.z, q.w, clampf(absf(speed) / 24.0, 0.0, 1.0), 0.0, snappedf(aim.x / PI, 0.004), snappedf(aim.y, 0.01)]
	if kind == "hover": return [q.x, q.y, q.z, q.w, snappedf(hover.x, 0.01), snappedf(hover.y, 0.01), 0.25, 1.0]
	return [q.x, q.y, q.z, q.w, clampf(absf(speed) / 12.0, 0, 1), 0.0, 0.0, 1.0]

## Seamless changes between planet, open space and station coordinates.
func _borders() -> void:
	var t := view.time
	if view.body >= 0:
		var pl := planet()
		var p := pos()
		if Space.flat(pl):
			if Space.outside(pl, Space.to_space(pl, p[0], p[1], p[2], t)) > 80.0: _to_space(pl, p)
			return
		if p[2] < 0 or p[2] > pl.depth: # over a pole and down the other side
			p[2] = -p[2] if p[2] < 0 else pl.depth * 2.0 - p[2]
			p[0] = fposmod(p[0] + pl.width / 2.0, pl.width)
			yaw += PI
			q = Quaternion(Vector3.UP, PI) * q
			chase.turn(Basis(Vector3.UP, PI))
			view.set_frame(view.body, p)
			l = view.loc(p)
		if l.y > Space.TOP: _to_space(pl, pos())
		return
	var s := pos()
	for pl in Data.planets:
		if Space.flat(pl) and Space.outside(pl, s) <= 0.0:
			_to_body(pl, s)
			c.ui.tip("Welcome to %s." % pl.name if pl.kind == "station" else "%s. %s." % [pl.name, pl.rarity])
			return
		if not Space.flat(pl) and Space.altitude(pl, s) < Space.TOP - Space.SEA - 150: 
			_to_body(pl, s)
			return

func _to_space(pl: Dictionary, p: Array) -> void:
	var b := Space.basis(pl, p[0], p[2], view.time)
	view.set_frame(-1, Space.to_space(pl, p[0], p[1], p[2], view.time))
	q = Quaternion((b * Basis(q)).orthonormalized())
	flight.aim = q
	roll = 0.0
	flight.slide = Vector2.ZERO
	chase.turn(b)
	l = Vector3.ZERO
	send()

func _to_body(pl: Dictionary, s: Array) -> void:
	var p := Space.to_flat(pl, s, view.time)
	var b := Space.basis(pl, p[0], p[2], view.time)
	var lb := (b.transposed() * Basis(q)).orthonormalized()
	view.set_frame(pl.index, p)
	l = view.loc(p)
	q = Quaternion(lb)
	_angles_from(lb)
	chase.turn(b.transposed())
	send()

func _rover(v: Dictionary, dt: float) -> void:
	var g: float = planet().gravity
	var f := down(KEY_W) - down(KEY_S)
	var turn := down(KEY_A) - down(KEY_D)
	var top := float(v.speed_mps)
	c.ents.ships[veh].top = top
	if down(KEY_SHIFT) > 0: top *= 1.35
	speed = lerpf(speed, f * top * (1.0 if f > 0 else 0.4), 1.0 - exp(-(1.3 if f != 0 else 1.8) * dt))
	steer = lerpf(steer, turn, 1.0 - exp(-7 * dt))
	drive_yaw += steer * dt * 1.7 * clampf(speed / 6.0, -1, 1)
	vel.y = maxf(vel.y - GRAVITY * g * dt, -50)
	if ground and down(KEY_SPACE) > 0: vel.y = 8.0
	yaw = drive_yaw
	var d := Basis(Vector3.UP, drive_yaw) * Vector3(0, 0, -speed)
	var w := world()
	var m := Vector3(d.x, vel.y, d.z) * dt
	var o := w.move(view.ox, view.oz, l, 1.0, 1.7, m)
	if (o[3] != 0 or o[5] != 0) and ground: # climb single blocks
		var u := w.move(view.ox, view.oz, l, 1.0, 1.7, Vector3(0, 1.05, 0))
		var o2 := w.move(view.ox, view.oz, Vector3(u[0], u[1], u[2]), 1.0, 1.7, Vector3(m.x, 0, m.z))
		if Vector2(o2[0] - l.x, o2[2] - l.z).length() > Vector2(o[0] - l.x, o[2] - l.z).length() + 0.001:
			smooth_y += u[1] - l.y
			o = o2
		else: speed *= 0.5
	l = Vector3(o[0], o[1], o[2])
	ground = o[4] < 0
	if o[4] != 0: vel.y = 0
	if liquid(l + Vector3(0, 0.4, 0)): vel.y = lerpf(vel.y, 2.5, dt * 8)
	smooth_y = lerpf(smooth_y, 0, 1.0 - exp(-12 * dt))
	var h0 := surface(l + Basis(Vector3.UP, drive_yaw) * Vector3(0, 0.6, -1.3))
	var h1 := surface(l + Basis(Vector3.UP, drive_yaw) * Vector3(0, 0.6, 1.3))
	var tilt := clampf(atan2(h0 - h1, 2.6), -0.6, 0.6) if ground else 0.0
	q = q.slerp(Quaternion(Basis(Vector3.UP, drive_yaw) * Basis(Vector3.RIGHT, tilt)), 1.0 - exp(-9 * dt)).normalized()

var hover := Vector2.ZERO ## how hard the fans and the boost of the hovercraft work
const FLOAT := 0.62 ## how high it hovers

## Top of the land or water under a point, up to a step above it.
func _below(p: Vector3) -> float:
	var hit := world().raycast(view.ox, view.oz, p + Vector3(0, 1.7, 0), Vector3.DOWN, 40.0, true)
	if not hit.has("y"): return -INF
	return hit.y + (0.9 if Data.watery(hit.id) else 1.0)

## Rides on air over land and water, climbs steps by itself and slides a little in turns.
func _hover(v: Dictionary, dt: float) -> void:
	var f := down(KEY_W) - down(KEY_S)
	var fast := down(KEY_SHIFT) > 0 and f > 0
	var top := float(v.speed_mps) * (1.55 if fast else 1.0)
	c.ents.ships[veh].top = top
	steer = lerpf(steer, down(KEY_A) - down(KEY_D), 1.0 - exp(-5.5 * dt))
	drive_yaw += steer * dt * lerpf(1.9, 1.35, clampf(absf(speed) / 30.0, 0, 1))
	yaw = drive_yaw
	var b := Basis(Vector3.UP, drive_yaw)
	var on := -b.z.dot(vel)
	var side := b.x.dot(vel)
	on = lerpf(on, f * top * (1.0 if f > 0 else 0.35), 1.0 - exp(-(1.2 if f != 0 else 0.7) * dt))
	side *= exp(-2.3 * dt) # it drifts
	hover = hover.lerp(Vector2(absf(f) * 0.6 + 0.1, float(fast)), 1.0 - exp(-4 * dt))
	# the highest ground under it and a little ahead, but no walls
	var way := (-b.z * signf(on)) if absf(on) > 0.5 else -b.z
	var deck := -INF
	var ends := [0.0, 0.0]
	for q in [Vector3.ZERO, b.x * 1.1, -b.x * 1.1, -b.z * 1.9, b.z * 1.9, way * (2.4 + absf(on) * 0.12), way * (2.4 + absf(on) * 0.24)]:
		var h := _below(l + q)
		if h - l.y < 1.65: deck = maxf(deck, h)
	for i in 2: ends[i] = _below(l + b.z * [-1.9, 1.9][i])
	var want := deck + FLOAT
	if l.y < want + 0.9: # the cushion carries it
		vel.y += ((want - l.y) * 42.0 - vel.y * 9.0) * minf(dt, 0.03)
		if down(KEY_SPACE) > 0 and vel.y < 4.0 and l.y < want + 0.35: vel.y = 9.5
	else: vel.y = maxf(vel.y - 17.0 * float(planet().gravity) * dt, -32.0)
	var flat := -b.z * on + b.x * side
	var m := Vector3(flat.x, vel.y, flat.z) * dt
	var w := world()
	var o := w.move(view.ox, view.oz, l, 1.0, 1.6, m)
	if o[3] != 0 or o[5] != 0: # a step it didn't see in time
		var u := w.move(view.ox, view.oz, l, 1.0, 1.6, Vector3(0, 1.1, 0))
		var o2 := w.move(view.ox, view.oz, Vector3(u[0], u[1], u[2]), 1.0, 1.6, Vector3(m.x, 0, m.z))
		if Vector2(o2[0] - l.x, o2[2] - l.z).length() > Vector2(o[0] - l.x, o[2] - l.z).length() + 0.001:
			smooth_y += u[1] - l.y
			o = o2
		else:
			on *= exp(-9.0 * dt)
			side *= exp(-9.0 * dt)
			if absf(on) > 14.0:
				shake = maxf(shake, 0.12)
				c.sfx.play("stone", -6, 0.6)
	l = Vector3(o[0], o[1], o[2])
	if o[4] != 0: vel.y = 0.0
	flat = -b.z * on + b.x * side
	vel = Vector3(flat.x, vel.y, flat.z)
	speed = on
	smooth_y = lerpf(smooth_y, 0, 1.0 - exp(-10 * dt))
	var slope := clampf(atan2(ends[0] - ends[1], 3.8), -0.45, 0.45) if ends[0] > l.y - 4.0 and ends[1] > l.y - 4.0 else 0.0
	pitch = lerpf(pitch, slope - felt * 0.07, 1.0 - exp(-6 * dt))
	roll = lerpf(roll, steer * 0.2 * clampf(absf(on) / 12.0, 0.15, 1.0) + sin(Time.get_ticks_msec() * 0.0017) * 0.012, 1.0 - exp(-5 * dt))
	q = Quaternion(b * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)).normalized()

func _sub(v: Dictionary, dt: float) -> void:
	var f := down(KEY_W) - down(KEY_S)
	var top := float(v.speed_mps) * (1.5 if down(KEY_SHIFT) > 0 else 1.0)
	c.ents.ships[veh].top = top
	var wet := liquid(l + Vector3(0, 0.5, 0))
	var under := liquid(l + Vector3(0, 2.2, 0))
	speed = lerpf(speed, f * top * (1.0 if f > 0 else 0.5) if wet else f * 2.0, 1.0 - exp(-1.3 * dt))
	steer = lerpf(steer, down(KEY_A) - down(KEY_D), 1.0 - exp(-3.5 * dt))
	drive_yaw += steer * dt * 0.95
	yaw = drive_yaw
	if wet:
		var want := (down(KEY_SPACE) if under else 0.0) * 7.0 - down(KEY_C) * 7.0
		if not under and down(KEY_C) == 0: want = 1.2 if liquid(l + Vector3(0, 1.4, 0)) else 0.0 # floats with its back out of the water
		vel.y = lerpf(vel.y, want, 1.0 - exp(-2.2 * dt))
	else: vel.y = maxf(vel.y - 20 * dt, -20)
	var d := Basis(Vector3.UP, drive_yaw) * Vector3(0, 0, -speed)
	var o := world().move(view.ox, view.oz, l, 1.0, 1.7, (d + Vector3(0, vel.y, 0)) * dt)
	if (o[3] != 0 or o[5] != 0) and wet: speed *= exp(-5 * dt)
	l = Vector3(o[0], o[1], o[2])
	if o[4] != 0: vel.y = 0
	vel.x = d.x
	vel.z = d.z
	pitch = lerpf(pitch, clampf(atan2(vel.y, 9.0 + absf(speed) * 0.3), -0.5, 0.5) if wet else 0.0, 1.0 - exp(-3 * dt))
	roll = lerpf(roll, steer * 0.22 * clampf(speed / 6.0, 0, 1), 1.0 - exp(-3 * dt))
	q = Quaternion(Basis(Vector3.UP, drive_yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)).normalized()

const PROBES := [[0.0, 1.0], [-2.9, 0.55], [2.6, 0.95]] ## along the boat: where it may touch something, and how wide it is there
## Rides on the water: the bow comes up as it gets going, it leans into turns and slides a little. On land it only scrapes along.
func _boat(v: Dictionary, dt: float) -> void:
	var f := down(KEY_W) - down(KEY_S)
	var top := float(v.speed_mps) * (1.3 if down(KEY_SHIFT) > 0 and f > 0 else 1.0)
	c.ents.ships[veh].top = top
	var w := world()
	var level := _below(l)
	var wet := liquid(Vector3(l.x, level - 0.5, l.z)) and l.y < level + 0.6
	if not wet: top = 2.0
	var on := -Basis(Vector3.UP, drive_yaw).z.dot(vel)
	var side := Basis(Vector3.UP, drive_yaw).x.dot(vel)
	steer = lerpf(steer, down(KEY_A) - down(KEY_D), 1.0 - exp(-4.5 * dt))
	var turned := drive_yaw + steer * dt * float(v.get("agile", 1.0)) * lerpf(0.25, 1.25, clampf(absf(on) / 9.0, 0.0, 1.0)) * lerpf(1.0, 0.72, clampf(absf(on) / 32.0, 0.0, 1.0)) * (-1.0 if on < -0.5 else 1.0)
	var free := true
	for q: Array in PROBES.slice(1): # neither end turns into something
		var was: Vector3 = l + Basis(Vector3.UP, drive_yaw).z * q[0] + Vector3(0, 0.15, 0)
		var now: Vector3 = l + Basis(Vector3.UP, turned).z * q[0] + Vector3(0, 0.15, 0)
		if w.overlaps(view.ox, view.oz, now, q[1], 1.2) and not w.overlaps(view.ox, view.oz, was, q[1], 1.2): free = false
	if free: drive_yaw = turned
	else: steer *= 0.6
	yaw = drive_yaw
	var b := Basis(Vector3.UP, drive_yaw)
	on = lerpf(on, f * top * (1.0 if f > 0 else 0.3), 1.0 - exp(-(0.75 if f != 0 and wet else (0.55 if wet else 4.0)) * dt))
	side *= exp(-(1.9 if wet else 8.0) * dt)
	var plane := smoothstep(4.0, 17.0, absf(on)) if wet else 0.0
	var t := Time.get_ticks_msec() * 0.001
	pitch = lerpf(pitch, felt * 0.11 + plane * 0.05 + sin(t * 1.3) * 0.012 + sin(t * 9.0) * 0.007 * plane if wet else 0.0, 1.0 - exp(-4.0 * dt))
	roll = lerpf(roll, (steer * 0.3 * clampf(absf(on) / 14.0, 0.0, 1.0) + sin(t * 0.9 + 1.0) * 0.02) if wet else 0.05, 1.0 - exp(-3.5 * dt))
	if wet: # as deep as it lies, and higher where the deck would dip under
		var want := level - BoatShape.DRAFT + absf(pitch) * 1.9 + absf(roll) * 0.75 + sin(t * 1.7) * 0.025
		vel.y += ((want - l.y) * 34.0 - vel.y * 8.5) * minf(dt, 0.03)
	else: vel.y = maxf(vel.y - 17.0 * float(planet().gravity) * dt, -32.0)
	var m := (-b.z * on + b.x * side) * dt
	var cut := Vector3.ONE
	for q: Array in PROBES:
		var at: Vector3 = l + b.z * q[0] + Vector3(0, 0.15, 0)
		if w.overlaps(view.ox, view.oz, at, q[1], 1.2): # caught on something: only the way out is open
			if m.dot(b.z) * signf(q[0]) > 0.0: cut = Vector3.ZERO
			continue
		var o := w.move(view.ox, view.oz, at, q[1], 1.2, Vector3(m.x, 0, m.z))
		for a in [0, 2]: if absf(m[a]) > 1e-5: cut[a] = minf(cut[a], clampf((o[a] - at[a]) / m[a], 0.0, 1.0))
	if minf(cut.x, cut.z) < 0.9:
		if absf(on) > 9.0:
			shake = maxf(shake, 0.12)
			c.sfx.play("wood", -4, 0.6)
		on *= exp(-7.0 * dt)
		side *= exp(-7.0 * dt)
	var o := w.move(view.ox, view.oz, l + Vector3(m.x * cut.x, 0, m.z * cut.z), 0.9, 1.4, Vector3(0, vel.y * dt, 0))
	l = Vector3(o[0], o[1], o[2])
	if o[4] != 0: vel.y = 0.0
	var flat := -b.z * on + b.x * side
	vel = Vector3(flat.x, vel.y, flat.z)
	speed = on
	q = Quaternion(b * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)).normalized()

## Mouse movement at the controls. Always used up here: with the right button held it looks around, otherwise it turns the ship.
func _drive_mouse(rel: Vector2, k: float) -> bool:
	if on_deck and third == 0:
		head = Vector2(wrapf(head.x - rel.x * k, -PI, PI), clampf(head.y - rel.y * k * c.opt.invert, -1.5, 1.5))
		if bench >= 0: head.x = wrapf(_bench_yaw() + clampf(angle_difference(_bench_yaw(), head.x), -2.0, 2.0), -PI, PI)
		return true
	if on_deck or Controls.pad or chase.dragging() or not pilot or veh_info().kind != "ship" or flight.auto.on or flight.guest: chase.drag(rel, k)
	elif flight.mode == Flight.FLY: flight.stick = (flight.stick + Vector2(rel.x, -rel.y * c.opt.invert) * k * float(c.opt.ship_sens) * (2.5 if view.body < 0 else 1.7)).limit_length(1.0)
	return true

func _drive_key(k: Key) -> void:
	if on_deck: return
	match k:
		KEY_F: exit_vehicle()
		KEY_V, KEY_F5:
			third = (third + 1) % 2
			chase.reset()
		KEY_R: if pilot and not flight.guest and flight.mode == Flight.FLY: flight.auto.press()

## Where the camera is and how it is turned while in a vehicle.
func _drive_camera() -> Transform3D:
	if on_deck and third == 0: return _deck_camera()
	var dt := minf(get_process_delta_time(), 0.1)
	var s := Ships.spec(c.ents.ships[veh].item) if c.ents.ships.has(veh) else Ships.SPEC.ship_wren
	var ship: bool = veh_info().get("kind", "ship") == "ship"
	var hold: bool = not ship and (absf(speed) < 0.5 or chase.idle < 4.0 and c.part("boat").armed()) or ship and flight.mode == Flight.GROUND
	return chase.step(dt, s, flight.rates if ship else Vector3(0, -steer * 0.4, 0), felt, flight.boost if ship else 0.0, hold, -0.17 if ship else -0.2)

## Wider view with speed, in degrees.
func _drive_fov() -> float:
	if on_deck: return 0.0
	var wide := clampf(absf(speed) / maxf(1.0, c.ents.ships.get(veh, {}).get("top", 90.0)), 0, 1.0) * 5.0 + maxf(0.0, felt) * 8.0 + flight.boost * 6.0 + fx.warp * 13.0
	return wide * (0.3 if third == 0 else 1.0) # the cabin keeps its shape

## Frame hook, after the camera is set: everything around the pilot.
func _around(dt: float) -> void:
	fx.step(dt)
	cabin.step(dt)
	dash.step(dt)
