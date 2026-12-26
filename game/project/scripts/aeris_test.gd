class_name AerisTest
extends RefCounted
## Checks the islands of Aeris. Run with `-- --selftest aeris`; `--sheet <file.png>` also draws a map of a small part of it,
## `--orbit <file.png>` the picture from space that the launcher comes with (saved there as launcher/src/ui/worlds/aeris.webp).

const X := 40000
const Z := 40000

static func run(ok: Callable) -> void:
	var w: GlobeWorld = Data.make_world("aeris")
	var Main := preload("res://scripts/main.gd")
	var sheet: String = Main.arg("--sheet")
	if sheet != "": draw(w, sheet)
	var orbit: String = Main.arg("--orbit")
	if orbit != "": FileAccess.open(orbit, FileAccess.WRITE).store_buffer(NightLights.ground_png(w.sky_image(NightLights.W, NightLights.H)))
	var at: String = Main.arg("--whales")
	if at != "": whales(w, float(at.get_slice(",", 0)), float(at.get_slice(",", 1)))
	land(w, ok)
	life(w, ok)

static func land(w: GlobeWorld, ok: Callable) -> void:
	var pl := Space.planet("aeris")
	var n := 0
	var isle := 0
	var tall := 0.0
	var seen := {}
	for j in 160: for i in 160: # a square of 5120 blocks
		var x := X + i * 32
		var z := Z + j * 32
		var h := w.height(x, z)
		n += 1
		if h > 95.0:
			isle += 1
			tall = maxf(tall, h)
			seen[Data.biome_info("aeris", w.biome_at(x, z, h)).id] = true
		seen[Data.biome_info("aeris", w.biome_at(x, z, 30.0)).id] = true
	var share := float(isle) / n
	ok.call("there is land in the sky, and more sky than land", share > 0.08 and share < 0.45, "%.0f%%" % (share * 100.0))
	ok.call("islands end below the top of the world", tall < 245.0, str(tall))
	ok.call("every landscape is found within a short flight", pl.biomes.all(func(b): return seen.has(b.id)), str(seen.keys()))
	var edge := 0.0
	for i in 200: edge = maxf(edge, absf(w.height(int(pl.width) - 1, 1000 + i * 397) - w.height(int(pl.width), 1000 + i * 397)) if w.height(int(pl.width), 1000 + i * 397) > 95.0 and w.height(int(pl.width) - 1, 1000 + i * 397) > 95.0 else 0.0)
	ok.call("the world goes on where it closes", edge < 24.0, str(edge))
	var up := w.sky_vents(X + 2800, Z + 200, 900.0)
	var good := up.size() > 0
	for i in range(0, up.size(), 4): good = good and up[i + 1] < 72 and up[i + 3] > 100
	ok.call("rising wind starts on the storm ground and ends above the clouds", good, "%d within 900 blocks" % (up.size() / 4))
	# what is dug for here is really there. The first cells of the count are blocks of one patch of 8 by 8 columns
	var count := {}
	var deep := 999.0
	for q in [[42816, 40096], [47328, 40256], [46976, 40160], [40064, 40032]]:
		for cz in range(-2, 2): for cx in range(-2, 2): w.ensure(floori(q[0] / 32.0) + cx, floori(q[1] / 32.0) + cz)
		deep = minf(deep, w.floor_y(q[0], 70, q[1]))
		for z in range(-60, 60, 2): for x in range(-60, 60, 2): for y in range(6, 236, 2):
			var b := w.get_block(q[0] + x, y, q[1] + z)
			if b > 0: count[b] = count.get(b, 0) + 1
	print("found  ", count.keys().filter(func(b): return "ore" in Data.blocks[b].id).map(func(b): return [Data.blocks[b].id, count[b]]))
	for id in ["liftstone", "stormglass", "aerolith_iron_ore", "aerolith_coal_ore", "storm_titanium_ore"]: ok.call("there is %s to dig" % id, count.get(Data.bid(id), 0) > 3, str(count.get(Data.bid(id), 0)))
	ok.call("there is ground under the clouds", deep > 5.0, str(deep))
	ok.call("no name of a block is missing", not count.has(-1))

## Whales and rays never swim through an island.
static func life(w: GlobeWorld, ok: Callable) -> void:
	var l := SkyLife.new()
	l._look(w, Space.planet("aeris"), X + 2800.0, Z + 100.0, 999)
	ok.call("whales and rays are never far away", l._near.size() >= 4 and l._flocks.size() >= 4, "%d %d" % [l._near.size(), l._flocks.size()])
	var least := {true: 999.0, false: 999.0}
	for t in l._near + l._flocks: for i in 300:
		var at := SkyLife.place(t, i * TAU * t.r / t.v / 300.0)
		var h := w.height(int(at[0]), int(at[2]))
		if h > 95.0: least[t.whale] = minf(least[t.whale], at[1] - h)
	ok.call("and none of them swims through an island", least[true] > 14.0 and least[false] > 5.0, str(least))
	l.free()
	var gentle := Data.animals.filter(func(a): return a.planet == "aeris" and a.group == "herd")
	var wild := Data.animals.filter(func(a): return a.planet == "aeris" and a.group != "herd")
	for b in Space.planet("aeris").biomes: ok.call("%s has life of its own" % b.name, (wild if b.get("below") else gentle).any(func(a): return b.id in a.biomes))

static func draw(w: GlobeWorld, file: String) -> void:
	var n := 1024
	var step := 8
	var im := Image.create(n, n, false, Image.FORMAT_RGB8)
	var found := {}
	for j in n: for i in n:
		var x := X + i * step
		var z := Z + j * step
		var h := w.height(x, z)
		var b: Dictionary = Data.biome_info("aeris", w.biome(x, z))
		var c := Color("#dcd4f0")
		if h > 95.0:
			c = Color(b.map_color).lerp(Color.WHITE, clampf((h - 120.0) / 160.0, 0.0, 0.6))
			if i % 4 == 0 and j % 4 == 0:
				var wide := 0
				for k in 8: if w.height(x + int(cos(k * TAU / 8) * 90), z + int(sin(k * TAU / 8) * 90)) > 95.0: wide += 1
				if wide == 8 and (not found.has(b.id) or found[b.id].size() < 6): found[b.id] = found.get(b.id, []) + [[x, z, int(h)]]
		im.set_pixel(i, j, c)
	im.save_png(file)
	var f := w.sky_falls(X + 2800, Z + 200, 700.0)
	for i in range(0, f.size(), 6): print("fall  %d %d %d way %.1f %.1f wide %.1f" % [f[i], f[i + 1], f[i + 2], f[i + 3], f[i + 4], f[i + 5]])
	f = w.sky_vents(X + 2800, Z + 200, 900.0)
	for i in range(0, f.size(), 4): print("vent  %d %d %d up to %d" % [f[i], f[i + 1], f[i + 2], f[i + 3]])
	for k in found: print("spot  ", k, " ", found[k])

## Whales near a place, for pictures: `--whales x,z`
static func whales(w: GlobeWorld, x: float, z: float) -> void:
	var l := SkyLife.new()
	var pl := Space.planet("aeris")
	var t0 := Time.get_ticks_usec()
	l._look(w, pl, x, z, 999)
	print("looked in %d us, %d whales, %d schools" % [Time.get_ticks_usec() - t0, l._near.size(), l._flocks.size()])
	for t in l._near.slice(0, 9): print("whale ", SkyLife.place(t, 0.0).map(func(q): return snappedf(q, 0.1)), " round ", int(t.x), " ", int(t.z), " r ", int(t.r))
	for t in l._flocks.slice(0, 9): print("rays  ", SkyLife.place(t, 0.0).map(func(q): return snappedf(q, 0.1)), " n ", t.n)
	print("tris ", SkyLife._whale().get_faces().size() / 3, " ", SkyLife._ray().get_faces().size() / 3, " ", SkyLife._moth().get_faces().size() / 3)
	l.free()
