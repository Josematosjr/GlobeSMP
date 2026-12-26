extends Node
## Development tool: `-- --windowed --reel <first> <last> <pictures per second> --shots <folder>` draws the film frame by frame.
## Every frame is a fixed step, so the result plays smoothly however slow this machine is.

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var i := a.find("--reel")
	var from := float(a[i + 1])
	var to := float(a[i + 2])
	var fps := float(a[i + 3])
	var out: String = a[a.find("--shots") + 1]
	DirAccess.make_dir_recursive_absolute(out)
	var r: CanvasLayer = load("res://scripts/client/intro/reel.gd").new()
	if "--low" in a: r.Stage.opt = Quality.PRESETS.low
	add_child(r)
	var need := {}
	for k in r.SHOTS.size():
		var stop: float = r.SHOTS[k + 1][0] if k + 1 < r.SHOTS.size() else 1e9
		if r.SHOTS[k][0] <= to and stop > from: need[r.SHOTS[k][1]] = 1
	var ms := Time.get_ticks_msec()
	r.prepare(need.keys())
	print("reel: sets built in ", Time.get_ticks_msec() - ms, " ms")
	r._open("story" if from < 152 else "road", from, 1e9 if from < 152 else 207.0)
	r.set_process(false)
	if r.map_job.has("id"): WorkerThreadPool.wait_for_task_completion(r.map_job.id); r.sets.space.earth_picture(r.map_job.out[0]); r.map_job = {"done": true}
	for w in 2:
		r.draw_at(from)
		await RenderingServer.frame_post_draw
	r.hint.modulate.a = 0.85 if from < 9 else 0.28
	ms = Time.get_ticks_msec()
	var n := 0
	var think := 0
	var most := [0, 0, 0.0]
	var f := int(ceil(from * fps - 0.001))
	while f / fps < to - 0.0001:
		var us := Time.get_ticks_usec()
		r.draw_at(f / fps)
		think += Time.get_ticks_usec() - us
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(out.path_join("%06d.jpg" % f), 0.94)
		var id: RID = r.port.get_viewport_rid()
		var info := func(what: int) -> int: return RenderingServer.viewport_get_render_info(id, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, what)
		var tris: int = info.call(RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		if tris > most[0]: most = [tris, info.call(RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), f / fps]
		f += 1
		n += 1
	print("reel: ", n, " pictures, ", (Time.get_ticks_msec() - ms) / maxi(1, n), " ms each, of which %.2f ms is the film's own code" % (think / 1000.0 / maxi(1, n)))
	print("reel: busiest picture at %.1f s has %d triangles in %d draw calls" % [most[2], most[0], most[1]])
	r.free_sets()
	get_tree().quit()
