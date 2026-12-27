class_name TaxiRide
extends Node3D
## What a driver sees of a ride in the world: the place to land, whoever waits there, gets in, brings or takes something and
## walks away, rocks in space and gusts in a storm. All of it is drawn for the driver only; where things are comes from the server.

const DRESS := {"tourist": [5, 5], "scientist": [8, 4], "worker": [3, 3], "merchant": [4, 5], "traveler": [1, 3], "urgent": [6, 0], "group": [5, 0],
	"climber": [1, 3], "lab": [8, 0], "freight": [3, 0], "accident": [3, 0], "mast": [3, 3], "water": [3, 0], "beacon": [3, 3], "part": [3, 0], "power": [3, 3], "measure": [8, 0], "doctor": [8, 0], "sample": [8, 0], "ruin": [8, 4], "storm_watch": [8, 0]} ## outfit, what is on the back (look.gd)
const SEE := 130.0 ## blocks: how far the passenger is drawn
const FAR := 1100.0 ## and the light over the place to land
const ROCKS := 14
const CLOSING := 150.0 ## how fast rocks come closer
const SLOW := 420.0 ## the most a taxi flies among them

var c
var job ## part_jobs.gd
var man: Alien
var name_: Label3D
var seen := "" ## who that is
var from := Vector3.ZERO ## the walk that goes on, on the map of the view
var state := ""
var since := 0.0
var last := {} ## the stop of the frame before
var gone := {} ## who walks away: {"at": [x, y, z], "b", "dir", "t"}
var yaw := 0.0
var stand: MeshInstance3D
var rocks: Array = [] ## [node, offset from the ship, radius, turn]
var next := 0.0
var gust := 0.0
var danger := "" ## "rocks" or "storm" now
var left := 0.0
var shook := 0.0

func setup(part) -> void:
	job = part
	c = part.c
	stand = MeshInstance3D.new()
	stand.mesh = _stand()
	stand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stand.visible = false
	add_child(stand)

func reset() -> void:
	_nobody()
	stand.visible = false
	danger = ""
	for r in rocks: r[0].visible = false
	state = ""
	gone = {}

static func look(who: Dictionary) -> Dictionary:
	var o := Look.random(int(who.get("seed", 1)), int(who.get("species", 0)), int(who.get("gender", 0)))
	var d: Array = DRESS.get(who.get("kind", ""), [])
	if d and not who.has("reg"):
		Look.dress(o, d[0])
		o.back = d[1]
		if who.kind == "tourist": o.head = 12 if o.gender == 1 else 10
	return o

# ------------------------------------------------------------------ every frame
func step(dt: float) -> void:
	var t: Dictionary = job.trip()
	if t.is_empty(): state = ""
	elif t.state != state:
		if state == "off" and t.state == "ride": _walk_on(t, last) # the next stop of a round
		state = t.state
		since = 0.0
	since += dt
	var st: Dictionary = job.stop()
	last = st
	stand.visible = false
	if st.has("at") and state in ["go", "ride"] and int(st.b) == c.view.body:
		var at: Vector3 = c.view.loc(st.at)
		if at.distance_to(c.player.l) < FAR:
			stand.visible = true
			stand.position = at + Vector3(0, 0.1, 0)
			var wide := Ships.radius(job.shift.item) + 1.0
			stand.scale = Vector3(wide, 1.0, wide)
	_person(t, dt)
	_danger(t, dt)

# ------------------------------------------------------------------ the passenger
func _nobody() -> void:
	if man: man.queue_free()
	man = null
	seen = ""

func _come(who: Dictionary) -> void:
	if seen == who.name: return
	_nobody()
	seen = who.name
	man = Alien.new()
	man.visible = false
	add_child(man)
	man.wear(look(who))
	if c.view.body >= 0 and not Data.planets[c.view.body].get("breathable", true): man.set_gear("space_helmet", "space_suit", "oxygen_tank")
	name_ = c.part("aliens")._label(man, who.name)

## Beside the door, on the side that is closer to a place.
func _door(to: Vector3) -> Vector3:
	var s: Dictionary = c.ents.ships.get(job.shift.get("ship", ""), {})
	if s.is_empty(): return to
	var b := Basis(Quaternion(s.q[0], s.q[1], s.q[2], s.q[3])) if c.player.veh != s.id else Basis(c.player.q)
	var at: Vector3 = c.view.loc(s.pos) if c.player.veh != s.id else c.player.l
	var side := signf((b.x).dot(to - at))
	var big: bool = float(Ships.spec(s.item).long) > 7.0
	var o := at + b * Vector3((3.4 if big else 2.6) * (side if side else 1.0), 0, -2.6 if big else -1.2)
	return Vector3(o.x, to.y, o.z)

## Who stands at the stop now, {} for nobody.
func _who(t: Dictionary, st: Dictionary) -> Dictionary:
	if t.who.has("player") or job.hands.has(t.who, st): return {}
	if t.load == "person" and state != "go" and Jobs.work(t): return {} # they came on a stretcher
	if st.has("who"): return st.who # whoever receives it there
	if state == "ride" or Jobs.silent(job.job(), t): return {}
	return t.who

func _person(t: Dictionary, dt: float) -> void:
	if gone:
		gone.t += dt
		if gone.t > 9.0 or gone.b != c.view.body: gone = {}
		elif man:
			var v: Vector3 = gone.dir * 1.5
			gone.at = [gone.at[0] + v.x * dt, gone.at[1], gone.at[2] + v.z * dt]
			return _show(c.view.loc(gone.at), gone.dir, gone.move, 1.0 - smoothstep(8.4, 9.0, gone.t), dt)
	if t.is_empty(): return _nobody()
	var st: Dictionary = job.stop()
	var who := _who(t, st)
	if not who.has("species") or not st.has("man") or int(st.b) != c.view.body: return _nobody()
	var at: Vector3 = c.view.loc(st.man)
	if at.distance_to(c.player.l) > SEE: return _nobody()
	_come(who)
	var full: float = maxf(0.5, float(t.get("wait", 4.0)))
	var cargo: bool = t.load == "cargo"
	var walk: String = job.job().people.get(who.get("kind", ""), {}).get("walk", "walk")
	var me: Vector3 = c.player.l - at
	var to := _door(at)
	match state:
		"go", "ride": _show(at, me, "wave" if me.length() < 75.0 and c.player.veh != "" else ("check_wrist" if fmod(since, 14.0) < 3.0 else "idle"), 1.0, dt)
		"work": _show(at, me, "point" if fmod(since, 11.0) < 2.6 else "idle", 1.0, dt)
		"board":
			if Jobs.work(t): _show(at, me, "cheer", 1.0, dt) # the player did it with their own hands
			elif cargo: _bring(at, to, since / full, "walk_carry", "walk", dt)
			else:
				var k := clampf(since / (full * 0.85), 0.0, 1.0)
				_show(at.lerp(to, k), to - at, walk, 1.0 - smoothstep(0.9, 1.0, k), dt)
		"off":
			if Jobs.work(t): _show(at, me, "cheer", 1.0, dt) # the player did it with their own hands
			elif st.has("who"): _bring(at, to, since / full, "walk", "walk_carry", dt)
			else:
				var k := clampf(since / full, 0.0, 1.0)
				_show(to.lerp(at, k), at - to, walk, smoothstep(0.0, 0.12, k), dt)

## To the ship and back.
func _bring(at: Vector3, to: Vector3, k: float, there: String, back: String, dt: float) -> void:
	if k < 0.5: _show(at.lerp(to, clampf(k / 0.45, 0.0, 1.0)), to - at, there if k < 0.45 else "idle", 1.0, dt)
	else: _show(to.lerp(at, clampf((k - 0.5) / 0.45, 0.0, 1.0)), at - to, back, 1.0, dt)

func _show(at: Vector3, dir: Vector3, move: String, size: float, dt: float) -> void:
	man.visible = man.built() and size > 0.02
	if not man.visible: return
	man.position = at
	man.scale = Vector3.ONE * maxf(0.02, size)
	if Vector2(dir.x, dir.z).length() > 0.05: yaw = lerp_angle(yaw, atan2(-dir.x, -dir.z), 1.0 - exp(-9.0 * dt))
	man.rotation.y = yaw
	man.distance = at.distance_to(c.player.l)
	if man.move != move: man.act(move, 1.0, 0.25)
	man.live(minf(dt, 0.2))

## The ride is over: they walk on.
func bye(t: Dictionary) -> void: _walk_on(t, t.to)
func _walk_on(t: Dictionary, st: Dictionary) -> void:
	if man == null or not st.has("man") or int(st.b) != c.view.body: return
	var at: Vector3 = c.view.loc(st.man)
	var d := at - _door(at)
	gone = {"move": "walk_carry" if st.has("who") and not Jobs.at_end(t) else "walk", "at": st.man.duplicate(), "b": int(st.b), "dir": Vector3(d.x, 0, d.z).normalized() if d.length() > 0.1 else Vector3.FORWARD, "t": 0.0}

# ------------------------------------------------------------------ what is dangerous
## The most a taxi may fly right now.
func cap() -> float: return SLOW if danger == "rocks" else INF

func _danger(t: Dictionary, dt: float) -> void:
	var r: Dictionary = t.get("rough", {})
	if danger == "" and r and state == "ride":
		danger = r.kind
		left = float(r.left)
		next = 1.0
	elif danger != "" and (r.is_empty() or state != "ride"): danger = ""
	var p: Player = c.player
	var flies: bool = p.veh == job.shift.get("ship", "-") and p.pilot
	if danger == "rocks" and flies and c.view.body < 0: _throw(dt)
	elif danger == "storm" and flies and c.view.body >= 0: _blow(dt)
	_drift(dt)
	# a crash, a shot: whoever sits in the back feels it too
	if flies and state == "ride" and p.shake >= 0.3 and shook < 0.2 and danger != "storm": job.bump(1.2)
	shook = p.shake

func _throw(dt: float) -> void:
	next -= dt
	if next > 0.0: return
	next = randf_range(0.5, 0.95)
	var i := rocks.size()
	for k in rocks.size(): if not rocks[k][0].visible: i = k
	if i == rocks.size():
		if i >= ROCKS: return
		var n := Node3D.new()
		for m in [_boulder(i % 3), _tail()]:
			var q := MeshInstance3D.new()
			q.mesh = m
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(q)
		add_child(n)
		rocks.append([n, Vector3.ZERO, 1.0, Vector3.ONE])
	var b := Basis(c.player.flight.aim)
	var a := randf() * TAU
	var off := randf_range(0.0, 7.0) if randf() < 0.42 else randf_range(15.0, 95.0)
	rocks[i][1] = b * Vector3(cos(a) * off, sin(a) * off, -520.0)
	rocks[i][2] = randf_range(2.4, 5.0) if off < 15.0 else randf_range(3.0, minf(16.0, off * 0.32))
	rocks[i][3] = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))
	rocks[i][0].visible = true

func _drift(dt: float) -> void:
	var p: Player = c.player
	var fwd := Basis(p.flight.aim) * Vector3.FORWARD
	var wide: float = Ships.spec(job.shift.get("item", "taxi_cab")).half * 0.62
	for r in rocks:
		if not r[0].visible: continue
		r[1] -= fwd * CLOSING * clampf(absf(p.speed) / 200.0, 0.35, 1.0) * dt
		r[0].position = p.l + r[1]
		r[0].basis = Basis(p.flight.aim).scaled(Vector3.ONE * r[2])
		r[0].get_child(0).rotation += r[3] * dt
		if r[1].length() < r[2] + wide:
			r[0].visible = false
			p.shake = 0.5
			shook = 0.5
			c.sfx.play("stone", 0, 0.5)
			c.sfx.play("boom", -8, 1.4)
			job.bump(clampf(r[2] / 3.0, 1.0, 3.0))
		elif r[1].dot(fwd) < -70.0 or p.view.body >= 0: r[0].visible = false

func _blow(dt: float) -> void:
	gust -= dt
	if gust > 0.0: return
	gust = randf_range(1.1, 2.4)
	var p: Player = c.player
	if p.flight.mode != Flight.FLY: return
	p.shake = maxf(p.shake, 0.28)
	p.flight.slide.x += randf_range(5.0, 11.0) * (1.0 if randf() < 0.5 else -1.0)
	c.sfx.play("stone", -14, 0.35)
	if absf(p.speed) > 0.6 * p.c.ents.ships[p.veh].get("top", 90.0): job.bump(0.8) # slower is smoother

# ------------------------------------------------------------------ shapes
static var _made := {}
## The glow behind a rock that burns up: long, bright at the rock and gone at the end. Points away from the ship.
static func _tail() -> ArrayMesh:
	if not _made.has("tail"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in [[1.15, 11.0, Color(1.0, 0.45, 0.14, 0.34)], [0.7, 6.0, Color(1.0, 0.82, 0.5, 0.45)]]:
			for i in 10:
				var a := TAU * i / 10.0
				var b := TAU * (i + 1) / 10.0
				st.set_color(q[2])
				st.add_vertex(Vector3(cos(a), sin(a), 0) * q[0])
				st.set_color(q[2])
				st.add_vertex(Vector3(cos(b), sin(b), 0) * q[0])
				st.set_color(Color(q[2], 0.0))
				st.add_vertex(Vector3(0, 0, -float(q[1])))
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo = true
		st.set_material(mat)
		_made.tail = st.commit()
	return _made.tail

static func _boulder(i: int) -> ArrayMesh:
	if not _made.has(i):
		var m := Rocks.boulder(3.2, 40 + i)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.albedo_color = [Color("8b7f92"), Color("77707f"), Color("9a857a")][i]
		mat.emission_enabled = true # seen against the dark, also on the side away from the sun
		mat.emission = mat.albedo_color * 0.32
		mat.roughness = 0.95
		m.surface_set_material(0, mat)
		_made[i] = m
	return _made[i]

## A lit ring one block wide around, with the M in it, and a column of light over it that is seen from far off.
static func _stand() -> ArrayMesh:
	var v := PackedVector3Array(); var k := PackedColorArray()
	var add := func(a: Vector3, b: Vector3, q: Vector3, d: Vector3, ca: Color, cb: Color) -> void:
		v.append_array([a, b, q, a, q, d])
		k.append_array([ca, ca, cb, ca, cb, cb])
	var warm := Color(1.0, 0.65, 0.24, 0.85)
	const N := 48
	for i in N:
		var a := Vector3(cos(TAU * i / N), 0, sin(TAU * i / N))
		var b := Vector3(cos(TAU * (i + 1) / N), 0, sin(TAU * (i + 1) / N))
		add.call(a * 0.95, b * 0.95, b, a, warm, warm)
		if i % 12 < 7: add.call(a * 0.85, b * 0.85, b * 0.88, a * 0.88, warm, warm)
		add.call(a, b, b + Vector3(0, 1.3, 0), a + Vector3(0, 1.3, 0), Color(warm, 0.4), Color(warm, 0.0))
	for s in [-1.0, 1.0]: # the M
		add.call(Vector3(s * 0.34 - 0.05, 0, 0.36), Vector3(s * 0.34 + 0.05, 0, 0.36), Vector3(s * 0.34 + 0.05, 0, -0.36), Vector3(s * 0.34 - 0.05, 0, -0.36), warm, warm)
		add.call(Vector3(s * 0.34 - 0.05, 0, -0.36), Vector3(s * 0.34 + 0.05, 0, -0.36), Vector3(0.05, 0, 0.14), Vector3(-0.05, 0, 0.14), warm, warm)
	for i in 8: # the column
		var a := Vector3(cos(TAU * i / 8), 0, sin(TAU * i / 8)) * 0.09
		var b := Vector3(cos(TAU * (i + 1) / 8), 0, sin(TAU * (i + 1) / 8)) * 0.09
		add.call(a, b, b + Vector3(0, 90, 0), a + Vector3(0, 90, 0), Color(warm, 0.35), Color(warm, 0.0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = k
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	m.surface_set_material(0, mat)
	return m
