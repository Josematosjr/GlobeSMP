class_name MapView
extends Control
## Map of the 64 by 64 squares this player has visited.

var c
var planet := ""
var mid := Vector2.ZERO ## blocks
var zoom := 0.6 ## pixels per block
var tiles := {}
var budget := 0
static var cache := {}

func setup(client) -> void:
	c = client
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var b: int = c.view.body
	if b < 0 or Data.planets[b].kind == "station": show_planet("earth" if not c.disc.has("oruna") or c.disc.has("earth") else "oruna")
	else:
		show_planet(Data.planets[b].id)
		var p: Array = c.player.pos()
		mid = Vector2(p[0], p[2])

func show_planet(id: String) -> void:
	planet = id
	var d: Dictionary = c.disc.get(id, {})
	if not d.is_empty():
		var k: int = d.keys()[-1]
		mid = Vector2((k >> 16) * 64 + 32, (k & 65535) * 64 + 32)
	queue_redraw()

func at(x: float, z: float) -> Vector2:
	var pl := Space.planet(planet)
	return size / 2 + Vector2(Space.wrap_dx(pl, x - mid.x), z - mid.y) * zoom

func _process(_dt: float) -> void: queue_redraw()

func _draw() -> void:
	draw_style_box(Kit.box(Color(0.015, 0.025, 0.045, 0.9), 8), Rect2(Vector2.ZERO, size))
	budget = 10
	var d: Dictionary = c.disc.get(planet, {})
	var s := maxf(64 * zoom, 2.0)
	var view := Rect2(Vector2(-s, -s), size + Vector2(s, s))
	for k in d:
		var p := at((k >> 16) * 64, (k & 65535) * 64)
		if not view.has_point(p): continue
		var t = tile(k)
		if t == null: draw_rect(Rect2(p, Vector2(s, s)), Color(1, 1, 1, 0.08))
		elif s < 7: draw_rect(Rect2(p, Vector2(s + 0.5, s + 0.5)), t[1])
		else: draw_texture_rect(t[0], Rect2(p, Vector2(s + 0.5, s + 0.5)), false)
	var b: int = Data.planet_index[planet]
	var f := get_theme_default_font()
	for k in c.claims:
		var q: PackedStringArray = k.split(":")
		if int(q[0]) != b: continue
		var p := at(int(q[1]) * 32, int(q[2]) * 32)
		var cl: Dictionary = c.claims[k]
		var col := Color(c.nations[cl.nation].color) if cl.has("nation") and c.nations.has(cl.nation) else Kit.WARM
		var r := Rect2(p, Vector2.ONE * maxf(3, 32 * zoom))
		if view.intersects(r):
			draw_rect(r, Color(col, 0.35))
			draw_rect(r, Color(col, 0.8), false, 1.0)
	var dot := func(x: float, z: float, col: Color, t: String):
		var p := at(x, z)
		if not Rect2(Vector2.ZERO, size).has_point(p): return
		draw_circle(p, 6, Color(0, 0, 0, 0.6))
		draw_circle(p, 4.5, col)
		draw_string_outline(f, p + Vector2(9, 5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.7))
		draw_string(f, p + Vector2(9, 5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col.lightened(0.4))
	for s2 in c.ents.ships.values(): if s2.b == b and s2.owner == c.my_id: dot.call(s2.pos[0], s2.pos[2], Kit.WARM, Data.item(s2.item).name)
	for q in c.ents.people.values(): if q.b == b and q.has("card") and not c.mates.has(q.card.peer): dot.call(q.pos[0], q.pos[2], Color.WHITE, q.card.name)
	for peer in c.mates:
		var q: Dictionary = c.mates[peer]
		if q.b == b and c.ents.people.has(peer): dot.call(q.pos[0], q.pos[2], c.FRIEND, c.ents.people[peer].card.name)
	if c.view.body == b:
		var me: Array = c.player.pos()
		dot.call(me[0], me[2], Kit.ACCENT, "You")
		var p := at(me[0], me[2])
		var dir := Vector2(-sin(c.player.yaw), -cos(c.player.yaw))
		draw_line(p, p + dir * 14, Kit.ACCENT, 2.5, true)
	draw_string(f, Vector2(14, 24), "%s   %s squares found" % [Data.planets[b].name, Kit.commas(d.size())], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Kit.DIM)

func tile(k: int):
	var id := planet + str(k)
	if cache.has(id): return cache[id]
	if budget <= 0: return null
	budget -= 1
	var im := Image.create_from_data(16, 16, false, Image.FORMAT_RGB8, c.view.core(planet).map_tile(k >> 16, k & 65535))
	var one: Image = im.duplicate()
	one.resize(1, 1, Image.INTERPOLATE_BILINEAR)
	cache[id] = [ImageTexture.create_from_image(im), one.get_pixel(0, 0)]
	return cache[id]

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		mid -= e.relative / zoom
		mid.x = fposmod(mid.x, Space.planet(planet).width)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom = clampf(zoom * (1.25 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.8), 0.004, 4.0)
		accept_event()
