extends GameView
## Stowaway on the player's side: the crew the server moves, what can be done here, alarms, evidence, moments for the
## camera, and the screens for the table on the bridge (stowaway_muster.gd) and the jobs (stowaway_job.gd). The ship is
## drawn by freighter_look.gd. The rules: server/round_stowaway.gd.

const KIND := {"route": Color("#4FA8FF"), "code": Color("#8AB4FF"), "gauge": Color("#5CE1FF"), "cables": Color("#FFA63D"), "sort": Color("#7BE07B"), "carry": Color("#C98BFF")}
var world: Node3D ## all that stands on the ship
var crew := {} ## seat -> {node, label, path, t0, face}: those who are run by the server
var frozen := {} ## seat -> their block of ice
var hulls: Array = [] ## the meshes with these materials
var looks: Array = [] ## the materials of the rooms, the corridors and the hologram
var said: Array = [] ## what was said at the table: {i, what, n, m}
var signs: Array = [] ## one for each piece of evidence
var leaves := {} ## number of a door -> what shuts it
var held := {} ## seat -> what they carry
var words := {} ## seat -> [what they say, until when]
var word_t := 0.0
var hold_ := [] ## what is done by holding the key: [what, number, since]
var cut := {} ## a moment for the camera: {t, len, eye: [from, to], look: [from, to], fov}
var near_cam := 0.0 ## 0 the player's own view, 1 the one of a console or the table
var cam_to := Transform3D()
var guest: Avatar ## who goes through the airlock
var watch := {} ## news of the last change of the watch
var over := {}
var plan := 0 ## what a controller would break next
var watch_then := 0 ## which watch it was when all were called
var voted := {}
var verdict := {}
var called := {} ## who called the Muster and why
var where := "" ## the room this player was in when it was called
var screen_ := "" ## "", "job", "fix", "muster"
var now := [] ## what the key F does here: [what, number, text]
var reveal := 0.0
var last_mode := -1
var bar: Control
var act_t := 0.0
var night: GradientTexture2D ## what one still sees without light
var dim := 0.0
var sly: KeyText ## what the Stowaway can do now

# ------------------------------------------------------------------ the ship
func setup() -> void:
	if world == null: _build()
	now = []
	if d.mode >= 0:
		for i in d.ways: _way(int(i), d.ways[i][0], d.ways[i][1], d.ways[i][2], d.ways[i][3])
		for i in crew: crew[i].node.visible = d.ways.has(i)
		for i in frozen.keys(): if not d.bodies.any(func(b): return b[0] == i): _thaw(i)
		for b in d.bodies: _freeze(b[0], b[1])
		for i in held.keys(): if not d.hands.has(i): _hold(i, -1)
		for i in d.hands: _hold(i, d.hands[i])
		_doors()
		_evidence()
	if d.mode != last_mode:
		if d.mode == Stowaway.INTRO:
			c.sfx.play("chime", -4, 0.7 if d.bad else 1.2)
		if d.mode == Stowaway.WORK:
			_close()
			for x in signs: x.queue_free()
			signs = []
			if guest: guest.queue_free()
			guest = null
		if d.mode == Stowaway.MUSTER and not on_screen(): _open("muster")
		last_mode = d.mode

func pos(p: Vector3) -> Vector3: return c.view.loc(Stage.at(d.slot, p))
func me() -> Vector3: return Stage.local(d.slot, c.player.pos())

func _build() -> void:
	world = Node3D.new()
	c.view.add_child(world)
	FreighterLook.make(func(all: Array) -> void: if is_instance_valid(world): _look(all))
	for k in Freighter.DUCTS.size(): _stand(StowawayProps.duct(), Freighter.duct_at(k), 2)
	# over the HUD
	bar = Control.new()
	c.ui.full(bar)
	add_child(bar)
	bar.draw.connect(_paint)
	sly = Kit.keys("", 15, Color("#FF9A8C"))
	sly.align = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sly)
	sly.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	sly.offset_top = -134
	sly.offset_bottom = -108

func _look(all: Array) -> void: ## the meshes of the rooms, the corridors last but one, the hologram last
	for i in all.size():
		var n := MeshInstance3D.new()
		n.mesh = all[i]
		n.set_meta("at", Vector3.ZERO)
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/freighter_holo.gdshader") if i == all.size() - 1 else preload("res://shaders/freighter.gdshader")
		n.material_override = m
		world.add_child(n)
		looks.append(m)
		hulls.append(n)

## What is broken shows: red light, and the room blinks on the hologram.
func _lights(dt: float) -> void:
	if looks.is_empty(): return
	var what: String = d.get("broken", {}).get("what", "")
	var hot := -5.0
	for i in Freighter.ROOMS.size() + 1:
		var here_: bool = what != "" and Freighter.PANELS.any(func(p): return p[0] == what and i < Freighter.ROOMS.size() and p[1] == Freighter.ROOMS[i][0])
		if here_ and (hot < 0 or int(c.now / 1.2) % 2): hot = i
		for k in [["alarm", here_], ["unrest", what != ""], ["dark", what == "lights"]]:
			var was: float = looks[i].get_shader_parameter(k[0]) if looks[i].get_shader_parameter(k[0]) != null else 0.0
			var to := 1.0 if k[1] else 0.0
			if was != to: looks[i].set_shader_parameter(k[0], move_toward(was, to, dt * 2.5))
	looks[-1].set_shader_parameter("hot", hot)

func _stand(m: Mesh, at: Vector3, face: int) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.set_meta("at", at)
	n.rotation.y = [PI, PI / 2, 0.0, -PI / 2][face]
	n.visibility_range_end = 60.0
	world.add_child(n)
	return n

func done() -> void:
	c.player.hand.visible = true
	if world: world.queue_free()
	for p in c.ents.people.values(): if p.get("label"): p.label.visible = true
	if screen_ != "" and c.ui.name_ == "games": c.ui.close()

# ------------------------------------------------------------------ people
func _member(i: int) -> Dictionary:
	if not crew.has(i):
		var a := Avatar.new()
		a.background = true
		world.add_child(a)
		a.wear(GameView.look_of(seat(i)))
		crew[i] = {"node": a, "label": _label(a, seat(i).get("name", "")), "path": PackedVector3Array(), "t0": 0.0, "face": 0.0, "v": Stowaway.SPEED}
	return crew[i]

func _label(a: Node3D, t: String) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.fixed_size = true
	l.pixel_size = 0.0011
	l.font_size = 26
	l.outline_size = 8
	l.position.y = 2.15
	a.add_child(l)
	return l

func _way(i: int, path: PackedVector3Array, t0: float, face: float, v := Stowaway.SPEED) -> void:
	var m := _member(i)
	m.path = path
	m.t0 = t0
	m.v = v
	m.face = face
	m.node.visible = not path.is_empty()

func _freeze(i: int, at: Vector3) -> void:
	if frozen.has(i): return
	var n := Node3D.new()
	world.add_child(n)
	n.set_meta("at", at)
	var ice := MeshInstance3D.new()
	ice.mesh = StowawayProps.ice()
	n.add_child(ice)
	var a := Avatar.new()
	n.add_child(a)
	var p: Dictionary = c.ents.people.get(int(seat(i).get("peer", 0)), {})
	if p.has("card"): a.set_skin(c.ents.skin_of(p.card.peer))
	else: a.wear(GameView.look_of(seat(i)))
	a.extra = {"arm_r": Vector3(0.8, 0, 0.12), "arm_l": Vector3(0.45, 0, -0.12), "head": Vector3(0.2, 0.3, 0)}
	a.animate(0.1, Avatar.STAND, 0.0)
	n.rotation.y = i * 1.3
	frozen[i] = n
	if at.distance_to(me()) < 14.0: c.sfx.play("stone", -4, 1.6)

func _thaw(i: int) -> void:
	frozen[i].queue_free()
	frozen.erase(i)

func step(dt: float) -> void:
	if world == null: return
	reveal = left(d.ends) if d.get("mode", -1) == Stowaway.INTRO else 0.0
	act_t += dt
	dim = move_toward(dim, 1.0 if d.get("broken", {}).get("what", "") == "lights" and not d.ghost and not d.bad else 0.0, dt * 1.5)
	var here := me()
	var far := Stowaway.DARK if d.get("broken", {}).get("what", "") == "lights" and not d.ghost else 11.0
	_lights(dt)
	for n in world.get_children(): if n.has_meta("at"): n.position = pos(n.get_meta("at"))
	for i in crew:
		var m: Dictionary = crew[i]
		if not m.node.visible or m.path.is_empty(): continue
		var a: Array = Freighter.along(m.path, c.view.time - m.t0, m.v)
		m.node.position = pos(a[0])
		var walks: bool = a[1] != Vector3.ZERO
		var runs: bool = m.v > Stowaway.SPEED + 0.1
		var to: float = atan2(-a[1].x, -a[1].z) if walks else m.face
		m.node.rotation.y = lerp_angle(m.node.rotation.y, to, 1.0 - exp(-10.0 * dt))
		m.node.distance = m.node.position.distance_to(c.view.cam.position)
		m.node.extra = _pose(i, a[0], walks)
		m.node.animate(dt, (Avatar.RUN if runs else Avatar.WALK) if walks else Avatar.STAND, 0.0, {"vel": Vector3(0, 0, -m.v if walks else 0.0)})
		m.label.visible = a[0].distance_to(here) < far and Freighter.sees(here, a[0]) and not bare()
	for p in c.ents.people.values(): # nobody's name shines through the walls
		var at := Stage.local(d.slot, p.pos)
		p.label.visible = at.distance_to(here) < far and Freighter.sees(here, at) and not bare()
	if act_t > 0.12 and d.mode in [Stowaway.WORK, Stowaway.INQUIRY]:
		act_t = 0.0
		now = _near(here)
	_holding(here)
	_move_doors(dt)
	_carry_mine()
	_talk(dt, here)
	if screen_ in ["job", "fix"] and c.ui.name_ != "games": screen_ = "" # closed with Escape
	_camera(dt)
	bar.queue_redraw()

## What somebody of the crew does with their arms and head.
func _pose(i: int, at: Vector3, walks: bool) -> Dictionary:
	if held.has(i): return {"arm_r": Vector3(0.95, 0, 0.12), "arm_l": Vector3(0.95, 0, -0.12)}
	if walks: return {}
	if d.mode == Stowaway.INQUIRY: return {"head": Vector3(-0.45, 0.2 * sin(c.now + i), 0)}
	if d.mode != Stowaway.WORK:
		var talks: bool = not said.is_empty() and said[-1].i == i and c.now - said[-1].t < 3.0
		return {"arm_r": Vector3(1.0 + 0.35 * sin(c.now * 8.0), 0.3, 0)} if talks else {}
	for k in Freighter.JOBS.size(): if Freighter.job_at(k).distance_squared_to(at) < 0.4: return {"arm_r": Vector3(1.1 + 0.12 * sin(c.now * 7.0 + i), 0, 0), "arm_l": Vector3(1.1 + 0.12 * sin(c.now * 6.0 + i * 2), 0, 0)}
	return {"head": Vector3(0, 0.5 * sin(c.now * 0.6 + i * 2.0), 0)}

## Something in the hands, for all to see.
func _hold(i: int, n: int) -> void:
	if held.has(i):
		if held[i].n == n: return
		held[i].node.queue_free()
		held.erase(i)
	if n < 0: return
	var m := MeshInstance3D.new()
	m.mesh = FreighterLook.thing_mesh(Freighter.JOBS[n][6][0])
	m.material_override = ShaderMaterial.new()
	m.material_override.shader = preload("res://shaders/freighter.gdshader")
	var who: Node3D = world
	if crew.has(i): who = crew[i].node
	elif i != d.me: who = c.ents.people.get(int(seat(i).get("peer", 0)), {}).get("node", world)
	who.add_child(m)
	m.position = Vector3(0, 0.95, -0.46)
	held[i] = {"n": n, "node": m}

func _carry_mine() -> void:
	if held.has(d.me): held[d.me].node.transform = c.view.cam.transform * Transform3D(Basis(Vector3.UP, 0.5), Vector3(-0.34, -0.56, -0.95))

# ------------------------------------------------------------------ doors
func _doors() -> void:
	for k in leaves.keys(): if not d.shut.has(k): leaves[k].on = false
	for k in d.shut: if not leaves.has(k) or not leaves[k].on:
		if leaves.has(k): leaves[k].node.queue_free()
		var e: Dictionary = Freighter.doors()[k]
		var n := Node3D.new()
		n.set_meta("at", e.at)
		n.rotation.y = atan2(e.dir.x, e.dir.y)
		world.add_child(n)
		for side in [-1, 1]:
			var m := MeshInstance3D.new()
			m.mesh = FreighterLook.leaf(Freighter.ROOMS[e.room][0] == "Brig")
			m.material_override = ShaderMaterial.new()
			m.material_override.shader = preload("res://shaders/freighter.gdshader")
			m.rotation.y = 0.0 if side > 0 else PI
			n.add_child(m)
		leaves[k] = {"node": n, "on": true, "u": 0.0}
		if e.at.distance_to(me()) < 16.0: c.sfx.play("stone", -4, 0.6)

func _move_doors(dt: float) -> void:
	for k in leaves.keys():
		var x: Dictionary = leaves[k]
		x.u = move_toward(x.u, 1.0 if x.on else 0.0, dt * 4.0)
		for i in 2: x.node.get_child(i).position.x = (1.0 - x.u) * 1.6 * (1 if i else -1)
		if x.u <= 0.0 and not x.on:
			x.node.queue_free()
			leaves.erase(k)

# ------------------------------------------------------------------ evidence
func _evidence() -> void: ## a light over every place where there is something to see
	while signs.size() > d.case.size(): signs.pop_back().queue_free()
	for k in d.case.size():
		if signs.size() <= k:
			var n := MeshInstance3D.new()
			n.mesh = StowawayProps.evidence()
			world.add_child(n)
			signs.append(n)
		signs[k].set_meta("at", d.case[k].at + Vector3(0, 0.02, 0))
		signs[k].visible = d.mode == Stowaway.INQUIRY and not d.case[k].found and not d.case[k].get("gone", false)

func clue(x: Dictionary) -> Array: ## [headline, what it says]
	match x.k:
		"ice": return ["The ice", "Frozen %d seconds before the find, %s." % [x.x[0], in_(x.x[1])]]
		"left": return ["Left behind", Stowaway.LEFT[x.x[0]][x.x[1]] + "."]
		"log": return ["Door log of the %s" % room_(x.x[0]), "Went through: %s." % ", ".join(x.x[1].map(func(i): return seat(i).name)) if x.x[1] else "No door opened for anybody."]
		"prints": return ["Prints of frost", "They end at a duct." if x.x[0] == -2 else ("They lead to the %s." % room_(x.x[0]) if x.x[0] >= 0 else "They get lost in a corridor.")]
		"last": return ["Missing", "Went missing %s." % in_(x.x[0])]
	return ["", ""]
static func in_(i: int) -> String: return "in a corridor" if i < 0 else ("on the Bridge" if i == 0 else "in the " + room_(i))
static func room_(i: int) -> String: return Freighter.ROOMS[i][0] if i >= 0 else "corridor"

## Why something that was said doesn't fit, or "".
func odd(e: Dictionary) -> String:
	if e.what == "saw":
		for x in said: if x.what == "where" and x.i == e.n and x.n != e.m: return "%s says: %s" % [seat(e.n).name, room_(x.n)]
	if e.what == "where":
		for x in said: if x.what == "saw" and x.n == e.i and x.m != e.n: return "%s says: %s" % [seat(x.i).name, room_(x.m)]
		for x in d.case: if x.k == "log" and e.i in x.x[1] and x.x[0] != e.n: return "The door log says: %s" % room_(x.x[0])
	return ""

## How much of the evidence fits somebody: [their traits that do, are they in the door log].
func fits(i: int) -> Array:
	var out := [[], false]
	for x in d.case:
		if x.k == "left" and ((d.marks[i] >> int(x.x[0])) & 1) == x.x[1]: out[0].append(int(x.x[0]))
		if x.k == "log" and i in x.x[1]: out[1] = true
	return out

# ------------------------------------------------------------------ the camera
func film(long: float, eye: Array, look: Array, fov := 58.0) -> void:
	for n in hulls: n.visible = true
	cut = {"t": 0.0, "len": long, "eye": eye, "look": look, "fov": fov}
func on_table() -> bool: return d.get("mode", -1) in [Stowaway.MUSTER, Stowaway.VERDICT, Stowaway.EPILOGUE]

func _camera(dt: float) -> void:
	var cam: Camera3D = c.view.cam
	_shoot(cam, dt)
	for n in frozen.values(): # nobody looks out of the ice, and none stands in front of the table
		n.visible = cam.global_position.distance_to(n.global_position + Vector3(0, 1.4, 0)) > 1.7 and not (on_table() and not cut and Vector3(n.get_meta("at")).distance_to(Freighter.TABLE) < 7.0)

func _shoot(cam: Camera3D, dt: float) -> void:
	if cut:
		cut.t += dt
		if cut.t >= cut.len:
			if guest: for n in hulls: n.visible = true
			cut = {}
			near_cam = 1.0 if on_table() else 0.0
			c.player.hand.visible = true
		else:
			var u := smoothstep(0.0, 1.0, cut.t / cut.len)
			cam.transform = Transform3D(Basis(), pos(cut.eye[0].lerp(cut.eye[-1], u))).looking_at(pos(cut.look[0].lerp(cut.look[-1], u)))
			cam.fov = cut.fov
			c.player.hand.visible = false
			if guest and is_instance_valid(guest): _leave(dt)
			return
	var fov := 0.0
	if screen_ in ["job", "fix"]:
		var f := _front()
		cam_to = Transform3D(f.basis, pos(f.origin + f.basis.z * 1.02))
		fov = 58.0
	elif on_table():
		var i: int = d.me
		var eye := Freighter.TABLE + Vector3(0, 2.9, 5.2)
		if i >= 0 and not d.ghost:
			var s := Freighter.seat(i, round_.seats.size())
			eye = s + (s - Freighter.TABLE).normalized() * 0.7 + Vector3(0, 1.95, 0)
		cam_to = Transform3D(Basis(), pos(eye)).looking_at(pos(Freighter.TABLE + Vector3(0, 0.7, 0)))
		fov = 66.0
	var was := near_cam
	near_cam = move_toward(near_cam, 1.0 if fov > 0.0 else 0.0, dt * 3.2)
	if near_cam > 0.0:
		var u := smoothstep(0.0, 1.0, near_cam)
		cam.transform = cam.transform.interpolate_with(cam_to, u)
		if fov > 0.0: cam.fov = lerpf(cam.fov, fov, u)
		c.player.hand.visible = false
	elif was > 0.0: c.player.hand.visible = true

## The screen of the console or panel somebody works at: its middle, with z towards them.
func _front() -> Transform3D:
	var p: Array = Freighter.JOBS[now_[1]].slice(3, 6) if now_[0] == "job" else Freighter.PANELS[now_[1]].slice(2, 5)
	var b := FreighterLook._turn(p[2])
	var at := Vector3(p[0] + 0.5, 1, p[1] + 0.5)
	return Transform3D(b * Basis(Vector3.RIGHT, -0.16), at + b * Vector3(0, 1.32, -0.25)) if now_[0] == "job" else Transform3D(b, at + b * Vector3(0, 1.08, 0.12))

## Where that screen is on the player's screen.
func screen_rect() -> Rect2:
	var f := _front()
	var s := Vector2(1.06, 0.72) if now_[0] == "job" else Vector2(0.98, 0.64)
	var cam: Camera3D = c.view.cam
	var k: Vector2 = size / cam.get_viewport().get_visible_rect().size
	var a := cam.unproject_position(pos(f * Vector3(-s.x / 2, s.y / 2, 0))) * k
	var b := cam.unproject_position(pos(f * Vector3(s.x / 2, -s.y / 2, 0))) * k
	return Rect2(a, b - a) if b.x - a.x > 60.0 and b.x - a.x < size.x * 1.2 else Rect2(size * 0.24, size * Vector2(0.52, 0.62)) # still on the way there

## Somebody goes through the airlock, and the stars take them.
func _leave(dt: float) -> void:
	var t: float = maxf(0.0, cut.t - 2.4)
	guest.position = pos(Vector3(9.4 + 1.6 * t + 1.1 * t * t, 1.0 + 0.35 * t * t, 6.5 - 0.4 * t))
	guest.rotation = Vector3(0.5 * t, PI / 2 + 0.7 * t, 0.3 * t)
	guest.extra = {"arm_r": Vector3(0.4 + minf(t, 1.6), 0, 0.5), "arm_l": Vector3(0.3 + minf(t, 1.2), 0, -0.5)}
	guest.animate(dt, Avatar.STAND if t <= 0.0 else Avatar.AIR, 0.0)

func _airlock(i: int) -> void:
	guest = Avatar.new()
	world.add_child(guest)
	var p: Dictionary = c.ents.people.get(int(seat(i).get("peer", 0)), {})
	if i == d.me: guest.set_skin(c.skin_image().save_png_to_buffer())
	elif p.has("card"): guest.set_skin(c.ents.skin_of(p.card.peer))
	else: guest.wear(GameView.look_of(seat(i)))
	film(6.4, [Vector3(5.7, 2.9, 5.0), Vector3(6.3, 2.6, 5.7)], [Vector3(10.0, 2.0, 6.5), Vector3(12.5, 2.6, 6.2)], 62.0)
	for n in hulls.size(): hulls[n].visible = n < Freighter.ROOMS.size() and Freighter.ROOMS[n][0] == "Airlock" # nothing of the ship before the window

# ------------------------------------------------------------------ what the crew says while it works
func _talk(dt: float, here: Vector3) -> void:
	word_t -= dt
	if word_t > 0.0 or d.mode not in [Stowaway.WORK, Stowaway.INQUIRY]: return
	word_t = randf_range(2.0, 5.0)
	var l := crew.keys().filter(func(i): return crew[i].node.visible and not crew[i].path.is_empty() and _where(i).distance_to(here) < 8.0 and Freighter.sees(here, _where(i)) and words.get(i, ["", 0.0])[1] < c.now)
	if l.is_empty() or randf() < 0.35: return
	var i: int = l[randi() % l.size()]
	var from: Array = Stowaway.TALK["inquiry"] if d.mode == Stowaway.INQUIRY else (Stowaway.TALK[d.broken.what] if d.broken else (Stowaway.TALK[""] if randf() < 0.5 else Stowaway.TALK[Stowaway.ROLES[d.posts[i] % 10][0]]))
	words[i] = [from[randi() % from.size()], c.now + 3.5]

# ------------------------------------------------------------------ what can be done here
const ThingNames := {"water": "water", "soup": "soup", "cell": "fuel cell", "filter": "filter"}
var now_ := ["", 0, ""] ## what a screen was opened for

## Things that are done by holding the key, close to them.
func _holding(at: Vector3) -> void:
	if hold_.is_empty(): return
	if now.is_empty() or now[0] != hold_[0] or now[1] != hold_[1] or not Controls.down(KEY_F):
		hold_ = []
		return
	if c.now - hold_[2] < HOLD: return
	do("looked" if hold_[0] == "look" else "done", [hold_[1]])
	c.sfx.play("chime", -10, 1.5)
	hold_ = []
	now = []
	act_t = -0.4
const HOLD := 1.4

func _near(at: Vector3) -> Array:
	if d.me < 0 or d.me == d.brig: return []
	if d.mode == Stowaway.INQUIRY:
		if not d.ghost: for k in d.case.size(): if not d.case[k].found and not d.case[k].get("gone", false) and d.case[k].at.distance_to(at) < 2.4: return ["look", k, "Hold to look closely"]
		return []
	if not d.ghost:
		for i in frozen: if frozen[i].get_meta("at").distance_to(at) < 5.0: return ["report", -1, "Call everybody: %s is frozen" % seat(i).get("name", "")]
		var b: Dictionary = d.broken
		if b: for k in Freighter.PANELS.size():
			if Freighter.PANELS[k][0] == b.what and not b.fixed.has(k) and Freighter.panel_at(k).distance_to(at) < 2.6: return ["fix", k, Stowaway.TROUBLES[b.what][3]]
	var show := "  (only for show)" if d.bad else ""
	for j in d.jobs: if not j[1]:
		var x: Array = Freighter.JOBS[j[0]]
		if x[2] == "carry" and d.hands.get(d.me, -1) != j[0]:
			if Freighter.from_at(j[0]).distance_to(at) < 2.4: return ["take", j[0], "Take the %s" % ThingNames[x[6][0]] + show]
		elif Freighter.job_at(j[0]).distance_to(at) < 2.4: return ["job", j[0], ("Hold: " if x[2] == "carry" else "") + x[1] + show]
	if d.ghost: return []
	if d.bad: for k in Freighter.DUCTS.size(): if Freighter.duct_at(k).distance_to(at) < 2.0:
		var out: Array = Freighter.DUCTS[k][2]
		return ["duct", out[0], "Slip through the duct to the %s" % Freighter.room_name(Freighter.duct_at(out[0])), out]
	if (d.bells > 0 or d.missing) and Freighter.BELL.distance_to(at) < 4.8 and d.broken.get("what", "") not in ["leak", "course", "comms"]:
		return ["bell", -1, "Call everybody: %s is missing" % seat(d.missing[0]).name if d.missing else "Call everybody to the table  (once a game)"] if c.view.time >= d.bell_at else []
	return []

func _prey(at: Vector3) -> int: ## who the Stowaway could ice now
	if not d.bad or d.ghost or d.mode != Stowaway.WORK or d.me == d.brig: return -1
	var best := -1
	var near := Stowaway.REACH
	for i in round_.seats.size():
		if i == d.me or i in d.mates or i in d.known or i == d.brig or frozen.has(i): continue
		var p := _where(i)
		if p.distance_to(at) < near:
			near = p.distance_to(at)
			best = i
	return best

func _where(i: int) -> Vector3:
	if crew.has(i): return Freighter.along(crew[i].path, c.view.time - crew[i].t0, crew[i].v)[0] if crew[i].node.visible and not crew[i].path.is_empty() else Vector3(0, -99, 0)
	var p: Dictionary = c.ents.people.get(int(seat(i).get("peer", 0)), {})
	return Stage.local(d.slot, p.pos) if not p.is_empty() and c.now - p.get("seen", -9.0) < 1.5 else Vector3(0, -99, 0)

func says(_t: Dictionary, _i: Dictionary) -> String:
	if d.mode not in [Stowaway.WORK, Stowaway.INQUIRY] or cut: return " "
	var out := []
	var at := me()
	var k := _prey(at)
	if k >= 0:
		var left_ := left(d.ice_at)
		out.append("[key:R] Ice %s" % seat(k).name if left_ <= 0 else "Too warm still: %d" % ceili(left_))
	if now: out.append("[key:F] " + now[2])
	if now and now[0] == "look" and d.bad: out.append("[key:R] Wipe it away unseen")
	return "     ".join(out) if out else " "

func bag() -> bool: return false
func bare() -> bool: return not cut.is_empty() or screen_ != "" or on_table()
func place() -> Array: return ["Freighter", Freighter.room_name(me()), "", ""] if d.get("mode", -1) >= 0 else ["Freighter", "", "", ""]
func use(_t: Dictionary, _i: Dictionary) -> bool: return true
func key(k: Key) -> bool:
	if d.mode in [Stowaway.MUSTER, Stowaway.VERDICT]:
		if k == KEY_F: _open("muster")
		return k == KEY_F
	if d.mode == Stowaway.INQUIRY and k == KEY_R:
		if now and now[0] == "look" and d.bad: do("wipe", [now[1]])
		return true
	if d.mode not in [Stowaway.WORK, Stowaway.INQUIRY] or cut: return k in [KEY_F, KEY_R]
	match k:
		KEY_F:
			if now.is_empty(): return true
			match now[0]:
				"look": _start("look")
				"job", "fix":
					if now[0] == "job" and Freighter.JOBS[now[1]][2] == "carry": _start("job")
					else:
						now_ = now.duplicate()
						do(now[0], [now[1]])
						_open(now[0])
				"take":
					do("take", [now[1]])
					c.sfx.play("pop", -6, 0.9)
				"duct": do("duct", [now[3][0]] if c.player.yaw == INF else [_ahead(now[3])])
				_: do(now[0])
			return true
		KEY_R:
			var i := _prey(me())
			if i >= 0: do("ice", [i])
			return true
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			if not d.bad or d.ghost or d.me == d.brig: return d.bad
			if not Controls.pad: do("cut", [Stowaway.ORDER[k - KEY_1]])
			elif k == KEY_1: plan = (plan + 1) % 5 # a controller has two buttons for it: choose, and do it
			elif k == KEY_2: do("cut", [Stowaway.ORDER[plan]])
			return d.bad
	return false

func _start(what: String) -> void:
	do(what, [now[1]])
	hold_ = [now[0], now[1], c.now]

func _ahead(ducts: Array) -> int: ## of two ways through a duct, the one the player looks towards
	var look := Vector3(-sin(c.player.yaw), 0, -cos(c.player.yaw))
	var best: int = ducts[0]
	for k in ducts: if (Freighter.duct_at(k) - me()).normalized().dot(look) > (Freighter.duct_at(best) - me()).normalized().dot(look): best = k
	return best

func marks() -> Array:
	var out := []
	if d.mode not in [Stowaway.WORK, Stowaway.INQUIRY] or d.me < 0: return out
	var add := func(n: String, p: Vector3, col: Color, main := false) -> void: out.append({"name": n, "at": pos(p + Vector3(0, 1.4, 0)), "dist": p.distance_to(me()), "color": col, "main": main})
	if d.mode == Stowaway.INQUIRY:
		if not d.ghost: for x in d.case: if not x.found and not x.get("gone", false): add.call("Evidence", x.at, Kit.GLOW, true)
		return out
	if d.broken and not d.ghost: for k in Freighter.PANELS.size():
		if Freighter.PANELS[k][0] == d.broken.what and not d.broken.fixed.has(k): add.call("Repair", Freighter.panel_at(k), Kit.WARM, true)
	if d.broken.get("what", "") == "comms" and not d.ghost: return out
	for j in d.jobs: if not j[1]:
		var x: Array = Freighter.JOBS[j[0]]
		if x[2] == "carry" and d.hands.get(d.me, -1) != j[0]: add.call("Fetch the %s" % ThingNames[x[6][0]], Freighter.from_at(j[0]), KIND.carry)
		else: add.call(x[1], Freighter.job_at(j[0]), KIND[x[2]])
	return out

# ------------------------------------------------------------------ news
func news(k: String, x: Dictionary) -> void:
	if world == null: return
	match k:
		"way": _way(x.i, x.path, x.t0, x.face, x.v)
		"body": _freeze(x.i, x.pos)
		"done": d.done = x.done
		"mine": d.jobs = x.jobs
		"hold":
			if x.n < 0: d.hands.erase(x.i)
			else: d.hands[x.i] = x.n
			_hold(x.i, x.n)
		"doors":
			d.shut = x.shut
			d.door_at = x.door_at
			_doors()
		"brig": d.brig = x.i
		"watch":
			watch = {"t": c.now, "new": x.new}
			d.missing = x.missing
			c.sfx.play("chime", -10, 0.8 if x.new else 1.1)
		"mem": d.mem = x
		"inquiry":
			_close()
			watch_then = int((c.view.time - d.clock) / Stowaway.WATCH)
			d.mode = Stowaway.INQUIRY
			last_mode = d.mode
			d.ends = x.ends
			d.known = x.known
			d.case = x.case
			d.case_of = x.body
			d.broken = {}
			called = x
			now = []
			_evidence()
			c.sfx.play("chime", 0, 0.5)
			var at: Vector3 = x.case[0].at
			_freeze(x.body, at)
			var from := Freighter.stand(at)
			frozen[x.body].rotation.y = atan2(from[1].x - at.x, from[1].z - at.z) + PI + 0.35
			film(3.6, [from[0] + Vector3(0, 2.3, 0), from[1] + Vector3(0, 1.5, 0)], [at + Vector3(0, 1.1, 0), at + Vector3(0, 0.95, 0)], 60.0)
		"case":
			d.case = x.case
			_evidence()
			if x.new >= 0:
				fresh = [x.new, c.now]
				c.sfx.play("chime", -6, 1.4)
		"known":
			d.known = x.known
			d.done = x.done
		"broken":
			if x.broken and not d.broken:
				c.sfx.play("chime", -2, 0.45)
				var l := range(Freighter.PANELS.size()).filter(func(q): return Freighter.PANELS[q][0] == x.broken.what)
				if screen_ == "" and l and cut.is_empty(): # a short look at what is broken
					var p: Array = Freighter.PANELS[l[0]]
					var f := FreighterLook._turn(p[4])
					var at := Vector3(p[2] + 0.5, 1, p[3] + 0.5)
					film(1.8, [at + f * Vector3(1.1, 2.3, 3.4), at + f * Vector3(0.7, 1.7, 2.3)], [at + Vector3(0, 1.0, 0)], 56.0)
			d.broken = x.broken
			d.cut_at = x.cut_at
			if screen_ == "fix": _close()
		"muster":
			where = Freighter.room_name(me())
			called = x
			voted = {}
			said = []
			verdict = {}
			if d.mode == Stowaway.WORK: watch_then = int((c.view.time - d.clock) / Stowaway.WATCH)
			d.mode = Stowaway.MUSTER
			last_mode = d.mode
			d.case_of = x.body
			d.broken = {}
			film(2.4, [Freighter.TABLE + Vector3(5.6, 3.4, 3.6), Freighter.TABLE + Vector3(1.2, 2.5, 4.6)], [Freighter.TABLE + Vector3(0, 1.0, 0)], 60.0)
			d.ends = x.ends
			d.known = x.known
			c.sfx.play("chime", 0, 0.6)
			_open("muster")
		"vote":
			voted[x.i] = true
			c.sfx.play("pop", -12, 1.4)
		"say":
			x.t = c.now
			said.append(x)
			c.sfx.play("pop", -16, 0.9)
		"verdict":
			verdict = x
			d.mode = Stowaway.VERDICT
			last_mode = d.mode
			d.ends = x.ends
			d.known = x.known
			c.sfx.play("chime", -3, 1.0 if x.was else 0.7)
			d.brig = x.brig
			if x.out >= 0:
				if crew.has(x.out): crew[x.out].node.visible = false
				_airlock(x.out)
			elif x.brig >= 0:
				if crew.has(x.brig): _way(x.brig, PackedVector3Array([Freighter.CELL]), 0.0, -PI / 2)
				film(5.0, [Vector3(-1.6, 2.7, 6.0), Vector3(-2.6, 2.5, 6.4)], [Freighter.CELL + Vector3(0, 1.2, 0)], 58.0)
			if x.out >= 0 or x.brig >= 0: _close()
		"over":
			verdict = {}
			_close()
			over = x
			over.t = c.now
			d.mode = Stowaway.EPILOGUE
			last_mode = d.mode
			film(20.0, [Vector3(0.5, 3.7, -20.6), Vector3(0.5, 2.7, -30.0)], [Vector3(0.5, 2.6, -37.0), Vector3(0.5, 3.4, -44.0)], 64.0)
			c.sfx.play("chime", 0, 1.0 if x.won == "good" else 0.5)

var fresh := [-1, 0.0] ## the piece of evidence that was found last
func text_of(x: Dictionary) -> String:
	var t: String = Stowaway.SAYS[x.what]
	var n: String = "you" if x.n == d.me and x.what in ["suspect", "saw", "act"] else seat(x.n).get("name", "")
	match x.what:
		"where": return t % in_(x.n)
		"saw": return t % [n, in_(x.m)]
		"no": return t
	return t % n

# ------------------------------------------------------------------ screens
func on_screen() -> bool: return screen_ != "" and d.get("mode", -1) in [Stowaway.WORK, Stowaway.MUSTER, Stowaway.VERDICT]
func _open(what: String) -> void:
	screen_ = what
	if c.menu == null: c.ui.open("games")
func _close() -> void:
	if screen_ != "" and c.ui.name_ == "games": c.ui.close()
	screen_ = ""
func table() -> GameTable:
	if screen_ == "muster": return StowawayMuster.new()
	var now := now_
	var j := StowawayJob.new()
	j.what = screen_
	j.number = now[1]
	j.kind = Freighter.JOBS[now[1]][2] if screen_ == "job" else Freighter.PANELS[now[1]][0]
	j.title = now[2]
	return j
func finished(what: String, n: int) -> void: ## a small job is done
	do("done" if what == "job" else "fixed", [n])
	c.sfx.play("chime", -8, 1.4)
	_close()

# ------------------------------------------------------------------ over the HUD
func _write(p: Vector2, s: String, px: int, col: Color, font: Font = null) -> void: bar.draw_string(font if font else Kit.bold(), p, Words.say(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
func _wide(s: String, px: int) -> float: return Kit.bold().get_string_size(Words.say(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
func _middle(s: String, y: float, px: int, col: Color) -> void:
	var p := Vector2((bar.size.x - _wide(s, px)) / 2, y)
	bar.draw_string_outline(Kit.bold(), p, Words.say(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px, 7, Color(0.01, 0.02, 0.06, 0.85 * col.a))
	bar.draw_string(Kit.bold(), p, Words.say(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
static var _panel: StyleBoxFlat
func _card(r: Rect2) -> void:
	if _panel == null: _panel = Kit.box(Color(0.039, 0.063, 0.141, 0.84), 8, 0, Kit.LINE)
	bar.draw_style_box(_panel, r)

func _paint() -> void:
	if d.get("mode", -1) < 0: return
	var s := bar.size
	if dim > 0.0:
		if night == null:
			night = GradientTexture2D.new()
			night.gradient = Gradient.new()
			night.gradient.offsets = PackedFloat32Array([0.12, 0.62])
			night.gradient.colors = PackedColorArray([Color(0.004, 0.006, 0.02, 0.0), Color(0.004, 0.006, 0.02, 0.97)])
			night.fill = GradientTexture2D.FILL_RADIAL
			night.fill_from = Vector2(0.5, 0.5)
			night.fill_to = Vector2(1.0, 0.5)
		if cut.is_empty(): bar.draw_texture_rect(night, Rect2(Vector2.ZERO, s), false, Color(1, 1, 1, dim))
	if cut: # black above and below, and a blink when it begins and ends
		var h := s.y * 0.085
		bar.draw_rect(Rect2(0, 0, s.x, h), Color.BLACK)
		bar.draw_rect(Rect2(0, s.y - h, s.x, h), Color.BLACK)
		var blink := maxf(1.0 - cut.t / 0.25, 1.0 - (cut.len - cut.t) / 0.25)
		if blink > 0.0: bar.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, blink))
	sly.visible = d.mode == Stowaway.WORK and d.bad and not d.ghost and cut.is_empty()
	match d.mode:
		Stowaway.INTRO: _role(s)
		Stowaway.VERDICT: _judged(s)
		Stowaway.EPILOGUE: if over: _epilogue(s)
		Stowaway.INQUIRY: _asking(s)
		Stowaway.WORK: _working(s)
	if d.mode in [Stowaway.WORK, Stowaway.INQUIRY] and cut.is_empty() and screen_ == "":
		_bubbles()
		if hold_: # how far it is
			var r := Rect2(s.x / 2 - 90, s.y * 0.6, 180, 12)
			bar.draw_rect(r.grow(2), Color(Kit.LINE, 0.9))
			bar.draw_rect(r, Color("#0A1024"))
			bar.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf((c.now - hold_[2]) / HOLD, 0, 1), r.size.y)), Kit.GLOW)

func _role(s: Vector2) -> void:
	if reveal <= 0 or d.me < 0: return
	var a := clampf(reveal, 0, 1) * clampf(Stowaway.INTRO_TIME - reveal, 0, 1)
	var post: Array = Stowaway.ROLES[d.posts[d.me] % 10]
	bar.draw_rect(Rect2(Vector2.ZERO, s), Color(0.01, 0.015, 0.045, 0.78 * a))
	_middle("You are the Stowaway" if d.bad else "You are the %s" % post[0], s.y * 0.4, 54, Color("#FF6B5A" if d.bad else "#5CE1FF", a))
	var others: Array = d.mates.filter(func(i): return i != d.me).map(func(i): return seat(i).name)
	_middle(("Freeze the crew when nobody looks." + (" %s is with you." % others[0] if others else "")) if d.bad else "Do your jobs. One of you doesn't belong on this ship.", s.y * 0.4 + 46, 20, Color(1, 1, 1, a))
	_middle(("Everybody takes you for the %s. " % post[0] if d.bad else "") + "Your posts: %s." % ", then ".join(post[1]), s.y * 0.4 + 78, 16, Color(Kit.DIM, a))
	_middle("Known of you: %s" % Stowaway.traits(d.marks[d.me]), s.y * 0.4 + 102, 16, Color(Kit.DIM, a))

## The jobs, as a list with a sign for each kind.
func _jobs(s: Vector2) -> void:
	if d.me < 0: return
	var dead: bool = d.broken.get("what", "") == "comms" and not d.ghost
	var n: int = d.jobs.filter(func(j): return j[1]).size()
	var r := Rect2(16, 16, 292, 96 + (d.jobs.size() * 27 if not dead else 30))
	_card(r)
	_write(r.position + Vector2(14, 25), "The Stowaway, as %s" % Stowaway.ROLES[d.posts[d.me] % 10][0] if d.bad else ("Ghost" if d.ghost else Stowaway.ROLES[d.posts[d.me] % 10][0]), 17, Kit.BAD if d.bad else Kit.GLOW)
	var k := "%d of %d" % [n, d.jobs.size()]
	_write(r.position + Vector2(r.size.x - 14 - _wide(k, 14), 25), k, 14, Kit.TEXT)
	var into: float = c.view.time - d.clock
	var at := int(into / Stowaway.WATCH)
	var next := Stowaway.duty(d.posts[d.me], at + 1)
	_write(r.position + Vector2(14, 45), "On duty: %s.  In %d s: %s" % [Stowaway.duty(d.posts[d.me], at), ceili(Stowaway.WATCH - fmod(maxf(into, 0.0), Stowaway.WATCH)), next], 12, Kit.DIM)
	var b := Rect2(r.position + Vector2(14, 56), Vector2(r.size.x - 28, 10))
	bar.draw_rect(b, Color("#17224A"))
	bar.draw_rect(Rect2(b.position, Vector2(b.size.x * float(d.done), b.size.y)), Color("#3FCB7A"))
	_write(b.position + Vector2(0, 23), "Work of the whole crew", 11, Kit.DIM)
	if dead: return _write(r.position + Vector2(14, 108), "No signal", 15, Kit.WARM)
	for i in d.jobs.size():
		var x: Array = Freighter.JOBS[d.jobs[i][0]]
		var y: float = r.position.y + 100.0 + i * 27
		var q := Rect2(r.position.x + 14, y - 5, 19, 19)
		var done_: bool = d.jobs[i][1]
		bar.draw_rect(q, Color("#1C4A34") if done_ else Color(KIND[x[2]], 0.25))
		bar.draw_rect(q, Color("#3FCB7A") if done_ else KIND[x[2]], false, 1.5)
		if done_: bar.draw_polyline(PackedVector2Array([q.position + Vector2(4, 10), q.position + Vector2(8, 14), q.position + Vector2(15, 5)]), Color.WHITE, 2.5, true)
		else: StowawayJob.sign_(bar, q.get_center(), x[2], KIND[x[2]])
		var what := "%s: %s" % [x[0], x[1]]
		_write(Vector2(q.end.x + 9, y + 9), what, Kit.fits(what, 13, r.end.x - q.end.x - 18), Kit.DIM if done_ else Kit.TEXT)

func _working(s: Vector2) -> void:
	if cut:
		if d.broken: _middle(Stowaway.TROUBLES[d.broken.what][0], s.y * 0.84, 34, Kit.WARM)
		return
	if screen_ == "": _jobs(s)
	if d.broken:
		var x: Array = Stowaway.TROUBLES[d.broken.what]
		if x[1] > 0.0:
			var k := 0.5 + 0.5 * sin(c.now * 6.0)
			for i in 3: bar.draw_rect(Rect2(Vector2.ZERO, s).grow(-i * 6), Color(1.0, 0.3, 0.2, (0.5 - i * 0.14) * k), false, 7)
			_middle("%s: %d s" % [x[0], ceili(left(d.broken.ends))], 92, 26, Kit.WARM)
			_middle(x[2] + (".  One helm is held!" if d.broken.what == "course" and d.broken.fixed else ""), 118, 15, Kit.TEXT)
		else: _middle(x[2], 92, 17, Kit.WARM)
	elif watch and c.now - watch.t < 6.0 and watch.new: _middle("%s did not report for the watch. Look for them, or call everybody to the bridge." % seat(watch.new[0]).name, 92, 18, Kit.WARM)
	elif watch and c.now - watch.t < 3.5 and d.me >= 0 and not d.ghost: _middle("The watch changes. You are on duty now: %s." % Stowaway.duty(d.posts[d.me], int((c.view.time - d.clock) / Stowaway.WATCH)), 92, 17, Kit.TEXT)
	elif d.missing and not d.ghost: _middle("Missing: %s" % ", ".join(d.missing.map(func(i): return seat(i).name)), 92, 15, Kit.WARM)
	if d.me == d.brig and d.me >= 0: _middle("You are locked in the Brig until the next meeting, or until they let you out.", s.y - 118, 16, Kit.WARM)
	elif d.bad and not d.ghost:
		var ice := left(d.ice_at)
		var wait := left(d.cut_at)
		var door := left(d.door_at)
		var x := "Ice: %s     " % ("ready" if ice <= 0 else str(ceili(ice)))
		x += "[key:1] Lights   [key:2] Leak   [key:3] Course   [key:4] Radio" if wait <= 0 and d.broken.is_empty() else "Break something: %s" % (str(ceili(wait)) if wait > 0 else "not now")
		if Controls.pad: sly.text = "Ice: %s     [key:2] %s   [key:1] Another" % ["ready" if ice <= 0 else str(ceili(ice)), Stowaway.TROUBLES[Stowaway.ORDER[plan]][0] + ("" if (door if plan == 4 else wait) <= 0 else " in %d s" % ceili(door if plan == 4 else wait))]
		else: sly.text = x + ("   [key:5] Lock the doors" if door <= 0 else "   Doors: %d" % ceili(door))
	elif d.ghost and d.me >= 0: _middle("Only ghosts see you. Your jobs still count.", s.y - 118, 15, Kit.DIM)

## Time stands still: everybody looks for evidence.
func _asking(s: Vector2) -> void:
	var name_: String = seat(d.case_of).get("name", "")
	if cut:
		_middle("%s was found frozen." % name_, s.y * 0.84, 34, Color("#BFEFFF"))
		return _middle("Found by %s" % seat(called.get("by", 0)).get("name", ""), s.y * 0.84 + 30, 17, Kit.TEXT)
	var n: int = d.case.filter(func(x): return x.found).size()
	_middle("Inquiry: who froze %s?" % name_, 88, 24, Color("#BFEFFF"))
	_middle("Look for evidence: %d of %d found.  %d s until all meet on the bridge" % [n, d.case.size(), ceili(left(d.ends))], 113, 15, Kit.TEXT)
	if n == 0: return
	var r := Rect2(16, 16, 330, 34 + n * 50)
	_card(r)
	_write(r.position + Vector2(14, 24), "Evidence", 16, Kit.GLOW)
	var y: float = r.position.y + 48.0
	for k in d.case.size(): if d.case[k].found:
		var x := clue(d.case[k])
		var new := clampf(1.0 - (c.now - fresh[1]) / 2.0, 0, 1) if fresh[0] == k else 0.0
		if new > 0.0: bar.draw_rect(Rect2(r.position.x + 6, y - 16, r.size.x - 12, 44), Color(Kit.GLOW, 0.3 * new))
		_write(Vector2(r.position.x + 14, y), x[0], 14, Kit.TEXT)
		var t: String = x[1]
		while _wide(t, 12) > r.size.x - 28: t = t.left(-5) + "..."
		_write(Vector2(r.position.x + 14, y + 19), t, 12, Kit.DIM.lerp(Kit.TEXT, 0.4))
		y += 50

func _judged(s: Vector2) -> void:
	if verdict.is_empty() or cut.is_empty(): return
	var y := s.y * 0.84
	if verdict.out >= 0:
		if cut.t > 0.5: _middle("%s leaves through the airlock." % seat(verdict.out).name, y, 32, Kit.TEXT)
		if cut.t > 2.9: _middle("That was the Stowaway!" if verdict.was else "That was not the Stowaway. They are still on board.", y + 34, 22, Kit.GOOD if verdict.was else Kit.WARM)
	elif verdict.brig >= 0:
		_middle("%s is locked in the Brig." % seat(verdict.brig).name, y, 32, Kit.TEXT)
		_middle("Not half of the votes, so not the airlock. Until the next meeting they can do nothing.", y + 32, 17, Kit.DIM)

func _epilogue(s: Vector2) -> void:
	var t: float = c.now - over.t
	var a := clampf(t / 1.2, 0, 1)
	var good: bool = over.won == "good"
	bar.draw_rect(Rect2(Vector2.ZERO, s), Color(0.01, 0.015, 0.045, 0.5 * a))
	var y := s.y * 0.2
	var mine: bool = d.me >= 0 and (d.bad != good)
	_middle(("The crew wins" if good else "The Stowaway wins") if d.me < 0 else ("You win" if mine else "You lose"), y, 50, Color(Kit.GOOD if good == (d.me < 0 or mine) or mine else Kit.WARM, a))
	var lines: PackedStringArray = over.why.split(". ")
	for i in lines.size(): _middle(lines[i].trim_suffix(".") + ".", y + 40 + i * 24, 18, Color(1, 1, 1, a))
	y += 62 + lines.size() * 24
	_middle("The Stowaway: %s" % ", ".join(over.bad.map(func(i): return over.names[i])), y, 20, Color("#FF9A8C", clampf(t - 1.5, 0, 1)))
	y += 34
	for i in over.story.size(): # the log of this voyage
		var e: Array = over.story[i]
		_middle("%d:%02d   %s" % [e[0] / 60, e[0] % 60, e[1]], y + i * 23, 15, Color(Kit.TEXT.lerp(Kit.DIM, 0.4), clampf(t - 2.4 - i * 0.35, 0, 1)))

## What the crew says, over their heads.
func _bubbles() -> void:
	for i in words: if words[i][1] > c.now and crew.has(i) and crew[i].node.visible: bubble(bar, i, words[i][0], minf(1.0, (words[i][1] - c.now) * 3.0))

func bubble(on: Control, i: int, text: String, a := 1.0, col := Kit.TEXT) -> void:
	var at := _where(i)
	if i == d.me or at.y < -10.0: return
	var free := Vector2(8, on.size.x - 8) if on == bar else Vector2(on.size.x * 0.2, on.size.x * 0.78) # not over the lists
	var p := pos(at + Vector3(0, 2.42, 0))
	var cam: Camera3D = c.view.cam
	if cam.is_position_behind(p): return
	var q: Vector2 = cam.unproject_position(p) * (on.size / cam.get_viewport().get_visible_rect().size)
	var w := Kit.bold().get_string_size(Words.say(text), HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	var r := Rect2(q - Vector2(w / 2 + 10, 30), Vector2(w + 20, 26))
	if q.x < free.x or q.x > free.y: return
	r.position.x = clampf(r.position.x, free.x, free.y - r.size.x)
	on.draw_rect(r, Color(0.04, 0.07, 0.16, 0.88 * a))
	on.draw_rect(r, Color(Kit.LINE, a), false, 1.5)
	on.draw_colored_polygon(PackedVector2Array([Vector2(q.x - 6, r.end.y), Vector2(q.x + 6, r.end.y), Vector2(q.x, r.end.y + 7)]), Color(0.04, 0.07, 0.16, 0.88 * a))
	on.draw_string(Kit.bold(), r.position + Vector2(10, 18), Words.say(text), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(col, a))
