class_name Closet
extends Creator
## The wardrobe and the clothes shops: the places of the body on the left, the person in the middle, what one owns or
## what is for sale on the right. Nothing here touches species, gender, face or hair.

signal wear(pieces: Array)
signal buy(piece: Array)
signal storage
var goods := "" ## "": a wardrobe, otherwise the kind of shop, or "stand"
var stand: Trade.Stand ## a tailor or another shop with clothes of its own
var own: Array = []
var base: Image ## the picture painted by hand, if there is one, and who is in it
var base_look := {}
var before := {}
var crest := {} ## the emblem of the nation one belongs to
var trying := [] ## the piece on trial in a shop
var foot: VBoxContainer
var heads := {} ## slot by title

func open(client, kind: String, state: Dictionary, has_storage: bool, at_stand: Trade.Stand = null) -> void:
	c = client
	goods = kind
	stand = at_stand
	dot = 20
	own = state.own
	theme = Kit.theme()
	set_anchors_preset(PRESET_FULL_RECT)
	look = SkinArt.open(c.player.avatar.picture())[1].duplicate()
	if state.base.size():
		var r := Wear.open(state.base)
		base = r[1]
		base_look = r[0]
		if c.player.avatar.picture() == state.base: look = base_look.duplicate()
	var land: Dictionary = c.my_nation()
	crest = Crest.of(land) if land else {}
	before = look.duplicate()
	var slots: Array = Wear.SLOTS if goods == "" else Wear.sells(goods)
	if stand: slots = Wear.SLOTS.filter(func(s): return stand.wear().any(func(q): return q[0] == s))
	pages = slots.map(func(s): return Wear.TITLES[s])
	for s in Wear.SLOTS: heads[Wear.TITLES[s]] = s
	page = pages[0]
	thumbs = Thumbs.new()
	add_child(thumbs)
	_stage()
	menu = Kit.col([], 4)
	var left := Kit.panel(12)
	left.size_flags_vertical = SIZE_SHRINK_BEGIN
	left.add_child(Kit.sized(Kit.col([Kit.head("WARDROBE" if goods == "" else stand.name.to_upper() if stand else (str(Wear.shop().kinds[goods].name) + " shop").to_upper(), 15), menu, KeyText.make("[pad:rs] Turn and zoom" if Controls.pad else "Drag to turn, scroll to zoom", 12, Kit.DIM)], 14), 190))
	if has_storage: left.get_child(0).add_child(Kit.button("Open storage", func(): storage.emit()))
	head = Kit.head("", 17)
	side = Kit.col([], 14)
	foot = Kit.col([], 10)
	var right := Kit.panel(16)
	right.add_child(Kit.col([Kit.row([head, Kit.space(), Kit.keys("[key:Esc] Back" if stand else "[key:Esc] Close", 14, Kit.DIM)]), Kit.grow(Kit.scroll(side, 372, 200), true), foot], 14))
	var frame := MarginContainer.new()
	frame.set_anchors_preset(PRESET_FULL_RECT)
	for k in ["left", "right", "top", "bottom"]: frame.add_theme_constant_override("margin_" + k, 40)
	var line := Kit.row([left, Kit.space(), right])
	for n in [frame, line, line.get_child(1)]: n.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(line)
	add_child(frame)
	menu.set_meta("turn", func(by: int): _open(pages[posmod(pages.find(page) + by, pages.size())]))
	_open(page)
	_dress()

func _close_up() -> bool: return heads.get(page, "") in ["head", "ear_gear", "neck"]

func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and e.keycode in [KEY_ENTER, KEY_KP_ENTER]: get_viewport().set_input_as_handled() # nothing is bought by accident
	else: super(e)

func _open(p: String) -> void:
	if goods != "" and p != page: _leave_trial()
	super(p)

func _leave_trial() -> void:
	if trying.is_empty(): return
	trying = []
	look = before.duplicate()
	_dress()

func _dress() -> void:
	if base: avatar.set_skin(Wear.paint(look, base, base_look).save_png_to_buffer())
	else: avatar.wear(look)

func _redo(_all := true) -> void: # a colour was chosen
	if trying:
		trying = [trying[0], trying[1]] + Wear.dyes(trying[0], trying[1]).map(func(k): return look[k])
	_dress()
	_fill()

func _with(q: Array) -> Dictionary:
	var o := before.duplicate() if goods != "" else look.duplicate()
	if q.size() == 2 and q[1] == 0 and q[0] != "outfit": Wear.bare(o, q[0])
	else: Wear.put(o, q)
	return Wear.crested(o, crest)

func _choose(q: Array) -> void:
	look = _with(q)
	if goods != "": trying = q
	_dress()
	_fill()

func _fill() -> void:
	var slot: String = heads[page]
	head.text = page.to_upper()
	Kit.clear(side)
	Kit.clear(foot)
	thumbs.forget()
	if goods == "": _mine(slot)
	else: _sale(slot)

func _mine(slot: String) -> void:
	var list: Array = own.filter(func(q): return q[0] == slot)
	if slot != "outfit": list.push_front([slot, 0])
	var now := -1
	for i in list.size(): if (look[slot] == 0 if list[i][1] == 0 and slot != "outfit" else Wear.wears(look, list[i])): now = i
	_cards("", list.map(func(q): return Wear.title(q)), now, func(i): return _with(list[i]), func(i): _choose(list[i]), 112, not _close_up(), slot == "back")
	if slot != "outfit" and list.size() == 1: side.add_child(Kit.label("Nothing here yet.", 15, Kit.TEXT))
	side.add_child(Kit.label("The shops at the Market gate of Meridian Station sell more.", 13, Kit.DIM, true))
	var worn := Kit.sized(Kit.button("WEAR THIS", func(): wear.emit(Wear.pieces(look)), true), 160, 42)
	worn.disabled = look == before
	foot.add_child(Kit.row([Kit.button("Undo", func(): look = before.duplicate(); _redo()), Kit.space(), worn]))

func _cost(slot: String, v: int) -> int: return stand.wear_price(slot, v) if stand else Wear.price(slot, v)

func _sale(slot: String) -> void:
	var list := range(Wear.names(slot).size()).filter(func(i): return _cost(slot, i) > 0 and (crest or not Wear.nation(slot, i)))
	var today: Array = stand.wear().filter(func(q): return q[3] and q[0] == slot).map(func(q): return q[1]) if stand else []
	var fresh := func(i: int) -> Array: # in the colours it hangs there
		var o := before.duplicate()
		if slot == "outfit": Look.dress(o, list[i])
		return [slot, list[i]] + Wear.dyes(slot, list[i]).map(func(k): return o[k])
	var now: int = list.find(trying[1]) if trying else -1
	_cards("", list.map(func(v): return "%s\n%s%s" % [Wear.names(slot)[v], Kit.money(_cost(slot, v)), "  today" if v in today else ""]), now, func(i): return _with(trying if i == now else fresh.call(i)), func(i): _choose(fresh.call(i)), 112, not _close_up(), slot == "back")
	if stand == null and Look.NATION.has(slot):
		side.add_child(Kit.label("%s are made in the colours of your nation, with its emblem." % ("Uniforms, jackets and capes" if goods == "clothes" else "The cap and the crest") if crest else "Members of a nation find its uniform, jacket, cape, cap and crest here too.", 13, Kit.DIM, true))
	if trying.is_empty():
		foot.add_child(Kit.row([Kit.label("Choose something to try it on.", 14, Kit.DIM), Kit.space(), Kit.label(Kit.money(c.stats.credits), 17, Kit.WARM)]))
		return
	var cost := _cost(trying[0], trying[1])
	for k in Wear.dyes(trying[0], trying[1]):
		_dots(Wear.DYE_TITLES[k], k, Look.DYES)
		foot.add_child(_moved(side.get_child(-1)))
	var have := trying in own
	var can: bool = c.creative() or c.stats.credits >= cost
	var b := Kit.sized(Kit.button("YOURS" if have else "BUY  %s" % Kit.money(cost), func(): buy.emit(trying), true), 170, 42)
	b.disabled = have or not can
	if have and stand: b = Kit.sized(Kit.button("PUT IT ON", func(): wear.emit(Wear.pieces(look)), true), 170, 42)
	foot.add_child(Kit.label(("Yours, in every wardrobe from now on." if stand else "Yours! Put it on at the wardrobe beside the counter, or at your own.") if have else ("" if can else "You need %s more." % Kit.money(cost - c.stats.credits)), 13, Kit.DIM, true))
	foot.add_child(Kit.row([Kit.label("You have %s" % Kit.money(c.stats.credits), 15, Kit.WARM), Kit.space(), b]))

func _moved(n: Node) -> Node: # colours stay in view below the goods
	side.remove_child(n)
	return n

## The server's answer after buying.
func owned(list: Array) -> void:
	own = list
	_fill()
