class_name SignView
extends Control
## The screen to write on a sign: the board with its four lines. Whatever closes it, the words are kept, like in Minecraft.

var c
var key := ""
var lines: Array = []
var _lost := false ## the sign is gone, there is nothing to keep

## d: [key, side, block, [four lines]]
func open(client, d: Array) -> void:
	c = client
	key = d[0]
	theme = Kit.theme()
	set_anchors_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.03, 0.4)
	dim.set_anchors_preset(PRESET_FULL_RECT)
	add_child(dim)
	var o: Dictionary = c.part("signs").there.get(key, {})
	var ink := Signs.ink(d[2], o.c[d[1]] if o.size() else "")
	var wood := Color(Data.blocks[d[2]].tints[0])
	for i in Signs.LINES:
		var e := Kit.sized(Kit.field("", d[3][i], 440), 440, 44) as LineEdit
		e.max_length = Signs.LONG
		e.alignment = HORIZONTAL_ALIGNMENT_CENTER
		e.context_menu_enabled = false
		e.select_all_on_focus = false
		for q in ["font_color", "caret_color"]: e.add_theme_color_override(q, ink)
		e.add_theme_font_override("font", Kit.bold())
		e.add_theme_font_size_override("font_size", 26)
		e.add_theme_stylebox_override("normal", Kit.pad_box(Color(0, 0, 0, 0.0)))
		e.add_theme_stylebox_override("focus", Kit.pad_box(Color(1, 1, 1, 0.14), Color(ink, 0.35)))
		e.text_submitted.connect(func(_t): _go(i + 1))
		e.gui_input.connect(_keys.bind(i))
		e.set_meta("next", _go.bind(i + 1) if i + 1 < Signs.LINES else Callable())
		lines.append(e)
	var board := PanelContainer.new()
	var look := Kit.box(wood, 5, 14)
	look.set_border_width_all(8)
	look.border_color = wood.darkened(0.28)
	board.add_theme_stylebox_override("panel", look)
	board.add_child(Kit.col(lines, 0))
	var p := Kit.panel(20)
	p.add_child(Kit.col([Kit.row([Kit.head("The back of the sign" if d[1] else "Write on the sign", 21, Kit.WARM), Kit.space(), Kit.keys("[key:Esc] Done", 14, Kit.DIM)], 14), board,
		Kit.row([Kit.label("A dye colours the words, lumite makes them glow.", 14, Kit.DIM), Kit.space(), Kit.sized(Kit.button("Done", shut, true), 110)], 14)], 14))
	var cc := CenterContainer.new()
	cc.set_anchors_preset(PRESET_FULL_RECT)
	cc.add_child(p)
	add_child(cc)
	var letters: Control = c.controls.pointer.typing # with a controller: the board moves up, so its lines stay above the letters
	var up := func(): cc.offset_bottom = -maxf(0, size.y - p.size.y - 32) if letters.visible else 0.0
	letters.visibility_changed.connect(up)
	tree_exited.connect(func(): letters.visibility_changed.disconnect(up))
	tree_exited.connect(func(): if c.state == "play" and not _lost: Net.act("sign_write", [words()]))
	_go.call_deferred(0)

func words() -> Array: return lines.map(func(e): return e.text)

func _go(i: int) -> void:
	if i >= lines.size(): return shut()
	var e: LineEdit = lines[maxi(i, 0)]
	e.grab_focus()
	e.edit()
	e.caret_column = e.text.length()

func _keys(e: InputEvent, i: int) -> void:
	if not e is InputEventKey or not e.pressed or e.keycode not in [KEY_UP, KEY_DOWN]: return
	accept_event()
	_go(clampi(i + (1 if e.keycode == KEY_DOWN else -1), 0, lines.size() - 1))

func _input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.echo or (e.physical_keycode if e.physical_keycode else e.keycode) != KEY_ESCAPE: return
	get_viewport().set_input_as_handled()
	shut()

func shut() -> void: if c.menu == self: c.show_menu(null)
## Somebody took the sign away.
func gone() -> void:
	_lost = true
	shut()
