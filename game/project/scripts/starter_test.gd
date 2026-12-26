class_name StarterTest
## Everything the tutorial needs must be within a short walk of every crash site, and count for its steps.
## `-- --selftest starter [--planet earth] [--all]`

const REACH := 50
const NEED := {"wood": 16, "rock": 24, "coal": 10, "iron": 14, "copper": 12} ## items: twice what one player needs for the Wren, its tools and its fuel

## Item kinds each block gives, for the five materials: {block number: [kind, how many]}
static func gives() -> Dictionary:
	var out := {}
	for b in Data.blocks:
		if not b.get("solid", false): continue
		for d in b.get("drops", []):
			if float(d.get("chance", 1)) < 1: continue
			var k := ""
			if Data.matches("#logs", d.item): k = "wood"
			elif Data.matches("#cobble", d.item): k = "rock"
			elif Data.matches("#coal", d.item): k = "coal"
			elif d.item == "raw_iron": k = "iron"
			elif d.item == "raw_copper": k = "copper"
			if k != "": out[b.num] = [k, int(d.count)]
	return out

static func run(ok: Callable, planet: String) -> void:
	var g := gives()
	var ids := PackedInt32Array(g.keys())
	for pid in (["earth", "oruna"] if planet == "" else [planet]):
		var w := Data.make_world(pid)
		var s: PackedInt32Array = Data.sites[pid]
		var bad := []
		var least := {}
		var took := 0
		for i in range(0, s.size(), 2):
			for cz in range((s[i + 1] - REACH - 8) >> 5, ((s[i + 1] + REACH + 8) >> 5) + 1): for cx in range((s[i] - REACH - 8) >> 5, ((s[i] + REACH + 8) >> 5) + 1): w.ensure(cx, cz)
			var y := maxi(w.top_y(s[i] + 3, s[i + 1]), int(Space.SEA)) + 1.0
			var t := Time.get_ticks_usec()
			var f := w.forage(s[i] + 3.5, y, s[i + 1] + 0.5, REACH, ids)
			took = maxi(took, Time.get_ticks_usec() - t)
			var have := {"wood": 0, "rock": 0, "coal": 0, "iron": 0, "copper": 0}
			for k in range(0, f.size(), 4): have[g[f[k + 3]][0]] += g[f[k + 3]][1]
			var lack := []
			for k in NEED:
				least[k] = mini(least.get(k, 9999), have[k])
				if have[k] < NEED[k]: lack.append("%s %d of %d" % [k, have[k], NEED[k]])
			if not lack.is_empty(): bad.append("%d in %s: %s" % [i / 2 + 1, Data.biome_info(pid, w.biome(s[i], s[i + 1])).get("id", "?"), ", ".join(lack)])
			var l := w.loaded_columns()
			for c in range(0, l.size(), 2): w.unload(l[c], l[c + 1], false)
		for b in bad: print("      site ", b)
		ok.call("%s: all %d crash sites have what the tutorial needs within %d blocks" % [pid, s.size() / 2, REACH], bad.is_empty(), "%d without, the poorest site has %s" % [bad.size(), least])
