extends SceneTree
## Draws the bare land around points, to choose where a place should stand.
## godot --headless --path project -s ../tools/site.gd -- <out folder> <blocks per pixel> [bare] <name:planet:lat:lon> ...
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var D := root.get_node("Data")
	var a := OS.get_cmdline_user_args()
	var step := int(a[1])
	var worlds := {}
	if "bare" in a: for p in D.places: for q in D.places[p]: D.places_off[q.id] = true
	for s in a.slice(2):
		var q := s.split(":")
		if q.size() < 4: continue
		if not worlds.has(q[1]): worlds[q[1]] = D.make_world(q[1])
		var w = worlds[q[1]]
		var p: Dictionary = D.planets[D.planet_index[q[1]]]
		var cx := int((float(q[3]) + 180) / 360 * p.width)
		var cz := int((90 - float(q[2])) / 180 * p.depth)
		var n := 256
		var im := Image.create(n * 2, n * 2, false, Image.FORMAT_RGB8)
		var lo := 999.0
		var hi := 0.0
		var bio := {}
		var hs := PackedFloat32Array()
		for z in n: for x in n:
			var h: float = w.height(cx + (x - n / 2) * step, cz + (z - n / 2) * step)
			hs.append(h)
			lo = minf(lo, h); hi = maxf(hi, h)
		for z in n: for x in n:
			var h := hs[z * n + x]
			var c: Color
			if h < 96: c = Color(0.1, 0.25, 0.5).lerp(Color(0.35, 0.65, 0.9), clampf((h - 60) / 36, 0, 1))
			else:
				if x % 16 == 0 and z % 16 == 0:
					var b: String = D.biome_info(q[1], w.biome(cx + (x - n / 2) * step, cz + (z - n / 2) * step)).get("id", "?")
					bio[b] = bio.get(b, 0) + 1
				c = Color(0.35, 0.6, 0.3).lerp(Color(0.75, 0.6, 0.4), clampf((h - 100) / 40, 0, 1)).lerp(Color.WHITE, clampf((h - 140) / 90, 0, 1))
				if x > 0: c = c.darkened(clampf((hs[z * n + x] - hs[z * n + x - 1]) * 0.12, 0, 0.6))
			if x == n / 2 or z == n / 2: c = c.lerp(Color.RED, 0.5)
			im.fill_rect(Rect2i(x * 2, z * 2, 2, 2), c)
		im.save_png("%s/%s.png" % [a[0], q[0]])
		var near := 1e9
		var ss: PackedInt32Array = D.sites[q[1]]
		for i in range(0, ss.size(), 2): near = minf(near, Vector2(ss[i] - cx, ss[i + 1] - cz).length())
		print("%s x %d z %d ground %d, %d to %d, crash site %d away, %s" % [q[0], cx, cz, w.height(cx, cz), lo, hi, near, bio])
	quit()
