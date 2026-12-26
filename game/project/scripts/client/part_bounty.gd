extends ClientPart
## Bounties on the player's side: the board in the black market, where one is placed or joined. The cards that tell
## everybody and the clock of a running hunt are the shared ones of part_news.gd. The server decides: server/part_bounty.gd.

const RED := Color("#ff5a8a")

var rules: Dictionary = Data.read_json("bounty")
var board := {} ## what the server last said, see board() there
var pick := {"who": "", "pot": 0, "minutes": "15"}
var me := {} ## the hunt this player is in
var at_board := false
var look_at := 0.0
var beat := 0.0

func reset() -> void:
	board = {}
	me = {}
	at_board = false

func screens() -> Dictionary: return {"bounty": {"draw": _draw, "key": 0}}
func service(_shop: String, what: String) -> bool: ## a dealer's button
	if what != "bounty": return false
	open()
	return true
func open() -> void: Net.act("bounty_board", [])

func step(dt: float) -> void:
	if me.get("me", "") == "target" and int(me.near) > 0 and me.grace <= 0.0: # a heart that beats while a hunter is close
		beat -= dt
		if beat <= 0.0:
			beat = 1.1
			for i in 2: c.get_tree().create_timer(i * 0.19).timeout.connect(func(): c.sfx.play("soft", -7.0 - i * 3.0, 0.42))
	look_at -= dt
	if look_at > 0.0: return
	look_at = 0.2
	at_board = false
	if c.view.body != Station.body() or c.player.veh != "": return
	var p: Array = c.player.pos()
	for b in Station.data().black.boards: if Space.dist(p, [b[0], b[1], b[2]]) < 2.4: at_board = true

func says(_t: Dictionary, _it: Dictionary) -> String: return "[key:F] Bounties" if at_board else ""
func key(k: Key) -> bool:
	if k != KEY_F or not at_board: return false
	open()
	return true

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"bounty_board":
			board = d
			if c.ui.name_ == "bounty": c.ui.refresh.call()
			elif c.state == "play" and c.ui.name_ == "" and c.menu == null: c.ui.open("bounty")
		"bounty_placed":
			c.sfx.play("craft", -3, 0.7)
			if c.ui.name_ == "bounty": c.ui.close()
		"bounty_me":
			if d.sighted: c.sfx.play("pop", -5, 1.6)
			me = d
			if c.ui.name_ == "bounty": open()
		"bounty_dropped": if c.ui.name_ == "bounty": c.ui.close()
		"bounty_end":
			me = {}
			c.sfx.play("craft" if d.won > 0 else "soft", -2, 1.0 if d.won > 0 else 0.6)
		_: return false
	return true

# ---------------------------------------------------------------- the board
func _draw() -> void:
	var left := Kit.col([], 10)
	var right := Kit.col([], 8)
	left.custom_minimum_size.x = 440
	right.custom_minimum_size.x = 380
	var money := Kit.label("", 18, Kit.WARM)
	var p := Kit.panel()
	p.add_child(Kit.col([c.ui.title("Bounties", [money]), Kit.row([left, right], 22)], 12))
	c.ui.center(p)
	c.ui.refresh = func():
		money.text = Kit.money(int(c.stats.get("credits", 0)))
		Kit.clear(left)
		Kit.clear(right)
		_place(left)
		_open(right)
	c.ui.refresh.call()

func _choice(text: String, on: bool, f: Callable, off := false) -> Button:
	var b := Kit.button(text, func(): f.call(); c.sfx.play("pop", -10); c.ui.refresh.call(), on)
	b.disabled = off
	return Kit.grow(b)

func _place(to: VBoxContainer) -> void:
	to.add_child(Kit.head("Who", 14, RED))
	var list := Kit.col([], 5)
	var free := {}
	for q in board.who: # [id, name, why not]
		var why: String = q[2] if q[2] != "" else ("you paid for them today" if q[0] in board.paid else "")
		if why == "": free[q[0]] = q[1]
		var b := _choice("", pick.who == q[0], func(): pick.who = q[0], why != "")
		b.custom_minimum_size.y = 38
		var line: HBoxContainer = c.ui.full(Kit.row([Kit.icon(Glyph.tex("skull" if pick.who == q[0] else "people"), 20), Kit.label(q[1], 16, Kit.DIM if why != "" else Kit.TEXT), Kit.space(), Kit.label(why, 13, Kit.DIM)], 9))
		line.offset_left = 10
		line.offset_right = -10
		for k in line.get_children(): k.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.add_child(line)
		list.add_child(b)
	if board.who.is_empty(): list.add_child(Kit.label("Nobody else is here right now.", 14, Kit.DIM))
	if not free.has(pick.who): pick.who = ""
	to.add_child(Kit.scroll(list, 440, 196))
	var credits := int(c.stats.get("credits", 0))
	if int(pick.pot) == 0: pick.pot = int(rules.pots[0])
	to.add_child(Kit.head("Bounty", 14, RED))
	to.add_child(Kit.row(rules.pots.map(func(n): return _choice(Kit.money(int(n)), int(pick.pot) == int(n), func(): pick.pot = int(n), credits < int(n))), 6))
	to.add_child(Kit.head("How long", 14, RED))
	to.add_child(Kit.row(rules.minutes.keys().map(func(m): return _choice("%s min%s" % [m, "" if int(rules.minutes[m]) == 0 else "  +" + Kit.money(int(rules.minutes[m]))], pick.minutes == m, func(): pick.minutes = m)), 6))
	var cost := int(pick.pot) + int(rules.minutes[pick.minutes])
	var go := Kit.button("Choose somebody" if pick.who == "" else "Put %s on %s" % [Kit.money(int(pick.pot)), free[pick.who]], func(): Net.act("bounty_place", [pick.who, int(pick.pot), int(pick.minutes)]), true)
	go.custom_minimum_size.y = 46
	go.disabled = pick.who == "" or credits < cost or board.why != ""
	to.add_child(go)
	var note: String = board.why if board.why != "" else ("That costs %s, you have %s." % [Kit.money(cost), Kit.money(credits)] if credits < cost else "You pay %s. They and everybody else are told, but not who paid. The hunter gets %s, or they keep %s if they last. Nobody loses what they carry." % [Kit.money(cost), Kit.money(int(int(pick.pot) * rules.catcher)), Kit.money(int(int(pick.pot) * rules.survivor))])
	to.add_child(Kit.sized(Kit.label(note, 13, Kit.WARM if board.why != "" or credits < cost else Kit.DIM, true), 440, 54))

func _open(to: VBoxContainer) -> void:
	to.add_child(Kit.head("Running now", 14, RED))
	for h in board.open:
		var sec := int(h.left)
		var about := "%d:%02d left, %d of %d hunters%s" % [sec / 60, sec % 60, h.hunters, h.most, ", %d on guard" % h.guards if h.guards else ""]
		var does := []
		if h.me == "hunter": does = [Kit.button("Drop ship  %s" % Kit.money(int(h.drop)), func(): Net.act("bounty_drop", []), true), Kit.button("Give up", func(): Net.act("bounty_join", [h.id, ""]); open())]
		elif h.me == "guard": does = [Kit.button("Stop guarding", func(): Net.act("bounty_join", [h.id, ""]); open())]
		elif h.me == "":
			if h.no_hunt == "": does.append(Kit.button("Hunt", func(): Net.act("bounty_join", [h.id, "hunter"]), true))
			if h.no_guard == "": does.append(Kit.button("Guard", func(): Net.act("bounty_join", [h.id, "guard"])))
			if does.is_empty(): does.append(Kit.sized(Kit.label(h.no_hunt, 13, Kit.DIM, true), 330))
		else: does = [Kit.label("This is you. Run.", 14, RED)]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Kit.box(Kit.CARD, 4, 11, Color(RED, 0.5)))
		card.add_child(Kit.col([Kit.row([Kit.icon(Glyph.tex("skull"), 22), Kit.label(h.name, 17), Kit.space(), Kit.label(Kit.money(int(h.prize)), 17, Kit.WARM)], 9), Kit.label(about, 13, Kit.DIM), Kit.row(does, 6)], 7))
		to.add_child(card)
	if board.open.is_empty(): to.add_child(Kit.label("Nobody is being hunted.", 14, Kit.DIM))
	if not board.best.is_empty():
		to.add_child(Kit.sized(Control.new(), 0, 4))
		to.add_child(Kit.head("Best hunters", 14, RED))
		for i in board.best.size(): to.add_child(Kit.row([Kit.label("%d" % (i + 1), 14, Kit.DIM), Kit.label(board.best[i].name, 15), Kit.space(), Kit.label("%d caught" % board.best[i].caught, 13, Kit.DIM)], 9))
