extends Node
## The game itself: connects to a server, keeps what the server tells us, and runs each frame in order.

var view := View.new()
var player := Player.new()
var flows := FlowView.new()
var ents := Ents.new()
var held_light := HeldLight.new()
var parts: Array = [] ## features in their own files, see part.gd
var ui := Ui.new()
var split: Split ## null without split screen
var controls := Controls.new() ## keyboard, mouse and controller, see controls.gd
var cine := Cine.new()
var sfx := Sfx.new()
var state := "menu" ## menu, connect, choose, intro, play
var menu: Control
var menu_layer := CanvasLayer.new()
var now := 0.0
var hide_ui := false
var launched := false
var me := 0
var my_id := ""
var my_name := ""
var role := "player"
var inv: Array = []
var stats := {}
var disc := {}
var seen := {}
var home := {} ## {b, pos}: where this player wakes up
var nations := {}
var land := Plots.new() ## whose land is where, as far as this player has seen it
var homes := {} ## player id -> the settings of their own plot, for the owners in `land`
var looted := {} ## body -> {column: {spot: opened block}}: loot chests that are open for this player only
var friends: Array = [] ## [id, name, "friend" | "asked" | "wants"]
var mates := {} ## peer -> {b, pos}: friends and nation members online. With "last": there is a bounty on them, and that is where they were last seen, whoever they are
const FRIEND := Color(0.45, 0.95, 0.7)
const HUNTED := Color("#ff5a8a") ## somebody with a bounty on them
var boarded := -99.0
var focus := "earth"
var arrive := {}
var mouse_is_free := true
var address := ""
var own_server := false
var retry := 0
var station: StationClient
var opt := {"guided": false, "view": 12, "scale": 1.0, "fov": 75, "sens": 1.0, "ship_sens": 1.0, "vol": 0.7, "music": 0.8, "others": true, "shadows": true, "vsync": true, "full": true, "cine": true, "bob": true, "fps": false, "coords": false, "flip": false, "invert": 1.0, "name": "", "address": "", "custom_skin": false,
	"quality": "", "level": 2, "simple": false, "clouds": true, "bloom": true, "lowtex": false, "motes": true, "flashes": true,
	"auto": true, "ease": 1.0, "heavy": 9, "machine": "",
	"pad_sens": 1.0, "pad_flip": false, "pad_look": "auto", "rumble": true, "pad_list": true, "padded": false, "lang": ""} ## see Quality and Tuner
var tuner := Tuner.new()
var news := "" ## something to tell the player as soon as there is a place for it

func _ready() -> void:
	get_tree().auto_accept_quit = false
	var f := ConfigFile.new()
	Split.first_options(f)
	if f.has_section("game") or f.load(Split.store("settings.cfg")) == OK:
		for k in f.get_section_keys("game"): opt[k] = f.get_value("game", k)
	Words.use(opt.lang)
	GlobeWorld.set_share(Quality.share()) # before the first world starts its threads
	tuner.setup(self)
	Quality.start(opt, tuner.m)
	if Quality.is_level(preload("res://scripts/main.gd").arg("--quality")):
		Quality.use(opt, preload("res://scripts/main.gd").arg("--quality"))
		opt.auto = false
	news = tuner.begin(opt)
	add_child(tuner)
	if opt.name == "" or Split.number and OS.get_environment("GLOBE_PLAYER_NAME") != "": opt.name = OS.get_environment("GLOBE_PLAYER_NAME")
	add_child(sfx)
	add_child(view)
	view.storms.sfx = sfx
	view.add_child(ents)
	view.add_child(player)
	view.add_child(flows)
	flows.setup(self)
	view.add_child(held_light)
	held_light.setup(self)
	add_child(ui)
	add_child(menu_layer)
	add_child(cine)
	menu_layer.layer = 6
	ents.setup(self)
	player.setup(self)
	ui.setup(self)
	parts = ClientPart.all(self)
	for q in parts: ui.more.merge(q.screens())
	cine.setup(self)
	add_child(controls)
	controls.setup(self)
	if Split.number:
		split = Split.new()
		add_child(split)
		split.setup(self)
	station = StationClient.new()
	add_child(station) # landing pads, hangar and transit gates
	Net.message.connect(_msg)
	Net.states.connect(func(d): view.time = lerpf(view.time, d[0], 0.05) if absf(view.time - d[0]) < 2 else d[0]; ents.states(d))
	Net.blocks.connect(func(b, d): _blocks(b, d))
	Net.kept_land.connect(func(b, x, z, d): view.core(Data.planets[b].id).set_kept(x, z, Land.unpack(d), false))
	Net.column.connect(_column)
	Net.connected.connect(_hello)
	Net.failed.connect(_failed)
	get_window().size_changed.connect(func(): Quality.fit(opt, get_viewport()))
	apply_options()
	launched = OS.get_environment("GLOBE_LAUNCHED") != ""
	var Main := preload("res://scripts/main.gd")
	if launched: join(home_server())
	elif Main.arg("--join") != "":
		if Main.arg("--name") != "": opt.name = Main.arg("--name")
		join(Main.arg("--join"))
	else: main_menu()
	if "--bench" in OS.get_cmdline_user_args(): bench()
	if Main.arg("--vista") != "": add_child(load("res://scripts/client/vista.gd").new())
	if Main.arg("--film") != "": add_child(load("res://scripts/client/film.gd").new())
	if "--join" in OS.get_cmdline_user_args() and preload("res://scripts/main.gd").own_test(OS.get_cmdline_user_args()) != "": add_child(load(preload("res://scripts/main.gd").own_test(OS.get_cmdline_user_args())).new()) # --geartest is geartest.gd

# ------------------------------------------------------------------ settings
func save_options() -> void:
	var f := ConfigFile.new()
	for k in opt: f.set_value("game", k, opt[k])
	f.save(Split.store("settings.cfg"))

## One value changed on the settings page.
func change_option(key: String, x: Variant) -> void:
	var old := Tuner.pick(opt)
	opt[key] = x
	Quality.changed(opt, key)
	if key in Tuner.KEYS: tuner.change(old)
	apply_options()

## Everything back to how it was.
func restore_options(o: Dictionary) -> void:
	tuner.change(Tuner.pick(opt))
	opt.merge(o, true)
	apply_options()

func tell(t: String) -> void:
	if state == "play": ui.say("", t, "#ffcf8a")
	else: news = t

func apply_options() -> void:
	opt.invert = -1.0 if opt.flip else 1.0
	Quality.apply(opt, view)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, opt.vol)))
	Sfx.music_volume(opt.music)
	if DisplayServer.get_name() != "headless" and not "--windowed" in OS.get_cmdline_user_args():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if opt.vsync else DisplayServer.VSYNC_DISABLED)
		var m := DisplayServer.WINDOW_MODE_FULLSCREEN if opt.full else DisplayServer.WINDOW_MODE_WINDOWED
		if not Split.number and (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN) != opt.full: DisplayServer.window_set_mode(m)
	save_options()

func skin_image() -> Image:
	var im := Image.new()
	if FileAccess.file_exists(Creator.file()) and im.load(Creator.file()) == OK and im.get_width() == im.get_height():
		# pictures from the first versions are painted again in the new style, unless they were made by hand
		if im.get_width() == SkinArt.W or (im.get_width() in [64, 128] and opt.custom_skin): return im
	return SkinArt.paint(opt.get("look", Look.DEFAULT))

# ------------------------------------------------------------------ menus
func show_menu(n: Control) -> void:
	if menu: menu.queue_free()
	menu = n
	if n:
		n.theme = Kit.theme()
		menu_layer.add_child(n)
	mouse_free(n != null)

func page() -> Control:
	var r := Control.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	return r

func main_menu(problem := "") -> void:
	state = "menu"
	var r := page()
	var name_box := Kit.field("Your name", opt.name, 300)
	name_box.max_length = 20
	name_box.text_changed.connect(func(t): opt.name = t)
	var addr := Kit.field("Server address", opt.address, 206)
	var v := Kit.col([Kit.outlined(Kit.head("Globe", 66)), Kit.outlined(Kit.label("Two worlds. One new start.", 18, Color(1, 1, 1, 0.75))), Kit.sized(Control.new(), 0, 18)], 10)
	if problem != "":
		var pp := Kit.panel(12, Color(0.25, 0.08, 0.07, 0.9))
		pp.add_child(Kit.label(problem, 15, Kit.TEXT, true))
		pp.custom_minimum_size.x = 340
		v.add_child(pp)
	if launched:
		v.add_child(Kit.sized(Kit.button("Try again", func(): join(address), true), 300, 46))
		v.add_child(Kit.sized(Kit.button("Play on this PC", func(): play_here()), 300, 44))
	else:
		v.add_child(name_box)
		v.add_child(Kit.sized(Kit.button("Play on this PC", func(): if _named(): play_here(), true), 300, 46))
		v.add_child(Kit.row([addr, Kit.sized(Kit.button("Join", func():
			if _named() and addr.text.strip_edges() != "":
				opt.address = addr.text.strip_edges()
				save_options()
				join(opt.address)), 86, 0)]))
	v.add_child(Kit.sized(Kit.button("Settings", func(): menu_settings()), 300, 42))
	v.add_child(Kit.sized(Kit.button("Quit", func(): quit()), 300, 42))
	r.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT, Control.PRESET_MODE_MINSIZE, 90)
	var ver := Kit.label("Prototype " + Data.VERSION, 13, Color(1, 1, 1, 0.45))
	r.add_child(ver)
	ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 18)
	if news != "":
		var np := Kit.panel(14)
		np.add_child(Kit.sized(Kit.label(news, 15, Kit.TEXT, true), 380, 66))
		r.add_child(np)
		np.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		np.grow_vertical = Control.GROW_DIRECTION_BEGIN
		np.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
		news = ""
	show_menu(r)

func _named() -> bool:
	if Game.clean_name(opt.name, 2, 20) != "":
		save_options()
		return true
	main_menu("Choose a name with 2 to 20 letters first.")
	return false

func menu_settings() -> void:
	var r := page()
	var p := Kit.panel(24)
	p.add_child(Kit.col([Kit.row([Kit.head("Settings", 20), Kit.space(), Kit.button("Back", func(): main_menu())]), ui.settings_body()], 12))
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.add_child(p)
	r.add_child(cc)
	r.set_meta("back", func(): main_menu())
	show_menu(r)

## Once, in the story of a new player. Later only clothes change, at a wardrobe: part_wardrobe.gd.
func create_character() -> void:
	var r := Creator.new()
	r.theme = Kit.theme()
	r.setup(self, "Continue")
	show_menu(r)
	r.finished.connect(func():
		menu = null
		mouse_free(false)
		cine.road(choose_world))

func notice(t: String) -> void:
	var r := page()
	var l := Kit.outlined(Kit.label(t, 20))
	r.add_child(l)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	l.offset_left = -400; l.offset_right = 400; l.offset_top = -110; l.offset_bottom = -70
	show_menu(r)

func choose_world() -> void:
	state = "choose"
	var r := page()
	var cards := Kit.row([], 16)
	for id in ["earth", "oruna"]:
		var p := Space.planet(id)
		var v := Kit.col([Kit.head(p.name, 24, Color(p.sky.day).lightened(0.25)), Kit.label(p.tagline, 15, Kit.TEXT)], 6)
		for s in p.strengths: v.add_child(Kit.label("+  " + s, 14, Kit.ACCENT, true))
		for s in p.challenges: v.add_child(Kit.label("-  " + s, 14, Kit.WARM, true))
		v.add_child(Kit.space())
		v.add_child(Kit.sized(Kit.button("Send my pod to " + p.name, func(): Net.act("start", [id]); notice("Setting course..."), true), 0, 46))
		var b := Kit.panel(20)
		b.custom_minimum_size = Vector2(360, 300)
		b.add_child(v)
		b.mouse_entered.connect(func(): focus = id)
		for ch in v.get_children(): if ch is Label: ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cards.add_child(b)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	var all := Kit.col([Kit.outlined(Kit.head("Where will you land?", 28)), Kit.outlined(Kit.label("You can fly to the other one later.", 16, Color(1, 1, 1, 0.8))), Kit.space(), cards], 8)
	for i in 2: all.get_child(i).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var m := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + k, 28)
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_child(all)
	r.add_child(m)
	show_menu(r)

func mouse_free(v: bool) -> void:
	mouse_is_free = v
	Controls.mouse_free(v)

# ------------------------------------------------------------------ connecting
func join(a: String) -> void:
	address = a
	state = "connect"
	notice("Connecting...")
	var h := a
	var port: int = Net.PORT
	if a.count(":") == 1:
		h = a.get_slice(":", 0)
		port = int(a.get_slice(":", 1))
	var cert := OS.get_environment("GLOBE_SERVER_CERT") if a == home_server() and not own_server else ""
	if play_token() != "" and cert == "":
		retry = 0
		_failed("Close Globe and start the launcher again. It needs an update before you can join.")
		return
	if Net.join(h, port, cert) != OK: _failed("Could not find the server %s." % a)

func play_here() -> void:
	own_server = true
	retry = 40
	var args := PackedStringArray(["--headless"])
	if OS.has_feature("editor") or not OS.has_feature("template"): args.append_array(["--path", ProjectSettings.globalize_path("res://")])
	args.append_array(["--", "--server", "--until-empty", "--share", str(Quality.share()), "--data", OS.get_user_data_dir().path_join("my_world")])
	for k in ["GLOBE_BACKEND_URL", "GLOBE_SERVER_KEY"]: OS.unset_environment(k)
	OS.create_process(OS.get_executable_path(), args)
	notice("Starting your world...")
	state = "connect"
	await get_tree().create_timer(1.2).timeout
	join("127.0.0.1")

## The server the launcher signed in for.
func home_server() -> String: return OS.get_environment("GLOBE_SERVER") if OS.get_environment("GLOBE_SERVER") else "127.0.0.1"

## The sign-in pass goes to that server and nowhere else: any other server could use it to pose as this player.
func play_token() -> String: return OS.get_environment("GLOBE_PLAY_TOKEN") if launched and not own_server and address == home_server() else ""

func _hello() -> void:
	retry = 0
	notice("Entering the world...")
	Net.act("hello", [{"protocol": Data.PROTOCOL, "hash": Data.content_hash, "name": opt.name if opt.name else "Player", "token": play_token(), "skin": skin_image().save_png_to_buffer()}])

func _failed(why: String) -> void:
	if state == "connect" and retry > 0:
		retry -= 1
		await get_tree().create_timer(0.7).timeout
		if state == "connect": join(address)
		return
	_reset()
	main_menu(why)

func _reset() -> void:
	Net.leave()
	own_server = false
	if ui.name_ != "": ui.close(false)
	ents.clear()
	player.leave()
	player.hand.visible = false
	player.crack.visible = false
	player.target = {}
	cine.reset()
	_forget_land()
	view.active = ""
	inv = []
	stats = {}
	friends = []
	ui._owns = -1
	mates = {}
	looted = {}
	home = {}
	for q in parts: q.reset()

func quit_to_menu() -> void:
	_reset()
	if launched: quit()
	else: main_menu()

func quit() -> void:
	tuner.fine(opt, tuner.well > 20.0)
	save_options()
	if split: split.leave()
	Net.leave()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: quit()
	elif what == NOTIFICATION_EXIT_TREE:
		for s in [Beast, ToolArt, Avatar]: s.clear()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT and state == "play" and ui.name_ == "" and not mouse_is_free and (Controls.alone or split.uses == Split.KEYS) and not "--windowed" in OS.get_cmdline_user_args(): ui.open("pause")

# ------------------------------------------------------------------ server messages
func _blocks(b: int, d: PackedInt32Array) -> void:
	var w := view.core(Data.planets[b].id)
	for i in range(0, d.size(), 4):
		var was := w.get_block(d[i], d[i + 1], d[i + 2])
		w.remote_block(d[i], d[i + 1], d[i + 2], d[i + 3])
		if was != d[i + 3] and b == view.body: ents.nature.broke(d[i], d[i + 1], d[i + 2], was if i < 24 and d[i + 3] == 0 else 0)
		if was > 0 and b == view.body and i < 24 and not Data.blocks[d[i + 3]].solid and Data.blocks[was].solid: # somebody else broke it
			var at := view.loc([d[i] + 0.5, d[i + 1] + 0.5, d[i + 2] + 0.5])
			if at.distance_squared_to(view.cam.position) < 900.0: ents.burst(at, Data.color_of(was), 5)
		if Data.blocks[d[i + 3]].get("use") == "loot" and looted.has(b): _loot_look(w, looted[b].get(Vector2i(d[i] >> 5, d[i + 2] >> 5), {}))

func _column(b: int, x: int, z: int, d: PackedInt32Array) -> void:
	var w := view.core(Data.planets[b].id)
	w.set_edits(x, z, d)
	if looted.has(b): _loot_look(w, looted[b].get(Vector2i(x, z), {}))

## Shows chests this player opened as open. An admin may have changed the spot since: that counts more.
func _loot_look(w: GlobeWorld, spots: Dictionary) -> void:
	for at in spots.keys():
		var now_ := Places.placed(w, at.x, at.y, at.z)
		if now_ >= 0 and Data.blocks[now_].get("use") != "loot": continue
		w.remote_block(at.x, at.y, at.z, spots[at])

func _looted(b: int, d: PackedInt32Array, just_now: bool) -> void:
	if just_now and b == view.body: # the lid opens before it stays open
		for q in parts: if q.has_method("lid"): q.lid(Vector3i(d[0], d[1], d[2]), true, d[3])
	if not looted.has(b): looted[b] = {}
	for i in range(0, d.size(), 4):
		var k := Vector2i(d[i] >> 5, d[i + 2] >> 5)
		if not looted[b].has(k): looted[b][k] = {}
		looted[b][k][Vector3i(d[i], d[i + 1], d[i + 2])] = d[i + 3]
		_loot_look(view.core(Data.planets[b].id), looted[b][k])
	if just_now:
		ents.burst(view.loc([d[0] + 0.5, d[1] + 0.9, d[2] + 0.5]), Color(1.0, 0.77, 0.42), 14)
		sfx.play("chime", -10, 1.25)
		sfx.play("wood", -4, 0.6)

func _forget_land() -> void:
	for id in view.cores: view.cores[id].clear_render()
	view.cores.clear()

func _into_room(d: Dictionary, yaw: float) -> void: ## of a ship, on foot or into a seat
	player.walk_in(Vector3(d.deck[0], d.deck[1], d.deck[2]), yaw)
	if int(d.get("seat", -1)) >= 0: player.take_seat(int(d.seat))

func _msg(k: String, d: Variant) -> void:
	match k:
		"lights": view.more_lights(d)
		"welcome":
			if Data.leave_out(d.off): _forget_land()
			Race.leave_out(d.courses_off)
			me = d.you; my_id = d.id; my_name = d.name; role = d.role
			view.time = d.time
			view.forced = d.get("sky", "")
			disc = d.disc; seen = d.seen; nations = d.nations; land.news(-1, d.land); homes = d.land.homes
			player.seq = d.seq
			player.can_fly = d.mode == "creative"
			player.avatar.set_skin(d.skin)
			for id in d.ships: ents.ship(d.ships[id])
			if d.started:
				player.place_at(d.b, d.pos)
				player.yaw = d.yaw
				var b: Dictionary = d.get("back", {}) # they left in a craft
				if b.has("id"):
					boarded = now
					player.board(b.id, b.pilot, b.air)
					if b.has("deck"): _into_room(b, d.yaw)
				elif b.has("why"): ui.tip(b.why)
				show_menu(null)
				state = "play"
			else: # a new player: the film, then who they are, then the road ahead and the choice of a world
				state = "story"
				show_menu(null)
				cine.story(create_character)
		"arrive":
			arrive = d
			player.seq = d.seq
			player.place_at(d.b, d.pos)
			show_menu(null)
			state = "intro"
			cine.intro(Data.planets[d.b].id, d)
		"tp":
			player.seq = d.seq
			if player.veh != "": player.leave()
			player.place_at(d.b, d.pos)
		"who": ents.who(d)
		"skin": ents.skin(d)
		"gone": ents.gone(d)
		"chat":
			ui.say(d[0], d[1], d[2])
			if d[0] == "" and ui.name_ == "console": ui.console_line("   " + str(d[1]).replace("\n", "\n   "))
		"inv":
			inv = d
			ui.inv_changed()
		"stats":
			var m0: String = stats.get("mode", "")
			stats = d
			if m0 != d.mode:
				player.can_fly = d.mode == "creative"
				if not player.can_fly: player.fly = false
			if ui.name_ in ["bag", "exchange", "nation"]: ui.inv_changed()
		"got":
			ui.toast(d[0], d[1])
			sfx.play("pop", -9)
		"crafted": ui.toast(d[0], d[1], true)
		"broke":
			ui.tip("%s broke" % Data.item_name(d))
			sfx.play("wood", 0, 0.7)
		"ate": sfx.play("gulp", -4)
		"hurt":
			ui.flash.color.a = 0.32
			player.shake = maxf(player.shake, 0.12)
			sfx.play("hurt")
		"died": ui.tip({"fall": "You fell too far.", "air": "You ran out of air. A helmet and a tank help.", "animal": "You lost that fight. Your things are still with you.", "lightning": "Lightning found you. Stormglass nearby would have taken it."}.get(d, "You woke up at your spawn point."))
		"box": ui.open_box(d[0], d[1], d.size() > 2)
		"looted": _looted(d[0], d[1], d.size() > 2)
		"loot_reset":
			for b in looted: # the closed look comes back
				for col in looted[b]: for at in looted[b][col]: view.core(Data.planets[b].id).remote_block(at.x, at.y, at.z, Data.bid(Data.blocks[looted[b][col][at]].id.trim_suffix("_open")))
			looted.clear()
		"exchange": ui.open_exchange(d)
		"tut": ui.set_tut(d)
		"tut_done":
			ui.set_tut(null)
			cine.titles.append({"title": "The worlds are yours", "text": "Tutorial complete. Explore, trade, build, or found a nation."})
		"disc":
			if not disc.has(d[0]): disc[d[0]] = {}
			for q in d[1]: disc[d[0]][q] = 1
		"home": home = d
		"discover":
			seen[d.key] = 1
			var early: bool = ui.tut != null and ui.tut.n < 2
			cine.discover(d, opt.cine and not early and player.veh == "")
		"ship": ents.ship(d)
		"ferry": ents.ferry(d)
		"ship_gone": ents.ship_gone(d)
		"aboard":
			boarded = now
			player.board(d.id, d.pilot, d.get("air", false))
			if d.has("deck"): _into_room(d, d.yaw)
			elif d.has("sit"): player.sit_down()
		"nation":
			if d[1] == null: nations.erase(d[0])
			else: nations[d[0]] = d[1]
			if ui.name_ == "nation": ui.inv_changed()
		"land":
			if d[0] < 0: homes = d[1].homes
			else: homes.merge(d[2], true)
			land.news(d[0], d[1])
			if ui.name_ == "nation": ui.inv_changed()
		"land_odd":
			land.set_shared(d[0], d[1], d[2])
			homes.merge(d[3], true)
		"plot":
			if d[1] == null: homes.erase(d[0])
			else: homes[d[0]] = d[1]
			if ui.name_ == "nation": ui.inv_changed()
		"friends":
			friends = d
			if ui.name_ == "players": ui.inv_changed()
		"mates":
			mates = {}
			for e in d: mates[e[0]] = {"b": e[1], "pos": [e[2], e[3], e[4]]}.merged({"last": true} if e.size() > 5 else {})
		"tip": ui.tip(d)
		"fly":
			player.can_fly = d
			player.fly = d
		"role": role = d
		"rate": player.news = 0.99 / d
		"time": view.time = d
		"sky": view.forced = d
		"log": ui.console_line(d)
		"poof":
			ents.fall(view.loc(d))
			ents.pops.poof(view.loc(d) + Vector3(0, 0.5, 0))
			sfx.play("pop", 0, 0.6)
		"kick":
			_reset()
			main_menu(d)
		_: for q in parts: if q.msg(k, d): return

## Runs the speed test in place of the menu, then shows or saves the result. Leaves the world first.
func bench() -> void:
	_reset()
	show_menu(null)
	mouse_free(true)
	state = "bench"
	var b := Bench.new().setup(self)
	add_child(b)
	var r: Dictionary = await b.done
	b.queue_free()
	var file := preload("res://scripts/main.gd").arg("--bench-out")
	if file != "":
		FileAccess.open(file, FileAccess.WRITE).store_string(JSON.stringify(r, "\t"))
		get_tree().quit()
		return
	_reset()
	state = "menu"
	DisplayServer.clipboard_set(Bench.text(r))
	var again := func(): bench()
	var better := Bench.advice(r)
	var use := func():
		opt.quality = better
		Quality.changed(opt, "quality")
		apply_options()
		main_menu()
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 26)
	g.add_theme_constant_override("v_separation", 6)
	for t in ["", "Frames per second", "In the slowest moments", "Graphics chip", "Processor"]: g.add_child(Kit.label(t, 13, Kit.DIM))
	for x in r.runs:
		g.add_child(Kit.label(x.name, 15))
		for t in ["%d" % roundi(x.fps), "%d" % roundi(x.low_fps), "%.1f ms" % x.gpu_ms, "%.1f ms" % (x.cpu_ms + x.script_ms)]: g.add_child(Kit.label(t, 15, Kit.ACCENT if x.fps >= 50 else Kit.WARM))
	var foot := Kit.row([Kit.button("Test again", again), Kit.space()], 8)
	if better != "": foot.add_child(Kit.button("Use " + better.capitalize(), use, true))
	foot.add_child(Kit.button("Back", func(): main_menu()))
	var p := Kit.panel(24)
	p.add_child(Kit.col([Kit.head("Speed test", 20), Kit.label("%s, %d%% sharpness, %d blocks view distance, %d MB of memory at most" % [String(r.quality).capitalize(), roundi(r.scale * 100), r.view, r.peak_mb], 14, Kit.DIM), g,
		Kit.label(Bench.verdict(r), 15), Kit.label("The full result is on your clipboard, ready to paste.", 13, Kit.DIM), foot], 14))
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.add_child(p)
	var pg := page()
	pg.add_child(cc)
	pg.set_meta("back", func(): main_menu())
	show_menu(pg)

func intro_done() -> void:
	state = "play"
	player.pitch = 0
	mouse_free(false)

# ------------------------------------------------------------------ facts for the screens
func creative() -> bool: return stats.get("mode", "") == "creative"
## A feature by its name, such as part("trade"). null when it isn't there.
func part(id: String) -> ClientPart:
	for q in parts: if q.name == "part_" + id: return q
	return null
func playing() -> bool: return state == "play" and ui.name_ == "" and menu == null and not mouse_is_free
func playing_hud() -> bool: return state == "play" and menu == null and not cine.holds_player()
func my_nation() -> Dictionary:
	for n in nations.values(): if n.members.has(my_id): return n
	return {}
func land_color(o: String) -> Color:
	if o.begins_with("n:"): return Color(holder(o).get("color", "#8fa3c8")).lightened(0.15)
	return Kit.GOOD if o.substr(2) == my_id else Kit.WARM
## The nation or the plot settings behind an owner of land ("n:<id>" or "p:<id>").
func holder(o: String) -> Dictionary: return nations.get(o.substr(2), {}) if o.begins_with("n:") else homes.get(o.substr(2), {})
func land_name(p: Array) -> String:
	if view.body < 0: return ""
	var pl: Dictionary = Data.planets[view.body]
	if pl.kind == "station": return Guide.district(p)
	if pl.kind == "belt": return pl.rarity
	var o := land.owner(view.body, int(floor(p[0])), int(floor(p[2])))
	if o != "": return Access.label(o, holder(o))
	return Places.at(view.body, int(floor(p[0])), int(floor(p[2]))).get("name", "")

## Says why this block can't be broken here, before the hand even starts.
func guarded(t: Dictionary) -> String:
	var game: GameView = part("games").view
	var no: Variant = game.guard(t) if game else null
	if no != null: return no
	if role == "admin" and creative(): return ""
	if parts.any(func(q): return q.allow(t)): return ""
	if Data.blocks[t.id].get("use") == "loot": return "Loot chests can't be broken. Open them with [key:RMB]."
	if view.body < 0: return ""
	if Places.near_site(view.body, t.x, t.z, 24):
		if ui.tut == null: return "Crash sites are protected. Dig and build at least 24 blocks away."
		if Places.near_site(view.body, t.x, t.z, 5) and Data.fills(t.id) and Data.blocks[t.id].get("tool") != "axe": return "The ground under your pod has to stay. Dig a few steps further."
	var p := Places.at(view.body, t.x, t.z)
	if p.is_empty() or land.owner(view.body, int(t.x), int(t.z)) != "" or Places.may_take(view.here(), t.x, t.y, t.z): return ""
	return Places.KEEP % p.name

func markers() -> Array:
	if part("games").view: return part("games").marks() # nothing else is worth finding now
	var out := []
	var v := view
	var goal: bool = ui.tut != null and ui.tut.type == "talk"
	var far: bool = v.body < 0 or (player.veh != "" and player.l.y > 400)
	var ahead: Vector3 = v.to_local.basis.inverse() * -v.cam.global_basis.z
	for p in Data.planets:
		if p.index == v.body: continue
		var main: bool = goal and p.id == "meridian"
		if not far and not main: continue
		var o: Array = Space.POS[p.id]
		var rel := Space.diff(o, v.eye_space)
		var d := rel.length()
		if p.kind == "belt" and d > 260000.0 and rel.normalized().dot(ahead) < 0.995: continue # far belts only where one looks
		out.append({"name": p.name, "at": v.cam.position + v.to_local.basis * rel / d * 1000.0, "dist": maxf(0, d - Space.size(p)), "main": main, "color": Kit.WARM if main else Color.WHITE, "sign": Badge.of_world(p), "wide": minf(0.99, Space.size(p) / d)})
	if v.body >= 0 and player.veh == "":
		for s in ents.ships.values():
			if s.owner == my_id and s.b == v.body:
				var at := v.loc(s.pos) + Vector3(0, 3, 0)
				var d := at.distance_to(player.l)
				if d > 25 and d < 6000: out.append({"name": Data.item(s.item).name, "at": at, "dist": d, "color": Kit.ACCENT, "sign": Badge.of_ride(s.item)})
	out.append_array(_mate_marks())
	for q in parts: out.append_array(q.marks())
	return out

## May one know where this player is? Only friends and people of one's own nation, and nobody while there is a bounty on them.
func known(card: Dictionary) -> bool: return is_mate(card) and not mates.get(card.get("peer", 0), {}).has("last")
func is_mate(card: Dictionary) -> bool:
	return my_nation().get("members", {}).has(card.get("id", "")) or friends.any(func(f): return f[0] == card.get("id", "") and f[2] == "friend")
## Where a mate is: exactly while they are close enough to be drawn, otherwise from the message once a second.
func mate_pos(peer: int) -> Array:
	var m: Dictionary = mates[peer]
	var q: Dictionary = ents.people.get(peer, {})
	return q.pos if not m.has("last") and q.get("b", -9) == m.b and now - q.get("seen", -9.0) < 1.5 else m.pos

## Friends and nation members, wherever they are: on this world, on another one or in space. Of those with a bounty, the
## place where they were last seen. Strangers with a bounty are only on the map and in the list of players.
const FAR_SIGNS := 8 ## how many of those who are somewhere else get a sign, the closest first
func _mate_marks() -> Array:
	var out := []
	var away := []
	for peer in mates:
		var m: Dictionary = mates[peer]
		var q: Dictionary = ents.people.get(peer, {})
		if not q.has("card"): continue
		var same: bool = m.b == view.body
		var last: bool = m.has("last")
		if last and (not is_mate(q.card) or part("bounty").me.get("name", "") == q.card.name): continue # who hunts or guards has a mark already
		var at: Vector3 = view.appear(m.b, mate_pos(peer)).origin + (Vector3(0, 2.6, 0) if same else Vector3.ZERO)
		var d := at.distance_to(player.l)
		if same and d <= 40: continue
		var name_: String = q.card.name + (", last seen" if last else "")
		(out if same else away).append({"name": name_ if same else "%s  (%s)" % [name_, _mate_place(m.b, at)],
			"at": view.cam.position + (at - view.cam.position).limit_length(1500), "dist": d, "color": HUNTED if last else FRIEND, "mate": true, "sign": "skull" if last else "friend"})
	away.sort_custom(func(a, b): return a.dist < b.dist)
	return out + away.slice(0, FAR_SIGNS)
## The word behind the name of somebody who is somewhere else. A sign shines through a world, so it says when they are behind it.
func _mate_place(b: int, at: Vector3) -> String:
	if view.body >= 0 and _hidden_by(view.body, at): return ("in space" if b < 0 else Data.planets[b].name) + ", below the horizon"
	if b < 0: return "in space"
	return ("other side of " if _hidden_by(b, at) else "") + Data.planets[b].name
## Whether a round world lies between the eye and a place.
func _hidden_by(b: int, at: Vector3) -> bool:
	var p: Dictionary = Data.planets[b]
	if Space.flat(p): return false
	var mid: Vector3 = view.cam.position + view.to_local.basis * Space.diff(Space.POS[p.id], view.eye_space)
	var way := at - view.cam.position
	var near := view.cam.position + way * clampf((mid - view.cam.position).dot(way) / maxf(1.0, way.length_squared()), 0.0, 1.0)
	return near.distance_to(mid) < float(p.radius) * 0.995 # hills and the ground one stands on don't count
## In words, for lists: "in space near Luna, 120 km away".
func mate_where(m: Dictionary) -> String:
	var far := Ui.dist_text(view.appear(m.b, m.pos).origin.distance_to(player.l)) + " away"
	return ("last seen: " if m.has("last") else "") + "%s, %s" % ["in space near " + Space.nearest(m.pos).name if m.b < 0 else Data.planets[m.b].name, far]

# ------------------------------------------------------------------ frame
var tidy_at := 0.0
func _process(dt: float) -> void:
	var began := Meter.now()
	now += dt
	if now > tidy_at and state == "play": # what loading needed goes back to the computer
		tidy_at = now + 45.0
		GlobeWorld.tidy_memory()
	match state:
		"menu", "connect", "choose": _backdrop(dt)
		"play":
			if player.pos_ok:
				player.step(dt)
				cine.camera()
				var game: GameView = part("games").view
				if game: game.camera(dt)
				Meter.add("player", began)
				var t := Meter.now()
				view.render(dt, view.cam.position)
				Meter.add("land", t)
				t = Meter.now()
				ents.step(dt)
				Meter.add("people, animals, ships", t)
				flows.step(dt)
				for q: ClientPart in parts:
					t = Meter.now()
					q.step(dt)
					Meter.add(q.tag, t)
				ents.flyby.step(dt)
				if news != "" and not cine.holds_player():
					tell(news)
					news = ""
	held_light.step()
	cine.step(dt)
	var u := Meter.now()
	ui.step(dt)
	Meter.add("screens", u)
	tuner.step(dt)
	player.fx.sound(dt, state == "play")
	Meter.add(Meter.WHOLE, began)
	if Meter.turn() and Meter.print_it: print(Meter.line())

var orbit := 0.0
var look_id := "earth"
var glide := 1.0
func _backdrop(dt: float) -> void:
	orbit += dt * 0.012
	var id := focus if state == "choose" else "earth"
	if id != look_id:
		look_id = id
		glide = 0.0
	glide = minf(1.0, glide + dt * 0.8)
	var p := Space.planet(look_id)
	var side := Space.SUN.cross(Vector3.UP).normalized()
	var dir := (Space.SUN + Vector3.UP * 0.35 + side * (0.8 + sin(orbit) * 0.3)).normalized()
	var r: float = p.radius * ((4.4 if state == "choose" else 2.9) + (1.0 - glide) * (1.0 - glide) * 0.8)
	var o: Array = Space.POS[look_id]
	view.set_frame(-1, [o[0] + dir.x * r, o[1] + dir.y * r, o[2] + dir.z * r])
	var b := Basis.looking_at(-dir, Vector3.UP)
	b = b * (Basis(Vector3.RIGHT, -0.2) if state == "choose" else Basis(Vector3.UP, 0.24))
	view.cam.transform = Transform3D(b, Vector3.ZERO)
	view.cam.fov = 55
	view.underwater = false
	view.render(dt, Vector3.ZERO)

# ------------------------------------------------------------------ keys
func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		if playing() and not cine.holds_player(): player.mouse(e.relative)
		return
	if e is InputEventMouseButton and e.pressed:
		if cine.mode != "" and cine.holds_player(): cine.input()
		elif state == "play" and ui.name_ == "" and menu == null:
			if mouse_is_free: mouse_free(false)
			elif player.afoot() and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: pick(posmod(player.slot + (1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 9))
			elif e.button_index == MOUSE_BUTTON_LEFT: player.use_wait = maxf(player.use_wait, 0)
			if e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]: player.tapped |= int(e.button_index)
		return
	if not e is InputEventKey: return
	var k: Key = e.physical_keycode if e.physical_keycode else e.keycode
	if not e.pressed:
		return
	if e.echo: return
	if cine.mode != "" and cine.holds_player():
		if state == "intro":
			if k in [KEY_SPACE, KEY_ESCAPE, KEY_ENTER]: cine.input()
			return
		cine.input()
	if k == KEY_F11:
		opt.full = not opt.full
		apply_options()
	if k == KEY_F2: _picture()
	if state == "play" and menu != null and k == KEY_ESCAPE: # screens close themselves; this is for one that forgot to, so nobody is ever stuck in it
		show_menu(null)
		get_viewport().set_input_as_handled()
		return
	if state != "play" or menu != null: return
	var typing: bool = get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit
	if ui.name_ != "":
		if k == KEY_ESCAPE or (not typing and ((k == KEY_E and ui.name_ in ["bag", "exchange"]) or (k == KEY_M and ui.name_ == "map") or (k == KEY_N and ui.name_ == "nation") or (k == KEY_TAB and ui.name_ == "players") or (k != KEY_NONE and k == int(ui.more.get(ui.name_, {}).get("key", 0))))) or (k in [KEY_QUOTELEFT, KEY_F10] and ui.name_ == "console"):
			ui.close()
			get_viewport().set_input_as_handled()
		return
	for q in parts: if q.key(k): return
	for n in ui.more:
		if int(ui.more[n].get("key", 0)) == k and k != KEY_NONE:
			ui.open(n)
			get_viewport().set_input_as_handled()
			return
	match k:
		KEY_ESCAPE: ui.open("pause")
		KEY_E: if player.afoot(): ui.open("bag")
		KEY_M: ui.open("map")
		KEY_N: ui.open("nation")
		KEY_T, KEY_ENTER, KEY_SLASH:
			ui.open("chat")
			if k == KEY_SLASH: get_viewport().gui_get_focus_owner().set_deferred("text", "/"); get_viewport().gui_get_focus_owner().set_deferred("caret_column", 1)
			get_viewport().set_input_as_handled()
		KEY_QUOTELEFT, KEY_F10:
			if role == "admin":
				ui.open("console")
				get_viewport().set_input_as_handled()
		KEY_TAB: ui.open("players")
		KEY_F1: hide_ui = not hide_ui
		_:
			if k >= KEY_1 and k <= KEY_9 and player.afoot(): pick(k - KEY_1)
			else: player.key(k)

func pick(i: int) -> void:
	player.slot = i
	player.dig = 0
	ui.hold_name = 1.6
	Net.act("slot", [i])

func _picture() -> void:
	var dir := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES).path_join("Globe")
	DirAccess.make_dir_recursive_absolute(dir)
	await RenderingServer.frame_post_draw
	var path := dir.path_join("globe_%s.png" % Time.get_datetime_string_from_system().replace(":", "-"))
	if get_viewport().get_texture().get_image().save_png(path) == OK: ui.tip("Picture saved in " + dir)
