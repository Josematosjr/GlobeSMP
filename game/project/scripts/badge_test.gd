class_name BadgeTest
extends RefCounted
## The round signs of places, vehicles and goals: `-- --selftest badge`. With `--sheet out.png` a picture of all of them.

static func run(ok: Callable) -> void:
	var bad := []
	for n: String in Badge.ART:
		var im := Badge.tex(n).get_image()
		var ink := Color(Badge.INK)
		var dark := 0
		var hue := Badge.hue(n)
		var colored := 0
		for y in range(48, 112, 2): for x in range(48, 112, 2):
			var q := im.get_pixel(x, y)
			if _near(q, ink): dark += 1
			elif _near(q, hue): colored += 1
		if im.get_size() != Vector2i.ONE * Badge.SIZE or dark + colored < 200 or dark + colored > 1000 or not im.has_mipmaps(): bad.append("%s %d" % [n, dark + colored])
		if Badge.bright(hue) > 0.45: bad.append(n + " is too pale on white")
	ok.call("every sign is a bold picture on a white disc", bad.is_empty(), "%d signs %s" % [Badge.ART.size(), bad])
	bad = Badge.ALSO.values().filter(func(n): return not Badge.ART.has(n))
	for id in Badge.RIDES: if Data.item(id).is_empty() or not Badge.ART.has(Badge.RIDES[id]): bad.append(id)
	for id in Data.items: if Data.items[id].has("vehicle") and not Badge.KINDS.has(Data.items[id].vehicle.get("kind", "ship")): bad.append(id)
	for l in Data.places.values(): for p in l: if Badge.of(p.get("kind", ""), "") == "" and not bad.has(p.kind): bad.append(p.kind)
	for id in Guide.data().places: if Guide.find(id).has("icon") and Badge.of(Guide.find(id).icon, "") == "": bad.append(id)
	for p in Data.planets: if not Badge.ART.has(Badge.of_world(p)): bad.append(p.id)
	ok.call("every vehicle, world, kind of place and corner of the station has its sign", bad.is_empty(), str(bad))
	ok.call("colours stay strong on white", [Kit.WARM, Kit.GLOW, Kit.GOOD, Color.WHITE, Color("#ffd36b")].all(func(c): return Badge.bright(Badge.strong(c)) <= 0.45))
	var out: String = preload("res://scripts/main.gd").arg("--sheet", "")
	if out: _sheet(out)

static func _near(a: Color, b: Color) -> bool: return a.a > 0.9 and absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) < 0.12

static func _sheet(out: String) -> void:
	var im := Image.create(1300, ceili(Badge.ART.size() / 10.0) * 170, false, Image.FORMAT_RGBA8)
	im.fill(Color("3d6b45"))
	var i := 0
	for n: String in Badge.ART:
		for q in [[120, Vector2i(5, 0)], [42, Vector2i(44, 122)]]:
			var one := Badge.tex(n).get_image()
			one.clear_mipmaps()
			one.resize(q[0], q[0], Image.INTERPOLATE_LANCZOS)
			im.blend_rect(one, Rect2i(0, 0, q[0], q[0]), Vector2i(i % 10 * 130, i / 10 * 170) + q[1])
		i += 1
	im.save_png(out)
