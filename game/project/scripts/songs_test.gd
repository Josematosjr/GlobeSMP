extends RefCounted
## Song stones (old_songs.gd), `-- --selftest songs`: every song has four clear notes of its own, and in every kind of hidden
## place that should have a stone there is room for one, on firm ground, where one can get to and away. Played: tools/test_songs.sh.

const EACH := 6

static func run(ok: Callable) -> void:
	var had := {}
	var bad := []
	for id in OldSongs.all():
		var l := OldSongs.phrase(id)
		var t := str(l)
		if had.has(t): bad.append("%s is %s" % [id, had[t]])
		had[t] = id
		if l.size() != 4 or l.any(func(n): return n < 0 or n >= Tunes.LEVELS) or l != OldSongs.phrase(id): bad.append(id)
		for i in 3: if absi(l[i] - l[i + 1]) < 2: bad.append("%s: notes too close" % id)
	ok.call("every song has four notes of its own", bad.is_empty(), "%d songs %s" % [had.size(), bad])
	for pl in Data.planets:
		if pl.get("hidden", []).is_empty(): continue
		var b: int = Data.planet_index[pl.id]
		var w := Data.make_world(pl.id)
		var by := {}
		for h in Hidden.near(b, w, 0, 0, 1 << 24): if OldSongs.PLACES.has(h.kind): by.get_or_add(h.key.get_slice(":", 2), []).append(h)
		var none := []
		var all := 0
		var slow := 0
		for n in by:
			var without := 0
			for i in mini(EACH, by[n].size()):
				var h: Dictionary = by[n][(i * 53) % by[n].size()]
				for cz in range((h.z - 40) >> 5, ((h.z + 40) >> 5) + 1): for cx in range((h.x - 40) >> 5, ((h.x + 40) >> 5) + 1): w.ensure(cx, cz)
				var t := Time.get_ticks_usec()
				var at := OldSongs.spot(w, h)
				slow = maxi(slow, Time.get_ticks_usec() - t)
				all += 1
				if at.is_empty() or at != OldSongs.spot(w, h): without += 1
			if without * 2 > mini(EACH, by[n].size()): none.append("%s %s: %d without" % [by[n][0].kind, by[n][0].key, without])
		ok.call("%s: there is room for its song stones" % pl.id, none.is_empty() and all > 0, "%d looked at, the longest search %.1f ms %s" % [all, slow / 1000.0, none])
	ok.call("a stone can be drawn for every world", OldSongs.COLORS.keys().all(func(id): return SpotArt.of("song:" + id)[0] is Mesh and SongArt.STONE.has(id)))
