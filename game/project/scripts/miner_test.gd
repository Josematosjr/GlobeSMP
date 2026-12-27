extends RefCounted
## The rules of the miner's path: everything named there exists, geodes give what they promise, levels are worth something.

static func run(ok: Callable) -> void:
	Repute.start()
	var d := Lode.d()
	var bad := []
	for k in d.ores: if not Data.items.has(k): bad.append(k)
	for g in d.geodes:
		if not Data.items.has(g): bad.append(g)
		for q in d.geodes[g].minerals + d.geodes[g].gems: if not Data.items.has(q[0]): bad.append(q[0])
		if roundi(d.geodes[g].minerals.reduce(func(a, q): return a + q[1], 0.0)) != 100: bad.append(g + " is not 100")
	ok.call("every ore, geode and mineral exists", bad.is_empty(), str(bad))
	var deaf := []
	var ores := 0
	for b in Data.blocks:
		if b.get("pattern", "") != "ore" or b.get("drops", []).is_empty(): continue
		ores += 1
		if Lode.ore(b.num) == "" and b.id != "goods_ore": deaf.append(b.id)
	ok.call("the rock finder knows every ore there is", deaf.is_empty() and ores > 50, "%d ores, not %s" % [ores, deaf])
	var paid := []
	for k in d.ores: if not Repute.data.gains.any(func(g): return g.do == "ore" and Quests.fits(g.get("id"), k)): paid.append(k)
	ok.call("every ore is worth experience", paid.is_empty() and Repute.paths.has("miner"), str(paid))
	var sell := []
	for m in Lode.minerals() + d.geodes.keys(): if Trade.worth(m) <= 0.0: sell.append(m)
	ok.call("everything out of a geode can be sold", sell.is_empty(), str(sell))
	var had := {}
	var gems := 0
	for i in 3000: for g in d.geodes:
		var q := Lode.inside(g, randf(), randf())
		had[q[0]] = int(had.get(q[0], 0)) + 1
		if q[1] != "": gems += 1
	ok.call("geodes hold every mineral, the rare ones seldom", had.size() == 9 and not had.has("") and had.star_opal < had.moldavite and had.moldavite < had.pallasite, str(had))
	ok.call("and sometimes a gem", gems > 3000 and gems < 7000, str(gems))
	var worth := 0.0
	for g in d.geodes:
		var sum := 0.0
		for q in d.geodes[g].minerals + d.geodes[g].gems: sum += Trade.worth(q[0]) * q[1] / 100.0
		if sum < Trade.worth(g) * 1.2: worth = 1.0
	ok.call("opening one is better than selling it closed", worth == 0.0)
	ok.call("a master gets more, but never twice as much", Lode.more(10) > 0.3 and Lode.more(10) < 0.6 and Lode.care(10) <= 0.5 and Lode.hears(0).size() < Lode.hears(10).size())
	var m: Dictionary = d.refine
	ok.call("refining gives more metal than a furnace, and only metal", m.ingots > m.ore and Lode.ingot("raw_iron") == "iron_ingot" and Lode.ingot("raw_meat") == "" and Lode.ingot("raw_rubber") == "")
	ok.call("depth and world decide on the geode", Lode.geode_at({"kind": "planet"}, 20) == "deep_geode" and Lode.geode_at({"kind": "planet"}, 90) == "geode" and Lode.geode_at({"kind": "moon"}, 20) == "star_geode")
