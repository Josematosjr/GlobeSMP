class_name UiTest
extends RefCounted
## Checks for fighting, the item cards and the map: `-- --selftest ui`.

static func run(ok: Callable) -> void:
	_fight(ok)
	_items(ok)
	_sums(ok)
	_pages(ok)

static func _fight(ok: Callable) -> void:
	var sword := Data.item("iron_sword")
	ok.call("a full sword hit does all its damage", Game.hit_damage(sword, Game.charge(sword, 10.0)) == float(sword.damage))
	ok.call("half ready does about a third", absf(Game.hit_damage(sword, 0.5) / float(sword.damage) - 0.31) < 0.01)
	var worst := 0.0 # damage in a second of clicking without waiting, next to waiting for the marker
	for id in Data.items:
		var it: Dictionary = Data.items[id]
		if not it.has("damage"): continue
		for t in [0.09, 0.2, 0.4]: worst = maxf(worst, Game.hit_damage(it, Game.charge(it, t + Game.HIT_GRACE)) / t / (Game.hit_damage(it, 1.0) * Game.pace(it)))
	ok.call("clicking wildly never beats waiting for the marker", worst < 1.0, "at most %d%% of the damage" % roundi(worst * 100))
	ok.call("bare hands are quick and weak", Game.pace({}) == Game.HAND_PACE and Game.hit_damage({}, 1.0) == 1.0)

static func _items(ok: Callable) -> void:
	var silent := []
	var bad := []
	for id in Data.items:
		var it: Dictionary = Data.items[id]
		if ItemInfo.about(id) == "" and ItemInfo.stats(id).is_empty(): silent.append(id)
		if ItemInfo.kind(id) == "": bad.append(id)
		for s in ItemInfo.stats(id): if not Glyph.ART.has(s[0]) or str(s[1]) == "": bad.append("%s %s" % [id, s])
		if it.has("damage") and not ItemInfo.stats(id).any(func(s): return s[0] == "damage"): bad.append(id + " damage")
	ok.call("every item has a kind and its values have icons", bad.is_empty(), str(bad.slice(0, 6)))
	var kinds := {}
	for q in Data.recipes: kinds[ItemInfo.family(q.out.item)] = true
	ok.call("things that only differ in colour or material share a button", kinds.size() * 2 < Data.recipes.size(), "%d recipes, %d buttons" % [Data.recipes.size(), kinds.size()])
	ok.call("every item says something about itself", silent.is_empty(), "%d items%s" % [Data.items.size(), "" if silent.is_empty() else ", nothing about " + str(silent)])

## A place on the ground and its point on the screen have to match at every step from ball to flat map.
static func _sums(ok: Callable) -> void:
	var m := MapView.new()
	m.planet = "earth"
	m.p = Space.planet("earth")
	m.size = Vector2(1280, 720)
	m.half = 734.0
	var worst := 0.0
	for mid in [Vector2(0.02, 0.0), Vector2(3.0, 0.7), Vector2(6.2, -0.9)]:
		for q in [[300.0, 0.0], [900.0, 0.1], [1200.0, 0.4], [1600.0, 0.8], [2500.0, 1.0], [150000.0, 1.0]]:
			m.mid = mid
			m.r = q[0]
			m.flat_k = q[1]
			for at in [Vector2.ZERO, Vector2(200, 100), Vector2(-240, 60), Vector2(30, -180)]:
				var ll: Vector2 = m._under(at) + Vector2(mid.x, 0)
				var b := m._block(ll)
				worst = maxf(worst, m._screen(m._ll(b.x, b.y)).distance_to(at))
	ok.call("map marks sit exactly on their place", worst < 1.0, "off by %.2f pixels at most" % worst)
	m.free()

static func _pages(ok: Callable) -> void:
	var w := Data.make_world("earth")
	var f := PackedByteArray()
	f.resize(256)
	f[17] = 1
	var n := 256
	var t := Time.get_ticks_usec()
	var page := w.map_page(168960, 41984, 4, n, f)
	var few := Time.get_ticks_usec() - t
	var seen := 0
	for i in n * n: if page[i * 4 + 3]: seen += 1
	ok.call("a map page shows found squares and nothing else", seen == 256 and page[(16 * n + 16) * 4 + 3] == 255, "%d of %d dots" % [seen, n * n])
	f.fill(1)
	t = Time.get_ticks_usec()
	w.map_page(168960, 41984, 4, n, f)
	print("      one page: %.1f ms full, %.1f ms with one square, on another thread" % [(Time.get_ticks_usec() - t) / 1000.0, few / 1000.0])
	t = Time.get_ticks_usec()
	w.map_live(page, 168960, 41984, 4, n)
	ok.call("putting loaded ground on a page is quick", Time.get_ticks_usec() - t < 8000, "%.2f ms" % ((Time.get_ticks_usec() - t) / 1000.0))
	var s := Data.make_world(Data.planets[Station.body()].id)
	t = Time.get_ticks_usec()
	var plan := s.map_plan()
	ok.call("the station has a plan", plan.size() == int(Data.planets[Station.body()].width) ** 2 * 4, "%.0f ms, once, on another thread" % ((Time.get_ticks_usec() - t) / 1000.0))
