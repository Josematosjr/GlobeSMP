class_name KeyText
extends Control
## A label that can hold pictures of keys: "Press [key:E] to open your bag".

var text := "": set = set_text
var px := 15
var color := Kit.TEXT
var align := HORIZONTAL_ALIGNMENT_LEFT
var when := "" ## the situation the keys are for, when that isn't the one now: "foot" for what an item says in the inventory
var wrap := false ## break lines at this control's width
var outline := 0
var parts := []
var said := "" ## the text with the keys or buttons it shows now
var rows := [] ## [first, last, width]
var line := 0.0

static func make(t: String, size_ := 15, c := Kit.TEXT, wrap_width := 0.0, outline_ := 0) -> KeyText:
	var k := KeyText.new()
	k.setup(t, size_, c, wrap_width, outline_)
	return k

func setup(t: String, size_ := 15, c := Kit.TEXT, wrap_width := 0.0, outline_ := 0) -> void:
	px = size_
	color = c
	outline = outline_
	wrap = wrap_width > 0
	custom_minimum_size.x = wrap_width
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	text = t

func set_text(t: String) -> void:
	if t == text and said != "": return
	text = t
	_read()

func _read() -> void:
	said = Controls.words(text, when)
	parts = Keys.parse(said)
	_flow()

## Another device is used, or its buttons mean something else now.
func again() -> void:
	if not (text.contains("[") or text.contains("<<")): return
	if Controls.words(text, when) != said: _read()
	queue_redraw() # the same button looks different on another controller

func _enter_tree() -> void:
	add_to_group("keytext")
	again()

func _notification(w: int) -> void:
	if w == NOTIFICATION_RESIZED: _flow()

func _font() -> Font: return get_theme_default_font()
func _w(p: Array) -> float:
	return Keys.width(p[1], px * 1.55) if p[0] == 1 else _font().get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

## The room before a word or picture. Three spaces in a text stand between two things one can do: more room there.
func _gap(i: int) -> float:
	var p: Array = parts[i]
	if int(p[2]) > 2: return px * 1.1
	return px * 0.32 if p[2] else (3.0 if p[0] == 1 and parts[i - 1][0] == 1 else 0.0)

func _flow() -> void:
	rows = []
	line = px * (1.75 if (said.contains("[key:") or said.contains("[pad:")) else 1.4)
	var room := maxf(size.x, custom_minimum_size.x) if wrap else INF
	var x := 0.0
	var first := 0
	for i in parts.size():
		var p: Array = parts[i]
		if p[0] == 2:
			rows.append([first, i, x])
			first = i + 1
			x = 0
			continue
		var w := _w(p)
		var gap := _gap(i) if i > first else 0.0
		if x + gap + w > room and i > first:
			rows.append([first, i, x])
			first = i
			x = w
		else: x += gap + w
	if first < parts.size(): rows.append([first, parts.size(), x])
	custom_minimum_size.y = rows.size() * line
	if not wrap and align == HORIZONTAL_ALIGNMENT_LEFT:
		custom_minimum_size.x = 0
		for r in rows: custom_minimum_size.x = maxf(custom_minimum_size.x, r[2])
	queue_redraw()

func _draw() -> void:
	var f := _font()
	for n in rows.size():
		var r: Array = rows[n]
		var x: float = {HORIZONTAL_ALIGNMENT_LEFT: 0.0, HORIZONTAL_ALIGNMENT_CENTER: (size.x - r[2]) / 2, HORIZONTAL_ALIGNMENT_RIGHT: size.x - r[2]}[align]
		var mid := (n + 0.5) * line
		for i in range(r[0], r[1]):
			var p: Array = parts[i]
			if i > r[0]: x += _gap(i)
			if p[0] == 1: x += Keys.draw(self, Vector2(x, mid - px * 0.775), p[1], px * 1.55)
			else:
				var at := Vector2(x, mid + (f.get_ascent(px) - f.get_descent(px)) / 2)
				if outline: draw_string_outline(f, at, p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, Color(0, 0, 0, 0.55))
				draw_string(f, at, p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
				x += _w(p)
