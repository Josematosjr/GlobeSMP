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
	for k in found: print("spot  ", k, " ", found[k])
