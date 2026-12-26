extends Node3D
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new(); add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 6.75; cam.position = Vector3(6, -3.375, 50); cam.far = 200
	for q in [[Vector3(-0.5, -0.7, -0.55), 1.0, Color(1, 0.97, 0.92)]]:
		var l := DirectionalLight3D.new(); l.basis = Basis.looking_at(q[0], Vector3.UP); l.light_energy = q[1]; l.light_color = q[2]; add_child(l)
	var we := WorldEnvironment.new(); var en := Environment.new()
	en.background_mode = Environment.BG_COLOR; en.background_color = Color("#101c38")
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color(0.7, 0.72, 0.95); en.ambient_light_energy = 0.75
	we.environment = en; add_child(we)
	var y := 0
	for kind in ["pickaxe", "axe", "shovel", "sword", "hoe"]:
		var x := 0
		for m in ["wood", "stone", "iron", "titanium", "tungsten"]:
			_put(m + "_" + kind, x, y); x += 1
		y += 1
	_put("shears", 5, 0); _put("bucket", 5, 1); _put("water_bucket", 5, 2)
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	get_tree().quit()
func _put(id: String, x: int, y: int) -> void:
	var t := ToolArt.get_tool(id)
	var n := MeshInstance3D.new(); n.mesh = t[0]; n.material_override = t[1]; add_child(n)
	var b := Basis(Vector3.BACK, -PI / 4) * Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.UP, -PI * 0.5 + 0.42)
	if id.contains("shovel"): b = Basis(Vector3.BACK, -PI / 4) * Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.UP, -0.37)
	if id.contains("bucket"): b = Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.UP, PI * 0.25)
	n.basis = b.scaled(Vector3.ONE * 1.25)
	n.position = Vector3(0.75 + x * 1.35, -0.95 - y * 1.3, 0)
	if x == 0: print(id, " tris ", ToolArt.shape(id).tris)
	var s := Sprite3D.new(); s.texture = ImageTexture.create_from_image(ToolArt.draw(id)); s.pixel_size = 0.0095; s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.position = Vector3(8.3 + x * 0.68, -0.7 - y * 0.8, 0); add_child(s)
