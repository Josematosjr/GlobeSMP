class_name Player
extends PlayerHands
## The local player. Movement runs here at once and is checked by the server; blocks change on screen
## immediately and are undone if the server disagrees. This file only joins the layers together.

func setup(client) -> void:
	c = client
	view = c.view
	avatar = Avatar.new()
	add_child(avatar)
	avatar.visible = false
	_setup_hands()
	_setup_drive()

var trapped := false ## in a cave or hole where digging is off: the screen offers a way out
var climb := 0.0 ## how long the key has been held
var trap_t := 0.0

func _climb_out(dt: float) -> void:
	trap_t -= dt
	if trap_t <= 0:
		trap_t = 0.5
		trapped = false
		if veh == "" and view.body >= 0 and planet().kind != "station" and not can_fly and world().is_loaded(int(floor(pos()[0])), int(floor(pos()[2]))):
			var p := pos()
			var x := int(floor(p[0]))
			var z := int(floor(p[2]))
			var s: PackedInt32Array = Data.sites.get(planet().id, PackedInt32Array())
			var by := -1
			for i in range(0, s.size(), 2):
				if absf(p[2] - s[i + 1]) < 48 and Vector2(Space.wrap_dx(planet(), p[0] - s[i]), p[2] - s[i + 1]).length() < 48: by = i
			var deep: bool = world().height_at(x, z, l.y) - l.y > 4.0 and not world().sky_open(x, int(l.y) + 2, z)
			trapped = (by >= 0 or c.ui.tut != null) and deep
			if by >= 0 and Vector2(Space.wrap_dx(planet(), p[0] - s[by]), p[2] - s[by + 1]).length() < 26: trapped = deep or world().height_at(x, z, l.y) - l.y > 2.5
			if not trapped and ground: trapped = Places.stuck(world(), view.body, p)
	climb = climb + dt if trapped and down(KEY_U) > 0 else 0.0
	if climb > 1.2:
		climb = 0.0
		trapped = false
		trap_t = 3.0
		Net.act("climb", [])
		c.sfx.play("place", 0, 0.7)

func step(dt: float) -> void:
	dt = minf(dt, 0.1)
	tap_w -= dt
	tap_space -= dt
	shake = maxf(0, shake - dt * 1.6)
	if veh != "": _drive(dt)
	elif sit.is_empty():
		var n := int(ceil(dt / 0.02))
		for i in n: _walk(dt / n)
	var s := view.recentre(l)
	l -= s
	if s != Vector3.ZERO: c.ents.shift(s)
	if view.body >= 0 and planet().kind != "station" and veh == "":
		var z := view.oz + l.z
		if z < 0.31 or z > planet().depth - 0.31: l.z = clampf(z, 0.31, planet().depth - 0.31) - view.oz
	_camera(dt)
	_aim(dt)
	_climb_out(dt)
	sent += dt
	if sent > 0.066:
		sent = 0.0
		send()

func mouse(rel: Vector2) -> void:
	var k: float = 0.0022 * c.opt.sens / (maxf(1.0, zoom) if veh == "" else 1.0)
	if veh != "" and _drive_mouse(rel, k): return
	yaw = wrapf(yaw - rel.x * k, -PI, PI)
	pitch = clampf(pitch - rel.y * k * c.opt.invert, -1.55, 1.55)

func _camera(dt: float) -> void:
	var t := _drive_camera() if veh != "" else _walk_camera(dt)
	var e := t.origin
	e.y -= smooth_y
	if shake > 0: e += Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * shake
	view.cam.transform = Transform3D(t.basis.orthonormalized(), e)
	fov_now = lerpf(fov_now, c.opt.fov + (_drive_fov() if veh != "" else _walk_fov()), 1.0 - exp(-7 * dt))
	view.cam.fov = fov_now if zoom == 1.0 else rad_to_deg(2.0 * atan(tan(deg_to_rad(fov_now) * 0.5) / zoom))
	view.underwater = view.body >= 0 and e.y < 256 and liquid(e)
	_body(dt)
	_hand(dt)
	_around(dt)

func key(k: Key) -> void:
	if veh != "": _drive_key(k)
	match k:
		KEY_F: if veh == "":
			var id: String = c.ents.nearest_ship(l, 8.0)
			if id != "": Net.act("board", [id])
		KEY_V, KEY_F5: if veh == "": third = (third + 1) % 3
		KEY_G: if veh == "": Net.act("recall", [])
		KEY_H:
			var id: String = veh if veh != "" else c.ents.nearest_ship(l, 8.0)
			if id != "": Net.act("hold", [id])
		KEY_P: if veh == "":
			var id: String = c.ents.nearest_ship(l, 8.0)
			if id != "": Net.act("pack", [id])
		KEY_W:
			if tap_w > 0 and not Controls.pad: sprinting = true
			tap_w = 0.28
		KEY_SPACE:
			if can_fly and veh == "":
				if tap_space > 0:
					fly = not fly
					vel.y = 0
				tap_space = 0.3
