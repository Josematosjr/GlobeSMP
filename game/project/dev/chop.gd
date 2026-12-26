extends Node3D
func _ready() -> void:
	get_window().size = Vector2i(1920, 540)
	var l := DirectionalLight3D.new(); l.basis = Basis.looking_at(Vector3(-0.4, -0.8, -0.5)); add_child(l)
	var we := WorldEnvironment.new(); var en := Environment.new(); en.background_mode = Environment.BG_COLOR; en.background_color = Color(0.45, 0.68, 0.9)
	en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color(0.7, 0.75, 0.95); en.ambient_light_energy = 0.75; we.environment = en; add_child(we)
	var cam := Camera3D.new(); add_child(cam); cam.position = Vector3(0, 1.6, 9); cam.fov = 28; cam.look_at(Vector3(0, 1.2, 0))
	var ks := [0.0, 0.1, 0.22, 0.34, 0.44, 0.54, 0.7, 0.0]
	for i in 8:
		var a := Avatar.new(); add_child(a); a.wear(Look.DEFAULT.duplicate()); a.hold("iron_pickaxe" if i < 7 else "water_bucket")
		a.position = Vector3((i - 3.5) * 1.75, 0, 0); a.rotation.y = -PI * 0.5 + 0.7
		for q in 30: a.animate(0.03, 0, 0.0, {})
		a.swing = 1.0 - ks[i] if i else 0.0
		a.animate(0.0001, 0, 0.0, {})
	for q in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/chop.png")
	get_tree().quit()
