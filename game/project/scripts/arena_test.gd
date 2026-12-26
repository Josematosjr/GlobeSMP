class_name ArenaTest
extends RefCounted
## Checks of the arena that need no server, run with `-- --selftest arena`. A whole match: arenatest.gd.

static func run(ok: Callable) -> void:
	for k in Arena.KITS:
		var things: Array = k.inv.map(func(e): return e[0]) + ([k.off] if k.has("off") else [])
		ok.call("%s: everything they carry exists" % k.name, things.all(func(id): return Data.items.has(id)), str(things))
	var W: GDScript = load("res://scripts/server/round_arena.gd")
	var kinds := []
	for wave in W.WAVES: for e in wave: kinds.append(e[0])
	ok.call("everything that comes out of the gates exists", kinds.all(func(k): return Data.creatures.has(k)), str(kinds.filter(func(k): return not Data.creatures.has(k))))
	ok.call("there are enough waves for the longest match", W.WAVES.size() >= W.LONG.values().max())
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

static func _free(st: Stage, p: Vector3) -> bool:
	return st.block(floori(p.x), 1, floori(p.z)) == 0 and st.block(floori(p.x), 2, floori(p.z)) == 0 and st.block(floori(p.x), 0, floori(p.z)) > 0
