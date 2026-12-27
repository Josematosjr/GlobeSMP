extends Round
## A siege: some storm a fortress and have to hold its banner for a while, the others keep them away until the time is up.
## Everything happens on a copy of the land in space (fort_ground.gd), with lent weapons, so nobody loses anything.
## options.fort: whose fortress, "" is Ember Keep, which belongs to nobody. options.way: "keep", "challenge" (its people
## defend, everybody else attacks) or "drill" (its people against raiders). Both are set by part_fort.gd, nobody can choose
## them in the lobby. Where one side is smaller the server sends guards or raiders. Numbers: scripts/fort.gd.

var ground: FortGround ## read and put up while people gather, see prepare()
var stands := false
var state := Fort.FLY
var ends := 0.0 ## of this state
var began := 0.0 ## the fight
var long := 300.0
var held := 0.0 ## seconds the attackers have had the banner
var near_it := [0, 0] ## how many of each side stand beside it
var team: Array = [] ## seat -> 0 attacks, 1 defends
var up: Array = []
var again: Array = [] ## seat -> when a fallen one comes back
var kits: Array = []
var worn: Array = []
var fells: Array = []
var stayed: Array = [] ## seat -> seconds at the banner
var spots: Array[Vector3i] = [] ## where defenders come from
var beasts := [{}, {}] ## for each side: number -> kind
var due := [[], []] ## when the next ones come
var spare := [0, 0]
var asked := [0, 0] ## how many of them there should be at a time
var foes := [[-1], [-1]] ## for each side: the peers its guards or raiders may go for. Never empty, that would mean everybody.
var hit_at := 0.0 ## when the guns open the wall, 0: never
var aimed := false
var opened := false
var won := -1 ## the side
var note := ""
var sec := 0.0
var told := []
var flags := {} ## what everybody sees of both sides: names, crests

func fort() -> Dictionary: return s.part("fort").forts.get(options.get("fort", ""), {})
func nation() -> Dictionary: return s.nations.all.get(options.get("fort", ""), {})
func way() -> String: return options.get("way", "keep")
func title() -> String: return Fort.KEEP if way() == "keep" else ("Siege of %s" if way() == "challenge" else "Drill at %s") % nation().get("name", "a lost fortress")
func fixed() -> Array: # no bets where everybody is on the same side
	match way():
		"drill": return ["mode", "stake"]
		"challenge": return ["mode"]
	return [] if options.get("mode", "") == "teams" else ["stake"]
func side_of(i: int) -> int:
	match way():
		"drill": return 1
		"challenge": return int(s.nations.nation_of_id(seats[i].id) == options.fort)
	return i % 2 if options.mode == "teams" else 0
func side(i: int) -> String: return ["Attacks", "Defends"][team[i] if phase in [Games.COUNT, Games.PLAY] and i < team.size() else side_of(i)] if i >= 0 else ""

# ------------------------------------------------------------------ while they gather
## The land is read, looked over and put up in small bites (part_fort.gd asks for them), so nobody notices.
func prepare(budget: int) -> void:
	if stands or phase == Games.RESULTS: return
	if ground == null:
		ground = FortGround.new()
		if way() == "keep": ground.source = Fort.keep
		elif not s.part("fort").show_to(ground, options.fort):
			ground = null
			return
	if ground.phase < 3:
		ground.work(budget)
		return
	if stage == null: site()
	stands = ground.raise(stage, budget)

func wait() -> String:
	if way() != "keep" and fort().is_empty(): return "This fortress is no more: its banner is gone."
	if way() == "challenge":
		var no: String = s.part("fort").rests(options.fort)
		if no != "": return no
		if not range(seats.size()).any(func(i): return side_of(i) == 0): return "Nobody is here to attack it."
		no = s.part("fort").waits(self)
		if no != "": return no
	return "" if stands else "Your ship is on its way. It starts as soon as it is here."

func ready_up() -> void:
	Fort.ship(stage, ground)
	for e in Fort.barrier(ground, true): stage.put(e[0], e[1], e[2], e[3])
	stage.show(s)
	long = Fort.TIMES.get(int(options.length), 300.0) / Games.haste
	spots = ground.around(6, 17)
	flags = _flags()
	state = Fort.FLY
	ends = s.time + 999.0
	for i in seats.size(): _add(side_of(i))
	for i in seats.size(): if seats[i].state != "out": _place(i)
	for id in watchers: watch(s.by_id.get(id, {}))

func _add(t: int) -> void:
	team.append(t)
	up.append(false)
	again.append(0.0)
	kits.append(Fort.kits()[team.size() % 2].id)
	worn.append(kits[-1])
	fells.append(0)
	stayed.append(0.0)

func begin() -> void:
	ends = s.time + (Fort.INTRO + Fort.COUNT) / Games.haste
	_tell()

## Names and crests of both sides.
func _flags() -> Dictionary:
	var d := {"names": ["The raiders", Fort.KEEP], "crests": [Fort.RAID_CREST, Fort.KEEP_CREST]}
	if way() != "keep":
		d.names[1] = nation().get("name", "")
		d.crests[1] = nation().get("emblem", Fort.KEEP_CREST)
	if way() != "drill":
		var l := range(seats.size()).filter(func(i): return side_of(i) == 0)
		var from: Dictionary = s.nations.all.get(s.nations.nation_of_id(seats[l[0]].id), {}) if l else {}
		d.names[0] = from.get("name", "Free fighters")
		d.crests[0] = from.get("emblem", Fort.FREE_CREST)
	return d

# ------------------------------------------------------------------ people
func _start(i: int) -> Vector3:
	if team[i] == 0: return Fort.begins(ground.landing, ground.out, i)
	return _post(9999) if spots else Vector3(0.5, 1, 0.5)
## Somewhere the defenders may come from, away from attackers.
func _post(most: int) -> Vector3:
	var best := Vector3(0.5, 1, 0.5)
	var far := -1.0
	for k in 5:
		var c := Vector3(spots[rng.randi() % mini(most, spots.size())]) + Vector3(0.5, 0, 0.5)
		var d := 40.0
		for j in seats.size(): if team[j] == 0 and up[j]:
			var p := who(seats[j])
			if p: d = minf(d, Stage.local(stage.slot, p.pos).distance_to(c))
		if d > far:
			far = d
			best = c
	return best
func _yaw(i: int, at: Vector3) -> float:
	var to := Vector3(ground.landing) if team[i] == 1 else Vector3.ZERO
	return atan2(at.x - to.x - 0.5, at.z - to.z - 0.5)

func _place(i: int) -> void:
	var p := who(seats[i])
	up[i] = false
	if p.is_empty() or seats[i].state != "in": return
	worn[i] = kits[i]
	var k: Dictionary = Fort.kit(worn[i])
	var at := _start(i)
	lend(p, {"b": Station.body(), "pos": spot(at), "yaw": _yaw(i, at), "inv": k.inv, "worn": {Game.SLOT_OF.off: k.off} if k.has("off") else {}})
	var c = s.part("combat")
	c.woke(p)
	c.state(p).safe = s.time + Fort.SAFE if state == Fort.FIGHT else 0.0
	up[i] = true
	again[i] = 0.0
	_sort()

func _aside(i: int) -> void: _look_on(who(seats[i]), i)
func watch(p: Dictionary) -> void: _look_on(p, randi() % 12)
func _look_on(p: Dictionary, i: int) -> void:
	if p.is_empty() or stage == null: return
	var a := atan2(ground.landing.x, ground.landing.z) + 0.5 + i * 0.55
	var at := Vector3(sin(a) * 21.0 + 0.5, 0, cos(a) * 21.0 + 0.5)
	at.y = maxf(13.0, ground.top(floori(at.x), floori(at.z)) + 6.0)
	lend(p, {"b": Station.body(), "pos": spot(at), "yaw": atan2(at.x, at.z), "fly": true, "unseen": true})

## Whom the guards and raiders may go for: players who are on their feet.
func _sort() -> void:
	for t in 2:
		foes[t].resize(1)
		for i in seats.size(): if up[i] and team[i] != t and s.by_id.has(seats[i].id): foes[t].append(s.by_id[seats[i].id].peer)

func gone(q: Dictionary) -> void:
	var i := seats.find(q)
	if i < 0 or i >= up.size(): return
	up[i] = false
	again[i] = 0.0
	_sort()
	_even()
	_tell()
	_check()
func takes(p: Dictionary) -> bool: return state == Fort.FIGHT and (way() != "drill" or s.nations.nation_of_id(p.id) == options.fort)
func back(q: Dictionary) -> void: # after a lost connection, or somebody who comes to help
	if stage == null: return
	var i := seats.find(q)
	if i >= team.size():
		_add(side_of(i))
		tell("came", {"name": q.name, "side": team[i]})
	if state == Fort.FIGHT:
		_even()
		_place(i)
	else: _aside(i)
	_tell()

# ------------------------------------------------------------------ those the server sends
func _hands(t: int) -> int: return range(seats.size()).filter(func(i): return team[i] == t and seats[i].state == "in").size()
func _even() -> void:
	if state == Fort.OVER: return
	var n := [_hands(0), _hands(1)]
	for t in 2:
		var less: int = n[1 - t] - n[t]
		var want := mini(Fort.MOST, roundi(less * Fort.HANDS) + int(n[t] == 0)) if less > 0 else 0
		if want > asked[t]: spare[t] += roundi((want - asked[t]) * Fort.MORE * maxf(0.0, _rest()) * Games.haste / 60.0) + (want - asked[t] if state == Fort.FIGHT else 0)
		asked[t] = want
func _rest() -> float: return long if state == Fort.FLY else began + long - s.time

func _fill() -> void:
	for t in 2:
		for at in due[t].duplicate(): if s.time >= at:
			due[t].erase(at)
			_send(t)
		while spare[t] > 0 and beasts[t].size() + due[t].size() < asked[t]:
			spare[t] -= 1
			due[t].append(s.time + (Fort.NPC_AGAIN + due[t].size() * 1.5) / Games.haste)

func _send(t: int) -> void:
	var list: Array = Fort.RAIDERS if t == 0 else Fort.GUARDS
	var kind: String = list[rng.randi() % list.size()]
	var at := Fort.begins(ground.landing, ground.out, rng.randi() % 8) if t == 0 else _post(9999)
	var o := {"only": foes[t], "loot": false, "power": Fort.POWER, "gone": _slain.bind(t)}
	if t == 0:
		var close := 1 + rng.randi() % 3
		o.home = [spot(Vector3(0.5, 1, 0.5)), 60.0]
		o.guide = func(p: Array) -> Array:
			var q := ground.ahead(Stage.local(stage.slot, p), close) if stage else []
			return spot(Vector3(q[0], q[1], q[2])) if q else []
		o.heed = rng.randf_range(5.0, 12.0) # some look for a fight, others only see the banner
	else: o.home = [spot(at), 9.0]
	var id: int = s.part("creatures").spawn(kind, Station.body(), spot(at), o)
	if id: beasts[t][id] = kind

func _slain(id: int, by: Dictionary, t: int) -> void:
	if not beasts[t].has(id): return
	beasts[t].erase(id)
	if state != Fort.FIGHT: return
	var i := seats.find(seat(by.get("id", "")))
	if i >= 0: fells[i] += 1
	_check()

# ------------------------------------------------------------------ the course of it
func tick(dt: float) -> void:
	match state:
		Fort.FLY: if s.time >= ends: _fight()
		Fort.FIGHT: _on(dt)
		Fort.OVER: if s.time >= ends: _finish()

func _fight() -> void:
	_even()
	state = Fort.FIGHT
	began = s.time
	hit_at = began + Fort.GUNS * long / 300.0 if not ground.gap.is_empty() else 0.0
	stage.change(s, Fort.barrier(ground, false))
	for t in 2: for k in asked[t]: _send(t)
	_sort()
	_tell()

func _on(dt: float) -> void:
	if ground.phase < 3: ground.work(1500)
	for i in seats.size(): if again[i] > 0.0 and s.time >= again[i]:
		_place(i)
		_tell()
	_fill()
	_guns()
	near_it = [0, 0]
	var life: Dictionary = s.beasts.get(Station.body(), {})
	for i in seats.size():
		var p := who(seats[i])
		if not up[i] or p.is_empty() or not Fort.near_banner(Stage.local(stage.slot, p.pos)): continue
		near_it[team[i]] += 1
		stayed[i] += dt
	for t in 2: for id in beasts[t]: if life.has(id) and Fort.near_banner(Stage.local(stage.slot, [life[id].x, life[id].y, life[id].z])): near_it[t] += 1
	held = Fort.struggle(held, near_it[0], near_it[1], dt * Games.haste)
	sec += dt
	if sec >= 0.4:
		_outside(sec)
		sec = 0.0
		var now := [snappedf(held, 0.1), near_it.duplicate(), [_left(0), _left(1)]]
		if now != told:
			told = now
			tell("at", {"h": held, "in": near_it, "left": now[2]})
	_check()
func _left(t: int) -> int: return beasts[t].size() + due[t].size() + spare[t]

func _guns() -> void:
	if hit_at <= 0.0 or opened: return
	if not aimed and s.time >= hit_at - Fort.AIMING / Games.haste:
		aimed = true
		tell("aim", {"at": ground.gap_at, "when": hit_at})
	if s.time < hit_at: return
	opened = true
	stage.change(s, ground.open())
	s.part("combat").boom_at(Station.body(), spot(Vector3(ground.gap_at) + Vector3.ONE * 0.5), 3.5, 0.0, "fire")
	tell("open", {"at": ground.gap_at})

## Whoever falls off the island is out for a moment, and nobody waits for the attackers on their own deck.
func _outside(dt: float) -> void:
	for i in seats.size():
		var p := who(seats[i])
		if not up[i] or p.is_empty(): continue
		var at := Stage.local(stage.slot, p.pos)
		var flat := Vector2(at.x - 0.5, at.z - 0.5).length()
		if at.y < -Fort.DOWN - 4.0 or flat > Fort.R + 1.5 and at.y < ground.landing.y - 5.0: downed(p, {}, "fall")
		elif flat > Fort.R + 26.0 or at.y > Fort.UP + 30.0:
			var to := _start(i)
			move(p, Station.body(), spot(to), _yaw(i, to))
		elif team[i] == 1 and Fort.on_deck(ground.landing, ground.out, at): s.hurt(p, Fort.DECK_HURTS * dt, "burn")

func _check() -> void:
	if state != Fort.FIGHT: return
	if held >= Fort.HOLD: return _over(0, "The banner is taken.")
	if way() != "drill" and options.get("mode", "") != "teams" and _hands(0) == 0: return _over(1, "The attackers are gone.")
	if way() == "drill" and _left(0) == 0: return _over(1, "All of them are beaten.")
	var late: float = s.time - began - long
	if late > 0.0 and (near_it[0] == 0 or late > Fort.OVERTIME / Games.haste): _over(1, "The banner still stands.")

func _over(t: int, text: String) -> void:
	won = t
	note = text
	state = Fort.OVER
	ends = s.time + Fort.END / Games.haste
	_tell()

func _finish() -> void:
	var ranks := []
	for i in seats.size():
		ranks.append({"id": seats[i].id, "place": 1 if team[i] == won else 2, "note": "%d felled, %d seconds at the banner" % [fells[i], int(stayed[i])]})
		var p := who(seats[i])
		if p.is_empty() or seats[i].state != "in" or team[i] != won: continue
		var what: String = ["fort_taken", "fort_held"][won]
		hub.best(p, what, int(hub.mine(p).get("best", {}).get(what, 0)) + 1, false)
		s.did(p, "fort", ["taken", "held"][won])
	s.part("fort").ended(self)
	finish(ranks)

func finished() -> void: _clear()
func over() -> void:
	_clear()
	ground = null
	stands = false
	held = 0.0
	aimed = false
	opened = false
	won = -1
	for l in [team, up, again, kits, worn, fells, stayed, due[0], due[1], told]: l.clear()
	spare = [0, 0]
	asked = [0, 0]
func _clear() -> void:
	for t in 2:
		var l: Array = beasts[t].keys()
		beasts[t] = {}
		for id in l: s.part("creatures").remove(Station.body(), id)

# ------------------------------------------------------------------ who hurts whom
func versus(p: Dictionary, q: Dictionary) -> bool:
	if state != Fort.FIGHT: return false
	var i := seats.find(seat(p.id))
	var j := seats.find(seat(q.id))
	return i >= 0 and j >= 0 and up[i] and up[j] and team[i] != team[j]
func soften(p: Dictionary, n: float, _why: String, _by: Dictionary) -> float:
	var i := seats.find(seat(p.id))
	return n if state == Fort.FIGHT and i >= 0 and up[i] else 0.0
func allows(_p: Dictionary, kind: String, _a: Array) -> bool: return kind.begins_with("combat_") and kind != "combat_pvp" or kind == "hit"

func downed(p: Dictionary, by: Dictionary, why: String) -> void:
	var i := seats.find(seat(p.id))
	if i < 0 or not up[i] or state != Fort.FIGHT: return
	up[i] = false
	again[i] = s.time + Fort.AGAIN[team[i]] / Games.haste
	var j := seats.find(seat(by.get("player", "")))
	if j >= 0 and j != i: fells[j] += 1
	tell("fell", {"i": i, "by": j, "name": by.get("name", "") if why != "fall" else "", "pos": Stage.local(stage.slot, p.pos), "yaw": p.yaw})
	_sort()
	_aside(i)
	_tell()

func act(q: Dictionary, what: String, a: Array) -> void:
	var i := seats.find(q)
	if what != "kit" or a.is_empty() or not Fort.kits().any(func(k): return k.id == str(a[0])): return
	kits[i] = str(a[0])
	if state == Fort.FLY and up[i]: _place(i)
	_tell()

# ------------------------------------------------------------------ what everybody knows
func facts(_p: Dictionary) -> Dictionary:
	return {"slot": stage.slot if stage else 0, "s": _card(), "land": {"landing": ground.landing, "out": ground.out, "top": ground.top(0, 0), "flags": flags, "keep": way() == "keep", "way": way(), "made": ground.made.size()} if ground else {}}
func _card() -> Dictionary:
	return {"state": state, "ends": ends, "began": began, "long": long, "h": held, "in": near_it, "left": [_left(0), _left(1)], "team": team, "up": up, "again": again, "kits": kits, "worn": worn, "fells": fells, "hit_at": hit_at if aimed else 0.0, "opened": opened, "gap": ground.gap_at if ground else Vector3i.ZERO, "won": won, "note": note}
func _tell() -> void: tell("state", _card())
