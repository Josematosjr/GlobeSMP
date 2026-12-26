extends GameView
## Orbit for somebody who sits at the table: the own cards in the hand, the seated view that leans a little to whoever
## plays, keys, and few words. What everybody sees of the game is orbit_board.gd. The rules: scripts/orbit.gd.

const EYE := Vector3(0, 1.5, 0.1) ## of the seated view, from the chair
const HELD := Vector3(0.02, -0.265, -0.62) ## the middle of the own cards, from the eyes

var now := {} ## how the table stands: counts, top, world, turn, hand...
var board: OrbitBoard
var pick := 0
var asks := -1 ## a card that waits for the choice of a world
var world_ := 0 ## and the one that is chosen
var rise := {} ## card's place in the hand -> how far it is up
var word := ""
var word_t := 0.0
var hint: KeyText
var arm: MeshInstance3D
var lean := Vector3.ZERO ## yaw, pitch and side: how far the view has gone along by itself
var focus := 0.0
var t := 0.0
var seated := false

func setup() -> void:
	if hint == null:
		hint = Kit.keys("", 15, Kit.TEXT)
		hint.align = HORIZONTAL_ALIGNMENT_CENTER
		add_child(hint)
		hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		hint.offset_top = -30
		hint.offset_bottom = -6
	_take(d)

func bag() -> bool: return false
func place() -> Array: return []
func chair() -> int:
	var i := my_seat()
	return int(round_.seats[i].get("chair", -1)) if i >= 0 else -1

func news(k: String, x: Dictionary) -> void: if k == "now": _take(x)
func changed() -> void:
	if int(round_.phase) == Games.LOBBY:
		now = {}
		d = {"id": round_.id}
		asks = -1

func hand() -> Array:
	var h: Array = now.get("hand", []).duplicate()
	h.sort()
	return h
func mine() -> bool: return now.get("turn", -1) == now.get("me", -2) and now.last.is_empty() and playing()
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
	for e in now.get("ev", []):
		match e[0]:
			"play":
				c.sfx.play("place", -4, 1.2)
				focus = 1.0
				if int(e[2]) % 16 >= 10: _say("%s %s %s" % [who(e[1]), "play" if e[1] == now.me else "plays", Orbit.title(e[2])])
			"draw": c.sfx.play("swish", -10, 1.3)
			"caught": _say("%s forgot Last Light. %s noticed." % [who(e[1]), who(e[2])])
			"skip": _say("You are skipped" if e[1] == now.me else "%s is skipped" % who(e[1]))
			"turn": _say("The other way round")
			"call": c.sfx.play("chime", -8, 1.3)
			"leave": _say("%s left the table" % who(e[1]))
			"win": c.sfx.play("chime", -2)
			"deal": _say("New round")
	if now.turn == now.me and was.get("turn", -1) != now.me and now.last.is_empty():
		c.sfx.play("pop", -6, 1.2)
		Controls.rumble(0.35, 0.1)
	asks = -1
	var h := hand()
	pick = clampi(pick, 0, maxi(0, h.size() - 1))
	if mine() and h and not fits(h[pick]): for i in h.size(): if fits(h[i]): # the choice starts on a card that can be played
		pick = i
		break

func _say(x: String) -> void:
	word = x
	word_t = 3.0

# ------------------------------------------------------------------ keys
func key(k: Key) -> bool:
	if chair() < 0: return false
	if k == KEY_X:
		Net.act("game", ["leave"])
		return true
	if int(round_.phase) == Games.LOBBY:
		var host: bool = round_.host == c.my_id
		match k:
			KEY_SPACE, KEY_ENTER: Net.act("game", ["start" if host else "ready"])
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

func _move(by: int) -> void:
	pick = posmod(pick + by, maxi(1, hand().size()))
	c.sfx.play("click", -20, 1.4)

## The mouse plays the chosen card, its wheel chooses.
func _input(e: InputEvent) -> void:
	if not e is InputEventMouseButton or not e.pressed or chair() < 0 or not c.playing(): return
	match e.button_index:
		MOUSE_BUTTON_LEFT: if playing(): click()
		MOUSE_BUTTON_WHEEL_UP: key(KEY_A)
		MOUSE_BUTTON_WHEEL_DOWN: key(KEY_D)
	get_viewport().set_input_as_handled()

func click() -> void:
	var h := hand()
	if asks >= 0: return _play(asks, world_)
	if not mine() or pick >= h.size(): return
	if not fits(h[pick]):
		c.sfx.play("stone", -14, 1.4)
		_say("That card doesn't fit")
	elif Orbit.of(h[pick]) == Orbit.ANY:
		asks = h[pick]
		world_ = int(now.world)
	else: _play(h[pick], 0)

func _play(card: int, w: int) -> void:
	asks = -1
	do("play", [card, w])

func _hint() -> String:
	if chair() < 0: return ""
	var talk := "   [key:1] [key:2] [kb:3] [kb:4] Say something"
	match int(round_.phase):
		Games.LOBBY:
			var host: bool = round_.host == c.my_id
			var me := seat(my_seat())
			return ("[key:Space] Start" + ("   [key:F] Ask one of the crew to play" if round_.seats.size() < int(round_.get("most", 6)) else "") if host else "[key:Space] %s" % ("Not ready" if me.ready else "Ready")) + "   [key:B] Rules and bets   [key:X] Get up" + talk
		Games.PLAY:
			if now.is_empty(): return ""
			if asks >= 0: return "[key:A] [key:D] Choose the next world   [key:Space] Take it"
			var x := ""
			if mine(): x = "[key:A] [key:D] Choose   [key:Space] Play   [key:F] %s" % ("Draw %d" % now.due if now.due > 0 else ("Pass" if int(now.get("drew", -1)) >= 0 else "Draw"))
			if hand().size() <= 2 and now.me not in now.safe and now.last.is_empty(): x += "   [key:C] Last Light"
			if now.bare >= 0 and now.bare != now.me: x += "   [key:R] Catch %s" % who(now.bare)
			return x if x else "[key:X] Get up" + talk
		Games.RESULTS: return "Stay for the next game   [key:X] Get up"
	return ""

# ------------------------------------------------------------------ every frame
func step(dt: float) -> void:
	t += dt
	word_t -= dt
	focus = move_toward(focus, 0.0, dt * 0.7)
	board = part.boards.get(round_.get("id", ""))
	if board and chair() >= 0 and c.view.body == int(board.d.at.b): _seat(dt)
	else: _up()
	var x := _hint() if c.playing() else ""
	if hint.text != x: hint.text = x
	queue_redraw()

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
	if p.third > 0: return _cards(null)
	var b := Basis(Vector3.UP, p.yaw + lean.x) * Basis(Vector3.RIGHT, p.pitch + lean.y)
	c.view.cam.transform = Transform3D(b, mid + at * (EYE + Vector3(lean.z, sin(t * 1.3) * 0.004, -0.1 * focus)))
	c.view.cam.fov = lerpf(c.view.cam.fov, 62.0, 0.999)
	_cards(c.view.cam.transform)

## The own cards, fanned in front of the eyes. They follow the view, and the chosen one stands out.
func _cards(eye: Variant) -> void:
	var h := hand()
	var i := chair()
	var toward := board.global_transform.affine_inverse()
	var gap := minf(0.1, 0.74 / maxf(1, h.size()))
	for k in 24:
		var name_ := "own%d" % k
		if k >= h.size():
			if board.deck.cards.has(name_): board.deck.drop(name_)
			continue
		var x := k - (h.size() - 1) / 2.0
		var up: float = lerpf(rise.get(k, 0.0), 1.0 if k == pick else 0.0, 0.25)
		rise[k] = up
		var can := fits(h[k])
		if eye == null: board.deck.put(name_, h[k], board.in_hand(i, k, h.size()), {"lit": 0.42})
		else:
			var at: Transform3D = eye * Transform3D(Basis(Vector3.BACK, -x * 0.05) * Basis(Vector3.RIGHT, 0.12), HELD + Vector3(x * gap, -absf(x) * absf(x) * 0.0028 + up * 0.055, k * 0.0015 + up * 0.03))
			board.deck.put(name_, h[k], toward * at, {"stick": true, "glow": 0.9 * up if can else 0.0, "dim": 0.0 if can or not mine() else 0.45, "lit": 0.55})
			if k == pick: board.set_meta("own", toward * at)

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
	var at := Vector2(size.x / 2 + w - f.get_string_size(x, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x / 2, y)
	draw_string_outline(f, at, x, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 7, Color(0.01, 0.02, 0.06, 0.85))
	draw_string(f, at, x, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

func _draw() -> void:
	if not c.playing() or chair() < 0: return
	if hint.text != "": # the keys stay readable over the cards
		var w: float = hint.rows.map(func(r): return r[2]).max() + 28.0
		draw_rect(Rect2(size.x / 2 - w / 2, size.y - 34, w, 34), Color(0.03, 0.05, 0.12, 0.72))
	match int(round_.phase):
		Games.LOBBY:
			_middle("Orbit", 74, 30, Color("#B79CFF"))
			_middle("%d at the table%s" % [round_.seats.size(), ". Bet: %s each" % Kit.money(int(round_.stake)) if int(round_.stake) > 0 else ""], 100, 15, Kit.TEXT)
		Games.COUNT: _middle(str(maxi(1, ceili(left(round_.until)))), 120, 64, Kit.TEXT)
		Games.PLAY: if not now.is_empty(): _state()
		Games.RESULTS: _end()

func _state() -> void:
	if not now.last.is_empty():
		_middle("%s round, %d points" % ["You win the" if now.last.seat == now.me else who(now.last.seat) + " wins the", int(now.last.points)], 86, 26, Kit.WARM)
		return
	var left_ := left(now.ends)
	if now.turn == now.me: _middle("Your turn" + ("   %d" % ceili(left_) if left_ < 10 else ""), 78, 26, Kit.WARM if left_ < 10 else Kit.GLOW)
	else: _middle("%s's turn" % who(now.turn), 74, 17, Kit.TEXT)
	if word_t > 0: _middle(word, 106, 19, Color(1, 1, 1, minf(1.0, word_t)))
	var h := hand()
	if asks >= 0:
		for w in 4:
			var at := Vector2(size.x / 2 + (w - 1.5) * 120, size.y * 0.52)
			OrbitCard.planet(self, w, at, 40.0 if w == world_ else 30.0)
			draw_set_transform(Vector2.ZERO)
			if w == world_: draw_arc(at, 50, 0, TAU, 48, Kit.GLOW, 3, true)
			_middle(Orbit.WORLDS[w], at.y + 74, 16, OrbitCard.COLORS[w].lightened(0.35), (w - 1.5) * 120)
	elif pick < h.size() and Orbit.kind(h[pick]) >= 10: _middle("%s: %s" % [Orbit.title(h[pick]), Orbit.DOES[Orbit.kind(h[pick])]], 130, 14, Kit.DIM)

func _end() -> void:
	var y := 110.0
	var best: Array = round_.results.filter(func(e): return int(e.place) == 1)
	if best: _middle("You win!" if best[0].id == c.my_id else "%s wins" % best[0].name, 80, 34, Kit.WARM)
	for e in round_.results:
		var gain := int(e.get("won", 0)) + int(e.get("reward", 0))
		_middle("%s   %s%s" % [e.name, e.get("note", ""), "   +%s" % Kit.money(gain) if gain > 0 else ""], y, 16, Kit.TEXT if e.id != c.my_id else Kit.GLOW)
		y += 24
