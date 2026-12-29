class_name BagScreen
extends RefCounted
## The inventory (key E): what the player carries on the left. On the right what can be made, or in creative mode
## everything there is, or the chest, furnace or hold that was opened.
## Things to make are sorted into shelves (craft.gd). A tile stands for everything that only differs in colour or material.
## What can be made now comes first everywhere, and the picture of a tile goes through all of its kinds that can be made.

const RIGHT := 632.0 ## how wide the right side is
const SIDE := 262.0 ## the page about what is chosen
const TURN := 1.3 ## seconds each kind is shown on a tile
const NOW := "You can make these now"

static var shelf := "now" ## the shelf that was open last: "now" is what can be made with what one carries
static var all_shelf := "all"
static var picked := {} ## family -> item chosen last
static var on := "" ## family shown on the right
static var way := -1 ## which of several recipes, -1: the one that can be made
static var search := ""
static var recipes := false ## in creative mode: shows how things are made instead of everything there is

var ui: Ui
var c
var cooking := false ## only what is made at a stove
var making := true ## false: the list of everything, in creative mode
var slots := []
var trail := [] ## what was shown before a part was opened
var tiles := {} ## family -> button
var kin := {} ## family -> [items], what can be made comes first
var can := {} ## family -> those of them that can be made now
var turn_ := 0 ## counts up every TURN seconds
var drawn := [] ## what the page was made from: it is only made anew when that changes, so nothing jumps under the pointer
var types: ScrollContainer ## the kinds of the chosen family. It stays when the page is made anew, scrolled as it was
var list: VBoxContainer
var page: VBoxContainer
var heads: Control
var shelves: HBoxContainer
var back_: Button ## put things back into the list of everything
var draw_right := Callable()
var lesson: VBoxContainer ## what the tutorial asks for, beside the character
var wanted := [] ## the families it wants made now
var _bench := {}

func _init(u: Ui) -> void:
	ui = u
	c = ui.c

func open(cook := false) -> void:
	cooking = cook
	making = not c.creative() or cook or recipes
	var lp := Kit.panel(16)
	lp.add_child(_left())
	var rp := Kit.panel(16)
	rp.custom_minimum_size.x = RIGHT + 32 if ui.box_key == "" else 0.0
	rp.add_child(Kit.col([ui.title(title()), _box()], 14) if ui.box_key != "" else _goods())
	ui.center(Kit.row([Kit.grow(lp), rp], 12))
	ui.refresh = fresh
	fresh()

func fresh() -> void:
	for s in slots: if is_instance_valid(s): s.queue_redraw()
	if draw_right.is_valid(): draw_right.call()

# ------------------------------------------------------------------ what the player carries
func _left() -> Control:
	var equip := Kit.col([], 5)
	for q in [["space_helmet", 36], ["space_suit", 37], ["oxygen_tank", 38], ["iron_shield", 39]]:
		var s := Slot.new(ui, q[1])
		s.ghost = q[0]
		slots.append(s)
		equip.add_child(s)
	var n: Dictionary = c.my_nation()
	var side := Kit.col([Kit.head(c.my_name, 16), ui._with_badge(n, Kit.label(n.get("name", "No nation"), 14, Kit.DIM)), Kit.space()], 6)
	lesson = null
	if ui.tut != null: # what it asks for is mostly made here
		lesson = Kit.col([], 5)
		side.add_child(lesson)
		_lesson()
	else: for q in ["[kb:Shift][kb:LMB] Send across", "[kb:RMB] Take half, put one", "[kb:Q] Drop"]: if not Controls.pad: side.add_child(Kit.keys(q, 13, Kit.DIM)) # a controller has them in the line at the bottom
	var belt := ui.grid(0, 9, 9, slots)
	belt.set_meta("first", true)
	var v := Kit.col([Kit.row([equip, Kit.sized(ui._portrait(), 176, 223), Kit.grow(side)], 14), Kit.space(), Kit.head("Bag", 13, Kit.DIM), ui.grid(9, 27, 9, slots), Kit.head("In the hand", 13, Kit.DIM), belt], 8)
	v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return v

func _lesson() -> void:
	for n in lesson.get_children():
		lesson.remove_child(n)
		n.queue_free()
	if ui.tut == null: return
	lesson.add_child(Kit.head(ui.tut.title, 13, Kit.WARM))
	var rows: Array = ui.tut.get("rows", [])
	if rows.is_empty(): lesson.add_child(Kit.keys(ui.tut.text, 13, Kit.TEXT, 236))
	else: lesson.add_child(preload("res://scripts/client/part_tutorial.gd").rows(ui.tut, 236, rows.size() > 4))

## The tutorial says something new while this is open.
func learn(before) -> void:
	if lesson and is_instance_valid(lesson): _lesson()
	if list == null or not is_instance_valid(list) or not making or cooking or ui.box_key != "" or shelf != "now" or search != "": return
	if (before.get("make", []) if before != null else []) == _asked(): return
	if trail.is_empty(): on = ""
	_list()

func _asked() -> Array: return ui.tut.get("make", []) if ui.tut != null else []

# ------------------------------------------------------------------ making things, or taking them in creative mode
func _goods() -> Control:
	var top := []
	if c.creative() and not cooking: top.append(Kit.tabs([["all", "All items"], ["make", "Recipes"]], "make" if making else "all", _mode, 34))
	else: top.append(Kit.head("Cooking" if cooking else "Crafting", 17))
	for t in top: if t.has_meta("turn"): t.remove_meta("turn") # the triggers turn the shelves
	var find := Kit.field("Search", search, 190)
	find.clear_button_enabled = true
	find.text_changed.connect(func(t):
		search = t
		_list())
	heads = Kit.row(top + [Kit.space(), find], 10)
	shelves = Kit.row([], 4)
	list = Kit.col([], 6)
	page = Kit.col([], 8)
	var area := Kit.scroll(list, 0, 0)
	area.name = "area"
	var side := Kit.card(12, Kit.LINE, Color(0.02, 0.035, 0.09, 0.6))
	side.custom_minimum_size.x = SIDE
	side.add_child(page)
	side.visible = making
	var body := Kit.grow(Kit.row([Kit.grow(Kit.grow(area), true), side], 12), true)
	var under := Control.new() # the list, and over it the place where things are put back
	under.add_child(ui.full(body))
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	Kit.grow(under, true)
	back_ = Button.new()
	back_.focus_mode = Control.FOCUS_NONE
	back_.set_anchors_preset(Control.PRESET_FULL_RECT)
	back_.add_theme_stylebox_override("normal", Kit.box(Color(0.05, 0.12, 0.26, 0.93), 5, 0, Kit.ACCENT))
	for k in ["hover", "pressed"]: back_.add_theme_stylebox_override(k, Kit.box(Color(0.08, 0.2, 0.42, 0.95), 5, 0, Kit.GLOW))
	back_.text = "Put it back here"
	back_.add_theme_font_size_override("font_size", 19)
	back_.pressed.connect(put_back)
	back_.visible = false
	under.add_child(back_)
	draw_right = _states
	_shelves()
	_list()
	return Kit.col([heads, shelves, under], 10)

func _mode(to: String) -> void:
	recipes = to == "make"
	search = ""
	ui.open("bag")

func _open(to: String) -> void:
	if making: shelf = to
	else: all_shelf = to
	search = ""
	trail.clear()
	(heads.get_child(heads.get_child_count() - 1) as LineEdit).text = ""
	c.sfx.play("click", -14)
	_shelves()
	_list()
	_area().scroll_vertical = 0
func _area() -> ScrollContainer: return list.get_parent()
func _now() -> String: return shelf if making else all_shelf

func _shelves() -> void:
	for n in shelves.get_children():
		shelves.remove_child(n)
		n.queue_free()
	shelves.visible = not cooking
	var all := [["now", "Ready", "crafting_table"] if making else ["all", "All", "chest"]]
	for s in Craft.SHELVES: if not making or s[0] != "nature": all.append(s)
	shelves.add_child(Kit.turner(-1))
	for s in all:
		var pic := Kit.icon(Tex.icon(s[2]), 30)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var l := Kit.label(s[1], 12, Color.WHITE if s[0] == _now() else Kit.DIM)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var b := Kit.pick(Kit.col([pic, l], 0), s[0] == _now(), _open.bind(s[0]), 4)
		b.custom_minimum_size.y = 58
		b.set_meta("shelf", s[0])
		shelves.add_child(Kit.grow(b))
	shelves.add_child(Kit.turner(1))
	Kit.turn(shelves, all.map(func(s): return s[0]), _now(), _open)

func bench(block: String) -> bool:
	if not _bench.has(block): _bench[block] = block == "hand" or ui.near_bench(block)
	return _bench[block]

## 0: can be made now, 1: only its workbench is missing, 2: parts are missing.
func state(id: String) -> int:
	var best := 2
	for r in Craft.made(id):
		if r.station == "furnace" or not Game.has_all(c.inv, r): continue
		best = mini(best, 0 if bench(r.station) else 1)
	return best

func _fits(id: String) -> bool:
	return search == "" or Data.item_name(id).to_lower().contains(search.to_lower()) or (not making and id.contains(search.to_lower()))

## The tiles. They keep their places while things are made, only opening a shelf or searching sorts them again.
func _list() -> void:
	_bench.clear()
	for n in list.get_children():
		list.remove_child(n)
		n.queue_free()
	tiles.clear()
	kin.clear()
	can.clear()
	ui._unpainted.clear()
	if not making: return _everything()
	var order := []
	for id in Data.items:
		var rs := Craft.made(id)
		if rs.is_empty() or not _fits(id): continue
		if cooking and not Data.item(id).has("serving"): continue
		if search == "" and rs.all(func(r): return r.station == "furnace"): continue
		var f := Craft.family(id)
		if not kin.has(f):
			kin[f] = []
			order.append(f)
		kin[f].append(id)
	var how := {}
	for f in order:
		_sort(f)
		how[f] = state(kin[f][0])
		if how[f] == 0 and picked.has(f) and state(picked[f]) != 0: picked.erase(f)
	var parts := {} # head -> families
	for f in order:
		var id: String = kin[f][0]
		if not cooking and search == "" and (shelf == "now" and how[f] > 0 or shelf != "now" and Craft.shelf(id) != shelf): continue
		var h := {"tools": "Tools", "combat": "Combat"}.get(Craft.shelf(id), Craft.part_of(id)) as String if shelf == "now" and search == "" else ("" if search != "" or cooking else Craft.part_of(id))
		if how[f] == 0 and shelf != "now" and search == "" and not cooking: h = NOW
		if not parts.has(h): parts[h] = []
		parts[h].append(f)
	wanted.clear()
	if shelf == "now" and search == "" and not cooking: _first(parts)
	var heads_ := Craft.heads(parts.keys())
	if NOW in heads_:
		heads_.erase(NOW)
		heads_.push_front(NOW)
	for h in heads_:
		var in_order: Array = range(parts[h].size()) # sort_custom may swap equal ones, so their place counts too
		in_order.sort_custom(func(a, b): return [how[parts[h][a]], a] < [how[parts[h][b]], b])
		if h != "": list.add_child(Kit.head(h, 12, Kit.DIM))
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 5)
		g.add_theme_constant_override("v_separation", 5)
		for i in in_order:
			var f: String = parts[h][i]
			tiles[f] = _tile(f)
			g.add_child(tiles[f])
		list.add_child(g)
	if tiles.is_empty():
		var none := "Nothing by that name." if search != "" else "Nothing yet. Gather some wood first, or look through the shelves above to see what there is."
		list.add_child(Kit.label(none, 15, Kit.DIM, true))
	if not tiles.has(on):
		on = tiles.keys()[0] if tiles.size() else ""
		way = -1
	_states()

## What the tutorial asks for stands above everything else, also while its parts are missing.
func _first(parts: Dictionary) -> void:
	for id in _asked():
		var f := Craft.family(id)
		if not kin.has(f) or f in wanted: continue
		wanted.append(f)
		picked[f] = id
		for h in parts: parts[h].erase(f)
	if wanted.is_empty(): return
	for h in parts.keys(): if parts[h].is_empty(): parts.erase(h)
	list.add_child(Kit.head("For this step", 12, Kit.WARM))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 5)
	g.add_theme_constant_override("v_separation", 5)
	for f in wanted:
		tiles[f] = _tile(f)
		g.add_child(tiles[f])
	list.add_child(g)
	if on not in wanted: # the first one that can be made now
		var some := wanted.filter(func(f): return state(picked[f]) == 0)
		on = some[0] if some.size() else wanted[0]
		way = -1

## The kinds of a family: first what can be made now, then what only lacks its workbench. Done when a shelf or a tile is
## opened and not while things are made, so they keep their places.
func _sort(f: String) -> void:
	var how := {}
	for id in kin[f]: how[id] = [state(id), Craft.rank(id), Data.item_name(id)]
	kin[f].sort_custom(func(a, b): return how[a] < how[b])

## What the picture of a tile shows: each kind that can be made in turn. The open one stands still, it is what gets made.
func face(f: String) -> String:
	var l: Array = can.get(f, [])
	return l[turn_ % l.size()] if f != on and l.size() > 1 and f not in wanted else shown(f)

func _face(f: String) -> void:
	var b: Button = tiles[f]
	var id := face(f)
	if b.get_meta("shows") == id: return
	b.set_meta("shows", id)
	b.get_meta("words").text = Data.item_name(id)
	_paint(b.get_meta("pic"), id)

## The one of a family that is made: the one chosen before, else the best one that can be made.
func shown(f: String) -> String:
	var l: Array = kin[f]
	if picked.get(f, "") in l: return picked[f]
	for want in [0, 1]:
		var some := l.filter(func(id): return state(id) == want)
		if some.size(): return some[-1] if f.begins_with("of:") else some[0]
	return l[0]

func _tile(f: String) -> Button:
	var words := Kit.label("", 13, Kit.TEXT, true)
	words.max_lines_visible = 2
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.size_flags_vertical = Control.SIZE_FILL
	var pic := Kit.icon(null, 34)
	var bits := [pic, Kit.grow(words)]
	if kin[f].size() > 1: bits.append(Kit.label(str(kin[f].size()), 12, Kit.ACCENT))
	var b := Kit.pick(Kit.row(bits, 7), false, func(): _press(f), 5)
	b.custom_minimum_size = Vector2(0, 46)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("pic", pic)
	b.set_meta("words", words)
	b.set_meta("shows", "")
	return b

func _press(f: String) -> void:
	if f == on and state(shown(f)) == 0 and trail.is_empty(): # once more on the same tile makes it
		_make(1)
		return
	trail.clear()
	if f != on:
		if can.get(f, []).size() > 1 or f in wanted: picked[f] = face(f) # one gets what one saw
		_sort(f)
	on = f
	way = -1
	c.sfx.play("click", -14)
	_states()
	if Controls.pad and page.has_meta("make") and is_instance_valid(page.get_meta("make")) and not page.get_meta("make").disabled: Controls.me.pointer.choose(page.get_meta("make"))

## Colours of the tiles and the page about the chosen thing: after every change of what one carries.
func _states() -> void:
	back_.visible = false
	_bench.clear()
	if not making: return
	for f in tiles:
		var b: Button = tiles[f]
		can[f] = kin[f].filter(func(id): return state(id) == 0)
		_face(f)
		var s := state(face(f))
		b.get_child(0).modulate.a = [1.0, 0.75, 0.42][s]
		Kit.mark(b, f == on)
	_page()

func _paint(pic: TextureRect, id: String) -> void:
	pic.set_meta("paints", id) # a picture that is drawn late must not replace a newer one
	if Tex.icons.has(id): pic.texture = Tex.icon(id)
	else: ui.paint_later(pic, id)

# ------------------------------------------------------------------ the page about one thing
func _page() -> void:
	var carried := {}
	for q in c.inv.slice(0, Game.INV): if q != null: carried[q[0]] = carried.get(q[0], 0) + int(q[1])
	var from := [on, trail.duplicate(), way, "" if on == "" else shown(on), carried, bench("crafting_table"), bench("stove")]
	if from == drawn: return
	var stays: bool = is_instance_valid(types) and trail.is_empty() and drawn[0] == on and types.get_meta("all") == kin[on]
	drawn = from
	if stays: page.remove_child(types)
	else: types = null
	for n in page.get_children():
		page.remove_child(n)
		n.queue_free()
	page.remove_meta("make")
	if on == "" and trail.is_empty(): return
	var id: String = trail[-1] if trail.size() else shown(on)
	var all: Array = [id] if trail.size() else kin[on]
	var rs := Craft.made(id)
	var best := rs.find_custom(func(r): return Game.has_all(c.inv, r) and r.station != "furnace")
	var r: Dictionary = rs[way] if way >= 0 and way < rs.size() else rs[maxi(0, best)]
	if trail.size(): page.add_child(Kit.button("Back to %s" % Data.item_name(trail[-2] if trail.size() > 1 else shown(on)), func():
		trail.pop_back()
		way = -1
		_page()))
	var name_ := Kit.label(Data.item_name(id) + ("  x%d" % int(r.out.count) if int(r.out.count) > 1 else ""), 17, Kit.TEXT, true)
	name_.add_theme_font_override("font", Kit.bold())
	var top := Kit.row([Kit.icon(Tex.icon(id), 60), Kit.grow(name_)], 12)
	top.set_meta("item", id)
	top.mouse_filter = Control.MOUSE_FILTER_PASS
	page.add_child(top)
	if all.size() > 1: page.add_child(_family(all, id))
	else: page.add_child(Kit.keys(ItemInfo.about(id), 13, Kit.DIM, SIDE - 26))
	page.add_child(Kit.head("What you need", 12, Kit.DIM))
	var needs := Kit.col([], 4)
	for i in r["in"]: needs.add_child(_need(i))
	page.add_child(Kit.scroll(needs, 0, 0))
	Kit.grow(page.get_child(-1), true)
	if rs.size() > 1: page.add_child(Kit.button("Another way to make it", func():
		way = (rs.find(r) + 1) % rs.size()
		_page()))
	var there: bool = r.station != "furnace" and bench(r.station)
	var where: String = "Made in a furnace." if r.station == "furnace" else "" if there else {"crafting_table": "Stand near a workbench.", "stove": "Stand near a stove."}[r.station]
	if where: page.add_child(Kit.row([Kit.icon(Tex.icon(r.station if Data.items.has(r.station) else "crafting_table"), 24), Kit.grow(Kit.label(where, 14, Kit.WARM, true))], 8))
	var have := Game.has_all(c.inv, r)
	var plan := Craft.steps(c.inv, r, bench) if there and not have and r.station != "stove" else [] # the parts it lacks can be made from what one carries
	var one := Kit.button("Cook" if r.station == "stove" else "Make with parts" if plan.size() > 1 else "Make", func():
		if plan.is_empty(): _do(r, 1)
		for q in plan: Net.act("craft", q)
		if plan.size(): c.sfx.play("place", -6, 1.3), true)
	one.disabled = not (have and there) and plan.size() < 2
	Kit.grow(one)
	one.custom_minimum_size.y = 42
	page.set_meta("make", one)
	var row := Kit.row([one], 6)
	if plan.is_empty() and r.station != "stove":
		var many := 0
		while many < 64 and have and Game.has_all(c.inv, r, many + 1): many += 1
		for n in [mini(10, many), many]:
			var b := Kit.button("x%d" % n if n < many or many <= 10 else "All", func(): _do(r, n))
			b.disabled = not there
			b.custom_minimum_size.y = 42
			if n > 1 and (n == many or many > 10): row.add_child(b)
			if many <= 10: break
	page.add_child(row)

func _make(n: int) -> void:
	var b: Button = page.get_meta("make", null)
	if b and not b.disabled: b.pressed.emit()

func _do(r: Dictionary, n: int) -> void:
	Net.act("craft", [r.id, n])
	c.sfx.play("place", -6, 1.3)
	if r.station == "stove": ui.close() # the pot is on the stove, watch it

## The same thing in other colours or materials.
func _family(all: Array, id: String) -> Control:
	if types == null:
		var flow := HFlowContainer.new()
		for k in ["h_separation", "v_separation"]: flow.add_theme_constant_override(k, 4)
		for q in all:
			var b := ui._item_button(q, 38)
			b.set_meta("plain", b.get_theme_stylebox("normal"))
			b.pressed.connect(func():
				picked[on] = q
				way = -1
				_states())
			flow.add_child(b)
		var rows := ceili(all.size() / 5.0)
		types = Kit.scroll(flow, SIDE - 24, minf(rows, 3) * 42.0 - 4)
		types.set_meta("all", all.duplicate())
		if rows > 3: types.set_deferred.call_deferred("scroll_vertical", maxi(0, all.find(id) / 5 - 1) * 42)
	for b in types.get_child(0).get_children():
		var q: String = b.get_meta("item")
		b.modulate.a = 1.0 if q == id else [1.0, 0.75, 0.45][state(q)]
		b.add_theme_stylebox_override("normal", Kit.box(Kit.CARD_HI, 4, 3, Kit.GLOW) if q == id else b.get_meta("plain"))
	return types

## One part it takes. A part that can be made opens its own page.
func _need(i: Dictionary) -> Control:
	var n := Game.count_of(c.inv, i.item)
	var enough: bool = n >= int(i.count)
	var ids: Array = Data.groups.get(i.item, [i.item])
	var id: String = ids[0]
	for q in ids: if Game.count_of(c.inv, q) > 0: id = q
	var many := Kit.label("%d / %d" % [n, int(i.count)], 14, Kit.GOOD if enough else Kit.BAD)
	var name_ := Kit.label(Data.item_name(i.item), 13, Kit.TEXT, true)
	name_.max_lines_visible = 2
	name_.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var can := not Craft.made(id).is_empty() and id not in trail
	var b := Kit.pick(Kit.row([Kit.icon(Tex.icon(id), 28), Kit.grow(name_), many], 8), false, func():
		if not can: return
		trail.append(id)
		way = -1
		c.sfx.play("click", -14)
		_page(), 5)
	b.custom_minimum_size.y = 40
	b.set_meta("item", id)
	return b

# ------------------------------------------------------------------ everything, in creative mode
func _everything() -> void:
	var game: GameView = c.part("games").view
	var parts := {}
	for id in Data.items:
		if game and not game.offers(id) or not _fits(id): continue
		if search == "" and all_shelf != "all" and Craft.shelf(id) != all_shelf: continue
		var h := "" if search != "" else (Craft.part_of(id) if all_shelf != "all" else str(Craft.SHELVES.filter(func(s): return s[0] == Craft.shelf(id))[0][1]))
		if not parts.has(h): parts[h] = []
		parts[h].append(id)
	for h in Craft.heads(parts.keys()) if all_shelf != "all" else parts.keys():
		if h != "": list.add_child(Kit.head(h, 12, Kit.DIM))
		var g := GridContainer.new()
		g.columns = 11
		for k in ["h_separation", "v_separation"]: g.add_theme_constant_override(k, 4)
		for id in parts[h]:
			var b := ui._item_button(id, 51)
			b.pressed.connect(func(): Net.act("take_creative", [id, 1 if Controls.down(KEY_CTRL) > 0 else mini(99, int(Data.item(id).stack))]))
			g.add_child(b)
		list.add_child(g)
	if parts.is_empty(): list.add_child(Kit.label("Nothing by that name.", 15, Kit.DIM, true))

## Is the list of everything open, which takes things back?
func takes_back() -> bool: return ui.box_key == "" and not making and is_instance_valid(back_)

func put_back() -> void:
	if ui.carry.is_empty(): return
	Net.act("put_back", [ui.carry.from, ui.carry.count])
	ui.carry = {}
	c.sfx.play("pop", -10, 0.8)

func step() -> void:
	if not is_instance_valid(back_): return
	back_.visible = takes_back() and not ui.carry.is_empty()
	if not making or int(c.now / TURN) == turn_: return
	turn_ = int(c.now / TURN)
	for f in tiles: if can.get(f, []).size() > 1: _face(f)

# ------------------------------------------------------------------ a chest, a furnace, a hold, a find
func _box() -> Control:
	var box: Dictionary = ui.box
	match box.type:
		"furnace": return _furnace()
		"loot": return _loot()
	var g := ui.grid(100, box.slots.size(), 9, slots)
	var v := Kit.col([Kit.scroll(g, 0, minf(456, ceil(box.slots.size() / 9.0) * 57 + 4))], 12)
	if box.has("lock"): # whose it is, see access.gd
		var says := Kit.row([Kit.icon(Glyph.tex({"me": "lock", "friends": "people", "nation": "flag", "key": "key"}[box.lock]), 20), Kit.grow(Kit.label({"me": "Only you can open it.", "friends": "You and your friends can open it."}.get(box.lock if box.owner == c.my_id else "", Access.lock_says(box)), 15, Kit.DIM, true))], 10)
		if box.lock == "key": says.add_child(Kit.button("Cut another key", func(): Net.act("home_key", [])))
		v.add_child(says)
	return v

func _furnace() -> Control:
	var prog := Kit.sized(Control.new(), 120, 52)
	prog.draw.connect(func():
		var k: float = ui.box.get("prog", 0.0)
		prog.draw_style_box(Kit.box(Kit.CARD_HI, 4), Rect2(8, 22, 104, 8))
		if k > 0: prog.draw_style_box(Kit.box(Kit.WARM, 4), Rect2(8, 22, maxf(8, 104 * k), 8)))
	var g := ui.grid(100, 3, 3, slots)
	var kids := g.get_children()
	for k in kids: g.remove_child(k)
	g.queue_free()
	kids[0].ghost = "raw_iron"
	kids[1].ghost = "coal"
	var burn := Kit.label("", 14, Kit.WARM)
	var stove: bool = c.view.body >= 0 and Data.base(maxi(0, ui._box_block())) == "stove"
	var named := func(s: Slot, t: String) -> Control:
		s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var l := Kit.label(t, 13, Kit.DIM)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return Kit.col([s, l], 3)
	var line := Kit.row([Kit.col([named.call(kids[0], "What goes in"), named.call(kids[1], "Fuel")], 10), prog, named.call(kids[2], "Done")], 14)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	for q in line.get_children(): q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var v := Kit.col([Kit.space(), line, burn, Kit.label("It keeps working while you do other things.", 14, Kit.DIM)], 14)
	for i in [2, 3]: v.get_child(i).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if stove:
		var cook := Kit.sized(Kit.button("Cook a meal", func(): ui.cook(), true), 220, 44)
		cook.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(cook)
	v.add_child(Kit.space())
	draw_right = func():
		prog.queue_redraw()
		burn.text = "Heat left for %d items" % int(ceil(ui.box.get("burn", 0.0)))
	return v

func _loot() -> Control:
	var g := ui.grid(100, ui.box.slots.size(), 3, slots)
	var all := Kit.sized(Kit.button("Take all", func():
		for i in ui.box.slots.size(): if ui.box.slots[i] != null: Net.act("quick", [100 + i]), true), 180, 44)
	all.set_meta("first", true)
	var note := Kit.label("", 14, Kit.DIM, true)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for q in [g, all]: q.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var place := Kit.label(ui.box.get("place", ""), 15, Kit.WARM)
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	draw_right = func():
		var more: bool = ui.box.slots.any(func(q): return q != null)
		all.disabled = not more
		note.text = "Only you see this loot. Everyone finds their own. What you leave stays here for you." if more else "You emptied this chest. Other players still find their own loot in it."
	return Kit.col([Kit.space(), place, g, all, note, Kit.space()], 16)

func title() -> String:
	var box: Dictionary = ui.box
	if box.has("lock"): return {"me": "Private Chest", "friends": "Friends Chest", "nation": "Nation Chest", "key": "Key Chest"}[box.lock]
	if box.type == "loot": return box.get("name", "Loot")
	return {"chest": "Chest", "furnace": "Stove" if Data.base(maxi(0, ui._box_block())) == "stove" else "Furnace", "ship": "Hold"}.get(box.type, "")
