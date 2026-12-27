class_name Split
extends CanvasLayer
## Split screen: the launcher starts Globe twice, each with `-- --split 1` or `--split 2` (the left and the right half),
## its own account, and `--split-link <port>,<port>` so the two can talk. Here the window becomes one half of the
## screen, and each player says which controller is theirs by pressing A on it, player 1 first. From then on a half
## hears nothing but its own controller, wherever the keyboard is typing. One of the two may use keyboard and mouse.
##
## Both games see every controller, but may number them differently, and two of the same kind look alike. So when one
## half takes a controller, it tells the other when A was pressed, and the other finds the one that was pressed at that
## moment on its side. Messages stay on this computer (127.0.0.1).

enum {NONE, PAD, KEYS} ## what this player plays with
const SAME := 450.0 ## milliseconds: presses this close together are the same press
const BEAT := 0.2 ## seconds between messages
const GONE := 12.0 ## seconds without a message: the other game has crashed (one that closes says so). Loading can take some seconds

static var number := clampi(int(preload("res://scripts/main.gd").arg("--split", "0")), 0, 2) ## 1 left, 2 right, 0 without split screen

var c ## the client
var uses := NONE
var theirs := -1 ## the other player's controller, as this game numbers it
var other := {} ## the last message of the other half
var heard := -1.0 ## when it came
var single := false ## the other one has left, this half has the whole screen
var pressed := {} ## device -> when its A went down, in milliseconds of the computer's clock
var claimed := {} ## how the own controller was taken: {"at", "guid"}
var clash := -1.0 ## a press of the other half that was really on this half's controller
var link := PacketPeerUDP.new()
var beat := 0.0
var started := 0.0
var front := false
var left := false ## this half has said goodbye
var page: Control
var says: Label
var hint: Label
var buttons: Control

## Where this game keeps its settings: each half has its own.
static func store(file: String) -> String:
	if number == 0: return "user://" + file
	var dir := "user://split_%d" % number
	if not DirAccess.dir_exists_absolute(dir): DirAccess.make_dir_recursive_absolute(dir)
	return dir.path_join(file)

## The first time, the left half starts with the player's own settings, but judges the graphics anew: they are for two games.
static func first_options(f: ConfigFile) -> void:
	if number != 1 or FileAccess.file_exists(store("settings.cfg")): return
	f.load("user://settings.cfg")
	for k in Tuner.KEYS: if f.has_section_key("game", k): f.erase_section_key("game", k)

func setup(client) -> void:
	c = client
	layer = 100
	Controls.alone = false
	Controls.gate = _pad_event
	Controls.waiting = true
	Input.ignore_joypad_on_unfocused_application = false
	var ports := Array(preload("res://scripts/main.gd").arg("--split-link", "24581,24582").split(",")).map(func(p): return int(p))
	if ports.size() == 2 and link.bind(ports[number - 1], "127.0.0.1") == OK: link.set_dest_address("127.0.0.1", ports[2 - number])
	else: push_warning("split screen: no link to the other half")
	Input.joy_connection_changed.connect(_plugged)
	_page()
	_window()
	started = _now()

static func _now() -> float: return Time.get_unix_time_from_system()

# ------------------------------------------------------------------ the window
func _window() -> void:
	if DisplayServer.get_name() == "headless": return
	var w := get_window()
	var s := w.current_screen
	var all := Rect2i(DisplayServer.screen_get_position(s), DisplayServer.screen_get_size(s))
	w.mode = Window.MODE_WINDOWED
	w.borderless = true
	var r := all if single else half(all, number)
	w.size = r.size
	w.position = r.position

## The part of a screen for one player: side by side, or above each other on a screen that stands upright.
static func half(all: Rect2i, n: int) -> Rect2i:
	var a := 0 if all.size.x >= all.size.y else 1
	var r := all
	r.size[a] = all.size[a] / 2
	if n == 2:
		r.position[a] += r.size[a]
		r.size[a] = all.size[a] - r.size[a]
	return r

## In front of the taskbar while somebody plays, and out of the way when they do something else on the computer.
func _front() -> void:
	if DisplayServer.get_name() == "headless": return
	var v: bool = DisplayServer.window_is_focused() or other.get("focus", false) and not lost()
	if v != front:
		front = v
		get_window().always_on_top = v
	# next to somebody with keyboard and mouse, a half with a controller never takes them away
	var shy: bool = uses == PAD and other.get("uses", NONE) == KEYS and not lost()
	if get_window().unfocusable != shy:
		get_window().unfocusable = shy
		get_window().mouse_passthrough = shy

# ------------------------------------------------------------------ whose controller
func lost() -> bool: return heard < 0.0 and _now() - started > 25.0 or heard >= 0.0 and _now() - heard > GONE

## It's this half's turn to ask: the left one first.
func asking() -> bool: return uses == NONE and (number == 1 and heard >= 0.0 or lost() or other.get("uses", NONE) != NONE)

## Every event of every controller comes here first. True: it isn't for the game.
func _pad_event(e: InputEvent) -> bool:
	var down: bool = e is InputEventJoypadButton and e.button_index == JOY_BUTTON_A and e.pressed
	if down: pressed[e.device] = _now() * 1000.0
	if uses != NONE: return uses == KEYS or e.device != Controls.only
	if down and asking() and e.device != theirs: take(e.device)
	return true

func take(d: int) -> void:
	uses = PAD
	claimed = {"at": pressed.get(d, _now() * 1000.0), "guid": Input.get_joy_guid(d)}
	Controls.only = d
	Controls.me.let_go()
	Controls.me.hold(d)
	_ready_to_play(true)
	Controls.rumble(0.7, 0.25)
	c.sfx.play("pop", -6)
	_tell()

func _keys() -> void:
	uses = KEYS
	claimed = {}
	Controls.only = -1
	Controls.me._use(false)
	_ready_to_play(true)
	c.sfx.play("pop", -6)
	_tell()

func drop() -> void:
	uses = NONE
	claimed = {}
	Controls.me.let_go()
	Controls.only = -1
	_ready_to_play(false)
	_tell()

func _ready_to_play(v: bool) -> void:
	Controls.waiting = not v
	Controls.mouse_free(c.mouse_is_free)

## Which of this game's controllers the other half took: the one of that kind that was pressed closest to that moment.
static func match_press(presses: Dictionary, guids: Dictionary, at: float, guid: String) -> int:
	var best := -1
	var far := SAME
	for d in presses:
		if guid != "" and guids.get(d, "") != "" and guids[d] != guid: continue
		var off := absf(presses[d] - at)
		if off < far:
			far = off
			best = d
	return best

func _plugged(d: int, there: bool) -> void:
	if there: return
	pressed.erase(d)
	if d == theirs: theirs = -1
	if uses == PAD and d == Controls.only: drop()

func _input(e: InputEvent) -> void:
	if e.has_meta("pad") or e.device == Controls.FAKE or e is InputEventJoypadButton or e is InputEventJoypadMotion: return
	if uses == NONE:
		if asking() and other.get("uses", NONE) != KEYS and (e is InputEventKey or e is InputEventMouseButton) and e.pressed and not (e is InputEventKey and e.keycode in [KEY_ALT, KEY_META, KEY_TAB]): _keys()
		get_viewport().set_input_as_handled()
	elif uses == PAD and e is InputEventMouse: get_viewport().set_input_as_handled() # the mouse belongs to nobody here

# ------------------------------------------------------------------ the other half
func _tell() -> void:
	beat = BEAT
	if left or not link.is_bound(): return # one more word after the goodbye, and the other half would wait for this one
	link.put_packet(JSON.stringify({"half": number, "uses": uses, "claimed": claimed, "clash": clash, "focus": DisplayServer.window_is_focused() if DisplayServer.get_name() != "headless" else true}).to_utf8_buffer())

func leave() -> void:
	left = true
	if link.is_bound(): link.put_packet(JSON.stringify({"half": number, "bye": true}).to_utf8_buffer())

func _hear() -> void:
	while link.is_bound() and link.get_available_packet_count() > 0:
		var d = JSON.parse_string(link.get_packet().get_string_from_utf8())
		if not d is Dictionary or int(d.get("half", 0)) != 3 - number: continue
		if d.get("bye", false):
			other = {}
			heard = 0.0
			continue
		var was: Dictionary = other.get("claimed", {})
		other = {"uses": int(d.get("uses", NONE)), "focus": bool(d.get("focus", false)), "claimed": d.get("claimed", {})}
		heard = _now()
		if single: _alone(false)
		if other.uses != PAD: theirs = -1
		elif other.claimed != was or theirs < 0:
			var guids := {}
			for q in pressed.keys() + Input.get_connected_joypads(): guids[q] = Input.get_joy_guid(q)
			theirs = match_press(pressed, guids, float(other.claimed.get("at", 0.0)), str(other.claimed.get("guid", "")))
			var same := guids.keys().filter(func(q): return guids[q] != "" and guids[q] == other.claimed.get("guid", ""))
			if theirs < 0 and same.size() == 1: theirs = same[0] # this game was busy at that moment, but there is only one of its kind
			if theirs >= 0 and theirs == Controls.only and uses == PAD: # both took the same one: it belongs to whoever was first
				if float(claimed.at) < float(other.claimed.at):
					theirs = -1
					clash = float(other.claimed.at)
					_tell()
				else: drop()
		if uses == PAD and float(d.get("clash", -1.0)) == float(claimed.at):
			theirs = Controls.only
			drop()

func _alone(v: bool) -> void:
	single = v
	_window()

func _process(dt: float) -> void:
	_hear()
	beat -= dt
	if beat <= 0: _tell()
	if heard >= 0.0 and lost() and not single: _alone(true)
	_front()
	_show()

# ------------------------------------------------------------------ what the player sees
func _page() -> void:
	page = Control.new()
	page.theme = Kit.theme()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dark := ColorRect.new()
	dark.color = Color(0.02, 0.03, 0.07, 0.6)
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_child(dark)
	says = Kit.label("", 22)
	hint = Kit.label("", 15, Kit.DIM)
	buttons = Control.new()
	buttons.custom_minimum_size = Vector2(214, 58)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	buttons.draw.connect(func(): for i in 3: PadArt.draw(buttons, Vector2(i * 78, 0), "a" , 58, PadArt.FAMILIES[i], 0.75 + 0.25 * sin(c.now * 4.0)))
	var name_: String = OS.get_environment("GLOBE_PLAYER_NAME")
	if name_ == "": name_ = c.opt.name
	var col := Kit.col([Kit.head("Player %d" % number, 30, Kit.GLOW), Kit.label(name_, 20), Kit.sized(Control.new(), 0, 10), buttons, says, hint], 12)
	for n in col.get_children(): if n is Label: n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var p := Kit.panel(36)
	p.add_child(Kit.sized(col, 440))
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.add_child(p)
	page.add_child(cc)
	add_child(page)

func _show() -> void:
	page.visible = uses == NONE
	if not page.visible: return
	buttons.visible = asking()
	buttons.queue_redraw()
	if not asking():
		says.text = "Player 1 chooses first."
		hint.text = ""
		return
	says.text = "Press the lowest button on your controller."
	hint.text = "Or press any key to play with keyboard and mouse." if other.get("uses", NONE) != KEYS else "The other player has the keyboard and mouse."
	if Input.get_connected_joypads().size() <= (1 if theirs >= 0 else 0): says.text = "Plug in a controller, then press its lowest button."
