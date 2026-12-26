class_name Pop
extends Control
## A few square sparks that fly out from behind a picture on the screen: something was picked up or made.

const LONG := 0.5
var n := 6
var t := 0.0
var luck := randf() * TAU

static func at(picture: Control, count: int) -> void:
	var p := Pop.new()
	p.n = count
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	picture.add_child(p)

func _process(dt: float) -> void:
	t += dt / LONG
	if t >= 1.0: queue_free()
	else: queue_redraw()

func _draw() -> void:
	var far := (1.0 - pow(1.0 - t, 3.0)) * size.x * 1.5
	for i in n:
		var a := luck + TAU * i / n
		var s := roundf(size.x * (0.26 if i % 3 == 0 else 0.17) * minf(t / 0.15, 1.0) * (1.0 - smoothstep(0.45, 1.0, t)))
		var o := size * 0.5 + Vector2(cos(a), sin(a)) * far * (1.0 if i % 2 else 0.72)
		draw_rect(Rect2((o - Vector2(s, s) * 0.5).round(), Vector2(s, s)), Color("#ffe27a") if i % 2 else Color.WHITE)
