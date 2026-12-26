extends Node
## Development tool: `-- --windowed --film <script.txt> --shots <folder>` drives the real game and saves pictures.
## Each line is a command: wait 2 | shot name | cmd tp earth | key E | look yaw pitch | hold W 2 | gd <expression on the client>
var c

func _ready() -> void:
	c = get_parent()
	var Main := preload("res://scripts/main.gd")
	var out := Main.arg("--shots", "user://shots")
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().process_frame
	for l in FileAccess.get_file_as_string(Main.arg("--film")).split("\n", false):
		var a := l.strip_edges().split(" ", false)
		if a.is_empty() or a[0].begins_with("#"): continue
		var rest := l.strip_edges().substr(a[0].length() + 1)
		match a[0]:
			"wait": await get_tree().create_timer(float(a[1])).timeout
			"until":
				var t := Time.get_ticks_msec()
				while not _ev(rest) and Time.get_ticks_msec() - t < 45000: await get_tree().process_frame
			"cmd": Net.act("command", [rest])
			"act": Net.act(a[1], _ev(rest.substr(a[1].length() + 1)))
			"gd": _ev(rest)
			"set": (c.player if a[1] == "p" else c).set(a[2], _ev(rest.split(" ", true, 2)[2]))
			"go": # body x y z, for a ship or a walker
				c.player.place_at(Data.planet_index[a[1]] if a[1] != "space" else -1, [float(a[2]), float(a[3]), float(a[4])])
			"look":
				c.player.yaw = float(a[1])
				c.player.pitch = float(a[2])
				c.player.q = Quaternion(Basis(Vector3.UP, c.player.yaw) * Basis(Vector3.RIGHT, c.player.pitch))
			"key":
				for down in [true, false]:
					var e := InputEventKey.new()
					e.physical_keycode = OS.find_keycode_from_string(a[1])
					e.keycode = e.physical_keycode
					e.pressed = down
					Input.parse_input_event(e)
					await get_tree().process_frame
			"press", "release":
				var e := InputEventKey.new()
				e.physical_keycode = OS.find_keycode_from_string(a[1])
				e.keycode = e.physical_keycode
				e.pressed = a[0] == "press"
				Input.parse_input_event(e)
			"mouse":
				var e := InputEventMouseButton.new()
				e.button_index = int(a[1])
				e.pressed = a[2] == "down"
				e.position = get_viewport().get_visible_rect().size / 2
				Input.parse_input_event(e)
			"shot":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(out.path_join(a[1] + ".png"))
				print("shot ", a[1], "  frame ", Engine.get_frames_drawn(), " state ", c.state, " b ", c.view.body, " l ", c.player.l)
	get_tree().quit()

func _ev(s: String) -> Variant:
	var e := Expression.new()
	if e.parse(s, ["c", "p", "v", "ui"]) != OK:
		print("film: ", e.get_error_text(), " in ", s)
		return null
	return e.execute([c, c.player, c.view, c.ui], self)
