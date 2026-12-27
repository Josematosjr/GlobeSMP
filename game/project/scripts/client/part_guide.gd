extends ClientPart
## The guide of Meridian Station: a screen that lists what one can do there (F3, at every transit gate, on the map), a trail
## of light on the floor that leads to the chosen place, a sign over each of them and a welcome for whoever comes for the first
## time. The places and the ways are in scripts/guide.gd, the screen is guide_screen.gd.
## For others: c.part("guide").can(), lead("trader"), lead_to({"name", "pos" or "at": [x, y, z]}), stop().

const STEP := 1.5 ## blocks between two arrows
const MANY := 30
const SEEN := 46.0 ## signs show up closer than this

var goal := {} ## where the player wants to go: {"name", "pos", "icon", "tip"}
var way := PackedVector3Array() ## station coordinates, a point for each block
var via := "" ## the stop to choose at the gate the way leads to
var on := 0 ## the point of the way next to the player
var signs: Node3D
var _box := [] ## what the other thread found
var _task := -1
var _t := 0.0
var _here := 0.0 ## seconds on the station
var _arrows := MultiMeshInstance3D.new()
var _ring := MeshInstance3D.new()
var _beam := MeshInstance3D.new()
var _warm := -1

func setup() -> void:
	var flat := PlaneMesh.new()
	flat.size = Vector2(1.25, 1.25)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = flat
	mm.instance_count = MANY
	mm.visible_instance_count = 0
	_arrows.multimesh = mm
	_arrows.custom_aabb = AABB(Vector3(0, 40, 0), Vector3(512, 140, 512))
	var wide := PlaneMesh.new()
	wide.size = Vector2(3.4, 3.4)
	_ring.mesh = wide
	var tube := CylinderMesh.new()
	tube.top_radius = 1.38
	tube.bottom_radius = 1.38
	tube.height = 4.0
	tube.radial_segments = 24
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	_beam.mesh = tube
	var i := 0
	for n in [_arrows, _ring, _beam]:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/guide_trail.gdshader")
		m.set_shader_parameter("kind", i)
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		add_child(n)
		i += 1

func reset() -> void:
	stop()
	_here = 0.0

func screens() -> Dictionary: return {"guide": {"draw": func(): GuideScreen.new().draw(c), "key": 0}}

func key(k: Key) -> bool:
	if k != KEY_F3 or not can(): return false
	c.ui.open("guide")
	return true

## Is the player walking around on the station?
func can() -> bool: return c.state == "play" and c.view.body >= 0 and c.view.body == Station.body() and c.player.veh == ""

# ------------------------------------------------------------------ the way
## Shows the way to a place of data/guide.json, or to a stop of the transit gates such as "market".
func lead(id: String) -> void:
	var q := place(id)
	if not q.is_empty(): lead_to(q)

func place(id: String) -> Dictionary:
	if Station.data().places.has(id): return {"id": id, "name": Station.place(id).name, "pos": Station.place(id).pos, "icon": "pin"}
	var q := Guide.find(id).duplicate()
	if id == "ship": q.pos = _door()
	return q

## The closest door where the player gets their ship.
func _door() -> Array:
	var at: Array = c.player.pos()
	if at[1] < 80.0: return [294.0, 67.0, 256.0]
	var best := []
	for i in 12:
		var p := Guide.polar(15.0 + i * 30.0, 187.0, 108.0)
		if best.is_empty() or Space.dist(p, at) < Space.dist(best, at): best = p
	return best

func lead_to(q: Dictionary, shut := true) -> void:
	if shut:
		if c.ui.name_ != "": c.ui.close()
		elif c.menu != null: c.show_menu(null)
	if not can():
		c.ui.tip("This is on Meridian Station.")
		return
	goal = q
	if not q.has("pos"): goal = q.merged({"pos": q.at})
	way = PackedVector3Array()
	via = ""
	_find()
	c.sfx.play("chime", -10, 1.3)

func stop() -> void:
	goal = {}
	way = PackedVector3Array()
	via = ""
	_show()
	if c.part("news"): c.part("news").track("guide", {})

func _find() -> void:
	if _task >= 0: return
	var from: Array = c.player.pos()
	var to: Array = goal.pos
	var box := []
	_box = box
	_task = WorkerThreadPool.add_task(func(): box.append([to, Guide.plan(from, to)]))

func _found() -> void:
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	if goal.is_empty(): return
	if _box[0][0] != goal.pos: return _find() # another place was chosen meanwhile
	var p: Dictionary = _box[0][1]
	way = p.way
	via = p.via
	on = 0
	if way.is_empty(): way = PackedVector3Array([Vector3(goal.pos[0], goal.pos[1], goal.pos[2])]) # at least the mark
	_tell()
	_show()

func _tell() -> void:
	var to := way[-1]
	c.part("news").track("guide", {}) # a new row, with its own picture
	c.part("news").track("guide", {"title": goal.name, "icon": goal.get("icon", "pin"), "mark": "Transit gate" if via else goal.name, "at": [c.view.body, to.x, to.y + 1.6, to.z],
		"text": "Through the gate, then %s" % Station.place(via).name if via else "Follow the lights"})

func _exit_tree() -> void:
	for t in [_task, _warm]: if t >= 0: WorkerThreadPool.wait_for_task_completion(t)

func step(dt: float) -> void:
	if _warm >= 0 and WorkerThreadPool.is_task_completed(_warm):
		WorkerThreadPool.wait_for_task_completion(_warm)
		_warm = -1
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task): _found()
	var there := can()
	_signs(there)
	if not there:
		if not goal.is_empty(): stop()
		_here = 0.0
		return
	_welcome(dt)
	for n in [_arrows, _ring, _beam]: n.visible = not goal.is_empty() and not c.hide_ui and way.size() > 0
	if goal.is_empty(): return
	var o: Vector3 = c.view.loc([0.0, 0.0, 0.0])
	for n in [_arrows, _ring, _beam]: n.position = o + (n.get_meta("at") if n.has_meta("at") else Vector3.ZERO)
	_t -= dt
	if _t > 0.0 or way.is_empty(): return
	_t = 0.15
	var at: Array = c.player.pos()
	var me := Vector3(at[0], at[1], at[2])
	var last := way[-1]
	if via == "" and Vector2(last.x - me.x, last.z - me.z).length() < 2.8 and absf(last.y - me.y) < 3.0: return _arrived()
	var near := INF
	for i in range(maxi(0, on - 12), mini(way.size(), on + 40)):
		var d := way[i].distance_squared_to(me)
		if d < near:
			near = d
			on = i
	if near > 2500.0: # through a gate
		way = PackedVector3Array()
		via = ""
	if near > 49.0 and way.size() != 1 and absf(c.player.vel.y) < 2.0: _find() # they went another way
	else: _show()

func _arrived() -> void:
	c.ui.tip(goal.get("tip", "Here it is: " + goal.name))
	c.sfx.play("chime", -6, 1.6)
	stop()

func _show() -> void:
	var mm := _arrows.multimesh
	if way.is_empty():
		mm.visible_instance_count = 0
		return
	var n := 0
	var from := float(on) + 1.6
	var first := ceili(from / STEP)
	while n < MANY:
		var s := (first + n) * STEP
		if s > way.size() - 2.4: break
		var i := int(s)
		var p := way[i].lerp(way[i + 1], s - i)
		var ahead := way[mini(i + 2, way.size() - 1)] - way[maxi(i - 1, 0)]
		if Vector2(ahead.x, ahead.z).length_squared() < 0.001: ahead = Vector3.FORWARD
		var dir := Vector3(ahead.x, 0, ahead.z).normalized()
		mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, atan2(-dir.x, -dir.z)), p + Vector3(0, 0.07, 0)))
		mm.set_instance_custom_data(n, Color(s, clampf((s - from) / 1.5, 0.0, 1.0) * clampf((MANY - n) / 8.0, 0.0, 1.0), 0, 0))
		n += 1
	mm.visible_instance_count = n
	_ring.set_meta("at", way[-1] + Vector3(0, 0.08, 0))
	_beam.set_meta("at", way[-1] + Vector3(0, 2.0, 0))

# ------------------------------------------------------------------ what stands over the places
func _signs(there: bool) -> void:
	if signs == null:
		if not there: return
		_make()
	signs.visible = there and not c.hide_ui and c.part("games").view == null
	if signs.visible: signs.position = c.view.loc([0.0, 0.0, 0.0])

func _make() -> void:
	signs = Node3D.new()
	add_child(signs)
	_warm = WorkerThreadPool.add_task(Guide.warm)
	for id in Guide.data().places:
		var q := Guide.find(id)
		if not q.has("pos"): continue
		var up := Vector3(q.pos[0], q.pos[1] + float(q.get("sign", 5.3)), q.pos[2])
		var i := Sprite3D.new()
		i.texture = Glyph.tex(q.icon)
		i.pixel_size = 1.0 / i.texture.get_width()
		i.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		i.position = up + Vector3(0, 0.95, 0)
		var l := Label3D.new()
		l.text = q.name
		l.font_size = 48
		l.outline_size = 14
		l.pixel_size = 0.0125
		l.modulate = Kit.TEXT
		l.outline_modulate = Color(0.02, 0.04, 0.1, 0.85)
		l.position = up
		for n in [i, l]:
			n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			n.shaded = false
			n.visibility_range_end = SEEN
			n.visibility_range_end_margin = 6.0
			n.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			signs.add_child(n)

# ------------------------------------------------------------------ the first visit
func _welcome(dt: float) -> void:
	if _here < 0.0 or not c.playing() or c.ui.tut != null: return
	_here += dt
	if _here < 2.5: return
	_here = -1.0 # once for each stay
	if c.opt.get("guided", false):
		c.ui.tip("[key:F3] Station guide")
		return
	c.opt.guided = true
	c.save_options()
	c.part("news").alert({"id": "guide", "title": "Welcome to Meridian", "icon": "orbits", "color": Kit.ACCENT.to_html(), "seconds": 25.0, "keep": 600,
		"text": "Trade, work, dress up, play. Choose what you want to do and lights on the floor lead you there.",
		"answers": ["Show me", "Later"], "then": func(n: int):
			if n == 0 and can(): c.ui.open("guide")
			else: c.ui.tip("[key:F3] Station guide")})
