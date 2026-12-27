class_name ArenaTest
extends RefCounted
## Checks of the arena that need no server, run with `-- --selftest arena`. A whole match: arenatest.gd.

static func run(ok: Callable) -> void:
	for k in Arena.KITS:
		var things: Array = k.inv.map(func(e): return e[0]) + ([k.off] if k.has("off") else [])
		ok.call("%s: everything they carry exists" % k.name, things.all(func(id): return Data.items.has(id)), str(things))
	var W: GDScript = load("res://scripts/server/round_arena.gd")
	var kinds := []
	for wave in W.WAVES + load("res://scripts/server/round_pit.gd").HOUSE: for e in wave: kinds.append(e[0])
	ok.call("everything that comes out of the gates exists", kinds.all(func(k): return Data.animals.any(func(a): return a.id == k)), "%d kinds" % kinds.size())
	ok.call("there are enough waves for the longest match", W.WAVES.size() >= W.LONG.values().max())
	_cups(ok)
	_ranks(ok)
	_pit(ok)
	var st := Stage.new(1)
	Arena.raise(st)
	var n := 0
	for k in st.cols: n += st.cols[k].size()
	ok.call("the colosseum is small enough to send", n < 45000, "%d blocks in %d columns" % [n, st.cols.size()])
	var bad := []
	for many in range(2, 9): for i in many:
		var p := Arena.start(i, many)
		if Vector2(p.x - 0.5, p.z - 0.5).length() > Arena.FLOOR - 1.0 or not _free(st, p): bad.append(p)
	for i in 4: if not _free(st, Arena.gate(i)): bad.append(Arena.gate(i))
	ok.call("everybody begins on free ground", bad.is_empty(), str(bad))
	# a match that is over must not hold up everybody else on the server
	var w := Data.make_world(Data.planets[Station.body()].id)
	var most := 0
	for round_ in 2:
		for k in st.cols: w.ensure(k.x, k.y)
		for full in [true, false]:
			var t := Time.get_ticks_usec()
			for k in st.cols:
				var d := PackedInt32Array()
				if full: for ix in st.cols[k]: d.append_array([ix, st.cols[k][ix]])
				w.set_edits(k.x, k.y, d)
			most = maxi(most, Time.get_ticks_usec() - t)
	var left := 0
	for k in st.cols: for ix in st.cols[k]: if w.get_block(k.x * 32 + (ix & 31), ix >> 10, k.y * 32 + ((ix >> 5) & 31)) != 0: left += 1
	ok.call("it is put up and cleared away at once", most < 400000, "%d ms at most" % (most / 1000))
	ok.call("and nothing of it stays", left == 0, "%d blocks" % left)

## The other place for the same match.
static func _pit(ok: Callable) -> void:
	var st := Stage.new(1)
	Pit.raise(st)
	var n := 0
	for k in st.cols: n += st.cols[k].size()
	ok.call("the Pit is small enough to send", n < 30000, "%d blocks in %d columns" % [n, st.cols.size()])
	var bad := []
	for many in range(2, 7): for i in many: if not _free(st, Pit.start(i, many)) or Pit.outside(Pit.start(i, many)): bad.append(Pit.start(i, many))
	for i in 4: if not _free(st, Pit.gate(i)): bad.append(Pit.gate(i))
	ok.call("everybody begins on free ground there too", bad.is_empty(), str(bad))
	for e in Pit.seats(): if not _seat(st, e[0]): bad.append(e)
	ok.call("and all who look on sit on something", bad.is_empty() and Pit.seats().size() > 200, "%d of %d don't, %s" % [bad.size(), Pit.seats().size(), str(bad.slice(0, 3))])
	for i in 10: if st.block(floori(Pit.watch(i).x), floori(Pit.watch(i).y), floori(Pit.watch(i).z)) != 0: bad.append(Pit.watch(i))
	ok.call("whoever watches is not in a wall", bad.is_empty(), str(bad))
	ok.call("everything that is thrown in exists and lasts a while, not for ever", Pit.THINGS.keys().all(func(id): return Data.items.has(id) and Pit.THINGS[id] <= 6))
	var W: GDScript = load("res://scripts/server/round_pit.gd")
	ok.call("the house has enough people", W.HOUSE.size() >= W.LONG.values().max() and W.HOUSE.all(func(l): return l.all(func(e): return Data.animal_by_id.has(e[0]))))
static func _seat(st: Stage, p: Vector3) -> bool: return st.block(floori(p.x), floori(p.y - 0.5), floori(p.z)) > 0 and st.block(floori(p.x), floori(p.y + 0.5), floori(p.z)) == 0

static func _cups(ok: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bad := []
	for many in range(3, 9): for game in 40:
		var c := Cup.new(range(many))
		var out := {} # those who leave in the middle
		var here := func(i): return not out.has(i)
		var fought := {}
		c.go_on(here)
		var n := 0
		while not c.over() and n < 20:
			n += 1
			var two := c.pair()
			if two.size() != 2 or two.any(func(i): return i < 0 or out.has(i) or c.places.has(i)): bad.append([many, two, out])
			for i in two: fought[i] = true
			if game % 2 and rng.randf() < 0.2: out[two[rng.randi() % 2]] = true
			else: c.win(two[rng.randi() % 2] if game else mini(two[0], two[1]))
			c.go_on(here)
		var l := c.places.values()
		l.sort()
		if l != range(1, many + 1) or n > many - 1 or (game % 2 == 0 and (n != many - 1 or fought.size() != many)): bad.append([many, c.places, n])
		if game == 0 and (c.places[0] != 1 or c.places[1] != 2): bad.append(["the best two don't meet at the end", c.card()])
	ok.call("a tournament of 3 to 8 always ends with one winner and a place for everybody", bad.is_empty(), str(bad.slice(0, 3)))

static func _ranks(ok: Callable) -> void:
	var one := func(_i, _j): return 1.0
	var a := {"rate": 1200.0, "games": 20, "place": 1}
	var b := {"rate": 1000.0, "games": 20, "place": 2}
	var few := Ranks.change([a, b], one)
	var big := Ranks.change([a.merged({"place": 2}, true), b.merged({"place": 1}, true)], one)
	ok.call("beating somebody weaker is worth less than beating somebody stronger", few[0] > 0.0 and few[0] < big[1] and is_equal_approx(few[0], -few[1]), "%s %s" % [few, big])
	ok.call("meeting the same one all day is worth nothing", Ranks.change([a, b], func(_i, _j): return 0.0) == [0.0, 0.0])
	var eight := range(8).map(func(i): return {"rate": 1000.0, "games": 20, "place": i + 1})
	ok.call("a match of eight moves nobody absurdly far", absf(Ranks.change(eight, one)[0]) < 40.0, str(Ranks.change(eight, one)))
	ok.call("equals are found at once, others after a while", Ranks.fits(1000, 1060, 0) and not Ranks.fits(1000, 1300, 5) and Ranks.fits(1000, 1300, 20))

static func _free(st: Stage, p: Vector3) -> bool:
	return st.block(floori(p.x), 1, floori(p.z)) == 0 and st.block(floori(p.x), 2, floori(p.z)) == 0 and st.block(floori(p.x), 0, floori(p.z)) > 0
