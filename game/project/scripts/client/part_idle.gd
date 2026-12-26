extends ClientPart
## Tells the server that somebody is at the keyboard, the mouse or the controller, and asks "Are you still there?" when
## it wants to know. The question stands above every menu, since most people who walk away leave one open.
## What counts: something pressed, the mouse or a stick moved. What doesn't: a key or stick that is held all the time (or
## lies under a book), a mouse that trembles, and what scripts of the game press by themselves.

const TELL := 20.0 ## seconds between two signs of life
const MOUSE := 14.0 ## pixels the mouse has to get away from where it was
const STICK := 0.25

var told := -100.0
var pushed := Vector2.ZERO ## how far the mouse got since the last sign
var sticks := [Vector2.ZERO, Vector2.ZERO]
var buttons := []
var layer: CanvasLayer = null
var count: Label
var until := 0.0 ## 0: they stay for now

func _input(e: InputEvent) -> void:
	if e.device == Controls.FAKE or e.has_meta("pad"): return # buttons of the controller are looked at below
	if (e is InputEventKey and e.pressed and not e.echo) or (e is InputEventMouseButton and e.pressed): here()
	elif e is InputEventMouseMotion:
		pushed += e.screen_relative
		if pushed.length() > MOUSE: here()

func _process(_dt: float) -> void:
	var held: Array = c.controls.held.keys() # only of the controller this game listens to
	if held != buttons:
		if held.size() >= buttons.size(): here()
		buttons = held
	for i in 2:
		var v: Vector2 = c.controls.stick(["ls", "rs"][i])
		if v.distance_to(sticks[i]) > STICK:
			sticks[i] = v
			here()
	if layer and until > 0.0: count.text = _time()

func here() -> void:
	pushed = Vector2.ZERO
	if not Net.online() or (layer == null and c.now - told < TELL): return
	told = c.now
	_hide()
	Net.act("idle_here")

func reset() -> void:
	told = -100.0
	_hide()

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"idle":
			if d.is_empty(): _hide()
			else: _ask(d)
		"idle_out":
			c._reset()
			c.news = d
			c.main_menu()
		_: return false
	return true

func _time() -> String:
	var n := maxi(0, ceili(until - c.now))
	return "%d:%02d" % [n / 60, n % 60]

func _hide() -> void:
	if layer: layer.queue_free()
	layer = null

func _ask(d: Dictionary) -> void:
	var fresh := layer == null
	_hide()
	until = c.now + float(d.left) if d.stay == "" else 0.0
	layer = CanvasLayer.new()
	layer.layer = 8 # over the HUD (5) and the menus (6)
	var all := CenterContainer.new()
	all.set_anchors_preset(Control.PRESET_FULL_RECT)
	all.theme = Kit.theme()
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := Kit.panel(26, Color(Kit.BG, 1.0)) # nothing of a menu behind it shines through
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count = Kit.head(_time(), 34, Kit.WARM)
	var lines := [Kit.head("Are you still there?", 22)]
	if d.stay == "": lines.append_array([count, Kit.label("You leave the world when the time is up, and everything is saved.", 15, Kit.TEXT, true)])
	else: lines.append(Kit.label(d.stay, 15, Kit.WARM, true))
	if d.text != "": lines.append(Kit.label(d.text, 15, Kit.DIM, true))
	lines.append(Kit.label("Move or press anything to stay." if d.stay == "" else "Move or press anything to show that you are here.", 15, Kit.ACCENT))
	for l: Label in lines:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = 420
	p.add_child(Kit.col(lines, 12))
	all.add_child(p)
	layer.add_child(all)
	add_child(layer)
	if not fresh: return
	c.sfx.play("pop", 0, 0.7)
	if DisplayServer.get_name() != "headless" and not get_window().has_focus(): get_window().request_attention()
