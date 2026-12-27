class_name ShopView
extends Control
## The counter of a shop: what it has on the left, what it would take from the player on the right, its services below.
## All shops look like this. Prices come from Trade.Stand, the server has the last word.

const WIDE := 432.0
const HIGH := 372.0
const HERE := ["", "repair", "meal", "round", "room", "orders", "contracts"] ## pages of this screen, other services open their own
var c
var stand: Trade.Stand
var page := "" ## "" the goods, or a service of HERE
var sell := Kit.col([], 5)
var buy := Kit.col([], 5)
var money := Kit.label("", 18, Kit.WARM)
var purse := Kit.label("", 13, Kit.DIM)
var tabs := Kit.row([], 6)
var body := Control.new()
var card_ := ItemCard.new()
var _had: Array = []
var _look := 0.0

func open(client, d: Trade.Stand) -> void:
	c = client
	stand = d
	theme = Kit.theme()
	set_anchors_preset(PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.015, 0.03, 0.4)
	dim.set_anchors_preset(PRESET_FULL_RECT)
	add_child(dim)
	var town: String = Towns.of(d.place).get("name", "")
	var shop: String = d.card().name
	var line := " of ".join([d.name if d.name != shop else "", town].filter(func(t): return t != ""))
	var head := Kit.row([Kit.head(shop, 21, Kit.WARM), Kit.label(line, 15, Kit.DIM), Kit.space(), money, Kit.keys("[key:Esc] Close", 14, Kit.DIM)], 14)
	var p := Kit.panel(20)
	p.add_child(Kit.col([head, tabs, body], 12))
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
	_tabs()
	show_page("")

func news(d: Trade.Stand) -> void:
	stand = d
	fill()

func _tabs() -> void:
	Kit.clear(tabs)
	var does := stand.does().filter(func(w): return Trade.data().services.has(w))
	tabs.visible = not does.is_empty()
	var list := [["", "Buy and sell", ""]] if stand.goods().size() + stand.card().get("buys", []).size() else []
	for w in does: list.append([w, Trade.data().services[w].name, Trade.data().services[w].get("text", "")])
	tabs.set_meta("turn", func(by: int): choose(list[posmod(list.map(func(q): return q[0]).find(page) + by, list.size())][0]))
	for q in list:
		var b := Kit.button(q[1], func(): choose(q[0]), q[0] == page)
		b.tooltip_text = q[2]
		tabs.add_child(b)

func choose(what: String) -> void:
	c.sfx.play("pop", -10)
	if what not in HERE:
		for q in c.parts: if q.service(stand, what): return
		return
	show_page(what)

func show_page(what: String) -> void:
	page = what
	_tabs()
	for n in body.get_children(): body.remove_child(n); n.queue_free()
	sell = Kit.col([], 5)
	buy = Kit.col([], 5)
	var inner: Control
	if page in ["orders", "contracts"]: Net.act("trade_serve", [page, []])
	if page in ["meal", "round", "room", "orders", "contracts"]: inner = _tall(sell, WIDE * 2 + 18)
	elif page == "repair":
		inner = Kit.col([Kit.label("Worn tools you carry. They come back as good as new.", 14, Kit.DIM), _tall(sell, WIDE * 2 + 18)], 10)
	else:
		purse = Kit.label("", 13, Kit.DIM)
		inner = Kit.col([Kit.row([Kit.col([Kit.head("For sale", 14, Kit.ACCENT), _tall(sell, WIDE)]), Kit.col([Kit.head("Wants to buy", 14, Kit.ACCENT), _tall(buy, WIDE)])], 18),
			Kit.row([Kit.keys("Hold [key:Shift] for 10 at a time.", 13, Kit.DIM), Kit.space(), purse])], 10)
	body.add_child(inner)
	inner.resized.connect(func(): body.custom_minimum_size = inner.get_combined_minimum_size())
	body.custom_minimum_size = inner.get_combined_minimum_size()
	fill()

## As high as its list, up to HIGH.
func _tall(list: Control, w: float) -> ScrollContainer:
	var s := Kit.scroll(list, w, 200)
	list.minimum_size_changed.connect(func(): s.custom_minimum_size.y = clampf(maxf(sell.get_combined_minimum_size().y, buy.get_combined_minimum_size().y), 200, HIGH))
	return s

func fill() -> void:
	if stand == null: return
	var cr: int = c.stats.get("credits", 0)
	money.text = Kit.money(cr)
	_had = c.inv.duplicate(true)
	Kit.clear(sell)
	Kit.clear(buy)
	match page:
		"repair": return _worn(cr)
		"meal": return _menu_card(cr)
		"round", "room": return _offer(cr)
		"orders": return _orders()
		"contracts": return _contracts()
	for q in stand.goods():
		var price := stand.ask(q[0])
		var most := stand.limit(q[0])
		var note := "sold out until tomorrow" if most == 0 else "%d left for you today" % most if most > 0 else "only today" if q[3] else ""
		sell.add_child(_row(q[0], note, "Buy  " + Kit.money(price), (cr >= price or c.creative()) and most != 0, func(): _deal("buy", q[0]), _trend(q[0], true), Kit.WARM if q[3] else Kit.DIM))
	var mine := []
	var others := []
	var wish := stand.wish()
	for id in Data.items:
		if not stand.wants(id) or Trade.worth(id) <= 0.0: continue
		var n := Game.count_of(c.inv, id)
		if n > 0: mine.append([id, n])
		elif id == wish: others.push_front(id)
		else: others.append(id)
	mine.sort_custom(func(a, b): return stand.bid(a[0]) > stand.bid(b[0]))
	for q in mine:
		var one := stand.offer(q[0], 1)
		var many := stand.offer(q[0], mini(q[1], 10))
		var text := "Sell  " + Kit.money(one[0]) if one[0] > 0 else "%d for %s" % [many[1], Kit.money(many[0])]
		buy.add_child(_row(q[0], "you have %d" % q[1], text, many[0] > 0, func(): _deal("sell", q[0], 1 if one[0] > 0 else 10), _trend(q[0], false), Kit.WARM if q[0] == wish else Kit.DIM))
	if mine.is_empty(): buy.add_child(Kit.label("You carry nothing they take. They would pay for:", 14, Kit.DIM, true))
	elif others.size(): buy.add_child(Kit.label("They would also pay for:", 14, Kit.DIM))
	if wish in others: buy.add_child(_small(wish, "short of it today, pays more", Kit.WARM))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	for id in others.slice(0, 40):
		if id == wish: continue
		var i := Kit.icon(Tex.icon(id), 32)
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", Kit.box(Color(0.02, 0.035, 0.09, 0.75), 4, 5, Color(Kit.LINE, 0.6)))
		box.add_child(i)
		box.set_meta("item", id)
		flow.add_child(box)
	if flow.get_child_count(): buy.add_child(flow)
	purse.text = "Can still pay you %s today" % Kit.money(stand.left()) if stand.card().get("buys", []).size() else ""

## Is this cheaper or dearer than usual?
func _trend(id: String, selling: bool) -> Array:
	var k := float(stand.plenty.get(id, 0.0))
	var far := Trade.local(stand.world, stand.place, id) * (1.0 - Trade.rate("swing") * k) - 1.0
	if absf(far) < 0.07: return []
	var good := far < 0.0 if selling else far > 0.0
	return ["\u25b2" if far > 0.0 else "\u25bc", Kit.GOOD if good else Kit.BAD, ("Dearer" if far > 0.0 else "Cheaper") + " here than usual"]

func _row(id: String, note: String, text: String, ok: bool, f: Callable, trend: Array, note_c := Kit.DIM) -> Control:
	var b := Kit.sized(Kit.button(text, f), 118) as Button
	b.disabled = not ok
	var t := Kit.col([Kit.label(Data.item_name(id), 15)], 0)
	if note: t.add_child(Kit.label(note, 12, note_c))
	t.size_flags_vertical = SIZE_SHRINK_CENTER
	var r := Kit.row([Kit.icon(Tex.icon(id), 34), t, Kit.space()], 10)
	if trend.size():
		var a := Kit.label(trend[0], 12, trend[1])
		a.tooltip_text = trend[2]
		a.mouse_filter = MOUSE_FILTER_PASS
		r.add_child(a)
	r.add_child(b)
	r.set_meta("item", id)
	return r

func _small(id: String, note: String, col: Color) -> Control:
	var r := Kit.row([Kit.icon(Tex.icon(id), 34), Kit.col([Kit.label(Data.item_name(id), 15), Kit.label(note, 12, col)], 0), Kit.space(), Kit.label(Kit.money(maxi(1, roundi(stand.bid(id)))), 15, col)], 10)
	r.set_meta("item", id)
	return r

func _worn(cr: int) -> void:
	var any := false
	for i in c.inv.size():
		var cost := Trade.repair_cost(c.inv[i])
		if cost <= 0: continue
		any = true
		var full := int(Data.item(c.inv[i][0]).durability)
		sell.add_child(_row(c.inv[i][0], "%d of %d uses left" % [c.inv[i][2], full], "Repair  " + Kit.money(cost), cr >= cost or c.creative(), func(): Net.act("trade_serve", ["repair", [i]]), []))
	if not any: sell.add_child(Kit.label("Nothing you carry needs repairing.", 15, Kit.TEXT))

## What the kitchen has today, eaten at the counter.
func _menu_card(cr: int) -> void:
	var full: bool = c.stats.get("food", 20) >= 19.5
	sell.add_child(Kit.label("You are full. Come back when you are hungry." if full else "Made here and eaten here. A warm meal keeps you going: you get hungry more slowly for %d minutes." % int(Trade.data().services.meal.minutes), 14, Kit.DIM, true))
	for i in stand.dishes().size():
		var q: Array = stand.dishes()[i]
		var r := _row(q[1], "%d food" % int(q[3]), "Order  " + Kit.money(int(q[2])), not full and (cr >= int(q[2]) or c.creative()), func(): Net.act("trade_serve", ["meal", [i]]), [])
		r.get_child(1).get_child(0).text = q[0]
		r.remove_meta("item")
		sell.add_child(r)

## What the shop ordered, what the other shops of the town did, and what stalls of players here look for.
var board := {} ## from the server: {"shops": [[shop, how much is there]], "stalls": [[title, item, price]]}
func _orders() -> void:
	var o := stand.order()
	if o.is_empty(): return
	var n := Game.count_of(c.inv, o[0])
	var left := maxi(0, o[1] - stand.had[0])
	var r := _row(o[0], "%d of %d are here%s" % [mini(stand.had[0], o[1]), o[1], ", %d from you" % stand.had[1] if stand.had[1] else ""], "Full" if left == 0 else "Bring %d" % mini(n, left) if n else "You have none", left > 0 and n > 0, func(): Net.act("trade_serve", ["orders", [mini(n, left)]]), [])
	r.get_child(1).get_child(0).text = "%d x %s, %s each" % [o[1], Data.item_name(o[0]), Kit.money(o[2])]
	sell.add_child(r)
	var full := ProgressBar.new()
	full.show_percentage = false
	full.custom_minimum_size.y = 6
	full.modulate = Kit.WARM
	full.max_value = o[1]
	full.value = stand.had[0]
	sell.add_child(full)
	sell.add_child(Kit.label("Full for today. Everybody who helped got %d%% on top." % roundi(Trade.data().orders.bonus * 100.0) if left == 0 else "Bring as much or as little as you like. When it is full, everybody who helped gets %d%% on top, wherever they are." % roundi(Trade.data().orders.bonus * 100.0), 13, Kit.DIM, true))
	var others := []
	for q in board.get("shops", []):
		if q[0] == stand.id: continue
		var d := Trade.Stand.from({"id": q[0], "place": stand.place, "world": stand.world, "day": stand.day})
		var w := d.order()
		if w.size(): others.append(_need(w[0], "%s, %d of %d there" % [d.card().name, mini(q[1], w[1]), w[1]], w[2]))
	if others.size(): sell.add_child(Kit.head("Elsewhere in town", 14, Kit.ACCENT))
	for q in others: sell.add_child(q)
	if board.get("stalls", []).size(): sell.add_child(Kit.head("Stalls of players here buy", 14, Kit.ACCENT))
	for q in board.get("stalls", []): if Data.items.has(q[1]): sell.add_child(_need(q[1], str(q[0]), int(q[2])))

## Contracts for miners. Signed ones are quests, so what was brought already stands there.
var deals := {} ## from the server: {"signed": [ids of today], "level": of the miner}
var _seen := []
func _state() -> Array: return stand.contracts().map(func(q): return c.part("quests").open.get(q.id, {}).get("n", []).duplicate())
func _contracts() -> void:
	_seen = _state()
	var open: Dictionary = c.part("quests").open
	var level := int(deals.get("level", 0))
	var list := stand.contracts()
	for i in list.size():
		var q: Dictionary = list[i]
		var n := Game.count_of(c.inv, q.what)
		var brought: int = open[q.id].n[0] if open.has(q.id) else 0
		var signed: bool = q.id in deals.get("signed", [])
		var note := "%d of %d are here, you have %d" % [brought, q.n, n] if open.has(q.id) else "Off the list. There are new ones tomorrow." if signed else "For a miner of level %d" % q.level if level < q.level else "You have %d" % n
		var r: Control
		if open.has(q.id): r = _row(q.what, note, "Bring %d" % mini(n, q.n - brought) if n else "You have none", n > 0, func(): Net.act("quests_give", [q.id]), [], Kit.WARM)
		else: r = _row(q.what, note, "Sign", level >= q.level and not signed, func(): Net.act("trade_serve", ["contracts", [i]]), [])
		r.get_child(1).get_child(0).text = "%s: %d x %s for %s" % [Trade.data().contracts.names[q.grade], q.n, Data.item_name(q.what), Kit.money(q.pay)]
		sell.add_child(r)
	sell.add_child(Kit.label("Sign up to %d at a time and take as long as you need. Bring it all at once or in parts, here or to whoever keeps this shop. You are paid when it is all there." % int(Trade.data().contracts.open), 13, Kit.DIM, true))
	sell.add_child(Kit.label("You are a miner of level %d. Digging ore and opening geodes makes you a better one." % level, 13, Kit.DIM, true))

func _need(id: String, note: String, price: int) -> Control:
	var r := Kit.row([Kit.icon(Tex.icon(id), 28), Kit.col([Kit.label(Data.item_name(id), 15), Kit.label(note, 12, Kit.DIM)], 0), Kit.space(), Kit.label("%s each" % Kit.money(price), 15, Kit.WARM), Control.new()], 10)
	r.set_meta("item", id)
	return r

func _offer(cr: int) -> void:
	var d: Dictionary = Trade.data().services[page]
	var cost := int(d.price)
	var here: bool = page == "room" and stand.lodger
	var b := Kit.sized(Kit.button("YOUR ROOM" if here else "PAY  " + Kit.money(cost), func(): Net.act("trade_serve", [page, []]), true), 170, 42) as Button
	b.disabled = here or (cr < cost and not c.creative())
	sell.add_child(Kit.label(d.long, 16, Kit.TEXT, true))
	sell.add_child(Kit.row([Kit.space(), b]))

func _deal(side: String, id: String, n := 1) -> void:
	Net.act("trade_deal", [side, id, 10 if Controls.down(KEY_SHIFT) > 0 else n])
	c.sfx.play("pop", -8)

func _process(dt: float) -> void:
	card_.step()
	_look -= dt
	if _look > 0.0: return
	_look = 0.15
	if c.inv != _had or money.text != Kit.money(c.stats.get("credits", 0)) or (page == "contracts" and _state() != _seen): fill()
