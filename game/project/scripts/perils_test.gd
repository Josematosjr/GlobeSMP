extends RefCounted
## Dangers of the land (perils.gd), `-- --selftest perils`: every landscape in the list exists and has some, both sides find the
## same ones, none is in a town, a monument or at a crash site, each warns before it bursts. Played: tools/test_perils.sh.

static func run(ok: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for id in Perils.data().lands:
		var b: int = Data.planet_index[id]
		var pl: Dictionary = Data.planets[b]
		var names: Array = pl.biomes.map(func(q): return q.id)
		var bad: Array = Perils.data().lands[id].keys().filter(func(q): return q not in names or not Perils.data().kinds.has(Perils.data().lands[id][q]))
		var w := Data.make_world(id)
		var other := Data.make_world(id)
		var had := {}
		var all := 0
		var shut := 0
		var looked := 0
		for i in 24000:
			var q := Perils.in_square(b, w, rng.randi_range(0, int(pl.width) / Perils.EVERY - 1), rng.randi_range(1, int(pl.depth) / Perils.EVERY - 2))
			if q.is_empty(): continue
			all += 1
			had[pl.biomes[w.biome(floori(q.x), floori(q.z))].id] = true
			if all % 40: continue
			if Perils.in_square(b, other, floori(q.x / Perils.EVERY), floori(q.z / Perils.EVERY)) != q: bad.append("%s is not the same for everybody" % str(q))
			if Places.no_claim(b, floori(q.x), floori(q.z)) != "": bad.append("%s is in a protected place" % str(q))
			if looked >= 25: continue
			looked += 1
			w.ensure(floori(q.x) >> 5, floori(q.z) >> 5)
			if not Perils.open(w, q): shut += 1
		var none: Array = Perils.data().lands[id].keys().filter(func(q): return not had.has(q))
		if none.size() * 3 > Perils.data().lands[id].size(): bad.append("too few in " + str(none))
		if shut * 3 > looked: bad.append("%d of %d stand in something" % [shut, looked])
		ok.call("%s: its dangers are where they should be" % id, bad.is_empty() and all > 0, "%d in 24,000 squares, %d of %d shut, not met in %s %s" % [all, shut, looked, none, bad.slice(0, 4)])
	var wrong := []
	for k in Perils.data().kinds:
		var q := {"kind": k, "shift": 3.0, "turn": 1.0, "x": 0.5, "y": 0.0, "z": 0.5}
		var seen := []
		for i in 1000:
			var st: String = Perils.stage(q, i * 0.1)[0]
			if seen.is_empty() or seen[-1] != st: seen.append(st)
		for i in range(1, seen.size()): if seen[i] == "on" and seen[i - 1] != "warn": wrong.append(k)
		if "on" not in seen or float(Perils.kind(k).warn) < 3.0 or Perils.reaches(q, Vector3(0, 0, float(Perils.kind(k).r) + 1.0).rotated(Vector3.UP, 1.0)) or not SpotArt.of("peril:" + k)[0] is Mesh: wrong.append(k)
	ok.call("each one warns for three seconds before it bursts", wrong.is_empty(), str(wrong))
