class_name Cine
extends CanvasLayer
## Film moments made with the real game world: the arrival story and short shots for new places.

var c
var view: View
var mode := "" ## "", intro, discover
var t := 0.0
var stage: Node3D
var districts: Array = []
var crowd: Array = []
var pods: Array = []
var bars := [ColorRect.new(), ColorRect.new()]
var black := ColorRect.new()
var fire := ColorRect.new()
var line := Label.new()
var big := Label.new()
var small := Label.new()
var skip := Label.new()
var bar := 0.0
var site := {}
var planet := "earth"
var queue: Array = []
var titles: Array = []
var title_t := -1.0
var shot := {}
var done := {}
var sky_keep := {}

func setup(client) -> void:
	c = client
	view = c.view
	layer = 8
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Kit.theme()
	add_child(root)
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float k = 0.0;
float h(vec2 p){p=fract(p*vec2(.1031,.103));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void fragment(){vec2 p=UV-.5;float r=length(p*vec2(1.15,1.0));
float frame=smoothstep(.46,.475,max(abs(p.x)*.98,abs(p.y)*1.02+.02+abs(p.x)*.05));
float strut=smoothstep(.012,.009,abs(abs(p.x)-.23-(p.y+.5)*.05));
float a=atan(p.y,p.x);float f=n(vec2(a*5.,r*7.-TIME*9.))*.6+n(vec2(a*13.,r*15.-TIME*15.))*.4;
float fl=smoothstep(.12,.62,r+f*.35-.12)*k;vec3 col=mix(vec3(1.,.35,.08),vec3(1.,.85,.5),f*fl);
COLOR=vec4(mix(col,vec3(.05,.055,.07),max(frame,strut)),max(fl*.85,max(frame,strut)));}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	fire.material = m
	fire.visible = false
	for r in [fire, black]:
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(r)
	black.color = Color(0, 0, 0, 0)
	for i in 2:
		bars[i].color = Color.BLACK
		bars[i].mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(bars[i])
		bars[i].set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
	for q in [[line, 24, 0.86], [big, 54, 0.36], [small, 20, 0.47], [skip, 14, 0.955]]:
		var l: Label = q[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", q[1])
		Kit.outlined(l)
		l.anchor_left = 0.08; l.anchor_right = 0.92; l.anchor_top = q[2]; l.anchor_bottom = q[2]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.modulate.a = 0
		root.add_child(l)
	skip.add_theme_color_override("font_color", Kit.DIM)

func busy() -> bool: return mode == "intro"
func holds_player() -> bool: return mode == "intro" or (mode == "discover" and c.player.veh == "")

func input() -> void:
	if mode == "intro" and t > 0.8 and t < 36.0:
		c.sfx.play("boom", -14)
		t = 37.0
	elif mode == "discover" and t > 0.7: _end_shot()

# ------------------------------------------------------------------ arrival story
func intro(planet_: String, site_: Dictionary) -> void:
	mode = "intro"
	t = 0.0
	planet = planet_
	site = site_
	done = {}
	_build_stage()
	black.color.a = 1.0

func _build_stage() -> void:
	stage = Node3D.new()
	add_child(stage)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1600, 1600)
	ground.mesh = pm
	var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in 64: for x in 64:
		var e := minf(absf(fposmod(x + Tex.h(0, y / 8, 1) * 6, 16) - 8), absf(fposmod(y + Tex.h(x / 8, 0, 2) * 6, 16) - 8))
		im.set_pixel(x, y, Color(0.34, 0.24, 0.19) * (0.55 if e < 0.8 else 0.9 + Tex.h(x, y, 3) * 0.2))
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = ImageTexture.create_from_image(im)
	gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	gm.uv1_scale = Vector3(90, 90, 1)
	gm.roughness = 1
	ground.material_override = gm
	stage.add_child(ground)
	districts.clear()
	for d in 5:
		var w := Image.create(16, 32, false, Image.FORMAT_RGB8)
		for y in 32: for x in 16: if x % 2 == 1 and y % 2 == 1 and Tex.h(x, y, d) > 0.45: w.set_pixel(x, y, Color(1.0, 0.72, 0.4) * (0.5 + 0.5 * Tex.h(x, y, d + 9)))
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.13, 0.115, 0.13)
		m.emission_enabled = true
		m.emission_texture = ImageTexture.create_from_image(w)
		m.emission_energy_multiplier = 1.8
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.055, 0.028, 0.055)
		districts.append(m)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for i in 190:
		var x := r.randf_range(-260, 260)
		var z := r.randf_range(-420, -70)
		if absf(x) < 22: continue
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(r.randf_range(10, 24), r.randf_range(14, 40) + maxf(0, 90 - absf(x)) * r.randf() * 0.9, r.randf_range(10, 24))
		b.mesh = bm
		b.position = Vector3(x, bm.size.y / 2, z)
		b.material_override = districts[clampi(int((x + 260) / 104), 0, 4)]
		stage.add_child(b)
	var sun := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 260; s.height = 520
	sun.mesh = s
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(0.85, 0.2, 0.08)
	smat.disable_fog = true
	sun.material_override = smat
	sun.position = Vector3(-240, 230, -1500)
	stage.add_child(sun)
	pods.clear()
	for i in 40:
		var p := Vehicle.new().build("pod")
		p.position = Vector3((i % 8 - 3.5) * 11, 0, -14 - (i / 8) * 13)
		p.jet(Vector3(0, 0.6, 0), 0.5)
		for ch in p.get_children().slice(-3): ch.rotation = Vector3.ZERO if ch != p.flames[0] else Vector3(PI, 0, 0)
		p.flames[0].position = Vector3(0, -1.6, 0)
		p.thrust(0)
		stage.add_child(p)
		pods.append(p)
	crowd.clear()
	var looks := []
	for i in 5: looks.append(ImageTexture.create_from_image(SkinArt.paint(SkinArt.random_look(i + 20))))
	for i in 34:
		var a := Avatar.new()
		for k in ["skin", "skin_raw"]: a.mat.set_shader_parameter(k, looks[i % 5])
		var kid := i == 3
		a.scale = Vector3.ONE * (0.62 if kid else 0.94 + r.randf() * 0.12)
		a.position = Vector3(r.randf_range(-16, 16), 0, r.randf_range(-4, 34))
		if kid: a.position = Vector3(1.2, 0, 8)
		stage.add_child(a)
		crowd.append(a)

func _stage_light(k: float) -> void:
	for id in view.globes: view.globes[id].node.visible = false
	view.station_proxy.visible = false
	view.clouds.visible = false
	view.clear_far("")
	view.active = ""
	var m := view.sky_mat
	m.set_shader_parameter("sun", Vector3(-0.16, -0.2, -1).normalized())
	m.set_shader_parameter("space", 0.0)
	m.set_shader_parameter("air", 1.0)
	m.set_shader_parameter("day", Color(0.3, 0.09, 0.08))
	m.set_shader_parameter("horizon", Color(0.7, 0.25, 0.12))
	m.set_shader_parameter("sunset", Color(0.8, 0.25, 0.1))
	m.set_shader_parameter("night", Color(0.17, 0.05, 0.07) * k)
	view.sun.transform.basis = Basis.looking_at(-Vector3(-0.2, 0.35, -1).normalized(), Vector3.UP)
	view.sun.light_color = Color(1, 0.42, 0.22)
	view.sun.light_energy = 0.8 * k
	view.env.ambient_light_color = Color(0.4, 0.2, 0.2)
	view.env.ambient_light_energy = 0.7 * k
	view.env.fog_enabled = true
	view.env.fog_light_color = Color(0.3, 0.09, 0.07) * k
	view.env.fog_depth_begin = 60.0
	view.env.fog_depth_end = 1500.0
	view.env.fog_density = 0.8

func _intro(dt: float) -> void:
	var cam := view.cam
	cam.fov = 60
	var fade := func(a: float, b: float) -> float: return clampf(minf(t - a, b - t) / 0.5, 0, 1)
	var vis := 1.0
	if t >= 20.0 and stage:
		stage.queue_free()
		stage = null
	if t < 20.0:
		stage.visible = true
		var k := 1.0 - smoothstep(6.0, 18.0, t) * 0.55
		_stage_light(k)
		for i in 5: districts[i].emission_energy_multiplier = 1.8 * (1.0 - smoothstep(0, 0.25, t - 5.8 - [2, 0, 3, 1, 1.6][i] * 0.75)) if t > 5 else 1.8
		for a in crowd:
			var kid: bool = a == crowd[3]
			var go := t > 9.0 and not (kid and t > 12.6)
			if go: a.position.z -= dt * 1.15
			a.animate(dt, 1 if go else 0, 0.75 if kid and t > 12.6 else 0.0)
		var up := maxf(0, t - 15.4)
		for i in pods.size():
			var u := maxf(0, up - (i % 7) * 0.14 - (i / 8) * 0.12)
			pods[i].position.y = u * u * 9.0
			pods[i].thrust(1.0 if u > 0 else 0.0)
		if t < 5:
			cam.transform = Transform3D(Basis(), Vector3(lerpf(-50, -20, t / 5), 9 + t * 1.2, 90 - t * 3)).looking_at(Vector3(-60, 60, -400))
			vis = fade.call(0.0, 5.0)
		elif t < 9.7:
			cam.transform = Transform3D(Basis(), Vector3(120 - (t - 5) * 5, 95, 40)).looking_at(Vector3(-10, 20, -220))
			vis = fade.call(5.0, 9.7)
		elif t < 15.3:
			cam.transform = Transform3D(Basis(), Vector3(6.5 - (t - 9.7) * 0.5, 1.9, 1.5 - (t - 9.7) * 0.7)).looking_at(Vector3(0, 1.4, 9 - (t - 9.7) * 1.3))
			vis = fade.call(9.7, 15.3)
		else:
			var b: float = pods[0].position.y * 0.5
			cam.transform = Transform3D(Basis(), Vector3(26, 5 + b * 0.25, 38)).looking_at(Vector3(0, 6 + b, -40))
			vis = fade.call(15.3, 20.0)
			if not done.has("up"): done.up = true; c.sfx.play("boom", -8, 1.4)
	elif t < 30.0:
		if t < 25.4:
			var first := "oruna" if planet == "earth" else "earth"
			var id := first if t < 22.6 else planet
			var p := Space.planet(id)
			var u := (t - 20.0) / 2.6 if t < 22.6 else (t - 22.6) / 2.8
			var side := Space.SUN.cross(Vector3.UP).normalized()
			var dir := (Space.SUN + Vector3.UP * 0.3 + side * (0.75 - u * 0.25)).normalized()
			var r: float = p.radius * (4.6 - u * 0.5 if t < 22.6 else 5.0 - u * u * 2.4)
			var o: Array = Space.POS[id]
			_space_cam([o[0] + dir.x * r, o[1] + dir.y * r, o[2] + dir.z * r], -dir + side * 0.08)
			vis = fade.call(20.0, 22.6) if t < 22.6 else fade.call(22.6, 25.4)
		else:
			var u := (t - 25.4) / 4.6
			var o: Array = Space.POS.meridian
			var off := Vector3(230 - u * 90, 48 - u * 12, 190 - u * 330)
			_space_cam([o[0] + off.x, o[1] + off.y, o[2] + off.z], -off + Vector3(0, 6, 0))
			vis = fade.call(25.4, 30.0)
		view.render(dt, cam.position)
	elif t < 33.4:
		var u := (t - 30.0) / 3.4
		var h := 5200.0 * pow(1.0 - u, 2.2) + 34.0
		var pl := Space.planet(planet)
		var back := 130.0 + h * 0.5
		var x: float = fposmod(site.site[0] + back, pl.width)
		view.set_frame(pl.index, [x, site.site[1] + h, site.site[2]])
		var at := view.loc([x, site.site[1] + h, site.site[2]])
		cam.transform = Transform3D(Basis(), at).looking_at(view.loc([site.site[0], site.site[1] - 10, site.site[2]]))
		cam.rotate_object_local(Vector3.BACK, sin(t * 2.4) * 0.12)
		cam.position += Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * u * 0.8
		cam.rotate_object_local(Vector3.RIGHT, (randf() - 0.5) * 0.025 * u)
		fire.visible = true
		(fire.material as ShaderMaterial).set_shader_parameter("k", 0.35 + 0.65 * sin(u * PI))
		view.render(dt, at)
		vis = clampf((t - 30.0) / 0.3, 0, 1)
	else:
		if not done.has("hit"):
			done.hit = true
			fire.visible = false
			c.sfx.play("boom", 3)
			c.player.place_at(site.b, site.pos)
			c.player.yaw = -PI / 2.0 if site.site[0] < site.pos[0] else PI / 2.0
			c.player.pitch = -0.1
		c.player.step(minf(dt, 0.03))
		var u := smoothstep(37.0, 39.6, t)
		cam.position.y -= (1.0 - u) * 1.1
		cam.rotate_object_local(Vector3.BACK, (1.0 - u) * 0.5)
		view.render(dt, cam.position)
		vis = smoothstep(37.0, 38.6, t)
		if t < 37.0 or not view.here().is_loaded(int(site.pos[0]), int(site.pos[2])): vis = 0
	black.color = Color(0, 0, 0, 1.0 - vis)
	var words := ""
	var la := 0.0
	for q in Data.intro:
		if t >= q.t and t < q.t + q.dur:
			words = q.text
			la = clampf(minf(t - q.t, q.t + q.dur - t) / 0.4, 0, 1)
	line.text = words
	line.modulate.a = la
	if t >= 40.0:
		mode = ""
		line.modulate.a = 0
		black.color.a = 0
		c.intro_done()

func _space_cam(s: Array, look: Vector3) -> void:
	view.set_frame(-1, s)
	view.cam.transform = Transform3D(Basis.looking_at(look, Vector3.UP), Vector3.ZERO)

# ------------------------------------------------------------------ discovery
func discover(d: Dictionary, camera: bool) -> void:
	# only the newest place of each kind waits its turn, so names never lag behind a fast traveller
	titles = titles.filter(func(x): return x.kind != d.kind)
	queue = queue.filter(func(x): return x.kind != d.kind)
	titles.append(d)
	if camera: queue.append(d)

func _end_shot() -> void:
	mode = ""

func step(dt: float) -> void:
	t += dt
	c.ents.visible = mode != "intro" or t > 33.4
	if mode == "intro": _intro(dt)
	elif mode == "" and not queue.is_empty() and title_t < 0 and c.state == "play" and c.ui.name_ == "" and (c.player.veh != "" or (c.player.ground and c.player.vel.length() < 8)):
		mode = "discover"
		t = 0.0
		shot = queue.pop_front()
		shot.yaw = c.player.yaw
	if mode == "discover":
		if t > (5.5 if shot.kind != "biome" else 4.6): _end_shot()
	# title card
	if title_t < 0 and not titles.is_empty() and not busy() and c.state == "play" and c.ui.name_ == "":
		var d: Dictionary = titles.pop_front()
		title_t = 0.0
		big.text = d.title
		small.text = d.text
		c.sfx.play("chime", -8)
	big.visible = c.ui.name_ == ""
	small.visible = big.visible
	if title_t >= 0:
		if big.visible: title_t += dt
		var a := clampf(minf(title_t / 0.6, (5.0 - title_t) / 0.8), 0, 1)
		big.modulate.a = a
		small.modulate.a = clampf(minf((title_t - 0.4) / 0.6, (5.0 - title_t) / 0.8), 0, 1)
		if title_t > 5.0: title_t = -1.0
	bar = lerpf(bar, 1.0 if mode != "" else 0.0, 1.0 - exp(-6 * dt))
	var h: float = bars[0].get_viewport_rect().size.y * 0.115 * bar
	bars[0].offset_bottom = h
	bars[1].offset_top = -h
	skip.text = "Press Space to skip"
	skip.modulate.a = 0.8 * bar if mode == "intro" and t < 33 else 0.0

## Called after the player's own camera is set.
func camera() -> void:
	if mode != "discover": return
	var p: Player = c.player
	var u := t / 5.0
	var e := smoothstep(0.0, 1.0, minf(1.0, t / 2.2)) * smoothstep(0.0, 1.0, minf(1.0, ((5.5 if shot.kind != "biome" else 4.6) - t) / 0.7))
	var from := view.cam.transform
	var focus := p.l + Vector3(0, 1.6, 0)
	var to: Transform3D
	if p.veh != "":
		var b := Basis(p.q)
		var o := b * (Vector3(sin(0.6 + u * 1.3), 0.28, cos(0.6 + u * 1.3)) * 17.0)
		to = Transform3D(Basis.looking_at(-o, b.y), focus + o)
	else:
		var a: float = shot.yaw + 0.5 - u * 0.9
		var o := Vector3(sin(a) * (7 + u * 16), 4 + u * 17, cos(a) * (7 + u * 16))
		var at := focus + o
		at.y = maxf(at.y, p.surface(Vector3(at.x, 250, at.z)) + 3.0)
		to = Transform3D(Basis.looking_at(focus + Vector3(0, 2, 0) - Vector3(sin(a), 0, cos(a)) * 26 - at, Vector3.UP), at)
	view.cam.transform = from.interpolate_with(to, e)
	p.avatar.visible = p.veh == "" and e > 0.15
	p.hand.visible = false
