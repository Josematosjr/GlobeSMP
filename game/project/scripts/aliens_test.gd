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
	_words(ok)
	_rounds(ok)
	var sheet: String = preload("res://scripts/main.gd").arg("--sheet")
	if sheet: await _sheet(sheet, tree)

## Everything the code or the people ask for is there.
static func _words(ok: Callable) -> void:
	var t := AlienRound.texts()
	var part: GDScript = load("res://scripts/client/part_aliens.gd")
	var bad := []
	for k in part.DOES: for m in part.DOES[k]: if not AlienMoves.LIST.has(m): bad.append(m)
	for l in [part.TELLS, part.HEARS, part.TELLS_SAT, part.HEARS_SAT, part.JOB_WALK.values(), part.ASLEEP]: for m in l: if not AlienMoves.LIST.has(m): bad.append(m)
	ok.call("everybody knows the moves they need", bad.is_empty(), str(bad))
	var seen := {}
	for q in t.people:
		if q.hello.is_empty() or q.ask.is_empty() or q.species not in Look.SPECIES.map(func(s): return s.id) or seen.has(q.id): bad.append(q.id)
		for a in q.ask: if a.size() != 2 or a[1].length() > 230: bad.append(q.id + ": " + a[0])
		seen[q.id] = true
	for p in AlienRound.everybody():
		if p.id and not seen.erase(p.id): bad.append(p.id)
		if p.id == "" and not t.hail.has(p.job): bad.append(p.job)
		for a in p.acts: if not part.DOES.has(a[3]): bad.append(a[3])
	ok.call("regulars have a place and something to say", bad.is_empty() and seen.is_empty(), "%d regulars %s %s" % [t.people.size(), bad, seen.keys()])

## Nobody walks through walls or stands in the air, and every round ends where it began.
## If this fails after the station changed, run tools/station/aliens.py again.
static func _rounds(ok: Callable) -> void:
	var w := Data.make_world("meridian")
	for x in 16: for z in 16: w.ensure(x, z)
	var all := AlienRound.everybody()
	var walks := 0
	var stuck := {}
	var air := {}
	var jumps := {}
	var fast := 0.0
	var spent := 0
	for p in all:
		var last := Vector3.INF
		var here := p.acts[0][9].is_empty() as bool
		for i in (1 if here else 1801):
			var t := Time.get_ticks_usec()
			p.go(77.0 + i * 0.5)
			spent += Time.get_ticks_usec() - t
			var at := p.pos
			if p.walks:
				walks += 1
				fast = maxf(fast, p.speed)
				var x := floori(at.x)
				var y := floori(at.y + 0.1)
				var z := floori(at.z)
				for h in 2:
					var b := w.get_block(x, y + h, z)
					if b > 0 and Data.blocks[b].get("solid", true) and Data.blocks[b].shape == "cube": stuck[p.i] = [p.job, snappedf(at.x, 0.01), y + h, snappedf(at.z, 0.01), Data.blocks[b].id]
				if w.get_block(x, y - 1, z) == 0: air[p.i] = [p.job, x, y, z]
			if last != Vector3.INF and not p.gone and at.distance_to(last) > 3.0 and absf(at.y - last.y) < 2.0: jumps[p.i] = [p.job, last, at]
			last = Vector3.INF if p.gone else at
	ok.call("nobody walks through a wall", stuck.is_empty(), "%d steps looked at, %d people %s" % [walks, all.size(), str(stuck.values().slice(0, 12))])
	ok.call("everybody has a floor", air.is_empty(), str(air.values().slice(0, 3)))
	ok.call("nobody jumps", jumps.is_empty(), str(jumps.values().slice(0, 3)))
	ok.call("nobody is in too much of a hurry", fast < 6.5, "fastest %.1f blocks a second" % fast)
	print("      %.1f microseconds to work out where somebody is" % (float(spent) / walks))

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
