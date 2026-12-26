extends Node3D
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	var cam := Camera3D.new(); cam.fov = 70; cam.far = 600; add_child(cam)
	for id in ["cow", "blue_whale", "rabbit"]:
		var kind := -1
		for j in Data.animals.size(): if Data.animals[j].id == id: kind = j
		var b := Beast.new(kind, 0); add_child(b); b.dress(0, true)
		for sc in [1.0, 0.7, 0.5]:
			get_viewport().scaling_3d_scale = sc; get_viewport().mesh_lod_threshold = 1.0 / sc
			var out := []
			for d in [6, 10, 20, 25, 30, 35, 40, 60, 100, 130, 160]:
				b.position = Vector3(0, -0.5, -d)
				for i in 3: await get_tree().process_frame
				await RenderingServer.frame_post_draw
				out.append("%d:%d" % [d, get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)])
			print("lod ", id, " ", sc, " ", " ".join(out))
		b.queue_free()
	var m0 := OS.get_static_memory_usage(); var v0 := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	var keep := []
	for j in Data.animals.size():
		var b := Beast.new(j, 0); add_child(b); b.dress(0, true); b.visible = false; keep.append(b)
	await get_tree().process_frame; await get_tree().process_frame
	print("memory of %d kinds: %.1f MB, video %.1f MB" % [keep.size(), (OS.get_static_memory_usage() - m0) / 1048576.0, (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) - v0) / 1048576.0])
	get_tree().quit()
