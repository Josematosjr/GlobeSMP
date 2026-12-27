extends ClientPart
## The museum on the player's side: a page of the journal with every stand, whose name is on the signs, and the button
## that hands a piece over when one stands in front of it. Quill in the Atrium tells people about it.

var given := {}
var gave := {}
var stand := ""

func setup() -> void: Museum.start()
func reset() -> void:
	given = {}
	gave = {}

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"museum":
			given = d[0]
			gave = {}
			for k in d[1]: gave[k] = 1
		"museum_piece":
			given[d[0]] = d[1]
			if d[2]: gave[d[0]] = 1
		"museum_open":
			stand = d
			_open()
		_: return false
	c.part("quests")._changed()
	return true

func _open() -> void:
	c.part("quests").tab = "museum"
	c.ui.open("quests")

func ask(who: Dictionary) -> Array:
	if who.id != "quill": return []
	return [["Tell me about the museum.", func(): return "Six stands, along the wall behind us. %d of %d pieces so far. %s" % [given.size(), Museum.pieces.size(), Museum.data.open], true]]

func has(e: Dictionary) -> bool:
	if e.has("item"): return not c.inv.is_empty() and Game.count_of(c.inv, e.item) >= int(e.n)
	if e.has("fish"): return c.part("fish").log_.has(e.fish)
	return int(c.part("photo").guide.get(e.photo, 0)) >= int(e.stars)

func pages() -> Array: return [["museum", "Museum", _page, given.size(), Museum.pieces.size()]]

func _page() -> Control:
	if not Museum.stands.has(stand): stand = Museum.data.stands[0].id
	var left := Kit.col([], 6)
	for t in Museum.data.stands:
		var n: int = t.pieces.filter(func(e): return given.has(e.id)).size()
		left.add_child(Kit.sized(Kit.button("%s  %d / %d" % [t.name, n, t.pieces.size()], func(): stand = t.id; c.ui.refresh.call(), t.id == stand), 280, 44))
	var mine_: int = given.values().filter(func(g): return g.id == c.my_id).size()
	left.add_child(Kit.label("%d of %d pieces have been found. %s" % [given.size(), Museum.pieces.size(), "Your name is on %d of the signs." % mine_ if mine_ else "Whoever brings a piece first has their name on its sign."], 14, Kit.DIM, true))
	left.add_child(Kit.label("The stands are in the Atrium on Meridian, along the outer wall. Hand things over there.", 13, Kit.DIM, true))
	var here := Museum.near(c.view.body, c.player.pos(), stand)
	var t: Dictionary = Museum.stands[stand]
	var v := Kit.col([Kit.head(t.name, 18)], 7)
	for e in t.pieces: v.add_child(_piece(t, e, here))
	return Kit.row([Kit.scroll(left, 330, 0), Kit.grow(Kit.scroll(v, 0, 0))], 20)

func _piece(t: Dictionary, e: Dictionary, here: bool) -> Control:
	var there: bool = given.has(e.id)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Kit.box(Kit.CARD, 4, 8, Color(t.color, 0.55 if there else 0.15)))
	var pic: Control
	if e.has("item"): pic = Kit.icon(Tex.icon(e.item), 40)
	elif e.has("fish"):
		pic = Control.new()
		pic.draw.connect(func(): c.part("fish").draw_fish(pic, Fishes.by_id[e.fish], there))
	else: pic = Kit.icon(Glyph.tex("camera"), 34)
	if not there and not e.has("fish"): pic.modulate = Color(0.45, 0.52, 0.75, 0.6)
	pic.custom_minimum_size = Vector2(62, 44)
	var words := Kit.col([Kit.label(e.name, 16, Color(t.color) if there else Kit.TEXT)], 1)
	if there:
		var more := int(given[e.id].n) - 1
		words.add_child(Kit.label(e.text, 13, Kit.TEXT, true))
		words.add_child(Kit.label("First brought by %s" % given[e.id].by + (", and by %d after them" % more if more > 0 else ""), 12, Kit.DIM))
	else: words.add_child(Kit.label("Still missing. Wanted: " + Museum.wants(e), 13, Kit.DIM, true))
	var end := Kit.col([], 2)
	end.alignment = BoxContainer.ALIGNMENT_CENTER
	if gave.has(e.id): end.add_child(Kit.label("Given", 13, Kit.GOOD))
	else:
		if there: end.add_child(Kit.label(Museum.wants(e), 12, Kit.DIM, true))
		if has(e) and here: end.add_child(Kit.button("Give, %s" % Kit.money(int(e.pay) if not there else int(e.pay) / 2), func(): Net.act("museum_give", [e.id]), true))
		else: end.add_child(Kit.label(Kit.money(int(e.pay) if not there else int(e.pay) / 2) + ("  you have it" if has(e) else ""), 13, Kit.WARM))
	box.add_child(Kit.row([pic, Kit.grow(words), Kit.sized(end, 140)], 12))
	return box
