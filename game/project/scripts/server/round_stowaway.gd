extends Round
## Stowaway: a crew at work on a freighter, and one who doesn't belong there. scripts/stowaway.gd has the numbers,
## scripts/freighter.gd the ship. Nobody is told who the Stowaway is, not even in messages a changed game could read:
## roles go only to the Stowaways themselves and, at the end, to all. Where bots walk is sent as a plan, once for each way.

var mode := 0
var ends := 0.0
var bad: Array = [] ## seat -> is a Stowaway
var iced: Array = [] ## seat -> plays on as a ghost
var known := {} ## seats of which everybody knows that they are not on board any more
var jobs: Array = [] ## seat -> [[number of the job, done]]
var ice_at: Array = []
var bells: Array = []
var cut_at := 0.0
var bell_at := 0.0
var bodies: Array = [] ## [{i, pos, told: {player id: true}}]
var broken := {} ## {what, ends, fixed: {panel: true}}
var votes := {}
var last_votes := {}
var busy := {} ## seat -> [what, number, since when]
var bots := {} ## seat -> what a bot thinks and where it goes
var won := ""
var why := ""
var sec := 0.0

func ready_up() -> void:
	raise(Freighter.build)
	for i in seats.size(): if not seats[i].bot: _seat(i, true)

func _seat(i: int, first := false) -> void:
	var at := Freighter.seat(i, seats.size())
	var d := Freighter.BELL + Vector3(0.5, 0, 0.5) - at
	var p := who(seats[i])
	if p.is_empty(): return
	if first: lend(p, {"b": Station.body(), "pos": spot(at), "yaw": atan2(-d.x, -d.z)})
	else: move(p, Station.body(), spot(at), atan2(-d.x, -d.z))

func begin() -> void:
	var n := seats.size()
	mode = Stowaway.INTRO
	ends = s.time + Stowaway.INTRO_TIME / Games.haste
	won = ""
	why = ""
	bodies = []
	broken = {}
	known = {}
	busy = {}
	bots = {}
	votes = {}
	bad = []
	iced = []
	jobs = []
	ice_at = []
	bells = []
	for i in n:
		bad.append(false)
		iced.append(seats[i].state == "out")
		if seats[i].state == "out": known[i] = true
		ice_at.append(INF)
		bells.append(1)
		var l := range(Freighter.JOBS.size())
		for k in range(l.size() - 1, 0, -1): # shuffled with this game's own dice
			var j := rng.randi_range(0, k)
			var was: int = l[k]
			l[k] = l[j]
			l[j] = was
		jobs.append(l.slice(0, int(options.jobs)).map(func(k): return [k, false]))
		if seats[i].bot: bots[i] = {"path": PackedVector3Array([Freighter.seat(i, n)]), "t0": 0.0, "wait": 0.0, "goal": [], "seen": {}, "sus": [], "say": [], "vote_at": 0.0}
	for i in bots: for j in n: bots[i].sus.append(rng.randf() * 0.16)
	var can := range(n).filter(func(i): return not iced[i])
	for k in 2 if can.size() >= 8 else 1: bad[can.pop_at(rng.randi_range(0, can.size() - 1))] = true
	var wish := preload("res://scripts/main.gd").arg("--bad") # only for tests: who is the Stowaway
	for i in n: if seats[i].name == wish or wish == "crew" and seats[i].bot:
		bad.fill(false)
		bad[i] = true

# ------------------------------------------------------------------ who and where
func _alive() -> Array: return range(seats.size()).filter(func(i): return not iced[i])
func _place(i: int) -> Vector3:
	if bots.has(i): return Freighter.along(bots[i].path, s.time - bots[i].t0, Stowaway.SPEED)[0]
	var p := who(seats[i])
	return Stage.local(stage.slot, p.pos) if not p.is_empty() else Vector3(0, -50, 0)
func _sight() -> float: return Stowaway.DARK if broken.get("what", "") == "lights" else Stowaway.SIGHT
func _sees(a: Vector3, b: Vector3) -> bool: return a.distance_to(b) < _sight() and Freighter.sees(a, b)
func _progress() -> float:
	var all := 0
	var done := 0
	for i in seats.size(): if not bad[i] and (seats[i].state != "out"): for j in jobs[i]:
		all += 1
		if j[1]: done += 1
	return float(done) / maxi(1, all)

func facts(p: Dictionary) -> Dictionary:
	if bad.is_empty(): return {"me": -1, "mode": -1, "slot": stage.slot if stage else 0}
	var i := seats.find(seat(p.id))
	var ghost: bool = i < 0 or iced[i]
	var out := {"me": i, "slot": stage.slot, "mode": mode, "ends": ends, "known": known.keys(), "broken": broken, "done": _progress(), "bell_at": bell_at,
		"ghost": ghost, "bad": i >= 0 and bad[i], "mates": range(seats.size()).filter(func(j): return bad[j]) if i >= 0 and bad[i] else [], "jobs": jobs[i] if i >= 0 else [], "bells": bells[i] if i >= 0 else 0,
		"ice_at": ice_at[i] if i >= 0 and bad[i] else 0.0, "cut_at": cut_at, "votes": votes.keys(), "bodies": [], "ways": {}}
	for b in bodies: if ghost or b.told.has(p.id): out.bodies.append([b.i, b.pos])
	for j in bots: if not iced[j]: out.ways[j] = [bots[j].path, bots[j].t0, bots[j].get("face", 0.0)]
	return out

# ------------------------------------------------------------------ the course of the game
func tick(dt: float) -> void:
	if won != "":
		finish(range(seats.size()).map(func(i): return {"id": seats[i].id, "place": 1 if bad[i] == (won == "bad") else 2, "note": ("Stowaway" if bad[i] else "Hand") + (", iced" if iced[i] and not bad[i] else "")}))
		return
	sec += dt
	match mode:
		Stowaway.INTRO, Stowaway.VERDICT: if s.time >= ends:
			if not _check(): _work()
		Stowaway.WORK:
			_tell_bodies()
			if broken.get("what", "") == "leak" and s.time >= broken.ends: return _win("bad", "The leak was not stopped.")
			for i in bots: if won == "" and mode == Stowaway.WORK: _bot(i, bots[i])
			if sec >= 1.0:
				sec = 0.0
				_look_round()
		Stowaway.MUSTER:
			for i in bots: if not iced[i]: _bot_muster(i, bots[i])
			if s.time >= ends: _count()

func _work() -> void:
	mode = Stowaway.WORK
	ends = 0.0
	busy = {}
	cut_at = s.time + 18.0
	bell_at = s.time + 15.0
	for i in seats.size():
		ice_at[i] = s.time + 20.0 if bad[i] else INF
		if bots.has(i): bots[i].wait = s.time + rng.randf_range(0.3, 3.0)
	for p in here(): show(p)

func _check() -> bool:
	if won != "": return true
	var there := _alive()
	var b := there.filter(func(i): return bad[i]).size()
	if b == 0: _win("good", "The Stowaway is off the ship.")
	elif there.size() - b <= b: _win("bad", "Nobody is left to stop the Stowaway.")
	elif _progress() >= 1.0: _win("good", "All jobs are done. The freighter reaches its port.")
	return won != ""

func _win(side: String, text: String) -> void:
	if won != "": return
	won = side
	why = text
	tell("over", {"won": side, "why": text, "bad": range(seats.size()).filter(func(i): return bad[i])})

func _ice(i: int, j: int) -> void:
	iced[j] = true
	ice_at[i] = s.time + Stowaway.COOL
	busy.erase(j)
	var at := _place(j)
	bodies.append({"i": j, "pos": at, "told": {}})
	if bots.has(j):
		bots[j].wait = s.time + 14.0
		tell("way", {"i": j, "path": PackedVector3Array(), "t0": s.time, "face": 0.0})
	else: _ghost(j)
	_tell_bodies()
	for k in bots: if k != j and not iced[k] and not bad[k] and (_sees(_place(k), _place(i)) and _sees(_place(k), at)): # caught in the act
		bots[k].sus[i] = 2.0
		bots[k].found = s.time + 0.5
	_check()

func _ghost(i: int) -> void:
	var p := who(seats[i])
	if p.is_empty(): return
	lend(p, {"fly": true, "unseen": true})
	show(p)

func _tell_bodies() -> void:
	for b in bodies: for p in here():
		if b.told.has(p.id) or Stage.local(stage.slot, p.pos).distance_to(b.pos) > 26.0: continue
		b.told[p.id] = true
		say(p, "body", {"i": b.i, "pos": b.pos})

# ------------------------------------------------------------------ what players do
func act(q: Dictionary, what: String, a: Array) -> void:
	var i := seats.find(q)
	if i < 0 or q.state != "in" or bad.is_empty() or won != "": return
	var n: int = a[0] if a.size() and a[0] is int else -9
	var me := _place(i)
	if mode == Stowaway.MUSTER:
		if iced[i]: return
		if what == "vote" and not votes.has(i) and (n == -1 or (n >= 0 and n < seats.size() and not iced[n])): _vote(i, n)
		elif what == "say" and a.size() > 1 and a[0] is String and Stowaway.SAYS.has(a[0]) and a[1] is int: _say(i, a[0], a[1], me)
		return
	if mode != Stowaway.WORK: return
	match what:
		"job": # starts one
			for j in jobs[i]: if j[0] == n and not j[1] and me.distance_to(Freighter.job_at(n)) < Stowaway.REACH: busy[i] = ["job", n, s.time]
		"done":
			if busy.get(i, [""])[0] != "job" or busy[i][1] != n or s.time - busy[i][2] < 1.5 or me.distance_to(Freighter.job_at(n)) > Stowaway.REACH + 1.0: return
			busy.erase(i)
			if not bad[i]: _done(i, n)
		"fix":
			if not iced[i] and broken and n >= 0 and n < Freighter.PANELS.size() and me.distance_to(Freighter.panel_at(n)) < Stowaway.REACH: busy[i] = ["fix", n, s.time]
		"fixed":
			if iced[i] or busy.get(i, [""])[0] != "fix" or busy[i][1] != n or s.time - busy[i][2] < 1.0: return
			busy.erase(i)
			_fix(n)
		"ice":
			if bad[i] and not iced[i] and s.time >= ice_at[i] and n >= 0 and n < seats.size() and not iced[n] and not bad[n] and seats[n].state == "in" and me.distance_to(_place(n)) < Stowaway.REACH + 0.6: _ice(i, n)
		"report": if not iced[i] and bodies.any(func(b): return me.distance_to(b.pos) < 5.5): _muster(i, bodies.filter(func(b): return me.distance_to(b.pos) < 5.5)[0].i)
		"bell":
			if not iced[i] and bells[i] > 0 and s.time >= bell_at and broken.get("what", "") != "leak" and me.distance_to(Freighter.BELL) < 5.5:
				bells[i] -= 1
				_muster(i, -1)
		"cut": if bad[i] and not iced[i] and a[0] is String: _cut(a[0])
		"duct":
			if bad[i] and not iced[i] and n >= 0 and n < Freighter.DUCTS.size(): for k in Freighter.DUCTS[n][2]:
				if me.distance_to(Freighter.duct_at(k)) < Stowaway.REACH:
					move(who(q), Station.body(), spot(Freighter.duct_at(n)), who(q).yaw)
					return

func _done(i: int, n: int) -> void:
	for j in jobs[i]: if j[0] == n: j[1] = true
	tell("done", {"done": _progress()})
	say(who(seats[i]), "mine", {"jobs": jobs[i]})
	_check()

func _cut(what: String) -> void:
	if s.time < cut_at or broken or what not in ["lights", "leak"]: return
	cut_at = s.time + Stowaway.CUT
	broken = {"what": what, "ends": s.time + Stowaway.LEAK if what == "leak" else 0.0, "fixed": {}}
	if what == "lights": _lamps(false)
	tell("broken", {"broken": broken, "cut_at": cut_at})

func _fix(n: int) -> void:
	if not broken or Freighter.PANELS[n][0] != broken.what: return
	broken.fixed[n] = true
	if range(Freighter.PANELS.size()).all(func(k): return Freighter.PANELS[k][0] != broken.what or broken.fixed.has(k)): _whole()
	tell("broken", {"broken": broken, "cut_at": cut_at})

func _whole() -> void:
	if broken.get("what", "") == "lights": _lamps(true)
	broken = {}

func _lamps(on: bool) -> void:
	if stage: stage.change(s, Freighter.lamps().map(func(l): return [l[0], Freighter.TALL + 1, l[1], Data.bid(l[2] if on else "station_hull_dark")]))

# ------------------------------------------------------------------ the muster
func _muster(by: int, body: int) -> void:
	mode = Stowaway.MUSTER
	ends = s.time + float(options.talk) / (3.0 if Games.haste > 1.0 else 1.0)
	votes = {}
	busy = {}
	_whole()
	for i in seats.size(): if iced[i]: known[i] = true
	for i in bots: if not iced[i]:
		var b: Dictionary = bots[i]
		b.was = Freighter.room_name(_place(i))
		b.found = 0.0
		if body >= 0 and not bad[i]: for j in b.seen: # who was near when it happened?
			if s.time - b.seen[j][1] < 18.0 and bodies.any(func(x): return x.i == body and b.seen[j][0] == Freighter.room(x.pos)): b.sus[j] += 0.38
		if body >= 0 and by != i and not bad[i]: b.sus[by] += rng.randf_range(-0.1, 0.12)
	for i in seats.size(): if not iced[i]:
		if bots.has(i): bots[i].path = PackedVector3Array([Freighter.seat(i, seats.size())])
		else: _seat(i)
	bodies = []
	var len_: float = ends - s.time
	for i in bots:
		var b: Dictionary = bots[i]
		b.goal = []
		b.vote_at = s.time + len_ * rng.randf_range(0.4, 0.85)
		b.say = [[s.time + len_ * rng.randf_range(0.04, 0.25), "where"], [s.time + len_ * rng.randf_range(0.25, 0.5), "sus"]]
	tell("muster", {"by": by, "body": body, "ends": ends, "known": known.keys()})
	for p in here(): show(p)

func _say(i: int, kind: String, n: int, _me := Vector3.ZERO) -> void:
	if kind in ["suspect", "clear"] and (n < 0 or n >= seats.size() or n == i): return
	if kind == "where" and (n < -1 or n >= Freighter.ROOMS.size()): return
	tell("say", {"i": i, "what": kind, "n": n})
	for k in bots: if k != i and not iced[k] and not bad[k]:
		var trust: float = clampf(1.0 - bots[k].sus[i] * 1.5, 0.0, 1.0)
		if kind == "suspect" and n != k: bots[k].sus[n] += 0.16 * trust
		if kind == "suspect" and n == k: bots[k].sus[i] += 0.08
		if kind == "clear" and bots[k].sus[n] < 1.0: bots[k].sus[n] -= 0.08 * trust

func _vote(i: int, n: int) -> void:
	votes[i] = n
	tell("vote", {"i": i})
	if range(seats.size()).all(func(k): return iced[k] or votes.has(k) or seats[k].state != "in"): ends = minf(ends, s.time + 1.0)

func _count() -> void:
	var n := {}
	for i in votes: n[votes[i]] = n.get(votes[i], 0) + 1
	var most := 0
	var gone_ := -1
	for j in n:
		if n[j] == most: gone_ = -1
		elif n[j] > most:
			most = n[j]
			gone_ = j
	mode = Stowaway.VERDICT
	ends = s.time + Stowaway.VERDICT_TIME / Games.haste
	last_votes = votes
	if gone_ >= 0:
		iced[gone_] = true
		known[gone_] = true
	var left := range(seats.size()).filter(func(i): return bad[i] and not iced[i]).size()
	tell("verdict", {"votes": votes, "out": gone_, "was": gone_ >= 0 and bad[gone_], "left": left, "ends": ends, "known": known.keys()})
	if gone_ >= 0 and not bots.has(gone_): _ghost(gone_)
	for i in bots: if bad[i] == false and gone_ >= 0: # those who were wrong are less sure of the ones who led them there
		if not bad[gone_]: for k in votes: if votes[k] == gone_ and k != i: bots[i].sus[k] += 0.08

# ------------------------------------------------------------------ those who are run by the server
func _go(i: int, to: Vector3, face := 0.0) -> void:
	var b: Dictionary = bots[i]
	b.path = Freighter.way(_place(i), to)
	b.t0 = s.time
	b.face = face
	b.there = s.time + Freighter.length(b.path) / Stowaway.SPEED
	tell("way", {"i": i, "path": b.path, "t0": b.t0, "face": face})

func _look_round() -> void:
	var there := _alive()
	var at := {}
	for i in there: at[i] = _place(i)
	for i in bots: if not iced[i]: for j in there: if i != j and _sees(at[i], at[j]): bots[i].seen[j] = [Freighter.room(at[j]), s.time]

func _bot(i: int, b: Dictionary) -> void:
	if iced[i]: # goes on with the jobs, slowly
		if s.time >= b.wait and not bad[i]:
			b.wait = s.time + 14.0
			for j in jobs[i]: if not j[1]: return _done(i, j[0])
		return
	var me := _place(i)
	if not bad[i]:
		if b.get("found", 0.0) > 0.0 and s.time >= b.found: # goes to tell the others
			b.found = 0.0
			if bodies: return _muster(i, bodies[-1].i)
		if b.get("found", 0.0) == 0.0: for x in bodies: if me.distance_to(x.pos) < _sight() * 0.7 and Freighter.sees(me, x.pos):
			b.found = s.time + rng.randf_range(0.6, 1.4)
			return
		if broken and b.get("on", {}) != broken: # somebody has to repair it, the closest go
			b.on = broken
			for k in Freighter.PANELS.size(): if Freighter.PANELS[k][0] == broken.what:
				var d := Freighter.panel_at(k).distance_to(me)
				if range(seats.size()).filter(func(j): return bots.has(j) and not iced[j] and not bad[j] and Freighter.panel_at(k).distance_to(_place(j)) < d).size() < (1 if broken.what == "lights" else 2):
					b.goal = ["fix", k]
					_go(i, Freighter.panel_at(k), _face(Freighter.PANELS[k][4]))
					b.wait = b.there + rng.randf_range(2.5, 5.0)
					return
	elif _hunt(i, b, me): return
	if s.time < b.wait: return
	match b.goal[0] if b.goal else "":
		"job": if not bad[i]: _done(i, b.goal[1])
		"fix": _fix(b.goal[1])
	b.goal = []
	if won != "": return
	var todo: Array = jobs[i].filter(func(j): return not j[1])
	var k: int = todo[rng.randi() % todo.size()][0] if todo and (not bad[i] or rng.randf() < 0.7) else rng.randi() % Freighter.JOBS.size()
	b.goal = ["job", k] if todo and not bad[i] else ["", k]
	_go(i, Freighter.job_at(k), _face(Freighter.JOBS[k][5]))
	b.wait = b.there + rng.randf_range(7.0, 14.0)

func _face(side: int) -> float: return [PI, PI / 2, 0.0, -PI / 2][side] # looks at the console

## The Stowaway looks for somebody who is alone.
func _hunt(i: int, b: Dictionary, me: Vector3) -> bool:
	if s.time >= cut_at and rng.randf() < 0.01: _cut("leak" if rng.randf() < 0.4 else "lights")
	if s.time < ice_at[i] or won != "": return false
	var there := _alive().filter(func(j): return j != i and seats[j].state == "in" and _sees(me, _place(j)))
	if there.size() != 1 or bad[there[0]]:
		b.after = -1
		return false
	var j: int = there[0]
	var to := _place(j)
	if me.distance_to(to) < 2.4:
		_ice(i, j)
		b.after = -1
		if won != "": return true
		var ducts := range(Freighter.DUCTS.size()).filter(func(k): return me.distance_to(Freighter.duct_at(k)) < 7.0)
		if ducts: # away through the ducts
			var next: Array = Freighter.DUCTS[ducts[0]][2]
			b.path = PackedVector3Array([Freighter.duct_at(next[rng.randi() % next.size()])])
		b.goal = []
		var k := rng.randi() % Freighter.JOBS.size()
		_go(i, Freighter.job_at(k), _face(Freighter.JOBS[k][5]))
		b.wait = b.there + 6.0
		return true
	if s.time >= b.get("step", 0.0):
		b.step = s.time + 0.8
		b.goal = []
		_go(i, to)
		b.wait = s.time + 1.0
	return true

func _bot_muster(i: int, b: Dictionary) -> void:
	for e in b.say: if s.time >= e[0]:
		b.say.erase(e)
		if e[1] == "where": _say(i, "where", Freighter.named(b.was) if not bad[i] or rng.randf() < 0.6 else rng.randi() % Freighter.ROOMS.size())
		else:
			var j := _worst(i, b)
			var near: Array = b.seen.keys().filter(func(k): return s.time - b.seen[k][1] < 25.0 and not iced[k])
			if j >= 0 and (b.sus[j] > 0.3 or bad[i]): _say(i, "suspect", j)
			elif near: _say(i, "clear", near[rng.randi() % near.size()])
			else: _say(i, "no", 0)
		return
	if s.time >= b.vote_at and not votes.has(i):
		var j := _worst(i, b)
		_vote(i, j if j >= 0 and (b.sus[j] > 0.36 or (bad[i] and votes.values().has(j))) else -1)

func _worst(i: int, b: Dictionary) -> int:
	var best := -1
	for j in _alive(): if j != i and not (bad[i] and bad[j]) and (best < 0 or b.sus[j] > b.sus[best]): best = j
	return best

# ------------------------------------------------------------------ leaving, coming back, watching
func gone(q: Dictionary) -> void:
	var i := seats.find(q)
	if bad.is_empty() or q.state != "out": return
	busy.erase(i)
	if not iced[i]:
		iced[i] = true
		known[i] = true
	tell("known", {"known": known.keys(), "done": _progress()})
	_check()

func back(q: Dictionary) -> void:
	var i := seats.find(q)
	_seat(i, true)
	if not bad.is_empty() and iced[i]: lend(who(q), {"fly": true, "unseen": true})

func watch(p: Dictionary) -> void: lend(p, {"b": Station.body(), "pos": spot(Vector3(0.5, 2, 1.5)), "fly": true, "unseen": true})
func names() -> Array: return Games.CREW
