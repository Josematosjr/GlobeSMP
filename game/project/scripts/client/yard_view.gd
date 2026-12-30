class_name YardView
extends Control
## The shipyard at the ship itself. While the player's ship stands in a yard and they walk around it, every part of it has a
## sign with a line to where it sits. E on the one they look at opens a card beside the ship: what can be built in, its price
## and what it costs in flight. Whatever they point at there is on the ship at once, for their eyes only, until they pay.
## Rules: refit.gd and server/yards.gd. Numbers: data/space.json. Nothing of this exists away from a yard.
## A boat at its own dock is worked on the same way, with materials only (data/boats.json).

const FAR := 26.0
const WIDE := 400.0
const NAMES := {"guns": "Blasters", "engines": "Engines and fuel", "shield": "Shield", "hold": "Cargo hold", "paint": "Paint and looks", "hull": "Hull",
	"motor": "Motors", "plates": "Hull plating", "locker": "Lockers", "harpoon": "Harpoon gun"}

var c
var id := "" ## the ship they stand at
var near := "" ## the part they look at
var open := "" ## the part whose card is open
var card: Control
var list := Kit.col([], 9)
var signs := {} ## part -> {"box", "text", "sub"}
var spots := {} ## part -> where it is on the screen now, only those that show
var trying := {} ## what the pointer is over: part -> step, or paint
var worn := "" ## what the ship shows now
var _shown := ""
var _in := 0.0
var _aside := 0.0 ## how far the view has moved for the card

func setup(client) -> void:
	c = client
	theme = Kit.theme()
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for k in NAMES:
		var t := Kit.keys("", 15)
		var s := Kit.label("", 12, Kit.DIM)
		var b := PanelContainer.new()
		b.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(Kit.col([t, s], -1))
		b.visible = false
		add_child(b)
		signs[k] = {"box": b, "text": t, "sub": s}

func ship() -> Dictionary: return c.ents.ships.get(id, {})
func parts() -> Array: return Refit.parts(ship().item) + ["paint", "hull"] if ship() else []

## The player's own ship in a yard close to them, or "".
func _find() -> String:
	if c.view.body < 0 or c.player.veh != "" or c.state != "play" or c.hide_ui: return ""
	for s in c.ents.ships.values():
		if s.owner != c.my_id or s.b != c.view.body or s.pilot != 0 or s.has("ferry") or s.has("lent") or not s.node.visible: continue
		if (s.node.position as Vector3).distance_to(c.player.l) < FAR and not Refit.yard(s).is_empty() and (card != null and s.id == id or _seen(s)): return s.id
	return ""

## Is some of the ship in sight, so its labels don't show through a hill or a wall?
var _sight := {} ## ship -> [seen, when to look again]
func _seen(s: Dictionary) -> bool:
	var was: Array = _sight.get(s.id, [false, 0.0])
	if c.now < was[1]: return was[0]
	var from: Vector3 = c.view.cam.position
	var o := Ships.spec(s.item)
	var on := false
	for p: Vector3 in [Vector3(0, o.high * 0.6, 0), Vector3(0, o.high * 0.5, -o.long * 0.6), Vector3(0, o.high * 0.7, o.long * 0.6)]:
		var go: Vector3 = s.node.transform * p - from
		on = on or go.length() < 2.0 or Arms.wall(c.view.here(), c.view.ox, c.view.oz, from, go.normalized(), go.length()).is_empty()
	_sight = {s.id: [on, c.now + 0.25]}
	return on

func step(dt: float) -> void:
	var now := _find()
	if now != id:
		if card: shut()
		_wear({})
		id = now
	_in = move_toward(_in, 1.0 if id != "" and (c.menu == null or card != null) and c.ui.name_ == "" else 0.0, dt * 4.0)
	visible = _in > 0.0 and id != ""
	if card and c.menu != card: card = null
	if card == null: open = ""
	_aside = move_toward(_aside, 1.0 if card else 0.0, dt * 3.0)
	c.view.cam.h_offset = smoothstep(0.0, 1.0, _aside) * 2.6 # the ship makes room for the card
	if not visible: return
	modulate.a = _in
	if card:
		var on := Controls.pointed(get_viewport())
		if on: trying = on.get_meta("try", {})
		_wear(trying)
		if _state() != _shown: fill()
	elif worn != "": _wear({})
	_place()

func _state() -> String:
	var s := ship()
	return "%s %d %.2f %.2f %s %s %s" % [c.stats.get("credits", 0), hash(c.inv), Refit.tank(s), float(s.get("dent", 0.0)), s.get("fit", {}), open, id]

## What the ship shows to its owner: how it is, with what they are looking at.
func _wear(with: Dictionary) -> void:
	var s := ship()
	if str(with) == worn or s.is_empty(): return
	worn = str(with) if with else ""
	var fit: Dictionary = s.get("fit", {}).duplicate()
	fit.merge(with, true)
	s.node.wear(fit)

# ------------------------------------------------------------------ the signs
func _place() -> void:
	var s := ship()
	var cam: Camera3D = c.view.cam
	var mid := size / 2
	var o := Ships.spec(s.item)
	var heart := cam.unproject_position(s.node.transform * Vector3(0, o.high * 0.5, 0)) if not cam.is_position_behind(s.node.transform * Vector3(0, o.high * 0.5, 0)) else mid
	spots.clear()
	var best := 1e9
	var was := near
	near = ""
	for k in parts():
		var at: Vector3 = ShipKit.spot(s.item, k)
		var places := [s.node.transform * at, s.node.transform * (at * Vector3(-1, 1, 1))] # of a pair the one on this side
		places.sort_custom(func(a, b): return a.distance_squared_to(cam.position) < b.distance_squared_to(cam.position))
		if cam.is_position_behind(places[0]): continue
		var p := cam.unproject_position(places[0])
		if p.x < -60 or p.y < -60 or p.x > size.x + 60 or p.y > size.y + 60: continue
		spots[k] = p
		var d := p.distance_to(mid) * (0.8 if k == was else 1.0)
		if d < best and d < size.y * 0.42:
			best = d
			near = k
	if card: near = open
	var taken: Array[Rect2] = []
	if card == null: taken.append(Rect2(mid + Vector2(-170, 18), Vector2(340, 76))) # what the keys do, below the aim
	var order := parts().filter(func(k): return spots.has(k))
	order.sort_custom(func(a, b): return spots[a].y < spots[b].y)
	for k in signs: signs[k].box.visible = spots.has(k)
	for k in order:
		var g: Dictionary = signs[k]
		var hot: bool = k == near
		g.text.text = ("[key:E] " if hot and card == null else "") + NAMES[k]
		g.sub.text = _sub(k)
		var look := "%s" % hot
		if g.get("look", "") != look:
			g.look = look
			g.box.add_theme_stylebox_override("panel", Kit.box(Color(0.03, 0.05, 0.12, 0.86 if hot else 0.62), 5, 8, Color(Kit.WARM if hot else Kit.LINE, 0.95 if hot else 0.4)))
		g.box.reset_size()
		var out: Vector2 = (spots[k] - heart)
		out = Vector2(signf(out.x) if absf(out.x) > 1.0 else 1.0, clampf(out.y / 90.0, -1.0, 0.3) - 0.35)
		var want := Rect2(spots[k] + out * Vector2(72, 62) - Vector2(g.box.size.x if out.x < 0 else 0.0, g.box.size.y * 0.5), g.box.size)
		var room := size - want.size - Vector2(14 + (WIDE + 60 if card else 0.0), 120)
		for i in 12:
			want.position = want.position.clamp(Vector2(14, 60), room)
			var hit := taken.filter(func(r: Rect2) -> bool: return r.grow(5).intersects(want))
			if hit.is_empty(): break
			want.position.y = hit[0].end.y + 6.0
		taken.append(want)
		g.want = want.position
		var from: Vector2 = g.get("at", want.position)
		g.at = want.position if from.distance_to(want.position) > 260.0 else from.lerp(want.position, 0.35) # calm while walking
		g.box.position = (g.at as Vector2).round()
	queue_redraw()

func _sub(k: String) -> String:
	var s := ship()
	if k == "paint": return Refit.looks("paint").get(Refit.look(s.get("fit", {}), "paint"), {}).get("name", "")
	if k == "hull": return "Dented, %d%% left" % roundi(100.0 * (1.0 - float(s.dent))) if float(s.get("dent", 0.0)) > 0.005 else "In good shape"
	var n := Refit.level(s, k)
	return Refit.steps(k)[n - 1].name if n > 0 else "As it was built"

func _draw() -> void:
	for k in spots:
		var g: Dictionary = signs[k]
		if not g.box.visible: continue
		var hot: bool = k == near
		var col := Color(Kit.WARM if hot else Color.WHITE, 0.95 if hot else 0.6)
		var r := Rect2(g.box.position, g.box.size)
		var p: Vector2 = spots[k]
		var end := Vector2(r.position.x if p.x < r.position.x else (r.end.x if p.x > r.end.x else p.x), clampf(r.get_center().y, r.position.y, r.end.y))
		if p.x >= r.position.x and p.x <= r.end.x: end.y = r.position.y if p.y < r.position.y else r.end.y
		draw_line(p, end, Color(0, 0, 0, 0.35), 4.0, true)
		draw_line(p, end, col, 1.6, true)
		draw_circle(p, 6.0, Color(0, 0, 0, 0.4))
		draw_circle(p, 4.0 if hot else 3.0, col)

# ------------------------------------------------------------------ the card
func key(k: Key) -> bool:
	if k != KEY_E or near == "" or _in < 0.5 or card: return false
	show_part(near)
	return true

func show_part(k: String) -> void:
	open = k
	trying = {}
	c.sfx.play("pop", -10)
	if card == null:
		card = Control.new()
		card.theme = Kit.theme()
		card.set_anchors_preset(PRESET_FULL_RECT)
		var p := Kit.panel(18)
		p.name = "panel"
		card.add_child(p)
		list = Kit.col([], 9)
		list.custom_minimum_size.x = WIDE
		p.add_child(list)
		c.show_menu(card)
	fill()

func shut() -> void:
	if card and c.menu == card: c.show_menu(null)
	card = null
	open = ""
	_wear({})

func fill() -> void:
	_shown = _state()
	var s := ship()
	if s.is_empty() or card == null: return
	for n in list.get_children(): # at once, or the card keeps the height of the old one
		list.remove_child(n)
		n.queue_free()
	var yard := Refit.yard(s)
	var title := Kit.row([Kit.head(NAMES[open], 20, Kit.WARM)], 10)
	if not Refit.is_boat(s.item): for n in [Kit.space(), Kit.label(Kit.money(c.stats.get("credits", 0)), 16, Kit.WARM)]: title.add_child(n)
	list.add_child(title)
	list.add_child(Kit.label("%s, %s. %s" % [Data.item_name(s.item), Ships.spec(s.item)["class"], yard.get("name", "")], 13, Kit.DIM))
	match open:
		"paint": _looks(s)
		"hull": _hull(s)
		_:
			_steps(s, open, yard)
			if open == "engines": _fuel(s)
	list.add_child(_numbers(s))
	var turn := func(by: int): show_part(parts()[posmod(parts().find(open) + by, parts().size())])
	var tabs := Kit.row([Kit.button("Previous part", func(): turn.call(-1)), Kit.button("Next part", func(): turn.call(1)), Kit.space(), Kit.keys("[key:Esc] Done", 14, Kit.DIM)], 8)
	tabs.set_meta("turn", turn)
	list.add_child(tabs)
	_dock.call_deferred()

func _dock() -> void:
	if card == null: return
	var p: Control = card.get_node("panel")
	p.reset_size()
	p.position = Vector2(size.x - p.size.x - 34.0, (size.y - p.size.y) * 0.5).round()

func _box(inner: Control, strong := false) -> PanelContainer:
	var b := PanelContainer.new()
	b.add_theme_stylebox_override("panel", Kit.box(Color(0.02, 0.035, 0.09, 0.75), 6, 10, Color(Kit.WARM if strong else Kit.LINE, 0.6)))
	b.add_child(inner)
	return b

func _act(what: String, more := "") -> Callable: return func(): Net.act("space_yard", [what, more, id])

func _steps(s: Dictionary, what: String, yard: Dictionary) -> void:
	var n := Refit.level(s, what)
	var can := int(yard.get("does", {}).get(what, 0))
	for i in Refit.steps(what).size():
		var q: Dictionary = Refit.steps(what)[i]
		var state := Kit.label("Built in" if i == n - 1 else "", 13, Kit.GOOD)
		var inner := Kit.col([Kit.row([Kit.label(q.name, 16, Kit.TEXT if i >= n - 1 else Kit.DIM), Kit.space(), state], 8)], 3)
		if i >= n - 1:
			inner.add_child(Kit.label(q.says, 13, Kit.GOOD, true))
			inner.add_child(Kit.label(q.but, 13, Color(1.0, 0.68, 0.45), true))
		if i == n and i >= can: inner.add_child(Kit.label("The station's shipyard builds this in." if can >= 2 else "A shipyard in a large town or the station builds this in.", 13, Kit.DIM, true))
		elif i == n:
			var free: bool = c.creative()
			var ok: bool = free or c.stats.get("credits", 0) >= int(q.get("credits", 0))
			var need := Kit.row([], 10)
			for e in q.parts:
				var have := Game.count_of(c.inv, e[0])
				ok = ok and (free or have >= int(e[1]))
				var one := Kit.row([Kit.icon(Tex.icon(e[0] if Data.items.has(e[0]) else Data.groups[e[0]][0]), 26), Kit.label("%d/%d" % [mini(have, int(e[1])), int(e[1])], 13, Kit.GOOD if have >= int(e[1]) or free else Kit.BAD)], 3)
				one.set_meta("item", e[0])
				one.tooltip_text = Data.item_name(e[0])
				one.mouse_filter = MOUSE_FILTER_PASS
				need.add_child(one)
			var b := Kit.button("Build in" + ("  " + Kit.money(int(q.credits)) if q.has("credits") else ""), _act("refit", what), ok)
			b.disabled = not ok
			b.set_meta("try", {what: i + 1})
			inner.add_child(Kit.row([need, Kit.space(), b], 8))
		var box := _box(inner, i == n and i < can)
		box.mouse_filter = MOUSE_FILTER_PASS
		box.set_meta("try", {what: i + 1}) # the later steps can be looked at too
		if i > n: box.modulate.a = 0.72
		list.add_child(box)

func _fuel(s: Dictionary) -> void:
	var t := Refit.tank(s)
	var cell: bool = Game.count_of(c.inv, "fuel_cell") > 0 and t <= 1.0 - float(Refit.book().fuel.cell) * 0.6
	var b := Kit.button("Full" if t >= 0.995 else ("Use a fuel cell" if cell else "Fill up  " + Kit.money(Refit.fuel_cost(s))), _act("fuel"))
	b.disabled = t >= 0.995
	list.add_child(_box(Kit.col([Kit.row([Kit.label("Tank %d%%" % roundi(t * 100), 16), Kit.space(), b], 8), Kit.label("Only the boost burns fuel. A parked ship fills up by itself in %d minutes." % int(Refit.book().fuel.fills), 13, Kit.DIM, true)], 4)))

func _hull(s: Dictionary) -> void:
	var dent := float(s.get("dent", 0.0))
	if Refit.is_boat(s.item): return list.add_child(_box(Kit.col([Kit.label("%d%% of the hull is left" % roundi(100 - dent * 100), 16), Kit.label("It mends by itself while it lies at this dock, all of it in %d seconds. If it ever sinks, it comes back here." % int(Refit.boats().mend), 13, Kit.DIM, true)], 4)))
	if dent <= 0.005: return list.add_child(_box(Kit.label("No dents. Hits that get through the shield leave some, and they stay until a mechanic takes them out.", 14, Kit.DIM, true)))
	var cost := Refit.repair_cost(s)
	var b := Kit.button("Repair  " + Kit.money(cost), _act("repair"), true)
	b.disabled = c.stats.get("credits", 0) < cost and not c.creative()
	list.add_child(_box(Kit.col([Kit.row([Kit.label("%d%% of the hull is left" % roundi(100 - dent * 100), 16), Kit.space(), b], 8), Kit.label("Without repairs your ship can take that much less.", 13, Kit.DIM, true)], 4)))

const TABS := {"paint": "Paint", "decal": "Emblem", "trail": "Trail", "lights": "Lights"}
var tab := "paint"
var _pictures := {} ## emblem -> its picture

func _looks(s: Dictionary) -> void:
	if Refit.is_boat(s.item): tab = "paint"
	else:
		var row := Kit.row([], 6)
		for k in TABS:
			var b := Kit.button(TABS[k], func():
				tab = k
				fill())
			b.disabled = k == tab
			b.size_flags_horizontal = SIZE_EXPAND_FILL
			row.add_child(b)
		list.add_child(row)
	_choices(s, tab)

## One of the squares of data/decals.map.
func _picture(cell: int) -> Texture2D:
	if not _pictures.has(cell):
		var all: Texture2D = Hull.paint().get_shader_parameter("emblems")
		var im := all.get_image()
		im.clear_mipmaps()
		var one := im.get_region(Rect2i(cell % 4 * 128, cell / 4 * 128, 128, 128))
		var out := Image.create(128, 128, false, Image.FORMAT_LA8)
		for y in 128: for x in 128: out.set_pixel(x, y, Color(1, 1, 1, one.get_pixel(x, y).r))
		out.resize(40, 40, Image.INTERPOLATE_LANCZOS)
		_pictures[cell] = ImageTexture.create_from_image(out)
	return _pictures[cell]

func _swatch(on: Control, what: String, o: Dictionary, s: Dictionary) -> void:
	var r := Rect2(Vector2.ZERO, on.size)
	match what:
		"paint":
			on.draw_style_box(Kit.box(Color(o.hull), 5), r)
			on.draw_rect(Rect2(on.size.x - 30, 0, 12, on.size.y), Color(o.mark))
		"decal":
			var paint: Dictionary = Refit.looks("paint")[Refit.look(s.get("fit", {}), "paint")]
			on.draw_style_box(Kit.box(Color(paint.hull), 5), r)
			if o.has("cell"): on.draw_texture_rect(_picture(o.cell), Rect2(r.get_center() - Vector2(18.0 * o.get("wide", 1.0), 18), Vector2(36.0 * o.get("wide", 1.0), 36)), false, Color(paint.mark))
		_:
			on.draw_style_box(Kit.box(Color(0.02, 0.03, 0.07), 5), r)
			if not o.has("color"): return
			var a := Color(o.color)
			var b := Color(o.get("end", o.color))
			if what == "lights": for i in 6: on.draw_rect(Rect2(10 + i * (on.size.x - 20) / 6.0, r.get_center().y - 2, (on.size.x - 20) / 6.0 - 5, 4), a)
			else: for i in 24: on.draw_rect(Rect2(8 + i * (on.size.x - 16) / 24.0, r.get_center().y - 5.0 * (1.0 - i / 26.0), (on.size.x - 16) / 24.0 + 0.5, 10.0 * (1.0 - i / 26.0)), Color(a.lerp(b, i / 23.0), 1.0 - i / 25.0))

func _choices(s: Dictionary, what: String) -> void:
	var now := Refit.look(s.get("fit", {}), what)
	var g := GridContainer.new()
	g.columns = 3
	for k in ["h_separation", "v_separation"]: g.add_theme_constant_override(k, 8)
	for k in Refit.looks(what):
		var o: Dictionary = Refit.looks(what)[k]
		var dot := Control.new()
		dot.custom_minimum_size = Vector2(112, 40 if what == "decal" else 26)
		dot.mouse_filter = MOUSE_FILTER_IGNORE
		dot.draw.connect(func(): _swatch(dot, what, o, s))
		var dye: String = Refit.boats().coat[k] if Refit.is_boat(s.item) else ""
		var ok: bool = c.creative() or (Game.count_of(c.inv, dye) > 0 if dye else c.stats.get("credits", 0) >= int(o.credits))
		var b := Kit.button("On it now" if k == now else (Data.item_name(dye) if dye else (Kit.money(int(o.credits)) if int(o.credits) > 0 else "Take it off")), _act(what, k), false)
		b.disabled = k == now or not ok
		b.set_meta("try", {what: k})
		var box := _box(Kit.col([dot, Kit.label(o.name, 13), b], 5), k == now)
		box.mouse_filter = MOUSE_FILTER_PASS
		box.set_meta("try", {what: k})
		g.add_child(box)
	list.add_child(g)

## What the ship can do, and what it could with the step the pointer is over.
func _numbers(s: Dictionary) -> Control:
	var out := Kit.col([], 4)
	var boat := Refit.is_boat(s.item)
	var most := [1.0, 1.0, 1.0, 1.0, 1.0]
	for item in Refit.boats().hulls if boat else Refit.book().ships:
		for what in Refit.parts(item):
			for k in Refit.steps(what).size() + 1:
				var n := values({"item": item, "fit": {what: k}})
				for i in n.size(): most[i] = maxf(most[i], n[i])
	var bars := Control.new()
	bars.custom_minimum_size = Vector2(WIDE, 5 * 19)
	bars.draw.connect(func():
		var now := values(ship())
		var tried: Dictionary = ship().duplicate()
		tried.fit = (ship().get("fit", {}) as Dictionary).duplicate()
		tried.fit.merge(trying, true)
		var then := values(tried)
		var f := Kit.bold()
		for i in 5:
			var y := i * 19.0
			var w := WIDE - 172.0
			var a: float = now[i] / most[i] * w
			var b: float = then[i] / most[i] * w
			bars.draw_string(f, Vector2(0, y + 13), Words.say(["Speed", "Turning", "Harpoon" if boat else "Damage", "Hull" if boat else "Shield", "Hold"][i]), HORIZONTAL_ALIGNMENT_LEFT, 90, 13, Kit.DIM)
			bars.draw_rect(Rect2(82, y + 6, w, 6), Color(Kit.LINE, 0.28))
			bars.draw_rect(Rect2(82, y + 6, minf(a, b), 6), Kit.ACCENT)
			if absf(a - b) > 0.5: bars.draw_rect(Rect2(82 + minf(a, b), y + 6, absf(a - b), 6), Kit.GOOD if b > a else Kit.BAD)
			var t := "%d" % roundi(then[i]) if i != 1 else "%d%%" % roundi(then[i] * 100)
			bars.draw_string(f, Vector2(WIDE - 80, y + 13), Words.say(t), HORIZONTAL_ALIGNMENT_RIGHT, 78, 13, Kit.TEXT if absf(a - b) < 0.5 else (Kit.GOOD if b > a else Kit.BAD)))
	var tick := Timer.new()
	tick.wait_time = 0.08
	tick.autostart = true
	tick.timeout.connect(bars.queue_redraw)
	bars.add_child(tick)
	out.add_child(bars)
	return out

static func values(s: Dictionary) -> Array:
	var v := Refit.vehicle(s)
	if Refit.is_boat(s.item): return [float(v.speed_mps), float(v.agile), Refit.harpoon(s).get("hit", 0.0), Refit.hull(s), float(v.cargo)]
	return [float(v.speed_low), float(v.agile), float(Arms.shot(Refit.shot(-1)).hit) * Refit.guns(s).hit, Refit.shield(s), float(v.cargo)]

func _input(e: InputEvent) -> void:
	if card == null or c.menu != card or not e is InputEventKey or not e.pressed or e.echo: return
	if (e.physical_keycode if e.physical_keycode else e.keycode) not in [KEY_ESCAPE, KEY_E]: return
	get_viewport().set_input_as_handled()
	shut()
