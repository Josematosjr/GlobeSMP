class_name Ui
extends CanvasLayer
## All screens. The HUD stays small; every menu is one key away and closes with the same key or Esc.

var c
var root := Control.new()
var hud := Control.new()
var screen: Control = null
var name_ := "" ## open screen
var carry := {} ## {from, count} while moving an item
var box_key := ""
var box := {}
var ex := {}
var hot: Control
var bars: Control
var cross: Control
var card: ItemCard
var chat_box: VBoxContainer
var chat_log: Array = []
var toasts: VBoxContainer
var tut_card: PanelContainer
var pad_list: PadHints
var tip_label: KeyText
var tip_t := 0.0
var info: VBoxContainer
var info_box: PanelContainer
var info_l := [] ## place, biome, time, land
var badge: TextureRect ## the emblem beside the land
var purse: Label ## what the player owns, always in sight
var gain: Label ## and what has just come in or gone out
var _gain := 0
var _gain_t := 0.0
var _owns := -1 ## credits a moment ago, -1: not known yet
var _owns_shown := 0.0
var compass: Control
var name_label: Label
var flight: KeyText
var marks: Control
var hint: KeyText
var cursor: Control
var flash: ColorRect
var wet: ColorRect
var tut = null
var refresh: Callable
var console_text := ""
var console_hist: Array = []
var hist_i := 0
var _unpainted: Array = [] ## [button, item]: pictures still to be drawn
var _painting := false
var hold_name := 0.0
var ground := Kit.BG ## of the panels of the HUD, with a hint of the land, see tint()
var edge := Kit.LINE

var bag: BagScreen
var more := {} ## screens of the parts, see ClientPart.screens()

func setup(client) -> void:
	c = client
	layer = 5
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = Kit.theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_hud()

func full(n: Control) -> Control:
	n.set_anchors_preset(Control.PRESET_FULL_RECT)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return n
func put(n: Control, parent: Control, preset: Control.LayoutPreset, off := Vector2.ZERO) -> Control:
	parent.add_child(n)
	n.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE)
	n.position += off
	return n

# ------------------------------------------------------------------ HUD
## The land lends the HUD a little of its colour (part_mood.gd). The alpha of tone says how much.
func tint(tone: Color) -> void:
	var g := Color(Kit.BG.lerp(Color(tone.r * 0.3, tone.g * 0.3, tone.b * 0.3), tone.a * 0.55), Kit.BG.a)
	if absf(g.r - ground.r) + absf(g.g - ground.g) + absf(g.b - ground.b) < 0.004: return
	ground = g
	edge = Color(Kit.LINE.lerp(tone, tone.a * 0.6), Kit.LINE.a)
	for q in [[info_box, 0.6], [tut_card, Kit.BG.a]]:
		var s: StyleBox = q[0].get_theme_stylebox("panel")
		if s is StyleBoxFlat:
			s.bg_color = Color(ground, q[1])
			s.border_color = Color(edge, s.border_color.a)

func _hud() -> void:
	wet = full(ColorRect.new())
	wet.color = Color(0.1, 0.3, 0.6, 0.0)
	root.add_child(wet)
	flash = full(ColorRect.new())
	flash.color = Color(1, 0.1, 0.1, 0)
	root.add_child(flash)
	root.add_child(full(hud))
	marks = full(Control.new())
	marks.draw.connect(_draw_marks)
	hud.add_child(marks)
	cross = full(Control.new())
	cross.draw.connect(func():
		var m := cross.size / 2
		for r in [Rect2(m - Vector2(8, 1), Vector2(16, 2)), Rect2(m - Vector2(1, 8), Vector2(2, 16))]: cross.draw_rect(r, Color(1, 1, 1, 0.75)))
	hud.add_child(cross)
	hot = _spot(Control.new(), Control.PRESET_CENTER_BOTTOM, Rect2(-250, -70, 500, 56))
	hot.draw.connect(_draw_hot)
	bars = _spot(Control.new(), Control.PRESET_CENTER_BOTTOM, Rect2(-250, -120, 500, 46))
	bars.draw.connect(_draw_bars)
	compass = _spot(Control.new(), Control.PRESET_CENTER_TOP, Rect2(-230, 10, 460, 44))
	compass.draw.connect(_draw_compass)
	name_label = _spot(Kit.outlined(Kit.label("", 15)), Control.PRESET_CENTER_BOTTOM, Rect2(-300, -146, 600, 24))
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint = _spot(KeyText.make("", 15, Kit.TEXT, 0, 5), Control.PRESET_CENTER, Rect2(-400, 52, 800, 28))
	hint.align = HORIZONTAL_ALIGNMENT_CENTER
	flight = _spot(KeyText.make("", 16, Kit.TEXT, 0, 5), Control.PRESET_CENTER_BOTTOM, Rect2(-500, -84, 1000, 70))
	flight.align = HORIZONTAL_ALIGNMENT_CENTER
	info = Kit.col([], 1)
	info_box = Kit.panel(10, Color(Kit.BG, 0.6))
	info_box.add_child(info)
	_spot(info_box, Control.PRESET_TOP_RIGHT, Rect2(-18, 14, 0, 0))
	info_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	for q in [[13, Kit.TEXT], [14, Kit.ACCENT], [13, Kit.DIM], [13, Kit.WARM], [12, Kit.DIM]]:
		var l := Kit.head("", q[0], q[1]) if info_l.is_empty() else Kit.label("", q[0], q[1])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if info_l.size() == 3: # the land, with the emblem of the nation that holds it
			badge = Kit.icon(null, 20)
			badge.visible = false
			var r := Kit.row([badge, l], 6)
			r.alignment = BoxContainer.ALIGNMENT_END
			info.add_child(r)
		else: info.add_child(l)
		info_l.append(l)
	purse = Kit.label("", 14, Kit.WARM)
	gain = Kit.label("", 13, Color.WHITE)
	var money := Kit.row([gain, purse], 6)
	money.alignment = BoxContainer.ALIGNMENT_END
	info.add_child(money)
	tut_card = Kit.panel(14)
	hud.add_child(tut_card)
	tut_card.position = Vector2(18, 18)
	tut_card.custom_minimum_size.x = 320
	tut_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toasts = Kit.col([], 5)
	hud.add_child(toasts)
	toasts.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	toasts.offset_left = -240; toasts.offset_right = -18; toasts.offset_top = -120
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat_box = Kit.col([], 2)
	hud.add_child(chat_box)
	chat_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	chat_box.offset_left = 18; chat_box.offset_right = 480; chat_box.offset_top = -330; chat_box.offset_bottom = -96
	chat_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	chat_box.offset_top = -96
	chat_box.alignment = BoxContainer.ALIGNMENT_END
	chat_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_label = KeyText.make("", 18, Kit.WARM, 0, 6)
	tip_label.align = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(tip_label)
	tip_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tip_label.offset_left = -500; tip_label.offset_right = 500; tip_label.offset_top = 92
	cursor = full(Control.new())
	cursor.z_index = 50
	cursor.draw.connect(func():
		if carry.is_empty(): return
		var s = slot_item(carry.from)
		if s: Slot.paint(cursor, Rect2(Controls.mouse(cursor) - (Vector2(10, 10) if Controls.pad else Vector2(24, 24)), Vector2(48, 48)), [s[0], carry.count, s[2]]))
	root.add_child(cursor)
	pad_list = PadHints.new()
	pad_list.setup(c)
	hud.add_child(pad_list)
	card = ItemCard.new()
	card.ui = self
	root.add_child(card)

func _spot(n: Control, preset: Control.LayoutPreset, r: Rect2) -> Control:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(n)
	n.set_anchors_preset(preset)
	n.offset_left = r.position.x; n.offset_right = r.end.x; n.offset_top = r.position.y; n.offset_bottom = r.end.y
	return n

func _draw_hot() -> void:
	hot.draw_style_box(Kit.box(Color(ground, 0.72), 5, 0, edge), Rect2(0, 0, 500, 56))
	for i in 9:
		var r := Rect2(4 + i * 55, 4, 52, 48)
		var on: bool = i == c.player.slot
		hot.draw_style_box(Kit.box(Color(0.31, 0.66, 1.0, 0.2) if on else Color(0.02, 0.035, 0.09, 0.55), 4, 0, Color(edge, 0.5)), r)
		if on:
			var b := Kit.box(Color.TRANSPARENT, 4, 0, Kit.GLOW)
			b.set_border_width_all(2)
			hot.draw_style_box(b, r.grow(1))
		Slot.paint(hot, r, c.inv[i] if c.inv.size() else null)
	if Controls.pad and Controls.at == "foot": # what goes on to the next one
		PadArt.draw(hot, Vector2(-108 if c.player.worn() else -40, 16), "lb", 24, Controls.family)
		PadArt.draw(hot, Vector2(508, 16), "rb", 24, Controls.family)

func _draw_bars() -> void:
	if c.stats.get("mode") == "creative": return
	var hp: float = c.stats.get("hp", 20.0)
	var low := Vector2(0, 2 * sin(c.now * 14)) if hp <= 5 else Vector2.ZERO
	Glyph.row(bars, "heart", Vector2(2, 24) + low, hp, 20.0)
	Glyph.row(bars, "food", Vector2(300, 24), c.stats.get("food", 20.0), 20.0, 18.0, true)
	var air: float = c.stats.get("air", 1.0)
	if air < 0.995: Glyph.row(bars, "air", Vector2(300, 2), air, 1.0, 18.0, true)

## North, east and the things worth finding, across the top.
func _draw_compass() -> void:
	var w := compass.size.x
	compass.draw_style_box(Kit.box(Color(ground, 0.62), 5, 0, Color(edge, 0.6)), Rect2(0, 0, w, 24))
	var f := Kit.bold()
	var view_ := deg_to_rad(110.0)
	var fwd: Vector3 = -c.view.cam.basis.z
	var yaw := atan2(fwd.x, -fwd.z)
	var place := func(a: float) -> float: return w / 2 + wrapf(a - yaw, -PI, PI) / view_ * w
	for i in 24:
		var x: float = place.call(i * TAU / 24)
		if x < 12 or x > w - 12: continue
		var k := minf(1.0, minf(x, w - x) / 60.0)
		if i % 3 == 0:
			var t: String = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"][i / 3]
			var big := i % 6 == 0
			var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14 if big else 11).x
			compass.draw_string(f, Vector2(x - tw / 2, 17), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14 if big else 11, Color(Kit.TEXT if big else Kit.DIM, k))
		else: compass.draw_line(Vector2(x, 9), Vector2(x, 15), Color(Kit.DIM, 0.6 * k), 1.0)
	for m in c.markers():
		var d: Vector3 = m.at - c.view.cam.position
		var x: float = clampf(place.call(atan2(d.x, -d.z)), 8, w - 8)
		var col: Color = m.get("color", Color.WHITE)
		compass.draw_colored_polygon([Vector2(x, 20), Vector2(x + 5, 26), Vector2(x, 32), Vector2(x - 5, 26)], Color(0, 0, 0, 0.6))
		compass.draw_colored_polygon([Vector2(x, 22), Vector2(x + 3.5, 26), Vector2(x, 30), Vector2(x - 3.5, 26)], col)
	compass.draw_line(Vector2(w / 2, 0), Vector2(w / 2, 4), Kit.GLOW, 2.0)

func _draw_marks() -> void:
	if not c.playing_hud(): return
	var f := marks.get_theme_default_font()
	var list: Array = c.markers()
	list.sort_custom(func(a, b): return a.get("main", false) and not b.get("main", false))
	var taken: Array[Rect2] = [] # what the important signs say; nothing else is written over that
	var said: Array[Rect2] = [] # the names of friends, one above the other where they are in the same direction
	for m in list:
		var at: Vector3 = m.at
		var behind: bool = c.view.cam.is_position_behind(at)
		var p: Vector2 = Vector2.INF if behind else c.view.cam.unproject_position(at)
		var col: Color = m.get("color", Color.WHITE)
		if behind or p.x < 0 or p.y < 0 or p.x > marks.size.x or p.y > marks.size.y:
			if m.get("mate", false) and not compass.visible: _draw_aside(m, f, said)
			continue
		if m.get("main", false):
			var k := 1.0 + 0.12 * sin(c.now * 4)
			for i in 4: marks.draw_line(p + Vector2(0, -11 * k).rotated(i * PI / 2), p + Vector2(11 * k, 0).rotated(i * PI / 2), col, 2.0, true)
		else: marks.draw_circle(p, 3.0, Color(col, 0.8))
		var t: String = m.name + "  " + dist_text(m.dist)
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		if m.get("mate", false): # over the dot: under it stands the name of the world they are on
			_say_mate(f, Vector2(clampf(p.x - w / 2, 12, marks.size.x - w - 12), p.y - 10), t, w, col, said)
			continue
		var r := Rect2(p.x - w / 2, p.y + 16, w, 14)
		if m.get("main", false): taken.append(r)
		elif taken.any(func(o: Rect2) -> bool: return o.intersects(r)): continue
		marks.draw_string_outline(f, p + Vector2(-w / 2, 28), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0, 0, 0, 0.6))
		marks.draw_string(f, p + Vector2(-w / 2, 28), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(col, 0.92))

func _say_mate(f: Font, at: Vector2, t: String, w: float, col: Color, said: Array[Rect2]) -> void:
	var r := Rect2(at.x, at.y - 12, w, 14)
	for i in 8:
		if not said.any(func(o: Rect2) -> bool: return o.intersects(r)): break
		r.position.y -= 16
	said.append(r)
	at = r.position + Vector2(0, 12)
	marks.draw_string_outline(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0, 0, 0, 0.6))
	marks.draw_string(f, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(col, 0.92))

## In a ship there is no compass: an arrow at the edge of the screen says which way to turn for a friend.
func _draw_aside(m: Dictionary, f: Font, said: Array[Rect2]) -> void:
	var d: Vector3 = (m.at - c.view.cam.position) * c.view.cam.basis
	var way := Vector2(d.x, -d.y).normalized() if Vector2(d.x, d.y).length() > 0.01 else Vector2.DOWN
	var half: Vector2 = marks.size / 2 - Vector2(48, 110)
	var p: Vector2 = marks.size / 2 + way * minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
	var side := way.orthogonal() * 6
	marks.draw_colored_polygon([p + way * 9, p + side, p - side], Color(m.color, 0.9))
	var t: String = m.name + "  " + dist_text(m.dist)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	_say_mate(f, Vector2(clampf(p.x - w / 2, 12, marks.size.x - w - 12), p.y - 14), t, w, m.color, said)

static func dist_text(d: float) -> String:
	return "%d m" % d if d < 1000 else ("%.1f km" % (d / 1000.0) if d < 100000 else "%s km" % Kit.commas(int(d / 1000)))

func step(dt: float) -> void:
	hud.visible = c.playing_hud() and not c.hide_ui and name_ != "map" and not (has_method("framed") and call("framed"))
	var p: Player = c.player
	var game: GameView = c.part("games").view # a group game may need neither the hotbar nor the name of the land
	hot.visible = p.afoot() and name_ not in ["bag", "exchange"] and (game == null or game.bag())
	bars.visible = hot.visible
	var quiet := name_ not in ["", "chat"] or game and game.bare() # a screen is open: keep what is behind it calm
	tut_card.visible = tut != null and not quiet
	info_box.visible = not quiet
	compass.visible = not quiet and c.view.body >= 0 and (p.veh == "" or p.veh_info().get("kind") != "ship")
	if compass.visible: compass.queue_redraw()
	marks.visible = not quiet and not p.on_deck
	name_label.modulate.a = clampf(hold_name * 2, 0, 1)
	cross.visible = p.afoot() and not p.avatar.playing and (p.third == 0 or p.shoulder > 0.5) and screen == null and not quiet
	card.step()
	hot.queue_redraw()
	bars.queue_redraw()
	marks.queue_redraw()
	cursor.queue_redraw()
	flash.color.a = maxf(0, flash.color.a - dt * 0.9)
	wet.color = Color(Color(p.planet().get("water_color", "#3f76d6")), 0.16) if c.view.underwater else Color(0, 0, 0, 0)
	tip_t -= dt
	tip_label.modulate.a = clampf(tip_t * 2, 0, 1)
	hold_name -= dt
	for l in chat_box.get_children():
		var age: float = c.now - l.get_meta("t")
		l.modulate.a = 1.0 if name_ == "chat" else clampf(9.0 - age, 0, 1)
	for t in toasts.get_children():
		var age: float = c.now - t.get_meta("t")
		t.modulate.a = clampf(4.0 - age, 0, 1)
		if age > 4: t.queue_free()
	if not hud.visible: return
	# what is aimed at and what can be done with it: in the corner, see PadHints. In the middle only what can't wait ("!")
	var a := ""
	var h := ""
	if p.veh == "":
		if p.aim_ent.get("kind") == "ship":
			a = "%s of %s" % [p.aim_ent.name, p.aim_ent.owner]
			h = "[key:F] Get in" + ("" if p.aim_ent.get("lent", false) else "   [key:H] Hold   [key:P] Pack up") # a taxi has neither
		elif p.aim_ent.get("kind") in ["animal", "player"]:
			a = p.aim_ent.name
		elif p.target.has("id"):
			var b: Dictionary = Data.blocks[p.target.id]
			if b.has("use"):
				h = "[key:RMB] " + {"crafting_table": "Craft", "furnace": "Smelt", "chest": "Open", "loot": "Look again" if b.get("open", false) else "Open", "bed": "Lie down", "exchange": "Trade", "pick": "Pick"}.get(b.use, b.get("hint", "Use"))
				a = b.name
				if b.use == "loot" and not b.open: a += ", yours to open"
			elif int(b.get("tier", 0)) > 0 and not c.creative() and not Game.can_drop(b, p.held()) and c.guarded(p.target) == "" and (c.part("games").view == null or c.part("games").view.d.get("slot") == null): a = b.name + ", needs a better pickaxe"
		if hold_name > 0 and c.inv.size() and (game == null or game.bag()): name_label.text = Data.item_name(c.inv[p.slot][0]) if c.inv[p.slot] else ""
		if h == "" and c.inv.size() and c.inv[p.slot]: h = _use_hint(p, Data.item(c.inv[p.slot][0]))
		if game and not game.bag(): h = ""
		for q in c.parts:
			var own: String = q.says(p.target, p.held())
			if own != "":
				h = own
				break
	elif p.on_deck:
		h = c.part("deck").says({}, {})
		if hold_name > 0 and c.inv.size(): name_label.text = Data.item_name(c.inv[p.slot][0]) if c.inv[p.slot] else ""
	if p.trapped: h = "!Hold [key:U] to climb out" + (".".repeat(1 + int(p.climb * 3)) if p.climb > 0 else "")
	var now_ := h.begins_with("!")
	hint.text = h.substr(1) if now_ else ""
	pad_list.aim(a if game == null or game.bag() else "", "" if now_ else h)
	flight.text = _flight(p)
	pad_list.step(dt)
	var up := -maxf(96.0, pad_list.height(0) + 16.0) if name_ != "chat" else -96.0 # what is said stands above the hints
	if absf(chat_box.offset_bottom - up) > 0.5:
		chat_box.offset_bottom = up
		chat_box.offset_top = up
	_purse(dt)
	var v: View = c.view
	if game and game.place(): _info(game.place())
	elif p.on_deck: _info([Data.item_name(c.ents.ships.get(p.veh, {}).get("item", "ship_pelican")), c.part("deck").place(), "", ""])
	elif v.body >= 0:
		var pl: Dictionary = Data.planets[v.body]
		var q: Array = p.pos()
		var tod := Space.local_time(pl, q[0], v.time) * 24.0
		var bi := Data.biome_info(pl.id, v.here().biome_at(int(q[0]), int(q[2]), p.l.y)) if p.l.y < 900 and not Space.flat(pl) else {}
		var cl: String = c.land_name(q)
		_info([pl.name, bi.get("name", "") if pl.kind != "belt" else c.part("rocks").here(), "%02d:%02d" % [int(tod), int(fmod(tod, 1.0) * 60)] if not Space.flat(pl) else "", cl])
	else: _info(["Open space", "", "", ""])

func _info(t: Array) -> void:
	var last := []
	if c.opt.coords and c.view.body >= 0:
		var q: Array = c.player.pos()
		last.append("%d, %d, %d" % [q[0], q[1], q[2]])
	if c.opt.fps: last.append("%d fps" % Engine.get_frames_per_second())
	t.append("   ".join(last))
	var o: String = c.land.owner(c.view.body, int(floor(c.player.pos()[0])), int(floor(c.player.pos()[2]))) if c.view.body >= 0 and t[3] != "" else ""
	badge.visible = o.begins_with("n:")
	if badge.visible: badge.texture = Crest.tex_of(c.holder(o))
	for i in 5:
		var s: String = t[i].to_upper() if i == 0 else t[i]
		if info_l[i].text != s: info_l[i].text = s
		info_l[i].visible = s != ""
	info_box.reset_size()

## Credits, counting up or down to what they are now, with the difference beside them for a few seconds.
func _purse(dt: float) -> void:
	if not c.stats.has("credits"): return
	var n := int(c.stats.credits)
	if _owns < 0: _owns_shown = n
	elif n != _owns:
		_gain = (_gain if _gain_t > 0.0 else 0) + n - _owns
		_gain_t = 5.0
	_owns = n
	_gain_t -= dt
	_owns_shown = n if absf(n - _owns_shown) < 1.0 else lerpf(_owns_shown, n, 1.0 - exp(-6.0 * dt))
	var t := Kit.money(roundi(_owns_shown))
	if purse.text != t: purse.text = t
	gain.visible = _gain_t > 0.0 and _gain != 0
	if not gain.visible: return
	gain.text = "%s%s" % ["+" if _gain > 0 else "-", Kit.commas(absi(_gain))]
	gain.modulate = Color(Kit.GOOD if _gain > 0 else Kit.BAD, clampf(_gain_t, 0.0, 1.0))

## What the thing in your hand does, shown for new players and whenever the use isn't obvious.
func _use_hint(p: Player, it: Dictionary) -> String:
	if it.has("vehicle"): return "[key:RMB] Set it down" if p.target.has("id") else ""
	if float(it.get("food", 0)) > 0 and not it.has("places") and c.stats.get("food", 20.0) < 15: return "[key:RMB] Hold to eat"
	if it.has("slot") and p.aloft == "" and not p.falls: return "[key:RMB] Put on"
	return ""

func _flight(p: Player) -> String:
	if p.veh == "": return ""
	var kind: String = p.veh_info().get("kind", "ship")
	var s := "%d m/s" % absf(p.speed) if absf(p.speed) < 3000 else "%.1f km/s" % (absf(p.speed) / 1000.0)
	var up := ""
	if kind == "ship" and c.view.body >= 0 and not Space.flat(Data.planets[c.view.body]): up = "     altitude " + dist_text(maxf(0, p.l.y - Space.SEA))
	var keys := {"ship": "[pad:ls] Steer   [key:W] Fly   [key:Shift] Boost   [key:R] Cruise   [key:S] Brake   [key:Space][key:C] Up and down   [key:F] Land", "rover": "[key:W][key:A][key:S][key:D] Drive   [key:Space] Jump   [key:F] Get out", "hover": "[key:W][key:A][key:S][key:D] Drive   [key:Space] Jump   [key:Shift] Faster   [key:F] Get out", "boat": "[key:W][key:A][key:S][key:D] Drive   [key:Shift] Faster   [key:F] Get out", "submersible": "[pad:ls] Steer   [key:W] Go   [key:Space][key:C] Up and down   [key:F] Get out"}.get(kind, "") as String
	if not p.pilot: keys = "Passenger   [key:F] Get out"
	return s + ("  cruise" if p.cruise else "") + up + "\n" + (keys if c.now - c.boarded < 25 else "")

func tip(t: String) -> void:
	tip_label.text = t
	tip_t = 4.5

func toast(id: String, n: int, made := false) -> void:
	for t in toasts.get_children():
		if t.get_meta("id") == id and not t.is_queued_for_deletion() and c.now - t.get_meta("t") < 3.0:
			t.set_meta("n", t.get_meta("n") + n)
			t.set_meta("t", c.now)
			if made: Pop.at(t.get_child(0).get_child(0), 12)
			t.get_child(0).get_child(1).text = "+%d  %s" % [t.get_meta("n"), Data.item_name(id)]
			return
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.box(Color(Kit.BG, 0.78), 5, 5, Color(Kit.LINE, 0.6)))
	p.add_child(Kit.row([Kit.icon(Tex.icon(id), 24), Kit.label("+%d  %s" % [n, Data.item_name(id)], 14)]))
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	p.set_meta("t", c.now); p.set_meta("id", id); p.set_meta("n", n)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toasts.add_child(p)
	Pop.at(p.get_child(0).get_child(0), 12 if made else 6)
	if toasts.get_child_count() > 6: toasts.get_child(0).queue_free()

func say(who: String, text: String, color := "") -> void:
	var l := Kit.outlined(Kit.label(Keys.plain((who + "  " if who else "") + text), 15, Color(color) if color else Kit.TEXT, true))
	l.set_meta("t", c.now)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat_box.add_child(l)
	while chat_box.get_child_count() > 9: # at once: when many talk, several lines come in one frame
		var old := chat_box.get_child(0)
		chat_box.remove_child(old)
		old.queue_free()

func set_tut(t) -> void:
	tut = t
	Kit.clear(tut_card)
	tut_card.visible = t != null
	if t == null: return
	var steps := Control.new() # one small square per step
	steps.custom_minimum_size = Vector2(290, 6)
	steps.draw.connect(func():
		var w: float = 290.0 / t.of
		for i in t.of: steps.draw_rect(Rect2(i * w, 0, w - 3, 4), Kit.ACCENT if i < t.n - 1 else (Kit.WARM if i == t.n - 1 else Color(Kit.LINE, 0.6))))
	var items := [steps, Kit.head(t.title, 15, Kit.WARM), Kit.keys(t.text, 14, Kit.TEXT, 290)]
	if t.count > 1:
		var b := ProgressBar.new()
		b.show_percentage = false
		b.max_value = t.count
		b.value = t.have
		b.custom_minimum_size.y = 6
		b.add_theme_stylebox_override("background", Kit.box(Kit.CARD_HI, 3))
		b.add_theme_stylebox_override("fill", Kit.box(Kit.WARM, 3))
		items.append(b)
		items.append(Kit.label("%d / %d" % [t.have, t.count], 12, Kit.DIM))
	tut_card.add_child(Kit.col(items, 7))
	tut_card.reset_size()

# ------------------------------------------------------------------ opening and closing
func open(n: String) -> void:
	if name_ != "": close(false)
	name_ = n
	carry = {}
	refresh = Callable()
	var maker := {"bag": _bag, "cook": _bag, "map": _map, "exchange": _exchange, "chat": _chat, "console": _console, "pause": _pause, "settings": _settings, "players": _players, "help": _help}.get(n, more.get(n, {}).get("draw", Callable())) as Callable
	screen = full(Control.new())
	if n != "chat":
		var dim: ColorRect = full(ColorRect.new())
		dim.color = Color(0.01, 0.015, 0.03, 0.0 if n == "games" and c.part("games").view and c.part("games").view.bare() else 0.12 if n in ["pause", "settings"] else 0.72 if framed() else 0.5) # settings show what they change
		dim.mouse_filter = Control.MOUSE_FILTER_PASS
		screen.mouse_filter = Control.MOUSE_FILTER_STOP
		screen.add_child(dim)
	screen.gui_input.connect(func(e): # beside the windows
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]: let_fall(e.button_index == MOUSE_BUTTON_RIGHT))
	root.add_child(screen)
	root.move_child(cursor, -1)
	root.move_child(card, -1)
	maker.call()
	c.mouse_free(true)

func close(back := true) -> void:
	if screen:
		screen.queue_free()
		screen = null
	if box_key != "" and back:
		Net.act("close", [])
		box_key = ""
		box = {}
	if name_ == "console" and back: Net.act("console", [false])
	name_ = ""
	bag = null
	carry = {}
	refresh = Callable()
	if back: c.mouse_free(false)

func toggle(n: String) -> void:
	if name_ == n: close()
	elif name_ == "": open(n)

## The screens one goes between, in this order. A part's screen with a "tab" of the same name fills the place it has here.
const TABS := [["bag", "bag", "Inventory", "E"], ["map", "map", "Map", "M"], ["quests", "quest", "Quests", "O"], ["work", "taxi", "Taxi", "Y"], ["nation", "flag", "Nation", "N"], ["players", "people", "Players", "Tab"], ["pause", "gear", "Menu", "Esc"]]
const UNDER := {"cook": "bag", "settings": "pause", "help": "pause", "console": "pause"} ## screens that belong to a tab. Parts say it with "under" in screens().
const PAGE := Vector2(1200, 588) ## every screen with tabs has this size and stands at the same place
const STRIP := 58.0 ## how high the tabs are

## The tab a screen belongs to, "" when it stands alone, such as a shop or a chest.
func tab_of(n: String) -> String:
	if box_key != "": return ""
	if n in ["bag", "map", "nation", "players", "pause"]: return n
	if more.has(n): return n if more[n].has("tab") else more[n].get("under", "")
	return UNDER.get(n, "")
## Do the tabs stand at the top now? Then the screen covers nearly everything and nothing else is shown.
func framed() -> bool: return screen != null and tab_of(name_) != "" and not (name_ == "games" and c.part("games").view != null) or name_ != "" and screen == null and tab_of(name_) != ""

## Shows a panel: below the tabs, as large as all of them, or in the middle of the screen where there are no tabs.
func center(p: Control) -> void:
	var m: MarginContainer = full(MarginContainer.new())
	var cc: CenterContainer = CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(cc)
	if tab_of(name_) != "":
		p.custom_minimum_size = p.get_meta("page", PAGE)
		m.add_theme_constant_override("margin_top", int(STRIP) + 10)
		m.add_theme_constant_override("margin_bottom", 56)
		cc.add_child(p)
		screen.add_child(_strip()) # before the page: the shoulders turn what comes first
		screen.add_child(m)
	else:
		if Controls.pad: m.add_theme_constant_override("margin_bottom", 40)
		cc.add_child(p)
		screen.add_child(m)

func _strip() -> Control:
	var back := PanelContainer.new()
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	back.custom_minimum_size.y = STRIP
	var look := Kit.box(Color(0.028, 0.045, 0.105, 0.97), 0, 0)
	look.set_corner_radius_all(0)
	look.border_width_bottom = 1
	look.border_color = Kit.LINE
	back.add_theme_stylebox_override("panel", look)
	var money := Kit.label(Kit.money(int(c.stats.get("credits", 0))), 16, Kit.WARM)
	money.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	money.name = "money"
	strip_money = money
	var line := Kit.sized(Kit.row([_tabs(), Kit.space(), money, _esc()], 16), PAGE.x)
	var cc := CenterContainer.new()
	cc.add_child(line)
	back.add_child(cc)
	return back
var strip_money: Label

func _tabs() -> HBoxContainer:
	var bar := Kit.row([], 2)
	var mine := tab_of(name_)
	var tabs := TABS.filter(func(t): return t[0] in ["bag", "map", "nation", "players", "pause"] or more.has(t[0])).map(func(t): return t.duplicate())
	for t in tabs: if more.get(t[0], {}).has("tab"): t[1] = more[t[0]].tab[0]
	var side := func(b: String) -> KeyText:
		var k := KeyText.make("[pad:%s]" % b, 17)
		k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return k
	bar.add_child(side.call("lb"))
	for t in tabs:
		var on: bool = t[0] == mine
		var l := Kit.label(t[2], 15, Color.WHITE if on else Kit.DIM)
		if on: l.add_theme_font_override("font", Kit.bold())
		var pic := Kit.icon(Glyph.tex(t[1]), 22)
		if not on: pic.modulate.a = 0.7
		var r := Kit.row([pic, l, KeyText.make("[kb:%s]" % t[3], 10)], 8)
		r.alignment = BoxContainer.ALIGNMENT_CENTER
		for k in r.get_children(): k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		Kit.quiet(r)
		b.add_child(full(r))
		b.custom_minimum_size = Vector2(r.get_combined_minimum_size().x + 26, STRIP - 2)
		b.set_meta("says", t[2])
		var look := Kit.box(Color(Kit.ACCENT, 0.16) if on else Color.TRANSPARENT, 0, 6)
		look.set_corner_radius_all(0)
		if on:
			look.border_width_bottom = 3
			look.border_color = Kit.GLOW
		var over := Kit.box(Color(Kit.ACCENT, 0.22), 0, 6)
		over.set_corner_radius_all(0)
		b.add_theme_stylebox_override("normal", look)
		for k in ["hover", "pressed"]: b.add_theme_stylebox_override(k, over if not on else look)
		b.pressed.connect(func(): if name_ != t[0]: open(t[0]))
		bar.add_child(b)
	bar.add_child(side.call("rb"))
	bar.set_meta("turn", func(by: int): open(tabs[posmod(tabs.map(func(t): return t[0]).find(mine) + by, tabs.size())][0]))
	return bar

## The button that closes a screen.
func _esc() -> Button:
	var x := Button.new()
	x.focus_mode = Control.FOCUS_NONE
	x.custom_minimum_size = Vector2(58, 34)
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var k: KeyText = full(KeyText.make("[key:Esc]", 12))
	k.align = HORIZONTAL_ALIGNMENT_CENTER
	k.offset_top = 6
	x.add_child(k)
	x.tooltip_text = "Close"
	x.set_meta("last", true)
	x.pressed.connect(func(): close())
	return x

## The first line of a screen. Below the tabs, which have the way out already, only what a page adds to its name.
func title(t: String, extra: Array = []) -> HBoxContainer:
	return Kit.row([Kit.head(t, 19), Kit.space()] + extra + ([] if tab_of(name_) != "" else [_esc()]), 10)

func inv_changed() -> void:
	if refresh.is_valid(): refresh.call()

# ------------------------------------------------------------------ items
func slot_item(i: int):
	if i < 0: return null
	if i < 100: return c.inv[i] if i < c.inv.size() else null
	return box.slots[i - 100] if box.has("slots") and i - 100 < box.slots.size() else null

func slot_click(i: int, right: bool, shift: bool) -> void:
	var s = slot_item(i)
	if carry.is_empty():
		if s == null: return
		if shift and i < Game.EQUIP and bag and bag.takes_back(): Net.act("put_back", [i, s[1]])
		elif shift: Net.act("quick", [i])
		else: carry = {"from": i, "count": (s[1] + 1) / 2 if right else s[1]}
	else:
		var src = slot_item(carry.from)
		if src == null or i == carry.from:
			carry = {}
			return
		var n: int = 1 if right else carry.count
		Net.act("move", [carry.from, i, n])
		carry.count -= n
		if carry.count <= 0 or not right: carry = {}
	c.sfx.play("click", -14)

## The mouse button went up away from the slot where it went down: that was a drag.
func slot_release(at: Vector2) -> void:
	if carry.is_empty() or screen == null: return
	for q in screen.find_children("*", "Control", true, false):
		if q is Slot and q.is_visible_in_tree() and q.get_global_rect().has_point(at):
			if q.index != carry.from: slot_click(q.index, false, false)
			return
	if bag and bag.takes_back() and bag.back_.get_global_rect().has_point(at): return bag.put_back()
	for q in screen.find_children("*", "PanelContainer", true, false): if q.get_global_rect().has_point(at): return
	let_fall(false)

## Puts what the mouse holds on the ground for others: all of it, or one with the right button.
func let_fall(one: bool) -> void:
	if name_ != "bag" or carry.is_empty(): return
	Net.act("drop", [carry.from, 1 if one else carry.count])
	carry.count -= 1
	if carry.count <= 0 or not one: carry = {}
	c.sfx.play("pop", -10, 0.8)

func open_box(k: String, b: Dictionary, now: bool) -> void:
	if not now: b.merge(box) # what doesn't change is only sent once
	box = b
	if now:
		if name_ != "": close(false)
		box_key = k
		box = b
		open("bag")
	elif k == box_key and refresh.is_valid(): refresh.call()

## The block whose inside is shown.
func _box_block() -> int:
	var q := box_key.split(":")
	return c.player.world().get_block(int(q[1]), int(q[2]), int(q[3])) if q.size() == 4 and q[1].is_valid_int() else 0

func grid(from: int, n: int, cols: int, all: Array) -> GridContainer:
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 5)
	g.add_theme_constant_override("v_separation", 5)
	for i in n:
		var s := Slot.new(self, from + i)
		all.append(s)
		g.add_child(s)
	return g

func _bag() -> void:
	bag = BagScreen.new(self)
	bag.open(name_ == "cook")
func cook() -> void:
	close()
	open("cook")

func near_bench(block := "crafting_table") -> bool:
	return c.creative() or (c.view.body >= 0 and Game.station(c.player.world(), c.player.pos(), block) != null)

## The player as others see them, turning slowly.
func _portrait(card := {}) -> Control: ## card: somebody else, see Ents.who()
	var vp := SubViewportContainer.new()
	vp.stretch = true
	vp.custom_minimum_size = Vector2(170, 190)
	vp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.transparent_bg = true
	sv.msaa_3d = Viewport.MSAA_4X
	vp.add_child(sv)
	var a := Avatar.new()
	sv.add_child(a)
	a.set_skin(c.ents.skin_of(card.peer) if card else c.player.avatar.picture())
	var id := func(i: int) -> String: return str(card.get(["head", "body", "back", "off"][i - 36], "")) if card else c.inv[i][0] if c.inv.size() > i and c.inv[i] else ""
	var worn := [""]
	var cam := Camera3D.new()
	cam.fov = 28
	cam.transform = Transform3D(Basis(), Vector3(0, 1.2, -4.4)).looking_at(Vector3(0, 0.95, 0))
	sv.add_child(cam)
	for q in [[Vector3(0.45, -0.5, 0.9), 1.3, Color(1, 0.94, 0.86)], [Vector3(-0.9, -0.1, 0.4), 0.7, Color(0.45, 0.65, 1.0)]]:
		var l := DirectionalLight3D.new()
		l.transform.basis = Basis.looking_at(q[0], Vector3.UP)
		l.light_energy = q[1]
		l.light_color = q[2]
		sv.add_child(l)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.45, 0.54, 0.75)
	sv.add_child(we)
	vp.draw.connect(func(): vp.draw_style_box(Kit.box(Color(0.02, 0.035, 0.09, 0.6), 4, 0, Color(Kit.LINE, 0.5)), Rect2(Vector2.ZERO, vp.size)))
	var tick := func():
		var now: Array = [id.call(36), id.call(37), id.call(38), id.call(39)]
		if str(now) != worn[0]:
			worn[0] = str(now)
			a.set_gear(now[0], now[1], now[2])
			a.set_off(now[3])
		a.rotation.y = sin(c.now * 0.5) * 0.6
		a.animate(sv.get_process_delta_time(), 0, 0)
	var t := Timer.new()
	t.wait_time = 0.03
	t.autostart = true
	t.timeout.connect(tick)
	sv.add_child(t)
	return vp

## Pictures of a long list are drawn a few in each frame, from the top, so opening the bag never stalls.
func _paint() -> void:
	_painting = true
	await get_tree().process_frame
	while _unpainted.size():
		var t := Time.get_ticks_usec()
		while _unpainted.size() and Time.get_ticks_usec() - t < 4000:
			var q: Array = _unpainted[0]
			if is_instance_valid(q[0]):
				if q[0] is Button: q[0].icon = Tex.icon(q[1])
				else: q[0].texture = Tex.icon(q[1])
			_unpainted.pop_front()
		if _unpainted.size(): await get_tree().process_frame
	_painting = false

func paint_later(on: Control, id: String) -> void:
	_unpainted.append([on, id])
	if not _painting: _paint()

func _item_button(id: String, side: float) -> Button:
	var b := Button.new()
	b.set_meta("item", id)
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(side, side)
	if Tex.icons.has(id): b.icon = Tex.icon(id)
	else: paint_later(b, id)
	b.expand_icon = true
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.add_theme_stylebox_override("normal", Kit.box(Color(0.02, 0.035, 0.09, 0.6), 4, 6, Color(Kit.LINE, 0.5)))
	b.add_theme_stylebox_override("hover", Kit.box(Kit.CARD_HI, 4, 6, Kit.GLOW))
	b.add_theme_stylebox_override("pressed", Kit.box(Kit.CARD_HI, 4, 6, Kit.GLOW))
	return b

# ------------------------------------------------------------------ map
func _map() -> void:
	var m := MapView.new()
	screen.add_child(m)
	m.setup(c)
	screen.add_child(_strip())
	root.move_child(tip_label, -1)

# ------------------------------------------------------------------ the Exchange
func open_exchange(d: Dictionary) -> void:
	ex = d
	if name_ == "exchange": refresh.call()
	elif not d.get("quiet", false): open("exchange")

func _exchange() -> void:
	var sell := Kit.col([], 5)
	var buy := Kit.col([], 5)
	var money := Kit.label("", 18, Kit.WARM)
	var lim := Kit.label("", 13, Kit.DIM)
	var p := Kit.panel()
	p.add_child(Kit.col([title("The Exchange", [money]), Kit.row([Kit.col([Kit.head("Sell", 14, Kit.ACCENT), Kit.scroll(sell, 410, 380), lim]), Kit.col([Kit.head("Buy", 14, Kit.ACCENT), Kit.scroll(buy, 410, 380), Kit.keys("Hold [key:Shift] to trade 10 at a time. Other players sell cheaper.", 13, Kit.DIM)])], 18)], 12))
	center(p)
	var line := func(id: String, price: int, side: String, note: String, ok: bool) -> Control:
		var b := Kit.button(("Sell " if side == "sell" else "Buy ") + Kit.money(price), func(): Net.act("trade", [side, id, 10 if Controls.down(KEY_SHIFT) > 0 else 1]); c.sfx.play("pop", -8))
		b.disabled = not ok
		var r := Kit.row([Kit.icon(Tex.icon(id), 30), Kit.label(Data.item_name(id), 15), Kit.label(note, 13, Kit.DIM), Kit.space(), b])
		r.set_meta("item", id)
		return r
	refresh = func():
		Kit.clear(sell)
		Kit.clear(buy)
		var cr := int(c.stats.get("credits", 0))
		money.text = Kit.money(cr)
		lim.text = "Sold today: %s of %s" % [Kit.money(int(ex.get("sold", 0))), Kit.money(int(Data.rules.sell_daily_limit_credits))]
		var any := false
		for id in Data.rules.sell_prices:
			var n := Game.count_of(c.inv, id)
			if n > 0:
				any = true
				sell.add_child(line.call(id, int(Data.rules.sell_prices[id]), "sell", "you have %d" % n, true))
		if not any: sell.add_child(Kit.label("You carry nothing the Exchange wants. It buys ingots, crystals and food.", 14, Kit.DIM, true))
		for id in Data.rules.buy_prices: buy.add_child(line.call(id, int(Data.rules.buy_prices[id]), "buy", "", cr >= int(Data.rules.buy_prices[id])))
	refresh.call()

# ------------------------------------------------------------------ talking
func _chat() -> void:
	var e := Kit.field("Say something, or / for commands", "", 520)
	screen.add_child(e)
	e.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	e.offset_left = 18; e.offset_top = -84; e.offset_bottom = -44; e.offset_right = 540
	e.max_length = 240
	e.text_submitted.connect(func(t: String):
		if t.strip_edges() != "": Net.act("chat", [t])
		close())
	e.grab_focus()

func _console() -> void:
	Net.act("console", [true])
	var log_ := RichTextLabel.new()
	log_.custom_minimum_size = Vector2(900, 200)
	log_.scroll_following = true
	log_.add_theme_font_size_override("normal_font_size", 13)
	log_.add_theme_stylebox_override("normal", Kit.box(Color(0, 0, 0, 0.35), 8, 10))
	log_.text = console_text
	log_.selection_enabled = true
	var e := Kit.field("Type a command, for example: give Jose iron_ingot 10", "", 760)
	Kit.grow(e)
	var run := func(t: String):
		if t.strip_edges() == "": return
		console_hist.append(t)
		hist_i = console_hist.size()
		Net.act("command", [t])
		e.clear()
	e.text_submitted.connect(run)
	e.gui_input.connect(func(ev):
		if ev is InputEventKey and ev.pressed and ev.keycode in [KEY_UP, KEY_DOWN] and console_hist.size():
			hist_i = clampi(hist_i + (-1 if ev.keycode == KEY_UP else 1), 0, console_hist.size() - 1)
			e.text = console_hist[hist_i]
			e.caret_column = e.text.length()
			e.accept_event())
	var quick := HFlowContainer.new()
	for q in [["Status", "status"], ["Save now", "save"], ["Backup", "backup"], ["Players", "list"], ["Morning here", "time day"], ["Night here", "time night"], ["Creative on", "gamemode creative"], ["Survival", "gamemode survival"], ["Heal me", "heal"], ["To Earth", "tp earth"], ["To Oruna", "tp oruna"], ["To station", "tp meridian"], ["To Luna", "tp luna"], ["To Ashka", "tp ashka"], ["To Mirel", "tp mirel"], ["Skip tutorial", "tutorial skip"], ["Events", "history"], ["All commands", "help"]]:
		var b := Kit.button(q[0], func(): Net.act("command", [q[1]]))
		b.add_theme_font_size_override("font_size", 14)
		quick.add_child(b)
	quick.custom_minimum_size.x = 900
	_menu("console", Kit.col([quick, Kit.grow(log_, true), e], 10))
	e.grab_focus()
	refresh = func(): log_.text = console_text

func console_line(t: String) -> void:
	console_text = (console_text + t + "\n").right(24000)
	if name_ == "console": refresh.call()

func _players() -> void: PlayersScreen.new(c).open()

## The emblem of a nation in front of something, or only that for people without one.
func _with_badge(n: Dictionary, l: Control, side := 20) -> Control: return l if n.is_empty() else Kit.row([Kit.icon(Crest.tex_of(n), side), l], 7)

## A taxi to a friend, if they are somewhere it can land.
func _taxi_to(id: String, who: String, m: Dictionary) -> Array:
	var ride = c.part("ride")
	if m.is_empty() or m.b < 0 or Data.planets[m.b].kind == "belt" or ride.cant() != "" or ride.state() not in ["", "ride"]: return []
	return [Kit.button("Taxi   " + Kit.money(ride.fare(ride.spot(who, m.b, m.pos))), func(): ride.call_to("friend:" + id), true)]

func _friend_buttons(id: String, state: String) -> Array:
	match state:
		"friend": return [Kit.button("Remove friend", func(): Net.act("friend", [id, false]))]
		"asked": return [Kit.label("Asked", 13, Kit.WARM), Kit.button("Take back", func(): Net.act("friend", [id, false]))]
		"wants": return [Kit.label("Wants to be friends", 13, Kit.WARM), Kit.button("Accept", func(): Net.act("friend", [id, true]), true), Kit.button("No", func(): Net.act("friend", [id, false]))]
	return [Kit.button("Add friend", func(): Net.act("friend", [id, true]))]

# ------------------------------------------------------------------ the menu, settings and help
## The pages of the menu, at the left edge so the world stays in sight beside them.
func _menu(on: String, page: Control = null) -> void:
	var list := [["", "Continue", Glyph.tex("arrow")], ["settings", "Settings", Glyph.tex("gear")], ["help", "Controls", Glyph.tex("games")]]
	if more.has("games"): list.append(["games", "Games", Glyph.tex("star")])
	if c.role == "admin": list.append(["console", "Server console", Glyph.tex("tool")])
	var v := Kit.rail(list, on, func(to: String): if to == "": close() else: open(to), 214)
	for b in v.get_children(): b.remove_meta("first") # with a controller one starts on the page, if there is one
	if page == null: v.get_child(0).set_meta("first", true)
	v.add_child(Kit.space())
	v.add_child(Kit.label("The world keeps going while this is open.", 13, Kit.DIM, true))
	v.add_child(Kit.sized(Kit.button("Leave" if not c.launched else "Leave and close", func(): c.quit_to_menu()), 0, 42))
	var side := Kit.panel(16)
	side.add_child(v)
	var r := Kit.row([side], 12)
	if page:
		var p := Kit.panel(18)
		p.add_child(page)
		r.add_child(p)
	center(r)

func _pause() -> void: _menu("")

const HELP := {"foot": "On foot", "ship": "In a ship", "drive": "In a vehicle", "menu": "In menus"}
var help_on := "" ## which page of the controls is open
## Everything one can press, straight from the table of the controls, with the keys or buttons of the device in use.
func _help() -> void:
	if help_on == "": help_on = c.controls.last
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 28)
	g.add_theme_constant_override("v_separation", 6)
	for q in Controls.table(help_on, c.role == "admin"):
		var k := Kit.sized(HBoxContainer.new(), 150)
		k.add_child(KeyText.make(q[0], 15))
		k.alignment = BoxContainer.ALIGNMENT_END
		var l := Kit.sized(Kit.label(q[1], 14, Kit.TEXT, true), 0) as Label
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var line := Kit.row([k, Kit.grow(l)], 14)
		line.custom_minimum_size = Vector2(416, 28)
		g.add_child(line)
	var bar := Kit.tabs(HELP.keys().map(func(k): return [k, HELP[k]]), help_on, func(k): help_on = k; open("help"))
	_menu("help", Kit.col([bar, Kit.grow(Kit.scroll(g, 880, 0), true)], 14))

func _settings() -> void: _menu("settings", settings_body())

func settings_body() -> Control: return SettingsPage.new().setup(c)

func _process(_dt: float) -> void:
	if bag: bag.step()
	if screen and is_instance_valid(strip_money) and strip_money.text != Kit.money(int(c.stats.get("credits", 0))): # money came or went
		strip_money.text = Kit.money(int(c.stats.get("credits", 0)))
		if name_ == "players": refresh.call()
	hud.modulate.a = 0.0 if framed() else 1.0 # a page with tabs has the screen for itself
