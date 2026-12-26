class_name RocksTest
extends RefCounted
## Asteroid belts: does everything in them exist, can one land, and does each belt have its own kinds and its own number of rocks?

static func run(ok: Callable) -> void:
	var counts := {}
	var all := {}
	var no := ""
	for p in Data.planets:
		if p.kind != "belt": continue
		var mine := {}
		for k in p.rocks.kinds:
			for id in [k.rock, k.vein, k.crust] + ([k.gem] if k.has("gem") else []) + k.ores.map(func(o): return o[0]):
				if Data.bid(id) <= 0: no += " " + id
			for o in k.ores: mine[o[0]] = true
		all[p.id] = mine
		var w := Data.make_world(p.id)
		var r := w.rocks()
		counts[p.id] = r.size() / 7
		ok.call("%s: the same rocks every time" % p.name, Data.make_world(p.id).rocks() == r)
		# the largest rocks with a level top: a ship fits, and there is ore in them
		var tops := []
		for i in range(0, r.size(), 7): if r[i + 5] > 0.0: tops.append(i)
		tops.sort_custom(func(x, y): return r[x + 3] > r[y + 3])
		for i in tops.slice(0, 3): print("   large: ", p.rocks.kinds[int(r[i + 4])].name, " ", Vector4(r[i], r[i + 5], r[i + 2], r[i + 3]))
		var flat := 0
		var tried := 0
		var found := {}
		var t0 := Time.get_ticks_usec()
		var columns := 0
		for i in tops.slice(0, 6):
			tried += 1
			var rad: float = r[i + 3]
			for cz in range(int(r[i + 2] - rad) >> 5, (int(r[i + 2] + rad) >> 5) + 1): for cx in range(int(r[i] - rad) >> 5, (int(r[i] + rad) >> 5) + 1):
				w.ensure(cx, cz)
				columns += 1
			if not Ships.find_spot(w, p, r[i], r[i + 2], "ship_heron", 0.0, rad * 0.6).is_empty(): flat += 1
			for y in range(maxi(1, int(r[i + 1] - rad)), mini(254, int(r[i + 1] + rad))): for z in range(int(r[i + 2] - rad), int(r[i + 2] + rad), 2): for x in range(int(r[i] - rad), int(r[i] + rad), 2):
				var b := w.get_block(x, y, z)
				if b > 0: found[Data.blocks[b].id] = found.get(Data.blocks[b].id, 0) + 1
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		print("%s: %d rocks, %d with a level top, %d of %d hold a Heron, %d columns read in %.0f ms" % [p.name, counts[p.id], tops.size(), flat, tried, columns, ms])
		print("   ", found)
		ok.call("%s: a ship can land on its large rocks (%d of %d)" % [p.name, flat, tried], tried > 0 and flat >= tried - 1)
		var ores := 0
		var stuff := 0
		for id in found:
			stuff += found[id]
			if mine.has(id): ores += found[id]
		ok.call("%s: ore in its rocks (%.1f%%)" % [p.name, 100.0 * ores / maxi(1, stuff)], ores > stuff * 0.02 and ores < stuff * 0.3)
		# drifted on, it is another one
		Data.turns[p.id] = 1
		ok.call("%s: other rocks after it drifted on" % p.name, Data.make_world(p.id).rocks() != r)
		Data.turns.erase(p.id)
	ok.call("every block of the belts exists" + no, no == "")
	ok.call("five belts, and not the same number of rocks in each %s" % counts, counts.size() == 5 and counts.values().max() > counts.values().min() * 2)
	var pairs := 0
	for a in all: for b in all: if a < b and all[a].keys().filter(func(o): return not all[b].has(o)).size() < 2: pairs += 1
	ok.call("each belt has ores the others don't", pairs == 0)
	for p in Data.planets:
		if p.kind != "belt": continue
		for q in Data.planets:
			if q.id != p.id: ok.call("%s keeps away from %s" % [p.name, q.name], Space.dist(Space.POS[p.id], Space.POS[q.id]) > Space.size(p) + Space.size(q) + Space.TOP + 4000.0) if Space.dist(Space.POS[p.id], Space.POS[q.id]) <= Space.size(p) + Space.size(q) + Space.TOP + 4000.0 else null
