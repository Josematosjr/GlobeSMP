extends RefCounted
## Where things are sorted for making them, and plans with parts that are missing. --selftest craft

static func run(ok: Callable) -> void:
	var known := []
	for s in Craft.SHELVES: known += s[3]
	var lost := {}
	var many := {}
	for id in Data.items:
		var k := ItemInfo.kind(id)
		if not k in known: lost[k] = id
		many[Craft.shelf(id)] = many.get(Craft.shelf(id), 0) + 1
	ok.call("every kind of item has a shelf", lost.is_empty(), str(lost))
	ok.call("no shelf is empty, and each has a picture", Craft.SHELVES.all(func(s): return many.has(s[0]) and Data.items.has(s[2])), str(many))
	var sticks: Dictionary = Craft.made("stick")[0]
	var near := func(_at: String) -> bool: return true
	var far := func(at: String) -> bool: return at == "hand"
	var bag := func(l: Array) -> Array:
		var out := []
		out.resize(Game.EQUIP)
		for i in l.size(): out[i] = [l[i][0], l[i][1], 0]
		return out
	var play := func(l: Array, id: String, at: Callable) -> bool: # does the plan work out, step by step?
		var inv: Array = bag.call(l)
		var plan := Craft.steps(inv, Craft.made(id)[0], at)
		for q in plan:
			var r: Dictionary = Data.recipes.filter(func(x): return x.id == q[0])[0]
			if not Game.has_all(inv, r, q[1]): return false
			for i in r["in"]: Game.take_from(inv, i.item, int(i.count) * q[1])
			Game.add_to(inv, r.out.item, int(r.out.count) * q[1])
		return Game.count_of(inv, id) > 0
	ok.call("sticks come out of a log, by way of planks", play.call([["oak_log", 1]], "stick", far))
	ok.call("a pickaxe comes out of logs and iron", play.call([["oak_log", 3], ["iron_ingot", 3]], "iron_pickaxe", near))
	ok.call("without its workbench there is no plan", Craft.steps(bag.call([["oak_log", 3], ["iron_ingot", 3]]), Craft.made("iron_pickaxe")[0], far).is_empty())
	ok.call("nothing comes out of nothing", Craft.steps(bag.call([["dirt", 64]]), sticks, near).is_empty())
	var worst := 0
	var full: Array = bag.call(["oak_planks", "iron_ingot", "steel_ingot", "stone", "glass", "copper_ingot"].map(func(i): return [i, 30]))
	for i in range(0, Data.recipes.size(), 9):
		for r in [Data.recipes[i]]:
			var t := Time.get_ticks_usec()
			Craft.steps(full, r, near)
			worst = maxi(worst, Time.get_ticks_usec() - t)
	ok.call("a plan is quick to make", worst < 60000, "%.1f ms at most" % (worst / 1000.0))
