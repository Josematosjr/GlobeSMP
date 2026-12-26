class_name AliensTest
## Checks the people of the station: their round, their moves and what they say. Run with `-- --selftest aliens`.
## With a screen and `--sheet <file.png>` it also draws every move at three moments.

static func run(ok: Callable, tree: SceneTree) -> void:
	var t := Time.get_ticks_msec()
	var lib := AlienMoves.finish()
	ok.call("every move is made", lib.get_animation_list().size() == AlienMoves.LIST.size(), "%d moves, %d ms in another thread" % [AlienMoves.LIST.size(), Time.get_ticks_msec() - t])
	var props := {}
	for k in AlienMoves.LIST: if AlienMoves.prop(k): props[AlienMoves.prop(k)] = 1
	var most := 0
	for k in props:
		if not AlienProps.HOLD.has(k): ok.call("thing " + k, false)
		else: most = maxi(most, AlienProps.get_prop(k)[0].surface_get_array_len(0) / 2)
	ok.call("things to hold are small", most <= 260, "%d things, most %d triangles" % [props.size(), most])
	var sheet: String = preload("res://scripts/main.gd").arg("--sheet")
	if sheet: await _sheet(sheet, tree)

static func _sheet(path: String, tree: SceneTree) -> void:
	await tree.process_frame
	var names := AlienMoves.LIST.keys()
	var only: String = preload("res://scripts/main.gd").arg("--only")
	if only: names = names.filter(func(n): return n.begins_with(only) or n in only.split(","))
	var cell := Vector2i(270, 170)
	var im := Image.create(cell.x * 6, cell.y * ceili(names.size() / 6.0), false, Image.FORMAT_RGBA8)
	var v := SubViewport.new()
	v.size = cell
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(v)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.75
	v.add_child(cam)
	cam.look_at_from_position(Vector3(-2.2, 2.4, -6), Vector3(0, 1.05, 0))
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("6d7896")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("b9c2e6")
	e.environment.ambient_light_energy = 0.9
	v.add_child(e)
	var sun := DirectionalLight3D.new()
	v.add_child(sun)
	sun.look_at_from_position(Vector3(-2, 4, -4), Vector3.ZERO)
	var tag := Label.new()
	tag.add_theme_font_size_override("font_size", 14)
	v.add_child(tag)
	var who: Array[Alien] = []
	for i in 3:
		var a := Alien.new()
		a.background = false
		v.add_child(a)
		a.wear(Look.random(40 + i, i))
		a.position = Vector3(1.35 - 1.35 * i, 0, 0).rotated(Vector3.UP, 0.35)
		a.rotation.y = 0.0
		who.append(a)
	for n in names.size():
		tag.text = names[n]
		for i in 3:
			who[i].act(names[n], 1.0, 0.0)
			who[i].carry(AlienMoves.prop(names[n]))
			who[i].player.seek(AlienMoves.LIST[names[n]][0] * [0.1, 0.42, 0.72][i], true)
		for k in 2: await RenderingServer.frame_post_draw
		var p := v.get_texture().get_image()
		p.convert(Image.FORMAT_RGBA8)
		im.blit_rect(p, Rect2i(Vector2i.ZERO, cell), Vector2i(n % 6 * cell.x, n / 6 * cell.y))
	im.save_png(path)
	v.queue_free()
	await tree.process_frame
	for q in [Avatar, AlienProps]: q.clear()
	print("sheet: %d moves in %s" % [names.size(), path])
