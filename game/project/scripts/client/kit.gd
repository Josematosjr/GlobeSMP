class_name Kit
extends RefCounted
## The look of every menu in one place: colours, spacing and the few pieces screens are made of.

const BG := Color(0.05, 0.065, 0.1, 0.88)
const CARD := Color(1, 1, 1, 0.055)
const CARD_HI := Color(1, 1, 1, 0.12)
const LINE := Color(1, 1, 1, 0.09)
const TEXT := Color(0.94, 0.96, 0.98)
const DIM := Color(0.6, 0.68, 0.76)
const ACCENT := Color(0.35, 0.82, 0.75)
const WARM := Color(1.0, 0.72, 0.36)
const BAD := Color(1.0, 0.45, 0.42)

static func box(c: Color, radius := 10, pad := 0, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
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
		t.set_stylebox("normal", k, pad_box(CARD))
		t.set_stylebox("hover", k, pad_box(CARD_HI))
		t.set_stylebox("pressed", k, pad_box(Color(ACCENT, 0.35)))
		t.set_stylebox("disabled", k, pad_box(Color(1, 1, 1, 0.025)))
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
	t.set_stylebox("panel", "TooltipPanel", box(Color(0.03, 0.04, 0.07, 0.97), 8, 9, LINE))
	t.set_stylebox("panel", "PopupMenu", box(Color(0.07, 0.09, 0.13, 0.98), 8, 6, LINE))
	return t

static func pad_box(c: Color, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := box(c, 8, 8, border)
	s.content_margin_left = 14
	s.content_margin_right = 14
	return s

static func panel(pad := 18, c := BG) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(c, 14, pad, LINE))
	return p
static func label(t: String, size := 16, c := TEXT, wrap := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
		b.add_theme_stylebox_override("normal", pad_box(Color(ACCENT, 0.92)))
		b.add_theme_stylebox_override("hover", pad_box(ACCENT.lightened(0.2)))
		for k in ["font_color", "font_hover_color", "font_pressed_color"]: b.add_theme_color_override(k, Color(0.03, 0.09, 0.1))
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
static func clear(n: Node) -> void: for c in n.get_children(): c.queue_free()
static func money(n: int) -> String: return Data.rules.currency.symbol + " " + commas(n)
static func commas(n: int) -> String:
	var s := str(absi(n))
	var o := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0: o += ","
		o += s[i]
	return ("-" if n < 0 else "") + o
