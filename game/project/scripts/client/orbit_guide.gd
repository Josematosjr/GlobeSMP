class_name OrbitGuide
extends Control
## Tells whoever sits at a table of Orbit what to do now, so that nobody has to know the game: while people gather, the
## rules in small pictures, who is ready and one large button; during the game one line on what fits and the keys for it.
## game_orbit.gd owns one. now_do() and lobby() are plain functions, for the tests.

const RULES := [ ## cards to show, words
	[[3 * 16 + 6, 3 * 16 + 2, 2 * 16 + 6], "Same color or same number fits"],
	[[-1], "Nothing fits? Draw a card"],
	[[Orbit.ECLIPSE, 16 + Orbit.RETROGRADE, 2 * 16 + Orbit.GRAVITY], "Skip, turn around, next one draws two"],
	[[4 * 16 + Orbit.WORMHOLE, 4 * 16 + Orbit.COLLAPSE], "Fits on everything, you choose the color"],
	[[16 + 9], "Down to two cards? Call Last Light"]]

var view ## game_orbit.gd
var box: PanelContainer
var shown := "" ## what stands there now, to build it anew only when it changes
var key_box: PanelContainer ## the button that waits to be pressed
var beats := false
var t := 0.0
static var games := 0 ## played to the end since the game was started: whoever has played a few needs no pictures

func setup(v) -> void:
	view = v
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

# ------------------------------------------------------------------ what to say
## The state of the lobby for one player: {title, key, note, hot (it waits for this player)}.
static func lobby(r: Dictionary, me: String) -> Dictionary:
	var host: bool = r.host == me
	var mine := {}
	var late := []
	var chief := ""
	for q in r.seats:
		if q.id == me: mine = q
		if q.id == r.host: chief = q.name
		if not q.ready and q.id != r.host: late.append(q.name)
	var called: bool = r.get("called", false)
	if mine.is_empty(): return {}
	if not host:
		if not mine.ready: return {"title": "%s wants to start. Are you ready?" % chief if called else "Ready to play?", "key": "[key:Space] I'm ready", "note": "The game starts when everybody is.", "hot": true}
		var others := late.filter(func(n): return n != mine.name)
		return {"title": "You are ready", "key": "", "note": "Waiting for %s." % _names(others if others else [chief]), "hot": false}
	if late and called: return {"title": "Waiting for %s" % _names(late), "key": "", "note": "It starts by itself as soon as everybody is ready.", "hot": false}
	var free := int(r.get("fill", 0)) - int(r.seats.size())
	return {"title": "%s not ready yet" % (_names(late) + (" is" if late.size() == 1 else " are")) if late else ("Everybody is ready" if r.seats.size() > 1 else "Play now, or wait for friends"),
		"key": "[key:Space] %s" % ("Ask to start" if late else "Start the game"), "note": "%d of the crew will play with you." % free if free > 0 else "", "hot": true}

static func _names(l: Array) -> String: return l[0] if l.size() == 1 else ", ".join(l.slice(0, -1)) + " and " + l[-1]

## What this player should do now: {why, key, hot}, {} when there is nothing to do but watch. n is the state of the
## table with the own hand, may: which cards of the hand can be played, picked: is the chosen one of them?
static func now_do(n: Dictionary, hand: Array, may: Array, mine: bool, who: Callable) -> Dictionary:
	var out := {"why": "", "key": "", "hot": ""}
	if hand.size() in [1, 2] and n.me not in n.safe and (mine or hand.size() == 1): out.hot = "[key:C] Call Last Light!"
	if int(n.bare) >= 0 and n.bare != n.me: out.hot = "[key:R] %s forgot Last Light. Catch them!" % who.call(n.bare)
	if not mine: return out if out.hot != "" else {}
	var any := may.has(true)
	var due := int(n.get("due", 0))
	if due > 0:
		out.why = "Pass it on with one of the bright cards, or draw %d" % due if any else "You have to draw %d" % due
		out.key = "[key:Space] Pass it on   [key:F] Draw %d" % due if any else "[key:Space] Draw %d" % due
	elif int(n.get("drew", -1)) >= 0:
		out.why = "The card you drew fits"
		out.key = "[key:Space] Play it   [key:F] Keep it"
	elif not any:
		out.why = "None of your cards fits on %s" % fitting(n)
		out.key = "[key:Space] Draw a card"
	else:
		out.why = "Play %s" % fitting(n)
		out.key = ("[key:A] [key:D] Choose   " if may.count(true) > 1 else "") + "[key:Space] Play"
	return out

## "blue or a 6"
static func fitting(n: Dictionary) -> String:
	var top := int(n.top)
	var hue: String = Orbit.HUES[int(n.world)]
	if Orbit.of(top) == Orbit.ANY: return hue
	var k := Orbit.kind(top)
	return "%s or %s %s" % [hue, "an" if k in [8, Orbit.ECLIPSE] else "a", str(k) if k < 10 else Orbit.NAMES[k]]

# ------------------------------------------------------------------ showing it
func step(dt: float) -> void:
	t += dt
	if box: _place()

func _place() -> void:
	var lobby_: bool = int(view.round_.phase) == Games.LOBBY
	box.reset_size()
	box.position = Vector2((size.x - box.size.x) / 2.0, size.y - box.size.y - 52.0 if lobby_ else size.y * 0.6 - box.size.y)
	if key_box:
		var beat := 0.5 + 0.5 * sin(t * 4.5)
		key_box.self_modulate = Color(1, 1, 1).lerp(Color(1.35, 1.35, 1.35), beat) if beats else Color.WHITE

func hide_() -> void:
	if box: box.queue_free()
	box = null
	key_box = null
	shown = ""

func _new(what: String) -> bool:
	if shown == what: return false
	hide_()
	shown = what
	return true

func _button(text: String, px: int, hot: bool) -> PanelContainer:
	var p := PanelContainer.new()
	var s := Kit.box(Color(0.12, 0.36, 0.78, 0.96) if not hot else Color(0.62, 0.34, 0.05, 0.96), 5, 8, Kit.GLOW if not hot else Kit.WARM)
	s.set_border_width_all(2)
	s.content_margin_left = 22
	s.content_margin_right = 22
	p.add_theme_stylebox_override("panel", s)
	p.size_flags_horizontal = SIZE_SHRINK_CENTER
	p.add_child(Kit.keys(text, px, Color.WHITE))
	return p

func _center(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func gather() -> void:
	var r: Dictionary = view.round_
	var c = view.c
	var x := lobby(r.merged({"fill": Games.info(r.game).get("fill", 0)}), c.my_id)
	if x.is_empty(): return hide_()
	var pictures: bool = games < 3
	if not _new(str([x, pictures, r.stake, r.seats.map(func(q): return [q.id, q.ready])])): return
	var v := Kit.col([], 10)
	if pictures:
		var rules := Kit.row([], 8)
		for e in RULES: rules.add_child(_rule(e))
		v.add_child(_center(Kit.label("Be the first without cards", 18, Color("#D5C6FF"))))
		v.add_child(rules)
	var people := Kit.row([], 8)
	people.alignment = BoxContainer.ALIGNMENT_CENTER
	for q in r.seats: people.add_child(_seat(q, r))
	v.add_child(people)
	v.add_child(_center(Kit.label(x.title, 20, Color.WHITE if x.hot else Kit.GOOD)))
	if x.key != "":
		key_box = _button(x.key, 24, false)
		v.add_child(key_box)
	beats = x.hot
	var bet := "" if int(r.stake) <= 0 else "Bet: %s each." % Kit.money(int(r.stake))
	var note: String = (x.note + " " + bet).strip_edges()
	if note != "": v.add_child(_center(Kit.label(note, 14, Kit.DIM if bet == "" else Kit.WARM)))
	box = Kit.panel(14)
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_child(v)
	add_child(box)
	_place()

func _seat(q: Dictionary, r: Dictionary) -> Control:
	var col := Kit.GOOD if q.ready else Kit.WARM
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.box(Color(col, 0.14), 5, 6, Color(col, 0.8)))
	var words := Kit.col([Kit.label("You" if q.id == view.c.my_id else q.name, 15), Kit.label("Ready" if q.ready else "Not ready", 13, col)], -2)
	p.add_child(Kit.row([Kit.icon(GameView.face(view.c, q), 34), words, Tick.new(q.ready)], 8))
	return p

## A tick for those who are ready, three dots for the others.
class Tick extends Control:
	var on: bool
	func _init(ready_: bool) -> void:
		on = ready_
		custom_minimum_size = Vector2(26, 26)
		size_flags_vertical = SIZE_SHRINK_CENTER
	func _draw() -> void: OrbitCard.icon(self, "ready" if on else "wait", Vector2(13, 13), 11.0)

class Cards extends Control:
	var cards: Array
	func _init(l: Array) -> void:
		cards = l
		custom_minimum_size = Vector2(150, 84)
	func _draw() -> void:
		var n := cards.size()
		for i in n:
			var k := i - (n - 1) / 2.0
			OrbitCard.draw(self, Vector2(75 + k * 40.0, 44 + absf(k) * 3.0), 0.5, cards[i], k * 0.1)

func _rule(e: Array) -> Control:
	var l := _center(Kit.label(e[1], 14, Kit.TEXT, true))
	l.custom_minimum_size = Vector2(150, 38)
	var p := Kit.card(6)
	p.add_child(Kit.col([Cards.new(e[0]), l], 2))
	return p

## After a card that fits on everything: which color comes next.
func choose(world: int) -> void:
	if not _new("choose%d" % world): return
	beats = false
	var row := Kit.row([], 6)
	for w in 4: row.add_child(Kit.col([World.new(w, w == world), _center(Kit.label(Orbit.called(w), 16, OrbitCard.COLORS[w].lightened(0.35) if w == world else Kit.DIM))], 2))
	var k := Kit.keys("[key:A] [key:D] Choose   [key:Space] Take it", 17, Kit.TEXT)
	k.size_flags_horizontal = SIZE_SHRINK_CENTER
	box = Kit.panel(10)
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_child(Kit.col([_center(Kit.label("Which color comes next?", 19, Color.WHITE)), row, k], 6))
	add_child(box)
	_place()

class World extends Control:
	var w: int
	var on: bool
	func _init(w_: int, on_: bool) -> void:
		w = w_
		on = on_
		custom_minimum_size = Vector2(120, 84)
	func _draw() -> void:
		OrbitCard.planet(self, w, Vector2(60, 42), 32.0 if on else 25.0)
		draw_set_transform(Vector2.ZERO)
		if on: draw_arc(Vector2(60, 42), 39, 0, TAU, 48, Kit.GLOW, 3, true)

## During the game. about: what the chosen card does, if it is a special one.
func advise(x: Dictionary, about: String) -> void:
	if x.is_empty(): return hide_()
	if not _new(str([x, about])): return
	var v := Kit.col([], 6)
	if x.hot != "":
		key_box = _button(x.hot, 20, true)
		v.add_child(key_box)
	beats = true
	if x.why != "": v.add_child(_center(Kit.label(x.why, 19, Color.WHITE)))
	if x.key != "":
		var k := Kit.keys(x.key, 17, Kit.TEXT)
		k.size_flags_horizontal = SIZE_SHRINK_CENTER
		v.add_child(k)
	if about != "": v.add_child(_center(Kit.label(about, 14, Kit.DIM)))
	box = Kit.panel(10)
	box.mouse_filter = MOUSE_FILTER_IGNORE
	box.add_child(v)
	add_child(box)
	_place()
