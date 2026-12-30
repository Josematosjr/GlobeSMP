class_name Cockpit
extends Node3D
## The inside of a craft, drawn around the pilot's eyes in the first view: a dark frame, amber strips, and a dash
## with three working screens. One mesh for the cabin, one for the screens.

const TEAL := Color("5ce1ff")
const DEEP := Color("2f2e3a")
const SHELL := Color("403e4b")
const EDGE := Color("5a5762")
const WARM := {"open": true, "shell": Color("4a4340"), "edge": Color("766a60"), "deep": Color("2d2826")} ## only the dash, for craft with a real inside
static var made := {} ## item -> mesh
var p
var room := MeshInstance3D.new() ## the room of a ship one can walk in, see inside.gd
var _looks := ""
var _cabin := MeshInstance3D.new()
var _glass := MeshInstance3D.new()
var _view := SubViewport.new()
var _draw := Control.new()
var _item := ""
var _wait := 0.0
var _sweep := 0.0
var _marks := []

func setup(player) -> void:
	p = player
	visible = false
	room.top_level = true
	for n in [_cabin, _glass, room]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	_view.size = Vector2i(768, 256)
	_view.transparent_bg = false
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_draw.size = Vector2(768, 256)
	_draw.draw.connect(_screens)
	_view.add_child(_draw)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _view.get_texture()
	m.albedo_color = Color(1.15, 1.15, 1.15)
	_glass.material_override = m

func step(dt: float) -> void:
	var on: bool = p.veh != "" and p.third == 0 and p.c.state == "play" and p.c.ents.ships.has(p.veh) and p.c.cine.mode == ""
	visible = on
	p.view.aboard = on and Inside.has(p.c.ents.ships[p.veh].item)
	if not on:
		if room.visible: RenderingServer.global_shader_parameter_set("g_room_way", Vector4(0, 0, 1, 0))
		room.visible = false
		return
	var item: String = p.c.ents.ships[p.veh].item
	if item != _item:
		_item = item
		if not made.has(item): made[item] = _shape(item)
		_cabin.mesh = made[item][0]
		_glass.mesh = made[item][1]
	var b := Basis(p.q)
	transform = Transform3D(b, p.l - Vector3(0, p.smooth_y, 0) + b * (Ships.spec(item).eye as Vector3))
	room.visible = Inside.has(item)
	if room.visible:
		var made_: Array = Inside.of(item)
		room.mesh = made_[0]
		room.transform = Transform3D(b, p.l - Vector3(0, p.smooth_y, 0))
		var o: AABB = Inside.ROOMS[item].box
		var mid: Vector3 = room.transform * o.get_center()
		RenderingServer.global_shader_parameter_set("g_room_at", Vector4(mid.x, mid.y, mid.z, o.size.z * 0.5))
		RenderingServer.global_shader_parameter_set("g_room_way", Vector4(b.z.x, b.z.y, b.z.z, o.size.x * 0.5 + 0.35))
		var looks: Dictionary = p.c.ents.ships[p.veh].get("room", {})
		if _looks != str(looks.get("light")) + str(looks.get("cloth")):
			_looks = str(looks.get("light")) + str(looks.get("cloth"))
			Inside.furnish(item, looks)
	_sweep = fposmod(_sweep + dt * 1.9, TAU)
	_wait -= dt
	if _wait <= 0: # the small screens are drawn about 12 times a second
		_wait = 0.08
		_marks = p.c.markers()
		_draw.queue_redraw()
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE

# ------------------------------------------------------------------ the cabin, seen from the eyes at 0, 0, 0
static func _shape(item: String) -> Array:
	var k := {"w": 1.0, "top": 0.66, "sill": -0.27, "mid": 0, "open": false, "wings": true, "shell": SHELL, "edge": EDGE, "strip": Color(1.0, 0.62, 0.2), "deep": DEEP}
	match item:
		"ship_wren": k.merge(WARM.merged({"w": 0.6, "wings": false}), true)
		"ship_heron": k.merge(WARM.merged({"w": 0.86}), true)
		"ship_pelican": k.merge(WARM.merged({"w": 1.0, "sill": -0.24}), true) # the dash only, the bridge around it is there
		"post_courier", "medic_ambulance", "repair_tug", "survey_scout":
			var hue: Color = {"post_courier": Color("4a76b8"), "medic_ambulance": Color("3c9a74"), "repair_tug": Color("b98f34"), "survey_scout": Color("7d5bb0")}[item]
			k.merge({"w": 1.1, "top": 0.68, "mid": 2, "edge": hue.darkened(0.25), "strip": hue.lightened(0.3)}, true)
		"post_freighter": k.merge({"w": 1.24, "top": 0.72, "sill": -0.25, "mid": 2, "edge": Color("385a8d"), "strip": Color("7fa8e0")}, true)
		"taxi_cab": k.merge({"w": 1.1, "top": 0.68, "mid": 2, "edge": Color("8d6b4f")}, true)
		"taxi_liner": k.merge({"w": 1.24, "top": 0.72, "sill": -0.25, "mid": 2, "edge": Color("8d6b4f")}, true)
		"rover": k.merge({"w": 1.05, "top": 0.58, "sill": -0.3, "mid": 1, "shell": Color("56535c"), "edge": Color("8e8a94")}, true)
		"hovercraft": k.merge({"w": 1.0, "top": 0.5, "sill": -0.32, "mid": 1, "shell": Color("8a4a1e"), "edge": Color("b9b4b2")}, true)
		"gull": k.merge(WARM.merged({"w": 0.74, "wings": false, "sill": -0.34, "shell": Color("56535c"), "edge": Color("8e8a94"), "deep": Color("34333e")}, true), true)
		"otter": k.merge({"w": 1.08, "top": 0.7, "sill": -0.36, "mid": 2, "shell": Color("1d3d52"), "edge": Color("2f6d8c"), "strip": Color(1.0, 0.75, 0.3), "deep": Color("162c3c")}, true)
	var w: float = k.w
	var top: float = k.top
	var sill: float = k.sill
	var h := Hull.new()
	h.grain = 0.8
	if not k.open: _around(h, k)
	if k.wings: h.pair(func() -> void:
		# dash wings
		h.slab(Vector3(0.36 * w, sill - 0.03, -1.3), Vector3(0.32 * w, sill - 0.07, -0.98), 0.03, Vector3(1.34 * w, sill, -1.12), Vector3(1.28 * w, sill - 0.05, -0.74), 0.035, k.shell)
		h.box(Vector3(0.98 * w, sill + 0.0, -0.84), Vector3(0.2, 0.035, 0.12), k.edge, 0.012)
		for i in 3: h.box(Vector3((0.92 + i * 0.06) * w, sill + 0.021, -0.84), Vector3(0.03, 0.012, 0.05), Color(1.0, 0.35, 0.12) if i == 2 else k.strip, 0.0, Hull.GLOW)
		h.box(Vector3(0.94 * w, sill - 0.44, -0.98), Vector3(0.9 * w, 0.7, 0.2), k.deep, 0.03))
	# dash: raised hood in the middle, front panel leaning away
	h.slab(Vector3(-0.44 * w, sill - 0.01, -1.34), Vector3(-0.4 * w, sill - 0.04, -0.98), 0.035, Vector3(0.44 * w, sill - 0.01, -1.34), Vector3(0.4 * w, sill - 0.04, -0.98), 0.035, k.edge)
	h.slab(Vector3(-0.8 * w, sill - 0.06, -1.04), Vector3(-0.8 * w, sill - 0.42, -0.84), 0.03, Vector3(0.8 * w, sill - 0.06, -1.04), Vector3(0.8 * w, sill - 0.42, -0.84), 0.03, k.shell, Vector3(0, 0.48, 0.88))
	h.box(Vector3(0, sill - 0.74, -0.84), Vector3(1.6 * w, 0.62, 0.12), k.deep, 0.03)
	if not k.open: h.box(Vector3(0, -1.42, -0.1), Vector3(2.8 * w, 0.08, 1.9), k.deep, 0.0)
	# stick and throttle
	h.box(Vector3(0, sill - 0.62, -0.6), Vector3(0.16, 0.06, 0.16), k.deep, 0.02)
	h.slab(Vector3(-0.018, sill - 0.6, -0.62), Vector3(-0.018, sill - 0.6, -0.58), 0.018, Vector3(-0.018, sill - 0.42, -0.6), Vector3(-0.018, sill - 0.42, -0.56), 0.018, k.edge, Vector3.RIGHT)
	h.box(Vector3(0, sill - 0.39, -0.57), Vector3(0.07, 0.1, 0.06), Hull.BLACK, 0.015)
	h.box(Vector3(0, sill - 0.335, -0.565), Vector3(0.025, 0.014, 0.025), Color(1.0, 0.35, 0.12), 0.0, Hull.GLOW)
	for i in k.mid: # window struts
		var x: float = 0.0 if k.mid == 1 else (i - 0.5) * 1.0 * w
		h.slab(Vector3(x * 0.94 - 0.02, top, -1.17), Vector3(x * 0.94 - 0.02, top, -1.1), 0.02, Vector3(x * 1.12 - 0.02, sill, -1.3), Vector3(x * 1.12 - 0.02, sill, -1.22), 0.022, k.edge, Vector3.RIGHT)
	# screens in their frames
	var v := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	for i in 3:
		var side := i - 1
		var wide := (0.44 if side == 0 else 0.4) * minf(w, 1.14)
		var tall := 0.27 if side == 0 else 0.24
		var b := Basis(Vector3.UP, -side * 0.36) * Basis(Vector3.RIGHT, -0.5)
		var at := Vector3(side * 0.51 * minf(w, 1.16), sill - (0.19 if side == 0 else 0.18), -0.86 + absf(side) * 0.05)
		h.t = Transform3D(b, at)
		h.box(Vector3(0, 0, -0.035), Vector3(wide + 0.07, tall + 0.07, 0.07), k.edge, 0.02)
		h.box(Vector3(0, 0, 0.002), Vector3(wide + 0.02, tall + 0.02, 0.01), Hull.BLACK, 0.0)
		if side != 0: for j in 3: h.box(Vector3(side * -(wide * 0.5 + 0.055), 0.07 - j * 0.07, 0.0), Vector3(0.03, 0.035, 0.03), [k.strip, Color(1.0, 0.35, 0.12), k.strip][j], 0.0, Hull.GLOW)
		h.t = Transform3D()
		for q in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			v.append(at + b * Vector3(q.x * wide * 0.5, q.y * tall * 0.5, 0.012))
			u.append(Vector2((i + (q.x + 1.0) * 0.5) / 3.0, (1.0 - q.y) * 0.5))
		for q in [0, 1, 2, 0, 2, 3]: ix.append(i * 4 + q)
	return [h.mesh(), FlightFx._mesh(v, u, ix)]

## Roof, window pillars, sides and back, for the small craft without a real inside.
static func _around(h: Hull, k: Dictionary) -> void:
	var w: float = k.w
	var top: float = k.top
	var sill: float = k.sill
	h.slab(Vector3(-0.92 * w, top, -1.18), Vector3(-1.4 * w, top + 0.2, -0.72), 0.05, Vector3(0.92 * w, top, -1.18), Vector3(1.4 * w, top + 0.2, -0.72), 0.05, k.edge)
	h.slab(Vector3(-1.4 * w, top + 0.2, -0.8), Vector3(-1.4 * w, top + 0.26, 0.7), 0.04, Vector3(1.4 * w, top + 0.2, -0.8), Vector3(1.4 * w, top + 0.26, 0.7), 0.04, k.deep)
	h.box(Vector3(0, top - 0.005, -1.14), Vector3(0.62 * w, 0.05, 0.1), k.shell, 0.015)
	h.box(Vector3(0, top - 0.03, -1.17), Vector3(0.5 * w, 0.014, 0.05), Color(0.35, 0.75, 1.0), 0.0, Hull.GLOW)
	for i in 4: h.box(Vector3((i - 1.5) * 0.3 * w, top + 0.15, -0.7), Vector3(0.2, 0.05, 0.16), k.shell, 0.02)
	for i in 6: h.box(Vector3((i - 2.5) * 0.16, top + 0.13, -0.62), Vector3(0.035, 0.03, 0.035), Hull.AMBER if i % 3 == 0 else TEAL.darkened(0.3), 0.0, Hull.GLOW)
	h.pair(func() -> void:
		# window pillar with its light, leaning outwards
		var a := Vector3(0.9 * w, top + 0.02, -1.14)
		var b := Vector3(1.36 * w, sill, -0.98)
		var out := Vector3(0.88, 0.47, 0).normalized()
		h.slab(a, a + Vector3(0.05, 0.02, 0.2), 0.055, b, b + Vector3(0.05, 0.0, 0.24), 0.07, k.edge, out)
		h.slab(a + out * 0.1 + Vector3(0, 0, 0.03), a + out * 0.1 + Vector3(0, 0, 0.5), 0.07, b + out * 0.12 + Vector3(0, 0, 0.03), b + out * 0.12 + Vector3(0, 0, 0.5), 0.09, k.shell, out)
		var m := a.lerp(b, 0.26) - out * 0.062 + Vector3(0, 0, 0.09)
		var n := a.lerp(b, 0.72) - out * 0.068 + Vector3(0, 0, 0.1)
		h.slab(m + Vector3(0, 0, -0.024), m + Vector3(0, 0, 0.024), 0.012, n + Vector3(0, 0, -0.027), n + Vector3(0, 0, 0.027), 0.012, k.strip, out, Hull.GLOW)
		h.slab(m.lerp(n, -0.12) + Vector3(0, 0, -0.075), m.lerp(n, -0.12) + Vector3(0, 0, 0.075), 0.008, m.lerp(n, 1.12) + Vector3(0, 0, -0.08), m.lerp(n, 1.12) + Vector3(0, 0, 0.08), 0.008, k.deep, out)
		# side: sill, wall below, back pillar
		h.slab(Vector3(1.24 * w, sill, -1.02), Vector3(1.5 * w, sill, -1.02), 0.045, Vector3(1.2 * w, sill + 0.02, 0.8), Vector3(1.5 * w, sill + 0.02, 0.8), 0.045, k.edge)
		h.box(Vector3(1.38 * w, sill - 0.55, -0.1), Vector3(0.2, 1.02, 1.9), k.deep, 0.03)
		h.box(Vector3(1.22 * w, sill - 0.2, -0.32), Vector3(0.16, 0.2, 0.7), k.shell, 0.04)
		for i in 3: h.box(Vector3(1.135 * w, sill - 0.16, -0.52 + i * 0.16), Vector3(0.012, 0.05, 0.09), k.strip if i == 1 else TEAL.darkened(0.35), 0.0, Hull.GLOW)
		h.slab(Vector3(1.0 * w, top + 0.24, 0.44), Vector3(1.0 * w, top + 0.24, 0.74), 0.07, Vector3(1.4 * w, sill, 0.44), Vector3(1.4 * w, sill, 0.78), 0.08, k.shell, out)
		h.box(Vector3(0.62 * w, -0.95, 0.72), Vector3(1.3 * w, 2.4, 0.1), k.deep, 0.03))

# ------------------------------------------------------------------ what the screens show
func _text(at: Vector2, t: String, s := 20, c := TEAL, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	_draw.draw_string(_draw.get_theme_default_font(), at, Words.say(t), al, w, s, c)

func _screens() -> void:
	var dim := Color(TEAL, 0.35)
	_draw.draw_rect(Rect2(0, 0, 768, 256), Color("051420"))
	for i in 3:
		_draw.draw_rect(Rect2(i * 256 + 7, 7, 242, 242), Color(TEAL, 0.22), false, 2.0)
	if p.veh == "" or not p.c.ents.ships.has(p.veh): return
	var kind: String = p.veh_info().get("kind", "ship")
	var f: Flight = p.flight
	# left: the craft and its systems
	var o := Vector2(82, 120)
	var body := PackedVector2Array([Vector2(0, -74), Vector2(12, -30), Vector2(16, 6), Vector2(54, 30), Vector2(54, 44), Vector2(18, 40), Vector2(16, 58), Vector2(-16, 58), Vector2(-18, 40), Vector2(-54, 44), Vector2(-54, 30), Vector2(-16, 6), Vector2(-12, -30), Vector2(0, -74)])
	if kind == "rover": body = PackedVector2Array([Vector2(-26, -56), Vector2(26, -56), Vector2(32, -20), Vector2(32, 56), Vector2(-32, 56), Vector2(-32, -20), Vector2(-26, -56)])
	elif kind == "submersible": body = PackedVector2Array([Vector2(0, -66), Vector2(22, -48), Vector2(26, 0), Vector2(44, 14), Vector2(24, 22), Vector2(14, 58), Vector2(-14, 58), Vector2(-24, 22), Vector2(-44, 14), Vector2(-26, 0), Vector2(-22, -48), Vector2(0, -66)])
	elif kind == "boat": body = PackedVector2Array([Vector2(0, -74), Vector2(17, -40), Vector2(25, 0), Vector2(24, 56), Vector2(-24, 56), Vector2(-25, 0), Vector2(-17, -40), Vector2(0, -74)])
	elif kind == "hover": body = PackedVector2Array([Vector2(-18, -62), Vector2(18, -62), Vector2(36, -40), Vector2(38, 48), Vector2(28, 60), Vector2(-28, 60), Vector2(-38, 48), Vector2(-36, -40), Vector2(-18, -62)])
	for i in body.size(): body[i] += o
	_draw.draw_polyline(body, TEAL, 2.5, true)
	if kind == "rover": for y in [-38, 4, 44]: for x in [-46, 34]: _draw.draw_rect(Rect2(o + Vector2(x, y - 12), Vector2(12, 24)), TEAL, false, 2.0)
	if kind == "hover":
		for x in [-17, 17]: _draw.draw_arc(o + Vector2(x, 38), 12, 0, TAU, 20, TEAL, 2.0, true)
		_draw.draw_rect(Rect2(o + Vector2(-16, -30), Vector2(32, 44)), TEAL, false, 2.0)
	var push: float = f.push if kind == "ship" else clampf(absf(p.speed) / 12.0, 0, 1)
	for x in [-9, 9]: _draw.draw_line(o + Vector2(x, 62), o + Vector2(x, 64 + push * 30 + f.boost * 16), Color(0.7, 0.95, 1.0), 7.0)
	var rows := [["ENG", push], ["BST", f.boost], ["LFT", f.up], ["GEAR", f.gear]] if kind == "ship" else [["PWR", push], ["HULL", Refit.hull_left(p.c.ents.ships[p.veh], p.c.part("space").left)]]
	for i in rows.size():
		var y := 46 + i * 44
		_text(Vector2(152, y), rows[i][0], 17, Color(TEAL, 0.8))
		_draw.draw_rect(Rect2(152, y + 7, 84, 8), Color(TEAL, 0.16))
		_draw.draw_rect(Rect2(152, y + 7, 84 * clampf(rows[i][1], 0, 1), 8), Hull.AMBER if i == 1 and kind == "ship" else TEAL)
	# middle: what is around
	o = Vector2(384, 128)
	for r in [36.0, 72.0, 106.0]: _draw.draw_arc(o, r, 0, TAU, 48, dim if r < 100 else TEAL, 2.0, true)
	_draw.draw_line(o - Vector2(106, 0), o + Vector2(106, 0), Color(TEAL, 0.2), 1.5)
	_draw.draw_line(o - Vector2(0, 106), o + Vector2(0, 106), Color(TEAL, 0.2), 1.5)
	for i in 12: _draw.draw_line(o, o + Vector2.UP.rotated(_sweep - i * 0.05) * 104, Color(TEAL, 0.4 * (1.0 - i / 12.0)), 3.0)
	_draw.draw_colored_polygon(PackedVector2Array([o + Vector2(0, -10), o + Vector2(7, 8), o + Vector2(-7, 8)]), Color.WHITE)
	var inv := Basis(p.q).transposed()
	for m in _marks:
		var d: Vector3 = inv * (m.at - p.l)
		var flat := Vector2(d.x, d.z)
		if flat.length() < 0.01: continue
		var far := clampf(log(1.0 + float(m.dist) * 0.02) / 9.0, 0.12, 0.92)
		var at := o + flat.normalized() * 104 * far
		_draw.draw_circle(at, 5.0, m.get("color", Color.WHITE))
	# right: where we are
	var space: bool = p.view.body < 0
	var pl: Dictionary = p.planet()
	_text(Vector2(530, 38), "OPEN SPACE" if space else str(pl.name).to_upper(), 20)
	o = Vector2(640, 118)
	if space or not Space.flat(pl):
		_draw.draw_arc(o, 54, 0, TAU, 40, TEAL, 2.0, true)
		for i in [-1, 1]: _draw.draw_arc(o + Vector2(i * -70, 0), 88, -0.66 if i > 0 else PI - 0.66, 0.66 if i > 0 else PI + 0.66, 16, dim, 1.5, true)
		_draw.draw_line(o - Vector2(54, 0), o + Vector2(54, 0), dim, 1.5)
		if not space:
			var a: Array = p.pos()
			var at := o + Vector2((fposmod(a[0] / float(pl.width) + 0.25, 0.5) * 4.0 - 1.0) * 40.0, (a[2] / float(pl.depth) - 0.5) * 100.0)
			if fmod(p.c.now, 0.8) < 0.5: _draw.draw_circle(at, 5, Hull.AMBER)
	else:
		_draw.draw_arc(o, 50, 0, TAU, 40, TEAL, 2.0, true)
		_draw.draw_arc(o, 22, 0, TAU, 24, dim, 2.0, true)
		for i in 6: _draw.draw_line(o + Vector2.UP.rotated(i * TAU / 6) * 22, o + Vector2.UP.rotated(i * TAU / 6) * 50, dim, 2.0)
	var line := ""
	if space:
		var near := Space.nearest(p.pos())
		line = "%s  %s" % [near.name, Ui.dist_text(maxf(0, Space.altitude(near, p.pos())))]
	elif kind == "submersible": line = "DEPTH %d m" % maxf(0, Space.SEA + 1 - p.l.y)
	elif not Space.flat(pl): line = "ALT %s" % Ui.dist_text(maxf(0, p.l.y - Space.SEA))
	_text(Vector2(520, 212), line, 19, Color(0.85, 0.97, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 240)
	_draw.draw_rect(Rect2(530, 226, 220, 5), Color(TEAL, 0.18))
	_draw.draw_rect(Rect2(530, 226, 220 * clampf(absf(p.speed) / maxf(1.0, p.c.ents.ships[p.veh].get("top", 90.0)), 0, 1), 5), TEAL)
