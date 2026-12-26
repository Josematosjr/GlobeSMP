extends RefCounted
## Checks hidden places, run with `-- --selftest hidden [--planet luna]`: every kind of hidden place on every world. Its chest is there, stands free on firm ground, and
## whoever gets to it can also walk away again; names and keys fit; the land is the same from every side.

const EACH := 5 ## places of every entry

static func run(ok: Callable) -> void:
	var only: String = preload("res://scripts/main.gd").arg("--planet")
	var loot := Loot.new(null)
	var lost := 0
	for i in 200: if loot.roll("earth", "wild", "vault", "ship_bell").filter(func(q): return q != null and q[0] == "ship_bell").size() != 1: lost += 1
	ok.call("a keepsake lies in every first opened chest", lost == 0, "%d of 200 without" % lost)
	for pl in Data.planets:
		if only != "" and pl.id != only: continue
		var kinds: Array = pl.get("hidden", [])
		if kinds.is_empty(): continue
		var left := kinds.map(func(k): return k.get("people", "")).filter(func(q): return q != "" and not Hidden.relics().has(q))
		ok.call("%s: every people left a keepsake" % pl.id, left.is_empty(), str(left))
		var w: GlobeWorld = Data.make_world(pl.id)
		var b: int = Data.planet_index[pl.id]
		var by := {}
		for h in Hidden.near(b, w, 0, 0, 1 << 24):
			var n := int(h.key.get_slice(":", 2))
			if not by.has(n): by[n] = []
			by[n].append(h)
		var tried := 0
		var bad := []
		var shut := [] # a rare cave may cut a path; nothing here is protected, so people can dig
		for n in kinds.size():
			var l: Array = by.get(n, [])
			if l.is_empty(): bad.append("%s: nowhere a place for %s %d" % [pl.id, kinds[n].kind, n])
			for i in mini(EACH, l.size()):
				var h: Dictionary = l[(i * 37) % l.size()]
				tried += 1
				for cz in range((h.z - 64) >> 5, ((h.z + 64) >> 5) + 1):
					for cx in range((h.x - 64) >> 5, ((h.x + 64) >> 5) + 1): w.ensure(cx, cz)
				var near := Hidden.near(b, w, h.x, h.z, 8)
				if near.is_empty() or near[0].key != h.key: bad.append("%s is not found at its own spot" % h.key)
				if h.title == "" or "%" in h.title or h.text == "": bad.append("%s has no name" % h.key)
				if kinds[n].get("box") == null: continue
				var box := Data.bid(kinds[n].box)
				var at := []
				for z in range(h.z - 40, h.z + 41):
					for x in range(h.x - 40, h.x + 41):
						for y in range(maxi(6, h.y - 70), mini(250, h.y + 70)):
							if w.get_block(x, y, z) == box: at.append(Vector3i(x, y, z))
				if at.size() != 1:
					bad.append("%s %s: %d chests" % [h.kind, h.key, at.size()])
					continue
				var c: Vector3i = at[0]
				if not Data.blocks[w.get_block(c.x, c.y - 1, c.z)].solid: bad.append("%s %s: the chest hangs in the air" % [h.kind, h.key])
				if Hidden.relic(Hidden.around(b, w, c.x, c.z)) != Hidden.relics().get(kinds[n].get("people", ""), ""): bad.append("%s %s: not what these people left" % [h.kind, h.key])
				var free := 0
				var out := false
				for d in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
					var q: Vector3i = c + d
					if Data.blocks[maxi(0, w.get_block(q.x, q.y, q.z))].solid or Data.blocks[maxi(0, w.get_block(q.x, q.y + 1, q.z))].solid: continue
					free += 1
					out = out or w.pocket(q.x + 0.5, q.y, q.z + 0.5, 6000) == 0
				if free == 0: bad.append("%s %s: nobody can get to the chest" % [h.kind, h.key])
				elif not out: shut.append("%s %s: no way out from the chest" % [h.kind, h.key])
				if h.has("y") and w.has_method("unload"):
					for cz in range((h.z - 64) >> 5, ((h.z + 64) >> 5) + 1):
						for cx in range((h.x - 64) >> 5, ((h.x + 64) >> 5) + 1): w.unload(cx, cz, true)
		if shut.size() * 20 > tried: bad.append_array(shut)
		for t in bad: print("      ", t)
		ok.call("%s: hidden places can be reached and left" % pl.id, bad.is_empty(), "%d of them, %d looked at, %d bad, %d shut in" % [by.values().reduce(func(a, q): return a + q.size(), 0), tried, bad.size(), shut.size()])
