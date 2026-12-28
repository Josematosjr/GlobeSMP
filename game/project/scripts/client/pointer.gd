class_name Pointer
extends CanvasLayer
## Menus with a controller. The D-pad and the left stick jump from one thing to the next on whatever screen is open:
## buttons, slots, sliders and fields are found by themselves, so a new screen needs nothing for it. The chosen one gets
## a ring and is clicked like with a mouse. A field opens letters to choose from (typing.gd), a list or a colour a page of choices.
##
## A screen can help with set_meta on one of its controls:
##   "first" true: chosen when the screen opens.   "last" true: never chosen by itself (buttons that close).
##   "turn" Callable(by): the shoulder buttons turn pages, by is -1 or 1. Where one lies inside another, the shoulders
##   turn the outer pages (the tabs at the top) and the triggers the inner ones.   "back" Callable(): instead of Esc.
## and with a method pad_sticks(left, right, dt) -> bool: moves something else with the sticks, such as the map.
## True: the left stick was used, and what is under `spot` counts instead of a button.

const FIRST_WAIT := 0.34 ## a direction held down goes on after this
const NEXT_WAIT := 0.085

var k: Controls
var spot := Vector2(640, 360) ## where the pointer is on the screen
var on: Control ## what is chosen, null while roaming freely
var roam := false
var landing: Control ## the field whose letters were just put away: the pointer goes there
var over: Control ## a page of letters or choices in front of the screen
var typing: Typing
var ring := Control.new()
var help := Kit.row([], 20)
var help_text := ""
var help_box := PanelContainer.new()
var seen_root: Node
var name_ := ""
var places := {} ## screen -> where the pointer was when it was closed
var dir := Vector2.ZERO
var wait := 0.0
var look_wait := 0.0
var drawn := Rect2()
var told := Vector2(-1, -1)
var scrolled := 0.0

func setup(controls: Controls) -> void:
	k = controls
	layer = 90
	for n in [ring, help_box]:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.visible = false
		add_child(n)
	ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	ring.draw.connect(func():
		var s := Kit.box(Color(Kit.GLOW, 0.08), 5, 0, Kit.GLOW)
		s.set_border_width_all(3)
		s.shadow_color = Color(Kit.GLOW, 0.35)
		s.shadow_size = 6
		if on: ring.draw_style_box(s, drawn.grow(4))
		elif roam:
			ring.draw_arc(spot, 11, 0, TAU, 32, Kit.GLOW, 2.0, true)
			ring.draw_circle(spot, 2.0, Kit.GLOW))
	help_box.theme = Kit.theme()
	help_box.add_theme_stylebox_override("panel", Kit.box(Color(Kit.BG, 0.94), 5, 7, Kit.LINE))
	help_box.add_child(help)
	typing = Typing.new()
	typing.setup(self)
	typing.visible = false
	add_child(typing)

func wake() -> void:
	look_wait = 0.0
	dir = Vector2.ZERO

## The screen in front.
func root() -> Control:
	if over and is_instance_valid(over) and over.visible: return over
	var c = k.c
	if c.menu != null and is_instance_valid(c.menu): return c.menu
	return c.ui.screen if c.ui.name_ != "" else null

# ------------------------------------------------------------------ what can be chosen
static func usable(n: Control) -> bool:
	if n is BaseButton: return not n.disabled
	if n is LineEdit or n is TextEdit: return n.editable
	return n is Slot or n is Slider or n.has_meta("pad")

func all(r: Node, out: Array = []) -> Array:
	if r.is_queued_for_deletion(): return out
	if r is Control:
		if not r.visible: return out
		if usable(r):
			if r.size.x > 2 and r.size.y > 2: out.append(r)
			return out
	for n in r.get_children(): if n is Control or n is Node and not n is Window: all(n, out)
	return out

static func rect(n: Control) -> Rect2: return n.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, n.size)

static func _above(n: Node, meta: String) -> bool:
	while n:
		if n.has_meta(meta): return true
		n = n.get_parent()
	return false

static func scroll_of(n: Node) -> ScrollContainer:
	while n and not n is ScrollContainer: n = n.get_parent()
	return n as ScrollContainer

func _fits() -> bool: return on != null and is_instance_valid(on) and not on.is_queued_for_deletion() and on.is_visible_in_tree() and usable(on)

func choose(n: Control) -> void:
	if n == on: return
	on = n
	roam = false
	var s := scroll_of(n)
	while s:
		s.ensure_control_visible(n)
		s = scroll_of(s.get_parent())
	_follow()

func _follow() -> void:
	if on: spot = rect(on).get_center()

## The closest one to where the pointer is.
func _closest() -> void:
	var best: Control = null
	var far := INF
	for n: Control in all(root()):
		var s := scroll_of(n)
		if s and not rect(s).grow(4).has_point(rect(n).get_center()): continue
		var d := rect(n).get_center().distance_to(spot)
		if _above(n, "last"): d += 200.0
		if d < far:
			far = d
			best = n
	if best: choose(best)

func _first() -> void:
	var l := all(root())
	for n in l:
		if _above(n, "first"): return choose(n)
	for n in l:
		if not _above(n, "turn") and not _above(n, "last"): return choose(n)
	if l.size(): choose(l[0])

## The next one in a direction: the shortest way there, sideways counts more.
func jump(d: Vector2) -> void:
	var r := root()
	if r == null: return
	if on is Slider and d.y == 0:
		on.value += maxf(on.step, (on.max_value - on.min_value) / 20.0) * d.x
		k.c.sfx.play("click", -20, 1.3)
		return
	var from := rect(on) if _fits() else Rect2(spot, Vector2.ZERO)
	var mine := scroll_of(on) if _fits() else null
	var best: Control = null
	var far := INF
	for n: Control in all(r):
		if n == on: continue
		var q := rect(n)
		var s := scroll_of(n)
		if s and s != mine and not rect(s).grow(4).has_point(q.get_center()): continue # scrolled away
		var step_ := q.get_center() - from.get_center()
		if step_.dot(d) < 4.0: continue
		var a := 0 if d.x != 0 else 1
		var gap: float = q.position[a] - from.end[a] if d[a] > 0 else from.position[a] - q.end[a]
		if gap < -minf(q.size[a], from.size[a]) * 0.5 - 1.0: continue # beside it, not in front of it
		var b := 1 - a
		var side := maxf(0.0, maxf(q.position[b] - from.end[b], from.position[b] - q.end[b]))
		var score := maxf(0.0, gap) + side * 2.4 + absf(step_[b]) * 0.22 + (40.0 if s != mine else 0.0)
		if score < far:
			far = score
			best = n
	if best == null: return
	choose(best)
	k.c.sfx.play("click", -22, 1.3)

# ------------------------------------------------------------------ buttons
## True when the press was used here.
func button(b: String) -> bool:
	var r := root()
	if r == null: return false
	b = Controls.swapped(b, "menu")
	if over == typing and typing.visible and typing.button(b): return true
	match b:
		"a": click()
		"x": click(true)
		"y": if on is Slot: click(false, true)
		"up", "down", "left", "right":
			dir = {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}[b]
			wait = FIRST_WAIT
			if roam: _leave_roaming()
			else: jump(dir)
		"lb", "rb", "lt", "rt":
			var t := _turners(r)
			var inner: bool = b in ["lt", "rt"]
			if inner and t.size() < 2: return false # the triggers mean something else there
			if t.size():
				(t[-1] if inner else t[0]).call(-1 if b[0] == "l" else 1)
				on = null
				roam = false
				seen_first = null
				places.erase(name_)
				look_wait = 0.0
		"b":
			if over: close_over()
			elif r.has_meta("back"): r.get_meta("back").call()
			else: Controls.tap(KEY_ESCAPE)
		"start": Controls.tap(KEY_ESCAPE)
		_: return false
	return true

func _leave_roaming() -> void:
	roam = false
	jump(dir)
	if not _fits(): _closest()

## What turns pages, from the tabs at the top to the pages inside a page.
func _turners(n: Node, out: Array = []) -> Array:
	if n.is_queued_for_deletion() or n is Control and not n.visible: return out
	if n.has_meta("turn"): out.append(n.get_meta("turn"))
	for q in n.get_children(): _turners(q, out)
	return out

func click(right := false, shift := false) -> void:
	if not roam and not _fits(): return
	if not roam and not right:
		if on is LineEdit or on is TextEdit: return typing.open(on)
		if on is ColorPickerButton: return choices_colour(on)
		if on is OptionButton: return choices_list(on)
		if on is Slider: return
	_follow()
	_tell_mouse(true)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.device = Controls.FAKE
		e.button_index = MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT
		e.button_mask = (MOUSE_BUTTON_MASK_RIGHT if right else MOUSE_BUTTON_MASK_LEFT) if down else 0
		e.pressed = down
		e.shift_pressed = shift
		e.position = spot
		e.global_position = spot
		get_viewport().push_input(e, true)

## The screen hears about the pointer as if it were the mouse, so what reacts to the mouse reacts to it too.
func _tell_mouse(always := false) -> void:
	if not always and spot.distance_to(told) < 1.0: return
	var e := InputEventMouseMotion.new()
	e.device = Controls.FAKE
	e.position = spot
	e.global_position = spot
	e.relative = spot - told if told.x >= 0 else Vector2.ZERO
	told = spot
	get_viewport().push_input(e, true)

# ------------------------------------------------------------------ pages of choices
func open_over(n: Control) -> void:
	over = n
	_remember()
	on = null

func close_over() -> void:
	var o := over
	over = null
	if o == typing: typing.close()
	elif o: o.queue_free()

func _choices(title: String, columns: int, buttons: Array) -> void:
	var page := Control.new()
	page.theme = Kit.theme()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	var g := GridContainer.new()
	g.columns = columns
	for q in ["h_separation", "v_separation"]: g.add_theme_constant_override(q, 6)
	for b in buttons: g.add_child(b)
	var p := Kit.panel(18)
	p.add_child(Kit.col([Kit.head(title, 15), g], 12))
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	cc.add_child(p)
	page.add_child(cc)
	add_child(page)
	open_over(page)

func choices_list(o: OptionButton) -> void:
	var l := []
	for i in o.item_count:
		if o.is_item_separator(i) or o.is_item_disabled(i): continue
		var b := Kit.sized(Kit.button(o.get_item_text(i), func():
			if is_instance_valid(o):
				o.select(i)
				o.item_selected.emit(i)
			close_over(), i == o.selected), 240, 38) as Button
		if i == o.selected: b.set_meta("first", true)
		l.append(b)
	_choices("Choose", 1 if l.size() < 11 else 3, l)

func choices_colour(o: ColorPickerButton) -> void:
	var l := []
	for v in 5: for h in 10:
		var col := Color.from_hsv(h / 9.0, 0.0, 0.0) if v == 4 else Color.from_hsv(h / 10.0, [0.45, 0.8, 0.85, 0.7][v], [1.0, 1.0, 0.75, 0.42][v])
		if v == 4: col = Color.from_hsv(0.6, 0.06, h / 9.0)
		var b := Kit.sized(Kit.button("", func():
			if is_instance_valid(o):
				o.color = col
				o.color_changed.emit(col)
			close_over()), 40, 40) as Button
		for s in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(s, Kit.box(col, 4, 0, Kit.LINE))
		l.append(b)
	_choices("Choose a colour", 10, l)

# ------------------------------------------------------------------ every frame
func _remember() -> void: if name_ != "" and on: places[name_] = spot

func step(dt: float) -> void:
	var r := root()
	var live: bool = Controls.pad and Controls.at == "menu" and r != null
	if not live and over: close_over()
	ring.visible = live and (roam or _fits())
	if not live:
		help_box.visible = false
		if seen_root:
			_remember()
			seen_root = null
			on = null
			roam = false
		return
	look_wait -= dt
	if r != seen_root:
		seen_root = r
		on = null
		roam = false
		look_wait = 0.0
		name_ = k.c.ui.name_ if r == k.c.ui.screen else ""
		var f := get_viewport().gui_get_focus_owner()
		var to := landing
		landing = null
		if over == null and to and is_instance_valid(to) and r.is_ancestor_of(to) and usable(to):
			seen_first = r
			choose(to)
			f = null
		if over == null and f and f != typing.closing and r.is_ancestor_of(f) and (f is LineEdit or f is TextEdit) and f.editable:
			on = f as Control
			typing.open(on)
			return
	var ls := k.stick("ls")
	var rs := k.stick("rs")
	know -= dt # going through a big screen for its helpers takes a moment: four times a second is enough
	if know <= 0.0 or known != r:
		know = 0.25
		known = r
		mover_ = _mover(r)
		turns = _turners(r).size()
	var mover: Node = mover_ if is_instance_valid(mover_) and mover_.is_inside_tree() else null
	if mover and mover.pad_sticks(ls, rs, dt):
		if on: _remember()
		on = null
		roam = true
	if not roam and not _fits() and look_wait <= 0.0:
		look_wait = 0.05
		on = null
		if places.has(name_) and over == null and told.x >= 0 and name_ != "":
			spot = places[name_]
			places.erase(name_)
			_closest()
		elif seen_first != r:
			_first()
			if on: seen_first = r
		else: _closest()
	if not roam:
		_directions(ls, dt)
		if mover == null: _scroll(rs.y, r, dt)
	_follow()
	_tell_mouse()
	if on:
		var to := rect(on)
		drawn = to if drawn.size == Vector2.ZERO or not ring.visible else Rect2(drawn.position.lerp(to.position, 1.0 - exp(-28.0 * dt)), drawn.size.lerp(to.size, 1.0 - exp(-28.0 * dt)))
	ring.queue_redraw()
	_help(mover)

var seen_first: Node
var know := 0.0
var known: Node
var mover_: Node
var turns := 0 ## how many kinds of pages the screen has

func _mover(n: Node) -> Node:
	if n.has_method("pad_sticks") and (not n is Control or n.visible): return n
	for q in n.get_children():
		if q is Control:
			var x := _mover(q)
			if x: return x
	return null

func _directions(ls: Vector2, dt: float) -> void:
	var d := Vector2.ZERO
	for q in [["up", Vector2.UP], ["down", Vector2.DOWN], ["left", Vector2.LEFT], ["right", Vector2.RIGHT]]: if k.held.has(q[0]) and not k.stale.has(q[0]): d = q[1]
	if d == Vector2.ZERO and ls.length() > (0.35 if dir != Vector2.ZERO else 0.6): d = Vector2(signf(ls.x), 0) if absf(ls.x) > absf(ls.y) else Vector2(0, signf(ls.y))
	if d == Vector2.ZERO:
		dir = d
		return
	if d != dir:
		dir = d
		wait = FIRST_WAIT
		jump(d)
		return
	wait -= dt
	if wait <= 0:
		wait = NEXT_WAIT
		jump(d)

func _scroll(v: float, r: Control, dt: float) -> void:
	if absf(v) < 0.05: return
	var s := scroll_of(on)
	if s == null:
		var l := r.find_children("*", "ScrollContainer", true, false).filter(func(q): return q.is_visible_in_tree())
		if l.is_empty(): return
		s = l[0]
	scrolled += v * absf(v) * 1100.0 * dt
	var was := s.scroll_vertical
	s.scroll_vertical += int(scrolled)
	scrolled -= int(scrolled)
	if s.scroll_vertical != was and on and s.is_ancestor_of(on) and not rect(s).has_point(rect(on).get_center()): # it left the screen: take the one that came
		var q := rect(s)
		spot = Vector2(rect(on).get_center().x, q.end.y - 20 if v < 0 else q.position.y + 20)
		var best: Control = null
		var far := INF
		for n: Control in all(s):
			var m := rect(n).get_center()
			if q.has_point(m) and m.distance_to(spot) < far:
				far = m.distance_to(spot)
				best = n
		if best: on = best

func _help(mover: Node) -> void:
	if not is_instance_valid(on): on = null # the page was made anew
	var t := ""
	if over == typing: t = typing.HELP + (typing.CHAT if typing.edit and is_instance_valid(typing.edit) and typing.edit.has_meta("line") else "")
	else:
		if roam: t = "[key:LMB] Choose"
		elif on is Slider: t = "[pad:left][pad:right] Change"
		elif on is LineEdit or on is TextEdit: t = "[key:LMB] Write"
		elif on is Slot: t = ("[key:LMB] Put down   [key:RMB] Put one" if not k.c.ui.carry.is_empty() else "[key:LMB] Pick up   [key:RMB] Half   [key:Quick] Send across") + ("   [key:Q] Drop" if k.c.ui.name_ == "bag" else "")
		elif on: t = "[key:LMB] Choose"
		if mover and mover.has_method("pad_help"): t += "   " + mover.pad_help()
		if turns > 1: t += "   [pad:lb][pad:rb] Screen   [pad:lt][pad:rt] Page"
		elif turns: t += "   [pad:lb][pad:rb] Other page"
		t += "   [key:Esc] Back"
	help_box.visible = t != ""
	if t + Controls.family != help_text:
		help_text = t + Controls.family
		for n in help.get_children(): n.free()
		for q in t.split("   ", false): help.add_child(KeyText.make(q, 14))
	help_box.reset_size()
	var room := ring.size
	help_box.position = Vector2((room.x - help_box.size.x) / 2, room.y - help_box.size.y - 8).round()
