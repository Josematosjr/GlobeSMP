class_name StallView
extends Control
## The stall of a player. Visitors see goods and what it looks for; the owner fills it, sets prices and pays the rent.
## Everything works without typing: prices go up and down with buttons. The rules are the server's (part_stalls.gd).

const WIDE := 432.0
const HIGH := 350.0
const PAGES := ["goods", "wants", "meals", "more"]
var c
var d := {} ## what the server told, see part_stalls.gd _open
var page := "goods" ## for the owner: "goods", "wants", "meals", "more"
var pick := -1 ## the place in the bag that is about to be put on the stall
var want := "" ## the item to look for
var price := 1
var count := 10
var left := Kit.col([], 5)
var right := Kit.col([], 5)
var title := Kit.head("", 21, Kit.WARM)
var under := Kit.label("", 15, Kit.DIM)
var money := Kit.label("", 18, Kit.WARM)
var tabs := Kit.row([], 6)
var foot := Kit.row([], 10)
var find_: LineEdit
var card_ := ItemCard.new()
var _had := []
var _look := 0.0

func open(client, data: Dictionary) -> void:
	c = client
	d = data
	theme = Kit.theme()
	set_anchors_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.03, 0.4)
	dim.set_anchors_preset(PRESET_FULL_RECT)
	add_child(dim)
	var p := Kit.panel(20)
	p.add_child(Kit.col([Kit.row([title, under, Kit.space(), money, Kit.keys("[key:Esc] Close", 14, Kit.DIM)], 14), tabs,
		Kit.row([Kit.scroll(left, WIDE, HIGH), Kit.scroll(right, WIDE, HIGH)], 18), foot], 12))
	var cc := CenterContainer.new()
	cc.set_anchors_preset(PRESET_FULL_RECT)
	cc.add_child(p)
	add_child(cc)
	p.pivot_offset = Vector2(450, 260)
	p.scale = Vector2(0.95, 0.95)
	p.modulate.a = 0.0
	var tw := p.create_tween().set_parallel()
	tw.tween_property(p, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "modulate:a", 1.0, 0.1)
	card_.ui = c.ui
	add_child(card_)
	tabs.set_meta("turn", func(by: int): show_page(PAGES[posmod(PAGES.find(page) + by, PAGES.size())]))
	fill()

func news(data: Dictionary) -> void:
	d = data
	fill()

func _ask(what: String, v := []) -> void:
	Net.act("stall", d.at + [what] + v)
	c.sfx.play("pop", -8)

func show_page(what: String) -> void:
	page = what
	pick = -1
	want = ""
	c.sfx.play("pop", -10)
	fill()

func fill() -> void:
	for n in [left, right, tabs, foot]: Kit.clear(n)
	_had = c.inv.duplicate(true)
	money.text = Kit.money(c.stats.get("credits", 0))
	var place: String = Towns.of(d.town).get("name", "")
	title.text = str(d.get("t", "A free stall")).to_upper()
	under.text = place if not d.has("n") or d.get("mine", false) else "%s%s" % [d.n, " in " + place if place else ""]
	tabs.visible = d.get("mine", false)
	if not d.has("n"): return _free()
	if not d.mine: return _visit()
	for q in [["goods", "For sale"], ["wants", "Looking for"], ["meals", "Meals"], ["more", "Name and rent" if d.until else "Name"]]: tabs.add_child(Kit.button(q[1], show_page.bind(q[0]), q[0] == page))
	match page:
		"goods": _goods()
		"wants": _wants()
		"meals": _meals()
		"more": _more()
	if d.x.size():
		foot.add_child(Kit.label("Bought for you: %d stack%s" % [d.x.size(), "" if d.x.size() == 1 else "s"], 14, Kit.WARM))
		foot.add_child(Kit.button("Take it all", _ask.bind("collect"), true))
	foot.add_child(Kit.space())
	if d.tax: foot.add_child(Kit.label("The nation of this land keeps %d%% of every sale." % d.tax, 13, Kit.DIM))

# ------------------------------------------------------------------ visitors
func _visit() -> void:
	var cr: int = c.stats.get("credits", 0)
	left.add_child(Kit.head("For sale", 14, Kit.ACCENT))
	for i in d.g.size():
		var g: Array = d.g[i]
		left.add_child(_row(g[0], "%d here" % g[0][1], [["Buy  " + Kit.money(g[1]), func(): _ask("buy", [i, g[0][0], _times(), g[1]]), cr >= g[1]]]))
	if d.g.is_empty(): left.add_child(Kit.label("Everything is sold.", 15, Kit.DIM))
	right.add_child(Kit.head("Wants to buy", 14, Kit.ACCENT))
	for i in d.w.size():
		var w: Array = d.w[i]
		var n := Game.count_of(c.inv, w[0])
		right.add_child(_row([w[0], w[1], 0], "wants %d, you have %d" % [w[1], n], [["Sell  " + Kit.money(w[2]), func(): _ask("sell", [i, w[0], _times(), w[2]]), n > 0]]))
	if d.w.is_empty(): right.add_child(Kit.label("%s isn't looking for anything." % d.n, 15, Kit.DIM))
	foot.add_child(Kit.keys("Hold [key:Shift] for 10 at a time.", 13, Kit.DIM))

func _times() -> int: return 10 if Controls.down(KEY_SHIFT) > 0 else 1

func _free() -> void:
	left.add_child(Kit.head("For rent", 14, Kit.ACCENT))
	left.add_child(Kit.label("Put your own goods here for your own price. The stall sells them while you are away, and the money comes to you wherever you are. One stall for each person in a town.", 16, Kit.TEXT, true))
	left.add_child(Kit.label("When the rent runs out, what is left comes back to you.", 14, Kit.DIM, true))
	for n in [1, 3, Stall.DAYS]:
		var b := Kit.sized(Kit.button("%d day%s   %s" % [n, "" if n == 1 else "s", Kit.money(n * Stall.RENT)], _ask.bind("rent", [n]), n == 3), 220, 40) as Button
		b.disabled = c.stats.get("credits", 0) < n * Stall.RENT and not c.creative()
		right.add_child(b)

# ------------------------------------------------------------------ the owner
func _goods() -> void:
	left.add_child(Kit.head("On your stall  %d / %d" % [d.g.size(), Stall.GOODS], 14, Kit.ACCENT))
	for i in d.g.size():
		var g: Array = d.g[i]
		left.add_child(_row(g[0], "%d left" % g[0][1], [["-", func(): _ask("price", [i, maxi(1, g[1] - _step(g[1]))]), g[1] > 1], [Kit.money(g[1]), Callable(), true], ["+", func(): _ask("price", [i, g[1] + _step(g[1])]), true], ["Take", _ask.bind("take", [i]), true]]))
	if d.g.is_empty(): left.add_child(Kit.label("Nothing yet. Choose something from your bag.", 15, Kit.DIM, true))
	right.add_child(Kit.head("Your bag", 14, Kit.ACCENT))
	var flow := _flow()
	for i in Game.INV:
		if c.inv[i] == null or not Stall.sellable(c.inv[i]): continue
		flow.add_child(_square(c.inv[i][0], c.inv[i][1], i == pick, func():
			pick = i
			price = maxi(1, roundi(Trade.worth(c.inv[i][0])))
			for g in d.g: if g[0][0] == c.inv[i][0]: price = g[1]
			fill()))
	right.add_child(flow)
	if pick < 0 or c.inv[pick] == null: return
	var it: Array = c.inv[pick]
	right.add_child(_row(it, "%d of them, price of one:" % it[1], _steps()))
	right.add_child(Kit.row([Kit.space(), Kit.sized(Kit.button("PUT ON THE STALL", func():
		_ask("put", [pick, price])
		pick = -1, true), 200, 40)]))

func _wants() -> void:
	left.add_child(Kit.head("Looking for  %d / %d" % [d.w.size(), Stall.WANTS], 14, Kit.ACCENT))
	for i in d.w.size():
		var w: Array = d.w[i]
		left.add_child(_row([w[0], w[1], 0], "%d more at %s each" % [w[1], Kit.money(w[2])], [["Stop", _ask.bind("unwant", [i]), true]]))
	if d.w.is_empty(): left.add_child(Kit.label("Say what you need and what you pay. The money is put aside now, and you get back what isn't used.", 15, Kit.DIM, true))
	right.add_child(Kit.head("What do you need?", 14, Kit.ACCENT))
	if want == "":
		find_ = Kit.field("Search", find_.text if find_ and is_instance_valid(find_) else "", WIDE - 20)
		right.add_child(find_)
		var flow := _flow()
		right.add_child(flow)
		_found(flow, find_.text)
		find_.text_changed.connect(func(t): _found(flow, t))
		return
	right.add_child(_row([want, 1, 0], "price of one:", _steps()))
	right.add_child(_row([want, count, 0], "how many:", [["-", func(): count = maxi(1, count - _step(count)); fill(), count > 1], [str(count), Callable(), true], ["+", func(): count = mini(999, count + _step(count)); fill(), true]]))
	var b := Kit.sized(Kit.button("PUT ASIDE  " + Kit.money(count * price), func():
		_ask("want", [want, count, price])
		want = ""
		fill(), true), 230, 40) as Button
	b.disabled = c.stats.get("credits", 0) < count * price
	right.add_child(Kit.row([Kit.button("Something else", func(): want = ""; fill()), Kit.space(), b]))

func _found(flow: Control, t: String) -> void:
	Kit.clear(flow)
	var n := 0
	t = t.strip_edges().to_lower()
	for id in Data.items:
		if not Stall.sellable([id, 1, 0]) or Trade.worth(id) <= 0.0 or (t != "" and t not in Data.item_name(id).to_lower()) or d.w.any(func(w): return w[0] == id): continue
		n += 1
		if n > 50: return
		flow.add_child(_square(id, 1, false, func():
			want = id
			price = maxi(1, roundi(Trade.worth(id)))
			fill()))

## Dishes on the tables around, sold by the serving: a small restaurant.
func _meals() -> void:
	var laid := {}
	var w: GlobeWorld = c.view.here()
	var r := int(Stall.TABLES)
	for x in range(-r, r + 1): for z in range(-r, r + 1): for y in range(-4, 5):
		if x * x + z * z > r * r: continue
		var b := Meals.dish(w.get_block(d.at[0] + x, d.at[1] + y, d.at[2] + z))
		if b.size(): laid[b.of] = laid.get(b.of, 0) + int(b.left)
	var stock := {}
	for g in d.g: if Data.item(g[0][0]).has("serving"): stock[g[0][0]] = stock.get(g[0][0], 0) + g[0][1]
	var all := {}
	for q in [d.m, laid, stock]: all.merge(q)
	left.add_child(Kit.head("Sold by the serving", 14, Kit.ACCENT))
	for id in all:
		var cost := int(d.m.get(id, 0))
		var note := "%d servings on tables, %d more in stock" % [laid.get(id, 0), stock.get(id, 0)]
		if cost: left.add_child(_row([id, 1, 0], note, [["-", _ask.bind("menu", [id, maxi(1, cost - _step(cost))]), cost > 1], [Kit.money(cost), Callable(), true], ["+", _ask.bind("menu", [id, cost + _step(cost)]), true], ["Stop", _ask.bind("menu", [id, 0]), true]]))
		else: left.add_child(_row([id, 1, 0], note, [["Sell", _ask.bind("menu", [id, maxi(1, ceili(Trade.worth(id) / float(Data.item(id).durability)))]), true]]))
	if all.is_empty(): left.add_child(Kit.label("Cook a dish at a stove and put it on a table close to this stall.", 15, Kit.DIM, true))
	right.add_child(Kit.head("Your own restaurant", 14, Kit.ACCENT))
	right.add_child(Kit.label("Guests sit down, pay for each serving and eat, also while you are away. Tables up to %d blocks from this stall belong to it." % r, 16, Kit.TEXT, true))
	right.add_child(Kit.label("Put more of the same dish on the stall, under For sale. When a dish on a table is empty, the next one is served from there.", 14, Kit.DIM, true))

func _more() -> void:
	left.add_child(Kit.head("Name of your stall", 14, Kit.ACCENT))
	var e := Kit.field("%s's stall" % d.n, d.t, WIDE - 130)
	e.max_length = Stall.TITLE
	e.text_submitted.connect(func(t): _ask("title", [t]))
	left.add_child(Kit.row([e, Kit.button("Paint it", func(): _ask("title", [e.text]))]))
	if not d.until: return
	right.add_child(Kit.head("Rent", 14, Kit.ACCENT))
	var hours: float = maxf(0.0, (d.until - Time.get_unix_time_from_system()) / 3600.0)
	right.add_child(Kit.label("Paid for %s more." % ("%d days" % roundi(hours / 24.0) if hours > 36 else "%d hours" % ceili(hours)), 16, Kit.TEXT))
	right.add_child(Kit.row([Kit.button("One more day   " + Kit.money(Stall.RENT), _ask.bind("rent", [1]), true), Kit.button("Give it up", _ask.bind("leave"))], 10))
	right.add_child(Kit.label("If you give it up, your goods and the money you put aside come back to you. The rent does not.", 14, Kit.DIM, true))

# ------------------------------------------------------------------ pieces of the screen
func _step(n: int) -> int: return (10 if Controls.down(KEY_SHIFT) > 0 else 1) * (1 if n < 50 else 5 if n < 300 else 25 if n < 2000 else 250)
func _steps() -> Array: return [["-", func(): price = maxi(1, price - _step(price)); fill(), price > 1], [Kit.money(price), Callable(), true], ["+", func(): price = mini(Stall.TOP, price + _step(price)); fill(), true]]

func _flow() -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 6)
	f.add_theme_constant_override("v_separation", 6)
	f.custom_minimum_size.x = WIDE - 16
	return f

func _square(id: String, n: int, on: bool, f: Callable) -> Control:
	var b := Kit.sized(Kit.button("", f, on), 46, 46) as Button
	b.icon = Tex.icon(id)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.set_meta("item", id)
	if n > 1:
		var l := Kit.outlined(Kit.label(str(n), 13))
		l.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT, PRESET_MODE_MINSIZE, 3)
		l.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(l)
	return b

## it: [id, count, wear]. does: [[text, what happens, possible]], without a Callable it is only text.
func _row(it: Array, note: String, does: Array) -> Control:
	var full := int(Data.item(it[0]).get("durability", 0))
	if full and it[2] > 0 and it[2] < full: note += ", %d of %d uses left" % [it[2], full]
	var t := Kit.col([Kit.label(Data.item_name(it[0]), 15), Kit.label(note, 12, Kit.DIM)], 0)
	t.size_flags_vertical = SIZE_SHRINK_CENTER
	var r := Kit.row([Kit.icon(Tex.icon(it[0]), 34), t, Kit.space()], 8)
	for q in does:
		if not q[1].is_valid(): r.add_child(Kit.label(q[0], 15, Kit.WARM)); continue
		var b := Kit.sized(Kit.button(q[0], q[1]), 34 if q[0].length() < 2 else 70 if q[0].length() < 5 else 110) as Button
		b.disabled = not q[2]
		r.add_child(b)
	r.set_meta("item", it[0])
	return r

func _process(dt: float) -> void:
	card_.step()
	_look -= dt
	if _look > 0.0: return
	_look = 0.15
	if c.inv != _had or money.text != Kit.money(c.stats.get("credits", 0)): if get_viewport().gui_get_focus_owner() is not LineEdit: fill()
