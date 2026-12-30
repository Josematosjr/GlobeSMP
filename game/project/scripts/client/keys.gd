class_name Keys
extends RefCounted
## Pictures of keyboard keys and mouse buttons. In any text, [key:F] becomes the picture of that key, or of the button
## of the controller that does the same (Controls.words).

const WIDE := {"Space": 2.6, "Shift": 1.9, "Ctrl": 1.6, "Tab": 1.6, "Esc": 1.45, "Enter": 1.8, "F10": 1.35, "F11": 1.35}
const MOUSE := ["LMB", "RMB", "MMB", "Wheel", "Mouse"]

## While a controller is used no key is ever drawn, whoever asks: its buttons are, or nothing.
static func _buttons(key: String) -> Array: return Controls.buttons(key)

static func width(key: String, h: float) -> float:
	if key.begins_with("pad:"): return PadArt.width(key.substr(4), h)
	if Controls.pad: return _buttons(key).reduce(func(w, b): return w + PadArt.width(b, h), 0.0)
	if key in MOUSE: return h * 0.78
	return h * WIDE.get(key, 1.0 if key.length() < 2 else 1.25)

## Draws one key with its top left corner at `p` and returns its width.
static func draw(on: CanvasItem, p: Vector2, key: String, h: float, alpha := 1.0) -> float:
	if key.begins_with("pad:"): return PadArt.draw(on, p, key.substr(4), h, Controls.family, alpha)
	var w := width(key, h)
	if Controls.pad:
		for b in _buttons(key): p.x += PadArt.draw(on, p, b, h, Controls.family, alpha)
		return w
	if key in MOUSE:
		_mouse(on, Rect2(p, Vector2(w, h)), key, alpha)
		return w
	var lip := maxf(2.0, h * 0.13)
	on.draw_style_box(_box(Color(0.42, 0.5, 0.66, alpha), h * 0.2), Rect2(p, Vector2(w, h)))
	on.draw_style_box(_box(Color(0.93, 0.95, 1.0, alpha), h * 0.2), Rect2(p, Vector2(w, h - lip)))
	var c := Color(0.05, 0.08, 0.17, alpha)
	var m := p + Vector2(w, h - lip) / 2
	if key in ["Up", "Down", "Left", "Right"]:
		var a: float = {"Up": 0.0, "Right": PI / 2, "Down": PI, "Left": -PI / 2}[key]
		var s := h * 0.22
		on.draw_colored_polygon([m + Vector2(0, -s).rotated(a), m + Vector2(s, s * 0.7).rotated(a), m + Vector2(-s, s * 0.7).rotated(a)], c)
		return w
	var f := Kit.bold()
	var fs := int(h * (0.58 if key.length() < 2 else 0.46))
	var tw := f.get_string_size(Words.say(key), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	on.draw_string(f, m + Vector2(-tw / 2, (f.get_ascent(fs) - f.get_descent(fs)) / 2), Words.say(key), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
	return w

static func _box(c: Color, r: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(int(r))
	return s

static func _mouse(on: CanvasItem, r: Rect2, key: String, alpha: float) -> void:
	var w := r.size.x
	var body := _box(Color(0.93, 0.95, 1.0, alpha), w * 0.46)
	on.draw_style_box(body, r)
	var dark := Color(0.05, 0.08, 0.17, alpha)
	var hot := Color(0.31, 0.66, 1.0, alpha)
	var top := r.size.y * 0.44
	if key in ["LMB", "RMB"]:
		var b := StyleBoxFlat.new()
		b.bg_color = hot
		if key == "LMB": b.corner_radius_top_left = int(w * 0.42)
		else: b.corner_radius_top_right = int(w * 0.42)
		on.draw_style_box(b, Rect2(r.position + Vector2(1.5 if key == "LMB" else w / 2 + 0.5, 1.5), Vector2(w / 2 - 2, top - 1.5)))
	on.draw_line(r.position + Vector2(w / 2, 1), r.position + Vector2(w / 2, top), dark, 1.2)
	on.draw_line(r.position + Vector2(1, top), r.position + Vector2(w - 1, top), dark, 1.2)
	on.draw_style_box(_box(hot if key in ["Wheel", "MMB"] else dark, 2), Rect2(r.position + Vector2(w / 2 - 2, top * 0.3), Vector2(4, top * 0.52)))

## A text split into words and keys: [[is_key, text, spaces before]...]
static func parse(t: String) -> Array:
	var out := []
	for part in t.split("\n"):
		if not out.is_empty(): out.append([2, "", 0])
		var i := 0
		var gap := 0
		while i < part.length():
			if part.substr(i, 5) in ["[key:", "[pad:"]:
				var e := part.find("]", i)
				out.append([1, part.substr(i + (5 if part[i + 1] == "k" else 1), e - i - (5 if part[i + 1] == "k" else 1)), gap])
				i = e + 1
				gap = 0
			elif part[i] == " ":
				gap += 1
				i += 1
			else:
				var j := i
				while j < part.length() and part[j] != " " and not part.substr(j, 5) in ["[key:", "[pad:"]: j += 1
				out.append([0, part.substr(i, j - i), gap])
				gap = 0
				i = j
	return out
static func plain(t: String) -> String:
	return Controls.plain(t)
