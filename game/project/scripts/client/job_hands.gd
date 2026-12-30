class_name JobHands
extends Node3D
## Work on foot as the player sees it: what they carry before them, the people they treat, and the scanner that leads a
## surveyor. The server says what is where (server/part_jobs.gd), the shapes are in job_art.gd.

const SLOW := {"stretcher": 3.0, "crate": 3.7, "glass": 3.7, "machine_part": 3.4} ## blocks a second with it in the hands
const FRAGILE := ["glass", "cooler", "stretcher", "machine_part", "express"]
const RANGE := 62.0 ## of the scanner
const SEE := 90.0

var c
var job ## part_jobs.gd
var node: MeshInstance3D
var what := ""
var rider: Alien ## who lies on the stretcher
var people := {} ## "which piece of work:name" -> Alien
var scan: Control
var level := 0.0 ## how strong the signal is
var ahead := 0.0 ## 1: they look right at it
var _beep := 0.0
var _fell := 0.0

func setup(part) -> void:
	job = part
	c = part.c
	scan = Control.new()
	scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scan.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	scan.position = Vector2(-150, -196)
	scan.size = Vector2(300, 62)
	scan.visible = false
	scan.draw.connect(_draw_scan)
	c.ui.hud.add_child(scan)

func reset() -> void:
	_hold("", {})
	for k in people.keys(): _gone(k)
	scan.visible = false

func hold() -> Dictionary: return job.trip().get("hold", {}) if job.trip().get("state", "") == "work" else {}

func step(dt: float) -> void:
	var t: Dictionary = job.trip()
	var h := hold()
	_hold(h.get("thing", ""), {} if h.get("thing", "") != "stretcher" else (Jobs.work(t)[h.n].get("who", t.who) if int(h.n) >= 0 else t.who), dt)
	_people(t, h, dt)
	_scan(t, dt)

# ------------------------------------------------------------------ in the hands
func _hold(id: String, who: Dictionary, dt := 0.0) -> void:
	if id != what:
		what = id
		if node: node.queue_free()
		node = null
		rider = null
		if id == "": return
		node = SpotArt.node("job:thing-" + id)
		add_child(node)
		c.sfx.play("pop", -8, 0.8)
		if who.has("species"):
			rider = _person(who, node)
			rider.scale = Vector3.ONE / node.scale.x
			rider.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(rider.scale), Vector3(0, 0.26, -0.78))
	if node == null: return
	var p: Player = c.player
	node.visible = p.veh == ""
	var fwd := Basis(Vector3.UP, p.yaw)
	if id == "stretcher": # it floats on its own, one only pushes it
		node.transform = Transform3D(fwd.scaled(node.scale), p.l + fwd * Vector3(0, 0.62 + 0.03 * sin(c.now * 2.0), -1.75))
		if rider and rider.built():
			rider.visible = true
			if rider.move != "idle": rider.act("idle")
			rider.live(minf(dt, 0.2))
	elif p.third > 0: node.transform = Transform3D(fwd.scaled(node.scale), p.l + fwd * Vector3(0, 0.85, -0.62))
	else: # sinks out of the way when one looks down at what one does
		var at: Transform3D = c.view.cam.transform * Transform3D(Basis(Vector3.UP, 0.35), Vector3(-0.12, -0.66, -0.95))
		node.transform = Transform3D(at.basis.scaled_local(Vector3.ONE * 0.62), at.origin)

## On foot, before the player moves: with a load one walks slower, and a fall is felt by what one carries.
func push(p: Player, _dt: float) -> void:
	if what == "" or p.fly: return
	if SLOW.has(what):
		p.sprinting = false
		var v := Vector2(p.vel.x, p.vel.z).limit_length(SLOW[what])
		p.vel.x = v.x
		p.vel.z = v.y
	if p.ground and _fell < -11.0 and what in FRAGILE:
		job.bump(clampf(-_fell / 11.0, 1.0, 3.0))
		c.sfx.play("stone", -6, 1.4)
	_fell = 0.0 if p.ground else p.vel.y

# ------------------------------------------------------------------ people
func _person(who: Dictionary, on: Node3D) -> Alien:
	var a := Alien.new()
	a.visible = false
	on.add_child(a)
	a.wear(TaxiRide.look(who))
	if c.view.body >= 0 and not Data.planets[c.view.body].get("breathable", true): a.set_gear("space_helmet", "space_suit", "oxygen_tank")
	return a

func _gone(k: String) -> void:
	people[k].queue_free()
	people.erase(k)

## Does this trip draw them already? Then taxi_ride.gd leaves them out.
func has(who: Dictionary, st: Dictionary) -> bool: return st.get("work", []).any(func(o): return o.has("who") and o.who.name == who.get("name", ""))

func _people(t: Dictionary, h: Dictionary, dt: float) -> void:
	var here := {}
	var st: Dictionary = {} if t.is_empty() else job.stop()
	if st and int(st.b) == c.view.body and st.has("at"):
		var l: Array = st.get("work", []).duplicate()
		for o in st.get("work", []): if o.kind == "drop-stretcher" and Jobs.done(o) and o.has("x"): # now they lie in the bed
			l.append({"kind": "patient", "bed": true, "who": t.who, "at": 0, "steps": [{}], "x": o.x, "y": o.y + 0.3, "z": o.z, "yaw": o.yaw})
		for i in l.size():
			var o: Dictionary = l[i]
			if not o.has("who") or not o.has("x"): continue
			var lies: bool = o.kind == "patient"
			if lies and (int(h.get("n", -1)) == i or Jobs.done(o) and o.steps[-1].has("take")): continue
			var at: Vector3 = c.view.loc([o.x, o.y, o.z])
			var far := at.distance_to(c.player.l)
			if far > SEE: continue
			var k := "%d:%s" % [i, o.who.name]
			here[k] = true
			if not people.has(k):
				people[k] = _person(o.who, self)
				c.part("aliens")._label(people[k], o.who.name)
			var a: Alien = people[k]
			a.visible = a.built()
			if not a.visible: continue
			a.distance = far
			var to: Vector3 = c.player.l - at
			var face := atan2(-to.x, -to.z)
			var move := "idle"
			if lies and not Jobs.done(o): a.transform = Transform3D(Basis(Vector3.UP, o.yaw) * Basis(Vector3.RIGHT, PI / 2), at + Basis(Vector3.UP, o.yaw) * Vector3(0, 0.24, -0.82))
			else:
				var side := Basis(Vector3.UP, o.yaw) * (Vector3(1.3, 0, 0) if lies else Vector3(0, 0, -1.5))
				a.transform = Transform3D(Basis(Vector3.UP, lerp_angle(a.rotation.y, face, 1.0 - exp(-6.0 * dt)) if absf(a.rotation.x) < 0.1 else face), at + side)
				move = "wave" if lies and fmod(c.now + i * 3.0, 9.0) < 2.4 else ("explain" if not lies and Jobs.done(o) else "idle")
			if a.move != move: a.act(move, 1.0, 0.25)
			a.live(minf(dt, 0.2))
	for k in people.keys(): if not here.has(k): _gone(k)

# ------------------------------------------------------------------ the scanner
func _scan(t: Dictionary, dt: float) -> void:
	var near := {}
	var best := INF
	if t.get("state", "") == "work" and c.player.veh == "" and what == "" and int(Jobs.now_at(t).b) == c.view.body and c.ui.name_ == "":
		for o in Jobs.work(t): if o.get("find", false) and not o.get("found", false) and o.has("x"):
			var far: Vector3 = c.view.loc([o.x, o.y, o.z]) - c.player.l
			if Vector2(far.x, far.z).length() < best:
				best = Vector2(far.x, far.z).length()
				near = o
	scan.visible = not near.is_empty()
	if near.is_empty(): return
	var d: Vector3 = c.view.loc([near.x, near.y, near.z]) - c.player.l
	ahead = Vector2(d.x, d.z).normalized().dot(Vector2(-sin(c.player.yaw), -cos(c.player.yaw)))
	level = clampf(1.0 - (best - 4.0) / RANGE, 0.08, 1.0) * (0.45 + 0.55 * clampf(0.5 + ahead * 0.75, 0.0, 1.0))
	_beep -= dt
	if _beep <= 0.0:
		_beep = lerpf(1.5, 0.16, level)
		c.sfx.play("pop", -20 + 8 * level, 1.2 + level)
	scan.queue_redraw()

func _draw_scan() -> void:
	var col := Color(Jobs.of("survey").color)
	scan.draw_style_box(Kit.box(Color(c.ui.ground, 0.78), 6, 0, c.ui.edge), Rect2(0, 0, 300, 62))
	var f := Kit.bold()
	scan.draw_string(f, Vector2(14, 21), Words.say("Scanner"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Kit.TEXT)
	var t := "Turn and look around" if ahead < 0.55 else ("Right here" if level > 0.86 else ("Close, keep going" if level > 0.6 else "This way"))
	scan.draw_string(f, Vector2(110, 21), Words.say(t), HORIZONTAL_ALIGNMENT_RIGHT, 176, 13, col if ahead >= 0.55 else Kit.DIM)
	for i in 16:
		var on := level * 16.0 > i
		var r := Rect2(14 + i * 17.0, 50 - (6 + i * 1.1), 13, 6 + i * 1.1)
		scan.draw_rect(r, col.lerp(Kit.GOOD, i / 15.0) if on else Color(0.3, 0.38, 0.6, 0.3))
	scan.draw_circle(Vector2(290, 14), 0.1, col)
