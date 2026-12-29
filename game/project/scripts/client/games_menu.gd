class_name GamesMenu
extends RefCounted
## Two screens. "games", a page of the menu: a guide to every game and the way to where it is played, then the lobby and
## the results of the game one is in. "game_door": what one sees at a stand in the world, where games are opened and joined.
## While a game that is played on a screen runs, its table takes this place. Every button has a key too.

const W := 940.0
const H := 520.0
const WIDE := 900.0
var c
var part ## part_games.gd
var body: VBoxContainer
var table: Control
var guide := false ## is the guide or a stand shown?
var at := {} ## the stand one is at, see Games.doors(). {}: the page of the menu
var shown := "" ## the game whose page is open, "": all of them

func open(client, p, stand := {}) -> void:
	c = client
	part = p
	at = stand
	fresh()

func _phase() -> int: return int(part.round_.get("phase", -1))

func fresh() -> void:
	var on_table: bool = part.view != null and _phase() in [Games.COUNT, Games.PLAY] and part.view.on_screen()
	if on_table:
		if table: return
		_clear()
		table = part.view.table()
		table.c = c
		table.view = part.view
		c.ui.screen.add_child(table)
		return
	if _phase() < 0:
		if at: _door()
		else: _guide()
		return
	if table or body == null or guide:
		_clear()
		var p := Kit.panel(20)
		body = Kit.col([], 12)
		body.custom_minimum_size = Vector2(W, H)
		p.add_child(body)
		c.ui.center(p)
	Kit.clear(body)
	match _phase():
		Games.LOBBY: _lobby()
		Games.RESULTS: _results()
		_: _running()

func _clear() -> void: # everything but the dark ground behind
	table = null
	body = null
	guide = false
	for n in c.ui.screen.get_children(): if not n is ColorRect:
		c.ui.screen.remove_child(n)
		n.queue_free()

func key(k: Key) -> bool:
	if table and is_instance_valid(table) and table.has_method("key"): return table.key(k)
	var enter := k in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]
	match _phase():
		-1:
			if at.is_empty(): return false
			if enter: Net.act("game", ["open", at.game])
			elif k == KEY_R and at.game == "arena": c.part("arena").find()
			elif k == KEY_F and not _open_here().is_empty(): _enter(_open_here()[0])
			else: return false
			return true
		Games.LOBBY:
			if enter: Net.act("game", ["start" if _host() else "ready"])
			elif k == KEY_X: Net.act("game", ["leave"])
			elif k == KEY_R and _host(): Net.act("game", ["bot"])
			else: return false
			return true
	if k == KEY_X:
		Net.act("game", ["leave"])
		return true
	return false

func _host() -> bool: return part.round_.host == c.my_id
func _tile(on: bool, color: Color) -> StyleBoxFlat: return Kit.box(Color(color, 0.24) if on else Kit.CARD, 6, 12, color if on else Color(Kit.LINE, 0.5))
func _name(r: Dictionary) -> String: return r.title if r.get("title", "") != "" else Games.info(r.game).name
func _color(g: Dictionary) -> Color: return Color(g.color)
func _many(g: Dictionary) -> String: return "%d to %d players" % [int(g.min), int(g.max)]

# ------------------------------------------------------------------ the guide
func _guide() -> void:
	_clear()
	guide = true
	body = Kit.col([], 12)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.custom_minimum_size.x = WIDE
	if shown == "": _all()
	else: _about(Games.info(shown))
	c.ui._menu("games", body)

func go(id: String) -> void:
	shown = id
	c.sfx.play("click", -14)
	fresh()

func _all() -> void:
	body.add_child(Kit.row([Kit.head("Games", 19), Kit.space(), Kit.label("Every game has its place in the world. Go there to play.", 14, Kit.DIM)], 10))
	var g := GridContainer.new()
	g.columns = 4
	for k in ["h_separation", "v_separation"]: g.add_theme_constant_override(k, 12)
	for e in Games.all(): g.add_child(_card(e))
	body.add_child(Kit.grow(g, true))

func _art(id: String, high: float) -> TextureRect:
	var art := TextureRect.new()
	art.texture = load("res://pictures/game_%s.jpg" % id) if ResourceLoader.exists("res://pictures/game_%s.jpg" % id) else null
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.custom_minimum_size.y = high
	return art

func _card(g: Dictionary) -> Button:
	var wait: Array = _rounds(g.id).filter(func(r): return int(r.phase) == Games.LOBBY)
	var words := Kit.col([Kit.head(g.name, 16, _color(g).lightened(0.35)), Kit.label("%s, %s" % [g.tag, _many(g)], 13, Kit.DIM, true), Kit.space(), Kit.label("%s is waiting" % wait[0].seats[0].name if wait else "Being played now" if _rounds(g.id) else "", 13, Kit.WARM)], 3)
	var pad := MarginContainer.new()
	for k in ["left", "right"]: pad.add_theme_constant_override("margin_" + k, 10)
	pad.add_theme_constant_override("margin_bottom", 8)
	pad.add_child(words)
	var b := Kit.pick(Kit.col([_art(g.id, 116), Kit.grow(pad, true)], 8), false, go.bind(g.id), 2)
	b.custom_minimum_size = Vector2(0, 226)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("says", g.name)
	return b

func _rounds(id: String) -> Array: return part.list.filter(func(e): return e.game == id and not e.seats.is_empty())

func _about(g: Dictionary) -> void:
	var back := Kit.button("All games", go.bind(""))
	back.set_meta("back", true)
	body.add_child(Kit.row([back, Kit.head(g.name, 22, _color(g).lightened(0.35)), Kit.label("%s, %s" % [g.tag, _many(g)], 14, Kit.DIM)], 14))
	var where := Kit.col([Kit.head("Where", 14, Kit.DIM)], 6)
	for d in _places(g): where.add_child(_place(d, g))
	for r in _rounds(g.id).slice(0, 4): where.add_child(_row(r, false))
	var side: Array = [where, Kit.grow(c.part("arena").table(), true)] if g.id == "arena" else [Kit.grow(Kit.scroll(where, 0, 0), true)]
	body.add_child(Kit.grow(Kit.row([_words(g, 440), Kit.sized(Kit.col(side, 14), WIDE - 464)], 24), true))

func _words(g: Dictionary, wide: float) -> Control:
	var art := _art(g.id, wide * 0.42)
	art.custom_minimum_size.x = wide
	var v := Kit.col([art, Kit.label(g.text, 16, Kit.TEXT, true)], 9)
	v.custom_minimum_size.x = wide
	for t in g.how: v.add_child(Kit.row([_dot(_color(g)), Kit.grow(Kit.label(t, 14, Kit.TEXT, true))], 10))
	return v

func _places(g: Dictionary) -> Array:
	if g.where == "table": return [Games.table(c.view.body, c.player.pos())]
	return Games.doors().filter(func(d): return d.game == g.id)

## One place where a game is played, with the way and a taxi to it.
func _place(d: Dictionary, g: Dictionary) -> Control:
	var here: bool = c.view.body == int(d.b)
	var far := Vector2(Space.wrap_dx(Data.planets[int(d.b)], d.at[0] - c.player.pos()[0]), d.at[2] - c.player.pos()[2]).length() if here else INF
	var note: String = d.where + (", %d m away" % int(far) if here and far < 10000 else "")
	var leads: bool = part.going.get("id", "") == d.id and part.going.get("at") == d.at
	var acts := [Kit.button("Stop", func(): part.stop(); fresh()) if leads else Kit.button("Show me the way", func(): part.lead(d), true)]
	var ride: ClientPart = c.part("ride")
	if far > 300.0 and ride.cant() == "" and ride.state() == "" and Data.planets[int(d.b)].kind != "belt":
		var to: Dictionary = ride.spot(d.name, int(d.b), d.at)
		acts.append(Kit.button("Taxi  " + Kit.money(ride.fare(to)), func(): ride.call_to("station" if Data.planets[int(d.b)].kind == "station" else "at:%d:%d:%d" % [d.b, d.at[0], d.at[2]])))
	var v := Kit.col([Kit.label(d.name, 16), Kit.label(note, 13, Kit.DIM, true)] + ([Kit.label("Every town has tables too.", 13, Kit.DIM, true)] if g.where == "table" else []), 2)
	var p := Kit.card(9)
	p.add_child(Kit.row([Kit.grow(v)] + acts, 8))
	return p

# ------------------------------------------------------------------ at a stand
func _open_here() -> Array: return _rounds(at.game).filter(func(r): return r.get("door", "") in ["", at.id])

func _door() -> void:
	_clear()
	guide = true
	var g := Games.info(at.game)
	var ranked: bool = g.id == "arena"
	var p := Kit.panel(20)
	body = Kit.col([], 14)
	body.custom_minimum_size = Vector2(W, 0)
	p.add_child(body)
	body.add_child(c.ui.title(at.name, [Kit.label("%s, %s" % [g.tag, _many(g)], 14, Kit.DIM)]))
	var right := Kit.col([], 10)
	if at.has("text"): right.add_child(Kit.label(at.text, 16, Kit.WARM, true))
	var go_ := Kit.sized(Kit.button("Open a game", func(): Net.act("game", ["open", g.id]), true), 200, 46)
	go_.set_meta("first", true)
	right.add_child(Kit.row([go_, cap("Enter")], 10))
	if ranked: right.add_child(Kit.row([Kit.sized(Kit.button("Stop looking" if c.part("arena").looks() else "Find an opponent", c.part("arena").find), 200, 42), cap("R")], 10))
	right.add_child(Kit.head("Open now", 14, Kit.DIM))
	var here := _open_here()
	if here.is_empty(): right.add_child(Kit.label("Nobody is waiting here. Open a game and everybody online is told where to find you." + (" Empty places can be filled by the crew." if g.get("bots", true) else ""), 14, Kit.DIM, true))
	for r in here.slice(0, 4): right.add_child(_row(r, true))
	if ranked: right.add_child(c.part("arena").table())
	body.add_child(Kit.row([_words(g, 480), Kit.grow(right)], 24))
	c.ui.center(p)

func _dot(col: Color) -> Control:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(6, 6)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", Kit.box(col, 3))
	return p

func _row(r: Dictionary, here: bool) -> Control:
	var g := Games.info(r.game)
	var names: Array = r.seats.map(func(q): return q.name)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Kit.box(Kit.CARD, 5, 9, Color(_color(g), 0.5)))
	var waiting: bool = int(r.phase) == Games.LOBBY
	var text := "%s   %d/%d" % [Games.PHASES[int(r.phase)], names.size(), int(g.max)] + ("   Bet %s" % Kit.money(int(r.stake)) if int(r.stake) > 0 else "")
	var b: Button = Kit.button("Join" if waiting else "Watch", func(): _enter(r), waiting) if here else null
	p.add_child(Kit.row([Kit.grow(Kit.col([Kit.label(", ".join(names), 14, Kit.TEXT, true), Kit.label((_name(r) + ", " if _name(r) != g.name else "") + text, 12, Kit.DIM)], 1))] + ([b] if b else []), 10))
	return p

func _enter(r: Dictionary) -> void: Net.act("game", ["join" if int(r.phase) == Games.LOBBY else "watch", r.id])

# ------------------------------------------------------------------ waiting for the start
func _lobby() -> void:
	var r: Dictionary = part.round_
	var g := Games.info(r.game)
	body.add_child(c.ui.title(_name(r), [Kit.label("Close this screen and go on playing. You are told when it starts.", 13, Kit.DIM)]))
	var seats := GridContainer.new()
	seats.columns = 2
	for k in ["h_separation", "v_separation"]: seats.add_theme_constant_override(k, 8)
	for i in int(g.max): seats.add_child(_seat(r, r.seats[i] if i < r.seats.size() else {}, g))
	var right := Kit.col([], 10)
	right.custom_minimum_size.x = 330
	for o in g.get("options", []): if o.id not in r.get("fixed", []): right.add_child(_choice(o.name, Games.choices(o), r.options.get(o.id), func(v): Net.act("game", ["option", o.id, v])))
	if "stake" not in r.get("fixed", []): right.add_child(_choice("Bet of each player", g.get("stakes", [0]).map(func(n): return [n, "For fun" if int(n) == 0 else Kit.money(int(n))]), r.stake, func(v): Net.act("game", ["stake", int(v)])))
	var who := "The winner gets it all."
	if r.options.get("mode", "") == "cup" and r.seats.size() > 3: who = "The winner gets 70 percent, the other one in the final the rest."
	elif r.game == "fort": who = "The side that wins shares it."
	elif g.get("split", [1]).size() > 2: who = "The first three share it."
	if int(r.stake) > 0: right.add_child(Kit.label(who + " Whoever leaves early loses their bet.", 13, Kit.WARM, true))
	body.add_child(Kit.row([Kit.scroll(seats, 560, 380), Kit.grow(right)], 24))
	body.add_child(Kit.space())
	var me: Dictionary = {}
	for q in r.seats: if q.id == c.my_id: me = q
	var foot := Kit.row([Kit.button("Leave", func(): Net.act("game", ["leave"])), cap("X"), Kit.space()], 10)
	if _host():
		if r.seats.size() < int(g.max) and g.get("bots", true): foot.add_child(Kit.row([Kit.button("Add crew", func(): Net.act("game", ["bot"])), cap("R")], 8))
		foot.add_child(Kit.sized(Kit.button("Start", func(): Net.act("game", ["start"]), true), 170, 42))
	elif not me.is_empty(): foot.add_child(Kit.sized(Kit.button("Not ready" if me.ready else "Ready", func(): Net.act("game", ["ready"]), not me.ready), 170, 42))
	foot.add_child(cap("Enter"))
	if r.get("called", false): body.add_child(Kit.label("The host wants to start. It does by itself as soon as everybody is ready.", 15, Kit.WARM))
	body.add_child(foot)

func _seat(r: Dictionary, q: Dictionary, g: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(268, 58)
	p.add_theme_stylebox_override("panel", Kit.box(Kit.CARD if q else Color(0, 0, 0, 0.18), 6, 8, Color(_color(g), 0.7) if q.get("ready", false) else Color(Kit.LINE, 0.4)))
	if q.is_empty():
		p.add_child(Kit.label("Free place", 14, Color(Kit.DIM, 0.6)))
		return p
	var what := "Host" if q.id == r.host else ("Station crew" if q.bot else ("Ready" if q.ready else "Not ready"))
	if q.get("side", "") != "": what = "%s, %s" % [q.side, what.to_lower()]
	var row := Kit.row([Kit.icon(GameView.face(c, q), 40), Kit.grow(Kit.col([Kit.label(q.name, 15), Kit.label(what, 12, Kit.GOOD if q.ready and not q.bot else Kit.DIM)], 0))], 10)
	if _host() and q.id != c.my_id: row.add_child(Kit.button("Remove", func(): Net.act("game", ["drop", q.id])))
	p.add_child(row)
	return p

func _choice(name_: String, choices: Array, now: Variant, f: Callable) -> Control:
	var line := HFlowContainer.new()
	for k in ["h_separation", "v_separation"]: line.add_theme_constant_override(k, 6)
	for q in choices:
		var on := str(q[0]) == str(now) or (q[0] is float and (now is float or now is int) and is_equal_approx(q[0], now))
		var b := Kit.button(q[1], func(): f.call(q[0]), on)
		b.disabled = not _host() and not on
		line.add_child(b)
	return Kit.col([Kit.label(name_, 13, Kit.DIM), line], 5)

# ------------------------------------------------------------------ running elsewhere, and the end
func _running() -> void:
	var g := Games.info(part.round_.game)
	body.add_child(c.ui.title(g.name))
	for t in g.how: body.add_child(Kit.row([_dot(_color(g)), Kit.grow(Kit.label(t, 15, Kit.TEXT, true))], 10))
	body.add_child(Kit.space())
	body.add_child(Kit.row([Kit.button("Stop watching" if part.watching else "Leave the game", func(): Net.act("game", ["leave"])), cap("X"), Kit.label("" if part.watching else "You get everything back that you had before." + (" Your bet is lost." if int(part.round_.pot) > 0 else ""), 13, Kit.DIM)], 10))

func _results() -> void:
	var r: Dictionary = part.round_
	var g := Games.info(r.game)
	body.add_child(c.ui.title(_name(r)))
	var won: Array = r.results.filter(func(e): return int(e.place) == 1).map(func(e): return e.name)
	var me: Dictionary = {}
	for e in r.results: if e.id == c.my_id: me = e
	var line := "You win!" if int(me.get("place", 0)) == 1 else "Not this time" if won.is_empty() else "%s %s" % [" and ".join(won) if won.size() < 3 else ", ".join(won), "win" if won.size() > 1 else "wins"]
	var h := Kit.head(line, 30, _color(g).lightened(0.4))
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(h)
	var rows := Kit.col([], 6)
	for e in r.results:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", _tile(e.id == c.my_id, _color(g)))
		var q: Dictionary = {}
		for x in r.seats: if x.id == e.id: q = x
		var gain := int(e.get("won", 0)) + int(e.get("reward", 0))
		p.add_child(Kit.row([Kit.sized(Kit.head("%d" % int(e.place) if int(e.place) < 99 else "-", 18, Kit.WARM if int(e.place) == 1 else Kit.DIM), 34), Kit.icon(GameView.face(c, q if q else e), 32), Kit.grow(Kit.label(e.name, 16)), Kit.label(str(e.get("note", "")), 14, Kit.DIM), Kit.sized(Kit.label("+" + Kit.money(gain) if gain > 0 else "", 15, Kit.WARM), 90)], 12))
		rows.add_child(p)
	body.add_child(Kit.scroll(rows, W, 330))
	body.add_child(Kit.space())
	body.add_child(Kit.row([Kit.button("Leave", func(): Net.act("game", ["leave"])), cap("X"), Kit.space(), Kit.label("The next round is open in a moment. Stay to play again.", 13, Kit.DIM)], 10))

## The key beside a button.
static func cap(k: String) -> KeyText:
	var x := Kit.keys("[kb:%s]" % k, 13, Kit.DIM) # with a controller the pointer goes to the button beside it
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return x
