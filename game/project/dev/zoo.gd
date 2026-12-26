extends Node3D
## throwaway viewer. ZOO=ids comma list ; VIEW=yaw ; SPEED ; T ; OUT ; W H ; COLS
func env(k: String, d: String) -> String: return OS.get_environment(k) if OS.has_environment(k) else d
func _ready() -> void:
	var W := int(env("W", "1920")); var H := int(env("H", "1080"))
	get_window().size = Vector2i(W, H)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new(); add_child(cam)
	for q in [[Vector3(-0.5, -0.7, -0.55), 1.4, Color(1, 0.95, 0.88), true], [Vector3(0.9, -0.1, -0.3), 0.35, Color(0.55, 0.65, 1.0), false]]:
		var l := DirectionalLight3D.new()
		l.basis = Basis.looking_at(q[0], Vector3.UP); l.light_energy = q[1] * float(env("LIT", "1")); l.light_color = q[2]; l.shadow_enabled = q[3]; add_child(l)
	var we := WorldEnvironment.new(); var en := Environment.new()
	en.background_mode = Environment.BG_COLOR; en.background_color = Color(env("BG", "#80a8d9"))
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color(0.62, 0.7, 0.9); en.ambient_light_energy = 0.7
	we.environment = en; add_child(we)
	var f := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(200, 200); f.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.36, 0.55, 0.28); f.material_override = fm; add_child(f)
	var ids := env("ZOO", "cow").split(",")
	if ids[0] == "all": ids = PackedStringArray(Data.animals.map(func(a): return a.id))
	var cols := int(env("COLS", "4"))
	var yaw := float(env("VIEW", "0.7"))
	var cell := 10.0
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var rows := int(ceil(ids.size() / float(cols)))
	var basis_ := Basis(Vector3.RIGHT, -0.22)
	var hgt := maxf(rows, cols * float(H) / W)
	cam.size = hgt * cell
	cam.position = Vector3(cols * cell * 0.5, 0, 0) + basis_ * Vector3(0, -hgt * cell * 0.5, 100)
	cam.basis = basis_
	if env("ZOOM",""):
		cam.size /= float(env("ZOOM","1"))
		cam.position += basis_ * Vector3(0, float(env("CY","-2.2")), 0)
	cam.far = 400
	f.visible = false
	for i in ids.size():
		var p := ids[i].split(":")
		var kind := -1
		for j in Data.animals.size(): if Data.animals[j].id == p[0]: kind = j
		var b := Beast.new(kind, int(p[2]) if p.size() > 2 else 0)
		add_child(b)
		var t0 := Time.get_ticks_usec()
		b.dress(int(p[1]) if p.size() > 1 else 0, true)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var a: Dictionary = Data.animals[kind]
		if env("FAR", ""): b.body.lod_bias = 0.0001
		if env("INFO", ""): print("%s tris %d (far %d) bones %d dots %.0f ms %.0f" % [p[0], b.sh.s.tris, (b.sh.s._i.size() + b.sh.s._stand.size()) / 3, b.sh.rest.size(), b.sh.s.dots, ms])
		var big := maxf(a.size[1], maxf(a.size[2], a.size[0]) * 0.95)
		b.scale = Vector3.ONE * cell * 0.66 * float(env("SC", "1")) / (maxf(a.size[1] * 1.05, (a.size[2] + a.size[0]) * 0.62) if env("LABEL", "") else big)
		var at := basis_ * Vector3((i % cols + 0.5) * cell, -(i / cols + (0.84 if env("LABEL", "") else 0.88)) * cell, 0)
		b.position = at
		b.rotation.y = yaw
		if env("LABEL", ""):
			var lb := Label.new(); lb.text = str(Data.animals[kind].name)
			lb.add_theme_font_size_override("font_size", 15)
			var cw := get_viewport().get_visible_rect().size.x / cols
			lb.size = Vector2(cw, 26); lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lb.position = Vector2(i % cols * cw, (i / cols + 1) * (get_viewport().get_visible_rect().size.y / rows) - 20); add_child(lb)
		b.time = 3.0 + i; b._blink = 90.0
		var sp := float(env("SPEED", "0"))
		var t := float(env("T", "0.5"))
		if env("STRIP", ""): t = float(env("T", "3")) + i * float(env("STEP", "0.08"))
		for q in int(t / 0.016): b.move(0.016, sp, float(env("SPIN", "0")), null)
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(env("OUT", "/tmp/zoo.png"))
	if env("BENCH", ""):
		var bs := get_children().filter(func(x): return x is Beast)
		for b in bs:
			var t := Time.get_ticks_usec()
			for q in 300: b.move(0.016, 1.5, 0.1, null)
			print("bench ", b.plan, " ", (Time.get_ticks_usec() - t) / 300.0, " us")
	get_tree().quit()
