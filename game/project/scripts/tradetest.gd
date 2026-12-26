extends "res://scripts/hometest.gd"
## Shops with two players: tools/test_trade.sh. Ann deals with the smith, Ben with a person of the station. Part two comes
## after the server died without warning.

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

func two_ann() -> void:
	await go(0, 0, 3)
	var d := await shop("smith")
	ok("after a crash the smith knows what was brought", d != null and d.plenty.get("iron_ingot", 0.0) > 0.1 and d.paid > 0, str(d.to_dict()) if d else "")
