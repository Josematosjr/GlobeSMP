class_name Typing
extends Control
## Letters to choose from, for writing with a controller. Every letter goes into the field as if it were typed.

const HELP := "[key:LMB] Letter   [key:RMB] Delete   [key:Quick] Space   [pad:lb][pad:rb] Left and right   [pad:start] Done   [key:Esc] Close"
const CHAT := "   [pad:lt] Sent before   [pad:rt] Complete" ## in fields with a ChatLine
const PAGES := [["1234567890", "qwertyuiop", "asdfghjkl-", "zxcvbnm,.'"], ["1234567890", "!?@#%&*()/", "+-=_:;\"~<>", "[]{}|\\^$,."]]

var p: Pointer
var edit: Control
var shown: Label
var grid: GridContainer
var page := 0
var big := false
var shift: Button
var other: Button

func setup(pointer: Pointer) -> void:
	p = pointer
	theme = Kit.theme()
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	shown = Kit.label("", 18)
	shown.custom_minimum_size = Vector2(560, 30)
	shown.clip_text = true
	shown.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	grid = GridContainer.new()
	grid.columns = 10
	for q in ["h_separation", "v_separation"]: grid.add_theme_constant_override(q, 5)
	shift = _wide("Capitals", 110, func(): big = not big; _fill())
	other = _wide("!?#", 80, func(): page = 1 - page; _fill())
	var foot := Kit.row([shift, other, _wide("Space", 190, func(): letter(" ")), _wide("Delete", 80, func(): Controls.tap(KEY_BACKSPACE)), _wide("Done", 80, done, true)], 5)
	var box := Kit.panel(14)
	box.add_child(Kit.col([shown, grid, foot], 8))
	add_child(box)
	box.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM, PRESET_MODE_MINSIZE, 56)
	box.grow_horizontal = GROW_DIRECTION_BOTH
	box.grow_vertical = GROW_DIRECTION_BEGIN
	_fill()

func _wide(t: String, w: float, f: Callable, strong := false) -> Button: return Kit.sized(Kit.button(t, f, strong), w, 40) as Button

func _fill() -> void:
	var keys := "".join(PAGES[page])
	if grid.get_child_count() == 0:
		for i in 40:
			var b := _wide("", 52, func(): letter(grid.get_child(i).text))
			b.add_theme_font_size_override("font_size", 18)
			if i == 14: b.set_meta("first", true)
			grid.add_child(b)
	for i in 40: grid.get_child(i).text = keys[i].to_upper() if big else keys[i]
	shift.text = "small" if big else "CAPITALS"
	other.text = "abc" if page == 1 else "!?#"

func open(e: Control) -> void:
	edit = e
	visible = true
	page = 0
	big = e is LineEdit and e.text == "" and p.k.c.ui.name_ not in ["console", "chat"]
	_fill()
	p.seen_first = null
	p.open_over(self)
	e.grab_focus()
	if e is LineEdit:
		e.edit()
		e.caret_column = e.text.length()

func close() -> void:
	visible = false
	if edit and is_instance_valid(edit) and edit.is_inside_tree():
		if p.k.c.ui.name_ == "chat": Controls.tap(KEY_ESCAPE) # nothing else is on that screen
		else: edit.release_focus()
	edit = null

func letter(t: String) -> void:
	if not edit or not is_instance_valid(edit): return
	if not edit.has_focus(): edit.grab_focus()
	Controls.tell(OS.find_keycode_from_string(t.to_upper()) if t != " " else KEY_SPACE, true, big, t.unicode_at(0))
	Controls.tell(OS.find_keycode_from_string(t.to_upper()) if t != " " else KEY_SPACE, false)
	if big and page == 0:
		big = false
		_fill()

func done() -> void:
	var e := edit
	if e is LineEdit: Controls.tap(KEY_ENTER)
	edit = null
	p.close_over()

func button(b: String) -> bool:
	var line: ChatLine = edit.get_meta("line") if edit and is_instance_valid(edit) and edit.has_meta("line") else null
	match b:
		"lt" when line: line.step(-1 if line.at > 0 else line.lines().size()) # after the oldest comes what was being written
		"rt" when line: line.complete()
		"x": Controls.tap(KEY_BACKSPACE)
		"y": letter(" ")
		"lb": Controls.tap(KEY_LEFT)
		"rb": Controls.tap(KEY_RIGHT)
		"start": done()
		_: return false
	return true

func _process(_dt: float) -> void:
	if not visible: return
	if edit == null or not is_instance_valid(edit) or not edit.is_visible_in_tree():
		edit = null
		if p.over == self: p.close_over()
		return
	var t: String = edit.text
	var i: int = edit.caret_column if edit is LineEdit else t.length()
	if edit is LineEdit and edit.secret: t = "*".repeat(t.length())
	shown.text = (t.left(i) + "|" + t.substr(i)).replace("\n", " ").right(56) if t != "" else "|"
