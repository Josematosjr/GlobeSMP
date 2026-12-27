extends "res://scripts/hometest.gd"
## Shops with two players: tools/test_trade.sh. Ann deals with the smith, Ben with a person of the station. Part two comes
## after the server died without warning.

var cards := {} ## name -> the card others see
func _ready() -> void:
	Net.message.connect(func(k, d):
		if k == "who":
			if cards.get(d.name, {}).get("face", 0) != d.face: Net.act("skins", [[d.peer]])
			cards.get_or_add(d.name, {}).merge(d, true)
		elif k == "skin": for q in cards.values(): if q.get("peer") == d.peer: q.skin = d.png)
	await super()

func start_skin() -> PackedByteArray:
	var im := SkinArt.paint(Look.of(3)) # Cid painted a scar on the cheek and the hair by hand
	var f := SkinArt.side("head", "front").position * 2
	if who == "Cid": for q in [Vector2(3, 9), Vector2(4, 9), Vector2(3, 10)]: im.set_pixel(int(f.x + q.x), int(f.y + q.y), Color.RED)
	return im.save_png_to_buffer()

func shop(id: String, town := "") -> Trade.Stand:
	got.erase("shop")
	cmd("shop %s %s" % [id, town])
	await wait(func(): return got.has("shop"), 4)
	return Trade.Stand.from(got.shop) if got.has("shop") else null
func deal(side: String, item: String, n: int) -> bool: ## true: the shop answered
	got.erase("shop_news")
	Net.act("trade_deal", [side, item, n])
	return await wait(func(): return got.has("shop_news"), 3)
func has(id: String, n: int) -> bool: return await wait(func(): return count(id) == n, 3)

func one_ann() -> void:
	cmd("fill %d %d %d %d %d %d stone" % [at.x - 6, at.y - 1, at.z - 6, at.x + 6, at.y - 1, at.z + 6])
	await go(0, 0, 3)
	cmd("credits Ann 500")
	await wait(func(): return stats.credits >= 500)
	var d := await shop("smith")
	ok("the smith opens the shop", d != null and d.world == "earth")
	if d == null: return
	var had: int = stats.credits
	var price := d.ask("iron_pickaxe")
	await deal("buy", "iron_pickaxe", 1)
	ok("a pickaxe costs what the shop says", await has("iron_pickaxe", 1) and await wait(func(): return stats.credits == had - price, 2), "%d, %d, %d" % [had, price, stats.credits])
	await take("iron_ingot", 30)
	had = stats.credits
	var pay: Array = d.offer("iron_ingot", 20)
	await deal("sell", "iron_ingot", 20)
	ok("20 ingots bring what the shop says", await has("iron_ingot", 10) and await wait(func(): return stats.credits == had + pay[0], 2), "%s %d" % [pay, stats.credits - had])
	var after := Trade.Stand.from(got.shop_news)
	ok("then the next ones bring less", after.bid("iron_ingot") < d.bid("iron_ingot") * 0.95 and after.paid == pay[0], "%.2f %.2f" % [d.bid("iron_ingot"), after.bid("iron_ingot")])
	had = stats.credits
	await deal("sell", "bread", 5)
	await deal("sell", "apple", 1)
	await deal("buy", "diamond", 1)
	await deal("buy", "no_such_thing", 1)
	Net.act("trade_deal", ["sell", "iron_ingot", -5])
	Net.act("trade_deal", [3, {}, "x"])
	Net.act("trade_serve", ["hair", []])
	Net.act("trade_serve", ["repair", ["a"]])
	Net.act("trade_serve", ["repair", [9999]])
	await deal("sell", "iron_ingot", 0) # taken as one
	ok("nothing else is dealt in", count("diamond") == 0 and stats.credits - had < 13 and stats.credits >= had, "%d" % (stats.credits - had))
	# a worn tool
	cmd("fill %d %d %d %d %d %d stone" % [at.x, at.y, at.z, at.x + 2, at.y, at.z])
	await hold("iron_pickaxe")
	for i in 3: await smash(i, 0, 0)
	var full := int(Data.item("iron_pickaxe").durability)
	ok("work wears the pickaxe", inv[slot_of("iron_pickaxe")][2] < full)
	had = stats.credits
	got.erase("shop_done")
	Net.act("trade_serve", ["repair", [slot_of("iron_pickaxe")]])
	ok("the smith makes it new for a little money", await wait(func(): return got.has("shop_done") and inv[slot_of("iron_pickaxe")][2] == full, 3) and stats.credits < had, "%d" % (had - stats.credits))
	await go(0, 0, 30)
	had = stats.credits
	Net.act("trade_deal", ["sell", "iron_ingot", 5])
	await rest(0.5)
	ok("nobody deals from far away", stats.credits == had)
	await rest(2.5) # until it is saved

func one_ben() -> void: # the people of the station
	var people := AlienRound.everybody()
	var a: AlienRound = people.filter(func(q): return q.id == "orrin")[0]
	Net.act("aliens_trade", [a.i, a.where])
	await rest(0.4)
	ok("nobody trades with the baker from another world", not got.has("shop"))
	var s: int = P.seq
	cmd("tp meridian")
	await wait(func(): return P.seq != s)
	s = P.seq
	cmd("tp %f %f %f" % [a.acts[0][4], a.acts[0][5], a.acts[0][6] + 2.0])
	await wait(func(): return P.seq != s)
	await rest(0.3)
	Net.act("aliens_trade", [a.i, a.where])
	ok("Orrin shows his bakery", await wait(func(): return got.has("shop"), 4) and got.shop.id == "baker" and got.shop.name == a.card.name, str(got.get("shop")))
	if not got.has("shop"): return
	await take("wheat", 40)
	var had: int = stats.credits
	await deal("sell", "wheat", 40)
	ok("he pays for wheat", await has("wheat", 0) and await wait(func(): return stats.credits > had, 2), "%d" % (stats.credits - had))
	got.erase("exchange")
	Net.act("trade", ["sell", "iron_ingot", 1])
	await rest(0.3)
	ok("the Exchange sells nothing one doesn't have", stats.credits > had)
	await take("iron_ingot", 5)
	had = stats.credits
	Net.act("trade", ["sell", "iron_ingot", 5])
	ok("the Exchange still buys what everybody needs", await wait(func(): return stats.credits == had + 5 * int(Data.rules.sell_prices.iron_ingot), 3), "%d" % (stats.credits - had))

	for q in people.filter(func(o): return o.card.get("does", "") == "shop"): # everybody who has a shop
		got.erase("shop")
		q.go(Time.get_unix_time_from_system())
		s = P.seq
		cmd("tp %f %f %f" % [q.pos.x, q.pos.y, q.pos.z])
		await wait(func(): return P.seq != s)
		await rest(0.2)
		Net.act("aliens_trade", [q.i, q.where])
		ok("%s has a shop" % q.card.name, await wait(func(): return got.has("shop"), 3) and got.shop.id == q.card.shop)

func paid(n: int, had: int) -> bool: return await wait(func(): return stats.credits == had - n, 3)
func one_cid() -> void: # what people in towns do for money
	cmd("fill %d %d %d %d %d %d stone" % [at.x + 40, at.y - 1, at.z - 6, at.x + 52, at.y - 1, at.z + 6])
	await go(46, 0, 0)
	cmd("credits Cid 2000")
	await wait(func(): return stats.credits >= 2000)
	var town := "earth_little_harrow"
	cards.Cid = {"skin": start_skin()}
	# the barber
	await shop("barber", town)
	var me := Wear.who(cards.Cid.skin)
	var had: int = stats.credits
	var now := Wear.STYLES.map(func(k): return me[k])
	Net.act("trade_serve", ["hair", [now]])
	Net.act("trade_serve", ["hair", [99, 0, 0, 0, 0]])
	Net.act("trade_serve", ["hair", now])
	await rest(0.6)
	ok("the barber takes nothing for nothing", stats.credits == had)
	now[0] = 15
	now[1] = 9
	Net.act("trade_serve", ["hair", now])
	ok("a cut and a colour cost both", await paid(Wear.style_price("hair") + Wear.style_price("hair_c"), had), "%d" % (had - stats.credits))
	ok("everybody sees the new hair", await wait(func(): return Wear.who(cards.Cid.skin).hair == 15, 4) and Wear.who(cards.Cid.skin).hair_c == 9)
	var im: Image = SkinArt.open(cards.Cid.skin)[0]
	var f := SkinArt.side("head", "front").position * 2
	ok("what was painted by hand stays", im.get_pixel(int(f.x) + 3, int(f.y) + 9) == Color.RED and Wear.who(cards.Cid.skin).outfit == me.outfit)
	# the tailor
	var d := await shop("tailor", town)
	had = stats.credits
	var q: Array = d.wear().filter(func(o): return o[0] == "outfit" and o[1] == 4)[0]
	got.erase("wardrobe")
	Net.act("trade_serve", ["fitting", [["outfit", 18, 13, 0, 9]]])
	Net.act("trade_serve", ["fitting", [["outfit", 4, 5, 6, 7]]])
	ok("the tailor sells what hangs there, nothing else", await paid(q[2], had) and got.wardrobe.own.any(func(o): return o == ["outfit", 4, 5, 6, 7]) and not got.wardrobe.own.any(func(o): return o[1] == 18 and o[0] == "outfit"))
	Net.act("wardrobe_wear", [[["outfit", 4, 5, 6, 7]]])
	ok("it can be put on right there", await wait(func(): return Wear.who(cards.Cid.skin).outfit == 4, 4) and Wear.who(cards.Cid.skin).hair == 15)
	# the tavern
	d = await shop("tavern", town)
	had = stats.credits
	var dish: Array = d.dishes()[1]
	Net.act("trade_serve", ["meal", [1]])
	await rest(0.4)
	ok("nobody eats when full", stats.credits == had)
	Net.act("trade_serve", ["round", []])
	ok("a round costs what it says", await paid(int(Trade.data().services.round.price), had) and await wait(func(): return got.has("shop_cheer"), 2))
	await go(46, 0, 0)
	Net.act("fall", [14.0]) # getting well again makes hungry
	await wait(func(): return stats.food < 19.4, 12)
	d = await shop("tavern", town)
	had = stats.credits
	Net.act("trade_serve", ["meal", [1]])
	ok("a warm meal fills and is paid", await paid(int(dish[2]), had), "%s %s" % [dish, stats.get("food")])
	had = stats.credits
	Net.act("trade_serve", ["room", []])
	Net.act("trade_serve", ["room", []])
	ok("a room is paid once", await paid(int(Trade.data().services.room.price), had) and lives(46, 0), str(home))
	await go(40, 0, 5)
	ok("and that is where one wakes up", await die() and await wait(func(): return far(46, 0) < 1.0, 4), "%.1f" % far(46, 0))
	# somebody in a real town
	var a: AlienRound = AlienRound.everybody(town).filter(func(o): return o.id == town + "/baker")[0]
	a.go(Time.get_unix_time_from_system())
	var s: int = P.seq
	var spot: Array = preload("res://scripts/server/part_aliens.gd").spot(a)
	cmd("tp %f %f %f" % [spot[1], spot[2] + 0.1, spot[3]])
	await wait(func(): return P.seq != s)
	await rest(0.3)
	got.erase("shop")
	Net.act("aliens_trade", [a.i, a.where])
	ok("the baker of Little Harrow has a shop, or sleeps", await wait(func(): return got.has("shop"), 3) and got.shop.id == "baker" and got.shop.place == town or a.doing() != "sell", "%s %s" % [a.doing(), got.get("shop")])
	if not got.has("shop"): return
	got.erase("aliens_known")
	await deal("buy", "bread", 1)
	ok("the baker will remember it", await wait(func(): return got.has("aliens_known") and got.aliens_known.has(a.id), 3) and got.aliens_known[a.id].thing == "bread" and got.aliens_known[a.id].p == 4, str(got.get("aliens_known")))
	Net.act("aliens_talk", [a.i, true, a.where])
	await rest(0.4)
	ok("three points for the round, one for the bread, no more today", got.aliens_known[a.id].p == 4)
	Net.act("aliens_talk", [a.i, false, a.where])
	# danger near the town, once there are creatures that hunt
	var foes := Data.animals.filter(func(k): return Creatures.enemy(k) and k.planet == "earth" and k.habitat == "land" and k.health < 30 and not k.get("fades", false)) # the sun takes the others
	if foes.is_empty(): return
	var guard: Array = AlienRound.everybody(town).filter(func(o): o.go(Time.get_unix_time_from_system()); return o.job == "patrol" and o.doing() != "home")
	ok("somebody is on watch", guard.size() > 0)
	if guard.is_empty(): return
	s = P.seq
	cmd("tp 156007.5 102.1 33426.5") # the open square: upstairs in a house no guard can reach a monster, and shouldn't
	await wait(func(): return P.seq != s)
	got.erase("aliens_alarm")
	got.erase("poof")
	for i in 8: # a creature is taken away again as long as the server is still making the land around it
		cmd("summon %s 1" % foes[0].id)
		if await wait(func(): return got.has("aliens_alarm"), 2.5): break
	ok("the watch sees a monster", got.has("aliens_alarm") and got.aliens_alarm[0] == town, str(got.get("aliens_alarm")))
	ok("and brings it down", await wait(func(): return got.has("poof"), 40) and stats.hp > 0, "%s, health %s" % [got.get("aliens_alarm"), stats.hp])

func two_ann() -> void:
	await go(0, 0, 3)
	var d := await shop("smith")
	ok("after a crash the smith knows what was brought", d != null and d.plenty.get("iron_ingot", 0.0) > 0.1 and d.paid > 0, str(d.to_dict()) if d else "")

# ------------------------------------------------------------------ orders of a town: tools/test_orders.sh
const TOWN := "earth_little_harrow"
func bring(n) -> void:
	got.erase("shop_news")
	got.erase("orders")
	Net.act("trade_serve", ["orders", [n]])
	await wait(func(): return got.has("shop_news") and got.has("orders"), 3)
func there() -> Array: return Trade.Stand.from(got.shop_news).had

func orders_ann() -> void: # brings most of it and goes far away from the shop
	await go(0, 0, 3)
	var d := await shop("tavern", TOWN)
	var o := d.order()
	ok("the tavern of a town orders something", o.size() == 3 and d.had == [0, 0], "%s %s" % [o, d.had])
	if o.is_empty(): return
	await take(o[0], o[1] + 5)
	await shop("tavern", TOWN)
	var had: int = stats.credits
	await bring(0)
	await bring(-4)
	await bring(1.5)
	await bring("x")
	Net.act("trade_serve", ["orders", [{}]])
	ok("nothing is brought by nothing", there() == [0, 0] and stats.credits == had, str(there()))
	await bring(o[1] - 2)
	ok("bringing a part of it pays at once", there() == [o[1] - 2, o[1] - 2] and await wait(func(): return stats.credits == had + (o[1] - 2) * o[2], 3) and count(o[0]) == 7, "%s, %d credits, %d left" % [there(), stats.credits - had, count(o[0])])
	ok("the board shows every shop of the town", got.orders.shops.any(func(q): return q == ["tavern", o[1] - 2]) and got.orders.shops.size() == Towns.of(TOWN).shops.size(), str(got.orders))
	had = stats.credits
	await go(40, 0, 0)
	Net.act("trade_serve", ["orders", [1]])
	await rest(0.4)
	ok("nobody brings anything from far away", stats.credits == had)
	var more := maxi(1, int((o[1] - 2) * o[2] * float(Trade.data().orders.bonus)))
	ok("when Ben fills it, Ann gets her share of the thanks wherever she is", await wait(func(): return stats.credits == had + more, 60), "%d of %d" % [stats.credits - had, more])
	await rest(2.5)

func orders_ben() -> void:
	await go(1, 0, 3)
	var d := await shop("tavern", TOWN)
	var o := d.order()
	await take(o[0], 9)
	for i in 60:
		d = await shop("tavern", TOWN)
		if d.had[0] == o[1] - 2: break
		await rest(0.5)
	ok("Ben sees what Ann brought", d.had == [o[1] - 2, 0], str(d.had))
	await rest(3) # Ann goes away meanwhile
	var had: int = stats.credits
	await bring(9)
	var mine := 2 * int(o[2])
	ok("only what is missing is taken", there() == [o[1], 2] and count(o[0]) == 7 and await wait(func(): return stats.credits == had + mine + maxi(1, int(mine * float(Trade.data().orders.bonus))), 3), "%s, %d credits, %d left" % [there(), stats.credits - had, count(o[0])])
	had = stats.credits
	await bring(5)
	ok("a full order takes nothing", count(o[0]) == 7 and stats.credits == had)
	d = await shop("smith")
	Net.act("trade_serve", ["orders", [1]])
	await rest(0.4)
	ok("outside of towns nobody orders", d.order().is_empty() and stats.credits == had)

func again_ann() -> void:
	await go(0, 0, 3)
	var d := await shop("tavern", TOWN)
	ok("after a crash the order is still full", d.had == [d.order()[1], d.order()[1] - 2], str(d.had))
	# one player can't live from orders alone
	var sum: int = int(d.order()[2]) * (d.order()[1] - 2)
	var had: int = stats.credits
	for q in Towns.of(TOWN).shops:
		d = await shop(q, TOWN)
		var o := d.order()
		if q == "tavern" or o.is_empty(): continue
		await take(o[0], o[1])
		await shop(q, TOWN)
		await bring(o[1])
		if there()[0] == o[1]: had += maxi(1, int(o[1] * o[2] * float(Trade.data().orders.bonus)))
	await rest(0.4)
	var most := int(Trade.data().orders.day)
	ok("orders bring at most so much a day", stats.credits - had + sum <= most and stats.credits - had + sum > most * 0.7, "%d of %d" % [stats.credits - had + sum, most])

# ------------------------------------------------------------------ contracts for miners, at somebody who really works there
var open_ := {} ## id -> what the server says about a quest
func _hear(k: String, d) -> void:
	if k == "quests": open_ = d.open.duplicate()
	if k == "quest":
		if d[1] == null: open_.erase(d[0])
		else: open_[d[0]] = d[1]
func keeper() -> AlienRound: ## whoever sells something right now in a shop with contracts, on Earth
	for t in Towns.all():
		if Towns.of(t).get("world", "earth") != "earth": continue
		for q in AlienRound.everybody(t):
			q.go(Time.get_unix_time_from_system())
			if Trade.data().contracts.from.has(q.job) and q.id == "%s/%s" % [t, q.job] and q.doing() == "sell" and Trade.Stand.from({"id": q.job, "place": t, "world": "earth", "day": int(Time.get_unix_time_from_system() / 86400.0)}).contracts().any(func(o): return o.level == 0): return q
	return null
func visit(a: AlienRound) -> Trade.Stand:
	var spot: Array = preload("res://scripts/server/part_aliens.gd").spot(a)
	var n: int = P.seq
	cmd("tp %f %f %f" % [spot[1], spot[2] + 0.1, spot[3]])
	await wait(func(): return P.seq != n)
	await rest(0.4)
	got.erase("shop")
	Net.act("aliens_trade", [a.i, a.where])
	await wait(func(): return got.has("shop"), 4)
	return Trade.Stand.from(got.shop) if got.has("shop") else null
func sign_(i) -> void:
	got.erase("contracts")
	Net.act("trade_serve", ["contracts", [i]])
	await wait(func(): return got.has("contracts"), 3)

func deals_ann() -> void:
	Net.message.connect(_hear)
	await go(0, 0, 3)
	var a := keeper()
	ok("somebody with contracts is at work", a != null)
	if a == null: return
	var d := await visit(a)
	ok("and has a shop", d != null and "contracts" in d.does(), str(d.to_dict()) if d else "")
	if d == null: return
	var list := d.contracts()
	print("      ", a.id, " ", list.map(func(q): return [q.title, q.n, q.what, q.pay, q.level]))
	for i in [-1, 99, "x", 1.5, {}]: Net.act("trade_serve", ["contracts", [i]])
	var hard := list.filter(func(q): return q.level > 0)
	if hard.size(): await sign_(list.find(hard[0]))
	await rest(0.3)
	ok("a beginner gets nothing for better miners", open_.is_empty() and got.contracts.level == 0 and got.contracts.signed.is_empty(), str(open_))
	var i0: int = list.map(func(o): return int(o.level)).find(0)
	var q: Dictionary = list[i0]
	await sign_(i0)
	ok("signed, it stands in the journal", await wait(func(): return open_.has(q.id), 3) and got.contracts.signed == [q.id], str(open_))
	await take(q.what, q.n + 3)
	d = await visit(a)
	var had: int = stats.credits
	Net.act("trade_deal", ["sell", "no_such_thing", 1])
	cmd("tp %f %f %f" % [P.pos[0] + 200, 160, P.pos[2]])
	await rest(0.8)
	Net.act("quests_give", [q.id])
	await rest(0.5)
	ok("nothing is handed in from far away", count(q.what) == q.n + 3 and stats.credits == had, str(count(q.what)))
	d = await visit(a)
	Net.act("quests_give", [q.id])
	ok("all there: paid as agreed", await has(q.what, 3) and await wait(func(): return stats.credits == had + q.pay, 3) and not open_.has(q.id), "%d of %d" % [stats.credits - had, q.pay])
	await sign_(i0)
	await rest(0.3)
	ok("the same one is not signed twice a day", open_.is_empty(), str(open_))
	await rest(2.5)

func later_ann() -> void:
	Net.message.connect(_hear)
	await go(0, 0, 3)
	var a := keeper()
	if a == null: return ok("somebody with contracts is at work", false)
	var d := await visit(a)
	await sign_([])
	ok("after a crash the paid one is still off the list", got.contracts.signed.size() == 1 and got.contracts.signed[0].begins_with("contract:"), str(got.contracts))

