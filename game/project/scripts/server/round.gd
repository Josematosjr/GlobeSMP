class_name Round
extends RefCounted
## One group game from its lobby to its results. A game is scripts/server/round_<id>.gd, "extends Round".
## Everything that is the same for all games is here and in part_games.gd: places, bots, waiting, stakes, watching,
## leaving and coming back, results. The functions under "for each game" are the ones to write. CONTRACTS.md section 8.

var hub ## part_games.gd
var s ## the server
var id := ""
var game := {} ## its entry in data/games.json
var phase := Games.LOBBY
var host := "" ## player id
var seats: Array = [] ## [{id, name, bot, ready, state}], state: "in", "away" (lost the connection, may come back), "out"
var watchers := {} ## player id -> true
var options := {}
var stake := 0
var pot := 0
var until := 0.0 ## server time at which the countdown or the results end
var at := {} ## {b, x, y, z} of the table, {} for a game without one
var door := {} ## the stand in the world where it was opened, see Games.doors(). {}: a table, or two were brought together
var results: Array = []
var split: Array = [] ## how this round shares the pot, [] as its entry in games.json says
var chairs: Array = [] ## those one can sit on, for a game at a table. Each seat has its "chair". See game_seats.gd.
var near := {} ## player id -> true: everybody close enough to see the table
var soon := 0.0 ## until this server time it starts by itself when nothing is in the way any more, see wait()
var called := false ## the host wants to start: it does by itself as soon as everybody is ready
var changed := true ## tell everybody in it how things stand
var stage: Stage ## its place in space, if it has one
var rng := RandomNumberGenerator.new()

# ------------------------------------------------------------------ for each game
func begin() -> void: pass ## the countdown is over. Every seat is "in".
func wait() -> String: return "" ## why it can't start yet, as a sentence for the host. "": it can.
func ready_up() -> void: pass ## the countdown starts: build the stage, lend(), put people in their places
func tick(_dt: float) -> void: pass ## five times a second while it is played
func act(_seat: Dictionary, _what: String, _a: Array) -> void: pass ## a player of the game asks for something: Net.act("game", ["do", what, ...])
func facts(_p: Dictionary) -> Dictionary: return {} ## everything this player may know now: at the start, for watchers, and after coming back
func gone(_seat: Dictionary) -> void: pass ## this seat is "away" or "out" now
func back(_seat: Dictionary) -> void: pass ## and is "in" again. facts() is sent afterwards.
func takes(_p: Dictionary) -> bool: return false ## may somebody new come in while it is played? Then back() is called for their seat, the last one.
func watch(_p: Dictionary) -> void: pass ## somebody starts watching: lend() them if they have to be there
func finished() -> void: pass ## the game is over, everybody still is where they were
func over() -> void: pass ## everybody went home
func allows(_p: Dictionary, _kind: String, _a: Array) -> bool: return false ## a request of somebody with lent things, such as "place". True: do it as always. Whatever is not allowed doesn't happen.
func versus(_p: Dictionary, _q: Dictionary) -> bool: return false ## may p hurt q? Both have lent things in this game.
func soften(_p: Dictionary, _n: float, _why: String, _by: Dictionary) -> float: return 0.0 ## how much of this damage somebody with lent things takes
func downed(_p: Dictionary, _by: Dictionary, _why: String) -> void: pass ## no health left, it is full again already. They are not sent home: move them or call out().
func clashed(_p: Dictionary, _how: String, _o: Dictionary) -> void: pass ## what p did in a fight: hit, broken (a guard), parried, dodged. o: way, what, move
func names() -> Array: return Games.CREW
func side(_i: int) -> String: return "" ## on which side this seat is, for the lobby
func title() -> String: return "" ## what this one is called, "": as its game
func fixed() -> Array: return [] ## options (their ids) that make no sense here and are not shown in the lobby, "stake": nobody bets
func board() -> Dictionary: return {} ## at a table: what everybody who stands around may see, no secrets
func most() -> int: return mini(int(game.max), chairs.size()) if chairs else int(game.max) ## how many can play here

# ------------------------------------------------------------------ people
func seat(pid: String) -> Dictionary:
	for q in seats: if q.id == pid: return q
	return {}
func who(q: Dictionary) -> Dictionary: return s.by_id.get(q.id, {}) ## the player in a seat, {} for bots and those who left the server
func active() -> Array: return seats.filter(func(q): return q.state == "in")
func people() -> Array: return seats.filter(func(q): return not q.bot) ## without the ones the server plays
func here() -> Array: ## players in the game or watching it
	var out := []
	for q in seats: if q.state != "out" and s.by_id.has(q.id): out.append(s.by_id[q.id])
	for k in watchers: if s.by_id.has(k): out.append(s.by_id[k])
	return out

## News of this game. The client's GameView gets it in news().
func tell(k: String, d := {}) -> void: for p in here(): say(p, k, d)
func say(p: Dictionary, k: String, d := {}) -> void: if not p.is_empty(): s.send(p, "game", [k, d])
func show(p: Dictionary) -> void: if not p.is_empty(): s.send(p, "game", ["facts", facts(p).merged({"id": id, "game": game.id})])

func add_bot() -> bool:
	if seats.size() >= most(): return false
	var free := names().filter(func(n): return not seats.any(func(q): return q.name == n))
	seats.append({"id": "bot:%s:%d" % [id, rng.randi()], "name": free[rng.randi() % free.size()] if free else "Drone %d" % seats.size(), "bot": true, "ready": true, "state": "in"})
	if chairs: hub.tables.seat(self, seats[-1])
	changed = true
	return true

## This player is out of the game, but may stay and watch.
func out(q: Dictionary) -> void:
	if q.state == "out": return
	q.state = "out"
	changed = true
	gone(q)

# ------------------------------------------------------------------ things and places
## Keeps everything this player owns and where they are, and gives them something for the game instead:
## {b, pos, yaw, inv: [[item, count]], fly, creative, unseen}. It all comes back by itself, whatever happens.
func lend(p: Dictionary, kit: Dictionary) -> void: hub.lend(p, self, kit)
func move(p: Dictionary, b: int, pos: Array, yaw := 0.0) -> void: hub.move(p, b, pos, yaw)
func unseen(p: Dictionary, on: bool) -> void: hub.unseen(p, on)

## Builds a place for this game in space, see stage.gd. It is taken away by itself when everybody has gone home.
func raise(build: Callable) -> void:
	site()
	build.call(stage)
	stage.show(s)
func site() -> void: ## only keeps the place free: for one that is put together bit by bit. stage.show(s) when it is ready.
	var used: Array = hub.rounds.values().filter(func(r): return r.stage).map(func(r): return r.stage.slot)
	var n := 0
	while n in used: n += 1
	stage = Stage.new(n)
func spot(p: Vector3) -> Array: return Stage.at(stage.slot, p)

# ------------------------------------------------------------------ the end
## ranks: [{id, place, note}], place 1 is the winner, several may share a place. Seats left out come last.
func finish(ranks: Array) -> void: hub.finish(self, ranks)

## What everybody may know about this game, for the list and the lobby.
func card() -> Dictionary:
	return {"id": id, "game": game.id, "title": title(), "phase": phase, "host": host, "stake": stake, "pot": pot, "options": options, "fixed": fixed() + door.get("options", {}).keys(), "door": door.get("id", ""), "most": most(), "called": called, "until": until, "at": at, "results": results, "split": split if split else game.get("split", [1.0]), "watching": watchers.size(),
		"seats": seats.map(func(q): return {"id": q.id, "name": q.name, "side": side(seats.find(q)), "bot": q.bot, "ready": q.ready, "state": q.state, "chair": q.get("chair", -1), "peer": s.by_id[q.id].peer if s.by_id.has(q.id) else 0})}
