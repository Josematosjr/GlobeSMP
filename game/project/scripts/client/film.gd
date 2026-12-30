extends Node
## Development tool: `-- --windowed --film <script.txt> --shots <folder>` drives the real game and saves pictures.
## Each line is a command: wait 2 | shot name | cmd tp earth | key E | look yaw pitch | hold W 2 | fill 10 | gd <expression on the client>
var c
var cast: Array = [] ## people put there for a picture
var fast := false
var pad_no := 0
var face := false ## keep looking at the closest animal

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
			"draw": # draw 1: also while waiting with "fast 1", for the player's own camera
				RenderingServer.render_loop_enabled = a[1] == "1"
				RenderingServer.viewport_set_update_mode(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_ALWAYS if a[1] == "1" else RenderingServer.VIEWPORT_UPDATE_DISABLED)
			"face": face = a[1] == "1"
			"wait": await get_tree().create_timer(float(a[1])).timeout
			"until":
				var t := Time.get_ticks_msec()
				while not _ev(rest) and Time.get_ticks_msec() - t < float(Main.arg("--patience", "45")) * 1000: await get_tree().process_frame
			"sees": # sees <what it says> :: <expression>: for what is true only for a moment. A check after an until can come a picture too late
				var t := Time.get_ticks_msec()
				var seen := false
				while not seen and Time.get_ticks_msec() - t < float(Main.arg("--patience", "45")) * 1000:
					seen = _ev(rest.get_slice(" :: ", 1))
					if not seen: await get_tree().process_frame
				print("%s  %s" % ["ok  " if seen else "FAIL", rest.get_slice(" :: ", 0)])
			"cmd": Net.act("command", [rest])
			"do": Net.act("command", [_ev(rest)]) # a command that has to be worked out: do "tp %f %f %f" % c.somewhere()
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
			"hand": # hand furnace: take this into the hand, from the first nine slots
				for i in 9: if c.inv[i] != null and c.inv[i][0] == a[1]: c.player.slot = i
				Net.act("slot", [c.player.slot])
			"check": print("%s  %s" % ["ok  " if _ev(rest.get_slice(" :: ", 1)) else "FAIL", rest.get_slice(" :: ", 0)], "  ", _ev(rest.get_slice(" :: ", 2)) if rest.count(" :: ") > 1 else "") # check <what it says> :: <expression that has to be true> [:: <what to print>]
			"set": (c.player if a[1] == "p" else c).set(a[2], _ev(rest.split(" ", true, 2)[2]))
			"go": # body x y z, for a ship or a walker
				c.player.place_at(Data.planet_index[a[1]] if a[1] != "space" else -1, [float(a[2]), float(a[3]), float(a[4])])
			"look":
				c.player.yaw = float(a[1])
				c.player.pitch = float(a[2])
				c.player.q = Quaternion(Basis(Vector3.UP, c.player.yaw) * Basis(Vector3.RIGHT, c.player.pitch))
			"meet": # meet orrin [2.2]: go and stand in front of somebody who lives here
				var who = c.part("aliens").people.filter(func(q): return q.id == a[1])[0]
				who.go(c.view.time)
				var is_: Vector3 = c.part("aliens").info(who).pos
				var on: Vector3 = is_ + Vector3(-sin(who.yaw), 0, -cos(who.yaw)) * (float(a[2]) if a.size() > 2 else 2.2)
				Net.act("command", ["tp %f %f %f" % [on.x, on.y + 0.05, on.z]])
				var t := Time.get_ticks_msec()
				while Vector3(c.player.pos()[0] - on.x, 0, c.player.pos()[2] - on.z).length() > 1.0 and Time.get_ticks_msec() - t < 9000: await get_tree().process_frame
				c.player.yaw = atan2(-(is_.x - on.x), -(is_.z - on.z))
				c.player.pitch = 0.0
			"at": # at <expression>: look at this place on the screen's map, such as a ship's node.position
				var to: Vector3 = _ev(rest) - c.view.cam.position
				c.player.yaw = atan2(-to.x, -to.z)
				c.player.pitch = atan2(to.y, Vector2(to.x, to.z).length())
				await get_tree().process_frame
			"person": # person 2 1.5 -4 0.3 [helmet suit tank]: one of species 2 beside the player, right 1.5, back -4, turned 0.3
				var n := Avatar.new()
				c.view.add_child(n)
				n.wear(Look.of(int(a[1])))
				if a.size() > 7: n.set_gear(a[5], a[6], a[7])
				var to: Vector3 = c.player.l + Basis(Vector3.UP, c.player.yaw) * Vector3(float(a[2]), 0, float(a[3]))
				n.transform = Transform3D(Basis(Vector3.UP, c.player.yaw + PI + float(a[4])), to)
				cast.append(n)
			"block": # block torch 1.5 0 -4: puts one beside the player, right 1.5, up 0, back -4, on this screen only
				var to: Vector3 = c.player.l + Basis(Vector3.UP, c.player.yaw) * Vector3(float(a[2]), 0, float(a[4]))
				c.view.here().set_block(c.view.ox + floori(to.x), floori(c.player.l.y + 0.1) + int(a[3]), c.view.oz + floori(to.z), Data.bid(a[1]))
			"beast": # beast sheep 1.5 -4 0.3 [look] [speed]: an animal beside the player, look 1 is shorn
				var kind := -1
				for i in Data.animals.size(): if Data.animals[i].id == a[1]: kind = i
				var n := Beast.make(kind, cast.size())
				c.view.add_child(n)
				n.dress(int(a[5]) if a.size() > 5 else 0, true)
				if n is PersonBeast: n.arms(Data.animals[kind].get("arms", [""])[0], Data.animals[kind].get("offs", [""])[-1])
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
			"near": # stand beside the closest animal of a kind: near cow 5 (or: near any 5)
				var best := {}
				for i in 900:
					for x in c.ents.beasts.values():
						if (a[1] == "any" or str(Data.animals[x.kind].id) == a[1]) and (best.is_empty() or Space.dist(x.pos, c.player.pos()) < Space.dist(best.pos, c.player.pos())): best = x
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
			"pad": # pad a down | pad a up | pad a [seconds]: a button of a controller, as if one were plugged in
				for down in [true, false]:
					if a.size() > 2 and a[2] == ("up" if down else "down"): continue
					var e: InputEvent
					if a[1] in ["lt", "rt"]:
						e = InputEventJoypadMotion.new()
						e.axis = JOY_AXIS_TRIGGER_LEFT if a[1] == "lt" else JOY_AXIS_TRIGGER_RIGHT
						e.axis_value = 1.0 if down else 0.0
					else:
						e = InputEventJoypadButton.new()
						e.button_index = Controls.NAMES.find_key(a[1])
						e.pressed = down
					e.device = pad_no
					Input.parse_input_event(e)
					await get_tree().create_timer(float(a[2]) if down and a.size() > 2 and a[2].is_valid_float() else 0.06).timeout
			"choose": # choose Settings: the pointer of the controller goes to the button with this text
				for i in 300:
					var found := Controls.me.pointer.all(Controls.me.pointer.root()).filter(func(n): return n is Button and n.text.to_lower() == rest.to_lower()) if Controls.me.pointer.root() else []
					if found.size():
						Controls.me.pointer.choose(found[0])
						break
					await get_tree().process_frame
			"push": # push Close: the mouse presses the button or key hint with these words, there where it really is
				var hit: Control = null
				var spot := Vector2(9, 9)
				for i in 2: # the mouse moves first, far enough to count as a hand on it (controls.gd _really): what is there for a controller goes away
					for w in 120:
						if w > 5 and not c.controls.pad: break
						var over := InputEventMouseMotion.new()
						over.position = spot
						over.global_position = spot
						over.relative = Vector2(20, 0)
						over.screen_relative = over.relative
						Input.parse_input_event(over)
						await get_tree().process_frame
					hit = null
					for n in c.find_children("*", "Control", true, false):
						if n.is_visible_in_tree() and (n is Button and n.text.to_lower() == rest.to_lower() or n is KeyText and n.mouse_filter == Control.MOUSE_FILTER_STOP and n.text.ends_with("] " + rest)): hit = n
					if hit: spot = hit.get_viewport().get_screen_transform() * hit.get_global_transform_with_canvas() * (hit.size / 2)
				if hit == null: print("FAIL there is nothing to click: ", rest)
				else:
					for down in [true, false]:
						var e := InputEventMouseButton.new()
						e.button_index = MOUSE_BUTTON_LEFT
						e.pressed = down
						e.position = spot
						e.global_position = e.position
						Input.parse_input_event(e)
						await get_tree().process_frame
			"padno": pad_no = int(a[1]) # which controller the next lines are
			"stick": # stick ls 0.5 -1 [seconds]: right and down are positive, stays there without a time
				for v in [Vector2(float(a[2]), float(a[3])), Vector2.ZERO]:
					for i in 2:
						var e := InputEventJoypadMotion.new()
						e.device = pad_no
						e.axis = Controls.STICKS[a[1]][i]
						e.axis_value = v[i]
						Input.parse_input_event(e)
					if a.size() < 5: break
					await get_tree().create_timer(float(a[4]) if v != Vector2.ZERO else 0.05).timeout
			"pilot": # pilot 1: drives a race by itself, with the keys of a player
				for n in c.get_children(): if n is RacePilot: n.queue_free()
				if a[1] == "1":
					var n := RacePilot.new()
					n.c = c
					c.add_child(n)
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
				e.position = Vector2(DisplayServer.window_get_size()) * (Vector2(float(a[3]), float(a[4])) if a.size() > 4 else Vector2(0.5, 0.5)) # mouse 1 down [0.5 0.5]: where on the screen
				e.global_position = e.position
				Input.parse_input_event(e)
			"explorer": # on this screen only: somebody who has seen a lot, to test the map
				var id: String = a[1]
				var w: int = Data.planets[Data.planet_index[id]].width / 64
				if not c.disc.has(id): c.disc[id] = {}
				var x0 := int(c.player.pos()[0]) >> 6
				var z0 := int(c.player.pos()[2]) >> 6
				for dz in range(-120, 121): for dx in range(-120, 121):
					if Vector2(dx, dz).length() < 85 + 30 * sin(atan2(dz, dx) * 5.0): c.disc[id][posmod(x0 + dx, w) * 65536 + z0 + dz] = 1
				for q in Data.places[id]: c.seen["place:" + q.id] = 1
			"cost": # what one frame costs without the graphics card: cost <name>
				_draw_on(true)
				var sum := 0.0
				for i in 30:
					await get_tree().process_frame
					sum += Performance.get_monitor(Performance.TIME_PROCESS)
				print("cost %s: %.2f ms of work, %d draws, %d triangles, %d MB of pictures" % [rest, sum / 30 * 1000, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576])
			"clock": # clock 4: until the computer's clock is at a multiple of 4 seconds, so two films do something together
				var part := int(Time.get_unix_time_from_system() / float(a[1]))
				while int(Time.get_unix_time_from_system() / float(a[1])) == part: await get_tree().process_frame
			"takes": # what one step of something takes: takes 0.016 c.controls._process
				var f := _ev(rest.get_slice(" ", 1).get_basename()) as Object
				var t := Time.get_ticks_usec()
				for i in 200: f.call(rest.get_extension(), float(a[1]))
				print("takes %s: %.1f microseconds" % [a[2], (Time.get_ticks_usec() - t) / 200.0])
			"nudge": # nudge 30 0: the mouse moves this many pixels, as a hand does it
				var e := InputEventMouseMotion.new()
				e.relative = Vector2(float(a[1]), float(a[2]))
				e.screen_relative = e.relative
				Input.parse_input_event(e)
				await get_tree().process_frame
			"point", "click", "wheel": # the mouse on a screen of 1280 by 720: point 640 300 | click 640 300 | wheel 640 300 5
				var to := Vector2(float(a[1]), float(a[2]))
				var e := InputEventMouseMotion.new()
				e.position = get_viewport().get_final_transform() * to
				e.global_position = e.position
				get_viewport().warp_mouse(to)
				await get_tree().process_frame
				Input.parse_input_event(e)
				await get_tree().process_frame
				for i in {"point": 0, "click": 2}.get(a[0], absi(int(a[-1])) * 2):
					var b := InputEventMouseButton.new()
					b.button_index = MOUSE_BUTTON_LEFT if a[0] == "click" else (MOUSE_BUTTON_WHEEL_UP if int(a[3]) > 0 else MOUSE_BUTTON_WHEEL_DOWN)
					b.position = e.position
					b.global_position = e.position
					b.pressed = i % 2 == 0
					Input.parse_input_event(b)
					await get_tree().process_frame
			"shot":
				_draw_on(true)
				for i in 2 if fast else 0: await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(out.path_join(a[1] + ".png"))
				for q in _cut_off(get_tree().root): print("cut off in %s: %s" % [a[1], q])
				var vp := get_viewport().get_viewport_rid()
				var info := func(n: int) -> int: return RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, n)
				print("shot ", a[1], "  frame ", Engine.get_frames_drawn(), " state ", c.state, " b ", c.view.body, " l ", c.player.l, "  draws ", info.call(RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), " tris ", info.call(RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME))
	get_tree().quit()

## Words that don't fit where they stand: longer than their button or label, or past the edge of what holds them.
func _cut_off(n: Node) -> Array:
	var out := []
	for l in n.find_children("*", "Label", true, false) + n.find_children("*", "Button", true, false):
		if not l.is_visible_in_tree() or l.text == "" or l is Label and l.autowrap_mode != TextServer.AUTOWRAP_OFF: continue
		var need: float = l.get_theme_font("font").get_string_size(l.atr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
		var end: float = l.global_position.x + (l.size.x if l is Button else need)
		var up: Node = l.get_parent()
		var lost: float = need - l.size.x if l is Button or l.clip_text else 0.0
		while up is Control and lost <= 1.0:
			if up.clip_contents or up is Panel or up is PanelContainer: lost = maxf(lost, end - up.global_position.x - up.size.x)
			up = up.get_parent()
		if lost > 1.0: out.append("%s (%d too long)" % [l.atr(l.text), lost])
	return out

func _process(dt: float) -> void:
	for n in cast:
		if n is Beast: n.move(dt, n.go, 0.0)
		else: n.animate(dt, 0, 0.0)
	if not face or c.ents.beasts.is_empty(): return
	var best: Dictionary = c.ents.beasts.values().reduce(func(x, y): return x if Space.dist(x.pos, c.player.pos()) < Space.dist(y.pos, c.player.pos()) else y)
	var to: Vector3 = best.node.position + Vector3(0, float(Data.animals[best.kind].size[1]) * 0.55, 0) - c.view.cam.position
	c.player.yaw = atan2(-to.x, -to.z)
	c.player.pitch = atan2(to.y, Vector2(to.x, to.z).length())

## Nothing is drawn while waiting with "fast 1", so scripted play runs near full speed on a PC without a graphics card.
func _draw_on(v: bool) -> void:
	if not fast: return
	Engine.max_fps = 0 if v else 60
	Engine.time_scale = 0.01 if v else 1.0 # drawing a frame takes seconds there: splashes and sparks would be over in the picture
	RenderingServer.render_loop_enabled = v
	RenderingServer.viewport_set_update_mode(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_ALWAYS if v else RenderingServer.VIEWPORT_UPDATE_DISABLED)

## For films, which can't write a func of their own: the sign of somebody or something, the card of a player, one's own ship.
func sign_of(who: String) -> Dictionary:
	for m in c.markers(): if m.name.begins_with(who): return m
	return {}
func card_of(who: String) -> Dictionary:
	for q in c.ents.people.values(): if q.get("card", {}).get("name", "") == who: return q.card
	return {}
func my_ship() -> String:
	for id in c.ents.ships: if c.ents.ships[id].owner == c.my_id: return id
	return ""
## Flies the ship to a place in space high over a friend.
func fly_over(who: String, high: float) -> void:
	var m: Dictionary = c.mates[card_of(who).peer]
	c.player.place_at(-1, Space.to_space(Data.planets[m.b], m.pos[0], high, m.pos[2], c.view.time))
## The people on the map that is open, and somebody as the game draws them.
func on_map() -> Array:
	var maps: Array = c.ui.find_children("*", "Control", true, false).filter(func(m): return m is MapView)
	return maps[0]._marks().filter(func(m): return m.get("sign", "") in ["friend", "skull"] or m.get("what", "") == "Player").map(func(m): return m.name) if maps else []
func person(who: String) -> Dictionary: return c.ents.people.get(card_of(who).get("peer", 0), {})
## Whether a sign lies exactly where somebody is, seen from the eye.
func points_at(who: String) -> bool:
	var m := sign_of(who)
	var q: Dictionary = c.mates.get(card_of(who).get("peer", 0), {})
	if m.is_empty() or q.is_empty(): return false
	return (m.at - c.view.cam.position).normalized().dot((c.view.appear(q.b, q.pos).origin - c.view.cam.position).normalized()) > 0.9999

## For lines of a script, which don't know "is": lies this screen over the game? shows("ShopView")
func shows(kind: String) -> bool: return c.menu != null and c.menu.get_script() != null and c.menu.get_script().get_global_name() == kind
func money_says() -> Dictionary: return PlayersScreen.answer
## The tile of the inventory a thing is under.
func family_of(id: String) -> String: return Craft.family(id)
## Free ground close to the player or to a block, [x, y, z], to put something on or to stand on: crash sites have trees,
## slopes and water in any direction.
func beside(at: Array = c.player.pos()) -> Array:
	var w: GlobeWorld = c.player.world()
	for r in [2, 3]: for i in 8:
		var x: int = floori(at[0]) + [r, -r, 0, 0, r, -r, r, -r][i]
		var z: int = floori(at[2]) + [0, 0, r, -r, r, r, -r, -r][i]
		for y in [floori(at[1] + 0.1), floori(at[1] + 0.1) + 1, floori(at[1] + 0.1) - 1]:
			if Data.fills(maxi(0, w.get_block(x, y - 1, z))) and w.get_block(x, y, z) == 0 and w.get_block(x, y + 1, z) == 0: return [x, y, z]
	return [floori(at[0]) + 2, floori(at[1]), floori(at[2])]
func slot_of(id: String) -> int:
	for i in c.inv.size(): if c.inv[i] and c.inv[i][0] == id: return i
	return -1
func texts() -> String: ## everything that is written on the screen that is open
	return " | ".join(c.ui.screen.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return l.text)) if c.ui.screen else ""
func writes() -> bool: return get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit
func write_first() -> void: c.menu.find_children("*", "LineEdit", true, false)[0].grab_focus() ## the first field of the screen

func _ev(s: String) -> Variant:
	var e := Expression.new()
	if e.parse(s, ["c", "p", "v", "ui", "data"]) != OK:
		print("film: ", e.get_error_text(), " in ", s)
		return null
	return e.execute([c, c.player, c.view, c.ui, Data], self)
