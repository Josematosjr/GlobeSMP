class_name GameTable
extends Control
## The screen of a group game that is drawn by hand: cards, votes, small jobs. It lies over a darkened world. Mouse and
## keys both work, and whatever is a hit() can be chosen with a controller as well: so everything one can do needs one.
## part_games.gd opens it with the Games screen, see GameView.table().

var c ## the client
var view: GameView
var hits: Array = [] ## [Rect2, Callable] for the mouse, filled again in every _draw()
var pulse := 0.0 ## seconds since it opened
var hint: KeyText ## the keys, at the bottom
var spots: Array[Control] = [] ## a place for each hit, for the pointer of a controller (pointer.gd)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	hint = Kit.keys("", 14, Kit.TEXT)
	hint.align = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -32
	hint.offset_bottom = -6
	var x: Button = c.ui._esc()
	add_child(x)
	x.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
	start()

func start() -> void: pass ## for each screen
func paint(_u: float) -> void: pass ## for each screen: draw everything
func keys() -> String: return "" ## for each screen: what the keys do now
func key(_k: Key) -> bool: return false ## for each screen

func _process(dt: float) -> void:
	pulse += dt
	var t := "" if Controls.pad else keys() # with a controller the line of pointer.gd stands there
	if hint.text != t: hint.text = t
	queue_redraw()

func _draw() -> void:
	hits.clear()
	paint(unit())
	_places.call_deferred()

func _places() -> void:
	var many := hits.size() if Controls.pad else 0
	while spots.size() < many:
		var p := Control.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.set_meta("pad", true)
		add_child(p)
		spots.append(p)
	for i in spots.size():
		spots[i].visible = i < many
		if i < many and spots[i].get_rect() != hits[i][0]:
			spots[i].position = hits[i][0].position
			spots[i].size = hits[i][0].size

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		for h in range(hits.size() - 1, -1, -1): if hits[h][0].has_point(e.position): return hits[h][1].call()

## Everything is drawn in units of a screen 900 high.
func unit() -> float: return clampf(size.y / 900.0, 0.6, 1.5)
func dark(a := 0.86) -> void: draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.018, 0.05, a))

func line(t: String, at: Vector2, px: int, col: Color, font: Font = null, middle := true) -> void:
	if font == null: font = Kit.bold()
	px = int(px * unit())
	var x := font.get_string_size(Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2 if middle else 0.0
	draw_string_outline(font, at + Vector2(-x, px * 0.36), Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Color(0.01, 0.02, 0.06, 0.9))
	draw_string(font, at + Vector2(-x, px * 0.36), Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

static var _boxes := {}
func box(r: Rect2, bg: Color, border := Color.TRANSPARENT, w := 0, radius := 8) -> void:
	var k := "%s%s%d,%d" % [bg.to_html(), border.to_html(), w, radius]
	if not _boxes.has(k):
		if _boxes.size() > 200: _boxes.clear()
		var s := StyleBoxFlat.new()
		s.bg_color = bg
		s.border_color = border
		s.set_border_width_all(w)
		s.set_corner_radius_all(radius)
		_boxes[k] = s
	draw_style_box(_boxes[k], r)

## Something that can be clicked. True: the mouse or the controller points at it.
func hit(r: Rect2, f: Callable) -> bool:
	hits.append([r, f])
	return r.has_point(Controls.mouse(self))

## A button with a text, at its middle.
func chip(at: Vector2, t: String, f: Callable, w := 150.0) -> void:
	var r := Rect2(at - Vector2(w, 40) * unit() / 2, Vector2(w, 40) * unit())
	var over := hit(r, f)
	box(r, Color("#17224A"), Kit.GLOW if over else Kit.LINE, 2 if over else 1)
	line(t, at, 15, Kit.TEXT)
