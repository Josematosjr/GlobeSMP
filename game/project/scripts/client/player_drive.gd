class_name PlayerDrive
extends PlayerWalk
## At the controls: ships, rover and submersible, landing, and the seamless change between planet, space and station.

func board(id: String, is_pilot: bool) -> void:
	var s: Dictionary = c.ents.ships.get(id, {})
	if s.is_empty(): return
	var fresh := veh != id
	veh = id
	pilot = is_pilot
	fly = false
	if fresh:
		speed = 0.0
		landing = -1.0
		cruise = false
		q = Quaternion(s.q[0], s.q[1], s.q[2], s.q[3])
		_angles_from(Basis(q))
		drive_yaw = yaw
		if s.b != view.body: view.set_frame(s.b, s.pos)
		l = view.loc(s.pos)
		vel = Vector3.ZERO
		c.sfx.play("place", 0, 0.6)

func leave() -> void:
	veh = ""
	pilot = false
	pitch = clampf(pitch, -1.2, 1.2)
	vel = Vector3.ZERO
	peak = l.y

func exit_vehicle() -> void:
	if veh == "" or landing >= 0: return
	if view.body < 0:
		c.ui.tip("You can get out once you have landed.")
		return
	if not pilot:
		Net.act("exit", [])
		return
	var w := world()
	var floor_y := surface(l)
	if l.y - floor_y > 40:
		c.ui.tip("Fly lower to land.")
		return
	landing = 0.0
	speed = 0.0

func _drive(dt: float) -> void:
	var v := veh_info()
	if v.is_empty():
		leave()
		return
	if not pilot:
		var s: Dictionary = c.ents.ships[veh]
		if s.b != view.body: view.set_frame(s.b, s.pos)
		var t := view.loc(s.pos)
		l = t if l.distance_to(t) > 3000 else l.lerp(t, 1.0 - exp(-10 * dt))
		q = q.slerp(Quaternion(s.q[0], s.q[1], s.q[2], s.q[3]).normalized(), 1.0 - exp(-10 * dt))
		return
	match v.kind:
		"rover": _rover(v, dt)
		"submersible": _sub(v, dt)
		_: _ship(v, dt)
	var s: Dictionary = c.ents.ships[veh]
	s.b = view.body
	s.pos = pos()
	s.q = [q.x, q.y, q.z, q.w]
	s.thrust = absf(speed) / maxf(1.0, s.get("top", 90.0))

func _land(dt: float, half: float, h: float) -> void:
	landing += dt
	roll = lerpf(roll, 0, dt * 6)
	pitch = lerpf(pitch, 0, dt * 6)
	q = Quaternion(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch))
	var o := world().move(view.ox, view.oz, l, half, h, Vector3(0, -dt * (6 + landing * 26), 0))
	l = Vector3(o[0], maxf(o[1], surface(l) if landing > 3 else o[1]), o[2])
	if planet().get("liquid") and l.y < Space.SEA + 0.9 and liquid(l + Vector3(0, 0.3, 0)): l.y = Space.SEA + 0.9; o[4] = -1
	if o[4] < 0 or landing > 4:
		landing = -1.0
		send()
		# step out to the first free side
		for d in [Vector3(-3, 0.1, 0), Vector3(3, 0.1, 0), Vector3(0, 0.1, 5), Vector3(0, 0.1, -5), Vector3(-3, 1.1, 0), Vector3(3, 1.1, 0), Vector3(0, 3.2, 0)]:
			var p: Vector3 = l + Basis(Vector3.UP, yaw) * d
			if not world().overlaps(view.ox, view.oz, p, Game.HALF, Game.HEIGHT):
				Net.act("exit", view.absolute(p))
				return
		Net.act("exit", [])

func _ship(v: Dictionary, dt: float) -> void:
	var space := view.body < 0
	var station: bool = not space and planet().kind == "station"
	if landing >= 0:
		_land(dt, 1.5, 2.4)
		return
	var alt := l.y - Space.SEA
	var top: float
	var here := pos()
	if space:
		var near := {}
		var na := INF
		for p in Data.planets:
			if p.kind == "station": continue
			var d := Space.altitude(p, here)
			if d < na:
				na = d
				near = p
		top = Space.ship_speed(v, na, true)
		var sd := Space.dist(here, Space.POS.meridian)
		if sd < 60000: top = minf(top, maxf(45.0, (sd - 180.0) * 0.4))
	elif station: top = 45.0 + maxf(0.0, Space.dist(Space.to_space(planet(), here[0], here[1], here[2], 0), Space.POS.meridian) - 160.0) * 0.4
	else: top = Space.ship_speed(v, alt, false)
	var boost: bool = down(KEY_SHIFT) > 0 and v.get("boost", false)
	if boost: top *= 1.7
	c.ents.ships[veh].top = top
	var f := down(KEY_W) - down(KEY_S)
	if f < 0: cruise = false
	if cruise: f = 1.0
	var want := top * f if f >= 0 else -top * 0.25
	if f == 0 and speed > 0 and down(KEY_S) == 0: want = 0.0
	# Speed follows the limit closely when the limit drops, so arrivals are always smooth.
	var rate := 1.1 if absf(want) > absf(speed) else (2.4 if f != 0 or absf(speed) < top else 3.0)
	speed = lerpf(speed, want, 1.0 - exp(-rate * dt))
	if absf(speed) > top: speed = lerpf(speed, signf(speed) * top, 1.0 - exp(-4 * dt))
	var side := down(KEY_D) - down(KEY_A)
	var lift := down(KEY_SPACE) - down(KEY_C)
	var b: Basis
	if space:
		b = Basis(q)
		var tw := -side * dt * 1.6
		roll = lerpf(roll, 0, dt * 4)
		q = (q * Quaternion(Vector3.BACK, tw)).normalized()
		b = Basis(q)
	else:
		yaw -= side * dt * 1.3
		roll = lerpf(roll, clampf(-side * 0.5 + bank, -0.8, 0.8), 1.0 - exp(-4 * dt))
		b = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)
		q = q.slerp(Quaternion(b), 1.0 - exp(-14 * dt)).normalized()
		b = Basis(q)
	bank = lerpf(bank, 0, 1.0 - exp(-5 * dt))
	var mv := -b.z * speed + b.y * lift * clampf(top * 0.25, 9.0, 400.0)
	vel = mv
	var m := mv * dt
	if space: l += m
	elif l.y < 262 or station:
		var o := world().move(view.ox, view.oz, l, 1.5, 2.4, m)
		var n := Vector3(o[0], o[1], o[2])
		if o[3] != 0 or o[5] != 0 or (o[4] != 0 and absf(mv.y) > 25):
			if absf(speed) > 30:
				shake = 0.4
				c.sfx.play("stone", 2, 0.5)
			speed *= 0.4
		l = n
		if not station and planet().get("liquid"): l.y = maxf(l.y, Space.SEA + 0.9)
	else: l += m
	_borders()

## Seamless changes between planet, open space and station coordinates.
func _borders() -> void:
	var t := view.time
	if view.body >= 0:
		var pl := planet()
		var p := pos()
		if pl.kind == "station":
			if Space.dist(Space.to_space(pl, p[0], p[1], p[2], t), Space.POS.meridian) > 460: _to_space(pl, p)
			return
		if p[2] < 0 or p[2] > pl.depth: # over a pole and down the other side
			p[2] = -p[2] if p[2] < 0 else pl.depth * 2.0 - p[2]
			p[0] = fposmod(p[0] + pl.width / 2.0, pl.width)
			yaw += PI
			q = Quaternion(Vector3.UP, PI) * q
			view.set_frame(view.body, p)
			l = view.loc(p)
		if l.y > Space.TOP: _to_space(pl, pos())
		return
	var s := pos()
	if Space.dist(s, Space.POS.meridian) < 420:
		_to_body(Space.planet("meridian"), s)
		c.ui.tip("Meridian Station. Land on one of the round pads, then press [key:F].")
		return
	for pl in Data.planets:
		if pl.kind != "station" and Space.altitude(pl, s) < Space.TOP - Space.SEA - 150: 
			_to_body(pl, s)
			return

func _to_space(pl: Dictionary, p: Array) -> void:
	var b := Space.basis(pl, p[0], p[2], view.time)
	view.set_frame(-1, Space.to_space(pl, p[0], p[1], p[2], view.time))
	q = Quaternion((b * Basis(q)).orthonormalized())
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
	pitch = clampf(pitch, -1.5, 1.5)
	send()

func _rover(v: Dictionary, dt: float) -> void:
	var g: float = planet().gravity
	var f := down(KEY_W) - down(KEY_S)
	var turn := down(KEY_A) - down(KEY_D)
	var top := float(v.speed_mps)
	c.ents.ships[veh].top = top
	speed = lerpf(speed, f * top * (1.0 if f > 0 else 0.4), 1.0 - exp(-(1.6 if f != 0 else 2.6) * dt))
	drive_yaw += turn * dt * 1.9 * clampf(speed / 6.0, -1, 1)
	vel.y = maxf(vel.y - GRAVITY * g * dt, -50)
	if ground and down(KEY_SPACE) > 0: vel.y = 8.0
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
	if landing >= 0:
		landing = 5.0
		_land(dt, 1.0, 1.7)

func _sub(v: Dictionary, dt: float) -> void:
	var f := down(KEY_W) - down(KEY_S)
	var top := float(v.speed_mps) * (1.5 if down(KEY_SHIFT) > 0 else 1.0)
	c.ents.ships[veh].top = top
	var wet := liquid(l + Vector3(0, 0.5, 0))
	speed = lerpf(speed, f * top if wet else f * 2.0, 1.0 - exp(-1.8 * dt))
	drive_yaw = lerp_angle(drive_yaw, yaw, 1.0 - exp(-3 * dt))
	var b := Basis(Vector3.UP, drive_yaw) * Basis(Vector3.RIGHT, clampf(pitch, -1.0, 1.0) if wet else 0.0)
	var d := -b.z * speed
	if wet:
		vel.y = lerpf(vel.y, (down(KEY_SPACE) - down(KEY_C)) * 7.0 + (0.8 if speed < 1 and down(KEY_C) == 0 and not liquid(l + Vector3(0, 1.4, 0)) else 0.0), 1.0 - exp(-4 * dt))
	else: vel.y = maxf(vel.y - 20 * dt, -20)
	var o := world().move(view.ox, view.oz, l, 1.0, 1.7, (d + Vector3(0, vel.y, 0)) * dt)
	l = Vector3(o[0], o[1], o[2])
	if o[4] != 0: vel.y = 0
	q = q.slerp(Quaternion(b), 1.0 - exp(-6 * dt)).normalized()
	if landing >= 0:
		landing = 5.0
		_land(dt, 1.0, 1.7)

## Mouse movement at the controls. True when it was used up here.
func _drive_mouse(rel: Vector2, k: float) -> bool:
	if not pilot or veh_info().kind != "ship": return false
	var m := rel * k * 0.75
	m = m.limit_length(0.12)
	if view.body < 0: q = (q * Quaternion(Vector3.UP, -m.x) * Quaternion(Vector3.RIGHT, -m.y * c.opt.invert)).normalized()
	else:
		yaw -= m.x
		pitch = clampf(pitch - m.y * c.opt.invert, -1.5, 1.5)
		bank = clampf(bank - m.x * 2.2, -0.7, 0.7)
	return true

func _drive_key(k: Key) -> void:
	match k:
		KEY_F: exit_vehicle()
		KEY_V, KEY_F5: third = (third + 1) % 2
		KEY_R: if pilot: cruise = not cruise

## Where the camera is and how it is turned while in a vehicle.
func _drive_camera() -> Transform3D:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var e := eye()
	var kind: String = veh_info().get("kind", "ship")
	if (kind == "ship" and pilot) or view.body < 0: b = Basis(q)
	var big: float = {"ship_heron": 1.5, "ship_pelican": 1.7}.get(c.ents.ships.get(veh, {}).get("item", ""), 1.0)
	if third == 0:
		e = l + Basis(q) * Vector3(0, 1.95 * big if kind == "ship" else 1.75, -1.4 * big if kind == "ship" else -0.4)
	else:
		var back := 11.0 * big if kind == "ship" else 7.5
		var o := l + Basis(q).y * 1.2 + b.y * 2.8 * big
		var d := b.z * back
		if view.body >= 0 and l.y < 256:
			var hit := world().raycast(view.ox, view.oz, o, d.normalized(), back, false)
			if hit.has("dist"): d = d.normalized() * maxf(1.0, hit.dist - 0.4)
		e = o + d
	return Transform3D(b, e)

## Wider view with speed, in degrees.
func _drive_fov() -> float:
	return clampf(absf(speed) / maxf(1.0, c.ents.ships.get(veh, {}).get("top", 90.0)), 0, 1.7) * 9.0
