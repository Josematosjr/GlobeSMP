extends Node
## Travel gear, big tools and the water bucket played with real keys in the real game, while a second player watches:
## run by tools/test_gear.sh. The rules alone are checked by `--selftest gear`.

const Main := preload("res://scripts/main.gd")
const Y := 150 ## a floor in the sky
const Z := 60000
var c
var fails := 0

func ok(what: String, v: bool, note: Variant = "") -> void:
	print(("ok    " if v else "FAIL  ") + what + ("  " + str(note) if str(note) != "" else ""))
	if not v: fails += 1

func wait(f: Callable, sec := 8.0) -> bool:
	var t := Time.get_ticks_msec()
	while not f.call():
		if Time.get_ticks_msec() - t > sec * 1000: return false
		await get_tree().process_frame
	return true
func rest(sec: float) -> void: await get_tree().create_timer(sec).timeout
func cmd(t: String) -> void: Net.act("command", [t])

func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
func click(b: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = down
	e.position = Vector2(DisplayServer.window_get_size()) * 0.5
	Input.parse_input_event(e)
func tap(k: Key) -> void:
	key(k, true)
	await rest(0.06)
	key(k, false)

func count(id: String) -> int: return Game.count_of(c.inv, id) if c.inv.size() else 0
func at(x: int, y: int, z: int) -> int: return c.player.world().get_block(x, y, z)
func hp() -> float: return c.stats.get("hp", 0.0)
func go(x: float, y: float, z: float) -> void:
	var s: int = c.player.seq
	cmd("tp %f %f %f" % [x, y, z])
	await wait(func(): return c.player.seq != s)
func take(id: String, n := 1) -> void: # into the hand
	if count(id) < n:
		cmd("give %s %s %d" % [Main.arg("--name"), id, n])
		await wait(func(): return count(id) >= n)
	for i in Game.INV: if c.inv[i] and c.inv[i][0] == id:
		if i > 8:
			Net.act("move", [i, 8, c.inv[i][1]])
			await wait(func(): return c.inv[8] and c.inv[8][0] == id)
			i = 8
		c.player.slot = i
		Net.act("slot", [i])
		return
func put_on(id: String, n := 1) -> void: # with the right button, like a player
	await take(id, n)
	c.player.pitch = 1.2
	await rest(0.5)
	click(MOUSE_BUTTON_RIGHT, true)
	await wait(func(): return c.inv[38] and c.inv[38][0] == id, 3)
	click(MOUSE_BUTTON_RIGHT, false)
	ok("%s goes onto the back with the right button" % id, c.inv[38] and c.inv[38][0] == id, c.inv[38])

func _ready() -> void:
	c = get_parent()
	c.player.third = 0
	await wait(func(): return c.state in ["choose", "story"], 30)
	await rest(0.3)
	c.cine.reset() # no film, or its end opens the page for a new character in the middle of the test
	Net.act("start", ["earth"])
	await wait(func(): return c.state == "intro", 20)
	c.cine.mode = ""
	c.cine.t = 99.0
	c.intro_done()
	await wait(c.playing, 20)
	if Main.arg("--name") == "Ann": await play()
	else: await watch()
	print("RESULT %s %s (%d failed)" % [Main.arg("--name"), "FAILED" if fails else "PASSED", fails])
	get_tree().quit(1 if fails else 0)

func play() -> void:
	var p: Player = c.player
	cmd("tutorial skip") # learners may dig near a crash site, which would hide what is tested there
	cmd("gamemode creative")
	cmd("tp earth 0 %d" % Z)
	await wait(func(): return absf(p.pos()[2] - Z) < 9, 20)
	await go(0.5, Y + 3, Z + 0.5)
	cmd("fill -9 %d %d 9 %d %d stone" % [Y - 1, Z - 9, Y - 1, Z + 9])
	cmd("fill -4 %d %d 4 %d %d stone" % [Y, Z - 5, Y + 5, Z - 3])
	await wait(func(): return at(0, Y + 1, Z - 3) == Data.bid("stone") and at(9, Y - 1, Z + 9) == Data.bid("stone"))
	p.fly = false
	cmd("gamemode survival")
	await wait(func(): return p.ground and c.stats.get("mode") == "survival")
	print("ANN READY")
	# --- big tools
	await take("steel_hammer")
	p.yaw = 0.0
	p.pitch = 0.0
	await wait(func(): return p.area.size() == 9, 3)
	ok("the hammer marks 3 by 3 blocks", p.area.size() == 9, p.area)
	key(KEY_SHIFT, true)
	await rest(0.4)
	ok("and just one while sneaking", p.area.size() == 1, p.area.size())
	key(KEY_SHIFT, false)
	await wait(func(): return p.area.size() == 9, 3)
	click(MOUSE_BUTTON_LEFT, true)
	await wait(func(): return count("cobblestone") + count("stone") >= 9, 12)
	click(MOUSE_BUTTON_LEFT, false)
	await rest(0.4)
	ok("one blow takes all nine into the bag", count("cobblestone") + count("stone") == 9 and at(1, Y + 2, Z - 3) == 0 and at(-1, Y, Z - 3) == 0, count("cobblestone") + count("stone"))
	var h = c.inv[p.slot]
	ok("and wears it once for each block", h and int(h[2]) == int(Data.item("steel_hammer").durability) - 9, h)
	var had := count("cobblestone") + count("stone")
	await take("excavator_drill")
	p.yaw = 0.35
	p.pitch = 0.0
	await go(0.5, Y + 0.05, Z - 1.4)
	p.yaw = 0.0
	await wait(func(): return p.area.size() == 2, 4)
	click(MOUSE_BUTTON_LEFT, true)
	await wait(func(): return count("cobblestone") + count("stone") >= had + 2, 8)
	click(MOUSE_BUTTON_LEFT, false)
	await rest(0.4)
	ok("the drill digs a passage two high", at(0, Y, Z - 4) == 0 and at(0, Y + 1, Z - 4) == 0 and at(0, Y + 2, Z - 4) > 0, [count("cobblestone") + count("stone") - had, p.area])
	# --- free fall
	await go(0.5, Y + 0.05, Z + 4.5)
	cmd("heal")
	p.pitch = 0.0
	p.yaw = 0.0
	await go(0.5, Y + 150, Z + 4.5)
	await wait(func(): return p.falls, 5)
	var drop := p.seq
	key(KEY_D, true)
	await rest(1.6)
	ok("falling free they spread their arms", p.falls and p.anim() == Avatar.FALL and p.vel.y < -28.0 and p.vel.y > -37.0, p.vel)
	ok("and steer", p.vel.x > 6.0, p.vel)
	key(KEY_D, false)
	await tap(KEY_SPACE)
	ok("Space with nothing on the back is a flip", p.anim() == Avatar.FLIP, p.anim())
	await rest(0.9)
	p.pitch = -1.3
	key(KEY_W, true)
	await wait(func(): return p.vel.y < -46.0, 4)
	ok("looking down they dive", p.dive > 0.7 and p.vel.y < -46.0, [p.dive, p.vel])
	key(KEY_W, false)
	ok("the server believes it", p.seq == drop)
	await go(0.5, Y + 0.05, Z + 4.5) # before the ground comes
	await wait(func(): return p.ground, 5)
	cmd("heal")
	# --- grappling hook
	cmd("gamemode creative")
	cmd("fill 6 %d %d 9 %d %d stone" % [Y, Z + 6, Y + 11, Z + 9])
	await wait(func(): return at(6, Y + 11, Z + 6) == Data.bid("stone"))
	cmd("gamemode survival")
	await take("grappling_hook")
	await go(-6.5, Y + 0.05, Z + 7.5)
	await wait(func(): return p.ground, 4)
	drop = p.seq
	p.yaw = -PI / 2
	p.pitch = atan2(9.9, 12.5) # just under the edge
	await rest(0.4)
	click(MOUSE_BUTTON_RIGHT, true)
	await wait(func(): return p.aloft == "hook", 2)
	click(MOUSE_BUTTON_RIGHT, false)
	ok("the hook holds on", p.aloft == "hook", p.rope)
	await wait(func(): return p.ground and p.pos()[1] > Y + 11.5, 6)
	ok("and pulls them up over the edge", p.ground and p.pos()[1] > Y + 11.5, [p.pos()[1] - Y, p.pos()[0]])
	ok("the server lets it, too", p.seq == drop)
	ok("each throw wears it once", c.inv[p.slot] and int(c.inv[p.slot][2]) == int(Data.item("grappling_hook").durability) - 1, c.inv[p.slot])
	Net.act("hook", [300, Y, Z, 300.0, Y, Z]) # the message of a game that throws further than it may
	await rest(0.6)
	ok("nothing out of reach", int(c.inv[p.slot][2]) == int(Data.item("grappling_hook").durability) - 1, c.inv[p.slot])
	cmd("fill 6 %d %d 9 %d %d air" % [Y, Z + 6, Y + 11, Z + 9])
	await rest(0.4)
	# --- parachute
	await go(0.5, Y + 0.05, Z + 4.5)
	await put_on("parachute", 2)
	p.pitch = 0.0
	await go(0.5, Y + 60, Z + 4.5)
	await wait(func(): return p.vel.y < -12.0, 5)
	await tap(KEY_SPACE)
	await wait(func(): return p.aloft == "chute" and p.vel.y > -5.0, 3)
	ok("the parachute brakes the fall", p.aloft == "chute" and p.vel.y > -5.0, p.vel)
	await wait(func(): return c.inv[38] and c.inv[38][1] == 1, 2)
	ok("and is used up", c.inv[38] and c.inv[38][1] == 1, c.inv[38])
	await wait(func(): return p.ground, 20)
	await rest(0.5)
	ok("it lands without a scratch", hp() >= 20.0 and p.aloft == "", hp())
	# --- glider
	await put_on("glider")
	ok("what was worn before is back in the bag", count("parachute") == 1, count("parachute"))
	p.pitch = -0.1
	p.yaw = PI / 2 # along the west
	await go(0.5, Y + 70, Z + 4.5)
	await wait(func(): return p.vel.y < -6.0, 5)
	await tap(KEY_SPACE)
	var from: Array = p.pos()
	var s: int = p.seq
	await rest(5.0)
	var to: Array = p.pos()
	var far := absf(Space.wrap_dx(p.planet(), to[0] - from[0]))
	ok("the glider carries far", p.aloft == "glider" and far > 40.0 and p.wing.length() > 11.0, "%.0f blocks along, %.0f down, %.1f a second" % [far, from[1] - to[1], p.wing.length()])
	ok("the server lets it", p.seq == s)
	ok("it wears while it flies", c.inv[38] and int(c.inv[38][2]) < 899, c.inv[38])
	await tap(KEY_SPACE)
	await rest(0.2)
	ok("Space folds it", p.aloft == "")
	# --- jetpack
	await go(0.5, Y + 0.05, Z + 4.5)
	await wait(func(): return p.ground, 5)
	cmd("heal")
	await put_on("jetpack")
	p.pitch = 0.0
	var low := p.l.y
	await tap(KEY_SPACE)
	await rest(0.25)
	key(KEY_SPACE, true)
	await rest(0.15)
	ok("the jetpack kicks", p.aloft == "jet" and p.vel.y > 5.0 and p.recoil.length() > 0.0, p.vel)
	await rest(1.9)
	ok("and climbs", p.aloft == "jet" and p.l.y - low > 12.0, "%.1f blocks in 2 seconds" % (p.l.y - low))
	await wait(func(): return p.hot, 3)
	await rest(0.5)
	ok("until it is too hot, then it hovers", p.hot and p.vel.y < 0.0 and p.vel.y > -4.0, [p.heat, p.vel])
	key(KEY_SPACE, false)
	ok("and drinks from its tank", c.inv[38] and int(c.inv[38][2]) < 585, c.inv[38])
	await wait(func(): return p.vel.y < -8.0 and p.l.y - low < 9.0, 9)
	var fast := p.vel.y
	key(KEY_SPACE, true)
	await wait(func(): return p.vel.y > -4.0 or p.ground, 3)
	key(KEY_SPACE, false)
	await wait(func(): return p.ground, 8)
	await rest(0.4)
	ok("a short push before the ground saves the legs", hp() > 16.0 and fast < -12.0, [hp(), fast])
	Net.act("quick", [38])
	# --- the water bucket
	cmd("heal")
	await take("water_bucket")
	await _clutch(0.5, Y + 45, Z + 4.5)
	ok("water poured in the last moment breaks the fall", hp() >= 19.9 and count("water_bucket") == 0 and count("bucket") == 1, [hp(), p.saved, count("bucket")])
	var x := int(Data.sites.earth[0]) + 20
	var z := int(Data.sites.earth[1])
	cmd("gamemode creative")
	await rest(0.3)
	cmd("tp earth %d %d" % [x, z])
	await wait(func(): return absf(p.pos()[2] - z) < 9 and p.world().is_loaded(x, z), 20)
	await go(x + 0.5, 203, z + 0.5)
	cmd("fill %d 200 %d %d 200 %d stone" % [x - 3, z - 5, x + 9, z + 5])
	cmd("fill %d 201 %d %d 205 %d stone" % [x - 3, z - 3, x + 9, z - 3])
	await wait(func(): return at(x, 200, z) == Data.bid("stone") and at(x + 9, 205, z - 3) == Data.bid("stone"))
	p.fly = false
	cmd("gamemode survival")
	await wait(func(): return c.stats.get("mode") == "survival")
	await take("water_bucket")
	await _clutch(x + 0.5, 222.0, z + 0.5)
	await wait(func(): return hp() < 19.0, 2)
	ok("on protected ground there is no water, and it hurts", hp() < 19.0 and count("water_bucket") == 1, hp())
	# --- a hammer on the border of protected ground: the crash site ends 24 blocks from its middle
	await take("steel_hammer")
	var edge := x
	while Places.near_site(p.view.body, edge, z - 3, 24): edge += 1
	await go(edge + 0.5, 201.05, z - 0.5)
	p.yaw = 0.0
	p.pitch = -0.05
	await rest(0.6)
	had = count("cobblestone") + count("stone")
	Net.act("break", [edge, 202, z - 3, 4]) # the message of a game that doesn't care about borders
	await wait(func(): return count("cobblestone") + count("stone") >= had + 6, 6)
	await rest(0.5)
	ok("a big tool stops at protected ground", at(edge - 1, 202, z - 3) == Data.bid("stone") and at(edge, 202, z - 3) == 0 and at(edge + 1, 202, z - 3) == 0, count("cobblestone") + count("stone") - had)

func _clutch(x: float, y: float, z: float) -> void:
	var p: Player = c.player
	p.pitch = -1.55
	await go(x, y, z)
	await wait(func(): return p.vel.y < -10.0, 4)
	await wait(func(): return p.target.has("x") or p.ground, 6)
	click(MOUSE_BUTTON_RIGHT, true)
	await wait(func(): return p.ground, 4)
	click(MOUSE_BUTTON_RIGHT, false)
	await rest(0.7)

## Ben only looks.
func watch() -> void:
	cmd("gamemode creative")
	cmd("tp earth 12 %d" % Z)
	await wait(func(): return absf(c.player.pos()[2] - Z) < 9, 20)
	await go(12.5, Y + 6, Z + 8.5)
	c.player.fly = true
	print("BEN READY")
	var seen := {}
	var view_of := {}
	var ropes := {}
	await wait(func():
		for q in c.ents.people.values(): if q.has("card") and q.card.name == "Ann":
			seen[q.anim] = true
			if q.node.visible and q.node._gear_view and q.node._gear_view.visible: view_of[q.node._gear_view.kind] = true
		if c.part("gear").fx.ropes.size(): ropes["seen"] = true
		return seen.has(Avatar.JET) and view_of.has("jet"), 95)
	ok("others see her fall and fly", [Avatar.FALL, Avatar.FLIP, Avatar.HOOK, Avatar.GLIDE, Avatar.CHUTE, Avatar.JET].all(func(a): return seen.has(a)), seen.keys())
	ok("and the rope of her hook", ropes.size() == 1)
	ok("with an open canopy, a wing and flames", view_of.size() == 3, view_of.keys())
