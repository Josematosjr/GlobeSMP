extends ClientPart
## Group games on the player's side: the Games screen, the game one is in, invitations. The server decides: server/part_games.gd.

var round_ := {} ## the game this player is in or watches, see Round.card()
var watching := false
var list: Array = [] ## all games that are open or run
var best := {} ## own records
var view: GameView
var menu: GamesMenu
var again := 0.0
var boards := {} ## round id -> OrbitBoard: games at tables close by, whoever plays them

func screens() -> Dictionary: return {"games": {"draw": draw, "key": KEY_B, "tab": ["games", "Games", "B"]}}

func reset() -> void:
	_end()
	for id in boards.keys(): _off(id)
	round_ = {}
	list = []
	watching = false

func draw() -> void:
	menu = GamesMenu.new()
	menu.open(c, self)
	Net.act("game", ["look", true])

func msg(kind: String, d: Variant) -> bool:
	if kind == "game":
		_news(d[0], d[1])
		return true
	if kind == "board":
		if d.k == "gone": _off(d.id)
		elif boards.has(d.id): boards[d.id].msg(d)
		elif d.k == "set":
			var b := OrbitBoard.new()
			b.c = c
			b.d = d
			add_child(b)
			b.setup()
			boards[d.id] = b
		return true
	if kind != "games": return false
	match d.k:
		"list":
			list = d.rounds
			if d.has("best"): best = d.best
			_fresh()
		"round":
			var before := int(round_.get("phase", -1))
			var same: bool = round_.get("id", "") == d.round.id
			round_ = d.round
			watching = d.watching
			var sits: bool = Games.info(round_.game).where == "table"
			if view and (not same or int(round_.phase) == Games.LOBBY and not sits): _end()
			if sits and view == null:
				if c.ui.name_ == "games": c.ui.close()
				_make(round_.game, {"id": round_.id})
			if view:
				view.round_ = round_
				view.watching = watching
				view.changed()
			if int(round_.phase) == Games.RESULTS and before == Games.PLAY and not sits: _results()
			if int(round_.phase) == Games.LOBBY and before == Games.RESULTS and c.ui.name_ == "games" and Games.info(round_.game).get("where", "") != "table": c.ui.open("games")
			_fresh()
			_line()
		"show": if not seated() and c.ui.name_ == "" and c.menu == null and c.state == "play": c.ui.open("games")
		"out":
			_end()
			round_ = {}
			if d.why != "": c.ui.tip(d.why)
			_fresh()
			_line()
		"fly":
			c.player.can_fly = d.may
			c.player.fly = d.on
		"turn":
			c.player.yaw = d.yaw
			c.player.pitch = 0.0
	return true

func _news(k: String, d: Dictionary) -> void:
	if k != "facts":
		if view: view.news(k, d)
		return
	if view and view.d.get("id", "") != d.id: _end()
	if view == null:
		_make(d.game, d)
		if not seated():
			if c.ui.name_ == "games": c.ui.close()
			for q in c.part("news").waiting.duplicate(): c.part("news").drop(q.id) # nobody can go there now
			c.cine.queue.clear() # the names of lands come another time
			c.cine.titles.clear()
			c.cine.title_t = maxf(c.cine.title_t, 5.0)
	else:
		view.d = d
		view.setup()

## Does this player sit at a table in the world?
func seated() -> bool: return Games.info(round_.get("game", "")).get("where", "") == "table"

func _make(game: String, d: Dictionary) -> void:
	view = load("res://scripts/client/game_%s.gd" % game).new()
	view.c = c
	view.part = self
	view.round_ = round_
	view.watching = watching
	view.d = d
	c.ui.full(view)
	c.ui.hud.add_child(view)
	view.setup()
	for q in c.part("news").waiting.duplicate(): c.part("news").drop(q.id) # nobody can go there now

func _off(id: String) -> void:
	if not boards.has(id): return
	boards[id].done()
	boards.erase(id)

## The table with a game that waits for players and this player stands beside, "" when there is none.
func beside() -> String:
	if not round_.is_empty() or c.player.veh != "": return ""
	for id in boards: if int(boards[id].d.phase) == Games.LOBBY and boards[id].position.distance_to(c.player.l) < GameSeats.JOIN: return id
	return ""

func _end() -> void:
	if view:
		view.done()
		view.queue_free()
	view = null

## The list on the left says that one is waiting, as long as the screen is closed.
func _line() -> void:
	var n: ClientPart = c.part("news")
	if round_.is_empty() or int(round_.phase) != Games.LOBBY or seated() or c.ui.name_ == "games": n.track("game", {})
	else: n.track("game", {"title": Games.info(round_.game).name, "text": "%d of %d players. %s" % [round_.seats.size(), int(Games.info(round_.game).max), "Waiting for the start"], "color": Games.info(round_.game).color, "icon": "games"})

func _fresh() -> void: if c.ui.name_ == "games" and menu and is_instance_valid(menu): menu.fresh()

func _results() -> void:
	c.sfx.play("chime", -4)
	if c.ui.name_ != "games" and c.menu == null: c.ui.open("games")

func step(dt: float) -> void:
	if c.ui.name_ != "games" and menu:
		menu = null
		Net.act("game", ["look", false])
	if view: view.step(dt)
	for id in boards: boards[id].step(dt)

func key(k: Key) -> bool:
	if view: return view.key(k)
	if k != KEY_F: return false
	var id := beside()
	if id != "": Net.act("game", ["sit", id])
	else:
		var t: Dictionary = c.player.target
		if not t.has("x") or Data.blocks[t.id].get("use", "") != "games": return false
		Net.act("use", [t.x, t.y, t.z])
	return true
func says(t: Dictionary, it: Dictionary) -> String:
	if view:
		var h := view.says(t, it)
		if h != "": return h
	var id := beside() if not boards.is_empty() else ""
	if id != "": return "[key:F] Play %s   %d at the table" % [Games.info(boards[id].d.game).name, boards[id].d.seats.size()]
	return "[key:F] Play Orbit   [key:B] Other games" if view == null and t.has("x") and Data.blocks[t.id].get("use", "") == "games" else ""
func use(t: Dictionary, it: Dictionary) -> bool: return view != null and view.use(t, it)
func marks() -> Array: return view.marks() if view else []

func _input(e: InputEvent) -> void:
	if c.ui.name_ != "games" or menu == null or not is_instance_valid(menu) or not e is InputEventKey or not e.pressed or e.echo: return
	if menu.key(e.physical_keycode if e.physical_keycode else e.keycode): get_viewport().set_input_as_handled()
