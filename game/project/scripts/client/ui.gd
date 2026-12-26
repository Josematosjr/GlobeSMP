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
var chat_box: VBoxContainer
var chat_log: Array = []
var toasts: VBoxContainer
var tut_card: PanelContainer
var tip_label: Label
var tip_t := 0.0
var aim_label: Label
var info: Label
var flight: Label
var marks: Control
var hint: Label
var cursor: Control
var flash: ColorRect
var wet: ColorRect
var tut = null
var refresh: Callable
var console_text := ""
var console_hist: Array = []
var hist_i := 0
var invites := {}
var drop_ask := -1
var search := ""
var only_can := true
var bag_tab := "craft"
var hold_name := 0.0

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
	hot = Control.new()
	hot.custom_minimum_size = Vector2(9 * 54, 58)
	hot.draw.connect(_draw_hot)
	hot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hot)
	hot.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hot.offset_left = -243; hot.offset_right = 243; hot.offset_top = -72; hot.offset_bottom = -14
	bars = Control.new()
	bars.draw.connect(_draw_bars)
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(bars)
	bars.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bars.offset_left = -243; bars.offset_right = 243; bars.offset_top = -92; bars.offset_bottom = -76
	aim_label = Kit.outlined(Kit.label("", 15))
	aim_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(aim_label)
	aim_label.set_anchors_preset(Control.PRESET_CENTER)
	aim_label.offset_left = -300; aim_label.offset_right = 300; aim_label.offset_top = 26
	hint = Kit.outlined(Kit.label("", 15, Kit.TEXT))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(hint)
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_left = -400; hint.offset_right = 400; hint.offset_top = -124; hint.offset_bottom = -98
	info = Kit.outlined(Kit.label("", 14, Color(1, 1, 1, 0.85)))
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud.add_child(info)
	info.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	info.offset_left = -420; info.offset_right = -18; info.offset_top = 14
	flight = Kit.outlined(Kit.label("", 18))
	flight.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(flight)
	flight.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	flight.offset_left = -400; flight.offset_right = 400; flight.offset_top = -104; flight.offset_bottom = -50
	tut_card = Kit.panel(14)
	hud.add_child(tut_card)
	tut_card.position = Vector2(18, 18)
	tut_card.custom_minimum_size.x = 300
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
	tip_label = Kit.outlined(Kit.label("", 18, Kit.WARM))
	tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(tip_label)
	tip_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tip_label.offset_left = -400; tip_label.offset_right = 400; tip_label.offset_top = 96
	cursor = full(Control.new())
	cursor.z_index = 50
	cursor.draw.connect(func():
		if carry.is_empty(): return
		var s = slot_item(carry.from)
		if s: Slot.paint(cursor, Rect2(cursor.get_local_mouse_position() - Vector2(24, 24), Vector2(48, 48)), [s[0], carry.count, s[2]]))
	root.add_child(cursor)

func _draw_hot() -> void:
	for i in 9:
		var r := Rect2(i * 54 + 1, 3, 52, 52)
		var on: bool = i == c.player.slot
		if on: r = r.grow(2)
		hot.draw_style_box(Kit.box(Color(0.05, 0.065, 0.1, 0.62), 9, 0, Color(1, 1, 1, 0.9) if on else Kit.LINE), r)
		Slot.paint(hot, r, c.inv[i] if c.inv.size() else null)

func _draw_bars() -> void:
	if c.stats.get("mode") == "creative": return
	var bar := func(x: float, w: float, k: float, col: Color) -> void:
		bars.draw_style_box(Kit.box(Color(0.05, 0.065, 0.1, 0.62), 4), Rect2(x, 2, w, 9))
		if k > 0.01: bars.draw_style_box(Kit.box(col, 3), Rect2(x + 1.5, 3.5, maxf(4, (w - 3) * k), 6))
	var hp: float = c.stats.get("hp", 20.0) / 20.0
	bar.call(1, 237, hp, Color(0.95, 0.36, 0.38) if hp > 0.3 or fmod(c.now, 0.6) < 0.3 else Color.WHITE)
	bar.call(248, 237, c.stats.get("food", 20.0) / 20.0, Color(0.98, 0.7, 0.3))
	var air: float = c.stats.get("air", 1.0)
	if air < 0.995:
		bars.draw_style_box(Kit.box(Color(0.05, 0.065, 0.1, 0.62), 4), Rect2(1, -12, 484, 9))
		bars.draw_style_box(Kit.box(Color(0.45, 0.82, 1.0), 3), Rect2(2.5, -10.5, 481 * air, 6))

func _draw_marks() -> void:
	if not c.playing_hud(): return
	var f := marks.get_theme_default_font()
	for m in c.markers():
		var at: Vector3 = m.at
		if c.view.cam.is_position_behind(at): continue
		var p: Vector2 = c.view.cam.unproject_position(at)
		if p.x < 0 or p.y < 0 or p.x > marks.size.x or p.y > marks.size.y: continue
		var col: Color = m.get("color", Color.WHITE)
		if m.get("main", false):
			var k := 1.0 + 0.12 * sin(c.now * 4)
			for i in 4: marks.draw_line(p + Vector2(0, -11 * k).rotated(i * PI / 2), p + Vector2(11 * k, 0).rotated(i * PI / 2), col, 2.0, true)
		else: marks.draw_circle(p, 3.0, Color(col, 0.8))
		var t: String = m.name + "  " + dist_text(m.dist)
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		marks.draw_string_outline(f, p + Vector2(-w / 2, 28), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0, 0, 0, 0.6))
		marks.draw_string(f, p + Vector2(-w / 2, 28), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(col, 0.92))

static func dist_text(d: float) -> String:
	return "%d m" % d if d < 1000 else ("%.1f km" % (d / 1000.0) if d < 100000 else "%s km" % Kit.commas(int(d / 1000)))

func step(dt: float) -> void:
	hud.visible = c.playing_hud() and not c.hide_ui
	var p: Player = c.player
	hot.visible = p.veh == ""
	bars.visible = p.veh == ""
	cross.visible = p.veh == "" and p.third == 0 and screen == null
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
	# aim text and key hints
	var a := ""
	var h := ""
	if p.veh == "":
		if p.aim_ent.get("kind") == "ship":
			a = "%s of %s" % [p.aim_ent.name, p.aim_ent.owner]
			h = "F  get in     H  hold     P  pack up"
		elif p.aim_ent.get("kind") == "animal": a = p.aim_ent.name
		elif p.target.has("id"):
			var b: Dictionary = Data.blocks[p.target.id]
			if b.has("use"): a = {"crafting_table": "Craft", "furnace": "Smelt", "chest": "Open", "bed": "Set your spawn point", "exchange": "Trade"}.get(b.use, b.name)
			elif int(b.get("tier", 0)) > 0 and not Game.can_drop(b, p.held()): a = b.name + "  (needs a better pickaxe)"
		if hold_name > 0 and c.inv.size() and c.inv[p.slot]: h = Data.item_name(c.inv[p.slot][0])
	aim_label.text = a
	hint.text = h
	flight.text = _flight(p)
	var v: View = c.view
	if v.body >= 0:
		var pl: Dictionary = Data.planets[v.body]
		var q: Array = p.pos()
		var tod := Space.local_time(pl, q[0], v.time) * 24.0
		var bi := Data.biome_info(pl.id, v.here().biome(int(q[0]), int(q[2]))) if p.l.y < 900 and pl.kind != "station" else {}
		info.text = pl.name + ("  %s" % bi.name if bi.has("name") else "") + ("\n%02d:%02d" % [int(tod), int(fmod(tod, 1.0) * 60)] if pl.kind != "station" else "")
		var cl: String = c.land_name(q)
		if cl != "": info.text += "\n" + cl
		if c.opt.coords: info.text += "\n%d, %d, %d" % [q[0], q[1], q[2]]
	else: info.text = "Open space"
	if c.opt.fps: info.text += "\n%d fps" % Engine.get_frames_per_second()

func _flight(p: Player) -> String:
	if p.veh == "": return ""
	var kind: String = p.veh_info().get("kind", "ship")
	var s := "%d m/s" % absf(p.speed) if absf(p.speed) < 3000 else "%.1f km/s" % (absf(p.speed) / 1000.0)
	var up := ""
	if kind == "ship" and c.view.body >= 0 and Data.planets[c.view.body].kind != "station": up = "     altitude " + dist_text(maxf(0, p.l.y - Space.SEA))
	var keys := {"ship": "W fly   Shift boost   R cruise   S brake   Space/C up and down   F land", "rover": "W A S D drive   Space jump   F get out", "submersible": "W go   Space/C up and down   F get out"}.get(kind, "") as String
	if not p.pilot: keys = "Passenger   F get out"
	return s + ("  cruise" if p.cruise else "") + up + "\n" + (keys if c.now - c.boarded < 25 else "")

func tip(t: String) -> void:
	tip_label.text = t
	tip_t = 4.5

func toast(id: String, n: int) -> void:
	for t in toasts.get_children():
		if t.get_meta("id") == id and not t.is_queued_for_deletion() and c.now - t.get_meta("t") < 3.0:
			t.set_meta("n", t.get_meta("n") + n)
			t.set_meta("t", c.now)
			t.get_child(0).get_child(1).text = "+%d  %s" % [t.get_meta("n"), Data.item_name(id)]
			return
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.box(Color(0.05, 0.065, 0.1, 0.7), 8, 5))
	p.add_child(Kit.row([Kit.icon(Tex.icon(id), 24), Kit.label("+%d  %s" % [n, Data.item_name(id)], 14)]))
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	p.set_meta("t", c.now); p.set_meta("id", id); p.set_meta("n", n)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toasts.add_child(p)
	if toasts.get_child_count() > 6: toasts.get_child(0).queue_free()

func say(who: String, text: String, color := "") -> void:
	var l := Kit.outlined(Kit.label((who + "  " if who else "") + text, 15, Color(color) if color else Kit.TEXT, true))
	l.set_meta("t", c.now)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat_box.add_child(l)
	if chat_box.get_child_count() > 9: chat_box.get_child(0).queue_free()

func set_tut(t) -> void:
	tut = t
	Kit.clear(tut_card)
	tut_card.visible = t != null
	if t == null: return
	var items := [Kit.label("%d of %d" % [t.n, t.of], 12, Kit.DIM), Kit.label(t.title, 18, Kit.ACCENT), Kit.label(t.text, 14, Kit.TEXT, true)]
	items[2].custom_minimum_size.x = 270
	if t.count > 1:
		var b := ProgressBar.new()
		b.show_percentage = false
		b.max_value = t.count
		b.value = t.have
		b.custom_minimum_size.y = 6
		b.add_theme_stylebox_override("background", Kit.box(Kit.CARD_HI, 3))
		b.add_theme_stylebox_override("fill", Kit.box(Kit.ACCENT, 3))
		items.append(b)
		items.append(Kit.label("%d / %d" % [t.have, t.count], 12, Kit.DIM))
	tut_card.add_child(Kit.col(items, 4))
	tut_card.reset_size()

# ------------------------------------------------------------------ opening and closing
func open(n: String) -> void:
	if name_ != "": close(false)
	name_ = n
	carry = {}
	refresh = Callable()
	if n == "bag": bag_tab = "all" if c.stats.get("mode") == "creative" else "craft"
	var maker := {"bag": _bag, "map": _map, "nation": _nation, "exchange": _exchange, "chat": _chat, "console": _console, "pause": _pause, "settings": _settings, "players": _players, "help": _help}.get(n) as Callable
	screen = full(Control.new())
	if n not in ["chat", "players"]:
		var dim: ColorRect = full(ColorRect.new())
		dim.color = Color(0.01, 0.015, 0.03, 0.45)
		dim.mouse_filter = Control.MOUSE_FILTER_STOP
		screen.add_child(dim)
	root.add_child(screen)
	root.move_child(cursor, -1)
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
	carry = {}
	refresh = Callable()
	if back: c.mouse_free(false)

func toggle(n: String) -> void:
	if name_ == n: close()
	elif name_ == "": open(n)

func center(p: Control) -> void:
	var cc: CenterContainer = full(CenterContainer.new())
	cc.add_child(p)
	screen.add_child(cc)

func title(t: String, extra: Array = []) -> HBoxContainer:
	return Kit.row([Kit.label(t, 22), Kit.space()] + extra + [Kit.button("Close", func(): close())], 10)

func inv_changed() -> void: if refresh.is_valid(): refresh.call()

# ------------------------------------------------------------------ items
func slot_item(i: int):
	if i < 0: return null
	if i < 100: return c.inv[i] if i < c.inv.size() else null
	return box.slots[i - 100] if box.has("slots") and i - 100 < box.slots.size() else null

func describe(id: String, dur := 0) -> String:
	var it := Data.item(id)
	var t: String = it.name
	if it.has("info"): t += "\n" + it.info
	if it.has("tool"): t += "\nBreaks %s blocks %dx faster" % [{"pickaxe": "stone", "axe": "wooden", "shovel": "soft"}.get(it.tool, "few"), int(it.get("speed", 1))] if it.tool != "sword" else ""
	if it.has("damage"): t += "\nDamage %d" % int(it.damage)
	if it.has("food"): t += "\nRestores %d food" % int(it.food)
	if it.has("fuel"): t += "\nSmelts %d items" % int(it.fuel)
	if it.has("armor"): t += "\nBlocks %d%% damage" % (int(it.armor) * 4)
	if int(it.get("durability", 0)) > 0: t += "\n%d of %d uses left" % [dur if dur > 0 else int(it.durability), int(it.durability)]
	if c.stats.get("mode") == "creative" or c.role == "admin": t += "\n" + id
	return t

func slot_click(i: int, right: bool, shift: bool) -> void:
	var s = slot_item(i)
	if carry.is_empty():
		if s == null: return
		if shift: Net.act("quick", [i])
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

func ask_drop(i: int) -> void:
	if c.inv[i] == null: return
	if drop_ask == i and tip_t > 0:
		Net.act("drop", [i])
		drop_ask = -1
		tip_t = 0
	else:
		drop_ask = i
		tip("Press Q again to throw away %d %s for good" % [c.inv[i][1], Data.item_name(c.inv[i][0])])

func open_box(k: String, b: Dictionary, now: bool) -> void:
	box = b
	if now:
		open("bag")
		box_key = k
		box = b
		Kit.clear(screen)
		_bag()
	elif k == box_key and refresh.is_valid(): refresh.call()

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
	var slots := []
	var equip := []
	for q in [["space_helmet", 36], ["space_suit", 37], ["oxygen_tank", 38]]:
		var s := Slot.new(self, q[1])
		s.ghost = q[0]
		slots.append(s)
		equip.append(s)
	var money := Kit.label("", 16, Kit.WARM)
	var left := Kit.col([Kit.row([Kit.label("Inventory", 22), Kit.space(), money]), Kit.row([Kit.label("Wearing", 13, Kit.DIM)] + equip + [Kit.space(), Kit.button("Throw away", func():
		if not carry.is_empty():
			Net.act("drop", [carry.from])
			carry = {})], 6), grid(9, 27, 9, slots), Kit.sized(Control.new(), 0, 4), grid(0, 9, 9, slots), Kit.label("Shift click sends items across. Right click takes half.", 12, Kit.DIM)], 10)
	var lp := Kit.panel()
	lp.add_child(left)
	var rp := Kit.panel()
	var right: Control
	var redraw_right := Callable()
	if box_key != "":
		var t: String = {"chest": "Chest", "furnace": "Furnace", "ship": "Hold"}.get(box.type, "")
		if box.type == "furnace":
			var prog := Control.new()
			prog.custom_minimum_size = Vector2(90, 40)
			prog.draw.connect(func():
				var k: float = box.get("prog", 0.0)
				prog.draw_style_box(Kit.box(Kit.CARD_HI, 4), Rect2(6, 16, 78, 8))
				if k > 0: prog.draw_style_box(Kit.box(Kit.WARM, 4), Rect2(6, 16, maxf(8, 78 * k), 8)))
			var g := grid(100, 3, 3, slots)
			var kids := g.get_children()
			for k in kids: g.remove_child(k)
			kids[0].ghost = "raw_iron"
			kids[1].ghost = "coal"
			var burn := Kit.label("", 13, Kit.DIM)
			right = Kit.col([title(t), Kit.row([Kit.col([kids[0], Kit.label("Item", 12, Kit.DIM), kids[1], Kit.label("Fuel", 12, Kit.DIM)], 3), prog, kids[2]], 10), burn, Kit.label("Keeps working while you do other things.", 13, Kit.DIM, true)], 14)
			redraw_right = func():
				prog.queue_redraw()
				burn.text = "Heat left for %d items" % int(ceil(box.get("burn", 0.0)))
		else:
			var g := grid(100, box.slots.size(), 9, slots)
			right = Kit.col([title(t), Kit.scroll(g, 520, minf(420, ceil(box.slots.size() / 9.0) * 57 + 4))], 12)
	else:
		var list := Kit.col([], 5)
		var find := Kit.field("Search", search, 170)
		var tabs := []
		if c.stats.get("mode") == "creative": tabs = [Kit.button("Recipes", func(): bag_tab = "craft"; redraw_right.call()), Kit.button("All items", func(): bag_tab = "all"; redraw_right.call())]
		var can := CheckButton.new()
		can.text = "Can make now"
		can.focus_mode = Control.FOCUS_NONE
		can.button_pressed = only_can
		var fill := func():
			if bag_tab == "all" and c.stats.get("mode") == "creative": _fill_creative(list)
			else: _fill_recipes(list)
		can.toggled.connect(func(v): only_can = v; fill.call())
		find.text_changed.connect(func(t): search = t; fill.call())
		for t in tabs: t.pressed.connect(fill)
		right = Kit.col([title("Crafting", tabs), Kit.row([find, Kit.space(), can]), Kit.scroll(list, 470, 380)], 10)
		redraw_right = fill
	rp.add_child(right)
	center(Kit.row([lp, rp], 14))
	refresh = func():
		for s in slots: s.queue_redraw()
		money.text = Kit.money(int(c.stats.get("credits", 0)))
		if redraw_right.is_valid(): redraw_right.call()
	refresh.call()

func near_bench() -> bool:
	if c.creative(): return true
	var p: Player = c.player
	if c.view.body < 0: return false
	var id := Data.bid("crafting_table")
	var q := p.pos()
	var w := p.world()
	for y in range(-2, 4): for z in range(-5, 6): for x in range(-5, 6):
		if w.get_block(int(floor(q[0])) + x, int(floor(q[1])) + y, int(floor(q[2])) + z) == id: return true
	return false

func _fill_recipes(list: VBoxContainer) -> void:
	Kit.clear(list)
	var bench := near_bench()
	var rows := []
	for r in Data.recipes:
		var nm := Data.item_name(r.out.item)
		if search != "" and not nm.to_lower().contains(search.to_lower()): continue
		var have := Game.has_all(c.inv, r)
		var ok: bool = have and (r.station == "hand" or (r.station == "crafting_table" and bench))
		if only_can and search == "" and not have: continue
		if r.station == "furnace" and search == "": continue
		rows.append([0 if ok else (1 if have else 2), r, nm, ok])
	rows.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[2] < b[2])
	if rows.is_empty(): list.add_child(Kit.label("Nothing to make yet. Gather some wood, or turn off \"Can make now\" to see everything.", 14, Kit.DIM, true))
	for q in rows:
		var r: Dictionary = q[1]
		var parts := []
		for i in r["in"]:
			var sample: String = i.item if not i.item.begins_with("#") else Data.groups[i.item][0]
			var n := Game.count_of(c.inv, i.item)
			var ic := Kit.icon(Tex.icon(sample), 22)
			parts.append(Kit.row([ic, Kit.label("%d" % int(i.count), 13, Kit.TEXT if n >= int(i.count) else Kit.BAD)], 2))
		var where: String = {"hand": "", "crafting_table": "" if bench else "needs a workbench", "furnace": "in a furnace"}[r.station]
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = not q[3]
		b.custom_minimum_size.y = 54
		var tip_ := describe(r.out.item) + "\n"
		for i in r["in"]: tip_ += "\n%d %s" % [int(i.count), Data.item_name(i.item)]
		b.tooltip_text = tip_ + "\n\nShift click makes 10"
		var body := Kit.row([Kit.icon(Tex.icon(r.out.item), 36), Kit.col([Kit.label(q[2] + ("  x%d" % int(r.out.count) if int(r.out.count) > 1 else ""), 15, Kit.TEXT if q[0] < 2 else Kit.DIM)] + ([Kit.label(where, 12, Kit.WARM)] if where else []), 0), Kit.space()] + parts, 10)
		full(body)
		body.offset_left = 10; body.offset_right = -12
		b.add_child(body)
		b.pressed.connect(func():
			Net.act("craft", [r.id, 10 if Input.is_physical_key_pressed(KEY_SHIFT) else 1])
			c.sfx.play("place", -6, 1.3))
		list.add_child(b)

func _fill_creative(list: VBoxContainer) -> void:
	Kit.clear(list)
	var g := GridContainer.new()
	g.columns = 8
	for id in Data.items:
		if search != "" and not (Data.item_name(id).to_lower().contains(search.to_lower()) or id.contains(search)): continue
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(52, 52)
		b.icon = Tex.icon(id)
		b.expand_icon = true
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.add_theme_stylebox_override("normal", Kit.box(Kit.CARD, 8, 7))
		b.add_theme_stylebox_override("hover", Kit.box(Kit.CARD_HI, 8, 7))
		b.tooltip_text = describe(id)
		b.pressed.connect(func(): Net.act("take_creative", [id, 1 if Input.is_physical_key_pressed(KEY_CTRL) else mini(99, int(Data.item(id).stack))]))
		g.add_child(b)
	list.add_child(g)

# ------------------------------------------------------------------ map
func _map() -> void:
	var m := MapView.new()
	m.setup(c)
	m.custom_minimum_size = Vector2(980, 540)
	var p := Kit.panel()
	var tabs := []
	for pl in Data.planets:
		if pl.kind != "station": tabs.append(Kit.button(pl.name, func(): m.show_planet(pl.id)))
	p.add_child(Kit.col([title("Map", tabs), m, Kit.label("Only places you have been are shown. Drag to move, scroll to zoom.", 13, Kit.DIM)], 10))
	center(p)

# ------------------------------------------------------------------ nations
func _nation() -> void:
	var p := Kit.panel()
	var body := Kit.col([], 12)
	p.add_child(body)
	center(p)
	refresh = func():
		if root.get_viewport().gui_get_focus_owner() is LineEdit or root.get_viewport().gui_get_focus_owner() is TextEdit: return
		_nation_body(body)
	_nation_body(body)

func act(a: Array) -> void:
	root.get_viewport().gui_release_focus()
	Net.act("nation", a)

func _nation_body(v: VBoxContainer) -> void:
	Kit.clear(v)
	var n: Dictionary = c.my_nation()
	var R: Dictionary = Data.rules
	if n.is_empty():
		v.add_child(title("Nations"))
		for id in invites:
			v.add_child(Kit.row([Kit.label("%s invited you to %s" % [invites[id][1], invites[id][0]], 16, Kit.WARM), Kit.space(), Kit.button("Join", func(): act(["join", id]); invites.erase(id), true)]))
		var nm := Kit.field("Name", "", 240)
		var tag := Kit.field("Tag, 2 to 4 letters", "", 170)
		var gov := OptionButton.new()
		gov.focus_mode = Control.FOCUS_NONE
		for g in R.government_labels: gov.add_item(g)
		var col := ColorPickerButton.new()
		col.color = Kit.ACCENT
		col.custom_minimum_size = Vector2(60, 38)
		col.focus_mode = Control.FOCUS_NONE
		var found := Kit.button("Found for %s" % Kit.money(int(R.nation_create_cost)), func(): act(["create", nm.text, tag.text, gov.get_item_text(gov.selected), "#" + col.color.to_html(false)]), true)
		found.disabled = int(c.stats.get("credits", 0)) < int(R.nation_create_cost)
		v.add_child(Kit.label("Found your own", 17, Kit.ACCENT))
		v.add_child(Kit.row([nm, tag, gov, col]))
		v.add_child(Kit.row([Kit.label("You have %s. Sell goods at Meridian Station to earn more." % Kit.money(int(c.stats.get("credits", 0))), 14, Kit.DIM), Kit.space(), found]))
		v.add_child(Kit.label("Your own land", 17, Kit.ACCENT))
		v.add_child(Kit.row([Kit.label("One free 32 by 32 plot where only you can build.", 14, Kit.DIM), Kit.space(), Kit.button("Claim here", func(): act(["claim"])), Kit.button("Give up this plot", func(): act(["unclaim"]))]))
		if c.nations.size():
			v.add_child(Kit.label("In the world", 17, Kit.ACCENT))
			for o in c.nations.values(): v.add_child(Kit.label("%s [%s]  %s, %d citizens" % [o.name, o.tag, o.gov, o.members.size()], 15, Color(o.color).lightened(0.3)))
		return
	var me: String = n.members.get(c.my_id, {}).get("role", "citizen")
	var lead := me == "leader"
	v.add_child(title("%s  [%s]" % [n.name, n.tag]))
	var plots := 0
	for k in c.claims: if c.claims[k].get("nation") == n.id: plots += 1
	v.add_child(Kit.label("%s led by %s.  Land %d of %d plots.  Treasury %s" % [n.gov, n.members[n.leader].name, plots, n.members.size() * int(R.claims_per_member), Kit.money(int(n.treasury))], 15, Kit.DIM))
	var amount := Kit.field("Credits", "", 110)
	var land := Kit.row([Kit.button("Claim this land", func(): act(["claim"]), true), Kit.button("Give up this land", func(): act(["unclaim"])), Kit.space(), amount, Kit.button("Deposit", func(): act(["deposit", int(amount.text)]))])
	if lead: land.add_child(Kit.button("Withdraw", func(): act(["withdraw", int(amount.text)])))
	v.add_child(land)
	var mem := Kit.col([Kit.label("Citizens", 17, Kit.ACCENT)], 6)
	for id in n.members:
		var m: Dictionary = n.members[id]
		var r := Kit.row([Kit.label(m.name, 15), Kit.label(m.role, 13, Kit.DIM), Kit.space()])
		if lead and id != c.my_id:
			r.add_child(Kit.button("Make citizen" if m.role == "officer" else "Make officer", func(): act(["role", id, "citizen" if m.role == "officer" else "officer"])))
			r.add_child(Kit.button("Make leader", func(): act(["role", id, "leader"])))
			r.add_child(Kit.button("Remove", func(): act(["role", id, "remove"])))
		mem.add_child(r)
	if me != "citizen":
		for q in c.ents.people.values():
			if q.has("card") and q.card.tag == "": mem.add_child(Kit.row([Kit.label(q.card.name, 15, Kit.DIM), Kit.space(), Kit.button("Invite", func(): act(["invite", q.card.name]))]))
	v.add_child(Kit.scroll(mem, 760, 150))
	v.add_child(Kit.label("Laws", 17, Kit.ACCENT))
	var laws := TextEdit.new()
	laws.text = n.laws
	laws.editable = lead
	laws.placeholder_text = "Nothing written yet."
	laws.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	laws.custom_minimum_size = Vector2(760, 90)
	v.add_child(laws)
	var foot := Kit.row([Kit.button("Leave nation", func(): act(["leave"])), Kit.space()])
	if lead: foot.add_child(Kit.button("Save laws", func(): act(["laws", laws.text]), true))
	v.add_child(foot)
	if c.nations.size() > 1:
		var rel := Kit.col([Kit.label("Other nations", 17, Kit.ACCENT)], 6)
		for o in c.nations.values():
			if o.id == n.id: continue
			var r := Kit.row([Kit.label("%s [%s]" % [o.name, o.tag], 15, Color(o.color).lightened(0.3)), Kit.label("they are %s towards us" % o.relations.get(n.id, "neutral"), 13, Kit.DIM), Kit.space()])
			if lead:
				for k in R.relations: r.add_child(Kit.button(k.capitalize(), func(): act(["relation", o.id, k]), n.relations.get(o.id, "neutral") == k))
			else: r.add_child(Kit.label("we are " + n.relations.get(o.id, "neutral"), 13, Kit.DIM))
			rel.add_child(r)
		v.add_child(Kit.scroll(rel, 760, 110))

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
	p.add_child(Kit.col([title("The Exchange", [money]), Kit.row([Kit.col([Kit.label("Sell", 17, Kit.ACCENT), Kit.scroll(sell, 410, 380), lim]), Kit.col([Kit.label("Buy", 17, Kit.ACCENT), Kit.scroll(buy, 410, 380), Kit.label("Shift click trades 10 at a time. Other players sell cheaper.", 13, Kit.DIM)])], 18)], 12))
	center(p)
	var line := func(id: String, price: int, side: String, note: String, ok: bool) -> Control:
		var b := Kit.button(("Sell " if side == "sell" else "Buy ") + Kit.money(price), func(): Net.act("trade", [side, id, 10 if Input.is_physical_key_pressed(KEY_SHIFT) else 1]); c.sfx.play("pop", -8))
		b.disabled = not ok
		return Kit.row([Kit.icon(Tex.icon(id), 30), Kit.label(Data.item_name(id), 15), Kit.label(note, 13, Kit.DIM), Kit.space(), b])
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
	log_.custom_minimum_size = Vector2(980, 420)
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
	quick.custom_minimum_size.x = 980
	var p := Kit.panel()
	p.add_child(Kit.col([title("Server console"), quick, log_, e], 10))
	center(p)
	e.grab_focus()
	refresh = func(): log_.text = console_text

func console_line(t: String) -> void:
	console_text = (console_text + t + "\n").right(24000)
	if name_ == "console": refresh.call()

func _players() -> void:
	var p := Kit.panel()
	var v := Kit.col([Kit.label("Online", 20)], 6)
	v.add_child(Kit.row([Kit.label(c.my_name, 16, Kit.ACCENT), Kit.space(), Kit.label("you", 13, Kit.DIM)]))
	for q in c.ents.people.values():
		if q.has("card"): v.add_child(Kit.row([Kit.label(("[%s] " % q.card.tag if q.card.tag else "") + q.card.name, 16), Kit.space(), Kit.label("in space" if q.b == -1 else (Data.planets[q.b].name if q.b >= 0 else ""), 13, Kit.DIM)]))
	v.custom_minimum_size.x = 340
	p.add_child(v)
	center(p)

# ------------------------------------------------------------------ pause and settings
func _pause() -> void:
	var p := Kit.panel(24)
	var v := Kit.col([Kit.label("Paused", 26), Kit.label("The world keeps going.", 13, Kit.DIM)], 10)
	for q in [["Continue", func(): close()], ["Character", func(): close(false); c.edit_character()], ["Settings", func(): open("settings")], ["Controls", func(): open("help")]]: v.add_child(Kit.sized(Kit.button(q[0], q[1], q[0] == "Continue"), 260, 42))
	if c.role == "admin": v.add_child(Kit.sized(Kit.button("Server console", func(): open("console")), 260, 42))
	v.add_child(Kit.sized(Kit.button("Leave" if not c.launched else "Leave and close", func(): c.quit_to_menu()), 260, 42))
	p.add_child(v)
	center(p)

func _help() -> void:
	var p := Kit.panel(24)
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 22)
	g.add_theme_constant_override("v_separation", 9)
	for q in [["W A S D", "Move"], ["Space", "Jump, swim up"], ["Ctrl or double W", "Sprint"], ["Shift", "Sneak"], ["Left mouse", "Break, hit"], ["Right mouse", "Place, use, eat, wear"], ["1 to 9, wheel", "Choose item"], ["Q twice", "Throw item away"], ["E", "Inventory and crafting"], ["F", "Get in or out of a vehicle"], ["G", "Call your ship"], ["H, P near a ship", "Open hold, pack up"], ["M", "Map"], ["N", "Nation and land"], ["T, /", "Chat, commands"], ["Tab", "Who is online"], ["V", "Change camera"], ["F1", "Hide the screen texts"], ["F2", "Picture"], ["` or F10", "Admin console"], ["Double Space", "Fly in creative"], ["R in a ship", "Cruise"]]:
		g.add_child(Kit.label(q[0], 15, Kit.ACCENT))
		g.add_child(Kit.label(q[1], 15))
	p.add_child(Kit.col([title("Controls"), g], 16))
	center(p)

func _settings() -> void:
	var p := Kit.panel(24)
	p.add_child(Kit.col([title("Settings"), settings_body()], 16))
	center(p)

func settings_body() -> Control:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 10)
	var slide := func(t: String, key: String, lo: float, hi: float, st: float, fmt: Callable):
		var s := HSlider.new()
		s.min_value = lo; s.max_value = hi; s.step = st; s.value = c.opt[key]
		s.custom_minimum_size = Vector2(260, 24)
		s.focus_mode = Control.FOCUS_NONE
		var v := Kit.label(fmt.call(c.opt[key]), 14, Kit.DIM)
		v.custom_minimum_size.x = 90
		s.value_changed.connect(func(x): c.opt[key] = x; v.text = fmt.call(x); c.apply_options())
		for n in [Kit.label(t, 15), s, v]: g.add_child(n)
	var pct := func(x): return "%d%%" % roundi(x * 100)
	slide.call("View distance", "view", 6, 24, 1, func(x): return "%d blocks" % (int(x) * 32))
	slide.call("Picture sharpness", "scale", 0.5, 1.0, 0.05, pct)
	slide.call("Field of view", "fov", 60, 100, 1, func(x): return "%d" % int(x))
	slide.call("Mouse speed", "sens", 0.2, 3.0, 0.05, pct)
	slide.call("Volume", "vol", 0.0, 1.0, 0.05, pct)
	var checks := HFlowContainer.new()
	checks.custom_minimum_size.x = 460
	for q in [["Shadows", "shadows"], ["Limit frames to the screen", "vsync"], ["Full screen", "full"], ["Discovery cameras", "cine"], ["Walking sway", "bob"], ["Show frame rate", "fps"], ["Show coordinates", "coords"], ["Mouse up looks down", "flip"]]:
		var b := CheckButton.new()
		b.text = q[0]
		b.focus_mode = Control.FOCUS_NONE
		b.button_pressed = c.opt[q[1]]
		b.custom_minimum_size.x = 225
		b.toggled.connect(func(x): c.opt[q[1]] = x; c.apply_options())
		checks.add_child(b)
	return Kit.col([g, checks], 14)
