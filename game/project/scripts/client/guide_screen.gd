class_name GuideScreen
extends RefCounted
## The station guide: what one can do on Meridian on the left, the chosen place with its buttons on the right. At a transit
## gate it is also the list of stops: the big button takes the player there at once.

const LIST := 470.0
static var pick := "" ## stays chosen until the next time
var c
var part ## part_guide.gd
var gate := false ## the player stands at a transit gate
var list := Kit.col([], 5)
var side := Kit.col([], 12)

func draw(client) -> void:
	c = client
	part = c.part("guide")
	gate = c.station.place != ""
	c.part("news").drop("guide")
	side.custom_minimum_size.x = 350
	if Guide.find(pick).is_empty(): pick = "trader"
	if gate:
		list.add_child(Kit.head("Stops of the transit gates", 13, Kit.ACCENT))
		list.add_child(_stops(3, func(id): return not id.begins_with("dock"), LIST / 3.0 - 10.0))
		list.add_child(Kit.head("Docks", 13, Kit.ACCENT))
		list.add_child(_stops(6, func(id): return id.begins_with("dock"), LIST / 6.0 - 8.0))
	for g in Guide.data().groups:
		list.add_child(Kit.head(g[0], 13, Kit.ACCENT))
		for id in g[1]: list.add_child(_row(part.place(id)))
	var p := Kit.panel(20)
	p.add_child(Kit.col([c.ui.title("Transit gate" if gate else "Station guide"), Kit.row([Kit.scroll(list, LIST, 440), side], 18)], 12))
	c.ui.center(p)
	_mark()
	_side()

func _row(q: Dictionary) -> Button:
	var b := Kit.button("", func():
		if pick == q.id and Controls.pad: _go() # a second press of the same button goes there
		else:
			pick = q.id
			c.sfx.play("click", -10)
			_mark()
			_side())
	b.custom_minimum_size = Vector2(0, 46)
	var words := Kit.col([Kit.label(q.name, 15), Kit.label(_where(q), 12, Kit.DIM)], 0)
	var line := Kit.row([Kit.icon(Glyph.tex(q.icon), 22), Kit.grow(words)], 12)
	b.add_child(c.ui.full(line))
	line.offset_left = 14
	line.offset_right = -14
	line.offset_top = 3
	for n in [line, words] + line.get_children() + words.get_children(): n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.set_meta("id", q.id)
	if q.id == pick: b.set_meta("first", true)
	return b

func _where(q: Dictionary) -> String: return "Every dock" if q.id == "ship" else ("Below the Market" if q.id == "bounty" else Guide.district(q.pos))

func _stops(wide: int, ok: Callable, w: float) -> GridContainer:
	var g := GridContainer.new()
	g.columns = wide
	for k in ["h_separation", "v_separation"]: g.add_theme_constant_override(k, 6)
	for id in Station.data().places:
		if not ok.call(id): continue
		var b := Kit.button(Station.place(id).name.trim_prefix("Dock ").trim_prefix("The "), func(): c.station.go(id))
		b.custom_minimum_size = Vector2(w, 40)
		b.add_theme_font_size_override("font_size", 13)
		b.disabled = id == c.station.place
		g.add_child(b)
	return g

func _mark() -> void:
	for b in list.get_children(): if b is Button:
		if b.get_meta("id") == pick: b.add_theme_stylebox_override("normal", Kit.box(Kit.CARD_HI, 6, 8, Kit.GLOW))
		else: b.remove_theme_stylebox_override("normal")

func _side() -> void:
	Kit.clear(side)
	var q: Dictionary = part.place(pick)
	var info := PanelContainer.new()
	info.add_theme_stylebox_override("panel", Kit.box(Kit.CARD, 6, 16, Color(Kit.LINE, 0.6)))
	info.add_child(Kit.col([Kit.row([Kit.icon(Glyph.tex(q.icon), 40), Kit.grow(Kit.col([Kit.label(q.name, 21), Kit.label(_where(q), 14, Kit.ACCENT)], 0))], 14), Kit.sized(Kit.label(q.text, 15, Kit.TEXT, true), 316)], 12))
	side.add_child(info)
	var via := Guide.stop(q.pos)
	if gate and via != c.station.place: side.add_child(Kit.sized(Kit.button("Step through to " + Station.place(via).name, _go, true), 0, 48))
	side.add_child(Kit.sized(Kit.button("Show me the way", func(): part.lead(pick), not gate or via == c.station.place), 0, 48 if not gate else 42))
	if not part.goal.is_empty(): side.add_child(Kit.sized(Kit.button("Stop leading me to " + part.goal.name, func():
		part.stop()
		c.ui.close()), 0, 42))
	side.add_child(Kit.space())
	side.add_child(Kit.label("The lights on the floor lead you there." if not gate else "From there, lights on the floor lead you on.", 13, Kit.DIM, true))

func _go() -> void:
	var via := Guide.stop(part.place(pick).pos)
	var to := pick
	part.lead(to)
	if gate and via != c.station.place: c.station.go(via)
