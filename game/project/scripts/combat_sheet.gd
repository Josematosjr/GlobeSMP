class_name CombatSheet
## Checks the weapons and moves and draws them. `-- --selftest combat [--sheet file.png] [--page things|sword|...]`

static func run(ok: Callable, tree: SceneTree) -> void:
	var bad := []
	var most := 0
	for id in Data.items:
		var it: Dictionary = Data.items[id]
		if not it.has("arm"): continue
		if not ToolArt.has(id): bad.append(id + " has no shape")
		else:
			var s := ToolArt.shape(id)
			most = maxi(most, s.tris)
			if s.tris > 600: bad.append("%s has %d triangles" % [id, s.tris])
		if it.has("shot") and Arms.shot(it.shot).is_empty(): bad.append(id + " shoots nothing")
		for a in it.get("ammo", []): if not Data.items.has(a) or Arms.shot(Data.items[a].get("shot", "")).is_empty(): bad.append(id + " takes no " + a)
	ok.call("every weapon has a shape and something to shoot", bad.is_empty(), "most %d triangles %s" % [most, bad])
	bad.clear()
	Arms.shot("arrow")
	for k in Arms.book.shots:
		var s: Dictionary = Arms.book.shots[k]
		if s.has("does") and Arms.effect(s.does[0]).is_empty(): bad.append(k)
		if s.get("item", "") != "" and not Data.items.has(s.item): bad.append(k)
	ok.call("every shot does something that exists", bad.is_empty(), str(bad))
	for k in FightMoves.ROWS:
		if not FightMoves.STANCE.has(k): bad.append(k)
		for m in range(Arms.ONE, Arms.SWEEP + 1) + [Arms.HEAVY]: if not FightMoves.BLOWS.has(FightMoves.blow(k, m)) or not FightMoves.OWN.has(FightMoves.blow(k, m)) or FightMoves.long(k, m) <= FightMoves.wind(k, m): bad.append("%s %d" % [k, m])
	ok.call("every kind of weapon has a stance and seven blows", bad.is_empty(), str(bad))
	for k in Arms.HEAVIES: # never better than striking twice in the same time
		var h: Dictionary = Arms.HEAVIES[k]
		for id in Data.items:
			var it: Dictionary = Data.items[id]
			if Arms.kind(it) != k or not Game.is_weapon(it): continue
			if float(h.hit) / (1.0 / Game.pace(it) + float(h.draw)) > 1.12 * Game.pace(it): bad.append(id)
	ok.call("no heavy blow is worth more than light ones", bad.is_empty(), str(bad))
	ok.call("a guard tires, rest gives strength back", Arms.wind_after(50, 4, true) == 30.0 and Arms.wind_after(50, 1, false) == 74.0 and Arms.wind_after(3, 9, true) == 0.0)
	var from := Vector3(0.5, 60, 0.5)
	var v := Vector3(3, 14, -9)
	var one := Arms.at(from, v, 12.0, 0.7)
	var half := Arms.at(from, v, 12.0, 0.35)
	ok.call("a way can be taken up in the middle", one.distance_to(Arms.at(half, v - Vector3(0, 12.0 * 0.35, 0), 12.0, 0.35)) < 0.001)
	ok.call("a box is met from outside and inside", is_equal_approx(Arms.box(Vector3.ZERO, Vector3.FORWARD, 9, Vector3(-1, -1, -5), Vector3(1, 1, -4)), 4.0) and Arms.box(Vector3.ZERO, Vector3.FORWARD, 9, -Vector3.ONE, Vector3.ONE) == 0.0 and Arms.box(Vector3.ZERO, Vector3.FORWARD, 3, Vector3(-1, -1, -5), Vector3(1, 1, -4)) < 0)
	var sheet: String = preload("res://scripts/main.gd").arg("--sheet")
	if sheet: await _sheet(sheet, tree, preload("res://scripts/main.gd").arg("--page", "things"))

static func _sheet(path: String, tree: SceneTree, page: String) -> void:
	await tree.process_frame
	var cells := []
	if page == "things":
		for id in Data.items: if ArmArt.kind_of(Data.items[id]): cells.append([id])
	elif page == "show": # the best of everything, large
		cells = [["iron_sword", "ready"], ["titanium_sword", "shield"], ["iron_dagger", Arms.THREE, 2], ["iron_spear", Arms.ONE, 1], ["tungsten_warhammer", Arms.SLAM, 0], ["bow", "aim"], ["long_blaster", "aim"], ["blaster", "aim"], ["heavy_blaster", "ready"], ["throwing_axe", "aim"], ["grenade", "aim"], ["fist", "ready"]]
	else:
		for id in page.split(","):
			var k := Arms.kind(Data.item(id) if id != "fist" else {})
			cells.append([id, "ready"])
			if FightMoves.AIMING.has(k): cells.append_array([[id, "aim"], [id, "aim_up"]])
			if Arms.melee(Data.item(id) if id != "fist" else {}):
				cells.append_array([[id, "guard"], [id, "shield"], [id, "run"]])
				for m in range(Arms.ONE, Arms.SWEEP + 1) + [Arms.HEAVY]: for q in 3: cells.append([id, m, q])
			elif k in ["throw", "bomb"]: for q in 3: cells.append([id, Arms.THROW, q])
	var wide: int = {"things": 8, "show": 4}.get(page, 9)
	var cell: Vector2i = {"things": Vector2i(170, 170), "show": Vector2i(420, 420)}.get(page, Vector2i(200, 200))
	var im := Image.create(cell.x * wide, cell.y * ceili(cells.size() / float(wide)), false, Image.FORMAT_RGBA8)
	if page == "things":
		im.fill(Color("#2a3148"))
		for i in cells.size():
			var p := ToolArt.draw(cells[i][0])
			p.resize(150, 150, Image.INTERPOLATE_NEAREST)
			im.blend_rect(p, Rect2i(0, 0, 150, 150), Vector2i(i % wide * cell.x + 10, i / wide * cell.y + 10))
		im.save_png(path)
		return
	var v := SubViewport.new()
	v.size = cell
	v.own_world_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(v)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.1 if page != "show" else 2.9
	v.add_child(cam)
	cam.look_at_from_position(Vector3(3.4, 2.2, -4.4), Vector3(0, 1.1, -0.2))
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
	sun.look_at_from_position(Vector3(2, 4, -4), Vector3.ZERO)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	floor_.mesh.size = Vector2(9, 9)
	v.add_child(floor_)
	var tag := Label.new()
	tag.add_theme_font_size_override("font_size", 14)
	v.add_child(tag)
	for i in cells.size():
		var q: Array = cells[i]
		var a := Avatar.new()
		v.add_child(a)
		a.wear(Look.random(40 + (page.hash() if page != "show" else i) % 9, i % 5 if page == "show" else 0))
		a.set_off("titanium_shield" if q[1] is String and q[1] == "shield" else "")
		a.hold(q[0] if q[0] != "fist" else "")
		tag.text = ("Fists" if q[0] == "fist" else str(Data.items[q[0]].name)) if page == "show" else "%s %s" % [q[0], q[1] if q[1] is String else FightMoves.blow(a.fight.kind, q[1]) + " %d" % (q[2] + 1)]
		a.bits = Arms.READY
		var up := 0.0
		if q[1] is String:
			if q[1] in ["guard", "shield"]: a.bits |= Arms.GUARD
			if q[1] in ["aim", "aim_up"]: a.bits |= Arms.AIM
			if q[1] == "aim_up": up = 0.6
		for n in 30: a.animate(0.05, Avatar.RUN if q[1] is String and q[1] == "run" else Avatar.STAND, up)
		if q.size() > 2:
			a.make(q[1])
			var w := FightMoves.wind(a.fight.kind, q[1])
			var to: float = [w * 0.6, w, w + 0.1][q[2]]
			for n in 12: a.animate(to / 12.0, Avatar.STAND, 0.0)
		for n in 2: await RenderingServer.frame_post_draw
		var p := v.get_texture().get_image()
		p.convert(Image.FORMAT_RGBA8)
		im.blit_rect(p, Rect2i(Vector2i.ZERO, cell), Vector2i(i % wide * cell.x, i / wide * cell.y))
		a.queue_free()
	im.save_png(path)
	v.queue_free()
	await tree.process_frame
