extends Node3D
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var a := Avatar.new(); add_child(a); a.position = Vector3(0, 0, 500)
	a.wear(Look.random(int(OS.get_environment("SEED"))) if OS.has_environment("SEED") else Look.DEFAULT.duplicate())
	var i := 0
	var g := GridContainer.new(); g.columns = 4; add_child(g)
	var things: Array = OS.get_environment("H").split(",") if OS.has_environment("H") else ["iron_pickaxe", "titanium_axe", "wood_shovel", "tungsten_sword", "stone_hoe", "shears", "water_bucket", "oak_planks", "bread", "torch", ""]
	var ks: Array = [0.0] if not OS.has_environment("K") else Array(OS.get_environment("K").split(",")).map(func(q): return float(q))
	for id in things: for k in ks:
		var c := SubViewportContainer.new(); var v := SubViewport.new(); v.size = Vector2i(316, 178); v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X
		v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		c.add_child(v); g.add_child(c)
		var cam := Camera3D.new(); cam.fov = 70; v.add_child(cam)
		var l := DirectionalLight3D.new(); l.basis = Basis.looking_at(Vector3(-0.4, -0.8, -0.5)); l.light_energy = 1.1; v.add_child(l)
		var we := WorldEnvironment.new(); var en := Environment.new(); en.background_mode = Environment.BG_COLOR; en.background_color = Color(0.45, 0.68, 0.9)
		en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color(0.7, 0.75, 0.95); en.ambient_light_energy = 0.75; we.environment = en; v.add_child(we)
		var r := PlayerHold.HandRig.new(); var h := Node3D.new(); cam.add_child(h); h.position = Vector3(0.36, -0.3, -0.56); h.add_child(r)
		r.dress(a); r.take(id); r.swing(k)
		i += 1
	for q in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
	get_tree().quit()
