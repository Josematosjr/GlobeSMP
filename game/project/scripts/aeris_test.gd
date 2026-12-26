class_name AerisTest
extends RefCounted
## Checks the islands of Aeris. Run with `-- --selftest aeris`; `--sheet <file.png>` also draws a map of a small part of it.

const X := 40000
const Z := 40000

static func run(ok: Callable) -> void:
	var w: GlobeWorld = Data.make_world("aeris")
	var Main := preload("res://scripts/main.gd")
	var sheet: String = Main.arg("--sheet")
	if sheet != "": draw(w, sheet)
	var at: String = Main.arg("--whales")
	if at != "": whales(w, float(at.get_slice(",", 0)), float(at.get_slice(",", 1)))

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
