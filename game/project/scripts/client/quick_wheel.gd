class_name QuickWheel
extends Control
## Everything without a button of its own, in a ring around the middle of the screen: hold the D-pad up, push the right
## stick towards one and let go. A short press keeps the ring open, then A chooses and B closes it.
## It fills itself from the rows of controls.json with "pad": "wheel" and from the screens of the parts.

var k: Controls
var open := false
var items: Array = [] ## [name, key]
var on := -1
var began := 0.0
var fixed := false ## stays open without holding
var show := 0.0

func setup(controls: Controls) -> void:
	k = controls
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false

func list() -> Array:
	var out := []
	for r in Controls.rows:
		if r.when != Controls.at or r.pad != "wheel" or (r.get("admin", false) and k.c.role != "admin"): continue
		if r.key == "F3" and not k.c.part("guide").can(): continue
		if r.key == "O" and not Controls._screen_key("O"): continue
		out.append([r.name, r.code])
	for q in k.c.ui.more.values():
		var key := int(q.get("key", 0))
		if key != 0 and not out.any(func(o): return o[1] == key) and Controls.row_of(OS.get_keycode_string(key)).is_empty(): out.append([q.tab[1] if q.has("tab") else OS.get_keycode_string(key), key])
	return out

func show_now() -> void:
	items = list()
	if items.is_empty(): return
	open = true
	fixed = false
	on = -1
	began = k.c.now
	k.c.sfx.play("click", -16, 1.2)

func close() -> void: open = false

## The names in the ring, and choosing one by name.
func names() -> Array: return items.map(func(i): return i[0])
func point(name_: String) -> void: on = names().find(name_)

## True when the press was for the ring.
func button(b: String) -> bool:
	if not open: return false
	match Controls.swapped(b, "menu"):
		"a": _go()
		"b", "up", "start", "back": close()
		"left", "right", "down": on = posmod(on + (1 if b != "left" else -1), items.size())
	return true

func released(b: String) -> void:
	if not open or b != "up" or fixed: return
	if on >= 0: _go()
	elif k.c.now - began < 0.35: fixed = true
	else: close()

func _go() -> void:
	close()
	if on < 0: return
	k.c.sfx.play("click", -12)
	Controls.tap(items[on][1])

## Places left and right of the middle, never above each other.
func _place(i: int) -> Vector2:
	var right := (items.size() + 1) / 2
	var side := 1.0 if i < right else -1.0
	var n := right if i < right else items.size() - right
	var j := i if i < right else n - 1 - (i - right)
	var y := (j - (n - 1) / 2.0) * 46.0
	return Vector2(side * (110.0 + 60.0 * sqrt(maxf(0.0, 1.0 - pow(y / 190.0, 2.0)))), y)

func step(dt: float) -> void:
	show = move_toward(show, 1.0 if open else 0.0, dt * 9.0)
	visible = show > 0.0
	if not visible: return
	if open:
		var v := k.stick("rs")
		if v.length() < 0.5 and fixed: v = k.stick("ls")
		if v.length() > 0.5:
			var best := -2.0
			var was := on
			for i in items.size():
				var fit := _place(i).normalized().dot(v.normalized())
				if fit > best:
					best = fit
					on = i
			if was != on: k.c.sfx.play("click", -20, 1.4)
	queue_redraw()

func _draw() -> void:
	var m := size / 2
	var f := get_theme_default_font()
	draw_circle(m, 74, Color(Kit.BG, 0.8 * show), true, -1, true)
	draw_arc(m, 74, 0, TAU, 64, Color(Kit.LINE, show), 1.5, true)
	for i in items.size():
		var p := m + _place(i) * lerpf(0.75, 1.0, show)
		var chosen := i == on
		var t: String = items[i][0]
		var w := f.get_string_size(Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 26
		var right := p.x > m.x
		var r := Rect2(Vector2(p.x if right else p.x - w, p.y - 18), Vector2(w, 36))
		draw_style_box(Kit.box(Color(0.12, 0.36, 0.78, show) if chosen else Color(Kit.BG, 0.88 * show), 5, 0, Color(Kit.GLOW if chosen else Kit.LINE, show)), r)
		draw_string(f, r.position + Vector2(13, 23), Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Color.WHITE if chosen else Kit.TEXT, show))
		if chosen: draw_line(m + _place(i).normalized() * 30, m + _place(i).normalized() * 66, Color(Kit.GLOW, show), 4.0, true)
	draw_circle(m, 5, Color(Kit.GLOW, show), true, -1, true)
	if fixed:
		var y := m.y + 92 + ceilf(items.size() / 4.0) * 46.0
		var x := m.x - 86
		x += PadArt.draw(self, Vector2(x, y), Controls.swapped("a", "menu"), 24, Controls.family, show) + 6
		draw_string(f, Vector2(x, y + 18), Words.say("Choose"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Kit.TEXT, show))
		x += 66
		x += PadArt.draw(self, Vector2(x, y), Controls.swapped("b", "menu"), 24, Controls.family, show) + 6
		draw_string(f, Vector2(x, y + 18), Words.say("Close"), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(Kit.TEXT, show))
