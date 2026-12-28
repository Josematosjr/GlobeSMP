class_name Salon
extends Creator
## The barber's chair: hair, its colour, the beard, brows and lips. Only here do they change after the start.
## The player sits in the chair of the barber, and gets up when they are done.
## What is chosen shows at once, and is paid for together. Prices: "hair" in the services of data/trade.json.

signal pay(now: Array)
const PAGES := {"Hair": "hair", "Colour": "hair_c", "Beard": "beard", "Brows": "brows", "Lips": "lips"}
var before := {}
var worn: Image ## the picture as it is, when it was painted by hand
var by_hand := false
var foot: VBoxContainer
var sent := false
var seat: MeshInstance3D
const LOW := 0.27 ## how much lower a head is in the chair

func open(client, keeper: String) -> void:
	c = client
	dot = 30
	theme = Kit.theme()
	set_anchors_preset(PRESET_FULL_RECT)
	var r := Wear.open(c.player.avatar.picture())
	look = r[0].duplicate()
	worn = r[1]
	by_hand = r[2]
	before = look.duplicate()
	pages = PAGES.keys().filter(func(k): return k != "Beard" or not look.gender or look.beard)
	page = pages[0]
	thumbs = Thumbs.new()
	add_child(thumbs)
	_stage()
	_sit_down()
	menu = Kit.col([], 4)
	var left := Kit.panel(12)
	left.size_flags_vertical = SIZE_SHRINK_BEGIN
	left.add_child(Kit.sized(Kit.col([Kit.head(keeper.to_upper(), 15), menu, KeyText.make("<<Drag to turn, scroll to zoom||[pad:rs] Turn and zoom>>", 12, Kit.DIM)], 14), 190))
	head = Kit.head("", 17)
	side = Kit.col([], 14)
	foot = Kit.col([], 10)
	var right := Kit.panel(16)
	right.add_child(Kit.col([Kit.row([head, Kit.space(), Kit.keys("[key:Esc] Done", 14, Kit.DIM)]), Kit.grow(Kit.scroll(side, 372, 200), true), foot], 14))
	var frame := MarginContainer.new()
	frame.set_anchors_preset(PRESET_FULL_RECT)
	for k in ["left", "right", "top", "bottom"]: frame.add_theme_constant_override("margin_" + k, 40)
	var line := Kit.row([left, Kit.space(), right])
	for n in [frame, line, line.get_child(1)]: n.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(line)
	add_child(frame)
	menu.set_meta("turn", func(by: int): _open(pages[posmod(pages.find(page) + by, pages.size())]))
	at = FACE
	_open(page)
	_dress()

func _close_up() -> bool: return true

func _sit_down() -> void:
	pose = Avatar.SIT
	low = LOW
	seat = Dining.thing("barber_chair")
	avatar.add_sibling(seat)

func _process(dt: float) -> void:
	super(dt)
	seat.transform = Transform3D(Basis(Vector3.UP, avatar.rotation.y + PI), Vector3(0, -0.13, 0)) * Transform3D(Basis(), Vector3(0, 0, -0.0625))

func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and e.keycode in [KEY_ENTER, KEY_KP_ENTER]: get_viewport().set_input_as_handled() # nothing is paid by accident
	else: super(e)

## Hats come off in the chair, or nobody would see what they pay for.
func _bare(o: Dictionary) -> Dictionary:
	var q := o.duplicate()
	q.head = 0
	return q

func _dress() -> void:
	if by_hand: avatar.set_skin(Wear.restyle(worn, before, look)[0].save_png_to_buffer())
	else: avatar.wear(_bare(look))

func _redo(_all := true) -> void:
	sent = false
	_dress()
	_fill()

func _fill() -> void:
	head.text = page.to_upper()
	Kit.clear(side)
	Kit.clear(foot)
	thumbs.forget()
	var key: String = PAGES[page]
	match page:
		"Hair":
			var first: Array = Look.HAIR_FIRST[look.gender]
			_styles("", first)
			_styles("More styles", range(Look.HAIRS.size()).filter(func(i): return i not in first))
		"Colour": _dots("Hair colour", "hair_c", Look.HAIR_C)
		"Beard": _choices(key, Look.BEARDS)
		"Brows": _choices(key, Look.BROWS)
		"Lips": _words("Colour", key, Look.LIPS)
	side.add_child(Kit.label("%s costs %s here." % [{"hair": "A cut", "hair_c": "Dyeing", "beard": "A beard trim", "brows": "Doing the brows", "lips": "Lip colour"}[key], Kit.money(Wear.style_price(key))], 13, Kit.DIM, true))
	var cost := Wear.style_cost(before, look)
	var can: bool = c.creative() or c.stats.credits >= cost
	var b := Kit.sized(Kit.button("PAY  %s" % Kit.money(cost) if cost else "NOTHING NEW", func(): sent = true; pay.emit(Wear.STYLES.map(func(k): return look[k])); _fill(), true), 170, 42)
	b.disabled = cost <= 0 or not can or sent
	if not can: foot.add_child(Kit.label("You need %s more." % Kit.money(cost - c.stats.credits), 13, Kit.DIM, true))
	var undo := Kit.button("Undo", func(): look = before.duplicate(); _redo())
	undo.disabled = cost <= 0
	foot.add_child(Kit.row([undo, Kit.label("You have %s" % Kit.money(c.stats.credits), 15, Kit.WARM), Kit.space(), b]))

func _styles(title: String, only: Array) -> void:
	_cards(title, only.map(func(i): return Look.HAIRS[i]), only.find(look.hair), func(i): return _bare(_worn({"hair": only[i]})), func(i): look.hair = only[i]; _redo(), 86)

func _choices(key: String, names: Array) -> void:
	_cards("", names, look[key], func(i): return _bare(_worn({key: i})), func(i): look[key] = i; _redo(), 112)

## Paid, and the new picture is there.
func done() -> void:
	if by_hand: worn = Wear.restyle(worn, before, look)[0]
	before = look.duplicate()
	sent = false
	_fill()
