class_name QuestsTest
extends RefCounted
## `-- --selftest quests`: is every quest possible, does it pay sensibly, are random jobs the same for both sides?

static func run(ok: Callable) -> void:
	Quests.start()
	boards(ok)
	Repute.start()
	var bad := []
	var codes := {}
	var credits := 0
	for id in Quests.all:
		var q: Dictionary = Quests.all[id]
		for w in wrong(q): bad.append("%s: %s" % [id, w])
		var k := Quests.code(id)
		if codes.has(k): bad.append("%s and %s have the same code, rename one" % [id, codes[k]])
		codes[k] = id
		credits += q.choose.map(func(e): return int(e.get("pay", 0))).max() if q.has("choose") else int(q.get("pay", 0))
	ok.call("every quest can be done", bad.is_empty(), "%d quests, %d credits in all\n      %s" % [Quests.all.size(), credits, "\n      ".join(bad.slice(0, 20))])
	var texts := {}
	for id in Quests.all: texts[Quests.all[id].text] = id
	ok.call("no two quests say the same", texts.size() == Quests.all.size())
	bad = []
	var same := true
	var seen := {}
	var top := 0
	var sum := 0
	var n := 0
	for w in ["earth", "oruna", "luna", "ashka", "mirel"]:
		for slot in 60: for i in 5:
			var id := "job:%d:@test:%s:%d" % [slot, w, i]
			var q := Quests.job(id)
			if q.is_empty(): continue
			if str(q) != str(Quests.job(id)): same = false
			n += 1
			seen[q.job] = true
			sum += q.pay
			top = maxi(top, q.pay)
			for e in wrong(q): bad.append("%s %s: %s" % [q.job, q.title, e])
			if "{" in q.title + q.text + Quests.goal_text(q.goals[0]): bad.append("%s: a word was not filled in: %s" % [q.job, q.text])
			var cost := 0.0
			for g in q.goals: if g.do == "bring": cost += float(Data.rules.buy_prices.get(g.what, INF)) * g.n
			if cost > 0 and q.pay >= cost: bad.append("%s pays %d for %d %s that cost %d at the Exchange" % [q.job, q.pay, q.goals[0].n, q.goals[0].what, cost])
	ok.call("random jobs are the same on both sides", same)
	ok.call("random jobs make sense", bad.is_empty(), "%d looked at, %d credits on average, at most %d\n      %s" % [n, sum / maxi(1, n), top, "\n      ".join(bad.slice(0, 20))])
	ok.call("every kind of job turns up", seen.size() == Quests.jobs.size(), "%d of %d" % [seen.size(), Quests.jobs.size()])
	ok.call("reputation goes up level by level", Repute.level(0) == 0 and Repute.level(10) == 1 and Repute.level(9999) == Repute.data.levels.size())

## Where do the notice boards stand?
static func boards(ok: Callable) -> void:
	var Spots: GDScript = load("res://scripts/server/part_spots.gd")
	var rough := []
	var wet := []
	var n := 0
	var most := 0
	for w in Data.places:
		var land := Data.make_world(w)
		for q in Data.places[w]: if Quests.has_board(q):
			var o := Quests.board(q)
			n += 1
			var at: Array = Spots.level(land, Data.planet_index[w], o.x, o.z, hash(o.id), 0.6)
			if at.is_empty(): wet.append(q.id)
			elif at[3] > 5: rough.append("%s %d" % [q.id, at[3]])
			var t := Time.get_ticks_usec()
			Spots.level(land, Data.planet_index[w], o.x, o.z, hash(o.id), 0.6)
			most = maxi(most, Time.get_ticks_usec() - t)
	ok.call("notice boards stand on level ground", rough.size() < 6, "%d boards, on steep ground: %s, afloat: %s, at most %d us" % [n, rough, wet, most])

## What is wrong with a quest, in words.
static func wrong(q: Dictionary) -> Array:
	var out := []
	for k in ["id", "title", "text", "goals"]: if not q.has(k): return ["it has no " + k]
	var f: String = q.get("from", "radio")
	if f.begins_with("place:") and Quests.place(f.substr(6)).is_empty(): out.append("no place " + f)
	for k in [f, q.get("to", "")] + q.goals.map(func(g): return g.get("to", "")): if k.begins_with("person:") and k.contains("/") and Quests.person(k).is_empty(): out.append("nobody is " + k)
	if "@" in str(q).replace("job:", "") and not q.id.begins_with("job:"): out.append("a name was not filled in")
	if q.title.length() > 44: out.append("the title is too long")
	if q.goals.is_empty(): out.append("no goals")
	for g in q.goals:
		if not Quests.WORDS.has(g.do) and not g.has("text"): out.append("the goal \"%s\" needs a text" % g.do)
		if Quests.need(g) < 1: out.append("a goal of nothing")
		for w in (g.what if g.get("what") is Array else [g.get("what", "")]):
			if w == "": continue
			var fine: bool = true
			match g.do:
				"bring", "craft", "place", "sell", "buy", "eat", "mine": fine = Data.items.has(w) or Data.groups.has(w)
				"photo": fine = Data.animal_by_id.has(w) or w.begins_with("place:") and not Quests.place(w.substr(6)).is_empty()
				"catch": fine = Fishes.by_id.has(w)
				"museum": fine = Museum.pieces.has(w)
				"slay": fine = Data.animal_by_id.has(w)
				"talk": fine = not Quests.person(w).is_empty()
				"meal", "round", "room": fine = not Towns.of(w).is_empty()
				"visit": fine = not Quests.place(w.trim_prefix("place:")).is_empty()
				"discover": fine = w.begins_with("biome:") and w.count(":") == 2 or w.begins_with("planet:") or w.begins_with("hidden:") or not Quests.place(w.trim_prefix("place:")).is_empty()
			if not fine: out.append("%s %s does not exist" % [g.do, w])
		if g.do == "find" and Quests.place(g.get("where", {}).get("near", "")).is_empty(): out.append("find where?")
		var near: String = g.get("where", {}).get("near", "")
		if near and Quests.place(near).is_empty(): out.append("no place " + near)
		var biome: Variant = g.get("where", {}).get("biome", "")
		for x in (biome if biome is Array else [biome]): if x != "" and not Data.planets.any(func(pl): return pl.get("biomes", []).any(func(y): return y is Dictionary and y.id == x or y is String and y == x)): out.append("no biome " + x)
		if g.get("where", {}).has("world") and not Data.planet_index.has(g.where.world): out.append("no world " + g.where.world)
		if g.has("to") and g.to.begins_with("place:") and Quests.place(g.to.substr(6)).is_empty(): out.append("no place " + g.to)
	for e in [q] + q.get("choose", []):
		for i in e.get("items", {}): if not Data.items.has(i): out.append("no item " + i)
		for r in e.get("rep", {}): if not Repute.paths.has(r): out.append("no reputation " + r)
		if int(e.get("pay", 0)) > 300: out.append("pays more than any quest should")
	for d in q.get("needs", {}).get("done", []): if not Quests.all.has(d): out.append("needs the quest %s" % d)
	return out
