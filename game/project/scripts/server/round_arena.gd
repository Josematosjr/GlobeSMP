extends Round
## The Colosseum: bouts between players, or waves out of the gates. Who hits whom, how hard and what a guard does is the
## fighting's (part_combat.gd); this decides who may, what a knockout means, what the crowd thinks and who wins.
## Numbers, kits and places: scripts/arena.gd.

## What comes out of the gates: [kind, how many for one player, how many more for each further one].
const WAVES := [
	[["wolf", 2, 1]],
	[["zombie", 3, 1.5]],
	[["skeleton_sword", 1, 1], ["skeleton", 1, 0.5], ["zombie", 1, 0.5]],
	[["lion", 2, 1]],
	[["horned_brute", 1, 0.4], ["wolf", 1, 1]],
	[["skeleton_shield", 2, 1], ["dune_scorpion", 1, 1]],
	[["frozen_walker", 3, 1.5], ["gloom_caster", 1, 0.5]],
	[["dusk_golem", 1, 0.25], ["skeleton", 1, 1]],
	[["night_panther", 3, 1], ["cinder_hound", 2, 1]],
	[["raider_scout", 2, 1], ["raider_gunner", 1, 0.5]],
	[["prism_duelist", 2, 1], ["pale_caster", 1, 0.5], ["zombie_guard", 1, 1]],
	[["magma_golem", 1, 0.4], ["raider_guard", 2, 1]]]
const LONG := {2: 4, 3: 8, 5: 12} ## how many waves there are
const DUEL := {2: 1, 3: 2, 5: 3} ## bouts one has to win in a duel of a tournament

var ground: GDScript = Arena ## where it happens: numbers, kits, places and the building
var waves: Array = WAVES
var book := "arena" ## what a player's bests here are called: arena_wins, arena_cups, arena_wave
var mode := "ffa"
var state := Arena.INTRO
var ends := 0.0 ## of this state
var began := 0.0 ## the bout
var bout := 0
var team: Array = []
var alive: Array = []
var wins: Array = []
var kits: Array = [] ## what each has chosen
var worn: Array = [] ## and what they fight with now
var fells: Array = []
var favour: Array = []
var last: Array = [] ## seat -> the last things the crowd saw of them
var beasts := {} ## number -> kind
var gifts := {} ## number -> [place, what, until]
var next_gift := 1
var told_favour := []
var sec := 0.0
var burn := 0.0
var saluted: Array = [] ## seat -> when they may play to the crowd again
var note := ""
var won: Array = [] ## seats that won the bout
var cup: Cup ## a tournament, null in every other match
var bouts := 0 ## in this duel of it

func ready_up() -> void:
	raise(func(st): ground.raise(st))
	mode = options.mode
	if mode != "waves" and seats.filter(func(q): return q.state == "in").size() < 2:
		mode = "waves"
		for p in here(): s.tell(p, "Nobody is here to fight you, so you face %s." % ground.HOST, "#ffd27a")
	if mode == "cup" and seats.filter(func(q): return q.state == "in").size() < 3:
		mode = "ffa"
		for p in here(): s.tell(p, "A tournament needs three or more. This is a duel.", "#ffd27a")
	split = [0.7, 0.3] if mode == "cup" and seats.size() > 3 else []
	state = Arena.INTRO
	ends = s.time + 999.0
	bout = 0
	team = []
	alive = []
	wins = []
	kits = []
	worn = []
	fells = []
	favour = []
	saluted = []
	last = []
	for i in seats.size():
		team.append(i % 2 if mode == "teams" else (0 if mode == "waves" else i))
		alive.append(seats[i].state != "out")
		wins.append(0)
		kits.append(ground.KITS[i % mini(2, ground.KITS.size())].id)
		worn.append(kits[i])
		fells.append(0)
		favour.append(0.0)
		saluted.append(0.0)
		last.append([])
	cup = null
	bouts = 0
	if mode == "cup": _draw()
	for i in seats.size():
		alive[i] = alive[i] and _fights(i)
		if alive[i]: _place(i)
		else: _aside(i)
	for id in watchers: watch(s.by_id.get(id, {}))

func begin() -> void:
	state = Arena.INTRO
	ends = s.time + Arena.INTRO_TIME / Games.haste
	_tell()

## Where they begin.
func _start(i: int) -> Vector3:
	if mode == "cup": return ground.start(maxi(0, cup.pair().find(i)), 2)
	if mode == "teams": return ground.toward((0.0 if team[i] == 0 else PI) + (i / 2 - (seats.size() - 1) / 4.0) * 0.22, ground.FROM)
	return ground.start(i, seats.size())

## Puts a fighter in front of their gate with what they chose, fresh again.
func _place(i: int) -> void:
	var p := who(seats[i])
	if p.is_empty() or seats[i].state != "in": return
	var k: Dictionary = ground.kit(worn[i])
	var at := _start(i)
	lend(p, {"b": Station.body(), "pos": spot(at), "yaw": ground.yaw(at), "inv": k.inv, "worn": {Game.SLOT_OF.off: k.off} if k.has("off") else {}})
	var c = s.part("combat")
	c.woke(p)
	c.state(p).safe = 0.0

## Out of this bout: looks on from above, unseen.
func _aside(i: int) -> void:
	var p := who(seats[i])
	if p.is_empty(): return
	lend(p, {"b": Station.body(), "pos": spot(ground.watch(i)), "yaw": ground.yaw(ground.watch(i)), "fly": true, "unseen": true})
func watch(p: Dictionary) -> void:
	if p.is_empty() or stage == null: return
	var at: Vector3 = ground.watch(randi() % 10)
	lend(p, {"b": Station.body(), "pos": spot(at), "yaw": ground.yaw(at), "fly": true, "unseen": true})

func facts(_p: Dictionary) -> Dictionary:
	return {"slot": stage.slot if stage else 0, "s": _card(), "gifts": gifts}
func _card() -> Dictionary:
	return {"mode": mode, "state": state, "ends": ends, "began": began, "bout": bout, "goal": _goal(), "team": team, "alive": alive, "wins": wins, "kits": kits, "worn": worn, "fells": fells, "favour": favour.map(func(f): return int(f)), "left": beasts.size(), "won": won, "note": note, "choose": options.kits == "own", "cup": cup.card() if cup else {}}
func _tell() -> void: tell("state", _card())
func _goal() -> int: return int(LONG.get(int(options.goal), 8)) if mode == "waves" else (int(DUEL.get(int(options.goal), 2)) if mode == "cup" else int(options.goal))

# ------------------------------------------------------------------ the course of a match
func tick(dt: float) -> void:
	sec += dt
	match state:
		Arena.INTRO, Arena.BETWEEN: if s.time >= ends: _fight()
		Arena.FIGHT:
			_gifts()
			_ring(dt)
			for i in favour.size(): favour[i] = maxf(0.0, favour[i] - Arena.BORED * dt)
			if sec >= 0.4:
				sec = 0.0
				_inside()
				var now := favour.map(func(f): return int(f))
				if now != told_favour:
					told_favour = now
					tell("favour", {"f": now})
				_check()
		Arena.END: if s.time >= ends: _finish()

func _fight() -> void:
	bout += 1
	if options.kits == "same":
		var k: String = ground.KITS[rng.randi() % ground.KITS.size()].id
		worn.fill(k)
	else: worn = kits.duplicate()
	won = []
	note = ""
	for i in seats.size():
		var had: bool = alive[i]
		alive[i] = seats[i].state == "in" and _fights(i)
		if alive[i] and (mode != "waves" or not had or bout == 1 or worn[i] != kits[i]): _place(i)
		elif alive[i]: _refresh(i)
		elif had: _aside(i) # won their duel and waits for the next
	state = Arena.FIGHT
	began = s.time
	if mode == "waves": _wave()
	_tell()

## Between two waves nobody is moved: wounds heal by half, the bag is filled again.
func _refresh(i: int) -> void:
	var p := who(seats[i])
	if p.is_empty(): return
	var hp: float = p.hp
	var at: Array = p.pos.duplicate()
	var yaw: float = p.yaw
	_place(i)
	move(p, p.b, at, yaw)
	p.hp = minf(20.0, hp + 10.0)
	p.stat_dirty = true

func _wave() -> void:
	var many := alive.count(true)
	var peers := []
	for i in seats.size(): if alive[i]: peers.append(who(seats[i]).get("peer", 0))
	var n := 0
	var life = s.part("creatures")
	for e in waves[mini(bout - 1, waves.size() - 1)]:
		for k in maxi(1, int(round(float(e[1]) + float(e[2]) * (many - 1)))):
			var at: Vector3 = ground.gate(n % 4) + Vector3((n / 4) * 1.4 - 0.7, 0, (n / 4) * 0.9 - 0.4)
			var id: int = life.spawn(e[0], Station.body(), spot(at), {"target": peers[n % peers.size()], "only": peers, "home": [spot(Vector3(0.5, 1, 0.5)), ground.FLOOR - 1.5], "loot": false, "power": minf(1.0, float(Data.animals[Data.animals.find(Data.animal_by_id[e[0]])].get("power", 1.0))) * (1.0 + 0.04 * bout), "health": ground.TOUGH, "gone": _slain})
			if id: beasts[id] = e[0]
			n += 1

func _slain(id: int, by: Dictionary) -> void:
	if not beasts.has(id): return
	beasts.erase(id)
	if state != Arena.FIGHT: return
	var i := seats.find(seat(by.get("id", "")))
	if i >= 0:
		fells[i] += 1
		_cheer(i, "felled", "")
	tell("slain", {"by": i, "left": beasts.size()})
	_check()

func _sides() -> Dictionary:
	var out := {}
	for i in seats.size(): if alive[i]: out.get_or_add(team[i], []).append(i)
	return out

func _check() -> void:
	if state != Arena.FIGHT or s.time - began < 0.5: return
	var up := _sides()
	if mode == "waves":
		if up.is_empty(): _over([], "You were beaten by %s." % ground.HOST)
		elif beasts.is_empty(): _over(range(seats.size()).filter(func(i): return seats[i].state == "in"), "Wave %d is beaten." % bout)
		return
	if up.size() > 1: return
	if up.is_empty(): return _over([], "Nobody is left standing.")
	var t: int = up.keys()[0]
	_over(range(seats.size()).filter(func(i): return team[i] == t and seats[i].state != "out"), "")

func _over(who_: Array, text: String) -> void:
	won = who_
	note = text
	gifts.clear()
	for i in won: wins[i] += 1
	var up := _sides()
	var done := false
	if mode == "waves": done = up.is_empty() or bout >= _goal()
	else:
		done = wins.any(func(n): return n >= _goal()) or bout >= _goal() * 3
		var real := {}
		for i in seats.size(): if seats[i].state != "out": real[team[i]] = true
		if real.size() < 2: done = true # the others have left
	for i in won: _cheer(i, "last", "")
	if cup: done = _next_duel()
	state = Arena.END if done else Arena.BETWEEN
	ends = s.time + (6.0 if done else Arena.BETWEEN_TIME) / Games.haste
	_tell()

func _finish() -> void:
	var ranks := []
	if mode == "waves":
		var beaten: bool = not _sides().is_empty()
		for i in seats.size():
			var p := who(seats[i])
			var reached := bout if beaten else bout - 1
			if p: hub.best(p, book + "_wave", reached, false)
			ranks.append({"id": seats[i].id, "place": 1 if beaten else 2, "note": "%d waves, %d felled" % [reached, fells[i]]})
	elif mode == "cup":
		for i in seats.size():
			var place: int = cup.places.get(i, seats.size())
			var p := who(seats[i])
			if p and place == 1 and seats[i].state == "in":
				hub.best(p, book + "_cups", int(hub.mine(p).get("best", {}).get(book + "_cups", 0)) + 1, false)
				s.did(p, "cup", "arena")
			ranks.append({"id": seats[i].id, "place": place, "note": "%d felled" % fells[i]})
	else:
		var order := wins.duplicate()
		order.sort()
		order.reverse()
		for i in seats.size():
			var place: int = order.find(wins[i]) + 1
			var p := who(seats[i])
			if p and place == 1: hub.best(p, book + "_wins", int(hub.mine(p).get("best", {}).get(book + "_wins", 0)) + 1, false)
			ranks.append({"id": seats[i].id, "place": place, "note": "%d of %d rounds, %d felled" % [wins[i], bout, fells[i]]})
	if options.get("rated", "no") == "yes" and mode in ["ffa", "cup"]: s.part("arena").rated(self, ranks)
	finish(ranks)

# ------------------------------------------------------------------ tournaments: one duel after the other, see cup.gd
func _fights(i: int) -> bool: return cup == null or i in cup.pair()
func _here(i: int) -> bool: return seats[i].state == "in"

func _draw() -> void:
	var order := range(seats.size())
	var rates := order.map(func(i): return s.part("arena").rate_of(seats[i].id))
	order.sort_custom(func(a, b): return rates[a] > rates[b] or rates[a] == rates[b] and a < b)
	cup = Cup.new(order)
	cup.go_on(_here)

## After a bout. True when the tournament is over.
func _next_duel() -> bool:
	var two := cup.pair()
	bouts += 1
	for i in two: if wins[i] >= _goal(): cup.win(i)
	if bouts >= _goal() * 2 + 2: # they keep falling together: the crowd decides
		two.sort_custom(func(a, b): return wins[a] > wins[b] or wins[a] == wins[b] and favour[a] >= favour[b])
		cup.win(two[0])
	if cup.go_on(_here):
		wins.fill(0)
		bouts = 0
	return cup.over()

func finished() -> void: _clear()
func over() -> void: _clear()
func _clear() -> void:
	var l := beasts.keys()
	beasts = {}
	for id in l: s.part("creatures").remove(Station.body(), id)

# ------------------------------------------------------------------ who hurts whom
func versus(p: Dictionary, q: Dictionary) -> bool:
	if state != Arena.FIGHT or mode == "waves": return false
	var i := seats.find(seat(p.id))
	var j := seats.find(seat(q.id))
	return i >= 0 and j >= 0 and alive[i] and alive[j] and team[i] != team[j]
func soften(p: Dictionary, n: float, _why: String, _by: Dictionary) -> float:
	var i := seats.find(seat(p.id))
	return n if state == Arena.FIGHT and i >= 0 and alive[i] else 0.0
func allows(_p: Dictionary, kind: String, _a: Array) -> bool: return kind.begins_with("combat_") and kind != "combat_pvp" or kind == "hit"

func downed(p: Dictionary, by: Dictionary, _why: String) -> void:
	var i := seats.find(seat(p.id))
	if i < 0 or not alive[i] or state != Arena.FIGHT: return
	alive[i] = false
	var j := seats.find(seat(by.get("player", "")))
	if j >= 0 and j != i:
		fells[j] += 1
		_cheer(j, "felled", "")
	tell("fell", {"i": i, "by": j, "name": by.get("name", ""), "pos": Stage.local(stage.slot, p.pos), "yaw": p.yaw})
	_aside(i)
	_check()
	if state == Arena.FIGHT: _tell()

func gone(q: Dictionary) -> void:
	var i := seats.find(q)
	if i < 0 or i >= alive.size(): return
	alive[i] = false
	_tell()
	_check()
func back(q: Dictionary) -> void: if stage: _aside(seats.find(q)) # they fight again in the next round

func act(q: Dictionary, what: String, a: Array) -> void:
	var i := seats.find(q)
	match what:
		"kit":
			if a.size() and ground.KITS.any(func(k): return k.id == str(a[0])) and options.kits == "own":
				kits[i] = str(a[0])
				if state != Arena.FIGHT and seats[i].state == "in" and (mode != "waves" or bout == 0):
					worn[i] = kits[i]
					if alive[i] and _fights(i): _place(i)
				_tell()
		"salute": # playing to the crowd: it loves that, and for a moment nothing protects you
			if state != Arena.FIGHT or not alive[i] or s.time < saluted[i]: return
			saluted[i] = s.time + Arena.SALUTE_AGAIN
			tell("salute", {"i": i})
			_cheer(i, "salute", "")

# ------------------------------------------------------------------ the crowd
## Told by the fighting: what somebody did (hit, parried, dodged, broken) and with what.
func clashed(p: Dictionary, how: String, o: Dictionary) -> void:
	var i := seats.find(seat(p.id))
	if state != Arena.FIGHT or i < 0 or not alive[i]: return
	var what := how
	if how == "hit": what = "blast" if o.get("way", "") == "blast" else ("shot" if o.get("way", "") == "shot" else ("heavy" if o.get("move", 0) == Arms.HEAVY else "hit"))
	if Arena.LIKES.has(what) and (o.get("full", true) or how != "hit"): _cheer(i, what, "%s %s %d" % [what, o.get("what", ""), o.get("move", 0)])

func _cheer(i: int, what: String, key: String) -> void:
	var again: int = last[i].count(key) if key else 0
	if key:
		last[i].append(key)
		if last[i].size() > 5: last[i].pop_front()
	favour[i] += float(Arena.LIKES[what]) / (1 + again)
	if favour[i] < Arena.GIFT: return
	favour[i] = 0.0
	var at: Vector3 = ground.toward(rng.randf() * TAU, rng.randf_range(2.0, minf(11.0, ground.ring(s.time - began) - 2.0)))
	gifts[next_gift] = [at, _treat(), s.time + 14.0]
	tell("gift", {"n": next_gift, "g": gifts[next_gift], "by": i})
	next_gift += 1

func _gifts() -> void:
	for n in gifts.keys():
		var g: Array = gifts[n]
		if s.time > g[2]:
			gifts.erase(n)
			tell("taken", {"n": n, "i": -1})
			continue
		if s.time < float(g[2]) - 12.8: continue # it is still in the air
		for i in seats.size():
			var p := who(seats[i])
			if not alive[i] or p.is_empty() or Stage.local(stage.slot, p.pos).distance_to(g[0]) > 1.5: continue
			gifts.erase(n)
			_got(p, g[1])
			p.stat_dirty = true
			tell("taken", {"n": n, "i": i, "what": g[1]})
			break

func _treat() -> String: return ground.GIFTS[rng.randi() % ground.GIFTS.size()]
func _got(p: Dictionary, what: String) -> void:
	match what:
		"health": p.hp = minf(20.0, p.hp + 6.0)
		"strength": s.part("combat").rested(p)
		"grenade": s.give(p, "grenade", 1)
		"smoke": s.give(p, "smoke_bomb", 1)

## The fire that closes in. Waves have an end of their own.
func _ring(dt: float) -> void:
	if mode == "waves" or s.time - began < ground.RING_AFTER: return
	burn += dt
	if burn < 0.5: return
	burn -= 0.5
	var r: float = ground.ring(s.time - began)
	for i in seats.size():
		var p := who(seats[i])
		if not alive[i] or p.is_empty(): continue
		var at := Stage.local(stage.slot, p.pos)
		if Vector2(at.x - 0.5, at.z - 0.5).length() > r: s.hurt(p, ground.RING_HIT * 0.5, "burn")

## Nobody gets out, by whatever trick.
func _inside() -> void:
	for i in seats.size():
		var p := who(seats[i])
		if not alive[i] or p.is_empty(): continue
		var at := Stage.local(stage.slot, p.pos)
		if ground.outside(at): move(p, Station.body(), spot(_start(i)), ground.yaw(_start(i)))
