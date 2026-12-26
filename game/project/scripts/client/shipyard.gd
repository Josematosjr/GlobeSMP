class_name Shipyard
extends Control
## The mechanic's screen: the player's ship turning on the left, what can be built in or its paints on the right.
## Prices and effects come from data/space.json, the server has the last word (server/part_space.gd).

const WIDE := 520.0
const LOOKS := {"guns": "damage", "engines": "speed", "shield": "armor", "hold": "box"} ## glyphs
var c
var stand: Trade.Stand
var page := "refit"
var money := Kit.label("", 18, Kit.WARM)
var tabs := Kit.row([], 6)
var list := Kit.col([], 8)
var bars := Kit.col([], 5)
var model: Vehicle
var stage: SubViewport
var cam: Camera3D
var trying := "" ## a paint the pointer is over
var _shown := ""

var id := "" ## the ship that is worked on

func ship() -> Dictionary: return c.ents.ships.get(id, {})
## The player's ships on this world or station, those that are here first.
func _own() -> Array: return c.ents.ships.values().filter(func(s): return s.owner == c.my_id and Ships.is_ship(s.item) and s.b == c.view.body)

func open(client, d: Trade.Stand, what: String) -> void:
	c = client
	stand = d
	page = what
	theme = Kit.theme()
	set_anchors_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.03, 0.4)
	dim.set_anchors_preset(PRESET_FULL_RECT)
	add_child(dim)
	var all := _own()
	if all: id = all[0].id
	var s := ship()
	var name_: String = Data.item_name(s.item) if s else "No ship"
	var head := Kit.row([Kit.head("Shipyard", 21, Kit.WARM), Kit.label("%s, %s" % [name_, Ships.spec(s.item)["class"]] if s else "", 15, Kit.DIM), Kit.space(), money, Kit.keys("[key:Esc] Back", 14, Kit.DIM)], 14)
	var which := Kit.row([], 6)
	if all.size() > 1: for q in all: which.add_child(Kit.button(Data.item_name(q.item), func():
		id = q.id
		_model()
		fill()))
	var left := Kit.col([_stage(), which, bars] if all.size() > 1 else [_stage(), bars], 10)
	var p := Kit.panel(20)
	p.add_child(Kit.col([head, tabs, Kit.row([left, Kit.scroll(list, WIDE, 500)], 18)], 12))
	var cc := CenterContainer.new()
	cc.set_anchors_preset(PRESET_FULL_RECT)
	cc.add_child(p)
	add_child(cc)
	fill()

func _stage() -> Control:
	var box := SubViewportContainer.new()
	box.stretch = true
	box.custom_minimum_size = Vector2(400, 330)
	box.mouse_filter = MOUSE_FILTER_IGNORE
	stage = SubViewport.new()
	stage.own_world_3d = true
	stage.transparent_bg = true
	stage.msaa_3d = Viewport.MSAA_4X
	box.add_child(stage)
	cam = Camera3D.new()
	cam.fov = 30
	stage.add_child(cam)
	for q in [[Vector3(0.45, -0.7, -0.6), 1.8, Color(1, 0.95, 0.88)], [Vector3(-0.9, -0.1, 0.5), 0.9, Color(0.45, 0.65, 1.0)]]:
		var l := DirectionalLight3D.new()
		l.transform.basis = Basis.looking_at(q[0], Vector3.UP)
		l.light_energy = q[1]
		l.light_color = q[2]
		stage.add_child(l)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.5, 0.58, 0.75)
	stage.add_child(we)
	_model()
	box.draw.connect(func(): box.draw_style_box(Kit.box(Color(0.02, 0.035, 0.09, 0.6), 4, 0, Color(Kit.LINE, 0.5)), Rect2(Vector2.ZERO, box.size)))
	return box

func _model() -> void:
	if model: model.queue_free()
	model = null
	var s := ship()
	if s.is_empty(): return
	var o := Ships.spec(s.item)
	model = Vehicle.new().build(s.item)
	stage.add_child(model)
	model.rotation.y = 2.6
	var far: float = maxf(o.half, o.long) * 3.3
	cam.transform = Transform3D(Basis(), Vector3(0, o.high * 0.5 + far * 0.32, far)).looking_at(Vector3(0, o.high * 0.42, 0))

func _process(dt: float) -> void:
	var on := Controls.pointed(get_viewport())
	if on: trying = on.get_meta("paint", "") # what the mouse or the controller points at
	if model:
		model.rotate_y(dt * 0.45)
		model.wear({"paint": trying if trying else ship().get("fit", {}).get("paint", "white")})
	var now := "%s %s" % [c.stats.get("credits", 0), hash(c.inv)]
	if now != _shown: fill()

func turn(to: String) -> void:
	page = to
	trying = ""
	c.sfx.play("pop", -10)
	fill()

func fill() -> void:
	_shown = "%s %s" % [c.stats.get("credits", 0), hash(c.inv)]
	money.text = Kit.money(c.stats.get("credits", 0))
	Kit.clear(tabs)
	tabs.set_meta("turn", func(_by: int): turn("paint" if page == "refit" else "refit"))
	for w in ["refit", "paint"]:
		tabs.add_child(Kit.button(Trade.data().services[w].name, func(): turn(w), w == page))
	tabs.add_child(Kit.button("Back to the counter", func(): c.part("trade").show_shop()))
	Kit.clear(list)
	Kit.clear(bars)
	var s := ship()
	if s.is_empty():
		list.add_child(Kit.label("None of your ships is here. Land it here, then come back.", 15, Kit.TEXT, true))
		return
	_numbers(s)
	if page == "refit": for what in Refit.book().refits: list.add_child(_step(s, what))
	else: _paints(s)

## What the ship can do now, next to what a ship could have at most.
func _numbers(s: Dictionary) -> void:
	var v := Refit.vehicle(s)
	var top := {"item": s.item, "fit": {"guns": 3, "engines": 3, "shield": 3, "hold": 3}}
	var hit := func(o: Dictionary) -> float: return float(Arms.shot(Refit.shot(-1)).hit) * Refit.guns(o).hit
	for q in [["Speed", float(v.speed_low), float(Refit.vehicle(top).speed_low), "%d m/s in the air" % int(v.speed_low)], ["Blasters", hit.call(s), hit.call(top), "%d damage in space" % roundi(hit.call(s))],
		["Shield", Refit.shield(s), Refit.shield(top), "%d, and a hull of %d" % [Refit.shield(s), Refit.hull(s)]], ["Hold", float(v.cargo), float(Refit.vehicle(top).cargo), "%d slots" % int(v.cargo)]]:
		var share: float = q[1] / q[2]
		var line := Control.new()
		line.custom_minimum_size = Vector2(400, 5)
		line.draw.connect(func():
			line.draw_rect(Rect2(0, 0, 400, 5), Color(Kit.LINE, 0.35))
			line.draw_rect(Rect2(0, 0, 400 * share, 5), Kit.ACCENT))
		bars.add_child(Kit.col([Kit.row([Kit.label(q[0], 14), Kit.space(), Kit.label(q[3], 13, Kit.DIM)]), line], 2))

func _step(s: Dictionary, what: String) -> Control:
	var o: Dictionary = Refit.book().refits[what]
	var n := Refit.level(s, what)
	var most := Refit.steps(what).size()
	var pips := Control.new()
	pips.custom_minimum_size = Vector2(most * 22, 14)
	pips.size_flags_vertical = SIZE_SHRINK_CENTER
	pips.draw.connect(func(): for i in most: pips.draw_rect(Rect2(i * 22, 3, 17, 7), Kit.ACCENT if i < n else Color(Kit.LINE, 0.5)))
	var inner := Kit.col([Kit.row([Kit.head(o.name, 16), pips, Kit.space()], 10)], 6)
	if n > 0: inner.add_child(Kit.label("Built in: %s. %s." % [Refit.steps(what)[n - 1].name, Refit.steps(what)[n - 1].says], 13, Kit.DIM, true))
	if n < most:
		var q: Dictionary = Refit.steps(what)[n]
		var free: bool = c.creative()
		var ok: bool = free or c.stats.get("credits", 0) >= int(q.credits)
		var need := Kit.row([], 12)
		for i in q.parts:
			var have := Game.count_of(c.inv, i[0])
			ok = ok and (free or have >= int(i[1]))
			var one := Kit.row([Kit.icon(Tex.icon(i[0]), 28), Kit.col([
				Kit.label("%d/%d" % [mini(have, int(i[1])), int(i[1])], 14, Kit.GOOD if have >= int(i[1]) or free else Kit.BAD),
				Kit.label(Data.item_name(i[0]).trim_suffix(" Ingot"), 11, Kit.DIM)], -3)], 4)
			one.set_meta("item", i[0])
			one.tooltip_text = Data.item_name(i[0])
			one.mouse_filter = MOUSE_FILTER_PASS
			need.add_child(one)
		var b := Kit.sized(Kit.button("Build in  " + Kit.money(int(q.credits)), func(): Net.act("trade_serve", ["refit", [what, id]]), ok), 150) as Button
		b.disabled = not ok
		inner.add_child(Kit.label("Next: %s. %s." % [q.name, q.says], 14, Kit.TEXT, true))
		inner.add_child(Kit.row([need, Kit.space(), b]))
	else: inner.add_child(Kit.label("Nothing better exists.", 14, Kit.GOOD))
	return _card(inner)

func _card(inner: Control) -> Control:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Kit.box(Color(0.02, 0.035, 0.09, 0.75), 6, 12, Color(Kit.LINE, 0.6)))
	box.custom_minimum_size.x = WIDE - 14
	box.add_child(inner)
	return box

func _paints(s: Dictionary) -> void:
	var now: String = s.get("fit", {}).get("paint", "white")
	list.add_child(Kit.label("Point at a paint to see it on your ship.", 14, Kit.DIM))
	for k in Refit.book().paints:
		var o: Dictionary = Refit.book().paints[k]
		var dot := Control.new()
		dot.custom_minimum_size = Vector2(58, 30)
		dot.draw.connect(func():
			dot.draw_style_box(Kit.box(Color(o.hull), 5), Rect2(0, 0, 58, 30))
			dot.draw_rect(Rect2(38, 0, 9, 30), Color(o.mark)))
		var cost := int(o.credits)
		var b := Kit.sized(Kit.button("On your ship" if k == now else "Paint  " + Kit.money(cost), func(): Net.act("trade_serve", ["paint", [k, id]])), 140) as Button
		b.disabled = k == now or c.stats.get("credits", 0) < cost and not c.creative()
		var row := _card(Kit.row([dot, Kit.label(o.name, 16), Kit.space(), b], 12))
		for n in [row, b]: n.set_meta("paint", k)
		row.mouse_filter = MOUSE_FILTER_PASS
		list.add_child(row)
