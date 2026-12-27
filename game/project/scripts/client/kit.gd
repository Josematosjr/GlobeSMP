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
static func clear(n: Node) -> void: for c in n.get_children(): c.queue_free()
static func money(n: int) -> String: return Data.rules.currency.symbol + " " + commas(n)
static func commas(n: int) -> String:
	var s := str(absi(n))
	var o := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0: o += ","
		o += s[i]
	return ("-" if n < 0 else "") + o
