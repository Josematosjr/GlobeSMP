extends Node
## Development tool: `-- --windowed --film <script.txt> --shots <folder>` drives the real game and saves pictures.
## Each line is a command: wait 2 | shot name | cmd tp earth | key E | look yaw pitch | hold W 2 | fill 10 | gd <expression on the client>
var c
var cast: Array = [] ## people put there for a picture
var fast := false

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
		_draw_on(false)
		if fast: print("film %.1f s: %s" % [Time.get_ticks_msec() / 1000.0, l.left(70)])
		match a[0]:
			"fast": fast = a[1] == "1"
			"wait": await get_tree().create_timer(float(a[1])).timeout
			"until":
				var t := Time.get_ticks_msec()
				while not _ev(rest) and Time.get_ticks_msec() - t < 45000: await get_tree().process_frame
			"cmd": Net.act("command", [rest])
			"act": Net.act(a[1], _ev(rest.substr(a[1].length() + 1)))
			"fill": # put down this many ships, to see a busy station
				for i in int(a[1]):
					Net.act("command", ["give %s ship_%s" % [c.player_name if "player_name" in c else "Jose", ["wren", "heron", "pelican"][i % 3]]])
					Net.act("slot", [0])
					Net.act("place", [int(c.player.pos()[0]), int(c.player.pos()[1]), int(c.player.pos()[2]) + 1])
					await get_tree().create_timer(0.08).timeout
				var mine: String = c.ents.ships.keys().reduce(func(x, y): return x if int(x) > int(y) else y)
				for id in c.ents.ships: if id != mine: c.ents.ships[id].owner = "" # on this screen only: other people's ships
			"gd": _ev(rest)
			"set": (c.player if a[1] == "p" else c).set(a[2], _ev(rest.split(" ", true, 2)[2]))
			"go": # body x y z, for a ship or a walker
				c.player.place_at(Data.planet_index[a[1]] if a[1] != "space" else -1, [float(a[2]), float(a[3]), float(a[4])])
			"look":
				c.player.yaw = float(a[1])
				c.player.pitch = float(a[2])
				c.player.q = Quaternion(Basis(Vector3.UP, c.player.yaw) * Basis(Vector3.RIGHT, c.player.pitch))
			"person": # person 2 1.5 -4 0.3 [helmet suit tank]: one of species 2 beside the player, right 1.5, back -4, turned 0.3
				var n := Avatar.new()
				c.view.add_child(n)
				n.wear(Look.of(int(a[1])))
				if a.size() > 7: n.set_gear(a[5], a[6], a[7])
				var to: Vector3 = c.player.l + Basis(Vector3.UP, c.player.yaw) * Vector3(float(a[2]), 0, float(a[3]))
				n.transform = Transform3D(Basis(Vector3.UP, c.player.yaw + PI + float(a[4])), to)
				cast.append(n)
			"beast": # beast sheep 1.5 -4 0.3 [look] [speed]: an animal beside the player, look 1 is shorn
				var kind := -1
				for i in Data.animals.size(): if Data.animals[i].id == a[1]: kind = i
				var n := Beast.new(kind, cast.size())
				c.view.add_child(n)
				n.dress(int(a[5]) if a.size() > 5 else 0, true)
				var to: Vector3 = c.player.l + Basis(Vector3.UP, c.player.yaw) * Vector3(float(a[2]), 0, float(a[3]))
				for h in 12: # down to the ground, or up out of it
					var b: int = c.player.world().get_block(c.view.ox + int(floor(to.x)), int(floor(to.y + 6 - h)), c.view.oz + int(floor(to.z)))
					if b > 0 and Data.blocks[b].get("solid", true) and Data.blocks[b].shape == "cube":
						to.y = floor(to.y + 6 - h) + 1.0
						break
				n.transform = Transform3D(Basis(Vector3.UP, c.player.yaw + float(a[4])), to)
				for i in 90: n.move(0.02, float(a[6]) if a.size() > 6 else 0.0, 0.0)
				cast.append(n)
			"flat": # flat 10 [grass_block]: level ground around the player, on this screen only
				var w = c.player.world()
				var at: Array = c.player.pos()
				var top: int = Data.block_id[a[2]] if a.size() > 2 else w.get_block(int(floor(at[0])), int(floor(at[1])) - 1, int(floor(at[2])))
				for x in range(-int(a[1]), int(a[1]) + 1): for z in range(-int(a[1]), int(a[1]) + 1):
					for y in range(-1, 14): w.set_block(int(floor(at[0])) + x, int(floor(at[1])) + y, int(floor(at[2])) + z, top if y < 0 else 0)
			"hit": # hits the closest animal
				var best := -1
				for id in c.ents.beasts: if best < 0 or Space.dist(c.ents.beasts[id].pos, c.player.pos()) < Space.dist(c.ents.beasts[best].pos, c.player.pos()): best = id
				Net.act("hit", [best])
			"clear": # takes the people and animals of the film away
				for n in cast: n.queue_free()
				cast.clear()
			"aim": # look at a place in the view: aim <expression>
				var to: Vector3 = _ev(rest) - c.view.cam.position
				c.player.yaw = atan2(-to.x, -to.z)
				c.player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
			"near": # stand beside the closest animal of a kind: near cow 5
				var best := {}
				for i in 900:
					for x in c.ents.beasts.values():
						if str(Data.animals[x.kind].id) == a[1] and (best.is_empty() or Space.dist(x.pos, c.player.pos()) < Space.dist(best.pos, c.player.pos())): best = x
					if not best.is_empty(): break
					await get_tree().process_frame
				if best.is_empty():
					print("film: no ", a[1], " here, only ", c.ents.beasts.values().map(func(x): return Data.animals[x.kind].id))
					continue
				var r := float(a[2])
				var at: Array = best.pos.duplicate()
				var side := Vector3(0, 0, 1).rotated(Vector3.UP, float(best.yaw) + 1.0) * r
				at[0] += side.x
				at[2] += side.z
				at[1] += float(a[3]) if a.size() > 3 else 0.4
				Net.act("command", ["tp %f %f %f" % at])
				await get_tree().create_timer(1.2).timeout
				var to: Vector3 = best.node.position + Vector3(0, float(Data.animals[best.kind].size[1]) * 0.55, 0) - c.view.cam.position
				c.player.yaw = atan2(-to.x, -to.z)
				c.player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
				await get_tree().create_timer(0.3).timeout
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
			"hold":
				for down in [true, false]:
					var e := InputEventKey.new()
					e.physical_keycode = OS.find_keycode_from_string(a[1])
					e.keycode = e.physical_keycode
					e.pressed = down
					Input.parse_input_event(e)
					await get_tree().create_timer(float(a[2]) if down else 0.05).timeout
			"mouse":
				var e := InputEventMouseButton.new()
				e.button_index = int(a[1])
				e.pressed = a[2] == "down"
				e.position = get_viewport().get_visible_rect().size / 2
				Input.parse_input_event(e)
			"shot":
				_draw_on(true)
				for i in 2 if fast else 0: await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(out.path_join(a[1] + ".png"))
				print("shot ", a[1], "  frame ", Engine.get_frames_drawn(), " state ", c.state, " b ", c.view.body, " l ", c.player.l)
	get_tree().quit()

func _process(dt: float) -> void: 
	for n in cast:
		if n is Beast: n.move(dt, n.go, 0.0)
		else: n.animate(dt, 0, 0.0)
## Nothing is drawn while waiting with "fast 1", so scripted play runs near full speed on a PC without a graphics card.
func _draw_on(v: bool) -> void:
	if fast: RenderingServer.render_loop_enabled = v

func _ev(s: String) -> Variant:
	var e := Expression.new()
	if e.parse(s, ["c", "p", "v", "ui"]) != OK:
		print("film: ", e.get_error_text(), " in ", s)
		return null
	return e.execute([c, c.player, c.view, c.ui], self)
