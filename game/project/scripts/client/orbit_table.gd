class_name OrbitTable
extends Control
## The table of Orbit on the screen: everybody around, the pile in the middle, the own cards below. Mouse or keys.

const HAND_Y := 124.0
var c
var view ## game_orbit.gd
var flying: Array = [] ## cards on their way: {card, from, to, t, spin, small}
var pick := 0
var asks := -1 ## a card that waits for the choice of a world
var rise := {} ## card's place in the hand -> how far it is up
var pulse := 0.0
var word := ""
var word_t := 0.0
var bumps := {} ## seat -> seconds since something happened to it
var hint: KeyText
var hits: Array = [] ## [Rect2, Callable] for the mouse

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	hint = Kit.keys("", 14, Kit.TEXT)
	hint.align = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -32
	hint.offset_bottom = -6
	var x: Button = c.ui._esc()
	add_child(x)
	x.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 18)
	var l := Kit.row([Kit.button("Leave the game", func(): Net.act("game", ["leave"])), GamesMenu.cap("X")], 8)
	add_child(l)
	l.position = Vector2(18, 18)
	_best()

func n() -> Dictionary: return view.now
func hand() -> Array:
	var h: Array = n().get("hand", []).duplicate()
	h.sort()
	return h
func mine() -> bool: return n().get("turn", -1) == n().get("me", -2) and n().last.is_empty() and view.playing()

func fits(card: int) -> bool:
	if not mine(): return false
	var o := Orbit.new()
	o.stack = view.d.get("stack", true)
	o.pile = [int(n().top)]
	o.world = int(n().world)
	o.due = int(n().due)
	o.drew = int(n().get("drew", -1))
	return o.fits(card)

func _best() -> void: # the choice starts on a card that can be played
	var h := hand()
	pick = clampi(pick, 0, maxi(0, h.size() - 1))
	if mine() and h and not fits(h[pick]): for i in h.size(): if fits(h[i]):
		pick = i
		break

# ------------------------------------------------------------------ news
func told(was: Dictionary, now: Dictionary) -> void:
	for e in now.get("ev", []):
		match e[0]:
			"play":
				flying.append({"card": e[2], "from": _seat_at(e[1]) if e[1] != now.me else Vector2(size.x / 2, size.y - 120), "to": _pile(), "t": 0.0})
				c.sfx.play("place", -4, 1.2)
				if e[2] % 16 >= 10: _say("%s %s" % [_does(e[1], "play"), Orbit.title(e[2])])
				bumps[e[1]] = 0.0
			"draw", "caught":
				var who: int = e[1]
				bumps[who] = 0.0
				if e[0] == "caught": _say("%s forgot Last Light. %s noticed." % [_name(who), _name(e[2])])
				else: for i in mini(4, int(e[2])): flying.append({"card": -1, "from": _deck(), "to": _seat_at(who) if who != now.me else Vector2(size.x / 2, size.y - 90), "t": -0.12 * i})
				c.sfx.play("swish", -10, 1.3)
			"skip": _say("You are skipped" if e[1] == now.me else "%s is skipped" % _name(e[1]))
			"turn": _say("The other way round")
			"call":
				_say("%s: Last Light!" % _name(e[1]))
				bumps[e[1]] = 0.0
				c.sfx.play("chime", -8, 1.3)
			"leave": _say("%s left the table" % _name(e[1]))
			"win": c.sfx.play("chime", -2)
			"deal": _say("New round")
	if now.turn == now.me and was.get("turn", -1) != now.me and now.last.is_empty(): c.sfx.play("pop", -6, 1.2)
	asks = -1
	_best()

func _say(t: String) -> void:
	word = t
	word_t = 2.6
func _does(i: int, what: String) -> String: return "You " + what if i == n().me else "%s %ss" % [_name(i), what]
func _name(i: int) -> String: return "You" if i == n().me else view.seat(i).get("name", "")

# ------------------------------------------------------------------ asking
func key(k: Key) -> bool:
	var h := hand()
	if asks >= 0:
		if k >= KEY_1 and k <= KEY_4: _play(asks, k - KEY_1)
		elif k == KEY_ESCAPE: asks = -1
		elif k in [KEY_A, KEY_LEFT]: pulse = posmod(int(pulse) - 1, 4)
		return true
	match k:
		KEY_A, KEY_LEFT: pick = posmod(pick - 1, maxi(1, h.size()))
		KEY_D, KEY_RIGHT: pick = posmod(pick + 1, maxi(1, h.size()))
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_W, KEY_UP: if pick < h.size(): _try(h[pick])
		KEY_F, KEY_S, KEY_DOWN: view.do("draw")
		KEY_C: view.do("call")
		KEY_V: view.do("catch")
		KEY_X: Net.act("game", ["leave"])
		_: return false
	return true

func _try(card: int) -> void:
	if not mine(): return
	if not fits(card):
		c.sfx.play("stone", -14, 1.4)
		_say("That card doesn't fit")
	elif Orbit.of(card) == Orbit.ANY: asks = card
	else: _play(card, 0)

func _play(card: int, w: int) -> void:
	asks = -1
	view.do("play", [card, w])

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		for i in range(hand().size() - 1, -1, -1): if asks < 0 and _card_rect(i).has_point(e.position):
			pick = i
			return
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		for h in range(hits.size() - 1, -1, -1): if hits[h][0].has_point(e.position): return hits[h][1].call()

# ------------------------------------------------------------------ places
func _u() -> float: return clampf(size.y / 900.0, 0.6, 1.5)
func _mid() -> Vector2: return Vector2(size.x / 2, size.y * 0.43)
func _pile() -> Vector2: return _mid() + Vector2(64, 0) * _u()
func _deck() -> Vector2: return _mid() - Vector2(64, 0) * _u()
func _seat_at(i: int) -> Vector2:
	var many: int = n().counts.size()
	var me: int = maxi(0, n().me)
	var k := posmod(i - me, many)
	if n().me >= 0 and k == 0: return Vector2(size.x * 0.5, size.y - 250 * _u())
	var a := PI * 0.5 + TAU * k / many
	return _mid() + Vector2(cos(a) * size.y * 0.56, sin(a) * size.y * 0.31) + Vector2(0, 6) * _u()
func _card_at(i: int) -> Vector2:
	var h := hand().size()
	var gap := minf(92.0 * _u(), size.x * 0.78 / maxf(1, h))
	var x := (i - (h - 1) / 2.0)
	return Vector2(size.x / 2 + x * gap, size.y - HAND_Y * _u() + absf(x) * absf(x) * 1.2 * _u() - rise.get(i, 0.0) * 34.0 * _u())
func _card_rect(i: int) -> Rect2:
	var s := OrbitCard.SIZE * _u() * 1.06
	return Rect2(_card_at(i) - s / 2, s + Vector2(0, 40))

# ------------------------------------------------------------------ drawing
func _process(dt: float) -> void:
	if n().is_empty(): return
	pulse += dt
	word_t -= dt
	for f in flying: f.t += dt * 3.2
	flying = flying.filter(func(f): return f.t < 1.0)
	for i in hand().size(): rise[i] = move_toward(rise.get(i, 0.0), 1.0 if i == pick and mine() else (0.35 if i == pick else 0.0), dt * 7.0)
	for k in bumps.keys():
		bumps[k] += dt
		if bumps[k] > 0.6: bumps.erase(k)
	var t := ""
	if n().me < 0: t = "You are watching"
	elif asks >= 0: t = "[key:1] Earth   [key:2] Oruna   [key:3] Ashka   [key:4] Mirel"
	else:
		if mine(): t = "[key:A] [key:D] Choose   [key:Space] Play   [key:F] %s" % ("Draw %d" % n().due if n().due > 0 else ("Pass" if int(n().get("drew", -1)) >= 0 else "Draw"))
		if hand().size() <= 2 and n().me not in n().safe: t += "   [key:C] Last Light"
		if n().bare >= 0 and n().bare != n().me: t += "   [key:V] Catch %s" % _name(n().bare)
	if hint.text != t: hint.text = t
	queue_redraw()

func _draw() -> void:
	if n().is_empty(): return
	hits.clear()
	var u := _u()
	var mid := _mid()
	var w: int = n().world
	var col: Color = OrbitCard.COLORS[w]
	# the room is dark, the table a disc of space with rings in the colour of the world that is on top
	var far := size.y * 0.52
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.018, 0.05, 0.86))
	draw_set_transform(mid, 0, Vector2(1.18, 0.74))
	draw_circle(Vector2.ZERO, far + 10 * u, Color(Kit.LINE, 0.35), true, -1, true)
	draw_circle(Vector2.ZERO, far, Color("#0B1230"), true, -1, true)
	draw_circle(Vector2.ZERO, far * 0.42, Color(col, 0.07), true, -1, true)
	draw_arc(Vector2.ZERO, far, 0, TAU, 96, Color(Kit.LINE, 0.95), 3, true)
	for i in 46: # stars, always the same
		var q := Vector2.from_angle(i * 2.39996) * far * sqrt((i + 0.5) / 46.0) * 0.97
		draw_circle(q, (1.0 + i % 3 * 0.5) * u, Color(0.8, 0.88, 1.0, 0.25 + 0.2 * sin(pulse * 0.8 + i)))
	for i in 3: draw_arc(Vector2.ZERO, far * (0.42 + i * 0.19), 0, TAU, 80, Color(col, 0.4 - i * 0.08), 2, true)
	for i in 3: # small worlds go round the way the turn goes
		var a: float = pulse * n().dir * (0.5 - i * 0.1) + i * 2.1
		var q := Vector2.from_angle(a) * far * (0.42 + i * 0.19) * Vector2(1.18, 0.74)
		draw_set_transform(Vector2.ZERO)
		for k in 6: draw_circle(mid + (q / Vector2(1.18, 0.74)).rotated(-k * 0.05 * n().dir) * Vector2(1.18, 0.74), (5 + i * 2 - k * 0.7) * u, Color(col.lightened(0.3), 0.9 if k == 0 else 0.3 - k * 0.05), true, -1, true)
	draw_set_transform(Vector2.ZERO)
	for i in n().counts.size(): if i != n().me: _person(i, u)
	# deck and pile
	var must: bool = mine() and not hand().any(fits)
	for i in 3: OrbitCard.draw(self, _deck() + Vector2(-i, -i) * 2.5 * u, u * 1.05, -1, 0.0, (0.6 + 0.4 * sin(pulse * 5.0)) if must and i == 0 else 0.0)
	if mine() and int(n().get("drew", -1)) < 0: hits.append([Rect2(_deck() - OrbitCard.SIZE * u * 0.55, OrbitCard.SIZE * u * 1.1), func(): view.do("draw")])
	var landing := flying.filter(func(f): return f.card == int(n().top) and f.t < 1.0)
	if landing.is_empty(): OrbitCard.draw(self, _pile(), u * 1.12, int(n().top), 0.04)
	if Orbit.of(int(n().top)) == Orbit.ANY: _wish(w, _pile() + Vector2(0, 96) * u, u)
	if n().due > 0: _line("+%d" % n().due, _mid() + Vector2(0, -104) * u, 30, Kit.WARM)
	_middle(u, must)
	if n().me >= 0: _hand(u)
	for f in flying:
		var t := clampf(f.t, 0, 1)
		if f.t < 0: continue
		var e := t * t * (3 - 2 * t)
		OrbitCard.draw(self, f.from.lerp(f.to, e) + Vector2(0, -sin(t * PI) * 50 * u), u * lerpf(0.7, 1.1, e) if f.card >= 0 else u * lerpf(1.0, 0.5, e), f.card, (1 - e) * 1.2)
	if asks >= 0: _ask(u)

func _line(t: String, at: Vector2, px: int, col: Color, font: Font = null) -> void:
	if font == null: font = Kit.bold()
	px = int(px * _u())
	var wide := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string_outline(font, at + Vector2(-wide / 2, px * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Color(0.01, 0.02, 0.06, 0.9))
	draw_string(font, at + Vector2(-wide / 2, px * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

func _wish(w: int, at: Vector2, u: float) -> void:
	OrbitCard.planet(self, w, at + Vector2(-34, 0) * u, 11 * u)
	_line(Orbit.WORLDS[w], at + Vector2(16, 0) * u, 16, OrbitCard.COLORS[w].lightened(0.35))

func _middle(u: float, must: bool) -> void:
	var last: Dictionary = n().last
	var at := _mid() + Vector2(0, 132) * u
	if not last.is_empty():
		_line("%s %s the round: %d points" % [_name(last.seat), "win" if last.seat == n().me else "wins", last.points], at, 24, Kit.WARM)
	elif word_t > 0: _line(word, at, 20, Color(Kit.TEXT, minf(1.0, word_t * 2)))
	elif must: _line("Nothing fits: draw a card" if int(n().get("drew", -1)) < 0 else "Still nothing: pass", at, 20, Kit.GLOW)
	else: _line("Your turn" if mine() else "%s's turn" % _name(n().turn), at, 20, Kit.GLOW if mine() else Kit.DIM)
	var left: float = view.left(n().ends)
	if last.is_empty() and left < 10.0 and view.playing(): _line(str(int(ceil(left))), _mid() + Vector2(0, 162) * u, 18, Kit.WARM if left < 5 else Kit.DIM)

func _person(i: int, u: float) -> void:
	var q: Dictionary = view.seat(i)
	var at := _seat_at(i)
	var gone: bool = q.get("state", "in") != "in"
	var on: bool = n().turn == i and n().last.is_empty()
	var b: float = bumps.get(i, 1.0)
	var s := 34.0 * u * (1.0 + 0.18 * maxf(0.0, 1.0 - b * 2.0))
	var many: int = n().counts[i]
	for k in mini(many, 12): # their cards, from behind
		var x := k - (mini(many, 12) - 1) / 2.0
		OrbitCard.draw(self, at + Vector2(x * 13.0, 54 + absf(x) * 1.6) * u, u * 0.42, n().last.hands[i][k] if not n().last.is_empty() and n().last.hands[i].size() > k else -1, x * 0.05)
	if on: draw_style_box(OrbitCard._style("seat", Color(0.36, 0.88, 1.0, 0.2), Kit.GLOW, 3, 8), Rect2(at - Vector2(s, s) - Vector2(6, 6), Vector2(s, s) * 2 + Vector2(12, 12)))
	draw_texture_rect(GameView.face(c, q), Rect2(at - Vector2(s, s), Vector2(s, s) * 2), false, Color(0.4, 0.45, 0.6) if gone else Color.WHITE)
	_line(q.get("name", ""), at + Vector2(0, -50) * u, 17, Kit.DIM if gone else Kit.TEXT)
	_line("left" if q.get("state", "") == "out" else ("away" if gone else str(many)), at + Vector2(56, 0) * u, 22, Kit.WARM if many < 3 else Kit.DIM)
	if i in n().safe: _line("Last Light", at + Vector2(0, 94) * u, 14, Kit.GLOW)
	if int(view.round_.options.get("goal", 1)) > 1: _line("%d points" % n().points[i], at + Vector2(0, -70) * u, 13, Kit.DIM)
	if n().bare == i: hits.append([Rect2(at - Vector2(s, s) * 1.5, Vector2(s, s) * 3), func(): view.do("catch")])

func _hand(u: float) -> void:
	var h := hand()
	for pass_ in 2: for i in h.size():
		if (i == pick) != (pass_ == 1): continue
		var x := i - (h.size() - 1) / 2.0
		var ok := fits(h[i])
		OrbitCard.draw(self, _card_at(i), u * (1.06 + 0.08 * rise.get(i, 0.0)), h[i], x * 0.022, 0.9 if i == pick and ok else 0.0, 0.0 if ok or not mine() else 0.5)
		hits.append([_card_rect(i), _try.bind(h[i])])
	if h and pick < h.size() and Orbit.kind(h[pick]) >= 10: _line("%s: %s" % [Orbit.title(h[pick]), Orbit.DOES[Orbit.kind(h[pick])]], Vector2(size.x / 2, size.y - 238 * u), 16, Kit.TEXT)
	if int(view.round_.options.get("goal", 1)) > 1: _line("Your points: %d" % n().points[n().me], Vector2(120 * u, size.y - 124 * u), 16, Kit.DIM)

func _ask(u: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.015, 0.04, 0.6))
	draw_style_box(OrbitCard._style("ask", Color("#0A1024"), Kit.LINE, 2, 8), Rect2(_mid() - Vector2(320, 150) * u, Vector2(640, 260) * u))
	_line("Which world comes next?", _mid() + Vector2(0, -110) * u, 26, Kit.TEXT)
	for i in 4:
		var at := _mid() + Vector2((i - 1.5) * 150, 0) * u
		var over := at.distance_to(get_local_mouse_position()) < 60 * u
		OrbitCard.planet(self, i, at, (52 if over else 46) * u)
		_line("%d  %s" % [i + 1, Orbit.WORLDS[i]], at + Vector2(0, 80) * u, 18, OrbitCard.COLORS[i].lightened(0.35))
		hits.append([Rect2(at - Vector2(60, 60) * u, Vector2(120, 150) * u), _play.bind(asks, i)])
