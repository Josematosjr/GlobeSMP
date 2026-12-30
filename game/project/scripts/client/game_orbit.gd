extends GameView
## Orbit for somebody who sits at the table: the own cards in the hand, the seated view that leans a little to whoever
## plays, keys, and few words. What everybody sees of the game is orbit_board.gd. The rules: scripts/orbit.gd.

const EYE := Vector3(0, 1.5, 0.1) ## of the seated view, from the chair
const SHOWN := 1.6 ## seconds a sign stays on the screen
const HELD := Vector3(0.02, -0.265, -0.62) ## the middle of the own cards, from the eyes

var now := {} ## how the table stands: counts, top, world, turn, hand...
var board: OrbitBoard
var pick := 0
var turned := false ## it was one's own turn a moment ago
var asks := -1 ## a card that waits for the choice of a world
var world_ := 0 ## and the one that is chosen
var rise := {} ## name of an own card -> how far it is up
var slot := {} ## and its place in the fan, on its way to the right one
var sent := {} ## the card that was played and still waits for the server's word: {"card", "left", "t"}
var signs: Array = [] ## what the last move did, one after the other in the middle of the screen: {"wait", "t", "icon", "text", "col"}
var word := ""
var word_t := 0.0
var hint: KeyText
var guide: OrbitGuide ## what to do now
var arm: MeshInstance3D
var lean := Vector3.ZERO ## yaw, pitch and side: how far the view has gone along by itself
var focus := 0.0
var t := 0.0
var seated := false
var done_ := false ## has the end of this game been counted?

func setup() -> void:
	if guide == null:
		guide = OrbitGuide.new()
		add_child(guide)
		guide.setup(self)
	if hint == null:
		hint = Kit.keys("", 15, Kit.TEXT)
		hint.align = HORIZONTAL_ALIGNMENT_CENTER
		add_child(hint)
		hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		hint.offset_top = -30
		hint.offset_bottom = -6
	_take(d)

func bag() -> bool: return false
func alone() -> bool: return true
func place() -> Array: return []
func chair() -> int:
	var i := my_seat()
	return int(round_.seats[i].get("chair", -1)) if i >= 0 else -1

func news(k: String, x: Dictionary) -> void: if k == "now": _take(x)
func changed() -> void:
	if int(round_.phase) == Games.RESULTS and not done_: OrbitGuide.games += 1
	done_ = int(round_.phase) == Games.RESULTS
	if int(round_.phase) == Games.LOBBY:
		now = {}
		d = {"id": round_.id}
		asks = -1

func hand() -> Array:
	var h: Array = now.get("hand", []).duplicate()
	h.sort()
	if sent: h.erase(sent.card)
	return h
func mine() -> bool: return sent.is_empty() and now.get("turn", -1) == now.get("me", -2) and now.last.is_empty() and playing()
func who(i: int) -> String: return "You" if i == now.get("me", -1) else seat(i).get("name", "")

func fits(card: int) -> bool:
	if not mine(): return false
	var o := Orbit.new()
	o.stack = d.get("stack", true)
	o.pile = [int(now.top)]
	o.world = int(now.world)
	o.due = int(now.due)
	o.drew = int(now.get("drew", -1))
	return o.fits(card)

func _take(x: Dictionary) -> void:
	if not x.has("turn"): return
	var was := now
	now = x
	now.me = d.get("me", -1)
	var ev: Array = now.get("ev", [])
	var own := false ## did the word about the card that was sent come with this?
	if sent and now.get("hand", []).count(sent.card) <= sent.left:
		own = true
		sent = {}
	for e in ev:
		match e[0]:
			"play":
				if not own: c.sfx.play("place", -4, 1.2)
				focus = 1.0
			"draw": c.sfx.play("swish", -10, 1.3)
			"call": c.sfx.play("chime", -8, 1.3)
			"win": c.sfx.play("chime", -2)
			"deal":
				signs.clear()
				slot.clear()
	var says := OrbitSigns.words(ev, now, was if was.has("world") else now, who, int(now.me))
	if says != "": _say(says)
	if was.has("world") and not ev.any(func(e): return e[0] in ["deal", "win"]): _show(ev, was, 0.0 if own else 0.35)
	if now.turn == now.me and was.get("turn", -1) != now.me and now.last.is_empty():
		c.sfx.play("pop", -6, 1.2)
		Controls.rumble(0.35, 0.1)
	asks = -1
	var h := hand()
	pick = clampi(pick, 0, maxi(0, h.size() - 1))
	_aim()

## The choice starts on a card that can be played.
func _aim() -> void:
	var h := hand()
	if mine() and h and not fits(h[mini(pick, h.size() - 1)]): for i in h.size(): if fits(h[i]):
		pick = i
		break

func _say(x: String) -> void:
	word = x
	word_t = 4.0

## What changes for everybody and what hits oneself, large in the middle. The others have their signs at their places.
func _show(ev: Array, was: Dictionary, wait: float) -> void:
	signs = signs.filter(func(x): return x.t < 0.3) # what was not seen yet still comes
	for x in OrbitSigns.read(ev, now, was):
		var q := {"wait": wait, "t": 0.0, "icon": "", "text": "", "col": Color("#FFC46B"), "k": x.k}
		match x.k:
			"world":
				q.icon = "world%d" % x.world
				q.text = Orbit.WORLDS[x.world]
				q.col = OrbitCard.COLORS[x.world].lightened(0.35)
			"way":
				q.icon = "way"
				q.text = "The other way round"
				q.col = Color.WHITE
			"due":
				if x.seat != now.me: continue
				q.text = "+%d for you" % x.n
			"skip":
				if x.seat != now.me: continue
				q.icon = "skip"
				q.text = "You are skipped"
				q.col = Color("#FF9A8C")
				Controls.rumble(0.5, 0.2)
			"draw":
				if not x.forced or x.seat != now.me: continue # others have it at their place on the table
				q.text = "You draw %d" % x.n
		signs.append(q)
		wait += 0.3

# ------------------------------------------------------------------ keys
func key(k: Key) -> bool:
	if chair() < 0: return false
	if k == KEY_X:
		Net.act("game", ["leave"])
		return true
	if int(round_.phase) == Games.LOBBY:
		var host: bool = round_.host == c.my_id
		match k:
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER: Net.act("game", ["start" if host else "ready"])
			KEY_F: if host: Net.act("game", ["bot"])
			KEY_1, KEY_2, KEY_3, KEY_4: Net.act("game", ["emote", k - KEY_1])
			_: return k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_G, KEY_H, KEY_P, KEY_R, KEY_Q]
		return true
	if asks >= 0:
		if k >= KEY_1 and k <= KEY_4: _play(asks, k - KEY_1)
		elif k == KEY_ESCAPE: asks = -1
		elif k in [KEY_A, KEY_LEFT]: world_ = posmod(world_ - 1, 4)
		elif k in [KEY_D, KEY_RIGHT]: world_ = posmod(world_ + 1, 4)
		elif k in [KEY_SPACE, KEY_ENTER]: _play(asks, world_)
		return true
	match k:
		KEY_A, KEY_LEFT: _move(-1)
		KEY_D, KEY_RIGHT: _move(1)
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER: click()
		KEY_F: if mine(): do("draw")
		KEY_C: do("call")
		KEY_R: do("catch")
		KEY_1, KEY_2, KEY_3, KEY_4: Net.act("game", ["emote", k - KEY_1])
		_: return k in [KEY_W, KEY_S, KEY_G, KEY_H, KEY_P, KEY_Q]
	return true

## To the next card. When it is one's turn only those that fit are worth a stop.
func _move(by: int) -> void:
	var h := hand()
	var any := h.any(fits)
	for i in maxi(1, h.size()):
		pick = posmod(pick + by, maxi(1, h.size()))
		if not any or fits(h[pick]): break
	c.sfx.play("click", -20, 1.4)

## The mouse plays the chosen card, its wheel chooses.
func _input(e: InputEvent) -> void:
	if not e is InputEventMouseButton or not e.pressed or chair() < 0 or not c.playing(): return
	match e.button_index:
		MOUSE_BUTTON_LEFT:
			if playing(): click()
			elif int(round_.phase) == Games.LOBBY and (round_.host == c.my_id or not seat(my_seat()).get("ready", true)): key(KEY_SPACE)
		MOUSE_BUTTON_WHEEL_UP: key(KEY_A)
		MOUSE_BUTTON_WHEEL_DOWN: key(KEY_D)
	get_viewport().set_input_as_handled()

func click() -> void:
	var h := hand()
	if asks >= 0: return _play(asks, world_)
	if not mine() or pick >= h.size(): return
	if not h.any(fits): return do("draw") # the only thing one can do
	if not fits(h[pick]):
		c.sfx.play("stone", -14, 1.4)
		_say("That card doesn't fit")
	elif Orbit.of(h[pick]) == Orbit.ANY:
		asks = h[pick]
		world_ = int(now.world)
	else: _play(h[pick], 0)

func _play(card: int, w: int) -> void:
	asks = -1
	if not mine() or not fits(card): return
	sent = {"card": card, "left": now.hand.count(card) - 1, "t": 0.0}
	if board and is_instance_valid(board): # it flies now, not when the server has answered
		board.play_early(card, board.deck.where(_name_of(card)) if board.deck.cards.has(_name_of(card)) else board._taken(chair()))
		c.sfx.play("place", -4, 1.2)
	pick = clampi(pick, 0, maxi(0, hand().size() - 1))
	do("play", [card, w])

func _name_of(card: int, i := -1) -> String: return "own%d:%d" % [card, i if i >= 0 else hand().count(card)]

func _hint() -> String:
	if chair() < 0: return ""
	var talk := "   [key:1] [key:2] [kb:3] [kb:4] Say something"
	match int(round_.phase):
		Games.LOBBY:
			var host: bool = round_.host == c.my_id
			var me := seat(my_seat())
			return (("[key:F] Ask one of the crew to play" if round_.seats.size() < int(round_.get("most", 6)) else "") if host else "[key:Space] Not ready after all" if me.ready else "") + "   [key:B] Rules and bets   [key:X] Get up" + talk
		Games.PLAY:
			if now.is_empty(): return ""
			return "" if mine() else "[key:X] Get up" + talk
		Games.RESULTS: return "Stay for the next game   [key:X] Get up"
	return ""

# ------------------------------------------------------------------ every frame
func step(dt: float) -> void:
	t += dt
	word_t -= dt
	focus = move_toward(focus, 0.0, dt * 0.7)
	if sent:
		sent.t += dt
		if sent.t > 3.0: # no word: it was too late, or the connection hangs. The card comes back
			sent = {}
			if board and is_instance_valid(board): board.take_back()
	for x in signs:
		x.wait -= dt
		if x.wait <= 0.0: x.t += dt
	signs = signs.filter(func(x): return x.t < SHOWN)
	if mine() != turned: # the first turn can come before the word that the game is on
		turned = mine()
		_aim()
	board = part.boards.get(round_.get("id", ""))
	if board and chair() >= 0 and c.view.body == int(board.d.at.b): _seat(dt)
	else: _up()
	var x := _hint() if c.playing() else ""
	if hint.text != x: hint.text = x
	_guide(dt)
	queue_redraw()

func _guide(dt: float) -> void:
	guide.visible = c.playing() and chair() >= 0
	guide.step(dt)
	match int(round_.phase):
		Games.LOBBY: guide.gather()
		Games.PLAY:
			if now.is_empty() or not now.last.is_empty() or not now.has("hand"): return guide.hide_()
			if asks >= 0: return guide.choose(world_)
			var h := hand()
			var about := ""
			if mine() and pick < h.size() and fits(h[pick]) and Orbit.kind(h[pick]) >= 10: about = _about(h[pick])
			guide.advise(OrbitGuide.now_do(now, h, h.map(fits), mine(), who), about)
		_: guide.hide_()

func _about(card: int) -> String: return "%s: %s" % [Orbit.title(card), Orbit.DOES[Orbit.kind(card)]]

func _seat(dt: float) -> void:
	var p: Player = c.player
	var i := chair()
	var yaw := GameSeats.yaw(i)
	var at := OrbitBoard.at_chair(i)
	var mid: Vector3 = c.view.loc([board.d.at.x, board.d.at.y, board.d.at.z])
	if p.sit.is_empty() or not seated:
		if (p.l - mid).length() > 6.0: return # not there yet
		p.yaw = yaw
		p.pitch = -0.4
		seated = true
	if board.mine != i:
		board.mine = i
		for k in board.deck.cards.keys(): if k.begins_with("h%d:" % i): board.deck.drop(k)
	p.sit = {"yaw": yaw}
	p.fly = false
	p.l = mid + at.origin + Vector3(0, 0.02, 0)
	p.vel = Vector3.ZERO
	p.ground = true
	p.peak = p.l.y
	p.yaw = yaw + clampf(angle_difference(yaw, p.yaw), -1.7, 1.7)
	p.pitch = clampf(p.pitch, -1.2, 0.8)
	p.hand.visible = false
	if p.third > 1: p.third = 0 # from the front one sees only cards and backs
	# the view goes along a little with whoever plays and with the card on its way. The player still looks where they want.
	var want := Vector3.ZERO
	if now.has("turn") and p.third == 0:
		var turn := board.chair_of(now.turn)
		var to := at.affine_inverse() * (board.head(turn).lerp(OrbitBoard.PILE, 0.25 + 0.75 * minf(1.0, focus * 1.5)) if turn != i else OrbitBoard.PILE)
		want = Vector3(clampf(angle_difference(angle_difference(yaw, p.yaw), atan2(-to.x, -to.z)), -0.6, 0.6) * 0.14, -0.03 * focus, clampf(to.x, -1, 1) * 0.07)
	lean = lean.lerp(want, 1.0 - exp(-2.4 * dt))
	if p.third > 0: return _cards(null, dt)
	var b := Basis(Vector3.UP, p.yaw + lean.x) * Basis(Vector3.RIGHT, p.pitch + lean.y)
	c.view.cam.transform = Transform3D(b, mid + at * (EYE + Vector3(lean.z, sin(t * 1.3) * 0.004, -0.1 * focus)))
	c.view.cam.fov = lerpf(c.view.cam.fov, 62.0, 0.999)
	_cards(c.view.cam.transform, dt)

## The own cards, fanned in front of the eyes. They follow the view, and the chosen one stands out.
func _cards(eye: Variant, dt: float) -> void:
	var h := hand()
	var i := chair()
	var toward := board.global_transform.affine_inverse()
	var gap := minf(0.1, 0.74 / maxf(1, h.size()))
	var soft := 1.0 - exp(-12.0 * dt)
	var there := {}
	var fresh := 0
	for k in h.size():
		var name_ := _name_of(h[k], h.slice(0, k).count(h[k]))
		there[name_] = true
		var is_new: bool = not board.deck.cards.has(name_)
		var x: float = k - (h.size() - 1) / 2.0
		x = x if is_new else lerpf(slot.get(name_, x), x, soft) # the others close the gap
		slot[name_] = x
		var up: float = lerpf(rise.get(name_, 0.0), 1.0 if k == pick else (0.3 if fits(h[k]) else 0.0), soft) # what can be played stands out of the hand
		rise[name_] = up
		var can := fits(h[k])
		var how := {"stick": true, "lit": 0.42}
		if is_new: # from the deck into the hand, one after the other
			how.merge({"from": OrbitBoard.from_deck(), "arc": 0.12, "wait": fresh * 0.1})
			fresh += 1
		if eye == null: board.deck.put(name_, h[k], board.in_hand(i, k, h.size()), how)
		else:
			var at: Transform3D = eye * Transform3D(Basis(Vector3.BACK, -x * 0.05) * Basis(Vector3.RIGHT, 0.12), HELD + Vector3(x * gap, -absf(x) * absf(x) * 0.0028 + up * 0.055, k * 0.0015 + up * 0.03))
			board.deck.put(name_, h[k], toward * at, how.merged({"glow": 0.9 * up if can and k == pick else 0.0, "dim": 0.0 if can or not mine() else 0.45, "lit": 0.55}, true))
			if k == pick: board.set_meta("own", toward * at)
	for name_ in board.deck.cards.keys(): if name_.begins_with("own") and not there.has(name_):
		board.deck.drop(name_)
		slot.erase(name_)
		rise.erase(name_)

func _up() -> void:
	if not seated: return
	seated = false
	c.player.sit = {}
	c.player.hand.visible = true
	if board and is_instance_valid(board):
		board.mine = -1
		board.remove_meta("own")
		for k in board.deck.cards.keys(): if k.begins_with("own"): board.deck.drop(k)

func done() -> void: _up()

# ------------------------------------------------------------------ few words
func _middle(x: String, y: float, px: int, col: Color, w := 0.0) -> void:
	var f := Kit.bold()
	var at := Vector2(size.x / 2 + w - f.get_string_size(Words.say(x), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2, y)
	draw_string_outline(f, at, Words.say(x), HORIZONTAL_ALIGNMENT_LEFT, -1, px, 7, Color(0.01, 0.02, 0.06, 0.85 * col.a))
	draw_string(f, at, Words.say(x), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

func _draw() -> void:
	if not c.playing() or chair() < 0: return
	if hint.text != "": # the keys stay readable over the cards
		var w: float = hint.rows.map(func(r): return r[2]).max() + 28.0
		draw_rect(Rect2(size.x / 2 - w / 2, size.y - 34, w, 34), Color(0.03, 0.05, 0.12, 0.72))
	match int(round_.phase):
		Games.LOBBY: _middle("Orbit", 74, 30, Color("#B79CFF"))
		Games.COUNT:
			_middle("Be the first without cards", 160, 20, Kit.TEXT)
			_middle(str(maxi(1, ceili(left(round_.until)))), 120, 64, Kit.TEXT)
		Games.PLAY: if not now.is_empty(): _state()
		Games.RESULTS: _end()

func _state() -> void:
	if not now.last.is_empty():
		_middle("%s round, %d points" % ["You win the" if now.last.seat == now.me else who(now.last.seat) + " wins the", int(now.last.points)], 86, 26, Kit.WARM)
		return
	_row()
	_turn_sign()
	_world()
	if word_t > 0: _middle(word, 196, 18, Color(1, 1, 1, minf(1.0, word_t)))
	_signs()
	var h := hand()
	if asks < 0 and not mine() and pick < h.size() and Orbit.kind(h[pick]) >= 10: _middle(_about(h[pick]), 218, 14, Kit.DIM)

const SEAT := 58.0 ## how wide one place in the row is
const TURN := 25.0 ## seconds for one turn, as in round_orbit.gd

## Everybody in the order they play, with their cards. Whoever has the turn stands out, a ring around them runs down.
func _row() -> void:
	var l := []
	for i in round_.seats.size(): if round_.seats[i].state != "out": l.append(i)
	if int(now.get("dir", 1)) < 0: l.reverse()
	var x0 := size.x / 2 - (l.size() - 1) * SEAT / 2.0
	draw_style_box(Kit.box(Color(Kit.BG, 0.72), 5, 0, Color(Kit.LINE, 0.7)), Rect2(x0 - SEAT / 2 - 12, 60, l.size() * SEAT + 24, 50))
	var f := Kit.bold()
	for k in l.size():
		var i: int = l[k]
		var at := Vector2(x0 + k * SEAT - 6, 85)
		var on: bool = i == int(now.turn)
		var r := 19.0 if on else 15.0
		var col := Kit.GLOW if i == int(now.me) else Kit.WARM
		draw_texture_rect(face(c, round_.seats[i]), Rect2(at - Vector2.ONE * r * 0.8, Vector2.ONE * r * 1.6), false, Color.WHITE if on else Color(1, 1, 1, 0.6))
		if on:
			var share := clampf(left(now.ends) / TURN, 0.0, 1.0)
			draw_rect(Rect2(at - Vector2.ONE * r, Vector2.ONE * r * 2.0), Color(col, 0.35), false, 3.0)
			_frame(at, r, share, Kit.BAD if share < 0.3 else col)
		elif i == int(now.me): draw_rect(Rect2(at - Vector2.ONE * r, Vector2.ONE * r * 2.0), Color(Kit.GLOW, 0.8), false, 1.5)
		draw_string_outline(f, at + Vector2(r + 1, r + 2), str(int(now.counts[i])), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0.01, 0.02, 0.06, 0.9))
		draw_string(f, at + Vector2(r + 1, r + 2), str(int(now.counts[i])), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Kit.WARM if int(now.counts[i]) == 1 else Kit.TEXT)

## A square frame that is only drawn as far as there is time left, from the middle of its upper side.
func _frame(at: Vector2, r: float, share: float, col: Color) -> void:
	var way := [Vector2(0, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r), Vector2(-r, -r), Vector2(0, -r)]
	var go := share * r * 8.0
	for i in 5:
		var n: float = way[i].distance_to(way[i + 1])
		if go <= 0.0: return
		draw_line(at + way[i], at + way[i].lerp(way[i + 1], minf(1.0, go / n)), col, 3.0)
		go -= n

## Whose turn it is, in words. One's own can't be missed: the edges of the picture light up, too.
func _turn_sign() -> void:
	var left_ := left(now.ends)
	var own: bool = now.turn == now.me
	var hurry: bool = own and left_ < 8.0
	var x: String = "Your turn" if own else "%s's turn" % who(now.turn)
	if own and left_ < 15.0: x += "   %d" % ceili(left_)
	var px := 24 if own else 17
	var w := Kit.bold().get_string_size(Words.say(x), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 44.0
	if own:
		var beat := 0.5 + 0.5 * sin(t * (9.0 if hurry else 4.0))
		var col := Kit.WARM if hurry else Kit.GLOW
		for i in 4: draw_rect(Rect2(Vector2.ONE * i * 4.0, size - Vector2.ONE * i * 8.0), Color(col, (0.5 + 0.4 * beat) * (1.0 - i / 4.0)), false, 4.0)
		draw_style_box(Kit.box(Color(0.12, 0.36, 0.78, 0.95) if not hurry else Color(0.6, 0.32, 0.06, 0.95), 5, 0, col), Rect2(size.x / 2 - w / 2, 114, w, 36))
	_middle(x, 141 if own else 138, px, Color.WHITE if own else Kit.TEXT)

## The world that has to be matched, always in sight, and who comes next.
func _world() -> void:
	var w := int(now.world)
	var f := Kit.bold()
	var name_ := Orbit.called(w)
	var next := _next()
	var then := "then %s" % ("you" if next == now.me else who(next)) if next >= 0 else ""
	var a := f.get_string_size(Words.say(name_), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	var b := f.get_string_size(Words.say(then), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x if then else 0.0
	var x := -(a + 34.0 + (b + 20.0 if then else 0.0)) / 2.0
	OrbitCard.planet(self, w, Vector2(size.x / 2 + x + 12, 165), 10.0)
	_middle(name_, 172, 18, OrbitCard.COLORS[w].lightened(0.35), x + 32 + a / 2)
	if then: _middle(then, 171, 15, Kit.DIM, x + 32 + a + 20 + b / 2)

func _next() -> int:
	var n: int = round_.seats.size()
	var i := int(now.turn)
	for k in n:
		i = posmod(i + int(now.get("dir", 1)), n)
		if round_.seats[i].state != "out": return i if i != int(now.turn) else -1
	return -1

func _signs() -> void:
	var l := signs.filter(func(x): return x.wait <= 0.0)
	var y := maxf(size.y * 0.37, 262.0)
	for i in l.size():
		var x: Dictionary = l[i]
		var a := minf(1.0, x.t * 8.0) * clampf((SHOWN - x.t) * 3.0, 0.0, 1.0)
		var big := 1.0 + 0.6 * exp(-x.t * 10.0)
		var off := (i - (l.size() - 1) / 2.0) * 190.0
		if x.icon != "":
			draw_set_transform(Vector2(size.x / 2 + off, y), 0.0, Vector2.ONE * big * minf(1.0, a * 1.4))
			OrbitCard.icon(self, x.icon, Vector2.ZERO, 36.0, Color(1, 1, 1, a))
			draw_set_transform(Vector2.ZERO)
		_middle(x.text, y + (64.0 if x.icon != "" else 12.0), int((19 if x.icon != "" else 38) * lerpf(1.0, big, 0.3)), Color(x.col, a), off)

func _end() -> void:
	var y := 110.0
	var best: Array = round_.results.filter(func(e): return int(e.place) == 1)
	if best: _middle("You win!" if best[0].id == c.my_id else "%s wins" % best[0].name, 80, 34, Kit.WARM)
	for e in round_.results:
		var gain := int(e.get("won", 0)) + int(e.get("reward", 0))
		_middle("%s   %s%s" % [e.name, e.get("note", ""), "   +%s" % Kit.money(gain) if gain > 0 else ""], y, 16, Kit.TEXT if e.id != c.my_id else Kit.GLOW)
		y += 24
