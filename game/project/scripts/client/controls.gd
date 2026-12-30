class_name Controls
extends Node
## Everything a player can press, on the keyboard, the mouse and a controller. The key of the keyboard is the name of
## a control everywhere: p.down(KEY_F), key(KEY_F), "[key:F]". The table data/controls.json says which button of a
## controller does the same, on foot, in a ship, in a vehicle and in menus. A button is turned into that key here, so
## nothing else in the game has to know that controllers exist. Texts show the button while a controller is in use.
## CONTRACTS.md section 8 has the rules for features. What the buttons do in menus is in pointer.gd.

const FAKE := 99 ## the device of mouse presses that come from here
const MOUSE_KEYS := {"LMB": -1, "RMB": -2, "WheelUp": -3, "WheelDown": -4}
const NAMES := {JOY_BUTTON_A: "a", JOY_BUTTON_B: "b", JOY_BUTTON_X: "x", JOY_BUTTON_Y: "y", JOY_BUTTON_LEFT_SHOULDER: "lb", JOY_BUTTON_RIGHT_SHOULDER: "rb",
	JOY_BUTTON_LEFT_STICK: "l3", JOY_BUTTON_RIGHT_STICK: "r3", JOY_BUTTON_DPAD_UP: "up", JOY_BUTTON_DPAD_DOWN: "down", JOY_BUTTON_DPAD_LEFT: "left", JOY_BUTTON_DPAD_RIGHT: "right",
	JOY_BUTTON_START: "start", JOY_BUTTON_BACK: "back", JOY_BUTTON_TOUCHPAD: "back"}
const STICKS := {"ls": [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y], "rs": [JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]}
const DEAD := 0.17 ## how far a stick moves before it counts
const TAP := 0.3 ## a press shorter than this keeps a sticky key down until the next press
const PLAY := ["foot", "ship", "drive"]

static var me: Controls
static var pad := false ## a controller was used last: its buttons are shown
static var family := "xbox" ## see PadArt.FAMILIES
static var at := "foot" ## foot, ship, drive, menu or film: what the buttons mean now
static var rows: Array = [] ## the table
static var sides := {} ## situation and direction of the left stick -> its rows, they are asked every frame
static var force := {} ## key -> how far it is pressed on the controller, 0 to 1
static var only := -1 ## split screen: the one controller this game listens to
static var waiting := false ## split screen: nobody has taken this half yet
static var alone := true ## no other game on this computer
static var gate := Callable() ## split screen: gets every controller event first, true uses it up

var c ## the client
var last := "foot" ## what the player did before the menu opened
var pointer: Pointer
var wheel: QuickWheel
var device := 0 ## the controller used last
var axes := {} ## axis -> where it is
var held := {} ## button -> how far
var pressed := {} ## button -> rows it pressed, so the same ones are let go
var stale := {} ## buttons still held from before a change: they count again after they were let go
var latched := {} ## key -> true while a sticky key stays down
var src := {} ## key -> {button: how far}
var since := {} ## button -> when it went down
var turning := 0.0 ## seconds the view has been turning at full speed
var last_shake := 0.0
var pushed := 0.0 ## how far the mouse was moved lately
var pushed_at := 0
var pad_at := -9999 ## when the controller was last used, in milliseconds
static var mode_at := -9999 ## when the mouse was last caught or let go

func _init() -> void:
	me = self
	process_priority = -20

func setup(client) -> void:
	c = client
	if rows.is_empty(): read()
	pointer = Pointer.new()
	pointer.setup(self)
	add_child(pointer)
	wheel = QuickWheel.new()
	wheel.setup(self)
	pointer.add_child(wheel)
	for a in InputMap.get_actions(): # menus are steered in pointer.gd, and only by the player's own controller
		for e in InputMap.action_get_events(a): if e is InputEventJoypadButton or e is InputEventJoypadMotion: InputMap.action_erase_event(a, e)
	Input.ignore_joypad_on_unfocused_application = alone
	Input.joy_connection_changed.connect(_plugged)
	var there := Input.get_connected_joypads()
	if there.size():
		_look_at(there[0])
		if alone and c.opt.padded: _use.call_deferred(true) # it was used last time, so its buttons are shown from the start

static func read() -> void:
	rows.clear()
	var files := ["controls"]
	for n in Data.PARTS + ServerPart.NAMES: if not "controls." + n in files: files.append("controls." + n)
	for f in files:
		var path := "res://data/%s.json" % f
		if FileAccess.file_exists(path): rows.append_array(JSON.parse_string(FileAccess.get_file_as_string(path)).controls)
	sides.clear()
	for r in rows:
		r.code = code(r.key)
		if r.pad.begins_with("ls_"): sides[r.when + r.pad] = sides.get(r.when + r.pad, []) + [r]

## The number of a key by the name it has in texts. Mouse buttons have numbers of their own, below zero.
static func code(name_: String) -> int:
	if MOUSE_KEYS.has(name_): return MOUSE_KEYS[name_]
	return {"Esc": KEY_ESCAPE, "/": KEY_SLASH, "Mouse": 0, "Wheel": 0, "Quick": 0, "Ctrl": KEY_CTRL, "Shift": KEY_SHIFT}.get(name_, OS.find_keycode_from_string(name_))

# ------------------------------------------------------------------ what features ask
## How far a key or its button is pressed: 0 or 1 on a keyboard, anything between on a stick or trigger.
static func down(k: int) -> float:
	if force.has(k): return force[k]
	return 1.0 if Input.is_physical_key_pressed(k) else 0.0

## Where the mouse is on a control, or what the controller points at.
static func mouse(on: Control) -> Vector2:
	if pad and me and me.is_inside_tree(): return on.get_global_transform_with_canvas().affine_inverse() * me.pointer.spot
	return on.get_local_mouse_position()

## The mouse or the controller can point at things on the screen now.
static func pointing() -> bool: return at == "menu" if pad else Input.mouse_mode == Input.MOUSE_MODE_VISIBLE

## The control under the mouse or chosen with the controller.
static func pointed(vp: Viewport) -> Control:
	if pad and me: return me.pointer.on if is_instance_valid(me.pointer.on) else null
	return vp.gui_get_hovered_control()

## Shakes the controller, strong 0 to 1. Does nothing without one.
static func rumble(strong: float, seconds := 0.18) -> void:
	if pad and me and me.c.opt.rumble: Input.start_joy_vibration(me.device, clampf(strong * 0.7, 0, 1), clampf(strong, 0, 1), seconds)

## Called instead of setting Input.mouse_mode: the pointer of the mouse is hidden while a controller is used.
static func mouse_free(free: bool) -> void:
	mode_at = Time.get_ticks_msec()
	if waiting:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if not free: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if alone or not pad else Input.MOUSE_MODE_HIDDEN
	else: Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if pad else Input.MOUSE_MODE_VISIBLE

# ------------------------------------------------------------------ texts
## The row for a key, best the one that counts now.
static func row_of(name_: String, when := "") -> Dictionary:
	for w in ([] if when == "" else [when]) + [at] + PLAY + ["menu"]:
		for r in rows: if r.when == w and r.key == name_: return r
	return {}

## [[text with the pictures, what it does], ...] for one situation, for the page "Controls".
static func table(when: String, admin := false) -> Array:
	var by := {} # what it does -> keys, in the order of the table
	for r in rows:
		if r.when != when or (r.get("admin", false) and not admin) or r.key == "Quick" and not pad: continue
		if r.pad == "none" if pad else r.key in ["WheelUp", "WheelDown"]: continue
		if not by.has(r.name): by[r.name] = []
		if not pad: by[r.name].append("[key:%s]" % r.key)
		else: for b in [r.pad, r.get("also", "")]: if b != "" and not "[pad:%s]" % swapped(b, when) in by[r.name]: by[r.name].append("[pad:%s]" % swapped(b, when))
	return by.keys().map(func(n): return [_sticks("".join(by[n])), n])

## Several directions of a stick are the stick.
static func _sticks(t: String) -> String:
	for s in ["ls", "rs"]:
		if t.count("[pad:%s_" % s) < 2: continue
		t = _sub(t, "\\[pad:%s_[a-z]+\\]" % s, func(m: RegExMatch): return "[pad:%s]" % s if m.get_start() == t.find("[pad:%s_" % s) else "")
	return t

## The buttons to show for a key, [] when a controller has none for it. when: where it is pressed, now if "".
static func buttons(name_: String, when := "") -> Array:
	if name_ == "Wheel" and (at if when == "" else when) != "menu": return ["lb", "rb"]
	var r := row_of(name_, when)
	if r.is_empty(): return ["wheel"] if _screen_key(name_) else []
	if r.pad == "none": return []
	return [swapped(r.pad, r.when)]

## Nintendo's players confirm with the right button and go back with the lower one.
static func swapped(b: String, when: String) -> String:
	return {"a": "b", "b": "a"}.get(b, b) if family == "nintendo" and when == "menu" else b

static func _screen_key(name_: String) -> bool:
	return me != null and me.c.ui.more.values().any(func(q): return int(q.get("key", 0)) == code(name_) and code(name_) != 0)

## A text with [key:F] in it, as it is shown now. [pad:a] is only there with a controller, [kb:E] only without.
## <<Drag to turn||[pad:rs] Turn>> has words for the keyboard and others for a controller. [key:R@ship] is the button
## for R in a ship, also while the text is read somewhere else; when does the same for the whole text.
static func words(t: String, when := "") -> String:
	if t.contains("<<"): t = _sub(t, "<<(.*?)\\|\\|(.*?)>>", func(m: RegExMatch) -> String: return m.get_string(2 if pad else 1))
	if not t.contains("["): return t
	if not pad: return _sub(_sub(t, "\\[pad:[^\\]]*\\] ?", func(_m): return ""), "@[a-z]+\\]", func(_m): return "]").replace("[kb:", "[key:")
	if t.contains("   ") and t.contains("[key:"): # one of several things that a controller can't do isn't offered
		var offers := Array(t.split("   ", false))
		var can := offers.filter(func(q: String): return not q.strip_edges().begins_with("[key:") or _shown(q.strip_edges().trim_prefix("[key:").get_slice("]", 0), when))
		if can.size() < offers.size(): t = "   ".join(can)
	t = _sub(t, "\\[kb:[^\\]]*\\] ?", func(_m): return "").replace("[key:1]-[key:9]", "").replace("[key:A] [key:D]", "[key:A][key:D]") # left and right are one stick
	if at == "menu" and when == "": t = t.replace("[key:Shift][key:LMB]", "[key:Quick]")
	return _sub(t, "(\\[key:[^\\]]*\\])+", func(m: RegExMatch) -> String:
		var out := []
		for k in m.get_string().trim_prefix("[key:").trim_suffix("]").split("][key:"): for b in buttons(k.get_slice("@", 0), k.get_slice("@", 1) if k.contains("@") else when): if not b in out: out.append(b)
		var tail := ""
		if out == ["wheel"] and not _label_after(t, m.get_end()): tail = " (%s)" % _name_of(m.get_string().trim_prefix("[key:").get_slice("]", 0).get_slice("@", 0))
		return _sticks("".join(out.map(func(b): return "[pad:%s]" % b))) + tail)

static func _shown(key: String, when: String) -> bool: return not buttons(key.get_slice("@", 0), key.get_slice("@", 1) if key.contains("@") else when).is_empty()

## The same for places that can't draw pictures, such as the chat.
static func plain(t: String) -> String:
	return _sub(words(Words.say(t)), "\\[(key|pad):([^\\]]+)\\]", func(m: RegExMatch) -> String: return m.get_string(2) if m.get_string(1) == "key" else PadArt.title(m.get_string(2), family))

static func _name_of(key: String) -> String:
	var r := row_of(key)
	if not r.is_empty(): return Words.say(r.name)
	for q in me.c.ui.more.values(): if int(q.get("key", 0)) == code(key): return Words.say(q.tab[1]) if q.has("tab") else key
	return key

static func _label_after(t: String, i: int) -> bool: # "[key:P] Pack up" already says what it does
	var rest := t.substr(i, 2)
	return rest.length() == 2 and rest[0] == " " and rest[1] != rest[1].to_lower()

static func _sub(t: String, pattern: String, f: Callable) -> String:
	var out := ""
	var i := 0
	for m in RegEx.create_from_string(pattern).search_all(t):
		out += t.substr(i, m.get_start() - i) + f.call(m)
		i = m.get_end()
	return out + t.substr(i)

func _shown_again() -> void:
	get_tree().call_group("keytext", "again")

# ------------------------------------------------------------------ which device
## The controller the player holds: the last one that was touched, or the one chosen in split screen.
func _mine(d: int, really: bool) -> bool:
	if only >= 0: return d == only
	if not alone: return false
	if d != device and really:
		let_go()
		axes.clear()
		_look_at(d)
	return d == device

func _look_at(d: int) -> void:
	device = d
	family = c.opt.pad_look if c.opt.pad_look in PadArt.FAMILIES else brand(Input.get_joy_name(d), Input.get_joy_guid(d), Input.get_joy_info(d))

## Whose buttons a controller has. Unknown ones look like an Xbox controller, as most of them do.
static func brand(name_: String, guid: String, info := {}) -> String:
	var maker := int(info.get("vendor_id", 0))
	if maker == 0 and guid.length() >= 12: maker = (guid.substr(10, 2) + guid.substr(8, 2)).hex_to_int()
	match maker:
		0x054c: return "playstation"
		0x057e: return "nintendo"
		0x045e: return "xbox"
	var n := (name_ + " " + str(info.get("raw_name", ""))).to_lower()
	for q in ["playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5", "sony"]: if n.contains(q): return "playstation"
	for q in ["nintendo", "switch", "joy-con", "joycon", "wii", "pro controller"]: if n.contains(q): return "nintendo"
	return "xbox"

## Split screen: this controller and no other from now on.
func hold(d: int) -> void:
	axes.clear()
	_look_at(d)
	_use(true)

func _use(v: bool) -> void:
	if pad == v: return
	pad = v
	if alone and c.opt.padded != v:
		c.opt.padded = v
		c.save_options()
	if not v: let_go()
	mouse_free(c.mouse_is_free)
	pointer.wake()
	_shown_again()

## The setting "Button pictures" changed.
func relook() -> void:
	_look_at(device)
	_shown_again()

func _plugged(d: int, there: bool) -> void:
	if there:
		if d == device or Input.get_connected_joypads().size() == 1: _look_at(d)
		return
	if d != device or not pad or not alone: return
	let_go()
	axes.clear()
	if c.state == "play" and c.ui.name_ == "" and c.menu == null: c.ui.open("pause")
	c.ui.tip("Your controller is no longer connected.")
	if alone: _use(false)

# ------------------------------------------------------------------ events
func _input(e: InputEvent) -> void:
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()
		if gate.is_valid() and gate.call(e): return
		if e is InputEventJoypadButton: _button_event(e)
		else: _axis_event(e)
	elif pad and only < 0 and e.device != FAKE and not e.has_meta("pad") and _really(e): _use(false)

## Somebody went over to keyboard and mouse. A bumped table, the jump of the mouse when it is caught, and programs that
## turn a controller into a mouse and keys must not bring the keys back on the screen.
func _really(e: InputEvent) -> bool:
	var now_ := Time.get_ticks_msec()
	var busy: bool = now_ - pad_at < 400 or not held.is_empty() or stick("ls") != Vector2.ZERO or stick("rs") != Vector2.ZERO
	if e is InputEventKey or e is InputEventMouseButton: return e.pressed and not busy
	if not e is InputEventMouseMotion or busy or now_ - mode_at < 400: return false
	pushed = e.screen_relative.length() + (pushed if now_ - pushed_at < 300 else 0.0)
	pushed_at = now_
	return pushed > 90.0

func _button_event(e: InputEventJoypadButton) -> void:
	if not NAMES.has(e.button_index) or not _mine(e.device, e.pressed): return
	pad_at = Time.get_ticks_msec()
	if e.pressed: _use(true)
	button(NAMES[e.button_index], 1.0 if e.pressed else 0.0)

func _axis_event(e: InputEventJoypadMotion) -> void:
	if not _mine(e.device, absf(e.axis_value) > 0.5): return
	axes[e.axis] = e.axis_value
	if absf(e.axis_value) > 0.4:
		pad_at = Time.get_ticks_msec()
		_use(true)
	if e.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		var v := clampf((e.axis_value - 0.12) / 0.84, 0, 1)
		button("lt" if e.axis == JOY_AXIS_TRIGGER_LEFT else "rt", v)

func stick(s: String) -> Vector2:
	var v := Vector2(axes.get(STICKS[s][0], 0.0), axes.get(STICKS[s][1], 0.0))
	var n := v.length()
	return Vector2.ZERO if n < DEAD else v / n * minf(1.0, (n - DEAD) / (0.95 - DEAD))

## A button moved: how far it is pressed now, 0 to 1.
func button(b: String, v: float) -> void:
	_where()
	var was: bool = held.has(b)
	if v <= 0.0:
		if was: _up(b)
		return
	if was:
		held[b] = v
		for r in pressed.get(b, []): _press(r.code, b, v)
		return
	if v < 0.25: return # a trigger resting on a finger
	held[b] = v
	since[b] = c.now
	if stale.has(b): return
	if wheel.button(b) or (at == "menu" and pointer.button(b)): return
	if b == "up" and at in PLAY:
		wheel.show_now()
		return
	pressed[b] = _rows_for(b)
	for r in pressed[b]:
		if r.get("sticky", false) and latched.has(r.code):
			latched.erase(r.code)
			_press(r.code, "latch", 0.0)
			stale[b] = true
			pressed.erase(b)
			return
		_press(r.code, b, v)

func _up(b: String) -> void:
	held.erase(b)
	stale.erase(b)
	wheel.released(b)
	for r in pressed.get(b, []):
		if r.get("sticky", false) and c.now - since.get(b, 0.0) < TAP:
			latched[r.code] = true
			_press(r.code, "latch", 1.0)
		_press(r.code, b, 0.0)
	pressed.erase(b)

## What a button does now. A row with "asked" counts only while its key stands somewhere on the screen, and then alone.
func _rows_for(b: String) -> Array:
	var all := rows.filter(func(r): return r.when == at and (r.pad == b or r.get("also", "") == b))
	var now_ := all.filter(func(r): return r.get("asked", false) and asked(r.key))
	return now_ if now_.size() else all.filter(func(r): return not r.get("asked", false))

func asked(key: String) -> bool:
	return c.ui.pad_list.asks(key) or get_tree().get_nodes_in_group("keytext").any(func(k): return k.text.contains("[key:%s]" % key) and k.is_visible_in_tree() and k.modulate.a > 0.05)

## Presses a key as far as v for one button; several buttons may hold the same key.
func _press(k: int, b: String, v: float) -> void:
	if k == 0: return
	var was: float = force.get(k, 0.0)
	if not src.has(k): src[k] = {}
	if v > 0.0: src[k][b] = v
	else: src[k].erase(b)
	var top := 0.0
	for x in src[k].values(): top = maxf(top, x)
	if top > 0.0: force[k] = top
	else: force.erase(k)
	var on := was > 0.0 and _sent.has(k)
	if not on and top >= 0.3: _send(k, true)
	elif on and top < 0.2: _send(k, false)

var _sent := {}
func _send(k: int, down_: bool) -> void:
	if down_: _sent[k] = true
	else: _sent.erase(k)
	tell(k, down_)

## The same key press as from a keyboard or mouse, for everything that listens to those.
static func tell(k: int, down_: bool, shift := false, unicode := 0) -> void:
	if k < 0:
		var m := InputEventMouseButton.new()
		m.device = FAKE
		m.button_index = [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN][-k - 1]
		m.pressed = down_
		m.position = Vector2(DisplayServer.window_get_size()) / 2
		m.global_position = m.position
		Input.parse_input_event(m)
		return
	var e := InputEventKey.new() # not another device: the actions of the engine, such as deleting a letter, only know the first
	e.set_meta("pad", true)
	e.physical_keycode = k as Key
	e.keycode = k as Key
	e.shift_pressed = shift
	e.unicode = unicode if down_ else 0
	e.pressed = down_
	Input.parse_input_event(e)

static func tap(k: int) -> void:
	tell(k, true)
	tell(k, false)

## Everything up, as if the controller had been put down.
func let_go() -> void:
	for k in _sent.keys(): tell(k, false)
	_sent.clear()
	force.clear()
	src.clear()
	latched.clear()
	pressed.clear()
	for b in held: stale[b] = true
	turning = 0.0

func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and not alone: # the engine lets every key go then, but the hands are still on the controller
		for k in _sent.keys(): if k != 0: tell.call_deferred(k, true)

# ------------------------------------------------------------------ every frame
func where() -> String:
	if c.menu != null or c.ui.name_ != "": return "menu"
	if c.cine.holds_player() or c.state in ["story", "intro"]: return "film"
	if c.state != "play": return "menu"
	if c.player.veh != "" and not c.player.on_deck: return "ship" if c.player.veh_info().get("kind", "ship") == "ship" else "drive"
	return "foot"

func _where() -> void:
	var w := where()
	if w == at: return
	at = w
	if w in PLAY: last = w
	let_go()
	if wheel.open: wheel.close()
	pointer.wake()
	if pad: _shown_again()

func _process(dt: float) -> void:
	_where()
	pointer.step(dt)
	wheel.step(dt)
	if not pad: return
	if at == "foot" and latched.has(KEY_SHIFT) and (c.player.in_water or c.player.fly):
		latched.erase(KEY_SHIFT)
		_press(KEY_SHIFT, "latch", 0.0)
	if at in PLAY:
		var ls := stick("ls")
		if at == "ship" and c.opt.pad_flip: ls.y = -ls.y
		for q in [["ls_up", -ls.y], ["ls_down", ls.y], ["ls_left", -ls.x], ["ls_right", ls.x]]:
			for r in sides.get(at + q[0], []): _press(r.code, q[0], maxf(0.0, q[1]))
		if not wheel.open: _look(dt)
		for b in ["lb", "rb"]: # held: on to the next item again and again
			if at == "foot" and held.has(b) and pressed.has(b) and c.now - since[b] > 0.4:
				since[b] = c.now - 0.26
				tap(MOUSE_KEYS.WheelUp if b == "lb" else MOUSE_KEYS.WheelDown)
	var s: float = c.player.shake
	if s > last_shake + 0.03: rumble(clampf(s * 2.2, 0.15, 1.0), 0.12 + minf(0.25, s * 0.5))
	last_shake = s

## The right stick looks around: exact near the middle, fast at the edge and faster after a moment there.
func _look(dt: float) -> void:
	var v := stick("rs")
	var n := v.length()
	turning = minf(1.0, turning + dt * 2.2) if n > 0.95 else maxf(0.0, turning - dt * 6.0)
	if n == 0.0 or not c.playing(): return
	var rate := v.normalized() * pow(n, 1.8) * (1.0 + 0.6 * smoothstep(0.35, 1.0, turning)) * float(c.opt.pad_sens)
	var up: float = (-1.0 if c.opt.pad_flip else 1.0) * c.opt.invert # the mouse has its own setting
	c.player.mouse(Vector2(rate.x * 3.0, rate.y * 2.1 * up) * dt / (0.0022 * c.opt.sens))
