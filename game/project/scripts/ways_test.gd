class_name WaysTest
extends RefCounted
## Checks of the fighting styles that need no server, run with `-- --selftest ways`. In a real fight: tools/test_ways.sh.

static func run(ok: Callable) -> void:
	for w in Ways.LIST:
		var price: bool = ["hold", "block", "dodge", "heavy", "reload"].any(func(k): return Ways.k(w.id, k) > 1.0) or Ways.k(w.id, "aim") < 1.0
		ok.call("%s: has a price" % w.name, price)
		ok.call("%s: hits as hard as everybody" % w.name, not w.has("hit") and not w.has("damage") and Data.items.has(w.icon))
		ok.call("%s: a dodge can always be afforded with full strength" % w.name, Arms.DODGE_COST * Ways.k(w.id, "dodge") < Arms.WIND * 0.5)
		for h in Arms.HEAVIES: if Arms.HEAVIES[h].cost * Ways.k(w.id, "heavy") > Arms.WIND * 0.5: ok.call("%s: a heavy blow with a %s can be afforded" % [w.name, h], false)
	var f := {"pts": {}, "cups": 0, "rate": Ranks.START, "games": 0, "golds": 0}
	ok.call("a newcomer has no title and no light", Ways.titles(f).is_empty() and Ways.looks(f).all(func(l): return not l[4]))
	f.pts.blade = 39
	ok.call("39 are not enough", Ways.titles(f).is_empty())
	f.pts.blade = 40
	ok.call("40 are", Ways.titles(f) == [["blade", "Blademaster", "#5AA9FF"]] and Ways.looks(f)[0][4], str(Ways.titles(f)))
	f.pts.blade = 300
	ok.call("a master is called one", Ways.titles(f)[0][1] == "Blademaster, Master", str(Ways.titles(f)))
	f.merge({"cups": 1, "rate": 1300.0, "games": 12, "golds": 6}, true)
	ok.call("everything else gives one too", Ways.titles(f).size() == 4 and Ways.looks(f).slice(6).all(func(l): return l[4]), str(Ways.titles(f)))
	ok.call("every light has a colour", Ways.looks(f).all(func(l): return Ways.color(l[0]).to_html(false).to_upper() == l[2].substr(1).to_upper()), "")
