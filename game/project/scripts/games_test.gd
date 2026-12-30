class_name GamesTest
extends RefCounted
## Checks of the group games that need no server, run with `-- --selftest games`.

static func run(ok: Callable) -> void:
	for g in Games.all():
		var there: bool = ["name", "tag", "text", "how", "color", "min", "max", "options", "stakes", "split", "reward"].all(func(k): return g.has(k))
		ok.call("%s has everything a game needs" % g.id, there and ResourceLoader.exists("res://scripts/server/round_%s.gd" % g.id) and ResourceLoader.exists("res://scripts/client/game_%s.gd" % g.id))
		var u := Games.usual(g)
		ok.call("%s: its options can be chosen" % g.id, u.keys().all(func(k): return Games.may(g, k, u[k])) and not Games.may(g, "nonsense", 1))
	places(ok)
	shares(ok)
	orbit(ok)
	orbit_table(ok)
	orbit_guide(ok)
	freighter(ok)
	stowaway(ok)
	races(ok)
	showpiece(ok)

## Every game is played somewhere, and one can stand there.
static func places(ok: Callable) -> void:
	for g in Games.all():
		ok.call("%s has a place in the world and a picture" % g.id, (g.where == "table" or Games.doors().any(func(d): return d.game == g.id)) and ResourceLoader.exists("res://pictures/game_%s.jpg" % g.id))
	ok.call("every race course has its own stand", Games.doors().filter(func(d): return d.game == "race").size() == Race.all().size())
	var w := Data.make_world(Data.planets[Station.body()].id)
	var bad := []
	for d in Games.doors().filter(func(e): return e.b == Station.body()):
		var front := Vector2(sin(d.yaw), cos(d.yaw))
		for i in [0.0, 1.5, 2.5]:
			var x := int(floor(d.at[0] + front.x * i))
			var z := int(floor(d.at[2] + front.y * i))
			w.ensure(x >> 5, z >> 5)
			if w.get_block(x, d.at[1] - 1, z) <= 0 or range(3).any(func(k): return w.get_block(x, d.at[1] + k, z) != 0): bad.append([d.id, x, z])
	for q in Games.data().tables:
		w.ensure(int(q[0]) >> 5, int(q[2]) >> 5)
		if Data.blocks[w.get_block(int(q[0]) - 1, int(q[1]), int(q[2]) - 1)].get("use", "") != "games": bad.append(q)
	ok.call("the stands and tables of the station stand on its floor with room in front", bad.is_empty(), str(bad))

static func shares(ok: Callable) -> void:
	var bad := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 400:
		var ranks := []
		for k in rng.randi_range(1, 10): ranks.append({"id": "p%d" % k, "place": rng.randi_range(1, 5)})
		var pot := rng.randi_range(1, 5000)
		var s := Games.shares(pot, [[1.0], [0.6, 0.3, 0.1], [0.7, 0.3]][i % 3], ranks)
		if s.values().reduce(func(a, b): return a + b, 0) != pot or s.values().any(func(n): return n < 0): bad += 1
	ok.call("every pot is paid out to the last credit", bad == 0, "%d wrong" % bad)
	ok.call("winners who share a place share the pot", Games.shares(100, [1.0], [{"id": "a", "place": 1}, {"id": "b", "place": 1}, {"id": "c", "place": 3}]) == {"a": 50, "b": 50})

static func orbit(ok: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var stuck := 0
	var lost := 0
	var wrong := 0
	var moves := 0
	var all := Orbit.full().size()
	for game in 300:
		var o := Orbit.new()
		o.stack = game % 2 == 0
		var many := 2 + game % 5
		o.deal(many, game % many, rng)
		var won := false
		for t in 2000:
			moves += 1
			var i := o.turn
			var m := o.think()
			if o.hands[i].size() == 2 and rng.randf() < 0.6: o.call_last(i)
			var ev: Array = o.play(m[0], m[1]) if m[0] >= 0 else (o.draw() if o.drew < 0 else o.pass_on())
			if ev.is_empty(): wrong += 1
			if o.bare >= 0 and rng.randf() < 0.3: o.catch((o.bare + 1) % many)
			if t == 30 and many > 2 and game % 7 == 0: o.leaves(o.turn)
			if o.out.has(o.turn): wrong += 1
			var n := o.deck.size() + o.pile.size()
			for h in o.hands: n += h.size()
			if n != all: lost += 1
			if ev.any(func(e): return e[0] == "win"):
				won = true
				break
		if not won: stuck += 1
	ok.call("Orbit: 300 games come to an end", stuck == 0, "%d didn't, %d moves each" % [stuck, moves / 300])
	ok.call("Orbit: no card is ever lost or doubled", lost == 0, str(lost))
	ok.call("Orbit: every move of the crew is allowed", wrong == 0, str(wrong))
	var o := Orbit.new()
	o.deal(3, 0, rng)
	o.pile = [0 * 16 + 5]
	o.world = 0
	o.hands[0] = [16 + 5, 32 + 7, 3, 4 * 16 + Orbit.WORMHOLE, 40]
	ok.call("Orbit: same number, same world and the Wormhole fit, others don't", o.fits(21) and not o.fits(39) and o.fits(3) and o.fits(78))
	ok.call("Orbit: nobody plays a card they don't have", o.play(6).is_empty() and o.play(39).is_empty())

## What one sees of it: the pile, and a sign for everything a move can do.
static func orbit_table(ok: Callable) -> void:
	var near := INF
	for top in 40:
		var at := range(maxi(0, top - OrbitBoard.LEFT + 1), top + 1).map(func(n): return OrbitBoard.on_pile(n, top).origin.y)
		for i in range(1, at.size()): near = minf(near, at[i] - at[i - 1])
	ok.call("Orbit: every card of the pile lies above the one before", near > 0.002, str(near))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var kinds := {}
	var missed := []
	for game in 60:
		var o := Orbit.new()
		o.stack = game % 2 == 0
		o.deal(4, 0, rng)
		for t in 400:
			var was := {"world": o.world, "dir": o.dir, "due": o.due, "turn": o.turn}
			var m := o.think()
			var ev: Array = o.play(m[0], m[1]) if m[0] >= 0 else (o.draw() if o.drew < 0 else o.pass_on())
			if ev.any(func(e): return e[0] == "win"): break
			var now := {"world": o.world, "dir": o.dir, "due": o.due, "turn": o.turn}
			var l := OrbitSigns.read(ev, now, was)
			var has := func(k: String) -> bool: return l.any(func(x): return x.k == k)
			for x in l: kinds[x.k] = true
			if o.world != was.world and not has.call("world"): missed.append("world")
			if o.dir != was.dir and not has.call("way"): missed.append("way")
			if o.due > was.due and not has.call("due"): missed.append("due")
			if ev.any(func(e): return e[0] == "skip") != has.call("skip"): missed.append("skip")
			var special: bool = m[0] >= 0 and Orbit.kind(m[0]) >= 10
			var words := OrbitSigns.words(ev, now, was, func(i): return "You" if i == 0 else "P%d" % i, 0)
			if (special or l.any(func(x): return x.k in ["world", "way", "skip"])) and words == "": missed.append("words")
	ok.call("Orbit: a new world, a turned direction, a skip and cards to draw all have a sign", missed.is_empty() and kinds.size() == 5, "%s %s" % [missed.slice(0, 5), kinds.keys()])
	var say := func(ev: Array, now: Dictionary) -> String: return OrbitSigns.words(ev, now, {"world": 0}, func(i): return ["You", "Pim", "Odo"][i], 0)
	var a: String = say.call([["play", 1, 4 * 16 + Orbit.WORMHOLE]], {"world": 2, "due": 0, "turn": 2})
	var b: String = say.call([["play", 1, Orbit.GRAVITY], ["draw", 0, 2], ["skip", 0]], {"world": 0, "due": 0, "turn": 2})
	ok.call("Orbit: the words are right for oneself and for others", a == "Pim plays Wormhole and chooses Ashka (red)" and b == "Pim plays Earth Gravity. You draw 2 and are skipped", "%s | %s" % [a, b])

## Somebody who only does what the screen says and knows no rules gets through every game.
static func orbit_guide(ok: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var stuck := 0
	var lost := []
	var said := {}
	for game in 80:
		var o := Orbit.new()
		o.stack = game % 2 == 0
		o.deal(3, 0, rng)
		var won := false
		for t in 1500:
			if o.turn != 0:
				var m := o.think()
				var e: Array = o.play(m[0], m[1]) if m[0] >= 0 else (o.draw() if o.drew < 0 else o.pass_on())
				won = e.any(func(x): return x[0] == "win")
			else:
				var hand: Array = o.hands[0]
				var may := hand.map(o.fits)
				var x := OrbitGuide.now_do({"me": 0, "safe": o.safe, "bare": o.bare, "due": o.due, "drew": o.drew, "top": o.top(), "world": o.world}, hand, may, true, func(i): return "P%d" % i)
				said[x.key] = true
				if x.hot.contains("Last Light!") != (hand.size() < 3 and 0 not in o.safe and not (o.bare > 0)): lost.append("Last Light with %d" % hand.size())
				if not x.key.contains("[key:Space]") or x.why == "": lost.append(str(x))
				if x.key.contains("Draw") and not x.key.contains("[key:F]") and may.has(true) or x.key.contains("Play") and not may.has(true): lost.append(x.key)
				var i := may.find(true) # Space
				var e: Array = o.play(hand[i], 0) if i >= 0 else o.draw()
				if e.is_empty(): lost.append("nothing happened: " + x.key)
				won = e.any(func(q): return q[0] == "win")
			if won: break
		if not won: stuck += 1
	ok.call("Orbit: whoever only follows the screen gets through 80 games", stuck == 0 and lost.is_empty() and said.size() > 4, "%d stuck, %s, %d different lines" % [stuck, lost.slice(0, 3), said.size()])
	var n := {"top": 3 * 16 + 6, "world": 3}
	ok.call("Orbit: it says what fits in colors", OrbitGuide.fitting(n) == "blue or a 6" and OrbitGuide.fitting({"top": 78, "world": 0}) == "green" and OrbitGuide.fitting({"top": 16 + 10, "world": 1}) == "orange or an Eclipse")
	var r := {"host": "a", "fill": 4, "called": false, "seats": [{"id": "a", "name": "Ann", "ready": true}, {"id": "b", "name": "Ben", "ready": false}, {"id": "c", "name": "Cleo", "ready": false}]}
	var host := OrbitGuide.lobby(r, "a")
	var guest := OrbitGuide.lobby(r, "b")
	var asked := OrbitGuide.lobby(r.merged({"called": true}, true), "b")
	var waits := OrbitGuide.lobby(r.merged({"called": true}, true), "a")
	r.seats[1].ready = true
	var done := OrbitGuide.lobby(r, "b")
	ok.call("Orbit: the lobby tells everybody what is missing", host.title == "Ben and Cleo are not ready yet" and guest.key == "[key:Space] I'm ready" and asked.title == "Ann wants to start. Are you ready?" and waits.title == "Waiting for Ben and Cleo" and waits.key == "" and done.note == "Waiting for Cleo.", "%s | %s | %s | %s" % [host.title, asked.title, waits.title, done.note])

static func freighter(ok: Callable) -> void:
	ok.call("Stowaway: every job, panel, duct and seat on the freighter can be reached", Freighter.faults().is_empty(), str(Freighter.faults()))
	var far := 0.0
	for k in Freighter.JOBS.size(): far = maxf(far, Freighter.length(Freighter.way(Freighter.BELL + Vector3(0, 0, 4), Freighter.job_at(k))))
	ok.call("Stowaway: no job is far from the mess", far < 60.0, "%.0f blocks" % far)
	var st := Stage.new()
	Freighter.build(st)
	var n := 0
	for k in st.cols: n += st.cols[k].size()
	ok.call("Stowaway: the freighter is small enough to send", n < 24000, "%d blocks, %d KB in %d columns" % [n, n * 8 / 1024, st.cols.size()])

## The server as far as a round without players needs it.
class NoServer:
	var time := 0.0
	var by_id := {}
	var ranks: Array = []
	var rounds := {}
	func send(_p, _k, _d = null) -> void: pass
	func finish(_r, list: Array) -> void: ranks = list

static func stowaway(ok: Callable) -> void:
	var wins := {"good": 0, "bad": 0}
	var why := {}
	var told := {"was frozen": 0, "in the ice": 0, "did not report": 0, "rang": 0, "airlock": 0, "the wrong one": 0, "Brig": 0, "went out": 0, "leaked": 0, "course": 0, "radio": 0}
	var long := 0.0
	var stuck := 0
	var cost := 0
	var ticks := 0
	const GAMES := 60
	for g in GAMES:
		var s := NoServer.new()
		var r: Round = load("res://scripts/server/round_stowaway.gd").new()
		r.s = s
		r.hub = s
		r.game = Games.info("stowaway")
		r.options = Games.usual(r.game)
		r.rng.seed = g + 1
		r.phase = Games.PLAY
		for i in [6, 6, 8, 10][g % 4]: r.add_bot()
		r.begin()
		var t0 := Time.get_ticks_usec()
		while s.ranks.is_empty() and s.time < 1500.0:
			s.time += 0.2
			ticks += 1
			r.tick(0.2)
		cost += Time.get_ticks_usec() - t0
		if s.ranks.is_empty(): stuck += 1
		else:
			wins[r.won] += 1
			var w: String = r.why.get_slice(".", 0)
			why[w] = why.get(w, 0) + 1
			for x in r.story: for k in told: if k in x[1]: told[k] += 1
			long += s.time
	ok.call("Stowaway: %d games come to an end" % GAMES, stuck == 0, "%d didn't, %.0f s each" % [stuck, long / GAMES])
	ok.call("Stowaway: both sides win now and then", wins.good > GAMES / 5 and wins.bad > GAMES / 5, "%s %s" % [wins, why])
	ok.call("Stowaway: everything that can happen on the ship happens", told.values().min() > 0, str(told))
	ok.call("Stowaway: costs the server less than 10 ms a second", cost / 1000.0 / (ticks * 0.2) < 10.0, "%.2f ms" % (cost / 1000.0 / (ticks * 0.2)))

static func map() -> void: ## prints the ship, to look at while changing it
	Freighter._fill()
	for z in range(-37, 30):
		var l := ""
		for x in range(-26, 28):
			var k := Vector2i(x, z)
			var ch := "."
			if Freighter.plan().has(k): ch = "#" if Freighter._full.has(k) else (":" if Freighter.plan()[k] < 0 else " ")
			elif Freighter._edge.has(k): ch = "-"
			for i in Freighter.doors().size(): if k in Freighter.doors()[i].cells: ch = "D"
			for d in Freighter.DUCTS: if k == Vector2i(d[0], d[1]): ch = "o"
			l += ch
		print("MAP %4d %s" % [z, l])

static func races(ok: Callable) -> void:
	var names: Array = Games.info("race").options[0].list.map(func(q): return q[0])
	ok.call("every course can be chosen", names == Race.all().map(func(q): return q.id) and Race.all().all(func(q): return Race.KIND.has(q.kind) and Data.planet_index.has(q.world)))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var most := 0.0
	for q in Race.all():
		var w: GlobeWorld = Data.make_world(q.world)
		var t0 := Time.get_ticks_usec()
		var r := Race.new(q.id, w)
		most = maxf(most, (Time.get_ticks_usec() - t0) / 1000.0)
		# one lap along the line, at the pace of the position reports
		var n := 0
		var was: Vector3 = r.grid(5)[0]
		var d := -r.back(5)
		var turns := 0
		while d < r.long * 2.0 + 10.0:
			d += r.kind.speed * 0.2
			var p: Vector3 = r.at(d)[0]
			if n < r.need(2) and r.passes(n, was, p) >= 0.0: n += 1
			elif n < r.need(2) and r.done(n, p) > r.done(n, was) + r.kind.speed * 0.5: turns += 1
			was = p
		var close: float = range(r.gates.size()).map(func(i): return Vector3(r.gates[i].p).distance_to(r.gates[(i + 1) % r.gates.size()].p)).min()
		ok.call("%s: two laps along the line pass every gate once" % q.name, n == r.need(2) and close > r.kind.reach * 2.0, "%d of %d, nearest gates %.0f apart" % [n, r.need(2), close])
		var bad := []
		for i in r.pts.size():
			var x := posmod(r.mid.x + int(r.pts[i].x), int(Data.planets[r.body].width))
			var z := r.mid.y + int(r.pts[i].z)
			var h := w.height(x, z)
			if q.kind == "sea" and h > Space.SEA - 2 or q.kind == "air" and r.pts[i].y - h < 9.0 or q.kind == "land" and Data.planets[r.body].get("liquid") and h <= Space.SEA: bad.append(i)
			if not Places.at(r.body, x, z).is_empty() or Places.near_site(r.body, x, z, 24): bad.append(-i)
			if Race.road(r.body, x, z) == "" or Places.no_claim(r.body, x, z) == "": bad.append(i)
		ok.call("%s: free way, away from places, and nobody can claim or build there" % q.name, bad.is_empty(), str(bad))
		var steady := true
		for pace in 3:
			var b := r.rival(rng, pace, pace)
			var last := -999.0
			for t in 900:
				var far := r.gone(b, t * 0.25)
				if far < last - 0.01: steady = false
				last = far
			if absf(r.gone(b, r.takes(b, r.long)) - r.long) > 0.1: steady = false
			if absf(r.takes(b, r.long) / r.par(1, pace) - 1.0) > 0.16: steady = false
		ok.call("%s: rivals only go forward and need about the time of their medal" % q.name, steady and r.medal(1, r.par(1, 2) - 0.1) == 2 and r.medal(1, r.par(1, 0) + 1.0) == -1)
	ok.call("a course is worked out in a moment", most < 120.0, "%.0f ms" % most)
	var t := Time.get_ticks_usec()
	for i in 10000: Race.road(0, 172000 + i, 61531)
	ok.call("asking whether somebody races here costs nothing", Time.get_ticks_usec() - t < 60000, "%.2f microseconds" % ((Time.get_ticks_usec() - t) / 10000.0))

static func showpiece(ok: Callable) -> void:
	var data := Showground.data()
	ok.call("themes, grounds and a jury of three", data.themes.size() >= 50 and data.jury.size() == 3 and data.jury.all(func(q): return q.words.size() == 4))
	ok.call("every ground can be chosen and is made of known blocks", Games.info("showpiece").options[2].list.map(func(q): return q[0]) == data.settings.keys() and data.settings.values().all(func(q): return ["top", "under", "way", "trim", "lamp"].all(func(k): return Data.bid(q[k]) > 0)))
	ok.call("what one starts with can be placed", data.kit.size() == 9 and data.kit.all(Showground.may))
	ok.call("only what is there to be built with", Data.items.keys().filter(Showground.may).size() > 800 and not ["ship_wren", "iron_pickaxe", "apple", "games_nothing", "game_table"].any(Showground.may), str(Data.items.keys().filter(Showground.may).size()))
	for n in range(1, 9):
		var used := {}
		var fine := true
		for i in n:
			var c := Showground.corner(i, n)
			for x in Showground.SIZE: for z in Showground.SIZE:
				var p := Vector3i(c.x + x, 1, c.z + z)
				if used.has(p) or not Showground.holds(i, n, p) or Vector3(p).length() > 118.0: fine = false
				used[p] = true
			for k in 8: # nobody stands inside a plot to look at it
				var at := Showground.stand(i, n, k, 8)
				if Showground.plot_at(n, at) >= 0: fine = false
		if not fine or n in [1, 8]: ok.call("%d plots beside each other" % n, fine)
	var t := Time.get_ticks_usec()
	var st := Stage.new(0)
	Showground.build(st, 8, Showground.setting("meadow"))
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	ok.call("the ground for eight is made in a moment", ms < 250.0, "%d ms" % ms)
	# the jury
	var stone := Data.bid("stone_bricks")
	var tower := {}
	for y in range(1, 25): for x in 6: for z in 6: tower[Vector3i(x, y, z)] = stone
	var hut := {}
	var some: Array = ["oak_planks", "birch_planks", "white_concrete", "red_concrete", "stone_bricks", "glass", "sandstone", "oak_log", "lamp"].map(Data.bid)
	for i in 72: hut[Vector3i(i % 9, 1 + i / 27, i % 27 / 9)] = some[i % 9]
	var home := {}
	for i in 60: home[Vector3i(i % 10, 1, i / 10)] = Data.bid("oak_stairs") if i % 2 else Data.bid("oak_table")
	home[Vector3i(0, 2, 0)] = Data.bid("lamp")
	var a := Showground.jury(tower)
	var b := Showground.jury(hut)
	var c := Showground.jury(home)
	ok.call("each of the jury likes something else", a[0] >= 4 and a[1] <= 2 and b[1] >= 4 and b[0] < a[0] and c[2] >= 4 and a[2] == 1, "%s %s %s" % [a, b, c])
	ok.call("one block is not a showpiece", Showground.jury({Vector3i(1, 1, 1): stone}).max() <= 2 and Showground.jury({Vector3i(1, 0, 1): 0}) == [1, 1, 1])
	ok.call("stars of players count twice", is_equal_approx(Showground.score([5, 5], [1, 2, 3]), 26.0 / 7.0) and is_equal_approx(Showground.score([], [3, 4, 5]), 4.0))
