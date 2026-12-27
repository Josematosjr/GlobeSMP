class_name FortTest
extends RefCounted
## Checks of fortresses that need no server, run with `-- --selftest fort`. A whole siege: forttest.gd.

static func run(ok: Callable) -> void:
	var t := Time.get_ticks_usec()
	var g := FortGround.new()
	g.source = Fort.keep
	var steps := 1
	var worst := 0
	while true:
		var t2 := Time.get_ticks_usec()
		var done := g.work(2000)
		worst = maxi(worst, Time.get_ticks_usec() - t2)
		if done: break
		steps += 1
	print("   Ember Keep read and looked over in %d ms, %d steps, the longest %d us" % [(Time.get_ticks_usec() - t) / 1000, steps, worst])
	ok.call("there is a way into Ember Keep without digging", g.made.is_empty() and g.way.size() > 30, "%d steps, landing %s" % [g.way.size(), g.landing])
	ok.call("and it leads to the banner step by step", _walks(g), str(g.way.slice(0, 5)))
	ok.call("the guns have a wall to open", not g.gap.is_empty(), "%d blocks, first %s" % [g.gap.size(), g.gap_at])
	ok.call("defenders have places to come back to", g.around(8, 22).size() > 30 and g.around(8, 22).all(func(c): return g.stands(FortGround.cell(c.x, c.y, c.z))), str(g.around(8, 22).size()))
	var n := _stage(ok, g, "Ember Keep")
	print("   %d blocks on the stage" % n)
	_places(ok)
	_rules(ok)

## Can one really go along it: never more than one up, nothing in the way?
static func _walks(g: FortGround) -> bool:
	if g.way.is_empty() or g.way[-1] != Vector3i(0, 1, 0): return false
	for i in g.way.size() - 1:
		var a: Vector3i = g.way[i]
		var b: Vector3i = g.way[i + 1]
		if i == 0 and FortGround._kind[g.block(a.x, a.y - 1, a.z)] == FortGround.WET: continue # they step off the gangway into the water
		if absi(a.x - b.x) + absi(a.z - b.z) > 1 or b.y - a.y > 1 or not g.stands(FortGround.cell(b.x, b.y, b.z)): return false
	return true

static func _stage(ok: Callable, g: FortGround, what: String) -> int:
	var st := Stage.new(1)
	var t := Time.get_ticks_usec()
	g.build(st)
	Fort.ship(st, g)
	print("   %s put up in %d ms" % [what, (Time.get_ticks_usec() - t) / 1000])
	var n := 0
	for k in st.cols: n += st.cols[k].size()
	ok.call("%s is small enough to send" % what, n < 60000, "%d blocks in %d columns" % [n, st.cols.size()])
	var bad := []
	for i in 12:
		var p := Fort.begins(g.landing, g.out, i)
		if FortGround._kind[st.block(floori(p.x), floori(p.y - 1), floori(p.z))] != 1 or st.block(floori(p.x), floori(p.y), floori(p.z)) != 0 or not Fort.on_deck(g.landing, g.out, p): bad.append(p)
	ok.call("attackers begin on the deck of their ship", bad.is_empty(), str(bad))
	bad = []
	for c in g.way: if FortGround.within(c.x, c.z) and FortGround._kind[st.block(c.x, c.y, c.z)] == 1: bad.append(c)
	ok.call("and nothing stands in the way of %s" % what, bad.is_empty(), str(bad))
	return n

## Banners in all sorts of odd places: a meadow, a sealed vault, a tower without a door, a pole in the air, the sea.
static func _places(ok: Callable) -> void:
	var grass := Data.bid("grass_block")
	var steel := Data.bid("steel_block")
	var water := Data.bid("water")
	var door := Pieces.num("iron_door", 0, 0)
	var door2 := Pieces.num("iron_door", 0, 1)
	var list := {
		"a meadow": func(_x, y, _z): return grass if y <= 0 else 0,
		"a sealed vault": func(x, y, z): return grass if y <= 6 and y != 0 and not (maxi(absi(x), absi(z)) < 3 and y in [1, 2, 3]) else (steel if y == 0 else 0),
		"a tower without a door": func(x, y, z): return grass if y <= 0 else (steel if maxi(absi(x), absi(z)) in [3, 4] and y < 20 or maxi(absi(x), absi(z)) < 4 and y == 20 else 0),
		"a banner high in the air": func(x, y, z): return steel if y == 0 and maxi(absi(x), absi(z)) < 2 else (grass if y == -12 else 0),
		"a small island": func(x, y, z): return grass if y <= 0 and x * x + z * z < 80 else (water if y <= -1 and y > -8 else (grass if y <= -8 else 0)),
		"a house with a closed door": func(x, y, z): return grass if y <= 0 else (0 if maxi(absi(x), absi(z)) < 4 or y > 5 or maxi(absi(x), absi(z)) > 4 else ((door if y == 1 else door2) if x == 0 and z == 4 and y < 3 else steel)),
	}
	for k in list:
		var g := FortGround.new()
		g.source = list[k]
		while not g.work(100000): pass
		ok.call("the banner in %s can be reached" % k, _walks(g), "%d steps, dug %d, landing %s" % [g.way.size(), g.made.size(), g.landing])
		if "door" in k and "closed" in k: ok.call("where there is a door nobody digs", g.made.is_empty())
		var at := Fort.begins(g.landing, g.out, 3) # one that walks by itself, from the ship
		var steps := 0
		while steps < 200:
			var q := g.ahead(at, 2)
			if q.is_empty(): break
			var to := Vector3(q[0], q[1], q[2])
			at = at.move_toward(to, 1.0)
			steps += 1
		ok.call("a raider finds the banner of %s" % k, Fort.near_banner(at), "%s after %d steps" % [at, steps])
		_stage(ok, g, k)

static func _rules(ok: Callable) -> void:
	var h := 0.0
	var sec := 0.0
	while h < Fort.HOLD and sec < 60.0:
		h = Fort.struggle(h, 1, 0, 0.2)
		sec += 0.2
	ok.call("one attacker needs twenty seconds at the banner", absf(sec - Fort.HOLD) < 0.5, str(sec))
	ok.call("nobody gets on while both stand there", Fort.struggle(7.0, 3, 1, 1.0) == 7.0)
	h = 15.0
	for i in 200: h = Fort.struggle(h, 0, 2, 0.2)
	ok.call("what was reached in steps stays", absf(h - Fort.HOLD * 2 / 3) < 0.1, str(h))
	ok.call("everything the fighters of a siege are exists", (Fort.GUARDS + Fort.RAIDERS).all(func(k): return Data.animal_by_id.has(k)))
	ok.call("titles grow with what a nation did", Fort.title({}) == "Untested" and Fort.title({"held": 2, "taken": 1}) == "Watchful" and Fort.left({"held": 1}) == 2)
