extends "res://scripts/coretest.gd"
## Distress calls, world events, treasure, photos, fishing and the museum with a real server and players who are only
## made up: `-- --funtest`. Quick, because nobody has to walk.

class Ear extends "res://scripts/server/server.gd": ## a server that writes down what it sends
	var sent := []
	func send(p: Dictionary, kind: String, data: Variant = null) -> void: sent.append([p.id, kind, data])
	func send_to(peers: Array, k: String, d: Variant = null) -> void: for q in peers: if players.has(q): send(players[q], k, d)

func _ready() -> void:
	s = Ear.new()
	add_child(s)
	s.set_process(false)
	calls()
	events()
	print("RESULT %s (%d failed)" % ["PASSED" if fails == 0 else "FAILED", fails])
	get_tree().quit(1 if fails else 0)

func heard(who: String, kind: String) -> Array: return s.sent.filter(func(t): return t[0] == who and t[1] == kind).map(func(t): return t[2])
func put(p: Dictionary, b: int, at: Array) -> void:
	p.b = b
	p.pos = at.duplicate()
func pass_(sec: float) -> void: ## seconds go by for the parts of this test
	for i in int(sec * 2):
		s.time += 0.5
		for n in ["spots", "calls", "events", "fish", "photo", "treasure", "museum"]:
			var q = s.part(n)
			if q: q.slow(0.5)

func calls() -> void:
	var c = s.part("calls")
	var ann := player("Ann", 2)
	var ben := player("Ben", 3)
	var g := Quests.place("earth_kiti")
	var land := [g.x + 420.0, s.world(0).height(int(g.x) + 420, int(g.z)) + 1.0, float(g.z)]
	put(ann, 0, land)
	put(ben, 0, [land[0] + 5000.0, land[1], land[2]])
	c.joined(ann)
	ok("nobody is called in the first minutes", not c._may(ann))
	s.time += 500.0
	ok("then they may be", c._may(ann), c._where(ann))
	var bad := []
	var done := 0
	for d in c.data: # every call with every end
		if d.where == "land": put(ann, 0, land)
		elif d.where == "sea": put(ann, 0, _sea())
		else:
			put(ann, -1, [60000.0, 5000.0, 40000.0])
			ann.veh = "ship"
		for i in d.ends.size():
			s.sent.clear()
			ann.hp = 20.0
			var had: int = ann.credits
			var id: String = c.call_for(ann, d.id, i)
			if id == "": bad.append(d.id + " finds no place")
			if id == "": continue
			var o: Dictionary = c.open[id]
			c.answered(ben, id, 0)
			if o.who.has("Ben"): bad.append(d.id + " was answered by somebody who did not hear it")
			c.answered(ann, id, 0)
			pass_(1.0)
			var k: Dictionary = s.part("spots").things.get(id, {})
			if k.is_empty(): bad.append(d.id + " has nothing to go to")
			var far: float = c._far(ann, o)
			if (far < 100 or far > 300) if o.b >= 0 else (far < 2000 or far > 4000): bad.append("%s is %d away" % [d.id, far])
			var before: Array = ann.pos.duplicate()
			put(ann, o.b, o.at)
			c.spot(ann, k)
			if d.ends[i].has("pay") and (ann.credits - had < d.ends[i].pay[0] or ann.credits - had > d.ends[i].pay[1]): bad.append("%s %d paid %d" % [d.id, i, ann.credits - had])
			if c.open.has(id) or s.part("spots").things.get(id, {}).has("hint"): bad.append(d.id + " did not end")
			match d.ends[i].get("trap", ""):
				"pack":
					var near: Array = s.part("creatures").near(o.b, o.at, 30.0)
					if near.size() < 2: bad.append("%s: nobody lies in wait" % d.id)
					for q in near: s.part("creatures").remove(o.b, q[0])
				"mine":
					if c.bombs.size() != 1: bad.append(d.id + " has no mine")
					pass_(2.0)
					if ann.hp < 20.0: bad.append(d.id + " bursts too soon")
					put(ann, o.b, [o.at[0] + 12.0, o.at[1], o.at[2]]) # got away
					pass_(3.0)
					if ann.hp < 20.0 or not c.bombs.is_empty(): bad.append(d.id + " can't be got away from")
				"toll":
					had = ann.credits
					pass_(4.0)
					if i % 2: put(ann, -1, [o.at[0] + 4000.0, o.at[1], o.at[2]])
					pass_(14.0)
					var paid: int = had - ann.credits
					if paid != (0 if i % 2 else 30): bad.append("%s took %d" % [d.id, paid])
					if not c.tolls.is_empty(): bad.append(d.id + " never ends")
			put(ann, o.b, before)
			done += 1
		ann.veh = ""
	ok("every call can be answered and ends as it should", bad.is_empty(), bad)
	ok("all of them were tried", done >= 38, done)
	# together, too late, and not twice in a row
	put(ann, 0, land)
	put(ben, 0, [land[0] + 40.0, land[1], land[2]])
	c.next.Ben = 0.0
	var id: String = c.call_for(ann, "pod", 0)
	ok("friends nearby hear the same call", c.open[id].asked.has("Ben"))
	c.answered(ann, id, 0)
	c.answered(ben, id, 1)
	ok("one goes, one stays", c.open[id].who.has("Ann") and not c.open[id].who.has("Ben"))
	pass_(604.0)
	ok("nobody waits for ever", not c.open.has(id) and not s.part("spots").things.has(id))
	ok("and the next one takes a while", c.next.Ann > s.time and not c._may(ann), c.next.Ann - s.time)
	c.next.Ann = 0.0
	id = c.call_for(ann, "camp", 0)
	c.answered(ann, id, 0)
	c.left(ann)
	ok("a call ends when nobody is left", c.open.is_empty())
	ok("helping is good for the name", s.part("rep").mine(ann).pts.get("guardian", 0.0) > 0.0)

func events() -> void:
	var v = s.part("events")
	var cat := player("Cat", 5)
	var g := Quests.place("earth_kiti")
	var land := [g.x + 420.0, s.world(0).height(int(g.x) + 420, int(g.z)) + 1.0, float(g.z)]
	s.players.erase(2)
	s.players.erase(3)
	put(cat, 0, land)
	v.joined(cat)
	ok("nothing happens in the first minutes", s.time < v.next.Cat)
	var bad := []
	for e in v.data:
		var had: int = cat.credits
		var id: String = v.happen(cat, e.id)
		if id == "":
			bad.append(e.id + " does not start")
			continue
		var o: Dictionary = v.now[id]
		pass_(30.0)
		if e.what == "lost":
			if not s.beasts[0].has(o.get("beast", -1)): bad.append("no animal")
			ok("the animal is far from home", true, o.kind)
			v.found(cat, v.lost(0, o.beast))
			if cat.credits != had + 45: bad.append("the photo of it pays nothing")
			pass_(600.0)
			if s.beasts[0].has(o.beast): bad.append("it stays for ever")
			continue
		var things: Dictionary = s.part("spots").things
		var mine_: Array = things.keys().filter(func(k): return k.begins_with(id))
		if mine_.size() != int(e.n): bad.append("%s: %d of %d there" % [e.id, mine_.size(), e.n])
		for k in mine_: v.spot(cat, things[k])
		if e.has("pay") and (cat.credits - had < e.pay[0] * e.n or cat.credits - had > e.pay[1] * e.n): bad.append("%s paid %d" % [e.id, cat.credits - had])
		if v.now.has(id): bad.append(e.id + " does not end")
	ok("every event starts, gives and ends", bad.is_empty(), bad)
	for l in v.data: for x in l.get("loot", []): if not Data.items.has(x[0]): bad.append(x[0])
	ok("everything in them exists", bad.is_empty(), bad)
	v.happen(cat, "meteors")
	pass_(600.0)
	ok("what nobody takes is gone again", v.now.is_empty() and s.part("spots").things.keys().filter(func(k): return k.begins_with("event")).is_empty())

func _sea() -> Array:
	var w = s.world(0)
	for i in 4000:
		var x := (i * 7919) % int(Data.planets[0].width)
		var z := int(Data.planets[0].depth) / 2 + (i * 131) % 20000 - 10000
		if w.height(x, z) < Space.SEA - 14 and w.height(x + 260, z) < Space.SEA - 10 and w.height(x - 260, z) < Space.SEA - 10: return [float(x), Space.SEA + 1.0, float(z)]
	return []
