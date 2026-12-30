extends CanvasLayer
## The opening film. Every shot is a function of the clock, so it can start, stop or be drawn at any second.
## It has its own small 3D world, so nothing here touches the game world behind it.

signal finished
const Cast := preload("res://scripts/client/intro/cast.gd")
const Stage := preload("res://scripts/client/intro/stage.gd")
const STORY_END := 152.0
const ROAD_END := 22.0
## second it starts, set, shot. Times follow the storyboard.
const SHOTS := [
	[0.0, "space", "prologue"], [18.0, "city", "fall_wide"], [23.5, "city", "fall_street"], [29.0, "city", "fall_sign"],
	[37.0, "city", "escape_front"], [43.0, "city", "escape_side"], [48.5, "city", "escape_gate"],
	[54.0, "bay", "wide"], [61.0, "bay", "board"], [76.0, "bay", "glass_in"], [86.0, "bay", "glass_out"], [92.8, "bay", "part"],
	[103.0, "launch", "rise"], [109.0, "launch", "flight"], [118.0, "space", "leave"], [125.0, "space", "destruction"], [140.0, "space", "alone"],
	[185.0, "space", "road"], [195.0, "space", "title"]] # 152 to 185 is the character creator
const FADES := [[0.0, 2.2, 0.0], [18.0, 0.5, 0.7], [54.0, 0.35, 0.5], [76.0, 0.6, 0.5], [103.0, 0.1, 0.25], [118.0, 0.25, 0.4], [140.0, 1.4, 1.2], [185.0, 1.6, 0.0], [195.0, 0.7, 0.6]] # second, fade in, fade out before it

var fonts := []
var box := SubViewportContainer.new()
var port := SubViewport.new()
var cam := Camera3D.new()
var world := WorldEnvironment.new()
var sets := {}
var on := "" ## "", story, road, dive
var t := 0.0
var last := -1.0
var shot := -1
var end := STORY_END
var grade := ColorRect.new()
var gm := ShaderMaterial.new()
var cap := Label.new()
var sub := Label.new()
var line := Label.new()
var logo: Control
var hint: Control
var hold := 0.0
var hold_bar := ColorRect.new()
var voice := AudioStreamPlayer.new()
var lines: Array = []
var map_job := {}
var dive_with := {}
var job: Thread ## builds the next set while the current one plays
var job_name := ""
var tuner: Tuner ## is told about every new shot, in case the graphics driver gets stuck on one

func _init() -> void:
	layer = 5 # under the menus, so the character creator can sit on top of the last picture
	for w in [400, 500, 600]: fonts.append(load("res://fonts/jost-latin-%d-normal.woff2" % w))

func _ready() -> void:
	lines = Data.intro
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	port.own_world_3d = true
	port.msaa_3d = Viewport.MSAA_2X
	port.positional_shadow_atlas_size = 0
	port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	box.add_child(port)
	port.add_child(cam)
	port.add_child(world)
	cam.near = 0.08
	cam.far = 1600.0
	gm.shader = load("res://shaders/intro/grade.gdshader")
	grade.material = gm
	grade.set_anchors_preset(Control.PRESET_FULL_RECT)
	grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grade)
	_words()
	add_child(voice)
	visible = false
	set_process(false)

func _label(l: Label, size: int, weight: int, spacing: int, pos: Vector2, from_bottom := false) -> void:
	var f := FontVariation.new()
	f.base_font = fonts[weight]
	f.spacing_glyph = spacing
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.94, 0.95, 1.0))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if from_bottom else Control.PRESET_TOP_LEFT)
	l.offset_left = pos.x
	l.offset_top = pos.y
	l.offset_bottom = pos.y + size * 1.5
	add_child(l)

func _words() -> void:
	_label(cap, 27, 2, 1, Vector2(52, 40))
	_label(sub, 17, 1, 1, Vector2(53, 74))
	_label(line, 26, 0, 0, Vector2(54, -104), true)
	logo = Control.new()
	logo.set_anchors_preset(Control.PRESET_FULL_RECT)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)
	logo.draw.connect(_draw_logo)
	hint = KeyText.make("Hold [key:Space] to skip", 15, Color(0.92, 0.94, 1.0), 0.0, 4)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.offset_left = -196
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN # longer in other languages
	hint.offset_top = -58
	hint.offset_right = -40
	hint.offset_bottom = -34
	hold_bar.color = Color(0.36, 0.7, 1.0)
	hold_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold_bar.position = Vector2(0, 30)
	hint.add_child(hold_bar)
	add_child(hint)

func _draw_logo() -> void:
	var u := t - 197.6
	if on == "dive" or u < 0: return
	var a := smoothstep(0.0, 1.4, u) * (1.0 - smoothstep(9.0, 10.0, t - 196.0))
	var s := logo.size
	var mid := Vector2(s.x * 0.25, s.y * 0.44)
	var big := s.y * 0.057
	var f: Font = fonts[0]
	var step := big * lerpf(1.5, 1.36, smoothstep(0.0, 4.0, u))
	var word := "THE GLOBE"
	var x := mid.x - step * 4.0
	for i in word.length():
		var ch := word[i]
		var la := a * smoothstep(0.0, 0.9, u - 0.12 * absf(i - 4.0))
		if ch == "G": # the ring from the logo stands in for the G
			var c := Vector2(x, mid.y)
			var turn := lerpf(-2.6, 0.0, smoothstep(0.2, 2.2, u))
			var r := big * 0.62
			for g in [[big * 0.5, 0.05], [big * 0.3, 0.1], [big * 0.16, 0.22]]: logo.draw_arc(c, r, turn, turn + TAU, 64, Color(0.2, 0.55, 1.0, g[1] * la), g[0], true)
			logo.draw_arc(c, r, turn + 0.16, turn + TAU - 0.62, 64, Color(0.62, 0.88, 1.0, la), big * 0.085, true)
			logo.draw_line(c + Vector2.from_angle(turn + 0.16) * r * 0.55, c + Vector2.from_angle(turn + 0.16) * r * 1.02, Color(0.62, 0.88, 1.0, la), big * 0.085, true)
		elif ch != " ":
			var w := f.get_string_size(Words.say(ch), HORIZONTAL_ALIGNMENT_LEFT, -1, int(big * 1.3))
			logo.draw_string(f, Vector2(x - w.x / 2, mid.y + big * 0.55), Words.say(ch), HORIZONTAL_ALIGNMENT_LEFT, -1, int(big * 1.3), Color(0.95, 0.97, 1.0, la))
		x += step
	var rows := ["ONE UNIVERSE. MULTIPLE WORLDS.", "A NEW BEGINNING."]
	for i in 2:
		var la := a * smoothstep(0.0, 1.0, u - 1.7 - i * 0.9)
		var size := int(s.y * 0.026)
		var gap := s.y * 0.0035
		var w := 0.0
		for ch in rows[i]: w += f.get_string_size(Words.say(ch), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + gap
		var px := mid.x - w / 2
		for ch in rows[i]:
			logo.draw_string(f, Vector2(px, mid.y + big * 2.1 + i * size * 1.75), Words.say(ch), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.88, 0.92, 1.0, la))
			px += f.get_string_size(Words.say(ch), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + gap

# ------------------------------------------------------------------ running it
func _make(n: String) -> Node3D:
	var s: Node3D = load("res://scripts/client/intro/act_%s.gd" % n).new()
	s.story = self
	s.build()
	return s

func _collect() -> void: # puts a set that was built in the background on stage
	if job == null: return
	sets[job_name] = job.wait_to_finish()
	port.add_child(sets[job_name])
	job = null

## Only what is on screen or up next is kept, so small computers never hold the whole film in memory.
func _plan() -> void:
	if job:
		if not job.is_alive(): _collect()
		return
	var need := {}
	for k in range(maxi(shot, 0), SHOTS.size()):
		if SHOTS[k][0] < end: need[SHOTS[k][1]] = true
	for n in sets.keys():
		if not need.has(n):
			sets[n].queue_free()
			sets.erase(n)
	for k in range(maxi(shot, 0), SHOTS.size()):
		if SHOTS[k][0] > t + 12.0 or SHOTS[k][0] >= end: return
		if not sets.has(SHOTS[k][1]):
			job_name = SHOTS[k][1]
			job = Thread.new()
			job.start(_make.bind(job_name))
			return

func prepare(names := ["space"]) -> void:
	port.scaling_3d_scale = Stage.opt.scale
	for n in names:
		if job and job_name == n: _collect()
		if sets.has(n): continue
		sets[n] = _make(n)
		port.add_child(sets[n])
	if sets.has("space") and map_job.is_empty():
		var w: GlobeWorld = Data.make_world("earth")
		var out := []
		map_job = {"id": WorkerThreadPool.add_task(func(): out.append(w.map_image(1536, 768))), "out": out, "world": w}

func _open(what: String, from: float, to: float) -> void:
	on = what
	if what == "dive" and tuner: tuner.film_shot()
	t = from
	end = to
	last = from
	shot = -1
	hold = 0.0
	visible = true
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_viewport().disable_3d = on != "dive" # the game world behind is not worth drawing now
	set_process(true)

func _sound(file: String) -> void:
	var p := "res://audio/%s.ogg" % file
	if ResourceLoader.exists(p):
		voice.stream = load(p)
		voice.volume_db = 0.0
		voice.play()

func story() -> void:
	prepare()
	_open("story", 0.0, STORY_END)
	_sound("intro_story")

func road() -> void:
	prepare(["space"])
	_open("road", 185.0, 185.0 + ROAD_END)
	_sound("intro_road")

func dive(id: String, map: Texture2D, tint: Color) -> void:
	prepare(["space"])
	dive_with = {"id": id, "map": map, "tint": tint}
	_open("dive", 0.0, 4.2)

func close() -> void:
	on = ""
	visible = false
	get_viewport().disable_3d = false
	set_process(false)
	voice.stop()
	port.render_target_update_mode = SubViewport.UPDATE_DISABLED

func free_sets() -> void:
	_collect()
	for n in sets: sets[n].queue_free()
	sets.clear()
	map_job = {}

func _process(dt: float) -> void:
	if on == "": return
	if tuner: tuner.film_drawn()
	if on in ["story", "road"]: _plan()
	t += minf(dt, 0.1)
	if voice.playing: # stay with the sound: small differences are eased out, big ones jump
		var a := voice.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency() + (185.0 if on == "road" else 0.0)
		t = a if absf(a - t) > 0.4 else lerpf(t, a, 0.08)
	if on in ["story", "road"]: hold = clampf(hold + (dt / 0.7 if Controls.down(KEY_SPACE) > 0 and (Controls.pad or get_window().has_focus()) else -dt * 3.0), 0.0, 1.0)
	draw_at(t)
	if hold >= 1.0 or t >= end: _finish()

func _finish() -> void:
	voice.stop()
	if on == "story": # leave the quiet pod interior up behind the character creator
		_open("still", 150.5, 1e9)
	else: close()
	finished.emit()

func _text(shown: bool) -> void:
	for l in [cap, sub, line, hint, logo]: l.visible = shown

func draw_at(sec: float) -> void:
	t = sec
	var dt := clampf(t - last, 0.0, 0.1)
	last = t
	if on == "dive": return _dive(dt)
	var look := t if on != "still" else 150.5
	var i := 0
	while i + 1 < SHOTS.size() and SHOTS[i + 1][0] <= look: i += 1
	var s: Array = SHOTS[i]
	if not sets.has(s[1]): prepare([s[1]])
	var a: Node3D = sets[s[1]]
	if i != shot:
		shot = i
		if tuner: tuner.film_shot()
		for n in sets: sets[n].visible = n == s[1]
		world.environment = a.env
	a.clock(t)
	cam.near = 0.08
	a.call(s[2], (look if on != "still" else 150.5 + sin((t - 150.5) * 0.2) * 0.8) - s[0], dt, cam)
	if map_job.has("id") and WorkerThreadPool.is_task_completed(map_job.id):
		WorkerThreadPool.wait_for_task_completion(map_job.id)
		sets.space.earth_picture(map_job.out[0])
		map_job = {"done": true}
	var black := 0.0
	if on != "still":
		for f in FADES:
			if t >= f[0]: black = maxf(black, 1.0 - (t - f[0]) / maxf(f[1], 0.01)) if t - f[0] < f[1] else black
			elif f[2] > 0 and f[0] - t < f[2]: black = maxf(black, 1.0 - (f[0] - t) / f[2])
		black = maxf(black, clampf((t - end + 0.9) / 0.9, 0, 1) if on == "road" else 0.0)
	else: black = 0.35
	var flash := 0.0
	if on == "story":
		flash = maxf(clampf((t - 102.3) / 0.7, 0, 1) * 0.9 if t < 103.0 else 0.0, 0.0)
		var b := t - 127.6
		if b > -0.12: flash = maxf(flash, clampf((b + 0.12) / 0.12, 0, 1) * exp(-maxf(b, 0.0) * 2.6))
		if t > 103.0 and t < 104.0: flash = maxf(flash, (104.0 - t) * 0.7)
	gm.set_shader_parameter("black", black)
	gm.set_shader_parameter("flash", flash)
	gm.set_shader_parameter("t", fmod(t, 100.0))
	_text(on in ["story", "road"])
	_caption()
	var asked := hold > 0.0 or t - (0.0 if on == "story" else 185.0) < 9.0
	hint.modulate.a = lerpf(hint.modulate.a, 0.85 if asked and t > 1.2 else 0.28, 0.06)
	hold_bar.size = Vector2(hold * 156.0, 3)
	logo.queue_redraw()

func _caption() -> void:
	cap.modulate.a = 0.0
	sub.modulate.a = 0.0
	line.modulate.a = 0.0
	for q in lines:
		if q.get("part", "") == "crash" or t < q.t or t >= q.t + q.dur: continue
		var a: float = clampf(minf(t - q.t, q.t + q.dur - t) / 0.6, 0, 1)
		if q.has("title"):
			cap.text = str(q.title).to_upper()
			sub.text = str(q.text).to_upper()
			cap.modulate.a = a
			sub.modulate.a = clampf(minf(t - q.t - 0.35, q.t + q.dur - t) / 0.6, 0, 1) * 0.9
		else:
			line.text = q.text
			line.modulate.a = a

func _dive(dt: float) -> void:
	var a: Node3D = sets.space
	for n in sets: sets[n].visible = n == "space"
	world.environment = a.env
	a.clock(t)
	a.dive(t, dt, cam, dive_with.id, dive_with.map, dive_with.tint)
	gm.set_shader_parameter("black", clampf(1.0 - t / 0.6, 0, 1))
	gm.set_shader_parameter("flash", clampf((t - 3.5) / 0.7, 0, 1) * 0.8)
	_text(false)
