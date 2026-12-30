class_name PadArt
extends RefCounted
## Pictures of controller buttons in the style of the controller in the player's hands: Xbox, PlayStation or Nintendo.
## Names go by place, not by letter: a is the lowest of the four, b the right one, x the left one, y the top one.

const FAMILIES := ["xbox", "playstation", "nintendo"]
const BUTTONS := ["a", "b", "x", "y", "lb", "rb", "lt", "rt", "l3", "r3", "up", "down", "left", "right", "start", "back",
	"ls", "rs", "ls_up", "ls_down", "ls_left", "ls_right", "rs_up", "rs_down", "rs_left", "rs_right", "wheel", "sides"]
const LETTERS := {"xbox": {"a": "A", "b": "B", "x": "X", "y": "Y", "lb": "LB", "rb": "RB", "lt": "LT", "rt": "RT"},
	"playstation": {"a": "Cross", "b": "Circle", "x": "Square", "y": "Triangle", "lb": "L1", "rb": "R1", "lt": "L2", "rt": "R2"},
	"nintendo": {"a": "B", "b": "A", "x": "Y", "y": "X", "lb": "L", "rb": "R", "lt": "ZL", "rt": "ZR"}}
const INKS := {"xbox": {"a": Color("7ddc6a"), "b": Color("ff6f64"), "x": Color("58b4ff"), "y": Color("ffd257")},
	"playstation": {"a": Color("8ab8ff"), "b": Color("ff7d7d"), "x": Color("f59ad6"), "y": Color("66e3bd")}}
const DARK := Color(0.09, 0.12, 0.21)
const EDGE := Color(0.5, 0.6, 0.8)
const LIGHT := Color(0.94, 0.96, 1.0)

## The name in words, for texts that can't hold pictures.
static func title(b: String, family: String) -> String:
	if LETTERS[family].has(b): return LETTERS[family][b]
	return {"l3": "press the left stick", "r3": "press the right stick", "up": "D-pad up", "down": "D-pad down", "left": "D-pad left", "right": "D-pad right", "wheel": "D-pad up", "sides": "D-pad left and right",
		"start": {"xbox": "Menu", "playstation": "Options", "nintendo": "Plus"}[family], "back": {"xbox": "View", "playstation": "Create", "nintendo": "Minus"}[family]}.get(b, "left stick" if b.begins_with("ls") else "right stick")

static func width(b: String, h: float) -> float: return h * (1.34 if b in ["lb", "rb", "lt", "rt"] else 1.0)

static func draw(on: CanvasItem, p: Vector2, b: String, h: float, family: String, alpha := 1.0) -> float:
	var w := width(b, h)
	var m := p + Vector2(w, h) / 2
	var light := Color(LIGHT, alpha)
	match b:
		"a", "b", "x", "y":
			var ink := Color(INKS.get(family, {}).get(b, LIGHT), alpha)
			_disc(on, m, h * 0.5, alpha)
			if family == "playstation": _shape(on, m, b, h * 0.24, ink)
			else: _word(on, m, LETTERS[family][b], h * 0.66, ink)
		"lb", "rb", "lt", "rt":
			var s := _box(alpha, h * 0.2)
			if b in ["lt", "rt"]: # triggers are round at the top
				s.corner_radius_top_left = int(h * 0.5)
				s.corner_radius_top_right = int(h * 0.5)
			on.draw_style_box(s, Rect2(p + Vector2(0, h * 0.06), Vector2(w, h * 0.88)))
			_word(on, m + Vector2(0, h * 0.02), LETTERS[family][b], h * 0.5, light)
		"up", "down", "left", "right", "wheel", "sides":
			var arm := h * 0.32
			for r in [Rect2(m - Vector2(arm / 2, h / 2), Vector2(arm, h)), Rect2(m - Vector2(h / 2, arm / 2), Vector2(h, arm))]:
				on.draw_rect(r.grow(0.7), Color(EDGE, alpha))
			for r in [Rect2(m - Vector2(arm / 2, h / 2), Vector2(arm, h)), Rect2(m - Vector2(h / 2, arm / 2), Vector2(h, arm))]:
				on.draw_rect(r.grow(-0.7), Color(DARK, alpha))
			for d: Vector2 in {"down": [Vector2.DOWN], "left": [Vector2.LEFT], "right": [Vector2.RIGHT], "sides": [Vector2.LEFT, Vector2.RIGHT]}.get(b, [Vector2.UP]):
				on.draw_rect(Rect2(m + d * h * 0.33 - Vector2.ONE * arm * 0.5, Vector2.ONE * arm).grow(-1.0), Color(0.36, 0.88, 1.0, alpha))
		"start", "back": _small(on, m, b, h, family, alpha)
		_: # sticks
			var click := b in ["l3", "r3"]
			_disc(on, m, h * (0.36 if not click else 0.44), alpha)
			_word(on, m, "L" if b[0] == "l" else "R", h * 0.46, light)
			var cyan := Color(0.36, 0.88, 1.0, alpha)
			if click: # an arrow from above: push it in
				on.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -h * 0.26), m + Vector2(-h * 0.2, -h * 0.52), m + Vector2(h * 0.2, -h * 0.52)]), cyan)
			else:
				for q in [["up", Vector2.UP], ["down", Vector2.DOWN], ["left", Vector2.LEFT], ["right", Vector2.RIGHT]]:
					if b.contains("_") and not b.ends_with(q[0]): continue
					var o: Vector2 = q[1]
					on.draw_colored_polygon(PackedVector2Array([m + o * h * 0.54, m + o * h * 0.39 + o.orthogonal() * h * 0.15, m + o * h * 0.39 - o.orthogonal() * h * 0.15]), cyan)
	return w

static func _box(alpha: float, r: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(DARK, alpha)
	s.border_color = Color(EDGE, alpha)
	s.set_border_width_all(1)
	s.set_corner_radius_all(int(r))
	s.anti_aliasing_size = 0.6
	return s

static func _disc(on: CanvasItem, m: Vector2, r: float, alpha: float) -> void:
	on.draw_circle(m, r, Color(EDGE, alpha), true, -1, true)
	on.draw_circle(m, r - 1.2, Color(DARK, alpha), true, -1, true)

static func _word(on: CanvasItem, m: Vector2, t: String, px: float, c: Color) -> void:
	var f := Kit.bold()
	var fs := int(px)
	var w := f.get_string_size(Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	on.draw_string(f, m + Vector2(-w / 2, (f.get_ascent(fs) - f.get_descent(fs)) / 2), Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)

static func _shape(on: CanvasItem, m: Vector2, b: String, r: float, c: Color) -> void:
	var w := maxf(1.6, r * 0.34)
	match b:
		"a":
			on.draw_line(m - Vector2(r, r), m + Vector2(r, r), c, w, true)
			on.draw_line(m - Vector2(r, -r), m + Vector2(r, -r), c, w, true)
		"b": on.draw_arc(m, r * 1.08, 0, TAU, 28, c, w, true)
		"x": on.draw_rect(Rect2(m - Vector2(r, r) * 0.95, Vector2(r, r) * 1.9), c, false, w)
		"y":
			var t := PackedVector2Array()
			for i in 4: t.append(m + Vector2(0, r * 0.12) + Vector2.UP.rotated(i * TAU / 3) * r * 1.2)
			on.draw_polyline(t, c, w, true)

static func _small(on: CanvasItem, m: Vector2, b: String, h: float, family: String, alpha: float) -> void:
	var c := Color(LIGHT, alpha)
	var r := h * 0.2
	if family == "playstation": # small pills with a mark above
		var pill := Rect2(m - Vector2(h * 0.17, h * 0.22), Vector2(h * 0.34, h * 0.66))
		on.draw_style_box(_box(alpha, h * 0.17), pill)
		if b == "start": for i in 3: on.draw_line(m + Vector2(-h * 0.2, -h * (0.5 - i * 0.09)), m + Vector2(h * 0.2, -h * (0.5 - i * 0.09)), c, 1.2)
		else: for i in 3: on.draw_line(m + Vector2(0, -h * 0.28).rotated(0.0) + Vector2((i - 1) * h * 0.1, 0), m + Vector2((i - 1) * h * 0.24, -h * 0.5), c, 1.3, true)
		return
	_disc(on, m, h * 0.46, alpha)
	if family == "nintendo":
		on.draw_line(m - Vector2(r, 0), m + Vector2(r, 0), c, h * 0.12)
		if b == "start": on.draw_line(m - Vector2(0, r), m + Vector2(0, r), c, h * 0.12)
	elif b == "start": for i in 3: on.draw_line(m + Vector2(-r, (i - 1) * h * 0.14), m + Vector2(r, (i - 1) * h * 0.14), c, maxf(1.4, h * 0.07))
	else:
		on.draw_rect(Rect2(m + Vector2(-r * 0.4, -r * 0.35), Vector2(r * 1.4, r * 1.2)), c, false, 1.3)
		on.draw_rect(Rect2(m + Vector2(-r * 1.1, -r * 0.95), Vector2(r * 1.4, r * 1.2)), Color(DARK, alpha))
		on.draw_rect(Rect2(m + Vector2(-r * 1.1, -r * 0.95), Vector2(r * 1.4, r * 1.2)), c, false, 1.3)
