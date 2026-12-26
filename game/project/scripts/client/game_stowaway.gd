extends GameView
## Stowaway on the player's side: the crew the server moves, consoles, what can be done here, alarms, and the screens for
## the Muster (stowaway_muster.gd) and the small jobs (stowaway_job.gd). The rules: server/round_stowaway.gd.

const KIND := {"code": Color("#4FA8FF"), "gauge": Color("#5CE1FF"), "cables": Color("#FFA63D"), "sort": Color("#7BE07B")}
var world: Node3D ## all that stands on the ship
var crew := {} ## seat -> {node, label, path, t0, face}: those who are run by the server
var frozen := {} ## seat -> their block of ice
var signs := {} ## number of a job -> its console
var said := {} ## seat -> [text, when]
var voted := {}
var verdict := {}
var called := {} ## who called the Muster and why
var where := "" ## the room this player was in when it was called
var screen_ := "" ## "", "job", "fix", "muster"
var now := [] ## what the key F does here: [what, number, text]
var reveal := 0.0
var last_mode := -1
var bar: Control
var list: VBoxContainer
var alarm: Label
var act_t := 0.0
var night: GradientTexture2D ## what one still sees without light
var dim := 0.0
var sly: KeyText ## what the Stowaway can do now

# ------------------------------------------------------------------ the ship
func setup() -> void:
	if world == null: _build()
	now = []
	if d.mode >= 0:
		for i in d.ways: _way(int(i), d.ways[i][0], d.ways[i][1], d.ways[i][2])
		for i in crew: crew[i].node.visible = d.ways.has(i)
		for i in frozen.keys(): if not d.bodies.any(func(b): return b[0] == i): _thaw(i)
		for b in d.bodies: _freeze(b[0], b[1])
	if d.mode != last_mode:
		if d.mode == Stowaway.INTRO:
			c.sfx.play("chime", -4, 0.7 if d.bad else 1.2)
		if d.mode == Stowaway.WORK: _close()
		if d.mode == Stowaway.MUSTER and not on_screen(): _open("muster")
		last_mode = d.mode
	_list()

func pos(p: Vector3) -> Vector3: return c.view.loc(Stage.at(d.slot, p))
func me() -> Vector3: return Stage.local(d.slot, c.player.pos())

func _build() -> void:
	world = Node3D.new()
	c.view.add_child(world)
	for k in Freighter.JOBS.size():
		var j: Array = Freighter.JOBS[k]
		signs[k] = _stand(StowawayProps.console(KIND[j[2]]), Vector3(j[3] + 0.5, 1, j[4] + 0.5), j[5])
	for p in Freighter.PANELS: _stand(StowawayProps.panel(p[0]), Vector3(p[2] + 0.5, 1, p[3] + 0.5), p[4])
	for k in Freighter.DUCTS.size(): _stand(StowawayProps.duct(), Freighter.duct_at(k), 2)
	_stand(StowawayProps.bell(), Vector3(0.5, 2, -4.5), 2)
	# over the HUD
	bar = Control.new()
	c.ui.full(bar)
	add_child(bar)
	bar.draw.connect(_paint)
	list = Kit.col([], 3)
	add_child(list)
	list.position = Vector2(18, 64)
	alarm = Kit.label("", 22, Kit.WARM)
	sly = Kit.keys("", 15, Color("#FF9A8C"))
	sly.align = HORIZONTAL_ALIGNMENT_CENTER
	add_child(sly)
	sly.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	sly.offset_top = -134
	sly.offset_bottom = -108

func _stand(m: Mesh, at: Vector3, face: int) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.set_meta("at", at)
	n.rotation.y = [PI, PI / 2, 0.0, -PI / 2][face]
	n.visibility_range_end = 60.0
	world.add_child(n)
	return n

func done() -> void:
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
		crew[i] = {"node": a, "label": _label(a, seat(i).get("name", "")), "path": PackedVector3Array(), "t0": 0.0, "face": 0.0}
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

func _way(i: int, path: PackedVector3Array, t0: float, face: float) -> void:
	var m := _member(i)
	m.path = path
	m.t0 = t0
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
	if p.has("card"): a.set_skin(p.card.skin)
	else: a.wear(GameView.look_of(seat(i)))
	a.extra = {"arm_r": Vector3(1.9, 0, 0.3), "arm_l": Vector3(1.6, 0, -0.4), "head": Vector3(0.2, 0.3, 0)}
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
	for n in world.get_children(): if n.has_meta("at"): n.position = pos(n.get_meta("at"))
	for i in crew:
		var m: Dictionary = crew[i]
		if not m.node.visible or m.path.is_empty(): continue
		var a: Array = Freighter.along(m.path, c.view.time - m.t0, Stowaway.SPEED)
		m.node.position = pos(a[0])
		var walks: bool = a[1] != Vector3.ZERO
		var to: float = atan2(-a[1].x, -a[1].z) if walks else m.face
		m.node.rotation.y = lerp_angle(m.node.rotation.y, to, 1.0 - exp(-10.0 * dt))
		m.node.distance = m.node.position.distance_to(c.view.cam.position)
		m.node.extra = {} if walks or d.mode != Stowaway.WORK else {"arm_r": Vector3(1.1 + 0.12 * sin(c.now * 7.0 + i), 0, 0), "arm_l": Vector3(1.1 + 0.12 * sin(c.now * 6.0 + i * 2), 0, 0)}
		m.node.animate(dt, Avatar.WALK if walks else Avatar.STAND, 0.0, {"vel": Vector3(0, 0, -Stowaway.SPEED if walks else 0.0)})
		m.label.visible = a[0].distance_to(here) < far and Freighter.sees(here, a[0])
	for p in c.ents.people.values(): # nobody's name shines through the walls
		var at := Stage.local(d.slot, p.pos)
		p.label.visible = at.distance_to(here) < far and Freighter.sees(here, at)
	if act_t > 0.12 and d.mode == Stowaway.WORK:
		act_t = 0.0
		now = _near(here)
	bar.queue_redraw()

# ------------------------------------------------------------------ what can be done here
func _near(at: Vector3) -> Array:
	if d.me < 0: return []
	if not d.ghost:
		for i in frozen: if frozen[i].get_meta("at").distance_to(at) < 5.0: return ["report", -1, "Call a Muster: %s is iced" % seat(i).get("name", "")]
		var b: Dictionary = d.broken
		if b: for k in Freighter.PANELS.size():
			if Freighter.PANELS[k][0] == b.what and not b.fixed.has(k) and Freighter.panel_at(k).distance_to(at) < 2.6: return ["fix", k, "Switch the lights on" if b.what == "lights" else "Close the valve"]
	for j in d.jobs: if not j[1] and Freighter.job_at(j[0]).distance_to(at) < 2.4: return ["job", j[0], Freighter.JOBS[j[0]][1] + ("  (only for show)" if d.bad else "")]
	if d.ghost: return []
	if d.bad: for k in Freighter.DUCTS.size(): if Freighter.duct_at(k).distance_to(at) < 2.0:
		var out: Array = Freighter.DUCTS[k][2]
		return ["duct", out[0], "Slip through the duct to the %s" % Freighter.room_name(Freighter.duct_at(out[0])), out]
	if d.bells > 0 and Freighter.BELL.distance_to(at) < 4.8 and d.broken.get("what", "") != "leak":
		return ["bell", -1, "Ring for a Muster  (once a game)"] if c.view.time >= d.bell_at else []
	return []

func _prey(at: Vector3) -> int: ## who the Stowaway could ice now
	if not d.bad or d.ghost or d.mode != Stowaway.WORK: return -1
	var best := -1
	var near := Stowaway.REACH
	for i in round_.seats.size():
		if i == d.me or i in d.mates or i in d.known or frozen.has(i): continue
		var p := _where(i)
		if p.distance_to(at) < near:
			near = p.distance_to(at)
			best = i
	return best

func _where(i: int) -> Vector3:
	if crew.has(i): return Freighter.along(crew[i].path, c.view.time - crew[i].t0, Stowaway.SPEED)[0] if crew[i].node.visible and not crew[i].path.is_empty() else Vector3(0, -99, 0)
	var p: Dictionary = c.ents.people.get(int(seat(i).get("peer", 0)), {})
	return Stage.local(d.slot, p.pos) if not p.is_empty() and c.now - p.get("seen", -9.0) < 1.5 else Vector3(0, -99, 0)

func says(_t: Dictionary, _i: Dictionary) -> String:
	if d.mode != Stowaway.WORK: return " "
	var out := []
	var at := me()
	var k := _prey(at)
	if k >= 0:
		var left_ := left(d.ice_at)
		out.append("[key:R] Ice %s" % seat(k).name if left_ <= 0 else "Too warm still: %d" % ceili(left_))
	if now: out.append("[key:F] " + now[2])
	return "     ".join(out) if out else " "

func bag() -> bool: return false
func place() -> Array: return ["Freighter", Freighter.room_name(me()), "", ""] if d.get("mode", -1) >= 0 else ["Freighter", "", "", ""]
func use(_t: Dictionary, _i: Dictionary) -> bool: return true
func key(k: Key) -> bool:
	if d.mode in [Stowaway.MUSTER, Stowaway.VERDICT]:
		if k == KEY_F: _open("muster")
		return k == KEY_F
	if d.mode != Stowaway.WORK: return k in [KEY_F, KEY_R]
	match k:
		KEY_F:
			if now.is_empty(): return true
			match now[0]:
				"job", "fix":
					do(now[0], [now[1]])
					_open(now[0])
				"duct": do("duct", [now[3][0]] if c.player.yaw == INF else [_ahead(now[3])])
				_: do(now[0])
			return true
		KEY_R:
			var i := _prey(me())
			if i >= 0: do("ice", [i])
			return true
		KEY_1, KEY_2:
			if d.bad and not d.ghost: do("cut", ["lights" if k == KEY_1 else "leak"])
			return d.bad
	return false

func _ahead(ducts: Array) -> int: ## of two ways through a duct, the one the player looks towards
	var look := Vector3(-sin(c.player.yaw), 0, -cos(c.player.yaw))
	var best: int = ducts[0]
	for k in ducts: if (Freighter.duct_at(k) - me()).normalized().dot(look) > (Freighter.duct_at(best) - me()).normalized().dot(look): best = k
	return best

func marks() -> Array:
	var out := []
	if d.mode != Stowaway.WORK or d.me < 0: return out
	var add := func(n: String, p: Vector3, col: Color, main := false) -> void: out.append({"name": n, "at": pos(p + Vector3(0, 1.4, 0)), "dist": p.distance_to(me()), "color": col, "main": main})
	if d.broken and not d.ghost: for k in Freighter.PANELS.size():
		if Freighter.PANELS[k][0] == d.broken.what and not d.broken.fixed.has(k): add.call("Repair", Freighter.panel_at(k), Kit.WARM, true)
	for j in d.jobs: if not j[1]: add.call(Freighter.JOBS[j[0]][1], Freighter.job_at(j[0]), KIND[Freighter.JOBS[j[0]][2]])
	return out

# ------------------------------------------------------------------ news
func news(k: String, x: Dictionary) -> void:
	if world == null: return
	match k:
		"way": _way(x.i, x.path, x.t0, x.face)
		"body": _freeze(x.i, x.pos)
		"done": d.done = x.done
		"mine":
			d.jobs = x.jobs
			_list()
		"known":
			d.known = x.known
			d.done = x.done
		"broken":
			if x.broken and not d.broken: c.sfx.play("chime", -2, 0.45)
			d.broken = x.broken
			d.cut_at = x.cut_at
			if screen_ == "fix": _close()
		"muster":
			where = Freighter.room_name(me())
			called = x
			voted = {}
			said = {}
			verdict = {}
			d.ends = x.ends
			d.known = x.known
			c.sfx.play("chime", 0, 0.6)
			_open("muster")
		"vote":
			voted[x.i] = true
			c.sfx.play("pop", -12, 1.4)
		"say": said[x.i] = [_text(x), c.now]
		"verdict":
			verdict = x
			d.mode = Stowaway.VERDICT
			last_mode = d.mode
			d.ends = x.ends
			d.known = x.known
			c.sfx.play("chime", -3, 1.0 if x.was else 0.7)
		"over":
			verdict = {}
			_close()

func _text(x: Dictionary) -> String:
	var t: String = Stowaway.SAYS[x.what]
	match x.what:
		"where": return t % (Freighter.ROOMS[x.n][0] if x.n >= 0 else "corridor")
		"suspect", "clear": return t % ("you" if x.n == d.me and x.what == "suspect" else seat(x.n).get("name", ""))
	return t

func changed() -> void:
	if world: _list()

# ------------------------------------------------------------------ screens
func on_screen() -> bool: return screen_ != "" and d.get("mode", -1) >= Stowaway.WORK
func _open(what: String) -> void:
	screen_ = what
	if c.menu == null: c.ui.open("games")
func _close() -> void:
	if screen_ != "" and c.ui.name_ == "games": c.ui.close()
	screen_ = ""
func table() -> GameTable:
	if screen_ == "muster": return StowawayMuster.new()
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
func _list() -> void:
	Kit.clear(list)
	if d.get("mode", -1) < 0 or d.me < 0: return
	list.add_child(Kit.label("You are the Stowaway" if d.bad else ("You are a ghost" if d.ghost else "You are a Hand"), 17, Kit.BAD if d.bad else Kit.GLOW))
	if d.bad: for t in ["Ice everybody without being seen.", "Your jobs are only for show."]: list.add_child(Kit.label(t, 13, Kit.DIM))
	for j in d.jobs:
		var x: Array = Freighter.JOBS[j[0]]
		list.add_child(Kit.label("%s  %s: %s" % ["✓" if j[1] else "•", x[0], x[1]], 13, Kit.GOOD if j[1] else Kit.TEXT))

func _paint() -> void:
	if d.get("mode", -1) < 0: return
	var s := bar.size
	var f := Kit.bold()
	var mid := func(t: String, y: float, px: int, col: Color) -> void:
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		bar.draw_string_outline(f, Vector2((s.x - w) / 2, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 7, Color(0.01, 0.02, 0.06, 0.85))
		bar.draw_string(f, Vector2((s.x - w) / 2, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
	if dim > 0.0:
		if night == null:
			night = GradientTexture2D.new()
			night.gradient = Gradient.new()
			night.gradient.offsets = PackedFloat32Array([0.12, 0.62])
			night.gradient.colors = PackedColorArray([Color(0.004, 0.006, 0.02, 0.0), Color(0.004, 0.006, 0.02, 0.97)])
			night.fill = GradientTexture2D.FILL_RADIAL
			night.fill_from = Vector2(0.5, 0.5)
			night.fill_to = Vector2(1.0, 0.5)
		bar.draw_texture_rect(night, Rect2(Vector2.ZERO, s), false, Color(1, 1, 1, dim))
	# how far all jobs are
	var r := Rect2(18, 26, 250, 18)
	bar.draw_rect(r.grow(2), Color(Kit.LINE, 0.9))
	bar.draw_rect(r, Color("#0A1024"))
	bar.draw_rect(Rect2(r.position, Vector2(r.size.x * float(d.done), r.size.y)), Color("#3FCB7A"))
	bar.draw_string(f, Vector2(24, 40), "Jobs of the crew", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
	if reveal > 0 and d.me >= 0:
		var a := clampf(reveal, 0, 1) * clampf(Stowaway.INTRO_TIME - reveal, 0, 1)
		bar.draw_rect(Rect2(Vector2.ZERO, s), Color(0.01, 0.015, 0.045, 0.8 * a))
		mid.call("You are the Stowaway" if d.bad else "You are a Hand", s.y * 0.42, 54, Color("#FF6B5A" if d.bad else "#5CE1FF", a))
		var others: Array = d.mates.filter(func(i): return i != d.me).map(func(i): return seat(i).name)
		mid.call(("Ice the crew when nobody looks." + (" %s is with you." % others[0] if others else "")) if d.bad else "Do your jobs. One of you doesn't belong here.", s.y * 0.42 + 44, 20, Color(1, 1, 1, a))
	sly.visible = d.mode == Stowaway.WORK and d.bad and not d.ghost
	if d.mode != Stowaway.WORK: return
	if d.broken.get("what", "") == "leak":
		var left_ := left(d.broken.ends)
		var k := 0.5 + 0.5 * sin(c.now * 6.0)
		for i in 3: bar.draw_rect(Rect2(Vector2.ZERO, s).grow(-i * 6), Color(1.0, 0.3, 0.2, (0.5 - i * 0.14) * k), false, 7)
		mid.call("Coolant leak: %d s" % ceili(left_), 92, 26, Kit.WARM)
		mid.call("Close the valves in the Coolant room and the Medbay", 118, 15, Kit.TEXT)
	elif d.broken: mid.call("The lights are out. The switch is in the Engine room.", 92, 17, Kit.WARM)
	if d.bad and not d.ghost:
		var ice := left(d.ice_at)
		var cut := left(d.cut_at)
		sly.text = "Ice: %s     %s" % ["ready" if ice <= 0 else str(ceili(ice)), "[key:1] Lights out   [key:2] Coolant leak" if cut <= 0 else "Break something: %d" % ceili(cut)]
	elif d.ghost and d.me >= 0: mid.call("Only ghosts see you. Your jobs still count.", s.y - 118, 15, Kit.DIM)
