extends ClientPart
## Alerts with answers, and the list of what the player is busy with. What a server part can send: server/part_news.gd.
## The game's own parts use the same: c.part("news").alert({...}) with "then": Callable(n), and track(id, {...}).

const KEYS := [KEY_J, KEY_K, KEY_L]
const LETTER := ["J", "K", "L"]
const W := 330.0
var waiting: Array = [] ## the first is on the screen
var card: PanelContainer
var bar: ColorRect
var shown := ""
var until := 0.0
var tracks := {} ## id -> what track() was given, "end" in c.now
var list: VBoxContainer
var rows := {} ## id -> {"box", "text", "bar", "said"}

func setup() -> void:
	list = Kit.col([], 6)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.position = Vector2(18, 18)
	c.ui.hud.add_child(list)

func reset() -> void:
	waiting.clear()
	_hide()
	tracks.clear()
	rows.clear()
	Kit.clear(list)

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"alert": alert(d)
		"alert_drop": drop(str(d))
		"track": track(str(d[0]), d[1])
		_: return false
	return true

func alert(d: Dictionary) -> void:
	if c.part("games").view and d.get("answers", []) and not str(d.id).begins_with("game:"): return # nobody can go there in the middle of a game
	d.end = c.now + float(d.get("seconds", 7.0))
	for i in waiting.size():
		if waiting[i].id == d.id:
			waiting[i] = d
			if i == 0: _hide()
			return
	if d.get("first", false): # a warning doesn't wait behind good news
		waiting.push_front(d)
		_hide()
	else: waiting.append(d)

func drop(id: String) -> void:
	waiting = waiting.filter(func(d): return d.id != id)
	if shown == id: _hide()

func track(id: String, d: Dictionary) -> void:
	if d.is_empty():
		tracks.erase(id)
		if rows.has(id): rows[id].box.queue_free()
		rows.erase(id)
		return
	if d.has("seconds"): d.end = c.now + float(d.seconds)
	tracks[id] = d
	if rows.has(id): rows[id].said = ""

func key(k: Key) -> bool:
	var n := KEYS.find(k)
	if n < 0 or shown == "" or waiting.is_empty() or n >= waiting[0].get("answers", []).size(): return false
	var d: Dictionary = waiting.pop_front()
	_hide()
	if d.has("then"): d.then.call(n)
	else: Net.act("news_answer", [d.id, n])
	c.sfx.play("pop", -6)
	return true

## Marks in the world for what the player is busy with, for c.markers().
func marks() -> Array:
	var out := []
	for d in tracks.values():
		if not d.has("at") or int(d.at[0]) != c.view.body: continue
		var at: Vector3 = c.view.loc([d.at[1], d.at[2], d.at[3]])
		var far: float = at.distance_to(c.player.l)
		if far > 4: out.append({"name": d.get("mark", d.title), "at": c.view.cam.position + (at - c.view.cam.position).limit_length(1500), "dist": far, "main": true, "color": _color(d)})
	return out

func step(_dt: float) -> void:
	while not waiting.is_empty() and c.now > waiting[0].end:
		if shown == waiting[0].id: _hide()
		waiting.pop_front()
	if not waiting.is_empty() and shown != waiting[0].id: _show(waiting[0])
	if card and not waiting.is_empty():
		bar.custom_minimum_size.x = (W - 28) * clampf((waiting[0].end - c.now) / maxf(0.1, float(waiting[0].get("seconds", 7.0))), 0, 1)
		var top: float = c.ui.info_box.position.y + (c.ui.info_box.size.y + 10 if c.ui.info_box.visible else 0.0) + (70.0 if c.part("jobs") and not c.part("jobs").card_eta().is_empty() else 0.0)
		card.position = Vector2(c.ui.hud.size.x - card.size.x - 18, top)
	list.position.y = c.ui.tut_card.position.y + (c.ui.tut_card.size.y + 10 if c.ui.tut_card.visible and c.ui.tut != null else 0.0)
	for id in tracks: _row(id, tracks[id])

func _color(d: Dictionary) -> Color: return Color(d.color) if d.get("color", "") != "" else Kit.WARM

func _icon(d: Dictionary, side: float) -> Array:
	if d.has("emblem"): return [Kit.icon(Crest.tex(d.emblem.shape, d.emblem.a, d.emblem.b), side)] # of a nation, see crest.gd
	return [Kit.icon(Glyph.tex(d.icon), side)] if Glyph.ART.has(d.get("icon", "")) else []

func _hide() -> void:
	shown = ""
	if card: card.queue_free()
	card = null

func _show(d: Dictionary) -> void:
	_hide()
	shown = d.id
	card = PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_stylebox_override("panel", Kit.box(Color(Kit.BG, 0.88), 6, 14, _color(d)))
	var more := waiting.size() - 1
	var head := Kit.row(_icon(d, 20) + [Kit.grow(Kit.head(d.title, 14, _color(d)))] + ([Kit.label("+%d" % more, 12, Kit.DIM)] if more > 0 else []), 8)
	var inside := [head]
	if d.has("who"): inside.append(_speech(d))
	elif d.get("text", "") != "": inside.append(Kit.sized(Kit.label(d.text, 14, Kit.TEXT, true), W - 28))
	for r in d.get("rows", []): inside.append(Kit.row([Kit.icon(Glyph.tex(r[0]), 18), Kit.grow(Kit.label(r[1], 13, Kit.DIM)), Kit.label(r[2], 14, Color(r[3]) if r.size() > 3 else Kit.TEXT)], 9))
	var a: Array = d.get("answers", [])
	if not a.is_empty() and d.has("who") and not d.has("rows"): for i in a.size(): inside.append(_answer(i, a)) # what to say to them, one under the other
	elif not a.is_empty() and d.has("rows"): inside.append(Kit.row(range(a.size()).map(_answer.bind(a)), 8))
	elif not a.is_empty():
		inside.append(Kit.row(range(a.size()).map(func(i): return KeyText.make("[key:%s] %s" % [LETTER[i], a[i]], 14)), 18))
	bar = ColorRect.new()
	bar.color = Color(_color(d), 0.8)
	bar.custom_minimum_size = Vector2(W - 28, 2)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	inside.append(bar)
	card.add_child(Kit.col(inside, 8))
	card.custom_minimum_size.x = W
	c.ui.hud.add_child(card)
	if not a.is_empty(): c.sfx.play("pop", -4)

## A face, and what they say in a bubble.
func _speech(d: Dictionary) -> Control:
	var say := PanelContainer.new()
	say.mouse_filter = Control.MOUSE_FILTER_IGNORE
	say.add_theme_stylebox_override("panel", Kit.box(Color(Kit.CARD_HI, 0.16), 6, 10, Color(Kit.LINE, 0.8)))
	say.add_child(Kit.sized(Kit.label(d.text, 14, Kit.TEXT, true), W - 28 - 96 - 28))
	say.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return Kit.row([Bust.of(TaxiRide.look(d.who)), say], 8)

## An answer that looks like a button; the first one stands out.
func _answer(i: int, a: Array) -> Control:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Kit.box(Color(0.12, 0.36, 0.78, 0.95) if i == 0 else Kit.CARD, 5, 7, Kit.ACCENT if i == 0 else Kit.LINE))
	p.add_child(KeyText.make("[key:%s] %s" % [LETTER[i], a[i]], 14))
	return Kit.grow(p)

func _row(id: String, d: Dictionary) -> void:
	if not rows.has(id):
		var box := PanelContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_stylebox_override("panel", Kit.box(Color(Kit.BG, 0.6), 5, 9, Color(Kit.LINE, 0.6)))
		box.custom_minimum_size.x = 250
		var t := Kit.head(d.title, 12, _color(d))
		var l := Kit.label("", 13, Kit.TEXT, true)
		var b := ColorRect.new()
		b.color = _color(d)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		box.add_child(Kit.row(_icon(d, 18) + [Kit.grow(Kit.col([t, l, b], 3))], 8))
		list.add_child(box)
		rows[id] = {"box": box, "title": t, "text": l, "bar": b, "said": ""}
	var r: Dictionary = rows[id]
	var text: String = d.get("text", "")
	if d.has("count"): text += ("  " if text else "") + "%d / %d" % [int(d.get("have", 0)), int(d.count)]
	if d.has("end"):
		var left := maxi(0, int(ceil(d.end - c.now)))
		text += ("  " if text else "") + "%d:%02d" % [left / 60, left % 60]
	r.box.visible = rows.keys().find(id) < 4 # the rest waits, so the screen stays easy on the eye
	if text == r.said: return
	r.said = text
	r.title.text = d.title
	r.text.text = text
	r.text.visible = text != ""
	r.bar.visible = d.has("count")
	r.bar.custom_minimum_size = Vector2(200.0 * clampf(float(d.get("have", 0)) / maxf(1.0, float(d.get("count", 1))), 0, 1), 3)
