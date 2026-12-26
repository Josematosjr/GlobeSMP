class_name Player
extends Node3D
## The local player: walking, swimming, flying, mining, building and piloting. Movement runs here at once
## and is checked by the server; blocks change on screen immediately and are undone if the server disagrees.

const WALK := 4.4
const SPRINT := 6.0
const SNEAK := 1.5
const GRAVITY := 27.0
const JUMP := 8.35

var c ## the client
var view: View
var l := Vector3.ZERO ## feet, in the view's frame
var vel := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var ground := false
var fly := false
var can_fly := false
var in_water := false
var head_wet := false
var peak := 0.0
var slot := 0
var third := 0 ## 0 eyes, 1 behind, 2 in front
var veh := "" ## ship id
var pilot := false
var q := Quaternion.IDENTITY ## vehicle attitude in the current frame
var speed := 0.0
var roll := 0.0
var cruise := false
var seq := 0
var dig := 0.0
var dig_at := Vector3i(0, -99, 0)
var wait := 0.0
var use_wait := 0.0
var hit_wait := 0.0
var target := {}
var aim_ent := {}
var stepped := 0.0
var bob := 0.0
var tap_w := 0.0
var tap_space := 0.0
var sprinting := false
var avatar: Avatar
var hand: Node3D
var hand_id := "?"
var hand_swing := 0.0
var outline: MeshInstance3D
var crack: MeshInstance3D
var cracks: Array = []
var sent := 0.0
var landing := -1.0
var shake := 0.0
var fov_now := 75.0
var smooth_y := 0.0
var pos_ok := false

func setup(client) -> void:
	c = client
	view = c.view
	avatar = Avatar.new()
	add_child(avatar)
	avatar.visible = false
	hand = Node3D.new()
	view.cam.add_child(hand)
	outline = MeshInstance3D.new()
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in 12:
		var a := i % 4
		var u := Vector2(a & 1, a >> 1)
		var p := [Vector3(0, u.x, u.y), Vector3(u.x, 0, u.y), Vector3(u.x, u.y, 0)][i / 4] as Vector3
		var d := [Vector3.RIGHT, Vector3.UP, Vector3.BACK][i / 4] as Vector3
		im.surface_add_vertex(p)
		im.surface_add_vertex(p + d)
	im.surface_end()
	outline.mesh = im
	var om := StandardMaterial3D.new()
	om.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	om.albedo_color = Color(0, 0, 0, 0.55)
	om.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outline.material_override = om
	add_child(outline)
	crack = MeshInstance3D.new()
	crack.mesh = BoxMesh.new()
	for t in Tex.cracks():
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.albedo_texture = t
		m.uv1_scale = Vector3(3, 2, 1)
		cracks.append(m)
	add_child(crack)
	outline.visible = false
	crack.visible = false

func world() -> GlobeWorld: return view.here()
func planet() -> Dictionary: return Data.planets[view.body] if view.body >= 0 else {}
func pos() -> Array: return view.absolute(l)
func eye() -> Vector3: return l + Vector3(0, Game.EYE - (0.2 if crouching() else 0.0), 0)
func crouching() -> bool: return veh == "" and not fly and Input.is_physical_key_pressed(KEY_SHIFT) and c.playing()
func look() -> Vector3: return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
func held() -> Dictionary:
	var s = c.inv[slot] if c.inv.size() > slot else null
	return Data.item(s[0]) if s else {}
func veh_info() -> Dictionary:
	return Data.item(c.ents.ships[veh].item).vehicle if veh != "" and c.ents.ships.has(veh) else {}

func place_at(b: int, p: Array) -> void:
	view.set_frame(b, p)
	l = view.loc(p)
	vel = Vector3.ZERO
	peak = l.y
	smooth_y = 0.0
	pos_ok = true

func down(k: Key) -> float: return 1.0 if c.playing() and Input.is_physical_key_pressed(k) else 0.0

# ------------------------------------------------------------------ frame
func step(dt: float) -> void:
	dt = minf(dt, 0.1)
	wait -= dt
	use_wait -= dt
	hit_wait -= dt
	tap_w -= dt
	tap_space -= dt
	hand_swing = maxf(0, hand_swing - dt * 4.5)
	shake = maxf(0, shake - dt * 1.6)
	if veh != "": _drive(dt)
	else:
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
	sent += dt
	if sent > 0.066:
		sent = 0.0
		send()

func send() -> void:
	var p := pos()
	if view.body >= 0 and planet().kind != "station": p[0] = fposmod(p[0], planet().width)
	var a := [seq, view.body, p[0], p[1], p[2], yaw, pitch, anim(), slot]
	if veh != "": a.append([q.x, q.y, q.z, q.w])
	Net.send_state(a)

func anim() -> int:
	if veh != "": return 4
	if in_water and not ground: return 3
	var h := Vector2(vel.x, vel.z).length()
	return 0 if h < 0.4 else (2 if h > 5.0 else 1)

# ------------------------------------------------------------------ on foot
func _walk(dt: float) -> void:
	var w := world()
	if w == null: return
	var pl := planet()
	var g: float = pl.gravity
	var ix := view.ox + int(floor(l.x))
	var iz := view.oz + int(floor(l.z))
	var ready := l.y > 256 or w.is_loaded(ix, iz)
	if not ready:
		vel = Vector3.ZERO
		return
	if w.overlaps(view.ox, view.oz, l, Game.HALF - 0.01, Game.HEIGHT - 0.01) and l.y < 256:
		l.y += minf(0.2, dt * 8) # never stay stuck inside blocks
		return
	var feet := liquid(l + Vector3(0, 0.1, 0))
	var mid := liquid(l + Vector3(0, 0.9, 0))
	if mid and not in_water and vel.y < -4: c.sfx.play("splash", -6)
	in_water = mid or (feet and not ground)
	head_wet = liquid(eye())
	var f := down(KEY_W) - down(KEY_S)
	var r := down(KEY_D) - down(KEY_A)
	var up := down(KEY_SPACE)
	var dn := down(KEY_SHIFT)
	if f <= 0: sprinting = false
	elif down(KEY_CTRL) > 0: sprinting = true
	var sneak := crouching() and not in_water
	var sp := SPRINT if sprinting else WALK
	if sneak: sp = SNEAK
	if c.stats.get("food", 20) <= 3 and sprinting and not can_fly: sp = WALK
	var dir := Basis(Vector3.UP, yaw) * Vector3(r, 0, -f)
	if dir.length() > 1: dir = dir.normalized()
	if fly:
		sp = 34.0 if sprinting else 12.0
		var want := dir * sp + Vector3.UP * (up - dn) * sp * 0.8
		vel = vel.lerp(want, 1.0 - exp(-10 * dt))
	elif in_water:
		sp = 5.2 if sprinting and head_wet else 3.4
		if head_wet and f > 0: dir = look() * f + Basis(Vector3.UP, yaw) * Vector3(r, 0, 0)
		var want := dir * sp
		if up > 0: want.y = 4.4 if head_wet or mid else 2.5
		elif dn > 0: want.y = -4.0
		elif not head_wet or f <= 0: want.y = -0.9 if head_wet else -0.5
		vel = vel.lerp(want, 1.0 - exp(-5.0 * dt))
	else:
		var k := 13.0 if ground else 2.6
		var hv := Vector3(vel.x, 0, vel.z).lerp(dir * sp * (1.12 if not ground and sprinting else 1.0), 1.0 - exp(-k * dt))
		vel.x = hv.x
		vel.z = hv.z
		vel.y = maxf(vel.y - GRAVITY * g * dt, -60.0)
		if up > 0 and ground:
			vel.y = JUMP * lerpf(1.0, sqrt(g), 0.25)
			ground = false
	var before := l
	var m := vel * dt
	if sneak and ground and m.y <= 0: # keep feet on the edge
		for a in [0, 2]:
			var t := Vector3.ZERO
			t[a] = m[a]
			if m[a] != 0 and not w.overlaps(view.ox, view.oz, l + t + Vector3(0, -0.6, 0), Game.HALF - 0.01, 0.6):
				m[a] = 0
				vel[a] = 0
	var o := w.move(view.ox, view.oz, l, Game.HALF, Game.HEIGHT, m)
	l = Vector3(o[0], o[1], o[2])
	var was := ground
	ground = o[4] < 0
	if (o[3] != 0 or o[5] != 0) and in_water and up > 0 and not head_wet: vel.y = 7.4 # climb out onto the shore
	if o[3] != 0: vel.x = 0
	if o[4] != 0: vel.y = 0
	if o[5] != 0: vel.z = 0
	if fly and ground and dn > 0 and not c.creative(): fly = false
	if fly or in_water: peak = l.y
	peak = maxf(peak, l.y)
	if ground:
		if not was and peak - l.y > 3.2:
			c.sfx.play("soft", 2)
			shake = minf(0.35, (peak - l.y) * 0.03)
			if peak - l.y > 4 and not can_fly: Net.act("fall", [peak - l.y])
		peak = l.y
		var moved := Vector2(l.x - before.x, l.z - before.z).length()
		stepped += moved
		bob += moved
		if stepped > 2.1:
			stepped = 0.0
			var u := w.get_block(view.ox + int(floor(l.x)), int(floor(l.y - 0.1)), view.oz + int(floor(l.z)))
			if u > 0: c.sfx.play(Sfx.block_sound(Data.blocks[u]), -18, 0.8)

func liquid(p: Vector3) -> bool:
	if view.body < 0: return false
	var id := world().get_block(view.ox + int(floor(p.x)), int(floor(p.y)), view.oz + int(floor(p.z)))
	return Data.watery(id)

# ------------------------------------------------------------------ vehicles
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

func _angles_from(b: Basis) -> void:
	var f := -b.z
	yaw = atan2(-f.x, -f.z)
	pitch = asin(clampf(f.y, -1, 1))
	roll = 0.0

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

## Ground or water height straight below.
func surface(p: Vector3) -> float:
	var w := world()
	var hit := w.raycast(view.ox, view.oz, p + Vector3(0, 0.5, 0), Vector3.DOWN, 300.0, true) if p.y < 300 else {}
	if hit.has("y"): return hit.y + 1.0
	if planet().kind == "station": return -1000.0
	return maxf(w.height(view.ox + int(floor(p.x)), view.oz + int(floor(p.z))) + 1.0, Space.SEA + 1.0 if planet().get("liquid") else 0.0)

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

var bank := 0.0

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
		c.ui.tip("Meridian Station. Land on one of the round pads, then press F.")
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

var drive_yaw := 0.0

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

# ------------------------------------------------------------------ camera
func mouse(rel: Vector2) -> void:
	var k: float = 0.0022 * c.opt.sens
	if veh != "" and pilot and veh_info().kind == "ship":
		var m := rel * k * 0.75
		m = m.limit_length(0.12)
		if view.body < 0: q = (q * Quaternion(Vector3.UP, -m.x) * Quaternion(Vector3.RIGHT, -m.y * c.opt.invert)).normalized()
		else:
			yaw -= m.x
			pitch = clampf(pitch - m.y * c.opt.invert, -1.5, 1.5)
			bank = clampf(bank - m.x * 2.2, -0.7, 0.7)
		return
	yaw = wrapf(yaw - rel.x * k, -PI, PI)
	pitch = clampf(pitch - rel.y * k * c.opt.invert, -1.55, 1.55)

func _camera(dt: float) -> void:
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var e := eye()
	var big := 1.0
	if veh != "":
		var kind: String = veh_info().get("kind", "ship")
		if kind == "ship" and pilot: b = Basis(q)
		elif view.body < 0: b = Basis(q)
		big = {"ship_heron": 1.5, "ship_pelican": 1.7}.get(c.ents.ships.get(veh, {}).get("item", ""), 1.0)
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
	elif third > 0:
		var d := b.z * (1.0 if third == 1 else -1.0)
		var hit := world().raycast(view.ox, view.oz, e, d, 4.2, false)
		e += d * (maxf(0.4, hit.dist - 0.25) if hit.has("dist") else 4.0)
		if third == 2: b = Basis(Vector3.UP, yaw + PI) * Basis(Vector3.RIGHT, -pitch)
	elif c.opt.bob and ground and not fly:
		var a: float = clampf(Vector2(vel.x, vel.z).length() / 5.0, 0, 1) * 0.035
		e += b.x * sin(bob * 1.9) * a + Vector3.UP * absf(cos(bob * 1.9)) * a
	e.y -= smooth_y
	if shake > 0: e += Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * shake
	view.cam.transform = Transform3D(b.orthonormalized(), e)
	var f: float = c.opt.fov
	if veh != "": f += clampf(absf(speed) / maxf(1.0, c.ents.ships.get(veh, {}).get("top", 90.0)), 0, 1.7) * 9.0
	elif sprinting and Vector2(vel.x, vel.z).length() > 5: f += 7.0
	if head_wet and veh == "": f -= 5.0
	fov_now = lerpf(fov_now, f, 1.0 - exp(-7 * dt))
	view.cam.fov = fov_now
	view.underwater = view.body >= 0 and e.y < 256 and liquid(e)
	# own body
	avatar.visible = veh == "" and third > 0
	if avatar.visible:
		avatar.transform = Transform3D(Basis(Vector3.UP, yaw), l)
		avatar.animate(dt, anim(), pitch)
		avatar.hold(c.inv[slot][0] if c.inv.size() and c.inv[slot] else "")
	_hand(dt)

func _hand(_dt: float) -> void:
	hand.visible = veh == "" and third == 0 and not c.hide_ui
	var id: String = c.inv[slot][0] if c.inv.size() and c.inv[slot] else ""
	if id != hand_id:
		hand_id = id
		for ch in hand.get_children(): ch.queue_free()
		if id == "":
			var m := MeshInstance3D.new()
			m.mesh = Avatar.box(Vector3(4, 12, 4), Vector2(40, 16))
			m.material_override = avatar.mat
			m.rotation = Vector3(1.95, 0.3, 0.1)
			m.scale = Vector3.ONE * 0.42
			m.position = Vector3(0.1, -0.06, 0.08)
			hand.add_child(m)
		else:
			var m := Avatar.held_mesh(id, 0.24)
			if m.mesh is QuadMesh: m.rotation = Vector3(0.05, 0.75, 0.15)
			else: m.rotation = Vector3(0.1, 0.6, 0)
			hand.add_child(m)
	for ch in hand.get_children():
		if ch.material_override is StandardMaterial3D: ch.material_override.albedo_color = Color.WHITE * clampf(0.28 + view.day * 0.66, 0, 1)
	var s := sin((1.0 - hand_swing) * PI) if hand_swing > 0 else 0.0
	var a := clampf(Vector2(vel.x, vel.z).length() / 5.0, 0, 1) * 0.012 if ground else 0.0
	hand.position = Vector3(0.34 + sin(bob * 1.9) * a - s * 0.14, -0.3 + absf(cos(bob * 1.9)) * a + s * 0.06, -0.55 - s * 0.16)
	hand.rotation = Vector3(-s * 0.9, s * 0.4, 0)

# ------------------------------------------------------------------ hands
func _aim(dt: float) -> void:
	target = {}
	aim_ent = {}
	outline.visible = false
	crack.visible = false
	if veh != "" or view.body < 0 or not c.playing(): return
	var from := eye()
	var d := look()
	target = world().raycast(view.ox, view.oz, from, d, Game.REACH - 1.0, false)
	var td: float = target.dist if target.has("dist") else Game.REACH - 1.0
	aim_ent = c.ents.pick(from, d, td)
	if not aim_ent.is_empty():
		_use_entity()
		return
	if target.has("x"):
		var o := Vector3(Space.wrap_dx(planet(), float(target.x) - view.ox), target.y, float(target.z) - view.oz)
		outline.visible = not c.hide_ui
		outline.position = o - Vector3.ONE * 0.002
		outline.scale = Vector3.ONE * 1.004
		target.at = o
	_mine(dt)
	_use()

func _mine(dt: float) -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		dig = 0.0
		dig_at.y = -99
		return
	if hand_swing <= 0 and (target.has("x") or hit_wait <= 0):
		hand_swing = 1.0
		avatar.swing = 1.0
		hit_wait = 0.3
	if not target.has("x"): return
	var at := Vector3i(target.x, target.y, target.z)
	if at != dig_at:
		dig_at = at
		dig = 0.0
	if wait > 0: return
	var bl: Dictionary = Data.blocks[target.id]
	var t := Game.break_time(bl, held(), c.creative())
	if t == INF: return
	dig += dt / maxf(t, 0.001)
	dig_sound -= dt
	if dig_sound <= 0:
		dig_sound = 0.22
		c.sfx.play(Sfx.block_sound(bl), -12, 0.75)
	if dig < 1.0:
		crack.visible = true
		crack.position = target.at + Vector3.ONE * 0.5
		crack.scale = Vector3.ONE * 1.006
		crack.material_override = cracks[clampi(int(dig * 6), 0, 5)]
		return
	dig = 0.0
	wait = 0.2 if c.creative() else 0.06
	c.sfx.play(Sfx.block_sound(bl), -3)
	c.ents.burst(target.at + Vector3.ONE * 0.5, Color(bl.get("color_top", bl.color)))
	world().set_block(target.x, target.y, target.z, Data.after(maxi(0, world().get_block(target.x, target.y, target.z))))
	Net.act("break", [target.x, target.y, target.z])

var dig_sound := 0.0

func _use() -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or use_wait > 0: return
	use_wait = 0.22
	var it := held()
	if target.has("x") and not crouching():
		var u: String = Data.blocks[target.id].get("use", "")
		if u == "crafting_table":
			use_wait = 0.5
			c.ui.open("bag")
			return
		if u != "":
			use_wait = 0.5
			Net.act("use", [target.x, target.y, target.z])
			return
	if float(it.get("food", 0)) > 0 and not it.has("places"):
		if c.stats.get("food", 20) < 19.9:
			use_wait = 1.0
			hand_swing = 1.0
			Net.act("eat", [])
		return
	if it.has("slot"):
		use_wait = 0.5
		Net.act("quick", [slot])
		return
	if not target.has("x"): return
	var n: Vector3 = target.normal
	var p := Vector3i(target.x, target.y, target.z)
	if Data.blocks[target.id].shape == "cube": p += Vector3i(n)
	if it.has("vehicle"):
		use_wait = 0.6
		Net.act("place", [p.x, p.y, p.z])
		return
	var id := Data.bid(it.get("places"))
	if id == 0: return
	var bl: Dictionary = Data.blocks[id]
	var at := Vector3(Space.wrap_dx(planet(), float(p.x) - view.ox), p.y, float(p.z) - view.oz)
	if bl.solid and at.x < l.x + 0.3 and at.x + 1 > l.x - 0.3 and at.z < l.z + 0.3 and at.z + 1 > l.z - 0.3 and at.y < l.y + 1.8 and at.y + 1 > l.y + 0.001: return
	var old := world().get_block(p.x, p.y, p.z)
	if old < 0 or Data.blocks[old].shape == "cube": return
	world().set_block(p.x, p.y, p.z, id)
	hand_swing = 1.0
	avatar.swing = 1.0
	c.sfx.play("place", -4, 0.9)
	Net.act("place", [p.x, p.y, p.z])

func _use_entity() -> void:
	if aim_ent.kind == "animal" and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and hit_wait <= 0:
		hit_wait = 0.4
		hand_swing = 1.0
		avatar.swing = 1.0
		c.sfx.play("hurt", -10, 1.3)
		Net.act("hit", [aim_ent.id])
	if aim_ent.kind == "ship" and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and use_wait <= 0:
		use_wait = 0.6
		Net.act("board", [aim_ent.id])

func key(k: Key) -> void:
	match k:
		KEY_F:
			if veh != "": exit_vehicle()
			else:
				var id: String = c.ents.nearest_ship(l, 8.0)
				if id != "": Net.act("board", [id])
		KEY_V, KEY_F5: third = (third + 1) % (2 if veh != "" else 3)
		KEY_R: if veh != "" and pilot: cruise = not cruise
		KEY_G: if veh == "": Net.act("recall", [])
		KEY_H:
			var id: String = veh if veh != "" else c.ents.nearest_ship(l, 8.0)
			if id != "": Net.act("hold", [id])
		KEY_P: if veh == "":
			var id: String = c.ents.nearest_ship(l, 8.0)
			if id != "": Net.act("pack", [id])
		KEY_Q: if veh == "": c.ui.ask_drop(slot)
		KEY_W:
			if tap_w > 0: sprinting = true
			tap_w = 0.28
		KEY_SPACE:
			if can_fly and veh == "":
				if tap_space > 0:
					fly = not fly
					vel.y = 0
				tap_space = 0.3
