extends ClientPart
## What comes down from the sky in a world event and what is taken up again (server/part_events.gd), the pages of a diary
## and the journal's page of stories. What lies on the ground is part_spots.gd.

const FALL := 4.0
const LIFT := 3.0
var falling := [] ## [node, seconds left, place, direction it comes from, kind]
var lifting := [] ## [node, seconds left, from, to]
var stories := []
var read := {} ## story id -> [pages]
var sheet := [] ## [story id, page] that is open
var chosen := ""

func setup() -> void: stories = Data.read_json("stories").stories
func reset() -> void:
	for f in falling + lifting: f[0].queue_free()
	falling.clear()
	lifting.clear()
	read = {}

func screens() -> Dictionary: return {"story": {"draw": _draw_sheet}}
func pages() -> Array: return [["stories", "Stories  %d / %d" % [_whole(), stories.size()], _page]]
func _whole() -> int: return read.values().filter(func(l): return l.size() >= 3).size()
func _of(id: String) -> Dictionary:
	for t in stories: if t.id == id: return t
	return {}

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"event_falls":
			var n: Node3D
			match d[0]:
				"meteor": n = SpotArt.node("shooting")
				"courier":
					n = SpotArt.node("courier")
					for x in [-0.5, 0.4]:
						var tail := SpotArt.node("shooting")
						tail.scale = Vector3.ONE * 0.5
						tail.position = Vector3(x, 0.6, -2.0)
						n.add_child(tail)
				"salvager": n = SpotArt.node("salvager")
				_:
					n = SpotArt.node("crate")
					n.add_child(SpotArt.node("chute"))
			add_child(n)
			falling.append([n, FALL, d[1], float(d[2]), d[0]])
			if d[0] == "courier": c.sfx.play("boom", -14.0, 0.6)
		"event_lift":
			var n := SpotArt.node(d[0])
			add_child(n)
			lifting.append([n, LIFT, d[1], d[2]])
			c.sfx.play("swish", -10.0 - c.view.loc(d[1]).distance_to(c.player.l) * 0.1, 0.5)
		"event_sound": c.sfx.play(d[0], -4.0 - c.view.loc(d[1]).distance_to(c.player.l) * 0.2, d[2])
		"stories":
			read = d
			c.part("quests")._changed()
		"story_page":
			sheet = d
			c.sfx.play("swish", -12, 1.6)
			c.ui.open("story")
		_: return false
	return true

func step(dt: float) -> void:
	for f in lifting.duplicate():
		f[1] -= dt
		if f[1] <= 0.0 or c.view.body < 0:
			f[0].queue_free()
			lifting.erase(f)
			continue
		var k: float = 1.0 - f[1] / LIFT
		f[0].position = c.view.loc(f[2]).lerp(c.view.loc(f[3]), k * k)
		f[0].rotation.y += dt * 1.4
	for f in falling.duplicate():
		f[1] -= dt
		if f[1] <= 0.0 or c.view.body < 0:
			f[0].queue_free()
			falling.erase(f)
			if c.view.body >= 0: _lands(f)
			continue
		var at: Vector3 = c.view.loc(f[2])
		var k: float = f[1] / FALL
		match f[4]:
			"meteor":
				var from := Vector3(cos(f[3]) * 150.0, 190.0, sin(f[3]) * 150.0)
				f[0].position = at + from * k
				f[0].basis = Basis.looking_at(from.normalized(), Vector3.UP) if k > 0 else Basis()
				f[0].scale = Vector3.ONE * SpotArt.BIG.shooting
			"courier": # flat, over the heads of everybody
				var from := Vector3(cos(f[3]) * 260.0, 95.0, sin(f[3]) * 260.0)
				f[0].position = at + from * k + Vector3(0, 1.5 * sin(k * 20.0) * k, 0)
				f[0].basis = Basis.looking_at(from.normalized(), Vector3.UP) * Basis(Vector3(0, 0, 1), sin(k * 9.0) * 0.5 * k)
				f[0].scale = Vector3.ONE * SpotArt.BIG.courier
			"salvager": f[0].position = at + Vector3(0, 130.0 * k * k, -60.0 * k * k)
			_:
				f[0].position = at + Vector3(sin(k * 7.0) * 1.2, k * 46.0, 0)
				f[0].rotation = Vector3(0, k * 2.0, sin(k * 7.0) * 0.12)

func _lands(f: Array) -> void:
	var at: Vector3 = c.view.loc(f[2])
	var far := at.distance_to(c.player.l)
	match f[4]:
		"meteor": c.sfx.play("boom", -4.0 - far * 0.09, 1.2)
		"courier": c.sfx.play("boom", -1.0 - far * 0.05, 0.6)
		"salvager": pass
		_: c.sfx.play("wood", -6.0 - far * 0.12, 0.7)

# ------------------------------------------------------------------ reading
func _paper(t: Dictionary, i: int, wide: float) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.box(Color("#f1e4c6"), 3, 22, Color("#b99f70")))
	var text := Kit.label(t.pages[i], 18, Color("#3b2c20"), true)
	text.custom_minimum_size.x = wide
	text.add_theme_constant_override("line_spacing", 7)
	p.add_child(Kit.col([Kit.label("Page %d of 3" % (i + 1), 13, Color("#8a6d48")), text], 10))
	return p

func _draw_sheet() -> void:
	if sheet.is_empty(): return
	var t := _of(sheet[0])
	var had: int = read.get(t.id, []).size()
	var more := "That is all of it. The story is in your journal, under Quests." if had >= 3 else "%d more, somewhere around here." % (3 - had)
	var p := Kit.panel()
	p.add_child(Kit.col([Kit.head(t.title, 22), Kit.label(t.camp, 14, Kit.DIM), _paper(t, int(sheet[1]), 520), Kit.row([Kit.label(more, 14, Kit.DIM), Kit.grow(Kit.space()), Kit.button("Put it back", func(): c.ui.close(), true)])], 12))
	c.ui.center(p)

func _page() -> Control:
	var left := Kit.col([], 5)
	for pl in Data.planets:
		var l := stories.filter(func(t): return t.world == pl.id)
		if l.is_empty(): continue
		left.add_child(Kit.head("%s  %d / %d" % [pl.name, l.filter(func(t): return read.get(t.id, []).size() >= 3).size(), l.size()], 15))
		for t in l:
			if not read.has(t.id): continue
			if chosen == "": chosen = t.id
			left.add_child(Kit.sized(Kit.button(t.title + ("" if read[t.id].size() >= 3 else "  (%d / 3)" % read[t.id].size()), func(): chosen = t.id; c.ui.refresh.call(), t.id == chosen), 290, 38))
	var v := Kit.col([], 10)
	var t := _of(chosen)
	if t.is_empty() or not read.has(t.id):
		v.add_child(Kit.label("Now and then somebody finds an abandoned place with the pages of a diary around it. Whoever reads all three keeps the story here. Every landscape has its own.", 15, Kit.DIM, true))
	else:
		v.add_child(Kit.head(t.title, 20))
		v.add_child(Kit.label(t.camp, 14, Kit.DIM))
		for i in 3: v.add_child(_paper(t, i, 540) if i in read[t.id].map(func(x): return int(x)) else Kit.label("Page %d is still out there." % (i + 1), 14, Kit.DIM))
	return Kit.row([Kit.scroll(left, 310, 500), Kit.scroll(v, 630, 500)], 20)
