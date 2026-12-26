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
		else: P = {"b": w.b, "pos": w.pos, "seq": w.seq}
		await wait(func(): return not inv.is_empty() and not stats.is_empty())
		await call(part)
	print("RESULT %s_%s %s (%d failed)" % [part, who, "FAILED" if fails else "PASSED", fails])
	Net.leave()
	get_tree().quit(1 if fails else 0)

func _news(k: String, d: Variant) -> void:
	on_msg(k, d)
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
	ok("everybody is asked to join", await wait(func(): return got.has("alert") and got.alert.title == "Orbit", 90))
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
