class_name CreatureSheet
## Pictures of creatures without starting a game: `-- --windowed --selftest creatures --sheet file.png [--only shade,kraken]`.
## Four pictures each: standing, on its way, getting ready to strike, striking. All enemies when --only is left out.
## With `--afar` people-shaped ones stand front and back, first as they look close up, then in the light version for a distance.

static func draw(path: String, tree: SceneTree) -> void:
	await tree.process_frame
	var only: String = preload("res://scripts/main.gd").arg("--only")
	var list: Array = (Data.animals + SkyLife.GIANTS).filter(func(k): return k.id in only.split(",") if only else k.has("attacks") and k.attacks and k.has("name"))
	var afar := "--afar" in OS.get_cmdline_user_args()
	var cell := Vector2i(360, 270)
	var im := Image.create(cell.x * 4, cell.y * list.size(), false, Image.FORMAT_RGBA8)
	var v := SubViewport.new()
	v.size = cell
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(v)
	var cam := Camera3D.new()
	cam.fov = 30
	cam.far = 4000.0
	v.add_child(cam)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("8f9bb4")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("8f98c0")
	e.environment.ambient_light_energy = 0.9
	v.add_child(e)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	v.add_child(sun)
	sun.look_at_from_position(Vector3(4, 7, 6), Vector3.ZERO)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	floor_.mesh.size = Vector2(200, 200)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("7d8f6a")
	mat.roughness = 1.0
	floor_.mesh.material = mat
	v.add_child(floor_)
	var tag := Label.new()
	tag.add_theme_font_size_override("font_size", 15)
	tag.position = Vector2(6, 4)
	v.add_child(tag)
	for n in list.size():
		var k: Dictionary = list[n]
		var big := maxf(maxf(float(k.size[0]), float(k.size[1])), float(k.size[2]) * 0.55)
		floor_.visible = k.habitat != "water"
		var tris := 0
		for i in 4:
			var b := Beast.make(Data.animals.find(k) if k in Data.animals else -1 - SkyLife.GIANTS.find(k), n if k.get("body") == "person" else 0)
			v.add_child(b)
			b.dress(0, true)
			tris = b.sh.s.tris if b.sh else (b as PersonBeast).man.near_mesh.mesh.surface_get_array_index_len(0) / 3
			if b is PersonBeast and k.has("arms"): b.arms(k.arms[i % k.arms.size()], k.get("offs", [""])[i % k.get("offs", [""]).size()])
			b.rotation.y = [0.65, 1.5, 0.75, 0.35][i]
			if afar and b is PersonBeast:
				b.rotation.y = [0.5, 0.5, 2.7, 2.7][i]
				(b as PersonBeast).man.near_mesh.visible = i % 2 == 0
				if i % 2: (b as PersonBeast).man.far_mesh.visibility_range_begin = 0.0
			var a: Dictionary = k.attacks[0] if k.get("attacks") else {"do": "bite"}
			if k.id == "sky_whale": b.get_child(0).add_sibling(_garden())
			for f in 40: b.move(0.03, float(k.get("speed", 1.5)) if i == 1 else 0.0, 0.0)
			b.angry = i > 1
			if i > 1:
				b.threaten(a.do, 1.0)
				for f in 20: b.move(0.03, 0.0, 0.0)
			if i == 3:
				b.strike(a.do)
				for f in 3: b.move(0.03, 0.0, 0.0)
			cam.look_at_from_position(Vector3(0.0, float(k.size[1]) * 0.5 + big * 0.75, big * 2.9), Vector3(0, float(k.size[1]) * 0.45, 0))
			tag.text = "%s  %d triangles, %d wide" % [k.id, tris, b.sh.s.width if b.sh else 0] if i == 0 else ["", k.habitat, a.do, "strikes"][i]
			for f in 3: await RenderingServer.frame_post_draw
			var shot := v.get_texture().get_image()
			shot.convert(im.get_format())
			im.blit_rect(shot, Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * i, cell.y * n))
			b.queue_free()
	im.save_png(path)
	print("sheet: %d creatures in %s" % [list.size(), path])

static func _garden() -> MeshInstance3D:
	var g := MeshInstance3D.new()
	g.mesh = SkyLife._grow()
	g.material_override = ShaderMaterial.new()
	g.material_override.shader = preload("res://shaders/skylife.gdshader")
	return g

## `--headless -- --selftest creatures --find earth`: a wild place in every landscape of a world, for films and tests.
static func find(planet: String) -> void:
	var b: int = Data.planet_index[planet]
	var pl: Dictionary = Data.planets[b]
	var w := Data.make_world(planet)
	var got := {}
	seed(3)
	for i in 400000:
		var x := randi() % int(pl.width)
		var z := int(pl.depth * randf_range(0.12, 0.88))
		var id: String = Data.biome_info(planet, w.biome(x, z)).get("id", "")
		if got.has(id): continue
		var h := w.height(x, z)
		if [[14, 0], [-14, 0], [0, 14], [0, -14], [0, -26]].any(func(o): return absf(w.height(x + o[0], z + o[1]) - h) > 1.5): continue
		if w.biome(x + 40, z) != w.biome(x, z) or w.biome(x - 40, z + 30) != w.biome(x, z) or not Creatures.wild(b, x, z): continue
		got[id] = true
		print("%s %d %.0f %d" % [id, x, h, z])
