class_name Kit
extends RefCounted
## The look of every menu in one place: colours, spacing and the few pieces screens are made of.

const BG := Color(0.039, 0.063, 0.141, 0.92) ## near black navy
const CARD := Color(0.36, 0.55, 0.95, 0.09)
const CARD_HI := Color(0.36, 0.62, 1.0, 0.24)
const LINE := Color(0.23, 0.36, 0.62, 0.75)
const TEXT := Color(0.918, 0.941, 1.0)
const DIM := Color(0.56, 0.64, 0.79)
const ACCENT := Color(0.31, 0.66, 1.0) ## blue light
const GLOW := Color(0.36, 0.88, 1.0) ## the brightest cyan
const WARM := Color(1.0, 0.65, 0.24) ## amber: money, goals, warnings
const BAD := Color(1.0, 0.42, 0.42)
const GOOD := Color(0.5, 0.88, 0.5)

static var _bold: FontVariation
static var _wide: FontVariation
static func bold() -> Font:
	if _bold == null:
		_bold = FontVariation.new()
		_bold.base_font = ThemeDB.fallback_font
		_bold.variation_embolden = 0.7
	return _bold
static func wide() -> Font:
	if _wide == null:
		_wide = FontVariation.new()
		_wide.base_font = ThemeDB.fallback_font
		_wide.variation_embolden = 0.55
		_wide.spacing_glyph = 3
	return _wide

## Headings: capitals with room between the letters.
static func head(t: String, size := 20, c := TEXT) -> Label:
	var l := label(t.to_upper(), size, c)
	l.add_theme_font_override("font", wide())
	return l
static func keys(t: String, size := 15, c := TEXT, wrap_width := 0.0) -> KeyText:
	var k := KeyText.make(t, size, c, wrap_width)
	if t.begins_with("[key:Esc]"): # "Esc Close" can be clicked too
		k.mouse_filter = Control.MOUSE_FILTER_STOP
		k.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		k.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: Controls.tap(KEY_ESCAPE))
	return k

static func box(c: Color, radius := 10, pad := 0, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(mini(radius, 5))
	s.set_content_margin_all(pad)
	if border.a > 0:
		s.set_border_width_all(1)
		s.border_color = border
	s.anti_aliasing_size = 0.6
	return s

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 16
	for k in ["Label", "Button", "LineEdit", "TextEdit", "OptionButton", "CheckButton", "RichTextLabel"]: t.set_color("font_color", k, TEXT)
	for k in ["Button", "OptionButton"]:
		t.set_stylebox("normal", k, pad_box(CARD, Color(LINE, 0.55)))
		t.set_stylebox("hover", k, pad_box(CARD_HI, ACCENT))
		t.set_stylebox("pressed", k, pad_box(Color(ACCENT, 0.35)))
		t.set_stylebox("disabled", k, pad_box(Color(0.4, 0.5, 0.8, 0.04), Color(LINE, 0.2)))
		t.set_stylebox("focus", k, StyleBoxEmpty.new())
		t.set_color("font_hover_color", k, Color.WHITE)
		t.set_color("font_disabled_color", k, Color(DIM, 0.55))
	t.set_stylebox("focus", "CheckButton", StyleBoxEmpty.new())
	for k in ["LineEdit", "TextEdit"]:
		t.set_stylebox("normal", k, pad_box(Color(0, 0, 0, 0.35), LINE))
		t.set_stylebox("focus", k, pad_box(Color(0, 0, 0, 0.35), Color(ACCENT, 0.7)))
		t.set_color("font_placeholder_color", k, Color(DIM, 0.7))
	var g := box(Color(1, 1, 1, 0.12), 3)
	g.content_margin_top = 3
	g.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", g)
	t.set_stylebox("grabber_area", "HSlider", box(ACCENT, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(ACCENT, 3))
	for k in ["VScrollBar"]:
		t.set_stylebox("scroll", k, box(Color(1, 1, 1, 0.03), 4, 3))
		t.set_stylebox("grabber", k, box(Color(1, 1, 1, 0.18), 4))
		t.set_stylebox("grabber_highlight", k, box(Color(1, 1, 1, 0.3), 4))
		t.set_stylebox("grabber_pressed", k, box(ACCENT, 4))
	t.set_stylebox("panel", "TooltipPanel", box(Color(0.025, 0.04, 0.1, 0.98), 5, 10, LINE))
	t.set_stylebox("panel", "PopupMenu", box(Color(0.045, 0.07, 0.15, 0.98), 5, 6, LINE))
	return t

static func pad_box(c: Color, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := box(c, 8, 8, border)
	s.content_margin_left = 14
	s.content_margin_right = 14
	return s

static func panel(pad := 18, c := BG) -> PanelContainer:
	var p := PanelContainer.new()
	var s := box(c, 5, pad, LINE)
	s.shadow_color = Color(0.15, 0.4, 1.0, 0.1)
	s.shadow_size = 10
	p.add_theme_stylebox_override("panel", s)
	return p
static func label(t: String, size := 16, c := TEXT, wrap := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
## Smaller letters for lines that are cut off at the right end of this box.
static func _snug(box: Control) -> void:
	if not is_instance_valid(box) or not box.is_inside_tree() or box.size.x < 20: return
	for l: Label in box.find_children("*", "Label", true, false):
		if l.autowrap_mode != TextServer.AUTOWRAP_OFF or l.clip_text: continue
		var left := l.global_position.x - box.global_position.x
		if left + l.get_minimum_size().x > box.size.x: left = minf(left, 5.0) if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else left
		snug(l, box.size.x - maxf(left, 3.0) - 3.0)
## Smaller letters until the line fits.
static func snug(l: Label, wide_: float, least := 9) -> void:
	var px := l.get_theme_font_size("font_size")
	var f := l.get_theme_font("font")
	while px > least and f.get_string_size(l.atr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > wide_: px -= 1
	if px != l.get_theme_font_size("font_size"): l.add_theme_font_size_override("font_size", px)
## The size of letters at which a drawn text fits into `wide_`, px when it already does.
static func fits(t: String, px: int, wide_: float, font: Font = bold()) -> int:
	var w := font.get_string_size(Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return px if w <= wide_ else maxi(9, floori(px * wide_ / w))
## Never translated: names and words of players.
static func as_is(l: Node) -> Node:
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return l
static func outlined(l: Label) -> Label:
	l.add_theme_constant_override("outline_size", 5)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	return l
static func button(t: String, f: Callable, strong := false) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(f)
	if strong:
		b.add_theme_stylebox_override("normal", pad_box(Color(0.12, 0.36, 0.78), ACCENT))
		b.add_theme_stylebox_override("hover", pad_box(Color(0.18, 0.48, 0.95), GLOW))
		for k in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(k, Color.WHITE)
	return b
static func row(items: Array, gap := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	for i in items: h.add_child(i)
	return h
static func col(items: Array, gap := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	for i in items: v.add_child(i)
	return v
static func space() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c
static func grow(c: Control, v := false) -> Control:
	if v: c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	else: c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c
static func sized(c: Control, w: float, h := 0.0) -> Control:
	c.custom_minimum_size = Vector2(w, h)
	return c
static func scroll(inner: Control, w: float, h: float) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.custom_minimum_size = Vector2(w, h)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(inner)
	return s
static func field(hint: String, text := "", w := 200.0) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = hint
	e.text = text
	e.custom_minimum_size.x = w
	return e
static func icon(t: Texture2D, s := 32.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.custom_minimum_size = Vector2(s, s)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
# ------------------------------------------------------------------ pieces of screens, see "Menus" in CONTRACTS.md, section 8
## A button that shows whether it is the chosen one: tabs, tiles, rows. Whatever lies on it doesn't catch the mouse.
static func pick(inner: Control, on: bool, f: Callable, pad := 8, color := ACCENT) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.clip_contents = true
	if Words.code != "en": b.resized.connect(func(): _snug.call_deferred(b)) # other languages need more room
	mark(b, on, color)
	b.pressed.connect(f)
	if inner:
		quiet(inner)
		b.add_child(inner)
		inner.set_anchors_preset(Control.PRESET_FULL_RECT)
		for q in [["left", 1], ["right", -1], ["top", 1], ["bottom", -1]]: inner.set("offset_" + q[0], pad * q[1])
	return b
static func mark(b: Button, on: bool, color := ACCENT) -> void:
	b.add_theme_stylebox_override("normal", box(Color(color, 0.3) if on else Color(CARD, 0.07), 5, 6, color if on else Color(LINE, 0.35)))
	for k in ["hover", "pressed", "hover_pressed"]: b.add_theme_stylebox_override(k, box(Color(color, 0.38) if on else CARD_HI, 5, 6, GLOW))
	b.add_theme_stylebox_override("disabled", box(Color(CARD, 0.03), 5, 6, Color(LINE, 0.2)))
static func quiet(n: Node) -> void:
	if n is Control: n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for q in n.get_children(): quiet(q)

## Pages of a screen side by side: list is [[id, text, icon or null, number or 0], ...]. pick(id) opens one. On a controller
## the triggers turn them, or the shoulders where the screen has no tabs of its own at the top.
static func tabs(list: Array, now: String, go: Callable, high := 38.0) -> HBoxContainer:
	var r := row([], 6)
	r.add_child(turner(-1))
	for q in list:
		var bits := []
		if q.size() > 2 and q[2] != null: bits.append(icon(q[2], 20))
		bits.append(label(q[1], 15, Color.WHITE if q[0] == now else TEXT))
		if q.size() > 3 and int(q[3]) > 0: bits.append(label(str(int(q[3])), 13, WARM))
		var inner := row(bits, 8)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		var b := pick(inner, q[0] == now, go.bind(q[0]), 0)
		b.custom_minimum_size = Vector2(inner.get_combined_minimum_size().x + 30, high)
		b.set_meta("says", q[1]) # tests find it by this
		r.add_child(b)
	r.add_child(turner(1))
	turn(r, list.map(func(q): return q[0]), now, go)
	return r
static func turn(on: Control, ids: Array, now: String, go: Callable) -> void:
	on.set_meta("turn", func(by: int): if ids.size() > 1: go.call(ids[posmod(ids.find(now) + by, ids.size())]))
## The picture of the button that turns the pages beside it, only there with a controller.
static func turner(by: int) -> KeyText:
	var k := KeyText.make("[pad:%s]" % ("lb" if by < 0 else "rb") if not Controls.me or not Controls.me.c.ui.framed() else "[pad:%s]" % ("lt" if by < 0 else "rt"), 15)
	k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return k

## The same as a column on the left.
static func rail(list: Array, now: String, go: Callable, wide := 210.0) -> VBoxContainer:
	var v := col([], 5)
	v.custom_minimum_size.x = wide
	for q in list:
		var bits := []
		if q.size() > 2 and q[2] != null: bits.append(icon(q[2], 20))
		bits.append(grow(label(q[1], 15, Color.WHITE if q[0] == now else TEXT)))
		if q.size() > 3 and int(q[3]) > 0: bits.append(label(str(int(q[3])), 14, WARM))
		var b := pick(row(bits, 11), q[0] == now, go.bind(q[0]), 11)
		b.custom_minimum_size = Vector2(wide, 42)
		b.set_meta("says", q[1])
		if q[0] == now: b.set_meta("first", true)
		v.add_child(b)
	return v

## One line of any list: a picture, a name with a note under it, and buttons at the end.
static func line(pic: Texture2D, name_: String, note := "", buttons := [], item := "", note_color := DIM) -> PanelContainer:
	var p := card()
	var words := col([label(name_, 15)], 0)
	if note != "": words.add_child(label(note, 13, note_color, true))
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var r := row(([icon(pic, 32)] if pic else []) + [grow(words)], 11)
	for b in buttons:
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(b)
	p.add_child(r)
	if item != "": p.set_meta("item", item)
	return p
static func card(pad := 8, color := LINE, back := CARD) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(back, 5, pad, Color(color, 0.4)))
	return p

## What stands where a list has nothing in it: what it is for and what to do about it.
static func empty(pic: Texture2D, title: String, text: String, button_: Button = null) -> Control:
	var i := icon(pic, 56)
	i.modulate = Color(1, 1, 1, 0.55)
	i.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var h := head(title, 17)
	var l := sized(label(text, 15, DIM, true), 420) as Label
	for q in [h, l]: q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var v := col([i, h, l], 10)
	if button_:
		button_.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(button_)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var m := CenterContainer.new()
	m.add_child(v)
	return grow(grow(m), true)
static func bar(share: float, color := ACCENT, high := 6.0) -> Control:
	var b := Control.new()
	b.custom_minimum_size.y = high
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.draw.connect(func():
		b.draw_style_box(box(Color(1, 1, 1, 0.09), 3), Rect2(Vector2.ZERO, b.size))
		if share > 0.0: b.draw_style_box(box(color, 3), Rect2(0, 0, maxf(high, b.size.x * minf(1.0, share)), b.size.y)))
	return b

static func clear(n: Node) -> void: for c in n.get_children(): c.queue_free()
static func money(n: int) -> String: return Data.rules.currency.symbol + " " + commas(n)
static func commas(n: int) -> String:
	var s := str(absi(n))
	var o := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0: o += ","
		o += s[i]
	return ("-" if n < 0 else "") + o
