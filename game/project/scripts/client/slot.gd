class_name Slot
extends Control
## One item square. Click to pick up, click again to put down, right click for half or one, shift click to send across.

var ui
var index := -1
var ghost := "" ## icon shown faintly while empty
var small := false

func _init(u, i: int, size_ := 52.0) -> void:
	ui = u
	index = i
	custom_minimum_size = Vector2(size_, size_)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)

func item(): return ui.slot_item(index)

func _get_tooltip(_p: Vector2) -> String:
	var s = item()
	return "" if s == null else ui.describe(s[0], s[2])

func _draw() -> void:
	var s = item()
	var hot: bool = ui.carry.get("from", -1) == index
	var hover := Rect2(Vector2.ZERO, size).has_point(get_local_mouse_position()) and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
	draw_style_box(Kit.box(Kit.CARD_HI if hover else Color(0.02, 0.035, 0.09, 0.75), 4, 0, Kit.GLOW if hot or hover else Color(Kit.LINE, 0.6)), Rect2(Vector2.ZERO, size))
	paint(self, Rect2(Vector2.ZERO, size), s, 0.35 if hot else 1.0, ghost)

static func paint(on: Control, r: Rect2, s, alpha := 1.0, ghost_ := "") -> void:
	var pad := r.size.x * 0.14
	var side := minf(r.size.x, r.size.y) - pad * 2.0
	var inner := Rect2(r.get_center() - Vector2.ONE * side / 2, Vector2.ONE * side)
	on.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if s == null:
		if ghost_ != "": on.draw_texture_rect(Tex.icon(ghost_), inner, false, Color(1, 1, 1, 0.13))
		return
	on.draw_texture_rect(Tex.icon(s[0]), inner, false, Color(1, 1, 1, alpha))
	if s[1] > 1:
		var f := on.get_theme_default_font()
		var fs := int(r.size.x * 0.29)
		var t := str(s[1])
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var p := r.end - Vector2(w + 5, 5)
		on.draw_string_outline(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.75 * alpha))
		on.draw_string(f, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, alpha))
	var full := int(Data.item(s[0]).get("durability", 0))
	if full > 0 and s[2] < full:
		var k := float(s[2]) / full
		var b := Rect2(r.position + Vector2(pad, r.size.y - 7), Vector2(r.size.x - pad * 2, 3))
		on.draw_rect(b, Color(0, 0, 0, 0.6))
		on.draw_rect(Rect2(b.position, Vector2(b.size.x * k, 3)), Color.from_hsv(k * 0.33, 0.75, 0.95))

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		ui.slot_click(index, e.button_index == MOUSE_BUTTON_RIGHT, e.shift_pressed)
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not Rect2(Vector2.ZERO, size).grow(4).has_point(e.position): ui.slot_release(e.global_position)
