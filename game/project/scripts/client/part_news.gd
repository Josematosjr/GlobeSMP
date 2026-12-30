extends ClientPart
## Alerts with answers, one at a time (alert_queue.gd says which), and on the left what the player is busy with: the
## shift they work (shift_card.gd) and the list. What a server part can send: server/part_news.gd.
## The game's own parts use the same: c.part("news").alert({...}) with "then": Callable(n), and track(id, {...}).

const KEYS := [KEY_J, KEY_K, KEY_L]
const LETTER := ["J", "K", "L"]
const W := 330.0
var queue := AlertQueue.new()
var card: PanelContainer
var bar: ColorRect
var clock: Label ## seconds left for a question
var shown := "" ## the alert that card shows
var slide := 0.0 ## 1 to 0 while it comes in
var chip: PanelContainer ## says that requests wait
var chip_text: KeyText
var behind: PanelContainer ## the same over an open menu, where a question waits until it is closed
var behind_text: KeyText
var shift: ShiftCard
var tracks := {} ## id -> what track() was given, "end" in c.now
var list: VBoxContainer
var rows := {} ## id -> {"box", "text", "bar", "said"}

func setup() -> void:
	list = Kit.col([], 6)
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.position = Vector2(18, 18)
	c.ui.hud.add_child(list)
	shift = ShiftCard.new()
	shift.setup(c)
	list.add_child(shift)
	chip = PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_theme_stylebox_override("panel", Kit.box(Color(Kit.BG, 0.88), 5, 9, Kit.ACCENT))
	chip_text = KeyText.make("", 14)
	chip.add_child(chip_text)
	chip.visible = false
	c.ui.hud.add_child(chip)
	var above := CanvasLayer.new() # over the menus, under the pointer of the controller
	above.layer = 50
	add_child(above)
	behind = PanelContainer.new()
	behind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	behind.add_theme_stylebox_override("panel", Kit.box(Color(Kit.BG, 0.96), 5, 9, Kit.ACCENT))
	behind_text = KeyText.make("", 14)
	behind.add_child(behind_text)
	behind.visible = false
	above.add_child(behind)

func reset() -> void:
	queue.reset()
	_hide()
	behind.visible = false
	tracks.clear()
	for r in rows.values(): r.box.queue_free()
	rows.clear()

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"alert": alert(d)
		"alert_drop": drop(str(d))
		"track": track(str(d[0]), d[1])
		_: return false
	return true

func alert(d: Dictionary) -> void:
	if c.part("games").view and AlertQueue.asks(d) and not AlertQueue.urgent(d) and not d.has("keep") and not _in_game(d): return # nobody can go there in the middle of a game
	if queue.on.get("id", "") == d.id: _hide()
	queue.add(d, c.now)

func drop(id: String) -> void:
	queue.drop(id)
	if shown == id: _hide()

## A game begins: questions that can't be answered from in there are over, and so is passing news. What keeps waits.
func game_starts() -> void:
	for d in queue.waiting + [queue.on]: if d and not d.has("keep") and not AlertQueue.urgent(d): drop(d.id)

func _in_game(d: Dictionary) -> bool: return str(d.id).begins_with("game:")
## A card comes only when it can be seen, so nobody loses time to answer behind a menu, and in a group game only when it is urgent.
func _may(d: Dictionary) -> bool:
	if not c.ui.hud.visible or c.ui.name_ not in ["", "chat"]: return false
	return c.part("games").view == null or _in_game(d) or AlertQueue.urgent(d)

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
	if n < 0: return false
	if queue.on.is_empty(): return n == 0 and chip.visible and queue.again(c.now)
	if n >= queue.on.get("answers", []).size(): return false
	var d: Dictionary = queue.answer(n, c.now)
	if d.is_empty(): return true # it has only just appeared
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
		if far > 4: out.append({"name": d.get("mark", d.title), "at": c.view.cam.position + (at - c.view.cam.position).limit_length(1500), "dist": far, "main": true, "color": _color(d), "sign": Badge.of(d.get("icon", ""), "goal")})
	return out

func step(dt: float) -> void:
	if queue.step(c.now, _may) and AlertQueue.asks(queue.on) and not queue.on.has("then"): Net.act("news_seen", [queue.on.id])
	if shown != queue.on.get("id", ""):
		if queue.on.is_empty(): _hide()
		else: _show(queue.on)
	var right: float = c.ui.hud.size.x - 18
	var top: float = c.ui.info_box.position.y + (c.ui.info_box.size.y + 10 if c.ui.info_box.visible else 0.0) + (70.0 if c.part("jobs") and not c.part("jobs").card_eta().is_empty() else 0.0)
	if card:
		var d := queue.on
		slide = move_toward(slide, 0.0, dt * 4.0)
		card.position = Vector2(right - card.size.x + slide * slide * 60.0, top)
		card.modulate.a = 1.0 - slide * slide
		bar.custom_minimum_size.x = (W - 28) * clampf((d.end - c.now) / maxf(0.1, d.time), 0, 1)
		if clock: clock.text = "%d s" % ceili(maxf(0.0, d.end - c.now))
		if AlertQueue.asks(d): # it glows until somebody has had time to look
			var s: StyleBoxFlat = card.get_theme_stylebox("panel")
			s.shadow_color = Color(_color(d), 0.16 + 0.3 * maxf(0.0, 1.0 - (c.now - d.since) / 4.0) * (0.5 + 0.5 * sin(c.now * 7.0)))
	chip.visible = card == null and not queue.aside.is_empty() and c.ui.name_ == "" and c.part("games").view == null
	if chip.visible:
		chip_text.text = "%s   [key:J] Answer" % ("1 request waits" if queue.aside.size() == 1 else "%d requests wait" % queue.aside.size())
		chip.reset_size()
		chip.position = Vector2(right - chip.size.x, top)
	var asks: Array = ([queue.on] + queue.waiting).filter(AlertQueue.asks) if c.ui.name_ not in ["", "chat"] and c.part("games").view == null else []
	behind.visible = not asks.is_empty()
	if behind.visible:
		behind_text.text = "%s: close this screen to answer%s" % [asks[0].title, "" if queue.on.is_empty() else ", %d s" % ceili(maxf(0.0, queue.on.end - c.now))]
		behind.reset_size()
		behind.position = Vector2(24, c.ui.root.size.y - behind.size.y - 24)
	list.position.y = c.ui.tut_card.position.y + (c.ui.tut_card.size.y + 10 if c.ui.tut_card.visible and c.ui.tut != null else 0.0)
	list.visible = c.part("games").view == null
	shift.step(dt)
	for id in tracks: _row(id, tracks[id])

func _color(d: Dictionary) -> Color: return Color(d.color) if d.get("color", "") != "" else Kit.WARM

func _icon(d: Dictionary, side: float) -> Array:
	if d.has("player"): # somebody whose face this game knows
		for peer in c.ents.people:
			var q: Dictionary = c.ents.people[peer]
			if q.get("card", {}).get("id", "") == d.player and c.ents.skin_of(peer).size() > 0: return [Kit.icon(GameView.face(c, {"id": d.player, "peer": peer, "name": q.card.name}), side * 1.6)]
	if d.has("emblem"): return [Kit.icon(Crest.tex(d.emblem.shape, d.emblem.a, d.emblem.b), side)] # of a nation, see crest.gd
	return [Kit.icon(Glyph.tex(d.icon), side)] if Glyph.ART.has(d.get("icon", "")) else []

func _hide() -> void:
	shown = ""
	if card: card.queue_free()
	card = null
	clock = null

func _show(d: Dictionary) -> void:
	_hide()
	shown = d.id
	slide = 1.0
	var a: Array = d.get("answers", [])
	card = PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var look := Kit.box(Color(Kit.BG, 0.94 if a else 0.88), 6, 14, _color(d))
	if a:
		look.border_width_left = 4
		look.shadow_size = 14
	card.add_theme_stylebox_override("panel", look)
	var more := queue.more() if a else 0
	var beside := [] # how long there is to answer, and what waits behind it
	if more > 0: beside.append(Kit.label("+%d" % more, 12, Kit.DIM))
	if a:
		clock = Kit.label("", 13, Kit.DIM)
		beside.append(clock)
	var head := Kit.row(_icon(d, 20) + [Kit.grow(Kit.head(d.title, 14, _color(d)))] + beside, 8)
	var inside := [head]
	if d.has("who"): inside.append(_speech(d))
	elif d.get("text", "") != "": inside.append(Kit.sized(Kit.label(d.text, 14, Kit.TEXT, true), W - 28))
	for r in d.get("rows", []): inside.append(Kit.row([Kit.icon(Glyph.tex(r[0]), 18), Kit.grow(Kit.label(r[1], 13, Kit.DIM)), Kit.label(r[2], 14, Color(r[3]) if r.size() > 3 else Kit.TEXT)], 9))
	if not a.is_empty() and d.has("who") and not d.has("rows"): for i in a.size(): inside.append(_answer(i, a)) # what to say to them, one under the other
	elif not a.is_empty(): inside.append(Kit.row(range(a.size()).map(_answer.bind(a)), 8))
	bar = ColorRect.new()
	bar.color = Color(_color(d), 0.8)
	bar.custom_minimum_size = Vector2(W - 28, 2)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	inside.append(bar)
	card.add_child(Kit.col(inside, 8))
	card.custom_minimum_size.x = W
	c.ui.hud.add_child(card)
	if a:
		c.sfx.play("chime", -10, 1.5)
		Controls.rumble(0.25, 0.12)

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
		box.custom_minimum_size.x = ShiftCard.W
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
	r.box.visible = not (id == "jobs" and shift.visible) and rows.keys().find(id) < (3 if shift.visible else 4) # the rest waits, so the screen stays easy on the eye
	if text == r.said: return
	r.said = text
	r.title.text = d.title
	r.text.text = text
	r.text.visible = text != ""
	r.bar.visible = d.has("count")
	r.bar.custom_minimum_size = Vector2(200.0 * clampf(float(d.get("have", 0)) / maxf(1.0, float(d.get("count", 1))), 0, 1), 3)
