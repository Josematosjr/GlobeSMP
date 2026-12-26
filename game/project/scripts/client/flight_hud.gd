class_name FlightHud
extends Control
## The display over the picture while flying or driving: speed, height, course, what the ship is doing, and the keys.

const LINE := Color("5ce1ff")
const TEXT := Color("eaf0ff")
const WARM := Color("ffa63d")
const BACK := Color(0.04, 0.063, 0.14, 0.5)
var p
var _shown := 0.0
var _hint := 0.0
var _mode := ""
var _mode_t := 0.0

func setup(player) -> void:
	p = player
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.c.ui.hud.add_child(self)
	p.c.ui.hud.move_child(self, 0)
	visible = false

func step(dt: float) -> void:
	var on: bool = p.veh != "" and p.c.state == "play" and p.c.cine.mode == ""
	p.c.ui.flight.visible = false
	_shown = move_toward(_shown, 1.0 if on else 0.0, dt * 3.0)
	visible = _shown > 0
	if not visible: return
	if p.veh != "":
		var m := _status()
		if m != _mode:
			_mode = m
			_mode_t = 0.0
		_mode_t += dt
		var quiet: bool = p.since > 22.0 and not (p.veh_info().get("kind", "") == "ship" and p.flight.mode == Flight.GROUND)
		_hint = move_toward(_hint, 0.0 if quiet else 1.0, dt * 1.5)
	modulate.a = _shown
	queue_redraw()

func _status() -> String:
	if not p.pilot: return "PASSENGER"
	if p.veh_info().get("kind", "") != "ship": return ""
	var f: Flight = p.flight
	match f.mode:
		Flight.GROUND: return "LANDED"
		Flight.LIFT: return "LIFTING OFF"
		Flight.LAND: return "LANDING"
	if f.warned > 0.4: return "TERRAIN"
	if p.fx.warp > 0.35: return "WARP"
	if p.fx.heat > 0.3: return "ENTERING THE ATMOSPHERE" if p.vel.y < 0 else "LEAVING THE ATMOSPHERE"
	if f.boost > 0.3: return "BOOST"
	if p.cruise: return "HOLDING SPEED"
	if p.speed < 8 and p.view.body >= 0: return "HOVERING"
	return ""

func _keys() -> Array:
	if not p.pilot: return [["F", "Get out"], ["V", "View"]]
	match p.veh_info().get("kind", ""):
		"rover": return [["W S", "Drive"], ["A D", "Steer"], ["Shift", "Faster"], ["Space", "Jump"], ["V", "View"], ["F", "Get out"]]
		"submersible": return [["W S", "Drive"], ["A D", "Steer"], ["Space C", "Up, down"], ["Shift", "Faster"], ["V", "View"], ["F", "Get out"]]
	match p.flight.mode:
		Flight.GROUND: return [["Space", "Lift off"], ["V", "View"], ["F", "Get out"]]
		Flight.LIFT: return []
		Flight.LAND: return [["W", "Stop landing"]] if p.planet().get("kind", "") != "station" else []
	if p.view.body < 0: return [["W S", "Speed"], ["A D", "Turn"], ["Space C", "Up, down"], ["Q E", "Roll"], ["Shift", "Boost"], ["R", "Hold speed"], ["V", "View"]]
	return [["W S", "Speed"], ["A D", "Turn"], ["Space C", "Up, down"], ["Q E", "Sideways"], ["Shift", "Boost"], ["R", "Hold speed"], ["V", "View"], ["F", "Land"]]

func _word(at: Vector2, t: String, s: int, c: Color, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	var f := get_theme_default_font()
	draw_string_outline(f, at, t, al, w, s, 5, Color(0.02, 0.04, 0.1, 0.8 * c.a))
	draw_string(f, at, t, al, w, s, c)

func _draw() -> void:
	if p.veh == "" or not p.c.ents.ships.has(p.veh): return
	var m := size / 2
	var ship: bool = p.veh_info().get("kind", "ship") == "ship"
	var flying: bool = ship and p.flight.mode != Flight.GROUND
	var top: float = maxf(1.0, p.c.ents.ships[p.veh].get("top", 90.0))
	var full := clampf(absf(p.speed) / top, 0, 1)
	var wide := clampf(size.x * 0.21, 190.0, 330.0)
	var in_seat: bool = p.third == 0
	var y := m.y - 34.0 if in_seat else m.y + 10.0
	# speed on the left, height on the right, each with a bracket that fills
	var sp := absf(p.speed)
	var num := "%d" % sp if sp < 10000 else "%.1f" % (sp / 1000.0)
	_word(Vector2(m.x - wide - 190, y - 6), num + ("  m/s" if sp < 10000 else "  km/s"), 26, TEXT, HORIZONTAL_ALIGNMENT_RIGHT, 170)
	var hot: bool = ship and p.flight.boost > 0.3
	draw_rect(Rect2(m.x - wide - 140, y + 4, 120, 3), Color(LINE, 0.25))
	draw_rect(Rect2(m.x - wide - 20 - 120 * full, y + 4, 120 * full, 3), WARM if hot else LINE)
	var right := ""
	var part := 0.0
	var pl: Dictionary = p.planet()
	if p.view.body < 0:
		var near := Space.nearest(p.pos())
		right = Ui.dist_text(maxf(0, Space.altitude(near, p.pos())))
		_word(Vector2(m.x + wide + 20, y + 24), near.name, 14, Color(TEXT, 0.8))
	elif p.veh_info().get("kind", "") == "submersible":
		right = "%d m" % maxf(0, Space.SEA + 1 - p.l.y)
		_word(Vector2(m.x + wide + 20, y + 24), "Depth", 14, Color(TEXT, 0.8))
		part = clampf((Space.SEA + 1 - p.l.y) / 90.0, 0, 1)
	elif ship and pl.kind != "station":
		var h: float = p.flight.height
		right = Ui.dist_text(maxf(0, h)) if h < 9000 else "-"
		part = clampf(log(1.0 + maxf(0, h)) / log(6000.0), 0, 1)
		_word(Vector2(m.x + wide + 20, y + 24), "Height", 14, Color(TEXT, 0.8))
	if right != "":
		_word(Vector2(m.x + wide + 20, y - 6), right, 26, TEXT)
		draw_rect(Rect2(m.x + wide + 20, y + 4, 120, 3), Color(LINE, 0.25))
		draw_rect(Rect2(m.x + wide + 20, y + 4, 120 * part, 3), LINE)
	if flying:
		var r := wide * (0.86 if in_seat else 1.0)
		var o := Vector2(m.x, y)
		for s in [0.0, PI]:
			draw_arc(o, r, s - 0.2, s + 0.2, 16, Color(LINE, 0.55), 2.0, true)
			for e in [-0.2, 0.2]: draw_line(o + Vector2.from_angle(s + e) * r, o + Vector2.from_angle(s + e) * (r - 9), Color(LINE, 0.55), 2.0, true)
		_reticle()
	# what the ship is doing
	if _mode != "":
		var a := 1.0 if _mode in ["LANDING", "LIFTING OFF", "TERRAIN", "WARP"] or _mode.ends_with("ATMOSPHERE") else clampf(3.5 - _mode_t, 0.0, 1.0)
		var c := WARM if _mode in ["TERRAIN", "BOOST"] or _mode.ends_with("ATMOSPHERE") else TEXT
		if a > 0: _word(Vector2(m.x - 200, size.y * 0.2), _mode, 17, Color(c, a), HORIZONTAL_ALIGNMENT_CENTER, 400)
	if _hint > 0.01: _show_keys(_keys(), Vector2(m.x, size.y - 40) if not in_seat else Vector2(m.x, 34), _hint)

## A ring where the nose points, with a line that keeps level.
func _reticle() -> void:
	var cam: Camera3D = p.view.cam
	var f: Vector3 = Basis(p.flight.aim) * Vector3.FORWARD
	var at: Vector3 = p.l + Basis(p.q).y * Ships.spec(p.flight.item()).high * 0.5 + f * 400.0
	if cam.is_position_behind(at): return
	var o := cam.unproject_position(at)
	var in_seat: bool = p.third == 0
	var r := 34.0 if in_seat else 15.0
	var c := Color(LINE, 0.85 if in_seat else 0.6)
	for i in 4: draw_arc(o, r, i * PI / 2 + 0.22, (i + 1) * PI / 2 - 0.22, 10, c, 2.0, true)
	draw_circle(o, 2.0, c)
	if in_seat:
		for i in 4: draw_line(o + Vector2.from_angle(i * PI / 2) * (r - 6), o + Vector2.from_angle(i * PI / 2) * (r + 8), c, 2.0, true)
		if p.view.body >= 0:
			var d := Vector2.RIGHT.rotated(p.roll)
			for s in [-1.0, 1.0]: draw_line(o + d * s * 48, o + d * s * 92, Color(LINE, 0.5), 2.0, true)
	var s: Vector2 = p.flight.stick
	if s.length() > 0.05: draw_circle(o + Vector2(s.x, -s.y) * r * 1.4, 3.0, Color(WARM, 0.8))

## Key caps with a word beside each.
func _show_keys(list: Array, at: Vector2, a: float) -> void:
	if list.is_empty(): return
	var f := get_theme_default_font()
	var w := 0.0
	for k in list:
		for one in k[0].split(" "): w += maxf(24.0, f.get_string_size(one, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 14.0) + 3.0
		w += f.get_string_size(k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 24.0
	var x := at.x - w / 2
	draw_style_box(Kit.box(Color(BACK, BACK.a * a), 10), Rect2(x - 12, at.y - 19, w + 4, 38))
	for k in list:
		for one in k[0].split(" "):
			var tw := f.get_string_size(one, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			var kw := maxf(24.0, tw + 14.0)
			draw_style_box(Kit.box(Color(0.09, 0.13, 0.25, 0.95 * a), 5, 0, Color(0.31, 0.5, 0.85, a)), Rect2(x, at.y - 12, kw, 24))
			draw_string(f, Vector2(x + (kw - tw) / 2, at.y + 5), one, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(TEXT, a))
			x += kw + 3.0
		draw_string(f, Vector2(x + 4, at.y + 5), k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(TEXT, a * 0.9))
		x += f.get_string_size(k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 24.0
