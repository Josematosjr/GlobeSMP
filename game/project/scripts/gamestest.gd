extends "res://scripts/selftest.gd"
## Group games with real connections, run by tools/test_games.sh. Each part is one visit of one player.

const AT := [204045.5, 200.0, 35244.5] ## a platform in the air
var who := ""
var rnd := {} ## the game this player is in
var facts := {}
var now := {} ## how Orbit stands
var heard: Array = []
var boards := {} ## what is told about tables close by, id -> the newest "set"
var said: Array = [] ## and everything after it: [k, message]
var rounds: Array = []
var best := {} ## own records
var invited := "" ## the newest invitation to a game: other cards may come right behind it

func _ready() -> void:
	var Main := preload("res://scripts/main.gd")
	who = Main.arg("--who")
	var part := Main.arg("--part")
	Net.message.connect(_news)
	Net.column.connect(func(b: int, x: int, z: int, e: PackedInt32Array) -> void: if b == Station.body() and z >= 16: W_station().set_edits(x, z, e))
	Net.blocks.connect(func(b: int, ch: PackedInt32Array) -> void: if b == Station.body(): for i in range(0, ch.size(), 4): W_station().remote_block(ch[i], ch[i + 1], ch[i + 2], ch[i + 3]))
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
	if k == "alert" and str(d.id).begins_with("game:"): invited = d.id
	if k == "welcome": P = {"b": d.b, "pos": d.pos, "seq": d.seq} # at once: a game can take them somewhere else right behind it
	if k == "board":
		if d.k == "set": boards[d.id] = d
		elif d.k == "gone": boards.erase(d.id)
		said.append([d.k, d])
	if k == "games":
		match d.k:
			"round": rnd = d.round
			"out": rnd = {}
			"list":
				rounds = d.rounds
				if d.has("best"): best = d.best
	if k == "welcome" and d.get("ships", {}) is Dictionary: fleet = d.get("ships", {}).duplicate()
	if k == "ship": fleet[d.id] = d
	if k == "ship_gone": fleet.erase(d)
	if k == "game":
		heard.append(d[0])
		if d[0] == "pass": passed = maxi(passed, int(d[1].n)) if d[1].i == facts.get("me", -1) else passed
		if d[0] == "through" and d[1].i == facts.get("me", -1): through = d[1]
		if d[0] == "facts": facts = d[1]
		if (d[0] == "facts" and d[1].game == "orbit" and d[1].has("turn")) or d[0] == "now": now = d[1].merged({"me": facts.get("me", -1)})

func g(what: String, a := []) -> void: Net.act("game", [what] + a)
func stay_ready() -> void: # until the game begins: a new option takes it back
	while phase() == Games.LOBBY:
		if rnd.seats.any(func(q): return q.name == who and not q.ready): g("ready")
		await rest(0.4)
func phase() -> int: return int(rnd.get("phase", -1))
func credits() -> int: return int(stats.get("credits", 0))

## Plays Orbit well enough, until it is over.
func orbit(until := 100.0) -> bool:
	var t := Time.get_ticks_msec()
	var last := 0
	while phase() in [Games.COUNT, Games.PLAY] and Time.get_ticks_msec() - t < until * 1000:
		await get_tree().process_frame
		if now.get("turn", -1) != now.get("me", -2) or not now.last.is_empty() or Time.get_ticks_msec() - last < 120: continue
		last = Time.get_ticks_msec()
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
	cmd("bring Ben") # who sees the table from nearby
	await rest(0.6)
	var from: Array = P.pos.duplicate()
	bag_before = bag()
	g("look", [true])
	g("open", ["orbit"])
	ok("a game can be opened", await wait(func(): return phase() == Games.LOBBY) and rnd.host == P.get("id", rnd.host))
	ok("a table folds out and she sits at it", await wait(func(): return boards.has(rnd.id) and by_table() < 0.3), str(by_table()))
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
	ok("on another chair", rnd.seats[0].chair != rnd.seats[1].chair and rnd.seats.all(func(q): return q.chair in range(6)), str(rnd.seats.map(func(q): return q.chair)))
	g("emote", [0])
	g("emote", [99])
	ok("everybody hears that she wants to start", rnd.called)
	ok("it starts by itself when the other one is ready", await wait(func(): return phase() == Games.COUNT, 15) and rnd.seats.all(func(q): return q.ready))
	ok("the crew fills the empty places", await wait(func(): return phase() == Games.COUNT) and rnd.seats.size() == 4, str(rnd.get("seats", []).size()))
	ok("the bets are in the pot", await wait(func(): return credits() == had - 100) and rnd.pot == 200, "%d %d" % [credits(), rnd.pot])
	ok("cards are dealt", await wait(func(): return now.has("hand"), 10) and now.hand.size() >= 6 and now.counts.size() == 4)
	ok("nobody is told the cards of others", not now.has("hands"))
	ok("the game comes to an end", await orbit())
	ok("the table shows how many cards everybody has, and no faces", said.any(func(m): return m[0] == "now" and m[1].d.has("counts")) and not said.any(func(m): return m[0] == "now" and (m[1].d.has("hand") or m[1].d.has("hands"))))
	var me: Array = rnd.results.filter(func(e): return e.name == "Ann")
	await wait(func(): return credits() == had - 100 + int(me[0].won) + int(me[0].get("reward", 0)), 3)
	ok("the winnings are right", credits() == had - 100 + int(me[0].won) + int(me[0].get("reward", 0)) and rnd.results.reduce(func(a, e): return a + int(e.won), 0) == 200, "%d of %d, %s" % [credits(), had, rnd.results])
	ok("afterwards the same people can play again", await wait(func(): return phase() == Games.LOBBY, 20) and rnd.seats.size() == 4)
	g("leave")
	ok("and leave", await wait(func(): return rnd.is_empty()))
	ok("she stands where she was, with her things", await wait(func(): return near(from)) and bag() == bag_before, "%s %s" % [P.pos, from])

func guest() -> void: # Ben, at the same time
	cmd("credits Ben 1000")
	ok("everybody is invited to join", await wait(func(): return invited != "", 90))
	ok("whoever stands near sees the table before joining", await wait(func(): return boards.size() == 1, 3) and rnd.is_empty())
	Net.act("news_answer", [invited, 0])
	ok("yes means being in", await wait(func(): return phase() == Games.LOBBY))
	await wait(func(): return rnd.stake == 100, 5)
	await rest(1.0)
	ok("he sees her wave", await wait(func(): return said.any(func(m): return m[0] == "emote" and m[1].n == 0 and m[1].chair == rnd.seats[0].chair), 5))
	g("start") # not the host
	await rest(0.5)
	ok("only the host starts", phase() == Games.LOBBY and not rnd.seats[1].ready)
	ok("those around the table see who is not ready", said.any(func(m): return m[0] == "set" and m[1].seats.any(func(q): return q.name == "Ben" and not q.ready)))
	g("ready")
	ok("the game begins", await wait(func(): return now.has("hand"), 20))
	g("do", ["play", 999, 9])
	g("do", ["play", "x"])
	g("do", ["draw"])
	ok("plays to the end", await orbit())
	await wait(func(): return phase() == Games.LOBBY, 20)

## How far this player is from their chair, in blocks.
func by_table() -> float:
	var at: Dictionary = boards[rnd.id].at
	var c := GameSeats.chair(at, rnd.seats.filter(func(q): return q.name == who)[0].chair)
	return Vector3(P.pos[0] - c.x, P.pos[1] - c.y, P.pos[2] - c.z).length()

## A Game Table that somebody built.
func tables() -> void:
	Net.column.connect(func(b: int, x: int, z: int, e: PackedInt32Array) -> void: if b == 0: W.set_edits(x, z, e))
	Net.blocks.connect(func(b: int, d: PackedInt32Array) -> void: if b == 0: for i in range(0, d.size(), 4): W.remote_block(d[i], d[i + 1], d[i + 2], d[i + 3]))
	await go_home()
	var o := Vector3i(int(AT[0]) + 4, 199, int(AT[2]))
	for x in [-1, 0, 1]: for z in [-1, 0, 1]: W.ensure((o.x >> 5) + x, (o.z >> 5) + z)
	cmd("give Ann oak_planks 64")
	await wait(func(): return count("oak_planks") >= 64)
	await hold("oak_planks")
	for x in range(-3, 3): for z in range(-3, 3):
		Net.act("place", [o.x + x, o.y, o.z + z])
		await rest(0.05)
	cmd("give Ann game_table 1")
	await wait(func(): return count("game_table") > 0)
	await hold("game_table")
	Net.act("home_place", [o.x - 1, o.y + 1, o.z - 1, 0, 0])
	var id := func() -> Dictionary: return Data.blocks[maxi(0, W.get_block(o.x, o.y + 1, o.z))]
	ok("a Game Table is built", await wait(func(): return id.call().get("use", "") == "games", 5), id.call().id)
	await rest(0.4)
	Net.act("use", [o.x, o.y + 1, o.z])
	ok("using it sits down", await wait(func(): return phase() == Games.LOBBY and boards.has(rnd.id) and by_table() < 0.3), "%s %s" % [chat.slice(-2), boards])
	if boards.is_empty(): return
	var at: Dictionary = boards[rnd.id].at
	ok("at this table, on six chairs", not at.prop and absf(at.x - o.x) < 0.01 and absf(at.z - o.z) < 0.01 and rnd.most == 6, "%s %s" % [at, rnd.most])
	Net.act("break", [o.x, o.y + 1, o.z])
	await rest(0.5)
	ok("nobody takes the table away", id.call().get("use", "") == "games")
	for i in 7: g("bot")
	ok("the crew takes the other chairs", await wait(func(): return rnd.seats.size() == 6, 3) and range(6).all(func(i): return rnd.seats.any(func(q): return q.chair == i)))
	g("leave")
	ok("the stools go when nobody is left", await wait(func(): return boards.is_empty(), 5))
	await rest(0.5)
	Net.act("use", [o.x - 1, o.y + 1, o.z - 1])
	ok("and it can be used again", await wait(func(): return phase() == Games.LOBBY))
	g("leave")
	await wait(func(): return rnd.is_empty())
	await hold("oak_planks")
	await rest(0.6)
	Net.act("break", [o.x, o.y + 1, o.z])
	ok("afterwards it can be taken along", await wait(func(): return count("game_table") > 0, 4))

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

# ------------------------------------------------------------------ races: a craft is lent, in the open world
var track: Race
var passed := 0
var through := {}
var fleet := {} ## the ships everybody is told about
func racing() -> bool: return P.get("b", -1) == track.body and P.pos[1] > 0 and track.local(P.pos).length() < 2000.0 and fleet.keys().any(func(k): return k.begins_with("game:"))
func drive(sec: float, v: float) -> void: # along the middle of the course, from where the start is
	var d := -track.back(int(facts.slots[facts.me]))
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < sec * 1000 and through.is_empty():
		await rest(0.05)
		d += v * 0.05
		var a := track.at(d)
		var p := track.world(a[0])
		Net.send_state([P.seq, track.body, p[0], p[1], p[2], Race.turn_of(a[1]), 0.0, 4, 0, [0.0, 0.0, 0.0, 1.0, 1.0, 1.0, 0.0, 0.0]])
func enter_race(bet := 0) -> void:
	facts = {}
	passed = 0
	through = {}
	g("open", ["race"])
	await wait(func(): return phase() == Games.LOBBY)
	g("option", ["course", "dune"])
	g("option", ["laps", 1])
	g("option", ["rivals", 0])
	g("option", ["course", "nowhere"])
	if bet: g("stake", [bet])
	await rest(0.2)
	g("start")

func race() -> void: # Ann
	track = Race.new("dune")
	cmd("give Ann iron_sword 1")
	cmd("give Ann apple 7")
	cmd("credits Ann 500")
	await wait(func(): return bag().any(func(e): return e[0] == "apple") and credits() >= 500)
	await go_home()
	var at: Array = P.pos.duplicate()
	bag_before = bag()
	await enter_race(100)
	ok("everybody is taken to the course and put into a craft", await wait(func(): return racing() and got.has("aboard") and got.aboard.pilot, 10), "%s %s" % [P.pos, fleet.keys()])
	ok("with empty pockets", bag().is_empty())
	ok("rivals fill the start", await wait(func(): return facts.has("plans") and facts.plans.size() == 5 and rnd.options.course == "dune", 5), str(rnd.get("options")))
	await wait(func(): return float(facts.get("go", 0.0)) > 0.0 and phase() == Games.PLAY, 10)
	await rest(Race.START / Games.haste + 0.3)
	Net.act("exit", P.pos)
	Net.act("place", [int(P.pos[0]), int(P.pos[1]), int(P.pos[2]), 0])
	Net.act("command", ["tp 0 200 0"])
	await drive(30.0, 120.0) # far too fast for a rover, but not for the test
	ok("the gates are counted in turn", passed == 10, str(passed))
	ok("and the finish is seen, with a time", through.get("i", -1) == facts.me and float(through.get("t", 0.0)) > 3.0 and float(through.t) < 20.0, str(through))
	ok("the first time is a record", through.get("record", false))
	ok("the results are right", await wait(func(): return phase() == Games.RESULTS, 60) and rnd.results.size() == 6 and rnd.results[0].name == "Ann", str(rnd.get("results", [])))
	ok("everybody is home with their things", await wait(func(): return near(at) and bag() == bag_before), "%s %s" % [P.pos, bag()])
	ok("the lent craft is gone", await wait(func(): return not fleet.keys().any(func(k): return k.begins_with("game:"))), str(fleet.keys()))
	ok("the bet comes back to the only one who paid", int(rnd.results[0].won) == 100, str(rnd.results[0]))
	g("leave")
	await wait(func(): return rnd.is_empty())
	# leaving in the middle
	await enter_race()
	ok("once more at the start", await wait(func(): return racing() and phase() == Games.PLAY, 12))
	g("leave")
	ok("leaving gives everything back too", await wait(func(): return near(at) and bag() == bag_before and not fleet.keys().any(func(k): return k.begins_with("game:"))), "%s %s" % [P.pos, fleet.keys()])
	# and the connection breaks
	await enter_race()
	ok("and a third time", await wait(func(): return racing() and phase() == Games.PLAY, 12))

func race2() -> void:
	track = Race.new("dune")
	ok("after a lost connection she stands where she was, with her things and no craft", near([AT[0], P.pos[1], AT[2]]) and bag().any(func(e): return e == ["apple", 7]) and not got.welcome.has("aboard") and not fleet.keys().any(func(k): return k.begins_with("game:")), "%s %s %s" % [P.pos, bag(), fleet.keys()])
	await enter_race()
	ok("on the course again", await wait(func(): return racing() and phase() == Games.PLAY, 12))
	await drive(2.0, 25.0)
	print("ok    waiting for the end of the server")
	await rest(4.0)

func race3() -> void:
	ok("the same after a sudden stop of the server", near([AT[0], P.pos[1], AT[2]]) and bag().any(func(e): return e == ["apple", 7]), "%s %s" % [P.pos, bag()])
	ok("and no craft was left behind", not fleet.keys().any(func(k): return k.begins_with("game:")), str(fleet.keys()))

# ------------------------------------------------------------------ Showpiece: building on a stage, and stars
func block_at(p: Vector3i) -> int: return W_station().get_block(Stage.MID.x + p.x, Stage.MID.y + p.y, Stage.MID.z + int(facts.get("slot", 0)) * Stage.APART + p.z)
func told(k: String, p: Vector3i, more := []) -> void: Net.act(k, [Stage.MID.x + p.x, Stage.MID.y + p.y, Stage.MID.z + int(facts.slot) * Stage.APART + p.z] + more)
func show_state() -> int: return int(facts.get("state", -1)) if phase() == Games.PLAY else -1
func put_down(item: String, p: Vector3i, turn := 0) -> void:
	if not inv.any(func(e): return e != null and e[0] == item):
		Net.act("drop", [0, 99]) # makes room on the belt
		Net.act("take_creative", [item, 1])
		await rest(0.25)
	Net.act("slot", [range(9).filter(func(i): return inv[i] != null and inv[i][0] == item)[0]])
	told("home_place" if Data.blocks[Data.bid(Data.item(item).places)].get("piece", false) else "place", p, [turn, 0])
	await rest(0.35)

func show() -> void: # Ann
	cmd("give Ann iron_sword 1")
	cmd("give Ann chest 3")
	await wait(func(): return bag().any(func(e): return e[0] == "chest"))
	await go_home()
	var at: Array = P.pos.duplicate()
	bag_before = bag()
	g("open", ["showpiece"])
	await wait(func(): return phase() == Games.LOBBY)
	g("option", ["time", 4])
	ok("a second player joins the building", await wait(func(): return rnd.seats.size() == 2, 60))
	ok("and is ready", await wait(func(): return rnd.seats[1].ready, 10))
	g("start")
	ok("nobody is put in who can't build", await wait(func(): return on_stage(), 10) and rnd.seats.size() == 2, str(rnd.seats.size()))
	ok("three themes to choose from", await wait(func(): return show_state() == Showground.CHOOSE, 10) and facts.themes.size() == 3)
	g("do", ["wish", 1])
	g("do", ["wish", 7])
	ok("the theme that was chosen", await wait(func(): return show_state() == Showground.BUILD, 10) and facts.theme in facts.themes, str(facts.theme))
	var me := int(facts.me)
	var c := Showground.corner(int(facts.plot[me]), 2)
	var z := c.z + (Showground.SIZE - 2 if c.z < 0 else 1) # close to where she stands
	var x := c.x + Showground.SIZE / 2
	await wait(func(): return bag().size() >= 9, 5)
	ok("a belt full of blocks", bag().size() >= 9, str(bag()))
	await put_down("red_concrete", Vector3i(x, 1, z))
	ok("a block can be placed", block_at(Vector3i(x, 1, z)) == Data.bid("red_concrete"), str(P.pos))
	await put_down("oak_door", Vector3i(x + 2, 1, z))
	ok("a door with both its halves", Data.base(block_at(Vector3i(x + 2, 1, z))) == "oak_door" and Data.base(block_at(Vector3i(x + 2, 2, z))) == "oak_door")
	told("break", Vector3i(x + 2, 2, z))
	await rest(0.4)
	ok("and gone with both", block_at(Vector3i(x + 2, 1, z)) == 0 and block_at(Vector3i(x + 2, 2, z)) == 0)
	told("break", Vector3i(x, 0, z))
	await rest(0.4)
	ok("one can dig", block_at(Vector3i(x, 0, z)) == 0)
	told("break", Vector3i(x, 0, 0))
	await put_down("red_concrete", Vector3i(x, 1, 1))
	ok("but not beside the plot", block_at(Vector3i(x, 0, 0)) > 0 and block_at(Vector3i(x, 1, 1)) == 0)
	Net.act("take_creative", ["ship_wren", 1])
	Net.act("take_creative", ["iron_pickaxe", 1])
	Net.act("craft", ["planks", 1])
	await rest(0.4)
	ok("only things to build with", not bag().any(func(e): return e[0] in ["ship_wren", "iron_pickaxe"]), str(bag()))
	g("do", ["fill", c.x, 1, c.z, c.x + 9, 10, c.z + 9, "stone_bricks"])
	await rest(0.5)
	ok("a space is filled at once", block_at(Vector3i(c.x + 5, 5, c.z + 5)) == Data.bid("stone_bricks"))
	g("do", ["back"])
	await rest(0.5)
	ok("and taken back", block_at(Vector3i(c.x + 5, 5, c.z + 5)) == 0)
	g("do", ["fill", c.x, 1, c.z, c.x + 25, 40, c.z + 25, "stone_bricks"])
	g("do", ["fill", c.x - 3, 1, c.z, c.x + 2, 3, c.z + 2, "stone_bricks"])
	g("do", ["fill", c.x, 1, c.z, c.x + 2, 3, c.z + 2, "ship_wren"])
	await rest(0.7)
	ok("but not too much, not outside and nothing else", block_at(Vector3i(c.x + 1, 1, c.z + 1)) == 0)
	await rest(1.0)
	g("do", ["fill", c.x + 2, 1, c.z + 2, c.x + 6, 8, c.z + 6, "white_concrete"])
	g("do", ["stars", 5])
	await rest(0.5)
	for how in ["away", "in"]: await wait(func(): return rnd.seats[1].state == how, 25) # Ben loses the connection. Were she done before he is back, the tour would begin without him
	g("do", ["done"])
	ok("when all are done the tour begins", await wait(func(): return show_state() == Showground.TOUR, 60) and int(facts.tour) == 2, str(facts.get("tour")))
	ok("nobody says whose it is", facts.scores.is_empty())
	var seen := {}
	while phase() == Games.PLAY:
		if show_state() == Showground.TOUR and not facts.shown and not seen.has(facts.stop):
			seen[facts.stop] = facts.at
			g("do", ["stars", 5 if int(facts.at) == int(facts.plot[me]) else 2])
			g("do", ["stars", 9])
		await rest(0.05)
	ok("both plots were visited", seen.size() == 2, str(seen))
	var mine_: Dictionary = facts.scores.get(int(facts.plot[me]), {})
	var other: Dictionary = facts.scores.get(1 - int(facts.plot[me]), {})
	ok("nobody gives stars to their own", mine_.get("stars", []) == [4] and other.get("stars", []) == [2], str(facts.scores))
	ok("results in the order of the stars", rnd.results.size() == 2 and rnd.results.all(func(e): return e.note.contains("stars")) and int(rnd.results[0].place) == 1, str(rnd.results))
	ok("everything is back afterwards", await wait(func(): return phase() == Games.LOBBY and not on_stage(), 20) and near(at) and bag() == bag_before, "%s %s" % [P.pos, bag()])
	g("leave")
	ok("she can leave", await wait(func(): return rnd.is_empty()))
	cmd("credits Ann 1")
	await rest(0.5)
	ok("the best result is kept", (await _best()).has("showpiece"))

func _best() -> Dictionary:
	best = {}
	g("look", [true])
	await wait(func(): return not best.is_empty(), 3)
	return best

func show2() -> void: # Ben, at the same time: the connection breaks while he builds
	cmd("credits Ben 1") # tells the script that he can be asked now
	ok("Ben is asked", await wait(func(): return invited != "", 90))
	Net.act("news_answer", [invited, 0])
	await wait(func(): return phase() == Games.LOBBY)
	await stay_ready()
	ok("Ben builds", await wait(func(): return show_state() == Showground.CHOOSE, 30))
	g("do", ["wish", 1])
	await wait(func(): return show_state() == Showground.BUILD, 10)
	var c := Showground.corner(int(facts.plot[int(facts.me)]), 2)
	g("do", ["fill", c.x, 1, c.z, c.x + 4, 4, c.z + 4, "oak_planks"])
	await rest(0.6)
	ok("Ben has walls", block_at(Vector3i(c.x, 1, c.z)) == Data.bid("oak_planks"))

func show3() -> void:
	ok("Ben is back on his plot after the connection broke", await wait(func(): return on_stage() and show_state() == Showground.BUILD, 10), str(P.pos))
	var c := Showground.corner(int(facts.plot[int(facts.me)]), 2)
	ok("and his walls stand", await wait(func(): return block_at(Vector3i(c.x, 1, c.z)) == Data.bid("oak_planks"), 5))
	ok("with blocks on the belt", bag().size() >= 9, str(bag()))
	g("do", ["done"])
	ok("Ben sees the tour", await wait(func(): return show_state() == Showground.TOUR, 60))
	while phase() == Games.PLAY:
		if show_state() == Showground.TOUR and not facts.shown: g("do", ["stars", 4])
		await rest(0.1)
	ok("and the results", phase() == Games.RESULTS)

const HAVE := [
	[[2, 1, 2, 23, 6, 23, "stone_bricks"], [4, 1, 4, 21, 6, 21, ""], [1, 1, 1, 6, 11, 6, "cobblestone"], [19, 1, 1, 24, 11, 6, "cobblestone"], [1, 1, 19, 6, 11, 24, "cobblestone"], [19, 1, 19, 24, 11, 24, "cobblestone"],
		[1, 12, 1, 6, 12, 6, "red_concrete"], [19, 12, 1, 24, 12, 6, "red_concrete"], [1, 12, 19, 6, 12, 24, "red_concrete"], [19, 12, 19, 24, 12, 24, "red_concrete"], [10, 1, 2, 15, 4, 3, ""], [10, 1, 22, 15, 4, 23, ""], [9, 1, 9, 16, 14, 16, "white_concrete"], [8, 15, 8, 17, 15, 17, "blue_concrete"], [10, 16, 10, 15, 18, 15, "blue_concrete"], [12, 19, 12, 13, 24, 13, "lamp"]],
	[[4, 0, 4, 21, 0, 21, "grey_concrete"], [10, 3, 10, 15, 20, 15, "white_concrete"], [10, 9, 10, 15, 11, 15, "red_concrete"], [11, 21, 11, 14, 24, 14, "red_concrete"], [12, 25, 12, 13, 28, 13, "red_concrete"], [12, 1, 6, 13, 7, 9, "red_concrete"], [12, 1, 16, 13, 7, 19, "red_concrete"], [6, 1, 12, 9, 7, 13, "red_concrete"], [16, 1, 12, 19, 7, 13, "red_concrete"], [11, 1, 11, 14, 2, 14, "amber_lamp"], [11, 15, 10, 14, 17, 15, "glass"], [10, 15, 11, 15, 17, 14, "glass"], [2, 1, 2, 3, 22, 3, "grey_concrete"], [4, 18, 3, 11, 18, 3, "grey_concrete"]],
	[[11, 1, 11, 14, 12, 14, "oak_log"], [6, 13, 6, 19, 13, 19, "oak_planks"], [8, 14, 8, 17, 17, 17, "birch_planks"], [9, 14, 9, 16, 17, 16, ""], [10, 14, 8, 11, 16, 8, ""], [14, 15, 8, 15, 16, 8, "glass"], [10, 14, 17, 11, 16, 17, ""], [14, 15, 17, 15, 16, 17, "glass"], [7, 18, 7, 18, 18, 18, "red_concrete"], [9, 19, 9, 16, 19, 16, "red_concrete"], [3, 8, 3, 8, 12, 8, "oak_leaves"], [17, 9, 16, 22, 14, 22, "oak_leaves"], [4, 1, 18, 9, 1, 22, "water"], [18, 1, 3, 18, 4, 3, "oak_log"], [16, 5, 1, 20, 7, 5, "oak_leaves"], [12, 14, 12, 13, 14, 13, "lamp"]]]

## For films and measuring: builds something in every game of Showpiece, gives stars and stays. Not part of the test.
func builder() -> void:
	cmd("credits %s 1" % who)
	while Net.online():
		await wait(func(): return invited != "", 300)
		Net.act("news_answer", [invited, 0])
		invited = ""
		await wait(func(): return phase() == Games.LOBBY)
		await stay_ready()
		if await wait(func(): return show_state() == Showground.BUILD, 60): await a_work()

func a_work() -> void: # one round
	var me := int(facts.me)
	var c := Showground.corner(int(facts.plot[me]), int(facts.plots))
	for q in HAVE[me % HAVE.size()]:
		g("do", ["fill", c.x + q[0], q[1], c.z + q[2], c.x + q[3], q[4], c.z + q[5], q[6]])
		await rest(0.8)
	g("do", ["done"])
	var last := -1
	while phase() == Games.PLAY:
		if show_state() == Showground.TOUR and not facts.shown and int(facts.stop) != last:
			last = int(facts.stop)
			await rest(6.0)
			g("do", ["stars", 3 + (me + last) % 3])
		await rest(0.2)

## For measuring, see tools/games_cost.sh: many people play one round of --game, the first of them opens it for --open people.
func many() -> void:
	var Main := preload("res://scripts/main.gd")
	var n := int(Main.arg("--open", "0"))
	var game := Main.arg("--game", "race")
	if n:
		await rest(2.0)
		g("open", [game])
		await wait(func(): return phase() == Games.LOBBY)
		for o in {"race": [["course", "dune"], ["laps", 3], ["rivals", 0]], "showpiece": [["time", 4]]}.get(game, []): g("option", o)
		ok("everybody is there", await wait(func(): return rnd.seats.size() == n, 60), str(rnd.seats.size()))
		await wait(func(): return rnd.seats.all(func(q): return q.ready or q.name == who), 10)
		await rest(0.6)
		g("start")
	else:
		for i in 60:
			g("look", [true])
			if await wait(func(): return not rounds.is_empty(), 1): break
		g("look", [false])
		g("join", [rounds[0].id])
		ok("joined", await wait(func(): return phase() == Games.LOBBY, 5))
		await stay_ready()
	if game == "race":
		track = Race.new("dune")
		ok("the race begins", await wait(func(): return racing() and phase() == Games.PLAY and float(facts.get("go", 0.0)) > 0.0, 40))
		await drive(90.0, 14.0 + int(facts.me))
	else:
		ok("they build", await wait(func(): return show_state() == Showground.BUILD, 60))
		await a_work()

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
