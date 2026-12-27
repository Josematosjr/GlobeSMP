extends "res://scripts/gamestest.gd"
## The arena with real connections, run by tools/test_arena.sh: a duel for money between Ann and Ben, and Ann alone
## against what comes out of the gates.

var lying := {} ## what was thrown in: number -> [place, what, until]
var folk := {} ## peer -> [x, y, z]
var beasts := {} ## number -> [x, y, z]
var seen := {} ## number -> when
var news_ := {} ## what the round told, the last of each kind
var yaw := 0.0
var since := 0 ## when the fight began
var pose := 0 ## 0 stands, 2 runs

func _ready() -> void:
	Net.states.connect(func(d: Array) -> void:
		for e in d[1]: folk[e[0]] = [e[2], e[3], e[4]]
		for a in d[2]:
			beasts[a[0]] = [a[2], a[3], a[4]]
			seen[a[0]] = Time.get_ticks_msec()
		for k in beasts.keys(): if Time.get_ticks_msec() - seen[k] > 500: beasts.erase(k)) # those that stand still come less often
	Net.message.connect(func(k: String, d: Variant) -> void:
		if k == "game":
			if d[0] == "state" and int(d[1].state) == Arena.FIGHT and st() != Arena.FIGHT: since = Time.get_ticks_msec()
			news_[d[0]] = d[1]
			if d[0] == "facts" and d[1].game in ["arena", "pit"]: news_.state = d[1].s
			if d[0] == "gift": lying[d[1].n] = d[1].g
			if d[0] in ["taken", "state"]: lying.erase(d[1].get("n", 0))
			if d[0] == "state" and int(d[1].state) != Arena.FIGHT: lying.clear())
	super()

func _process(_dt: float) -> void: if P.has("pos") and got.has("welcome"): Net.send_state([P.seq, P.b, P.pos[0], P.pos[1], P.pos[2], yaw, 0.0, pose, 0])
func fight_for() -> float: return (Time.get_ticks_msec() - since) / 1000.0
func st() -> int: return int(news_.get("state", {}).get("state", -1))
func floor_y() -> float: return Stage.MID.y + 1.0

## Goes after somebody and strikes, as long as `on` says so.
func hunt(kind: int, on: Callable, sec: float) -> void:
	var t := Time.get_ticks_msec()
	var last := 0
	while on.call() and Time.get_ticks_msec() - t < sec * 1000:
		await get_tree().process_frame
		var all: Dictionary = beasts if kind == 1 else folk.duplicate()
		if kind == 2: all.erase(multiplayer.get_unique_id())
		var id := 0
		var at := Vector3.ZERO
		var best := INF
		for k in all:
			var to := Vector3(all[k][0] - P.pos[0], 0, all[k][2] - P.pos[2])
			if to.length() < best: best = to.length(); id = k; at = to
		if id == 0 or best > 90.0: continue
		yaw = atan2(-at.x, -at.z)
		if best > 1.6:
			var go := at.normalized() * 4.6 * get_process_delta_time()
			P.pos = [P.pos[0] + go.x, floor_y(), P.pos[2] + go.z]
		if best < 3.0 and Time.get_ticks_msec() - last > 750:
			last = Time.get_ticks_msec()
			Net.act("combat_hit", [kind, id, yaw, 0.0, Arms.ONE])

func duel() -> void: # Ann
	cmd("credits Ann 500")
	cmd("give Ann apple 7")
	ok("things to lose", await wait(func(): return credits() >= 500 and bag().any(func(e): return e[0] == "apple")))
	await go_home()
	var at: Array = P.pos.duplicate()
	bag_before = bag()
	var had := credits()
	g("open", ["arena"])
	ok("the arena can be opened", await wait(func(): return phase() == Games.LOBBY))
	g("option", ["goal", 2])
	g("stake", [50])
	ok("Ben joins and is ready", await wait(func(): return rnd.seats.size() == 2 and rnd.seats[1].ready, 25))
	g("start")
	ok("both stand on the sand", await wait(func(): return on_stage() and st() == Arena.INTRO and phase() == Games.PLAY, 10), str(P.pos))
	ok("the blocks of the arena are there", await wait(func(): return W_station().get_block(Stage.MID.x, Stage.MID.y, Stage.MID.z) == Data.bid("gold_block"), 10))
	ok("with a sword and a shield, and nothing of their own", await wait(func(): return bag().size() == 3 and bag()[0][0] == "iron_sword", 5), str(bag()))
	g("do", ["kit", "crusher"])
	ok("another kit can be chosen until it begins", await wait(func(): return bag().size() > 0 and bag()[0][0] == "iron_warhammer", 8), str(bag()))
	g("do", ["kit", "gladiator"])
	ok("the fight begins", await wait(func(): return st() == Arena.FIGHT, 15))
	for a in [["break", [Stage.MID.x, Stage.MID.y, Stage.MID.z]], ["drop", [0, 1]]]: Net.act(a[0], a[1])
	g("do", ["kit", "hunter"])
	await rest(0.3)
	ok("nothing can be broken, dropped or changed now", bag().size() == 3 and W_station().get_block(Stage.MID.x, Stage.MID.y, Stage.MID.z) > 0, str(bag()))
	await hunt(2, func(): return st() == Arena.FIGHT, 40)
	ok("Ben falls and the round is Ann's", st() == Arena.BETWEEN and news_.state.wins[0] == 1, str(news_.state))
	ok("the crowd saw it", news_.has("favour") and news_.favour.f[0] > 0, str(news_.get("favour")))
	ok("the next round begins with both", await wait(func(): return st() == Arena.FIGHT and news_.state.alive == [true, true], 15))
	await hunt(2, func(): return st() == Arena.FIGHT, 40)
	ok("two rounds win the match", st() == Arena.END and news_.state.wins[0] == 2, str(news_.state))
	ok("the results come", await wait(func(): return phase() == Games.RESULTS, 12))
	var me: Array = rnd.results.filter(func(e): return e.name == "Ann")
	ok("the winner gets the bets", me[0].place == 1 and int(me[0].won) == 100, str(rnd.results))
	ok("and everything of their own, where they were", await wait(func(): return not on_stage() and bag() == bag_before and near(at), 20), "%s %s" % [P.pos, bag()])
	ok("the money is right", await wait(func(): return credits() == had - 50 + int(me[0].won) + int(me[0].get("reward", 0)), 3), "%d of %d" % [credits(), had])
	g("leave")

func rival() -> void: # Ben waits for her and hardly defends himself
	cmd("credits Ben 500")
	await wait(func(): return credits() >= 500)
	g("look", [true])
	ok("Ben finds the arena", await wait(func(): return rounds.any(func(r): return r.game == "arena"), 25))
	g("join", [rounds.filter(func(r): return r.game == "arena")[0].id])
	await wait(func(): return phase() == Games.LOBBY and int(rnd.stake) == 50, 5)
	g("ready")
	ok("Ben is taken there", await wait(func(): return on_stage(), 20))
	ok("Ben falls", await wait(func(): return news_.has("fell"), 60))
	ok("and watches from above", await wait(func(): return P.pos[1] > floor_y() + 6.0, 5), str(P.pos))
	ok("then fights again", await wait(func(): return P.pos[1] < floor_y() + 1.0, 15), str(P.pos))
	ok("in the end Ben is home again", await wait(func(): return phase() == Games.RESULTS, 60) and await wait(func(): return not on_stage(), 20))
	g("leave")

func gates() -> void: # Ann alone
	g("open", ["arena"])
	await wait(func(): return phase() == Games.LOBBY)
	g("option", ["goal", 2])
	g("start")
	ok("alone one faces the gates", await wait(func(): return st() == Arena.FIGHT, 25) and news_.state.mode == "waves", str(news_.get("state")))
	ok("two wolves come out", await wait(func(): return beasts.size() == 2, 6) and int(news_.state.left) == 2, "%s %s" % [beasts, news_.state.left])
	g("do", ["salute"])
	ok("the crowd likes to be saluted", await wait(func(): return news_.has("salute") and news_.get("favour", {"f": [0]}).f[0] > 0, 3))
	await hunt(1, func(): return st() == Arena.FIGHT, 40)
	ok("both can be beaten", st() == Arena.BETWEEN and news_.state.fells[0] == 2 and int(news_.state.bout) == 1, str(news_.state))
	ok("three zombies are next", await wait(func(): return beasts.size() == 3, 15), str(beasts.size()))
	ok("without a fight one falls, and that is the end", await wait(func(): return st() == Arena.END, 60) and news_.state.won.is_empty(), str(news_.state))
	ok("one wave counts", await wait(func(): return phase() == Games.RESULTS, 12) and "1 waves" in str(rnd.results[0].note).replace("1 wave,", "1 waves,"), str(rnd.results))
	ok("home again", await wait(func(): return not on_stage(), 20))
	g("leave")
	await rest(0.5)
	ok("nobody is left behind in the arena", beasts.is_empty(), str(beasts))

# ------------------------------------------------------------------ the training yard
func points() -> int: return int(news_.get("points", {}).get("all", 0))
func drill(id: String) -> void:
	news_.clear()
	g("open", ["training"])
	await wait(func(): return phase() == Games.LOBBY)
	g("option", ["drill", id])
	g("start")
	ok("%s: it begins" % id, await wait(func(): return st() == Training.FIGHT, 25), str(news_.get("state")))
func train() -> void: # Ann in the yard, alone
	cmd("give Ann blaster 1")
	cmd("give Ann energy_cell 3")
	await wait(func(): return bag().any(func(e): return e[0] == "energy_cell"))
	bag_before = bag()
	var arms: Dictionary = got.get("combat", {}).duplicate(true)
	await drill("blade")
	ok("one dummy, and a sword for it", await wait(func(): return beasts.size() == 1, 4) and bag().size() == 1, "%s %s" % [beasts, bag()])
	var at: Dictionary = beasts.duplicate(true)
	await hunt(1, func(): return points() == 0, 6)
	ok("three blows fell it, and that is worth points", points() > 40, str(news_.get("points")))
	ok("it never moved and never struck back", at.values()[0][1] == floor_y() and float(stats.hp) == 20.0, "%s %s" % [at, stats.hp])
	ok("two more come", await wait(func(): return beasts.size() == 2, 5), str(beasts.size()))
	await hunt(1, func(): return st() == Training.FIGHT, 75)
	ok("the drill comes to its end", st() == Training.END and points() > 200, "%d points" % points())
	ok("there is a record now", news_.state.note[0]["new"] and int(news_.state.note[0].best) == points(), str(news_.state.note))
	g("do", ["again"])
	ok("alone one can start over at once", await wait(func(): return st() == Training.FIGHT, 6) and int(news_.state.lanes[0].points) == 0, str(news_.state))
	g("leave")
	ok("and leave in the middle", await wait(func(): return not on_stage() and bag() == bag_before, 8))
	await drill("blaster")
	ok("a blaster that is lent is loaded", int(got.combat.mag.get("blaster", {}).get("n", 0)) == 12, str(got.get("combat")))
	g("leave")
	ok("and the own one is as it was", await wait(func(): return not on_stage() and bag() == bag_before and got.combat.mag == arms.get("mag", {}), 8), "%s %s" % [got.combat, arms])
	await drill("shield")
	var shots := [0, 0]
	var on := func(k: String, x: Variant) -> void: if k == "game" and x[0] == "points": shots[int(x[1].why in ["parried", "blocked"])] += 1
	Net.message.connect(on)
	yaw = 0.0
	got.erase("beast_does")
	for i in 5: # up in the last moment: it is 13 blocks away and needs about half a second
		if not await wait(func(): return got.has("beast_does"), 6): break
		got.erase("beast_does")
		await rest(0.95)
		Net.act("combat_guard", [true])
		await rest(0.5)
		Net.act("combat_guard", [false])
	ok("a raised shield stops the shots of the turrets", shots[1] >= 3, str(shots))
	ok("and nobody is hurt here", float(stats.hp) == 20.0)
	var targets := beasts.keys()
	g("leave")
	await wait(func(): return not on_stage(), 8)
	ok("no target is left behind", await wait(func(): return not targets.any(func(k): return beasts.has(k)), 5), str(beasts)) # at home there may be animals

## One of --open N people in the yard, for pictures and to measure it. The first opens it.
func yard() -> void:
	var many := int(preload("res://scripts/main.gd").arg("--open", "0"))
	var game: String = preload("res://scripts/main.gd").arg("--game", "arena")
	if many > 0:
		g("open", ["training"])
		await wait(func(): return phase() == Games.LOBBY)
		ok("everybody is there", await wait(func(): return rnd.seats.size() == many and rnd.seats.all(func(q): return q.ready or q.name == who), 60))
		g("start")
	else:
		g("look", [true])
		if not await wait(func(): return rounds.any(func(r): return r.game == "training"), 100): return ok("there is a yard", false)
		g("join", [rounds.filter(func(r): return r.game == "training")[0].id])
		await wait(func(): return phase() == Games.LOBBY, 5)
		var t := Time.get_ticks_msec()
		while phase() == Games.LOBBY and Time.get_ticks_msec() - t < 90000:
			if rnd.seats.any(func(q): return q.name == who and not q.ready): g("ready")
			await rest(0.5)
	await wait(func(): return st() == Training.FIGHT, 60)
	await hunt(1, func(): return st() == Training.FIGHT, 90)
	ok("trained to the end", await wait(func(): return st() == Training.END or phase() == Games.RESULTS, 90), str(news_.get("state", {}).get("note")))
	g("leave")

## Fills an arena that somebody else opened: joins, chooses a kit by its name, circles the nearest foe and strikes now
## and then. For pictures and to measure many fighters. --calm: seconds between two blows, --peace: seconds without any,
## --open 8: opens it and begins when 8 are there.
func spar() -> void:
	var calm := float(preload("res://scripts/main.gd").arg("--calm", "2.0"))
	var peace := float(preload("res://scripts/main.gd").arg("--peace", "0"))
	var many := int(preload("res://scripts/main.gd").arg("--open", "0"))
	var game: String = preload("res://scripts/main.gd").arg("--game", "arena")
	if many > 0:
		g("open", [game])
		await wait(func(): return phase() == Games.LOBBY)
		ok("everybody is there", await wait(func(): return rnd.seats.size() == many and rnd.seats.all(func(q): return q.ready or q.name == who), 60))
		g("start")
	else:
		g("look", [true])
		if not await wait(func(): return rounds.any(func(r): return r.game == game), 120): return ok("there is a game", false)
		g("join", [rounds.filter(func(r): return r.game == game)[0].id])
		await wait(func(): return phase() == Games.LOBBY, 5)
		var t := Time.get_ticks_msec()
		while phase() == Games.LOBBY and Time.get_ticks_msec() - t < 90000: # whoever opened it may still change something
			if rnd.seats.any(func(q): return q.name == who and not q.ready): g("ready")
			await rest(0.5)
	await spar_on(calm, peace)
	ok("sparred to the end", phase() == Games.RESULTS)
	g("leave")

## Fights by itself until the match is over.
func spar_on(calm: float, peace: float) -> void:
	await wait(func(): return on_stage() and phase() == Games.PLAY, 60)
	g("do", ["kit", Arena.KITS[absi(hash(who)) % 4].id])
	var mine: int = rnd.seats.find_custom(func(q): return q.name == who)
	var last := Time.get_ticks_msec() + randi() % 1500
	var side := 1.0 if hash(who) % 2 else -1.0
	while phase() == Games.PLAY and Net.online():
		await get_tree().process_frame
		pose = 0
		if news_.has("fell") and st() == Arena.BETWEEN: peace = 0.0
		if st() != Arena.FIGHT or not news_.state.alive[mine]: continue
		var dt := minf(get_process_delta_time(), 0.1)
		var at := Vector3.ZERO
		var id := 0
		for i in rnd.seats.size():
			if news_.state.team[i] == news_.state.team[mine] or not news_.state.alive[i] or not folk.has(int(rnd.seats[i].peer)): continue
			var to := Vector3(folk[int(rnd.seats[i].peer)][0] - P.pos[0], 0, folk[int(rnd.seats[i].peer)][2] - P.pos[2])
			if id == 0 or to.length() < at.length(): id = int(rnd.seats[i].peer); at = to
		if id == 0: continue
		yaw = atan2(-at.x, -at.z)
		var out := Vector3(P.pos[0] - Stage.MID.x, 0, P.pos[2] - Stage.MID.z - Stage.APART * int(news_.facts.slot))
		var go := at.normalized() * (4.6 if at.length() > 2.4 else (-2.0 if at.length() < 1.6 else 0.0)) + at.normalized().cross(Vector3.UP) * side * (1.4 if at.length() < 6.0 else 0.0)
		var lies: Array = lying.values() if rnd.game == "pit" else []
		if lies and at.length() > 2.5: # in the Pit one runs for what flies in
			var to: Vector3 = (lies[-1][0] as Vector3) - Vector3(0.5, 0, 0.5) - out
			go = Vector3(to.x, 0, to.z).normalized() * 4.6
		if out.length() > (17.0 if rnd.game == "arena" else 8.0): go -= out.normalized() * 2.0
		P.pos = [P.pos[0] + go.x * dt, floor_y(), P.pos[2] + go.z * dt]
		pose = 2 if go.length() > 3.0 else int(go.length() > 0.3)
		if at.length() < 2.9 and fight_for() > peace and Time.get_ticks_msec() - last > calm * 1000:
			last = Time.get_ticks_msec() + randi() % 400
			Net.act("combat_hit", [2, id, yaw, 0.0, Arms.ONE])

# ------------------------------------------------------------------ tournaments and the ranking
func ranks() -> Dictionary:
	got.erase("ranks")
	Net.act("arena_ranks", [])
	await wait(func(): return got.has("ranks"), 5)
	return got.get("ranks", {})

func cup() -> void: # Ann, with Ben and Cleo
	cmd("credits Ann 500")
	await wait(func(): return credits() >= 500)
	g("open", ["arena"])
	await wait(func(): return phase() == Games.LOBBY)
	for o in [["mode", "cup"], ["goal", 2], ["rated", "yes"]]: g("option", o)
	g("stake", [50])
	ok("three come", await wait(func(): return rnd.seats.size() == 3 and rnd.seats.all(func(q): return q.ready), 40))
	g("start")
	ok("two of three fight, Ann rests and looks on from above", await wait(func(): return on_stage() and st() == Arena.INTRO, 10) and news_.state.alive == [false, true, true] and await wait(func(): return P.pos[1] > floor_y() + 6.0, 5), str(news_.get("state")))
	ok("the first is no final", Cup.title(news_.state.cup) == "Semi-final", str(news_.state.cup))
	ok("the winner meets Ann", await wait(func(): return news_.state.cup.rounds.size() == 2 and st() == Arena.FIGHT, 90) and news_.state.alive[0] and P.pos[1] < floor_y() + 1.0 and news_.state.alive.count(true) == 2, str(news_.state))
	ok("in the final", Cup.title(news_.state.cup) == "The final")
	await hunt(2, func(): return st() == Arena.FIGHT, 60)
	ok("then it is over", await wait(func(): return phase() == Games.RESULTS, 25), str(news_.state))
	var by := {}
	for e in rnd.results: by[int(e.place)] = e
	ok("with three places", by.size() == 3 and by.has(3), str(rnd.results))
	ok("the winner gets the bets of three", by[1].won == 150 and by[2].won == 0, str(rnd.results))
	ok("the ranking has moved", "ranking +" in by[1].note and "ranking -" in by[3].note, str(rnd.results))
	await wait(func(): return not on_stage(), 20)
	g("leave")
	await rest(0.5)
	await _wear_it(by[1].name == who)
	var r := await ranks()
	ok("and is a list now", r.top.size() == 3 and r.top[0][0] == by[1].name and r.top[0][1] > r.top[2][1] and r.games == 1, str(r))
	Net.act("arena_find", [true])
	ok("Ann looks for an opponent", await wait(func(): return got.get("ranks", {}).get("waits", false), 5))
	ok("and is taken to somebody of the same strength", await wait(func(): return on_stage() and st() == Arena.INTRO, 60) and rnd.seats.size() == 2 and rnd.options.rated == "yes", str(rnd))
	await wait(func(): return st() == Arena.FIGHT, 20)
	g("leave")
	ok("home again", await wait(func(): return not on_stage(), 10))
	for i in 12: # as soon as Ben has been celebrated
		r = await ranks()
		if r.games == 2: break
		await rest(1.0)
	ok("leaving counts as losing", r.games == 2, str(r))
## Only who has won a tournament may call themselves so.
func _wear_it(won: bool) -> void:
	got.erase("who")
	Net.act("way_title", ["cup"])
	Net.act("way_look", ["cup"])
	Net.act("way_title", ["golds"])
	await rest(0.6)
	var w: Dictionary = got.get("way", {})
	ok("a winner may wear the title and the laurel, others may not", w.title == ("cup" if won else "") and w.look == ("cup" if won else ""), str([won, w]))
func guest() -> void: # Ben and Cleo
	cmd("credits %s 500" % who)
	await wait(func(): return credits() >= 500)
	g("look", [true])
	ok("%s finds the tournament" % who, await wait(func(): return rounds.any(func(r): return r.game == "arena" and r.stake == 50), 40))
	g("join", [rounds.filter(func(r): return r.game == "arena")[0].id])
	await wait(func(): return phase() == Games.LOBBY, 5)
	g("ready")
	await spar_on(0.9, 0.0)
	ok("it is over for %s too" % who, await wait(func(): return phase() == Games.RESULTS, 30), str(phase()))
	await _wear_it(rnd.results[0].name == who)
	await wait(func(): return not on_stage(), 20)
	g("leave")
	if who != "Ben": return
	await rest(3.0)
	Net.act("arena_find", [true])
	ok("Ben is taken to Ann", await wait(func(): return on_stage() and st() == Arena.INTRO, 60))
	ok("who gives up, so Ben wins", await wait(func(): return phase() == Games.RESULTS, 60) and rnd.results[0].name == "Ben" and "ranking +" in rnd.results[0].note, str(rnd.get("results")))
	g("leave")

# ------------------------------------------------------------------ the Pit
## Runs to what was thrown in last. Returns what it was, "" when nothing was got in time.
func fetch() -> String:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 14000 and st() == Arena.FIGHT:
		await get_tree().process_frame
		if news_.has("taken") and int(news_.taken.i) == 0 and Time.get_ticks_msec() - t > 100: return news_.taken.what
		if lying.is_empty(): continue
		var to: Vector3 = lying.values()[0][0] - Stage.local(int(news_.facts.slot), P.pos)
		if Vector2(to.x, to.z).length() < 0.3: continue
		var go := Vector3(to.x, 0, to.z).normalized() * 4.6 * get_process_delta_time()
		P.pos = [P.pos[0] + go.x, floor_y(), P.pos[2] + go.z]
	return ""

func brawl() -> void: # Ann
	cmd("give Ann apple 7")
	await wait(func(): return bag().any(func(e): return e[0] == "apple"))
	await go_home()
	bag_before = bag()
	g("open", ["pit"])
	ok("the Pit can be opened", await wait(func(): return phase() == Games.LOBBY))
	g("option", ["goal", 2])
	ok("Ben comes", await wait(func(): return rnd.seats.size() == 2 and rnd.seats[1].ready, 25))
	g("start")
	ok("the cellar stands, and nobody has anything in their hands", await wait(func(): return on_stage() and st() == Arena.INTRO, 10) and await wait(func(): return W_station().get_block(Stage.MID.x, Stage.MID.y, Stage.MID.z) == Data.bid("lamp") and bag().is_empty(), 10), str(bag()))
	ok("the fight begins", await wait(func(): return st() == Arena.FIGHT, 15))
	ok("something flies in", await wait(func(): return not lying.is_empty(), 5))
	var at: Vector3 = lying.values()[0][0]
	var far := [P.pos, folk[int(rnd.seats[1].peer)]].map(func(p): return Stage.local(int(news_.facts.slot), p).distance_to(at))
	ok("about as far from one as from the other", absf(far[0] - far[1]) < 3.0, str(far))
	news_.erase("taken")
	var what := await fetch()
	ok("whoever gets there first has it", Pit.THINGS.has(what), what)
	ok("in the hand, good for a few blows", await wait(func(): return inv.any(func(e): return e != null and e[0] == what and Pit.THINGS[what] in [int(e[1]), int(e[2])]), 3) and bag().size() == 1, str(bag()))
	await hunt(2, func(): return st() == Arena.FIGHT, 60)
	ok("Ben falls", st() == Arena.BETWEEN and news_.state.wins[0] == 1, str(news_.state))
	ok("and the next round begins with bare hands again", await wait(func(): return st() == Arena.FIGHT and bag().is_empty(), 15), str(bag()))
	await hunt(2, func(): return st() == Arena.FIGHT, 60)
	ok("two rounds win", await wait(func(): return phase() == Games.RESULTS, 15) and rnd.results[0].name == "Ann", str(rnd.results))
	ok("home with everything of their own", await wait(func(): return not on_stage() and bag() == bag_before, 20), str(bag()))
	g("leave")
	# alone, against the house, without anything
	await rest(0.5)
	news_.clear()
	g("open", ["pit"])
	await wait(func(): return phase() == Games.LOBBY and rnd.seats.size() == 1)
	g("option", ["kits", "none"])
	g("start")
	ok("alone one meets the house", await wait(func(): return st() == Arena.FIGHT and beasts.size() == 2, 25) and news_.state.mode == "waves", str(news_.get("state")))
	await hunt(1, func(): return st() == Arena.FIGHT, 40)
	ok("bare hands are enough for the first two", st() == Arena.BETWEEN and news_.state.fells[0] == 2, str(news_.state))
	ok("and nothing was thrown in", lying.is_empty() and not news_.has("gift") or Pit.GIFTS.has(news_.gift.g[1]) and not Pit.THINGS.has(news_.gift.g[1]), str(news_.get("gift")))
	g("leave")
	ok("home again", await wait(func(): return not on_stage(), 20))

func brawler() -> void: # Ben
	g("look", [true])
	ok("Ben finds the Pit", await wait(func(): return rounds.any(func(r): return r.game == "pit"), 40))
	g("join", [rounds.filter(func(r): return r.game == "pit")[0].id])
	await wait(func(): return phase() == Games.LOBBY, 5)
	g("ready")
	ok("Ben falls", await wait(func(): return news_.has("fell"), 90))
	ok("and is home in the end", await wait(func(): return phase() == Games.RESULTS, 90) and await wait(func(): return not on_stage(), 20))
	g("leave")
