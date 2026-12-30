class_name OrbitCard
extends RefCounted
## Draws the cards of Orbit: a world in the middle, its number in the corners. Every world has its own colour and its
## own drawing, so they can be told apart without seeing colours. Cards are 100 x 146 before scaling.

const SIZE := Vector2(100, 146)
const COLORS := [Color("#35B76A"), Color("#F39A32"), Color("#E0483E"), Color("#4DB4FF"), Color("#8B5CF6")]
const DEEP := [Color("#0E4A36"), Color("#7A3410"), Color("#5A1020"), Color("#143C7C"), Color("#1C1440")]
static var _box := {}

static func _style(k: String, bg: Color, border: Color, w: int, r: int, shadow := 0) -> StyleBoxFlat:
	if not _box.has(k):
		var s := StyleBoxFlat.new()
		s.bg_color = bg
		s.border_color = border
		s.set_border_width_all(w)
		s.set_corner_radius_all(r)
		s.anti_aliasing = true
		if shadow:
			s.shadow_color = Color(0, 0, 0, 0.35)
			s.shadow_size = shadow
			s.shadow_offset = Vector2(0, 3)
		_box[k] = s
	return _box[k]

## card -1 is a back. glow: how strongly its edge shines, dim: how dark it is.
static func draw(on: CanvasItem, at: Vector2, scale := 1.0, card := -1, turn := 0.0, glow := 0.0, dim := 0.0) -> void:
	on.draw_set_transform(at, turn, Vector2(scale, scale))
	var r := Rect2(-SIZE / 2, SIZE)
	if glow > 0.0: on.draw_style_box(_style("glow%d" % int(glow * 10), Color(0.36, 0.88, 1.0, 0.25 * glow), Color(0.36, 0.88, 1.0, glow), 3, 15), r.grow(6))
	if card < 0: _back(on, r)
	else: _front(on, r, card)
	if dim > 0.0: on.draw_style_box(_style("dim%d" % int(dim * 10), Color(0.02, 0.03, 0.08, dim), Color.TRANSPARENT, 0, 11), r)
	on.draw_set_transform(Vector2.ZERO)

static func _back(on: CanvasItem, r: Rect2) -> void:
	on.draw_style_box(_style("back", Color("#131C46"), Color("#C9D6F5"), 4, 11, 5), r)
	for i in 3: on.draw_arc(Vector2.ZERO, 15.0 + i * 11.0, 0, TAU, 40, Color(0.36, 0.6, 1.0, 0.65 - i * 0.15), 1.6, true)
	on.draw_circle(Vector2.ZERO, 8, Color("#FFC46B"), true, -1, true)
	for i in 3: on.draw_circle(Vector2.from_angle(i * 2.3 + 0.7) * (15.0 + i * 11.0), 3.4 + i * 0.6, COLORS[[3, 0, 2][i]], true, -1, true)
	for p in [Vector2(-34, -56), Vector2(30, -50), Vector2(-26, 54), Vector2(36, 58), Vector2(8, -62), Vector2(-38, 20)]: on.draw_circle(p, 1.3, Color(1, 1, 1, 0.6))

static func _front(on: CanvasItem, r: Rect2, card: int) -> void:
	var w := Orbit.of(card)
	var k := Orbit.kind(card)
	on.draw_style_box(_style("front%d" % w, DEEP[w], Color("#EEF3FF"), 5, 11, 5), r)
	on.draw_style_box(_style("in%d" % w, Color(COLORS[w], 0.32), Color(COLORS[w], 0.9), 2, 7), r.grow(-8))
	for p in [Vector2(-30, 38), Vector2(26, -42), Vector2(-14, 50), Vector2(34, 30), Vector2(-34, -20)]: on.draw_circle(p, 1.2, Color(1, 1, 1, 0.5))
	if k < 10: planet(on, w, Vector2.ZERO, 31.0)
	else: _sign(on, w, k)
	var t: String = str(k) if k < 10 else {Orbit.GRAVITY: "+2", Orbit.COLLAPSE: "+3", Orbit.METEOR: "+1"}.get(k, "")
	var f := Kit.bold()
	if k < 10: _text(on, f, t, Vector2.ZERO, 44)
	if t != "":
		_text(on, f, t, Vector2(-31, -52), 20)
		_text(on, f, t, Vector2(31, 52), 20)
	else:
		for s in [-1.0, 1.0]: _mini(on, w, k, Vector2(31, 52) * s)

static func _text(on: CanvasItem, f: Font, t: String, at: Vector2, size: int) -> void:
	var w := f.get_string_size(Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := at + Vector2(-w / 2, size * 0.36)
	on.draw_string_outline(f, p, Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(4, size / 5), Color(0.02, 0.03, 0.1, 0.85))
	on.draw_string(f, p, Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color.WHITE)

static func _blob(on: CanvasItem, at: Vector2, r: float, col: Color, seed_: float, squash := 0.7) -> void:
	var p := PackedVector2Array()
	for i in 14:
		var a := i * TAU / 14
		p.append(at + Vector2(cos(a), sin(a) * squash) * r * (0.8 + 0.25 * sin(a * 3.0 + seed_) + 0.1 * cos(a * 5.0 + seed_ * 2.0)))
	on.draw_colored_polygon(p, col)

## One of the four worlds as a ball.
static func planet(on: CanvasItem, w: int, at: Vector2, r: float) -> void:
	var u := r / 31.0
	on.draw_circle(at, r + 3 * u, Color(COLORS[w].lightened(0.3), 0.35), true, -1, true)
	match w:
		0: # seas and land
			on.draw_circle(at, r, Color("#2C7FE0"), true, -1, true)
			_blob(on, at + Vector2(-9, -9) * u, 13 * u, Color("#48BD62"), 1.0)
			_blob(on, at + Vector2(12, 7) * u, 11 * u, Color("#3FAE58"), 2.4, 0.9)
			_blob(on, at + Vector2(-10, 17) * u, 6 * u, Color("#5DCB72"), 4.0)
			_blob(on, at + Vector2(3, -26) * u, 7 * u, Color("#F2F8FF"), 0.4, 0.35)
		1: # bands and two moons
			on.draw_circle(at, r, Color("#F0A04B"), true, -1, true)
			for i in 4:
				var y := (-18.0 + i * 12.0) * u
				var x := sqrt(maxf(0.0, r * r - y * y)) * 0.97
				on.draw_line(at + Vector2(-x, y), at + Vector2(x, y), [Color("#D9762F"), Color("#FFC67A"), Color("#C9622A"), Color("#F8B561")][i], 5 * u, true)
			on.draw_circle(at + Vector2(33, -20) * u, 5 * u, Color("#FFE2B8"), true, -1, true)
			on.draw_circle(at + Vector2(-35, 17) * u, 3.6 * u, Color("#E9C6A0"), true, -1, true)
		2: # dark crust with glowing cracks
			on.draw_circle(at, r, Color("#6A2028"), true, -1, true)
			for l in [[Vector2(-26, -6), Vector2(-12, -12), Vector2(-2, -3), Vector2(10, -14), Vector2(22, -17)], [Vector2(-2, -3), Vector2(4, 10), Vector2(-4, 24)], [Vector2(4, 10), Vector2(18, 8), Vector2(28, 12)], [Vector2(-22, 14), Vector2(-12, 12), Vector2(-4, 24)]]:
				var p := PackedVector2Array()
				for q in l: p.append(at + q * u)
				on.draw_polyline(p, Color("#FF5A2E"), 5 * u, true)
				on.draw_polyline(p, Color("#FFD27A"), 2 * u, true)
		3: # ice with long cracks and a ring
			on.draw_circle(at, r, Color("#A9DEFF"), true, -1, true)
			_blob(on, at + Vector2(-8, -12) * u, 12 * u, Color("#D9F2FF"), 2.0)
			_blob(on, at + Vector2(10, 14) * u, 12 * u, Color("#7FC4F5"), 3.0)
			for l in [[Vector2(-24, 4), Vector2(-6, 2), Vector2(8, 10), Vector2(24, 6)], [Vector2(-4, -26), Vector2(2, -10), Vector2(-6, 2)]]:
				var p := PackedVector2Array()
				for q in l: p.append(at + q * u)
				on.draw_polyline(p, Color("#4C97D8"), 2.2 * u, true)
	# shade on the lower right, light on the upper left
	on.draw_arc(at, r - 3 * u, -0.5, 1.9, 24, Color(0.02, 0.02, 0.12, 0.28), 6 * u, true)
	on.draw_arc(at, r - 4 * u, PI + 0.2, PI + 1.3, 16, Color(1, 1, 1, 0.45), 3 * u, true)

static func _arrow(on: CanvasItem, from: float, to: float, r: float, col: Color, w: float, at := Vector2.ZERO) -> void:
	on.draw_arc(at, r, from, to, 20, col, w, true)
	var e := at + Vector2.from_angle(to) * r
	var d := Vector2.from_angle(to + PI / 2 * signf(to - from))
	on.draw_colored_polygon(PackedVector2Array([e + d * w * 2.0, e + d.orthogonal() * w * 1.5, e - d.orthogonal() * w * 1.5]), col)

static func _sign(on: CanvasItem, w: int, k: int) -> void:
	match k:
		Orbit.ECLIPSE:
			for i in 12: on.draw_line(Vector2.from_angle(i * TAU / 12) * 30, Vector2.from_angle(i * TAU / 12) * (38 + 4 * (i % 2)), Color("#FFE2A0"), 3, true)
			on.draw_circle(Vector2.ZERO, 30, Color("#FFD27A"), true, -1, true)
			on.draw_circle(Vector2(3, 1), 27, Color(DEEP[w].darkened(0.45)), true, -1, true)
			on.draw_arc(Vector2(3, 1), 26, 0, TAU, 40, COLORS[w], 2, true)
		Orbit.RETROGRADE:
			planet(on, w, Vector2.ZERO, 15)
			for a in [0.0, PI]: _arrow(on, a + 2.4, a - 0.1, 31, Color.WHITE, 5)
		Orbit.GRAVITY:
			for i in 3: on.draw_arc(Vector2.ZERO, 22.0 + i * 8, 0, TAU, 40, Color(1, 1, 1, 0.75 - i * 0.2), 2.5, true)
			planet(on, w, Vector2.ZERO, 16)
			for i in 2: _down(on, Vector2(-16 + i * 32, -30))
		Orbit.METEOR:
			on.draw_colored_polygon(PackedVector2Array([Vector2(34, -44), Vector2(6, 22), Vector2(-20, 2)]), Color("#FFB04A"))
			on.draw_colored_polygon(PackedVector2Array([Vector2(24, -32), Vector2(2, 18), Vector2(-12, 6)]), Color("#FFE9A8"))
			planet(on, w, Vector2(-9, 14), 16)
		Orbit.WORMHOLE:
			for i in 4:
				var p := PackedVector2Array()
				for s in 18:
					var q := s / 17.0
					p.append(Vector2.from_angle(i * PI / 2 + q * 3.4) * lerpf(36, 5, q))
				on.draw_polyline(p, COLORS[i], 9, true)
				on.draw_polyline(p, COLORS[i].lightened(0.4), 3, true)
			on.draw_circle(Vector2.ZERO, 8, Color.WHITE, true, -1, true)
		Orbit.COLLAPSE:
			for i in 4: on.draw_arc(Vector2.ZERO, 32, i * PI / 2 + 0.12, (i + 1) * PI / 2 - 0.12, 14, COLORS[i], 6, true)
			on.draw_arc(Vector2.ZERO, 24, 0, TAU, 40, Color("#FFD9A0"), 3, true)
			on.draw_line(Vector2(-42, 5), Vector2(42, -5), Color("#FFE9C8"), 3, true)
			on.draw_circle(Vector2.ZERO, 21, Color("#05060F"), true, -1, true)
	if k in [Orbit.GRAVITY, Orbit.COLLAPSE]: _text(on, Kit.bold(), "+2" if k == Orbit.GRAVITY else "+3", Vector2(0, 2), 24)

## A small sign without a card: "skip", "way" (the other way round), "world0" to "world3", "ready", "wait". r: its radius.
static func icon(on: CanvasItem, what: String, at: Vector2, r: float, col := Color.WHITE) -> void:
	if what.begins_with("world"): return planet(on, int(what[-1]), at, r)
	on.draw_circle(at, r * 1.08, Color(0.02, 0.03, 0.1, 0.8 * col.a), true, -1, true)
	match what:
		"skip": # the ring and the bar everybody knows, around a dark sun
			on.draw_circle(at, r * 0.52, Color(1.0, 0.82, 0.48, col.a), true, -1, true)
			on.draw_circle(at + Vector2(r, r * 0.4) * 0.07, r * 0.45, Color(0.05, 0.04, 0.14, col.a), true, -1, true)
			on.draw_arc(at, r * 0.86, 0, TAU, 48, Color(1.0, 0.36, 0.3, col.a), r * 0.17, true)
			on.draw_line(at + Vector2(-1, -1) * r * 0.6, at + Vector2(1, 1) * r * 0.6, Color(1.0, 0.36, 0.3, col.a), r * 0.17, true)
		"ready":
			on.draw_circle(at, r, Color(0.2, 0.68, 0.32, col.a), true, -1, true)
			on.draw_polyline(PackedVector2Array([at + Vector2(-0.45, 0.02) * r, at + Vector2(-0.12, 0.36) * r, at + Vector2(0.48, -0.36) * r]), col, r * 0.24, true)
		"wait":
			on.draw_arc(at, r * 0.92, 0, TAU, 40, Color(1.0, 0.65, 0.24, col.a), r * 0.14, true)
			for i in 3: on.draw_circle(at + Vector2((i - 1) * r * 0.42, 0), r * 0.14, Color(1.0, 0.65, 0.24, col.a), true, -1, true)
		"way": for a in [0.0, PI]: _arrow(on, a + 2.5, a + 0.35, r * 0.66, col, r * 0.17, at)

static func _down(on: CanvasItem, at: Vector2) -> void:
	on.draw_colored_polygon(PackedVector2Array([at + Vector2(-6, 0), at + Vector2(6, 0), at + Vector2(0, 9)]), Color.WHITE)

static func _mini(on: CanvasItem, w: int, k: int, at: Vector2) -> void:
	match k:
		Orbit.ECLIPSE:
			on.draw_circle(at, 8, Color("#FFD27A"), true, -1, true)
			on.draw_circle(at + Vector2(1.5, 0.5), 6.2, DEEP[w].darkened(0.45), true, -1, true)
		Orbit.RETROGRADE: for a in [0.0, PI]: _arrow(on, a + 2.4, a + 0.4, 7, Color.WHITE, 2.4, at)
		Orbit.WORMHOLE: for i in 4: on.draw_arc(at, 6, i * PI / 2, (i + 1) * PI / 2, 8, COLORS[i], 5, true)
