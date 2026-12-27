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
var _tip: KeyText ## one sentence about what comes next, see _next()
var _tip_t := 0.0

func setup(player) -> void:
	p = player
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.c.ui.hud.add_child(self)
	p.c.ui.hud.move_child(self, 0)
	visible = false
	_tip = KeyText.make("", 16, TEXT, 0, 6)
	_tip.align = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_tip)
	_tip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_tip.offset_top = -46
	_tip.offset_bottom = -14

func step(dt: float) -> void:
	var on: bool = p.veh != "" and not p.on_deck and p.c.state == "play" and p.c.cine.mode == ""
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
	var t := _next() if p.veh != "" else ""
	if t != _tip.text:
		if t != "": _tip.text = t
		if t != "" or _tip_t < TIP: _tip_t = 0.0 if t != "" else TIP
	_tip_t += dt
	_tip.modulate.a = clampf(minf(_tip_t * 4.0, TIP - _tip_t), 0.0, 1.0)
	modulate.a = _shown
	queue_redraw()

const TIP := 12.0 ## seconds a sentence stays
## What a pilot does next, for whoever flies for the first time. The list in the corner has all the keys.
func _next() -> String:
	if not p.pilot or p.flight.guest or p.veh_info().get("kind", "") != "ship" or p.c.part("games").view: return ""
	var f: Flight = p.flight
	match f.mode:
		Flight.GROUND: return "[key:Space] Lift off"
		Flight.LAND, Flight.LIFT: return ""
	if f.auto.on or f.auto.holding: return ""
	if p.view.body < 0: return "Aim at a world or the station and hold [key:R] to fly there"
	if p.planet().get("kind", "") == "station": return ""
	if absf(p.speed) < 12.0: return "[key:W] Fly   <<Move the mouse to steer||[pad:ls] Steer>>   [key:F] Land" if f.height > 12.0 else "[key:W] Fly   <<Move the mouse to steer||[pad:ls] Steer>>"
	if f.height < 170.0: return "Slow down with [key:S], then [key:F] lands" if p.since > 25.0 else ""
	return "Nose up and [key:Shift] take you to space" if p.l.y > 260.0 and p.vel.y > 4.0 else ""

func _status() -> String:
	if not p.pilot: return "PASSENGER"
	if p.veh_info().get("kind", "") != "ship": return ""
	var f: Flight = p.flight
	match f.mode:
		Flight.GROUND: return "LANDED"
		Flight.LIFT: return "LIFTING OFF"
		Flight.LAND: return "LANDING"
	if f.auto.on: return ("ARRIVING AT " if f.auto.stopping else "FLYING " if f.auto.to == Autopilot.HOME else "FLYING TO ") + f.auto.title(f.auto.to).to_upper()
	if f.auto.holding: return "LOCKING ON" if f.auto.seen != "" else "AIM AT A PLANET, A MOON, THE STATION OR HOME TO FLY THERE"
	if f.warned > 0.4: return "TERRAIN"
	if p.fx.warp > 0.35: return "WARP"
	if p.fx.heat > 0.3: return "ENTERING THE ATMOSPHERE" if p.vel.y < 0 else "LEAVING THE ATMOSPHERE"
	if f.boost > 0.3: return "BOOST"
	if p.cruise: return "HOLDING SPEED"
	if p.speed < 8 and p.view.body >= 0: return "HOVERING"
	return ""

func _room() -> Array: return [["Z", "Walk around"]] if Deck.has(p.c.ents.ships.get(p.veh, {}).get("item", "")) else []
## [[keys, what they do], ...] for this vehicle now. With a controller PadHints lists them.
func keys() -> Array:
	var game = p.c.part("games").view
	return game.driving(_usual()) if game else _usual()

func _usual() -> Array:
	if not p.pilot: return [["F", "Get out"], ["V", "View"]] + _room()
	if p.flight.guest: return [["V", "View"], ["Y", "Somewhere else"], ["F", "Get out" if p.flight.landed else "Land here"]] if p.view.body >= 0 else [["V", "View"], ["Y", "Somewhere else"]]
	match p.veh_info().get("kind", ""):
		"rover": return [["W S", "Drive"], ["A D", "Steer"], ["Shift", "Faster"], ["Space", "Jump"], ["V", "View"], ["F", "Get out"]]
		"hover": return [["W S", "Drive"], ["A D", "Steer"], ["Shift", "Boost"], ["Space", "Jump"], ["V", "View"], ["F", "Get out"]]
		"boat": return [["W S", "Drive"], ["A D", "Steer"], ["Shift", "Faster"]] + ([["LMB", "Harpoon"]] if Refit.level(p.c.ents.ships.get(p.veh, {"item": "gull"}), "harpoon") > 0 else []) + [["H", "Hold"], ["V", "View"], ["F", "Get out"]]
		"submersible": return [["W S", "Drive"], ["A D", "Steer"], ["Space C", "Up, down"], ["Shift", "Faster"], ["V", "View"], ["F", "Get out"]]
	match p.flight.mode:
		Flight.GROUND: return [["Space", "Lift off"], ["V", "View"]] + _room() + [["F", "Get out"]]
		Flight.LIFT: return []
		Flight.LAND: return [["W", "Stop landing"]] if p.planet().get("kind", "") != "station" else []
	if p.flight.auto.on: return [["W S", "Speed"], ["A D", "Take over"], ["V", "View"]] + _room()
	if p.view.body < 0: return [["W S", "Speed"], ["A D", "Turn"], ["Space C", "Up, down"], ["Q E", "Roll"], ["Shift", "Boost"], ["LMB", "Shoot"], ["R", "Hold speed, or fly there"], ["V", "View"]] + _room()
	return [["W S", "Speed"], ["A D", "Turn"], ["Space C", "Up, down"], ["Q E", "Sideways"], ["Shift", "Boost"], ["LMB", "Shoot"], ["R", "Hold speed, or fly there"], ["V", "View"]] + _room() + [["F", "Land"]]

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
	var tank := Refit.tank(p.c.ents.ships[p.veh]) if ship else 1.0
	if ship and p.pilot and not p.flight.guest and p.c.part("games").view == null: # what the boost has left
		var low := tank < 0.2
		_word(Vector2(m.x - wide - 190, y + 28), "Fuel %d%%" % roundi(tank * 100) if tank > 0.0 else "No fuel, weak boost", 14, Color(WARM if low else TEXT, 0.9), HORIZONTAL_ALIGNMENT_RIGHT, 170)
		draw_rect(Rect2(m.x - wide - 140, y + 34, 120, 3), Color(LINE, 0.25))
		draw_rect(Rect2(m.x - wide - 20 - 120 * tank, y + 34, 120 * tank, 3), WARM if low else LINE)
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
		var h: float = p.flight.height if p.pilot else p.l.y - p.surface(p.l)
		right = Ui.dist_text(maxf(0, h)) if h < 9000 else "-"
		part = clampf(log(1.0 + maxf(0, h)) / log(6000.0), 0, 1)
		_word(Vector2(m.x + wide + 20, y + 24), "Height", 14, Color(TEXT, 0.8))
	if right != "":
		_word(Vector2(m.x + wide + 20, y - 6), right, 26, TEXT)
		draw_rect(Rect2(m.x + wide + 20, y + 4, 120, 3), Color(LINE, 0.25))
		draw_rect(Rect2(m.x + wide + 20, y + 4, 120 * part, 3), LINE)
	if p.veh_info().get("kind", "") == "boat": _boat(Vector2(m.x + wide + 20, y))
	if flying:
		var r := wide * (0.86 if in_seat else 1.0)
		var o := Vector2(m.x, y)
		for s in [0.0, PI]:
			draw_arc(o, r, s - 0.2, s + 0.2, 16, Color(LINE, 0.55), 2.0, true)
			for e in [-0.2, 0.2]: draw_line(o + Vector2.from_angle(s + e) * r, o + Vector2.from_angle(s + e) * (r - 9), Color(LINE, 0.55), 2.0, true)
		_reticle()
		if p.pilot:
			if p.c.part("games").view == null: # in a race there is nothing to shoot and nowhere else to go
				_arms(Vector2(m.x, y), r)
				_home()
				_job()
				_target()
				_pad()
				_rock()
	# what the ship is doing
	if _mode != "":
		var a := 1.0 if _mode in ["LANDING", "LIFTING OFF", "TERRAIN", "WARP", "LOCKING ON"] or _mode.ends_with("ATMOSPHERE") or p.flight.auto.on or p.flight.auto.holding else clampf(3.5 - _mode_t, 0.0, 1.0)
		var c := WARM if _mode in ["TERRAIN", "BOOST"] or _mode.ends_with("ATMOSPHERE") else TEXT
		if a > 0: _word(Vector2(m.x - 200, size.y * (0.25 if in_seat else 0.2)), _mode, 17, Color(c, a), HORIZONTAL_ALIGNMENT_CENTER, 400)
	if _hint > 0.01 and not p.c.opt.pad_list: _show_keys(keys(), Vector2(m.x, size.y - 40) if not in_seat else Vector2(m.x, 66), _hint)

## The hull of a boat, and the aim of its harpoon gun: a ring that closes while the next one is loaded.
func _boat(at: Vector2) -> void:
	var left := Refit.hull_left(p.c.ents.ships[p.veh], p.c.part("space").left)
	var c := Color(1.0, 0.35, 0.25) if left < 0.3 else (WARM if left < 0.6 else LINE)
	_word(at - Vector2(0, 6), "%d%%" % roundi(left * 100), 26, TEXT)
	draw_rect(Rect2(at.x, at.y + 4, 120, 3), Color(LINE, 0.25))
	draw_rect(Rect2(at.x, at.y + 4, 120 * left, 3), c)
	_word(at + Vector2(0, 24), "Hull", 14, Color(TEXT, 0.8))
	var a: ClientPart = p.c.part("boat")
	if a == null or not a.armed(): return
	var o: Vector2 = a.aim_on_screen()
	if o == Vector2.INF: return
	var ready_: float = a.loaded()
	for i in 4: draw_line(o + Vector2.from_angle(i * PI / 2) * 5, o + Vector2.from_angle(i * PI / 2) * 11, Color(TEXT, 0.9 if a.reaches else 0.3), 2.0, true)
	draw_arc(o, 17.0, -PI / 2, -PI / 2 + TAU, 32, Color(LINE, 0.22), 2.0, true)
	draw_arc(o, 17.0, -PI / 2, -PI / 2 + TAU * ready_, 32, Color(LINE if ready_ >= 1.0 else WARM, 0.9 if a.reaches else 0.35), 2.0, true)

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

## How hot the guns are, on the inside of the brackets, and what is left of shield and hull once something hit the ship.
func _arms(o: Vector2, r: float) -> void:
	var a: ClientPart = p.c.part("space")
	if a == null: return
	if a.heat > 0.02:
		var hot := Color(1.0, 0.35, 0.25) if a.stuck else WARM
		if a.stuck: hot.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.02)
		draw_arc(o, r - 7.0, 0.2, 0.2 - 0.4 * a.heat, 16, Color(hot, hot.a * 0.95), 4.0, true)
	if a.stuck: _word(Vector2(o.x + r - 130, o.y + 52), "TOO HOT", 13, Color(1.0, 0.5, 0.4), HORIZONTAL_ALIGNMENT_RIGHT, 120)
	if not a.left.has(p.veh): return
	var have: Array = a.left[p.veh]
	draw_arc(o, r - 7.0, PI - 0.2, PI - 0.2 + 0.4, 16, Color(LINE, 0.18), 4.0, true)
	draw_arc(o, r - 7.0, PI - 0.2, PI - 0.2 + 0.4 * have[1], 16, Color(LINE, 0.95), 4.0, true)
	draw_arc(o, r - 13.0, PI - 0.2, PI - 0.2 + 0.4, 16, Color(1, 1, 1, 0.14), 4.0, true)
	draw_arc(o, r - 13.0, PI - 0.2, PI - 0.2 + 0.4 * have[0], 16, Color(Color(1.0, 0.35, 0.25) if have[0] < 0.3 else TEXT, 0.95), 4.0, true)
	_word(Vector2(o.x - r + 14, o.y + 52), "Shield %d%%   Hull %d%%" % [roundi(have[1] * 100), roundi(have[0] * 100)], 13, Color(TEXT, 0.9))

## The little house that says where home is. Aim at it and hold the key to fly there.
func _home() -> void:
	if p.flight.mode != Flight.FLY: return
	var a: Autopilot = p.flight.auto
	var at := _on_screen(a.mark())
	if at == Vector2.INF: return
	var k := 1.0 if a.seen == Autopilot.HOME or a.to == Autopilot.HOME else 0.8
	draw_circle(at, 21.0, Color(0.04, 0.063, 0.14, 0.62 * k))
	draw_arc(at, 21.0, 0, TAU, 32, Color(LINE, 0.5 * k), 1.5, true)
	draw_texture_rect(Glyph.tex("home"), Rect2((at - Vector2(13.5, 16)).round(), Vector2(27, 33)), false, Color(1, 1, 1, k))
	_word(Vector2(at.x - 80, at.y + 39), Ui.dist_text(a.home_far()), 13, Color(TEXT, k), HORIZONTAL_ALIGNMENT_CENTER, 160)

## Where the taxi's passenger is, or wants to go, on another world: a sign like the one of home. And always how far it is
## and how long that takes, at the top right.
func _job() -> void:
	var jobs = p.c.get_node_or_null("part_jobs")
	if jobs == null: return
	var t: Dictionary = jobs.card_eta()
	if t.is_empty(): return
	var f := get_theme_default_font()
	var w := maxf(230.0, maxf(f.get_string_size(t.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x, f.get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x) + 74.0)
	var box: Control = p.c.ui.info_box # which world this is stands above it
	var at := Vector2(size.x - w - 18.0, box.position.y + box.size.y + 10.0 if box.visible else 18.0)
	draw_style_box(Kit.box(Color(Kit.BG, 0.88), 6, 0, WARM), Rect2(at, Vector2(w, 56)))
	_diamond(at + Vector2(29, 28), 11.0)
	draw_string(f, at + Vector2(54, 24), t.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, TEXT)
	draw_string(f, at + Vector2(54, 44), t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(TEXT, 0.8))
	var a: Autopilot = p.flight.auto
	var g: Dictionary = jobs.goal()
	if p.flight.mode != Flight.FLY or g.is_empty() or g.b == p.view.body: return # on the same world the list of tasks has its mark
	var o := _on_screen(a.mark(Autopilot.JOB))
	if o == Vector2.INF: return
	draw_circle(o, 21.0, Color(0.04, 0.063, 0.14, 0.62))
	draw_arc(o, 21.0, 0, TAU, 32, Color(WARM, 0.6), 1.5, true)
	_diamond(o, 10.0)
	_word(Vector2(o.x - 110, o.y + 39), "%s  %s" % [g.name, Ui.dist_text(a.home_far(Autopilot.JOB))], 13, TEXT, HORIZONTAL_ALIGNMENT_CENTER, 220)

func _diamond(o: Vector2, r: float) -> void:
	draw_colored_polygon(PackedVector2Array([o + Vector2(0, -r), o + Vector2(r, 0), o + Vector2(0, r), o + Vector2(-r, 0)]), Color(WARM, 0.95))
	draw_colored_polygon(PackedVector2Array([o + Vector2(0, -r * 0.5), o + Vector2(r * 0.5, 0), o + Vector2(0, r * 0.5), o + Vector2(-r * 0.5, 0)]), Color(0.04, 0.063, 0.14))

## Where a direction is on the screen, INF when it is behind.
func _on_screen(dir: Vector3) -> Vector2:
	var cam: Camera3D = p.view.cam
	var at: Vector3 = cam.position + dir * 1000.0
	return Vector2.INF if dir == Vector3.ZERO or cam.is_position_behind(at) else cam.unproject_position(at)

## A place the ship can fly to by itself: brackets around it, and a ring that fills while R is held.
func _target() -> void:
	var a: Autopilot = p.flight.auto
	var id: String = a.to if a.on else a.seen
	if id == "" or p.flight.mode != Flight.FLY: return
	var cam: Camera3D = p.view.cam
	var o := _on_screen(a.mark(id)) if id in Autopilot.OWN else Vector2.ZERO
	var wide := 16.0
	if id not in Autopilot.OWN:
		var rel := Space.diff(Space.POS[id], p.view.eye_space)
		var dist := rel.length()
		o = _on_screen(p.view.to_local.basis * (rel / dist))
		wide = tan(asin(clampf(Autopilot.size(Space.planet(id)) / dist, 0.0, 0.99))) / tan(deg_to_rad(cam.fov) / 2) * size.y / 2
	if o == Vector2.INF: return
	var r := clampf(wide + 14.0, 30.0, size.y * 0.36)
	var c := WARM if a.holding or a.on else LINE
	var turn := Time.get_ticks_msec() * 0.0006 if a.on else 0.0
	for i in 4: draw_arc(o, r, turn + i * PI / 2 + 0.55, turn + (i + 1) * PI / 2 - 0.55, 12, Color(c, 0.9), 2.0, true)
	if a.lock > 0.0:
		draw_arc(o, r + 8.0, -PI / 2, -PI / 2 + TAU, 64, Color(c, 0.2), 5.0, true)
		draw_arc(o, r + 8.0, -PI / 2, -PI / 2 + TAU * a.lock, 64, Color(WARM, 0.95), 5.0, true)
		for i in 4: # four marks close in on it
			var d := Vector2.from_angle(i * PI / 2 + PI / 4 + (1.0 - a.lock) * 1.2)
			draw_line(o + d * (r + 16.0 + 50.0 * (1.0 - a.lock)), o + d * (r + 30.0 + 50.0 * (1.0 - a.lock)), Color(WARM, a.lock), 3.0, true)
	if not a.on and not a.holding:
		var y := minf(o.y + r + (48.0 if id in Autopilot.OWN else 30.0), size.y - 90.0)
		var t := "Hold to fly %s" % ("home" if id == Autopilot.HOME else "to " + a.title(id))
		var w := get_theme_default_font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var x := o.x - (w + 34.0) / 2
		x += Keys.draw(self, Vector2(x, y - 17), "R", 24.0, 1.0) + 8.0
		_word(Vector2(x, y), t, 15, TEXT)

## A landing pad close by.
func _pad() -> void:
	var garage: ClientPart = p.c.get_node_or_null("part_garage")
	if garage == null or p.flight.mode != Flight.FLY or p.view.body < 0 or p.l.y > 700: return
	var q: Dictionary = garage.landing(p, 900.0)
	if q.is_empty() and p.c.get_node_or_null("part_jobs"): q = p.c.get_node_or_null("part_jobs").landing(p, 900.0)
	if q.is_empty(): return
	var at: Vector3 = p.view.loc(q.pos)
	var cam: Camera3D = p.view.cam
	if cam.is_position_behind(at): return
	var o := cam.unproject_position(at)
	var off := at.distance_to(p.l)
	for i in 4: draw_line(o + Vector2.from_angle(i * PI / 2) * 13, o + Vector2.from_angle((i + 1) * PI / 2) * 13, Color(WARM, 0.9), 2.0, true)
	var t := "%s  %s" % [q.get("name", "Landing pad"), Ui.dist_text(off)]
	var x := o.x + 22.0
	if Vector2(at.x - p.l.x, at.z - p.l.z).length() < Flight.PAD_REACH and p.flight.height < 170.0: x += Keys.draw(self, Vector2(x, o.y - 12), "F", 24.0, 1.0) + 8.0
	_word(Vector2(x, o.y + 5), t, 15, TEXT)

## A loose rock in the aim: its name, how far, and what is left of it.
func _rock() -> void:
	var a: ClientPart = p.c.part("rocks")
	if a == null or a.aim < 0 or p.flight.auto.seen != "" and p.flight.auto.holding: return
	var i: int = a.loose.swarm
	var rock: Array = Drifters.rocks(i)[a.aim]
	var at: Vector3 = p.view.loc(Drifters.all()[i].at) + rock[0]
	var cam: Camera3D = p.view.cam
	if cam.is_position_behind(at): return
	var o := cam.unproject_position(at)
	var off := maxf(1.0, at.distance_to(cam.position))
	var r := clampf(rock[1] / off / tan(deg_to_rad(cam.fov) / 2) * size.y / 2, 14.0, size.y * 0.3) + 8.0
	for k in 4:
		var d := Vector2.from_angle(k * PI / 2 + PI / 4) * r
		draw_line(o + d, o + d - Vector2(signf(d.x) * 10.0, 0), Color(LINE, 0.9), 2.0, true)
		draw_line(o + d, o + d - Vector2(0, signf(d.y) * 10.0), Color(LINE, 0.9), 2.0, true)
	var x := o.x + r * 0.72 + 12.0
	_word(Vector2(x, o.y - 2), Drifters.kind(i, a.aim).name, 15, TEXT)
	_word(Vector2(x, o.y + 16), Ui.dist_text(maxf(0.0, off - rock[1])), 13, Color(TEXT, 0.75))
	var left: float = a.loose.share.get(a.aim, 1.0)
	if left < 1.0:
		draw_rect(Rect2(x, o.y + 23, 90, 4), Color(LINE, 0.22))
		draw_rect(Rect2(x, o.y + 23, 90 * left, 4), WARM)

## Keys with a word beside each.
func _show_keys(list: Array, at: Vector2, a: float) -> void:
	if list.is_empty(): return
	var f := get_theme_default_font()
	var w := 0.0
	list = list.map(func(k): return [PadHints.pictures(k[0]), k[1]]).filter(func(k): return k[0].size())
	for k in list:
		for one in k[0]: w += Keys.width(one, 24.0) + 3.0
		w += f.get_string_size(k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 24.0
	var x := at.x - w / 2
	draw_style_box(Kit.box(Color(BACK, BACK.a * a), 10), Rect2(x - 12, at.y - 19, w + 4, 38))
	for k in list:
		for one in k[0]: x += Keys.draw(self, Vector2(x, at.y - 12), one, 24.0, a) + 3.0
		draw_string(f, Vector2(x + 4, at.y + 5), k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(TEXT, a * 0.9))
		x += f.get_string_size(k[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 24.0
