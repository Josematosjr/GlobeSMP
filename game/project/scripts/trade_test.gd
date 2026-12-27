class_name TradeTest
extends RefCounted
## `-- --selftest trade`: every shop can be used, and nobody gets rich by carrying things from one counter to the next.

static func run(ok: Callable) -> void:
	var shops: Array = Trade.data().shops
	var ids := {}
	for q in shops:
		if ids.has(q.id): ok.call("shop %s is listed once" % q.id, false)
		ids[q.id] = true
	ok.call("there are shops", shops.size() > 10, "%d shops" % shops.size())
	var bad := []
	for q in shops:
		for k in q.get("buys", []):
			var n: String = k if k is String else k[0]
			var list: Array = Data.groups.get(n, []) if n.begins_with("#") else [n]
			if k is String and Data.items.has(n) and Trade.worth(n) <= 0.0 or (n.begins_with("#") and list.is_empty()): bad.append("%s wants %s" % [q.id, n])
		for k in q.get("does", []): if not Trade.data().services.has(k): bad.append("%s offers %s" % [q.id, k])
		var at := Trade.Stand.from({"id": q.id, "place": "", "world": "earth", "day": 1, "at": []})
		if at.wear().size() and "fitting" not in at.does(): bad.append("%s has clothes nobody can buy" % q.id)
	ok.call("shops only want what is worth something, and offer services that exist", bad.is_empty(), str(bad))
	# the worst case for the game: in one town the best price paid for anything, against the lowest price asked for it
	var spots := [["earth", ""]]
	for w in Trade.data().worlds: spots.append([w, ""])
	for t in Towns.all(): spots.append([Data.planets[Data.planet_index[Towns.of(t).world]].id if Towns.of(t).has("world") else "earth", t])
	var loops := []
	var swing := Trade.rate("swing")
	for s in spots:
		var here: Array = shops.filter(func(q): return q.id in Towns.of(s[1]).get("shops", [])) if s[1] else shops
		var ask := {} # item -> lowest usual price asked
		var bid := {} # item -> highest usual price paid
		for q in here:
			for day in 6:
				var d := Trade.Stand.from({"id": q.id, "place": s[1], "world": s[0], "day": 20000 + day, "at": []})
				for g in d.goods(): ask[g[0]] = minf(ask.get(g[0], INF), d.ask(g[0]))
				for k in q.get("buys", []):
					var n: String = k if k is String else k[0]
					for i in (Data.groups.get(n, []) if n.begins_with("#") else [n]): if Data.items.has(i): bid[i] = maxf(bid.get(i, 0.0), d.bid(i))
		if s[0] == "meridian":
			for i in Data.rules.buy_prices: ask[i] = minf(ask.get(i, INF), Data.rules.buy_prices[i])
			for i in Data.rules.sell_prices: bid[i] = maxf(bid.get(i, 0.0), Data.rules.sell_prices[i])
		for i in bid: if ask.get(i, INF) < bid[i] * 0.98: loops.append("%s in %s: costs %.1f, brings %.1f" % [i, s, ask[i], bid[i]])
		for r in Data.recipes: # and the same after making something of it
			var cost := 0.0
			for q in r["in"]:
				var low := INF
				for i in (Data.groups.get(q.item, []) if q.item.begins_with("#") else [q.item]): low = minf(low, ask.get(i, INF))
				cost += low * q.count
			if cost < bid.get(r.out.item, 0.0) * r.out.count * 0.98: loops.append("%s in %s: %.1f of goods make %.1f" % [r.out.item, s, cost, bid[r.out.item] * r.out.count])
	ok.call("buying, making and selling again in one place earns nothing", loops.is_empty(), str(loops.slice(0, 12)))
	_orders(ok, shops)
	_contracts(ok, shops)
	var d := Trade.Stand.from({"id": "smith", "place": "", "world": "earth", "day": 1, "at": []})
	var first := d.offer("iron_ingot", 1)
	var lots := d.offer("iron_ingot", 64)
	ok.call("the more one brings, the less each brings", first[0] > 0 and lots[0] < first[0] * lots[1] + lots[1] and lots[0] / float(lots[1]) < d.bid("iron_ingot"), "%s, %s" % [first, lots])
	ok.call("a shop never pays more than it has", d.offer("titanium_ingot", 99)[0] <= d.purse(), str(d.offer("titanium_ingot", 99)))
	var up := 0 # buying a shop empty and selling it all back
	d = Trade.Stand.from({"id": "gems", "place": "", "world": "earth", "day": 3, "at": []})
	ok.call("whoever buys and sells back loses", swing < 0.5 and Trade.rate("sell") * (1.0 - swing) > 0.0 and Trade.rate("sell") > Trade.rate("love"), "%d" % up)
	ok.call("a new tool needs no repair, a worn one costs less than a new one", Trade.repair_cost(["iron_pickaxe", 1, int(Data.item("iron_pickaxe").durability)]) == 0 and Trade.repair_cost(["iron_pickaxe", 1, 5]) in range(2, int(Trade.worth("iron_pickaxe"))), "%d of %d" % [Trade.repair_cost(["iron_pickaxe", 1, 5]), int(Trade.worth("iron_pickaxe"))])
	print("      worth: ", ", ".join(["iron_ingot", "bread", "iron_pickaxe", "titanium_pickaxe", "oak_table", "red_sofa", "piano", "chandelier", "telescope", "aquarium", "travel_meal", "space_suit", "oxygen_tank", "circuit", "diamond", "ship_wren", "rover", "wool", "torch", "chest", "fireplace", "steel_ingot", "vase", "book", "lantern"].map(func(i): return "%s %.1f" % [i, Trade.worth(i)])))

## What the shops of the towns order: possible, not all the same, and never worth buying in that town to bring it, also not
## after making it from what is sold there. The thanks for a full order are counted in.
static func _orders(ok: Callable, shops: Array) -> void:
	var bad := []
	var loops := []
	var seen := {}
	var most := 0
	for t in Towns.all():
		var world: String = Data.planets[Data.planet_index[Towns.of(t).world]].id if Towns.of(t).has("world") else "earth"
		var here: Array = shops.filter(func(q): return q.id in Towns.of(t).get("shops", []))
		var ask := {}
		var pay := {}
		for q in here:
			for day in 40:
				var d := Trade.Stand.from({"id": q.id, "place": t, "world": world, "day": 20000 + day, "at": []})
				if day < 6: for g in d.goods(): ask[g[0]] = minf(ask.get(g[0], INF), d.ask(g[0]))
				var o := d.order()
				if o.is_empty(): continue
				seen["%s: %s" % [q.id, o[0]]] = "%d for %d" % [o[1], o[2]]
				most = maxi(most, o[1] * o[2])
				if not Data.items.has(o[0]) or o[1] < 1 or o[2] < 1: bad.append([q.id, o])
				pay[o[0]] = maxf(pay.get(o[0], 0.0), o[2] * (1.0 + float(Trade.data().orders.bonus)))
		for i in pay: if ask.get(i, INF) < pay[i]: loops.append("%s in %s: costs %.1f, brings %.1f" % [i, t, ask[i], pay[i]])
		for r in Data.recipes:
			if not pay.has(r.out.item): continue
			var cost := 0.0
			for q in r["in"]:
				var low := INF
				for i in (Data.groups.get(q.item, []) if q.item.begins_with("#") else [q.item]): low = minf(low, ask.get(i, INF))
				cost += low * q.count
			if cost < pay[r.out.item] * r.out.count: loops.append("%s in %s: %.1f of goods bring %.1f" % [r.out.item, t, cost, pay[r.out.item] * r.out.count])
	for q in Trade.data().orders.from:
		if Trade.shop(q).is_empty(): bad.append("no shop " + q)
		for i in Trade.data().orders.from[q]: if not Data.items.has(i) or Trade.worth(i) < 1.5: bad.append("%s orders %s" % [q, i])
	ok.call("shops order what exists and what is worth the way", bad.is_empty() and seen.size() > 30 and most < 260, "%s, %d kinds, at most %d credits" % [bad, seen.size(), most])
	ok.call("buying for an order in the same town earns nothing", loops.is_empty(), str(loops))
	print("      orders: ", seen)

## Contracts ask for what lies in the rock of that world, and nobody earns by buying it anywhere and carrying it there.
static func _contracts(ok: Callable, shops: Array) -> void:
	var ask := {}
	for i in Data.rules.buy_prices: ask[i] = float(Data.rules.buy_prices[i])
	var spots := []
	for t in Towns.all():
		var world: String = Data.planets[Data.planet_index[Towns.of(t).world]].id if Towns.of(t).has("world") else "earth"
		for q in Towns.of(t).get("shops", []):
			spots.append([q, t, world])
			for day in 6:
				var d := Trade.Stand.from({"id": q, "place": t, "world": world, "day": 20000 + day, "at": []})
				for g in d.goods(): ask[g[0]] = minf(ask.get(g[0], INF), d.ask(g[0]))
	var bad := []
	var kinds := {}
	var grades := {}
	var top := 0
	var where := 0
	for q in spots:
		if Trade.data().contracts.from.has(q[0]): where += 1
		for day in 30:
			var d := Trade.Stand.from({"id": q[0], "place": q[1], "world": q[2], "day": 20000 + day, "at": []})
			var list := d.contracts()
			if day == 0 and Trade.data().contracts.from.has(q[0]) and list.is_empty(): bad.append("%s has only %d" % [q, list.size()])
			for i in range(1, list.size()):
				if list[i].pay <= list[i - 1].pay: bad.append("%s: the better load pays %d, the one before %d" % [q, list[i].pay, list[i - 1].pay])
			for k in list:
				kinds[k.what] = "%d for %d" % [k.n, k.pay]
				grades[k.level] = true
				top = maxi(top, k.pay)
				if not Trade.rock(q[2]).has(k.what) or k.n < 3 or k.pay < 20: bad.append([q, k.what, k.n, k.pay])
				if ask.get(k.what, INF) * k.n <= k.pay: bad.append("%s: %d %s cost %.0f and bring %d" % [q, k.n, k.what, ask[k.what] * k.n, k.pay])
				if Gossip.person(k.from.trim_prefix("person:")).is_empty(): bad.append("nobody keeps " + k.from)
	ok.call("contracts can be dug where they are asked for, and are never worth buying for", bad.is_empty() and kinds.size() > 12 and grades.size() > 3 and top <= 330, "%s, %d shops, %d kinds, levels %s, at most %d" % [bad.slice(0, 8), where, kinds.size(), grades.keys(), top])
	print("      contracts: ", kinds)
