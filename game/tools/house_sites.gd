extends SceneTree
## Finds level ground for the houses of design/places (offices, salons, restaurants): beside a town, or out in the land.
## godot --headless --path project -s ../tools/house_sites.gd -- <wishes.json> <out.json>
## wishes: [{"id", "world", "by": id of a town} or {"id", "world", "lat", "lon"}, "r": half of what it needs]. Those already in out.json stay where they are.
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var D := root.get_node("Data")
	var a := OS.get_cmdline_user_args()
	var wishes: Array = JSON.parse_string(FileAccess.get_file_as_string(a[0]))
	var out: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a[1])) if FileAccess.file_exists(a[1]) else {}
	var worlds := {}
	for q in wishes:
		if out.has(q.id): continue
		if not worlds.has(q.world): worlds[q.world] = D.make_world(q.world)
		var w = worlds[q.world]
		var pl: Dictionary = D.planets[D.planet_index[q.world]]
		var r := float(q.get("r", 26))
		var near := [] # what may be in the way
		for p in D.places[q.world]: if p.get("kind", "") != "region": near.append([p.id, p.x, p.z, float(p.r)])
		for id in out: if out[id].world == q.world: near.append([id, out[id].x, out[id].z, float(out[id].r)])
		var town := {}
		for p in D.places[q.world]: if p.id == q.get("by", ""): town = p
		var c := Vector2(town.x, town.z) if town.size() else Vector2((float(q.lon) + 180) / 360 * pl.width, (90 - float(q.lat)) / 180 * pl.depth)
		var best := []
		var from := float(town.r) + r + 1.0 if town.size() else 0.0
		var till := from + 60.0 if town.size() else 2400.0
		var d := from
		while d <= till:
			var n := maxi(1, int(TAU * d / (9.0 if town.size() else 60.0)))
			for i in n:
				var t := TAU * i / n
				var x := posmod(int(c.x + cos(t) * d), int(pl.width)); var z := int(c.y + sin(t) * d)
				if z < 100 or z > pl.depth - 100: continue
				var free := true
				for o in near:
					var gap: float = Vector2(wrapf(o[1] - x, -pl.width * 0.5, pl.width * 0.5), o[2] - z).length() - o[3] - r
					var kin: bool = town.size() and (o[0] == town.id or out.has(o[0]) and out[o[0]].get("by", "") == town.id)
					if gap < (1.0 if kin else 33.0): free = false; break
				if not free: continue
				var s: PackedInt32Array = D.sites.get(q.world, PackedInt32Array())
				for k in range(0, s.size(), 2): if Vector2(wrapf(s[k] - x, -pl.width * 0.5, pl.width * 0.5), s[k + 1] - z).length() < r + 162: free = false; break
				if not free: continue
				var lo := 999.0; var hi := 0.0
				for gz in range(-24, 25, 6): for gx in range(-24, 25, 6):
					var h: float = w.height(posmod(x + gx, int(pl.width)), z + gz)
					lo = minf(lo, h); hi = maxf(hi, h)
					if hi - lo > 34: break
				if pl.get("liquid") and lo < 97.0 or lo < 6.0 or hi - lo > 34: continue
				var cost := (hi - lo) * 3.0 + (d - from) * (0.35 if town.size() else 0.004)
				if best.is_empty() or cost < best[0]: best = [cost, x, z, lo, hi, d, t]
			d += 7.0 if town.size() else 70.0
			if not town.size() and best.size() and best[0] < 9.0: break
		if best.is_empty(): print(q.id, ": nothing"); continue
		var b: Dictionary = D.biome_info(q.world, w.biome(best[1], best[2]))
		# the door looks at the town, or south
		var dx := cos(best[6]) * -1.0; var dz := sin(best[6]) * -1.0
		var turn := 0 if town.is_empty() else (0 if dz > 0 else 2) if absf(dz) >= absf(dx) else 1 if dx > 0 else 3
		out[q.id] = {"world": q.world, "x": best[1], "z": best[2], "r": r, "turn": turn, "biome": b.get("id", "")}
		if town.size(): out[q.id].by = q.by
		print("%s: %d %d, ground %d to %d, %d from the middle, %s, turn %d" % [q.id, best[1], best[2], best[3], best[4], best[5], b.get("id", "?"), turn])
	var f := FileAccess.open(a[1], FileAccess.WRITE)
	f.store_string("{\n" + ",\n".join(out.keys().map(func(k): return '"%s":%s' % [k, JSON.stringify(out[k])])) + "\n}\n")
	quit()
