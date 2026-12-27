extends "res://scripts/coretest.gd"
## Distress calls, world events, treasure, photos, fishing and the museum with a real server and players who are only
## made up: `-- --funtest`. Quick, because nobody has to walk.

class Ear extends "res://scripts/server/server.gd": ## a server that writes down what it sends
	var sent := []
	func send(p: Dictionary, kind: String, data: Variant = null) -> void: sent.append([p.id, kind, data])
	func send_to(peers: Variant, k: String, d: Variant = null) -> void: for q in peers: if players.has(q): send(players[q], k, d)

func _ready() -> void:
	s = Ear.new()
	add_child(s)
	s.set_process(false)
	calls()
	events()
	treasure()
	photos()
	fishing()
	museum()
	folk()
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
			if q:
				q.slow(0.5)
				q.step(0.2)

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
	var parts := func(o: Dictionary) -> Array: # everything in it that can hold loot or be drawn
		var l := [o]
		for q in l: for x in q.get("ways", []) + q.get("parts", []) + q.get("then", []) + [q.get("core", {}), q.get("gate", {})]: if x: l.append(x)
		return l
	for e in v.data:
		for q in parts.call(e):
			for x in q.get("loot", []): if not Data.items.has(x[0]): bad.append(x[0])
			if q.has("look") and not SpotArt._shape(Shaper.new(), q.look): bad.append("no shape " + q.look)
		for k in e.get("kinds", []): if not Data.animal_by_id.has(k.id): bad.append(k.id)
		if e.has("next") and v.data.filter(func(x): return x.id == e.next.id).is_empty(): bad.append("next of " + e.id)
	for t in v.stories.values():
		if t.pages.size() != 3 or not Data.items.has(t.gift[0]) or not SpotArt._shape(Shaper.new(), t.look): bad.append(t.id)
		for w in t.where: if Data.biome_info(t.world, _biome(t.world, w)).is_empty() or _biome(t.world, w) < 0: bad.append("%s: %s" % [t.id, w])
	ok("everything in the events and stories exists", bad.is_empty(), bad)
	var things: Dictionary = s.part("spots").things
	var here := func(id: String) -> Array: return things.keys().filter(func(k): return k.begins_with(id + ":"))
	for e in v.data:
		if e.what != "things": continue
		var had: int = cat.credits
		var id: String = v.happen(cat, e.id)
		if id == "":
			bad.append(e.id + " does not start")
			continue
		pass_(75.0)
		var n := int(e.n) + int(e.has("core"))
		if here.call(id).size() != n: bad.append("%s: %d of %d there" % [e.id, here.call(id).size(), n])
		for k in here.call(id): v.spot(cat, things[k])
		if e.has("pay") and (cat.credits - had < e.pay[0] * e.n or cat.credits - had > e.pay[1] * e.n): bad.append("%s paid %d" % [e.id, cat.credits - had])
		if v.now.has(id): bad.append(e.id + " does not end")
		pass_(2.0)
		if not here.call(id).is_empty(): bad.append(e.id + " leaves things")
	ok("every event starts, gives and ends", bad.is_empty(), bad)

	# a photo of what is far from home, or only there in some weather
	var had: int = cat.credits
	var id: String = v.happen(cat, "lost")
	pass_(20.0)
	var o: Dictionary = v.now[id]
	ok("the animal is far from home", s.beasts[0].has(o.get("beast", -1)), o.kind)
	v.found(cat, v.lost(0, o.beast))
	v.found(cat, id)
	ok("the photo of it pays once", cat.credits == had + 45, cat.credits - had)
	pass_(600.0)
	ok("it does not stay for ever", not s.beasts[0].has(o.beast) and not v.now.has(id))
	var rare: Dictionary = v.data.filter(func(e): return e.id == "rare")[0]
	s.sky = "storm"
	ok("a storm brings out what likes storms, and nothing else", v._shows(rare, 0, cat.pos).map(func(k): return k.id) == ["storm_ram"], v._shows(rare, 0, cat.pos))
	s.sky = "clear"
	var noon: int = v._shows(rare, 0, cat.pos).size() if not Creatures.dark(Data.planets[0], cat.pos[0], s.time) else 0
	ok("on a clear day there is nothing rare", noon == 0)
	id = v.happen(cat, "rare")
	pass_(20.0)
	s.sent.clear()
	s.part("creatures").harm(0, v.now[id].beast, 999.0, cat)
	ok("whoever shoots it ends it for all", not v.now.has(id) and heard("Cat", "alert").any(func(d): return "shot" in d.text), heard("Cat", "alert"))

	# a ship comes down: somebody to find
	var dan := player("Dan", 8)
	put(dan, 0, [land[0] + 20.0, land[1], land[2]])
	v.joined(dan)
	had = cat.credits
	id = v.happen(cat, "courier", 0)
	pass_(20.0)
	o = v.now[id]
	ok("a wreck and its cargo", here.call(id).size() == 5 and o.left == 5, [here.call(id).size(), o.left])
	v.spot(cat, things[id + ":0"])
	ok("the wreck stays where it is", things.has(id + ":0") and not things[id + ":0"].has("hint"))
	pass_(10.0)
	var co: Array = here.call(id).filter(func(k): return things[k].kind == "survivor")
	ok("the co-pilot is somewhere else", co.size() == 1 and Vector2(things[co[0]].x - o.at[0], things[co[0]].z - o.at[2]).length() > 30.0)
	v.spot(cat, things[co[0]])
	ok("helping both pays", cat.credits - had >= 55 and cat.credits - had <= 85, cat.credits - had)
	s.sent.clear()
	pass_(370.0)
	ok("the salvage crew is announced", heard("Dan", "alert").any(func(d): return "Tollen" in d.title), heard("Dan", "alert"))
	pass_(100.0)
	ok("they take what is left, and then it is over", not v.now.has(id) and heard("Cat", "event_lift").size() == 5 and heard("Dan", "alert").any(func(d): return "cleared the place" in d.text), heard("Cat", "event_lift").size())
	ok("the hull can be seen a little longer", things.has(id + ":0"))
	pass_(100.0)
	ok("then it is gone too", here.call(id).is_empty(), here.call(id))
	s.sent.clear()
	v._letters(cat, 1600.0)
	ok("the pilot writes a letter", heard("Cat", "alert").any(func(d): return d.id == "letter") and v.mine(cat).later.is_empty())

	# the same ship with the wrong people in it
	id = v.happen(cat, "courier", 2)
	pass_(20.0)
	v.spot(cat, things[id + ":0"])
	o = v.now[id]
	pass_(5.0)
	ok("no cargo while they stand there", o.beasts.size() == 3 and here.call(id).size() == 1, [o.beasts, here.call(id).size()])
	for x in o.beasts.duplicate(): s.part("creatures").harm(0, x, 999.0, cat)
	pass_(10.0)
	ok("the hold is open once they are gone", here.call(id).size() == 6, here.call(id).size())
	for k in here.call(id): v.spot(dan, things[k])
	s.sent.clear()
	pass_(2.0)
	ok("then it is over", not v.now.has(id))

	# others are faster
	id = v.happen(cat, "luggage")
	pass_(30.0)
	s.sent.clear()
	for k in here.call(id): v.spot(dan, things[k])
	ok("who comes late hears who was first", heard("Cat", "alert").any(func(d): return "Dan got there first" in d.text), heard("Cat", "alert"))

	# a diary
	var seen := {}
	for i in 40:
		var t: Dictionary = v._story(cat, cat.pos)
		if t: seen[t.id] = t.where
	ok("stories belong to the landscape", not seen.is_empty() and seen.values().all(func(w): return v._land(0, cat.pos) in w), [v._land(0, cat.pos), seen.keys()])
	had = cat.credits
	id = v.happen(cat, "camp")
	pass_(10.0)
	ok("a hut and three pages", here.call(id).size() == 4)
	var story: String = v.now[id].story
	for i in 3:
		v.spot(cat, things["%s:%d" % [id, i + 1]])
		v.spot(cat, things["%s:%d" % [id, i + 1]])
	ok("the whole story is kept and pays once", v.mine(cat).read[story].size() == 3 and cat.credits == had + 30, [v.mine(cat).read, cat.credits - had])
	v.spot(dan, things[id + ":1"])
	ok("everybody can read it", v.mine(dan).read[story].size() == 1)
	pass_(1000.0)
	ok("and it is over some time", v.now.is_empty())

	# stones
	id = v.happen(cat, "stones")
	pass_(10.0)
	o = v.now[id]
	var by := func(n: int) -> Dictionary:
		for k in here.call(id): if o.parts[k].get("rune", 0) == n: return things[k]
		return {}
	v.spot(cat, by.call(1))
	v.spot(cat, by.call(3))
	ok("the wrong order puts them out", o.lit == 0 and by.call(1).kind == "rune:1:0")
	had = cat.credits
	for i in 4: v.spot(cat, by.call(i + 1))
	ok("the right order opens the gate", things[id + ":0"].kind == "gate:1", o.lit)
	v.spot(cat, things[id + ":0"])
	v.spot(cat, things[id + ":0"])
	ok("everybody gets one share", cat.credits - had >= 25 and cat.credits - had <= 45 and v.now.has(id), cat.credits - had)
	v.spot(dan, things[id + ":0"])
	pass_(2.0)
	ok("the last one closes it", not v.now.has(id))

	s.sent.clear()
	v.happen(cat, "supplies")
	pass_(900.0)
	ok("what nobody takes is gone again", v.now.is_empty() and things.keys().filter(func(k): return k.begins_with("event")).is_empty())
	s.players.erase(8)
	s.sky = ""

func _biome(world: String, id: String) -> int:
	var l: Array = Data.planets[Data.planet_index[world]].biomes
	for i in l.size(): if l[i].id == id: return i
	return -1

func alone(id: String, peer: int, at: Array) -> Dictionary: ## a new player, and nobody else
	for q in s.players.values(): s.by_id.erase(q.id)
	s.players.clear()
	s.sent.clear()
	var p := player(id, peer)
	put(p, 0, at)
	for i in 36: p.inv[i] = null
	return p
func hold(p: Dictionary, item: String) -> void:
	p.slot = 0
	p.inv[0] = [item, 1, 0]

func treasure() -> void:
	var t = s.part("treasure")
	var g := Quests.place("earth_kiti")
	var dan := alone("Dan", 6, [g.x + 420.0, 100.0, float(g.z)])
	for i in 9: t.draw(dan)
	var maps: Array = t.mine(dan).maps
	ok("five maps are the most one can carry", maps.size() == 5, maps.size())
	var bad := []
	for m in maps:
		var far := Vector2(Space.wrap_dx(Data.planets[0], m.x - dan.pos[0]), m.z - dan.pos[2]).length()
		if far < 250 or far > 1000: bad.append("%d away" % far)
		if s.world(0).height(int(m.x), int(m.z)) <= Space.SEA: bad.append("under water")
	ok("they lead to dry land that can be walked to", bad.is_empty(), bad)
	var m: Dictionary = maps[0]
	var id: String = t._name(dan, m.id)
	pass_(3)
	ok("from far away there is nothing to see", not s.part("spots").things.has(id))
	put(dan, 0, [m.x + 20.0, 100.0, m.z])
	pass_(3)
	ok("close by the ground looks turned over", s.part("spots").things.has(id))
	var k: Dictionary = s.part("spots").things.get(id, {})
	var had: int = dan.credits
	t.spot(dan, k)
	ok("bare hands do not dig", int(m.dug) == 0 and heard("Dan", "tip").size() == 1)
	hold(dan, "iron_shovel")
	t.spot(dan, k)
	t.spot(dan, k)
	ok("not faster than a shovel can", int(m.dug) == 1)
	for i in 2:
		s.time += 1.0
		t.spot(dan, k)
	ok("three goes and it is there", maps.size() == 4 and dan.credits - had >= 60 and dan.credits - had <= 150, dan.credits - had)
	t.spot(dan, k)
	ok("only once", maps.size() == 4)
	for x in t.LOOT: if not Data.items.has(x[0]): bad.append(x[0])
	ok("what lies there exists", bad.is_empty(), bad)

func photos() -> void:
	var f = s.part("photo")
	var g := Quests.place("earth_kiti")
	var x: float = g.x + 420.0
	var eva := alone("Eva", 7, [x, 250.0, float(g.z)]) # high in the air, so that no hill is in the way
	eva.yaw = 0.0
	eva.pitch = 0.0
	s.beasts[0] = {}
	hold(eva, "camera")
	f.act(eva, "photo_take", [0])
	ok("the sky is nothing special", heard("Eva", "photo_took") == [{}], heard("Eva", "photo_took"))
	var cow: int = s.part("creatures").spawn("cow", 0, [x, 250.5, g.z - 4.0])
	var had: int = eva.credits
	s.time += 2
	f.act(eva, "photo_take", [0])
	var got: Dictionary = heard("Eva", "photo_took")[-1]
	ok("a cow four blocks ahead is a good picture", got.get("id") == "cow" and got.stars == 3 and got.first, got)
	ok("and pays a little", eva.credits - had > 0 and eva.credits - had <= 25, eva.credits - had)
	had = eva.credits
	s.time += 2
	f.act(eva, "photo_take", [0])
	ok("the same picture again pays nothing", eva.credits == had)
	s.beasts[0][cow].z = g.z - 40.0
	var far: Dictionary = f.subject(eva, 1.0)
	var near_: Dictionary = f.subject(eva, 4.0)
	ok("zoom brings it closer", far.is_empty() or far.stars < near_.get("stars", 0), [far, near_])
	eva.yaw = PI
	ok("nothing behind one's back", f.subject(eva, 1.0).is_empty())
	hold(eva, "bread")
	s.time += 2
	s.sent.clear()
	f.act(eva, "photo_take", [0])
	ok("bread takes no pictures", s.sent.is_empty())

func fishing() -> void:
	var f = s.part("fish")
	var at := _sea()
	var fay := alone("Fay", 8, [at[0], Space.SEA + 2.0, at[2]])
	var water := [at[0] + 6.0, Space.SEA + 0.5, at[2]]
	s.world(0).ensure(int(floor(water[0])) >> 5, int(floor(water[2])) >> 5)
	while not Fishes.water(s.world(0), int(floor(water[0])), int(floor(water[1])), int(floor(water[2]))) and water[1] > 60: water[1] -= 1.0
	f.act(fay, "fish_cast", [water])
	ok("no rod, no line", f.lines.is_empty())
	hold(fay, "fishing_rod")
	f.act(fay, "fish_cast", [[water[0], water[1] + 30.0, water[2]]])
	ok("no fishing in the air", f.lines.is_empty())
	f.act(fay, "fish_cast", [water])
	ok("the line is out", f.lines.size() == 1, water)
	f.act(fay, "fish_pull", [])
	ok("too early and it comes back empty", f.lines.is_empty())
	f.dice.seed = 11
	var kinds_ := {}
	var worth: int = fay.credits
	var waited := 0.0
	var cheat := 0
	for i in 400:
		f.act(fay, "fish_cast", [water])
		var l: Dictionary = f.lines[8]
		waited += l.at - s.time
		s.time = l.at + 0.1
		f.step(0.2)
		f.act(fay, "fish_pull", [])
		if l.get("fight", 0) > 0:
			if i % 20 == 0:
				f.act(fay, "fish_end", [true])
				if heard("Fay", "fish_got").size() > i: cheat += 1
				f.act(fay, "fish_cast", [water])
				f.act(fay, "fish_pull", [])
				continue
			s.time += 4.0
			waited += 4.0
			f.act(fay, "fish_end", [true])
		kinds_[l.what] = kinds_.get(l.what, 0) + 1
		for j in range(1, 36): fay.inv[j] = null
	var got: Array = heard("Fay", "fish_got")
	ok("nobody lands a big one at once", cheat == 0)
	ok("fish, junk, bottles and boxes come out", kinds_.size() == 4 and kinds_.fish > 300, kinds_)
	ok("the log knows them", f.mine(fay).log.size() >= 4 and f.best.size() == f.mine(fay).log.size(), f.mine(fay).log)
	print("fishing: %d credits in %d minutes besides the fish" % [fay.credits - worth, int(waited / 60)])
	ok("it is no gold mine", (fay.credits - worth) / (waited / 3600.0) < 400, "%d an hour" % int((fay.credits - worth) / (waited / 3600.0)))
	ok("a contest took place", not heard("Fay", "news").filter(func(d): return "contest" in str(d)).is_empty() or s.sent.any(func(t): return "contest" in str(t[2])))
	var bad := []
	for x in Fishes.list: if x.cm[0] >= x.cm[1] or x.rare < 1 or x.rare > 4: bad.append(x.id)
	ok("every fish makes sense", bad.is_empty(), bad)
	# the pull can be won by somebody who lets go in time, and lost by somebody who never does
	for fight in [1, 2, 3]:
		var st := {"near": 1.0, "strain": 0.15}
		var t := 0.0
		var dumb := {"near": 1.0, "strain": 0.15}
		while t < 60 and Fishes.pull(st, fight, st.strain < 0.7 and fmod(t, 2.2) > 0.7, fmod(t, 2.2) < 0.7, 0.05): t += 0.05
		var t2 := 0.0
		while t2 < 60 and Fishes.pull(dumb, fight, true, fmod(t2, 2.2) < 0.7, 0.05): t2 += 0.05
		ok("pull %d can be won" % fight, st.near <= 0.0, "%.1f s, holding on: %s after %.1f s" % [t, "won" if dumb.near <= 0 else "lost", t2])

func _sea() -> Array:
	var w = s.world(0)
	for i in 4000:
		var x := (i * 7919) % int(Data.planets[0].width)
		var z := int(Data.planets[0].depth) / 2 + (i * 131) % 20000 - 10000
		if w.height(x, z) < Space.SEA - 14 and w.height(x + 260, z) < Space.SEA - 10 and w.height(x - 260, z) < Space.SEA - 10: return [float(x), Space.SEA + 1.0, float(z)]
	return []

func museum() -> void:
	var m = s.part("museum")
	var spots: Dictionary = s.part("spots").things
	var b := Station.body()
	var bad := []
	var w: GlobeWorld = s.world(b)
	for t in Museum.stands.values():
		var a: Array = t.at
		for q in [[0.0, 0.0], [1.5, 0.0], [-1.5, 0.0]]:
			var x := int(floor(a[0] + cos(t.yaw) * q[0]))
			var z := int(floor(a[2] - sin(t.yaw) * q[0]))
			w.ensure(x >> 5, z >> 5)
			if w.get_block(x, int(a[1]), z) != 0 or w.get_block(x, int(a[1]) + 1, z) != 0: bad.append("%s is in a wall" % t.id)
			if w.get_block(x, int(a[1]) - 1, z) == 0: bad.append("%s hangs in the air" % t.id)
		for i in range(0, 900, 6):
			for who in AlienRound.everybody():
				who.go(float(i))
				if Vector3(a[0], a[1], a[2]).distance_to(who.pos) < 1.5: bad.append("%s walks into %s" % [who.id, t.id])
		if not spots.has("museum:" + t.id): bad.append(t.id + " is missing")
	ok("every stand is on open floor and in nobody's way", bad.is_empty(), bad.slice(0, 6))
	for e in Museum.pieces.values():
		if e.has("item") and not Data.items.has(e.item): bad.append(e.item)
		if e.has("fish") and not Fishes.by_id.has(e.fish): bad.append(e.fish)
		if e.has("photo") and not Data.animal_by_id.has(e.photo): bad.append(e.photo)
	ok("everything the museum wants exists", bad.is_empty(), bad)
	var at: Array = Museum.stands.stones.at
	var gus := alone("Gus", 9, [at[0], at[1], at[2] - 3.0])
	put(gus, b, [at[0], at[1], at[2] - 3.0])
	m.act(gus, "museum_give", ["diamond"])
	ok("nothing comes of empty hands", m.given.is_empty())
	s.give(gus, "diamond", 3)
	put(gus, b, [at[0], at[1], at[2] - 60.0])
	m.act(gus, "museum_give", ["diamond"])
	ok("and nothing from far away", m.given.is_empty())
	put(gus, b, [at[0], at[1], at[2] - 3.0])
	var had: int = gus.credits
	m.act(gus, "museum_give", ["diamond"])
	m.act(gus, "museum_give", ["diamond"])
	ok("the first piece pays once and keeps the name", m.given.diamond.by == "Gus" and gus.credits - had == 30 and Game.count_of(gus.inv, "diamond") == 2, gus.credits - had)
	ok("one sees it on the stand", spots["museum:stones"].kind == "stand:stones:100000")
	var hal := player("Hal", 10)
	put(hal, b, gus.pos)
	s.give(hal, "diamond", 1)
	had = hal.credits
	m.act(hal, "museum_give", ["diamond"])
	ok("the second gets half, the name stays", m.given.diamond.by == "Gus" and int(m.given.diamond.n) == 2 and hal.credits - had == 15)
	put(gus, b, Museum.stands.sea.at)
	m.act(gus, "museum_give", ["oarfish"])
	ok("no fish without having caught it", not m.given.has("oarfish"))
	s.part("fish").mine(gus).log["oarfish"] = [1, 400.0]
	m.act(gus, "museum_give", ["oarfish"])
	put(gus, b, Museum.stands.pictures.at)
	s.part("photo").mine(gus).guide["panda"] = 1
	m.act(gus, "museum_give", ["panda"])
	var blurred: bool = not m.given.has("panda")
	s.part("photo").mine(gus).guide["panda"] = 2
	m.act(gus, "museum_give", ["panda"])
	ok("fish and pictures count too, blurred ones do not", m.given.has("oarfish") and blurred and m.given.has("panda"))
	put(gus, b, gus.pos)
	gus.pos = Museum.stands.stones.at.duplicate()
	for e in Museum.stands.stones.pieces:
		s.give(gus, e.item, int(e.n))
		m.act(gus, "museum_give", [e.id])
	ok("a full stand is news for everybody", heard("Hal", "alert").any(func(d): return str(d).contains("complete")) and spots["museum:stones"].kind == "stand:stones:111111")
	var total := 0
	for e in Museum.pieces.values(): total += int(e.pay)
	ok("the whole museum pays less than two days of work", total < 1300, total)

## Quests of people in towns: one sends the player to another, and a town remembers whoever helps.
func folk() -> void:
	var q = s.part("quests")
	var al = s.part("aliens")
	var cleo := player("Cleo", 41)
	q.joined(cleo)
	var stand := func(id: String) -> void:
		var w: Dictionary = al.who(id)
		put(cleo, w.b, w.pos)
	var may := func(id: String) -> bool: return Quests.may(Quests.all[id], q.who(cleo))
	var town := "earth_riviera_town"
	stand.call(town + "/guide")
	q.act(cleo, "quests_take", ["t_riviera_town_2"])
	ok("nobody takes a quest from somebody who is not there", al.near(cleo, town + "/baker") or not q.running(cleo, "t_riviera_town_2"))
	stand.call(town + "/baker")
	q.act(cleo, "quests_take", ["t_riviera_town_2"])
	ok("the baker sends the player to the smith", q.running(cleo, "t_riviera_town_2"))
	var to := Quests.leads(Quests.all.t_riviera_town_2, Quests.all.t_riviera_town_2.goals[0])
	ok("the way there has the name of the smith", to.get("person", "") == town + "/smith" and to.name.begins_with(Gossip.person(town + "/smith").name), str(to.get("name")))
	s.give(cleo, "sunbread", 2)
	stand.call(town + "/smith")
	q.act(cleo, "quests_give", ["t_riviera_town_2"])
	ok("the smith takes the bread", Game.count_of(cleo.inv, "sunbread") == 0 and q.running(cleo, "t_riviera_town_2"))
	stand.call(town + "/baker")
	var had: int = cleo.credits
	q.act(cleo, "quests_end", ["t_riviera_town_2", -1])
	ok("the baker hears about it and pays", q.has_done(cleo, "t_riviera_town_2") and cleo.credits == had + 45)
	ok("the baker remembers it", Quests.known_in(town + "/scholar", al.mine(cleo).get("known", {})) == 4, str(al.mine(cleo).get("known")))
	ok("what is told to friends only stays with them", not may.call("t_riviera_town_3"))
	for id in ["guide", "smith", "fisher"]: al.remember(cleo, town + "/" + id, "", "", 4)
	ok("until the town knows the player", may.call("t_riviera_town_3") and not may.call("t_valle_florido_3"))
	# a word to pass on, in another town
	al.remember(cleo, "earth_north_village/smith", "", "", 4)
	al.remember(cleo, "earth_north_village/baker", "", "", 4)
	stand.call("earth_north_village/smith")
	q.act(cleo, "quests_take", ["t_north_village_3"])
	q.act(cleo, "quests_tell", ["t_north_village_3", 0])
	ok("a letter is only for the one it is for", q.mine(cleo).open.t_north_village_3.n[0] == 0)
	stand.call("earth_ski_town/tailor")
	q.act(cleo, "quests_tell", ["t_north_village_3", 0])
	ok("and there it is read", q.mine(cleo).open.t_north_village_3.n[0] == 1)
	# hidden places
	stand.call("oruna_first_landing/guide")
	q.act(cleo, "quests_take", ["t_first_landing_4"])
	s.did(cleo, "discover", "hidden:earth:3:100:100")
	ok("a hidden place on another world is not the one", not Quests.complete(Quests.all.t_first_landing_4, q.mine(cleo).open.t_first_landing_4.n))
	s.did(cleo, "discover", "hidden:oruna:3:100:100")
	ok("one on this world is", Quests.complete(Quests.all.t_first_landing_4, q.mine(cleo).open.t_first_landing_4.n))
