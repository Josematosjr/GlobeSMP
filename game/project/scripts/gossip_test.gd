class_name GossipTest
extends RefCounted
## `-- --selftest gossip`: everybody with a name has friends, news and something to say, and remembers what they should.

static func run(ok: Callable) -> void:
	var bad := []
	var lonely := 0
	var most := 0
	for t in Towns.all():
		if Gossip.story(t) == "": bad.append("%s has no story" % t)
		for q in Towns.of(t).people:
			var tie := Gossip.tie(q.id)
			if tie.is_empty(): lonely += 1
			elif Gossip.tie(tie[0])[0] != q.id: bad.append("%s and %s don't agree" % [q.id, tie[0]])
			var news := Gossip.news(q.id, int(Data.planet_index[Towns.of(t).world]), Vector2(Towns.of(t).x, Towns.of(t).z), 20813)
			if news.size() < 3: bad.append("%s knows nothing" % q.id)
			for l in news.map(func(n): return n[0]) + [Gossip.how(q.id, 5)] + tie.slice(1):
				if "{" in l or "Null" in l or l.length() < 8: bad.append("%s: %s" % [q.id, l])
				most = maxi(most, l.length())
	ok.call("everybody in town has a story, friends and news", bad.is_empty() and lonely <= Towns.all().size(), "%s, %d without a friend, longest line %d" % [bad.slice(0, 5), lonely, most])
	var id := "earth_little_harrow/baker"
	var know := func(p: int, last: String, thing := "", day := 9) -> String: return Gossip.hello(id, {"p": p, "day": day, "last": last, "thing": thing}, "Jo", 10)
	ok.call("a stranger gets the usual hello", Gossip.hello(id, {}, "Jo", 10) == "")
	ok.call("nobody says welcome back twice a day", know.call(9, "buy", "bread", 10) == "")
	ok.call("a regular is greeted by name", "Jo" in know.call(8, ""), know.call(8, ""))
	ok.call("they remember what was bought", "bread" in know.call(8, "buy", "bread"), know.call(8, "buy", "bread"))
	ok.call("a thing that no longer exists is not mentioned", "{" not in know.call(20, "sell", "no_such_thing"), know.call(20, "sell", "no_such_thing"))
	ok.call("friendship takes a few days", Gossip.level({"p": 0}) == 0 and Gossip.level({"p": 4}) == 1 and Gossip.level({"p": 8}) == 2 and Gossip.level({"p": 16}) == 3)
