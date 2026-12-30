extends ClientPart
## The camera: the right button raises it and zooms, F takes the picture. The best picture of each animal and each place
## is kept on this computer (user://photos) and shown in the field guide, a page of the journal. Rules: scripts/photos.gd.

const DIR := "user://photos/"
const W := 480
const H := 270
var guide := {} ## id -> stars
var zoom := -1 ## place in Photos.ZOOM, -1: the camera is down
var finder: Control
var hint: PanelContainer ## keys, at the upper edge of the finder
var aim := {} ## what the finder sees
var look_at := 0.0
var held := false
var shot: Image
var taking := false
var card: Control
var card_t := 0.0
var flash := 0.0
var thumbs := {}

func setup() -> void:
	finder = Control.new()
	finder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finder.set_anchors_preset(Control.PRESET_FULL_RECT)
	finder.visible = false
	finder.draw.connect(_draw_finder)
	c.ui.hud.add_child(finder)
	hint = PanelContainer.new()
	hint.add_theme_stylebox_override("panel", Kit.box(Color(0.07, 0.09, 0.17, 0.7), 4, 8))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.visible = false
	c.ui.hud.add_child(hint)
	DirAccess.make_dir_recursive_absolute(DIR)

func reset() -> void:
	_down()
	guide = {}
	thumbs.clear()
	if card: card.queue_free()
	card = null

func _down() -> void:
	zoom = -1
	c.player.zoom = 1.0
	finder.visible = false
	hint.visible = false

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"photo_guide": guide = d
		"photo_took": _took(d)
		_: return false
	return true

func use(_t: Dictionary, item: Dictionary) -> bool:
	if item.get("id", "") != "camera": return false
	if held: return true
	held = true
	zoom += 1
	if zoom >= Photos.ZOOM.size(): _down()
	else:
		finder.visible = true
		Kit.clear(hint)
		hint.add_child(Kit.keys("[key:F] Take the picture   [key:RMB] " + ("Closer" if zoom < 2 else "Put it down"), 14))
		c.player.zoom = Photos.ZOOM[zoom] * tan(deg_to_rad(c.opt.fov) * 0.5) / tan(deg_to_rad(Photos.FOV) * 0.5)
	c.sfx.play("click", -8, 1.3)
	return true

func key(k: Key) -> bool:
	if k != KEY_F or zoom < 0 or taking: return false
	_take()
	return true

func says(_t: Dictionary, item: Dictionary) -> String:
	if item.get("id", "") != "camera": return ""
	return "[key:RMB] Raise the camera" if zoom < 0 else " " # the finder says the rest, the middle stays free

func step(dt: float) -> void:
	if held and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): held = false
	if card:
		card_t -= dt
		card.modulate.a = clampf(card_t * 2.0, 0.0, 1.0)
		if card_t <= 0:
			card.queue_free()
			card = null
	if zoom < 0: return
	if c.player.held().get("id", "") != "camera" or c.player.veh != "" or c.view.body < 0: return _down()
	flash = maxf(0.0, flash - dt * 4.0)
	finder.visible = c.ui.name_ == ""
	hint.visible = finder.visible
	look_at -= dt
	if look_at <= 0:
		look_at = 0.15
		aim = _aim()
	finder.queue_redraw()

func _aim() -> Dictionary:
	var best := {}
	var eye: Vector3 = c.player.eye()
	var look: Vector3 = c.player.look()
	for id in c.ents.beasts:
		var a: Dictionary = c.ents.beasts[id]
		if not a.node.visible or a.has("fall"): continue
		var k: Dictionary = Data.animals[a.kind]
		var r := Photos.rate(a.node.position + Vector3(0, k.size[1] * 0.55, 0) - eye, look, Photos.long(k), Photos.ZOOM[zoom])
		if not r.is_empty() and r.worth > best.get("worth", 0.0): best = {"id": k.id, "name": k.name, "stars": r.stars, "worth": r.worth}
	if not best.is_empty(): return best
	var at: Array = c.player.pos()
	for q in Data.places.get(Data.planets[c.view.body].id, []):
		if Quests.off(c.view.body, at, q) > 135.0: continue
		var r := Photos.place(q, c.view.body, at, look, Photos.ZOOM[zoom])
		if not r.is_empty() and r.worth > best.get("worth", 0.0): best = {"id": "place:" + q.id, "name": q.name, "stars": r.stars, "worth": r.worth}
	return best

func _take() -> void:
	taking = true
	c.sfx.play("click", 0, 0.8)
	Net.act("photo_take", [zoom])
	var was: bool = c.hide_ui
	c.hide_ui = true # neither texts nor the own arm belong on the picture
	c.player.hide_hand = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	c.hide_ui = was
	c.player.hide_hand = false
	taking = false
	flash = 1.0
	if im == null or im.is_empty(): return
	var h := mini(im.get_height(), im.get_width() * H / W)
	var w := h * W / H
	im = im.get_region(Rect2i((im.get_width() - w) / 2, (im.get_height() - h) / 2, w, h))
	im.convert(Image.FORMAT_RGB8)
	im.resize(W, H, Image.INTERPOLATE_BILINEAR)
	shot = im

func _took(d: Dictionary) -> void:
	for i in 40: # the answer can be faster than the picture
		if not taking: break
		await get_tree().process_frame
	if d.is_empty() or shot == null: return c.ui.tip("Nothing much on this one")
	if d.better:
		guide[d.id] = d.stars
		shot.save_jpg(_file(d.id), 0.85)
		thumbs.erase(d.id)
	_show(d)
	if d.first or d.better: c.sfx.play("chime", -8, 1.2)
	c.part("quests")._changed()

func _file(id: String) -> String: return DIR + (str(c.my_id) + id).md5_text().left(16) + ".jpg"

## The picture slides in like a print.
func _show(d: Dictionary) -> void:
	if card: card.queue_free()
	var pic := TextureRect.new()
	pic.texture = ImageTexture.create_from_image(shot)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.custom_minimum_size = Vector2(288, 162)
	var words := Kit.row([Kit.grow(Kit.label(d.name, 15, Color("#1b2036"))), stars(d.stars, 16)], 6)
	var v := Kit.col([pic, words], 6)
	if d.first or d.pay > 0: v.add_child(Kit.label(("New in your field guide" if d.first else "Better than the last one") + ("   %d credits" % d.pay if d.pay else ""), 12, Color("#5a627c")))
	card = PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", Kit.box(Color("#f4efe2"), 3, 10))
	card.add_child(v)
	c.ui.hud.add_child(card)
	card.rotation = -0.035
	card.position = Vector2(28, 210)
	card_t = 4.0

static func stars(n: int, px: int) -> Control:
	var t := Control.new()
	t.custom_minimum_size = Vector2(px * 3 + 4, px)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.draw.connect(func(): draw_stars(t, Vector2(px * 0.5, px * 0.5), n, px * 0.5))
	return t
static func draw_stars(on: Control, at: Vector2, n: int, r: float) -> void:
	for i in 3:
		var l := PackedVector2Array()
		for k in 10: l.append(at + Vector2(i * (r * 2 + 2), 0) + Vector2.UP.rotated(k * PI / 5) * (r if k % 2 == 0 else r * 0.45))
		on.draw_colored_polygon(l, Color("#ffb42e") if i < n else Color(0.5, 0.55, 0.66, 0.45))

func _draw_finder() -> void:
	var s := finder.size
	var h := minf(s.y, s.x * H / W) * 0.78
	var r := Rect2(s / 2 - Vector2(h * W / H, h) / 2, Vector2(h * W / H, h))
	hint.position = Vector2(s.x / 2 - hint.size.x / 2, r.position.y + 10)
	var line := Color(1, 1, 1, 0.85)
	for q in [[r.position, 1, 1], [Vector2(r.end.x, r.position.y), -1, 1], [Vector2(r.position.x, r.end.y), 1, -1], [r.end, -1, -1]]:
		finder.draw_rect(Rect2(q[0], Vector2(46 * q[1], 4 * q[2])).abs(), line)
		finder.draw_rect(Rect2(q[0], Vector2(4 * q[1], 46 * q[2])).abs(), line)
	var f := Kit.bold()
	finder.draw_string(f, r.position + Vector2(22, 38), Words.say("x%d" % int(Photos.ZOOM[zoom])), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, line)
	if not aim.is_empty():
		var w := f.get_string_size(Words.say(aim.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var at := Vector2(s.x / 2 - w / 2 - 34, r.end.y - 30)
		finder.draw_style_box(Kit.box(Color(0.07, 0.09, 0.17, 0.7), 4), Rect2(at + Vector2(-14, -25), Vector2(w + 96, 38)))
		finder.draw_string(f, at, Words.say(aim.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, line if guide.has(aim.id) else Color("#ffd36b"))
		draw_stars(finder, at + Vector2(w + 20, -7), aim.stars, 8)
	if flash > 0: finder.draw_rect(Rect2(Vector2.ZERO, s), Color(1, 1, 1, flash * 0.8))

# ------------------------------------------------------------------ the field guide
func pages() -> Array:
	return [["guide", "Field guide", _page, Data.animals.filter(func(a): return guide.has(a.id)).size(), Data.animals.size()]]

func _page() -> Control:
	var v := Kit.col([], 10)
	if guide.is_empty(): v.add_child(Kit.keys("Make a camera at the crafting table, hold it and press [key:RMB@foot]. Animals, ruins, towns and wonders all belong in here. The first picture of each is worth a few credits, and a better one a few more.", 14, Kit.DIM, 520))
	for world in ["earth", "oruna"]:
		var l := Data.animals.filter(func(a): return a.get("planet", "earth") == world)
		v.add_child(Kit.head("Animals of %s  %d / %d" % [Data.planets[Data.planet_index[world]].name, l.filter(func(a): return guide.has(a.id)).size(), l.size()], 15))
		v.add_child(_grid(l.map(func(a): return [a.id, a.name, _home(world, a)])))
	var seen: Array = guide.keys().filter(func(i): return i.begins_with("place:"))
	v.add_child(Kit.head("Places  %d" % seen.size(), 15))
	if seen.is_empty(): v.add_child(Kit.label("None yet.", 13, Kit.DIM))
	v.add_child(_grid(seen.map(func(i): return [i, Quests.place(i.substr(6)).get("name", "?"), ""])))
	return Kit.scroll(v, 0, 0)

func _home(world: String, a: Dictionary) -> String:
	for b in Data.planets[Data.planet_index[world]].get("biomes", []): if b.id in a.get("biomes", []) or a.id in b.get("animals", []): return b.name
	return "Somewhere" if a.get("biomes", ["?"]) else "Only when the sky is right"

func _grid(l: Array) -> Control:
	var g := GridContainer.new()
	g.columns = 6
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	for e in l:
		var n := int(guide.get(e[0], 0))
		var pic := TextureRect.new()
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.custom_minimum_size = Vector2(168, 94)
		if n: pic.texture = _thumb(e[0])
		else: # its shadow, as a guess
			pic.modulate = Color(0.32, 0.4, 0.62, 0.55)
			pic.draw.connect(func(): _shadow(pic, e[0]))
		var words := Kit.row([Kit.grow(Kit.label(e[1] if n else "?", 13, Kit.TEXT if n else Kit.DIM)), stars(n, 11) if n else Kit.label(e[2], 11, Kit.DIM)], 4)
		words.get_child(0).clip_text = true
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", Kit.box(Kit.CARD, 4, 5, Color(Kit.LINE, 0.4 if n else 0.15)))
		box.add_child(Kit.col([pic, Kit.sized(words, 168)], 3))
		g.add_child(box)
	return g

## A rough outline out of squares from the size of the animal: long, tall, flat or tiny.
func _shadow(on: Control, id: String) -> void:
	var k: Dictionary = Data.animal_by_id.get(id, {})
	if k.is_empty(): return
	var tall := float(k.size[1])
	var long := float(k.size[2])
	var u: float = 58.0 / maxf(maxf(tall, long * 0.62), 0.75) # tiny ones stay small
	var foot := on.size.y - 12.0
	var mid := on.size.x / 2
	var put := func(x: float, y: float, w: float, h: float) -> void: on.draw_rect(Rect2(Vector2(roundf((mid + x * u) / 4.0) * 4.0, roundf((foot - (y + h) * u) / 4.0) * 4.0), Vector2(maxf(4.0, roundf(w * u / 4.0) * 4.0), maxf(4.0, roundf(h * u / 4.0) * 4.0))), Color.WHITE)
	if k.get("habitat", "land") == "water":
		foot = on.size.y * 0.5 + tall * u * 0.5
		put.call(-long * 0.42, tall * 0.15, long * 0.66, tall * 0.7)
		put.call(long * 0.24, tall * 0.3, long * 0.12, tall * 0.4)
		put.call(long * 0.34, 0.0, long * 0.12, tall)
		return
	var two: bool = k.get("body", "") in ["bird", "biped", "penguin"] or tall > long * 1.3 and long < 1.2
	var leg := tall * (0.28 if two else 0.4)
	put.call(-long * 0.28, leg, long * 0.6, tall * 0.36)
	for x in ([-0.04, 0.12] if two else [-0.26, -0.1, 0.12, 0.26]): put.call(long * x, 0.0, long * 0.07, leg)
	put.call(-long * 0.36, leg + tall * 0.2, long * 0.14, tall * 0.8 - leg)
	put.call(-long * 0.5, tall * 0.8, long * 0.28, tall * 0.2)

func _thumb(id: String) -> Texture2D:
	if not thumbs.has(id):
		var f := _file(id)
		var im := Image.load_from_file(f) if FileAccess.file_exists(f) else null
		thumbs[id] = ImageTexture.create_from_image(im) if im else null # taken on another computer
	return thumbs[id]
