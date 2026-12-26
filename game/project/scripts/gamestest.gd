extends "res://scripts/selftest.gd"
## Group games with real connections, run by tools/test_games.sh. Each part is one visit of one player.

const AT := [204045.5, 200.0, 35244.5] ## a platform in the air
var who := ""
var rnd := {} ## the game this player is in
var facts := {}
var now := {} ## how Orbit stands
var heard: Array = []
var rounds: Array = []

func _ready() -> void:
	var Main := preload("res://scripts/main.gd")
	who = Main.arg("--who")
	var part := Main.arg("--part")
	Net.message.connect(_news)
	Net.column.connect(func(b: int, x: int, z: int, e: PackedInt32Array) -> void: if b == Station.body() and z >= 16: W_station().set_edits(x, z, e))
	W = Data.make_world("earth")
	Net.join("127.0.0.1", int(Main.arg("--port", "24691")))
	ok("%s connects (%s)" % [who, part], await wait(Net.online))
	Net.act("hello", [{"protocol": Data.PROTOCOL, "hash": Data.content_hash, "name": who, "token": "", "skin": PackedByteArray()}])
	await wait(func(): return got.has("welcome"))
	var w: Dictionary = got.get("welcome", {})
	if w.is_empty(): ok("welcomed", false)
	else:
		if not w.started:
			Net.act("start", ["earth"])
			await wait(func(): return got.has("arrive"))
			cmd("tutorial skip")
			await wait(func(): return got.has("tut_done") or tut == null, 3)
		await wait(func(): return not inv.is_empty() and not stats.is_empty())
		await call(part)
	print("RESULT %s_%s %s (%d failed)" % [part, who, "FAILED" if fails else "PASSED", fails])
	Net.leave()
	get_tree().quit(1 if fails else 0)

func _news(k: String, d: Variant) -> void:
	on_msg(k, d)
	if k == "welcome": P = {"b": d.b, "pos": d.pos, "seq": d.seq} # at once: a game can take them somewhere else right behind it
	if k == "games":
		match d.k:
			"round": rnd = d.round
			"out": rnd = {}
			"list": rounds = d.rounds
	if k == "game":
		heard.append(d[0])
		if d[0] == "facts": facts = d[1]
		if (d[0] == "facts" and d[1].game == "orbit" and d[1].has("turn")) or d[0] == "now": now = d[1].merged({"me": facts.get("me", -1)})

func g(what: String, a := []) -> void: Net.act("game", [what] + a)
func phase() -> int: return int(rnd.get("phase", -1))
func credits() -> int: return int(stats.get("credits", 0))

## Plays Orbit well enough, until it is over.
func orbit(until := 100.0) -> bool:
	var t := Time.get_ticks_msec()
	var asked := 0
	while phase() in [Games.COUNT, Games.PLAY] and Time.get_ticks_msec() - t < until * 1000:
		await get_tree().process_frame
		if now.get("turn", -1) != now.get("me", -2) or not now.last.is_empty() or Time.get_ticks_msec() - asked < 120: continue
		asked = Time.get_ticks_msec()
		var o := Orbit.new()
		o.rng = RandomNumberGenerator.new()
		o.stack = facts.stack
		o.pile = [int(now.top)]
		o.world = int(now.world)
		o.due = int(now.due)
		o.drew = int(now.get("drew", -1))
		o.turn = 0
		o.hands = [now.hand.duplicate(), [1, 2, 3]]
		var m := o.think()
		if now.hand.size() == 2: g("do", ["call"])
		if m[0] < 0: g("do", ["draw"])
		else: g("do", ["play", m[0], m[1]])
	return phase() == Games.RESULTS

# ------------------------------------------------------------------ Orbit with two players and the crew, for money
func host() -> void: # Ann
	cmd("credits Ann 1000")
	await wait(func(): return credits() >= 1000)
	var had := credits()
	g("look", [true])
	g("open", ["orbit"])
	ok("a game can be opened", await wait(func(): return phase() == Games.LOBBY) and rnd.host == P.get("id", rnd.host))
	ok("it is in the list", await wait(func(): return rounds.any(func(r): return r.id == rnd.id)))
	g("option", ["goal", 1])
	g("option", ["goal", 77])
	g("stake", [100])
	g("stake", [99])
	ok("options and bets only as they are offered", await wait(func(): return rnd.stake == 100) and int(rnd.options.goal) == 1)
	ok("a second player joins", await wait(func(): return rnd.seats.size() == 2, 20))
	g("start")
	await rest(0.4)
	ok("nobody starts before all are ready", phase() == Games.LOBBY)
	ok("the other one is ready", await wait(func(): return rnd.seats[1].ready, 10))
	g("start")
	ok("the crew fills the empty places", await wait(func(): return phase() == Games.COUNT) and rnd.seats.size() == 4, str(rnd.get("seats", []).size()))
	ok("the bets are in the pot", await wait(func(): return credits() == had - 100) and rnd.pot == 200, "%d %d" % [credits(), rnd.pot])
	ok("cards are dealt", await wait(func(): return now.has("hand"), 10) and now.hand.size() >= 6 and now.counts.size() == 4)
	ok("nobody is told the cards of others", not now.has("hands"))
	ok("the game comes to an end", await orbit())
	var me: Array = rnd.results.filter(func(e): return e.name == "Ann")
	await wait(func(): return credits() == had - 100 + int(me[0].won) + int(me[0].get("reward", 0)), 3)
	ok("the winnings are right", credits() == had - 100 + int(me[0].won) + int(me[0].get("reward", 0)) and rnd.results.reduce(func(a, e): return a + int(e.won), 0) == 200, "%d of %d, %s" % [credits(), had, rnd.results])
	ok("afterwards the same people can play again", await wait(func(): return phase() == Games.LOBBY, 20) and rnd.seats.size() == 4)
	g("leave")
	ok("and leave", await wait(func(): return rnd.is_empty()))

func guest() -> void: # Ben, at the same time
	cmd("credits Ben 1000")
	ok("everybody is asked to join", await wait(func(): return got.has("alert") and got.alert.title == "Orbit", 25))
	Net.act("news_answer", [got.get("alert", {}).get("id", ""), 0])
	ok("yes means being in", await wait(func(): return phase() == Games.LOBBY))
	await wait(func(): return rnd.stake == 100, 5)
	await rest(1.0)
	g("start") # not the host
	g("ready")
	ok("only the host starts", await wait(func(): return rnd.seats[1].ready) and phase() == Games.LOBBY)
	ok("the game begins", await wait(func(): return now.has("hand"), 20))
	g("do", ["play", 999, 9])
	g("do", ["play", "x"])
	g("do", ["draw"])
	ok("plays to the end", await orbit())
	await wait(func(): return phase() == Games.LOBBY, 20)

# ------------------------------------------------------------------ losing the connection
func drops() -> void: # Ann goes away in the middle
	cmd("credits Ann 1000")
	await rest(0.4)
	g("open", ["orbit"])
	await wait(func(): return phase() == Games.LOBBY)
	g("option", ["goal", 200])
	g("stake", [100])
	await rest(0.2)
	g("start")
	ok("in the middle of a game", await wait(func(): return now.has("hand"), 12))
	await rest(1.0)

func returns() -> void:
	ok("the place was kept", await wait(func(): return phase() == Games.PLAY and now.has("hand"), 5), str(rnd.get("phase")))
	ok("and is taken again", rnd.seats.any(func(q): return q.name == "Ann" and q.state == "in"))
	await rest(3.0) # the server is killed now

func refund() -> void:
	ok("after a sudden stop the bet is back", await wait(func(): return chat.any(func(t): return "while you were away" in str(t)), 5), str(credits()))
	ok("and there is no game any more", rnd.is_empty())

# ------------------------------------------------------------------ Stowaway: things and places are lent
var bag_before := []
func bag() -> Array: return inv.filter(func(e): return e != null).map(func(e): return [e[0], int(e[1])])
func on_stage() -> bool: return P.b == Station.body() and P.pos[2] > 900.0

func aboard() -> void: # Ann takes her things into the game, and the connection breaks
	cmd("give Ann iron_sword 1")
	cmd("give Ann apple 7")
	cmd("credits Ann 500")
	ok("things to lose", await wait(func(): return bag().any(func(e): return e[0] == "apple") and credits() >= 500))
	await go_home()
	var at: Array = P.pos.duplicate()
	bag_before = bag()
	g("open", ["stowaway"])
	await wait(func(): return phase() == Games.LOBBY)
	g("stake", [100])
	await rest(0.2)
	g("start")
	ok("everybody is taken to the freighter", await wait(func(): return on_stage() and bag().is_empty(), 10), "%s %s" % [P.pos, bag()])
	ok("the blocks of the ship are there", await wait(func(): return W_station().get_block(Stage.MID.x, Stage.MID.y, Stage.MID.z + 1) > 0, 10))
	ok("the crew is on its way", await wait(func(): return facts.get("mode", -1) == Stowaway.WORK, 20) and facts.ways.size() == 5, str(facts.get("ways", {}).size()))
	ok("nobody is told who the Stowaway is", facts.bad or facts.mates.is_empty())
	for a in [["drop", [0, 1]], ["break", [Stage.MID.x, Stage.MID.y, Stage.MID.z + 1]], ["craft", ["planks", 1]], ["command", ["tp 0 200 0"]]]: Net.act(a[0], a[1])
	await rest(0.6)
	ok("nothing can be broken or carried off, and nobody gets away", on_stage() and W_station().get_block(Stage.MID.x, Stage.MID.y, Stage.MID.z + 1) > 0)
	g("leave")
	ok("leaving gives everything back, in the same place", await wait(func(): return not on_stage() and bag() == bag_before and near(at)), "%s %s" % [P.pos, bag()])
	ok("the game goes on without a place for her", await wait(func(): return rnd.is_empty()))
	# once more, and this time the connection breaks
	g("open", ["stowaway"])
	await wait(func(): return phase() == Games.LOBBY)
	g("start")
	ok("again on board", await wait(func(): return on_stage() and facts.get("mode", -1) == Stowaway.WORK, 20))

func aboard2() -> void:
	ok("back on board after the connection broke", await wait(func(): return on_stage() and phase() == Games.PLAY, 6), str(P.pos))
	ok("still without own things", bag().is_empty())
	await rest(3.0) # the server is killed now

func ashore() -> void:
	ok("after a sudden stop of the server everything is there", bag().any(func(e): return e[0] == "iron_sword") and bag().any(func(e): return e == ["apple", 7]), str(bag()))
	ok("and she stands where she was", not on_stage() and near([AT[0], P.pos[1], AT[2]]), str(P.pos))
	Net.act("command", ["tp meridian %d %d %d" % [Stage.MID.x, Stage.MID.y + 3, Stage.MID.z]])
	await rest(1.5)
	ok("nothing of the ship was saved", W_station().get_block(Stage.MID.x, Stage.MID.y, Stage.MID.z + 1) == 0)

func near(at: Array) -> bool: return Vector2(P.pos[0] - at[0], P.pos[2] - at[2]).length() < 2.0
func go_home() -> void:
	var s: int = P.seq
	cmd("tp %f %f %f" % AT)
	await wait(func(): return P.seq != s)
var _station: GlobeWorld
func W_station() -> GlobeWorld:
	if _station == null:
		_station = Data.make_world("meridian")
		for x in [7, 8]: for z in [31, 32]: _station.ensure(x, z)
	return _station
