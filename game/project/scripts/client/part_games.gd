extends ClientPart
## Group games on the player's side: the Games screen, the game one is in, invitations. The server decides: server/part_games.gd.

var round_ := {} ## the game this player is in or watches, see Round.card()
var watching := false
var list: Array = [] ## all games that are open or run
var best := {} ## own records
var view: GameView
var menu: GamesMenu
var again := 0.0
var place := {} ## the stand whose screen is open, see Games.doors()
var going := {} ## where this player is shown the way to: {game, id, b, at, name, where}
var look_at := 0.0
var boards := {} ## round id -> OrbitBoard: games at tables close by, whoever plays them

func screens() -> Dictionary: return {"games": {"draw": draw, "key": KEY_B, "under": "pause"}, "game_door": {"draw": draw}}

func reset() -> void:
	_end()
	for id in boards.keys(): _off(id)
	round_ = {}
	list = []
	watching = false
	going = {}
	place = {}

func draw() -> void:
	menu = GamesMenu.new()
	menu.open(c, self, place if c.ui.name_ == "game_door" else {})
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
		"door":
			place = Games.door(d.id)
			if going.get("id", "") == d.id: stop()
			if not place.is_empty() and c.state == "play": c.ui.open("games" if not round_.is_empty() else "game_door")
		"way": lead(d.to)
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
				if c.ui.name_ in SCREENS: c.ui.close()
				_make(round_.game, {"id": round_.id})
			if view:
				view.round_ = round_
				view.watching = watching
				view.changed()
			if int(round_.phase) == Games.RESULTS and before == Games.PLAY and not sits: _results()
			if int(round_.phase) == Games.LOBBY and before == Games.RESULTS and c.ui.name_ == "games" and Games.info(round_.game).get("where", "") != "table": c.ui.open("games")
			stop()
			if c.ui.name_ == "game_door": c.ui.open("games")
			_fresh()
			_line()
		"show": if not seated() and c.ui.name_ == "" and c.menu == null and c.state == "play": c.ui.open("games")
		"out":
			_end()
			round_ = {}
			if d.why != "": c.ui.tip(d.why)
			if c.ui.name_ == "games": c.ui.close()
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
			c.part("news").game_starts() # nobody can go there now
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
	c.part("news").game_starts() # nobody can go there now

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
	else: n.track("game", {"title": Games.info(round_.game).name, "text": "%d of %d players. %s" % [round_.seats.size(), int(Games.info(round_.game).max), _waits()], "color": Games.info(round_.game).color, "icon": "games"})

## What the start waits for. Whoever is not ready yet should see that it is them.
func _waits() -> String:
	for q in round_.seats: if q.id == c.my_id and not q.ready and q.id != round_.host: return "Everybody waits for you: open Games and choose Ready" if round_.get("called", false) else "You are not ready yet: open Games and choose Ready"
	return "Waiting for the others to be ready" if round_.get("called", false) else "Waiting for the start"

## Shows the way to a stand or a table, until one is there. The line on the left says where it is.
func lead(to: Dictionary) -> void:
	going = to
	look_at = 0.0
	c.ui.close()
	c.sfx.play("chime", -10, 1.2)
	c.ui.tip("%s: %s" % [to.name, to.where])
	handed = false
func stop() -> void:
	going = {}
	c.part("news").track("way", {})
func off() -> float: ## blocks to where one is led, far more than anything on another world
	if going.is_empty() or c.view.body != int(going.b): return INF
	return Vector2(Space.wrap_dx(Data.planets[c.view.body], going.at[0] - c.player.pos()[0]), going.at[2] - c.player.pos()[2]).length()
func _way(dt: float) -> void:
	look_at -= dt
	if going.is_empty() or look_at > 0: return
	look_at = 0.5
	if off() < 4.0: return stop()
	if _handed(): return
	var g := Games.info(going.game)
	var line := {"title": going.name, "text": going.where, "color": g.color, "icon": "games"}
	if off() < INF:
		var y: float = c.part("spots").there.get("game:" + going.id, {}).get("y", going.at[1])
		if y < 0: y = maxf(c.view.here().height(int(going.at[0]), int(going.at[2])), Space.SEA) + 1.0
		line.merge({"at": [going.b, going.at[0], y + 3.0, going.at[2]], "mark": going.name})
	else: line.text += ". A taxi takes you there."
	c.part("news").track("way", line)

## On the station the guide leads there, with its lights on the floor and its own line. Whoever stops it stops this too.
var handed := false
func _handed() -> bool:
	var guide = c.part("guide")
	if not guide.can() or off() == INF: return false
	if not handed:
		handed = true
		c.part("news").track("way", {})
		guide.lead_to({"name": going.name, "at": going.at, "icon": "games"}, false)
	elif guide.goal.get("name", "") != going.name: stop()
	return true

const SCREENS := ["games", "game_door"]
func _fresh() -> void: if c.ui.name_ in SCREENS and menu and is_instance_valid(menu): menu.fresh()

func _results() -> void:
	c.sfx.play("chime", -4)
	if c.ui.name_ != "games" and c.menu == null: c.ui.open("games")

func step(dt: float) -> void:
	_way(dt)
	if c.ui.name_ not in SCREENS and menu:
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
	return "[key:F] Play Orbit" if view == null and t.has("x") and Data.blocks[t.id].get("use", "") == "games" else ""
func use(t: Dictionary, it: Dictionary) -> bool: return view != null and view.use(t, it)
func marks() -> Array: return view.marks() if view else []

func _input(e: InputEvent) -> void:
	if c.ui.name_ not in SCREENS or menu == null or not is_instance_valid(menu) or not e is InputEventKey or not e.pressed or e.echo: return
	if menu.key(e.physical_keycode if e.physical_keycode else e.keycode): get_viewport().set_input_as_handled()
