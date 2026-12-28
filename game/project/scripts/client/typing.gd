class_name Typing
extends Control
## Letters to choose from, for writing with a controller. Every letter goes into the field as if it were typed. Start and
## the button Done finish: the letters go away and the pointer stands on the field, so the player goes on in the menu.
## A field with several lines below each other has a meta "next" with a Callable that goes to the next one, empty
## in the last line: finishing doesn't press Enter there.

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
var next: Button
var space: Button
var closing: Control ## the field that was just finished. It keeps the focus until it has heard Enter
var closing_n := 0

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
	space = _wide("Space", 190, func(): letter(" "))
	next = _wide("Next line", 100, func(): edit.get_meta("next").call(); open(p.get_viewport().gui_get_focus_owner()))
	next.visible = false
	var foot := Kit.row([shift, other, space, _wide("Delete", 80, func(): Controls.tap(KEY_BACKSPACE)), next, _wide("Done", 80, done, true)], 5)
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
	closing = null
	next.visible = e.has_meta("next") and e.get_meta("next").is_valid()
	space.custom_minimum_size.x = 85 if next.visible else 190 # the row stays as wide as the letters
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
		else:
			edit.release_focus()
			p.landing = edit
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
	edit = null
	p.close_over()
	if not e or not is_instance_valid(e): return
	p.landing = e
	closing = e
	closing_n = 2
	if e is LineEdit and not e.has_meta("next"): Controls.tap(KEY_ENTER)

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
	if closing_n > 0:
		closing_n -= 1
		if closing_n == 0:
			if closing and is_instance_valid(closing) and closing.has_focus(): closing.release_focus()
			closing = null
	if not visible: return
	if edit == null or not is_instance_valid(edit) or not edit.is_visible_in_tree():
		edit = null
		if p.over == self: p.close_over()
		return
	var t: String = edit.text
	var i: int = edit.caret_column if edit is LineEdit else t.length()
	if edit is LineEdit and edit.secret: t = "*".repeat(t.length())
	shown.text = (t.left(i) + "|" + t.substr(i)).replace("\n", " ").right(56) if t != "" else "|"
