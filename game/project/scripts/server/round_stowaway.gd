extends Round
## Stowaway: a crew at work on a freighter, and one who doesn't belong there. scripts/stowaway.gd has the numbers,
## scripts/freighter.gd the ship. Nobody is told who the Stowaway is, not even in messages a changed game could read:
## roles go only to the Stowaways themselves and, at the end, to all. Where bots walk is sent as a plan, once for each way.
## All evidence is made from what really happened. What people say is up to them.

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
var posts: Array = [] ## seat -> number of its role in Stowaway.ROLES
var marks_: Array = [] ## seat -> three bits, see Stowaway.TRAITS
var clock := 0.0 ## when the first watch began, moved on by every pause
var watch_ := 0
var began := 0.0
var paused := 0.0
var track: Array = [] ## seat -> [room, since when, the room before]
var mem: Array = [] ## seat -> {other seat: [room, when they were seen last]}
var case_: Array = [] ## evidence: [{k, at, found, by, gone, x: what it says}]
var case_of := -1 ## who it is about
var caller := -1
var missing := {} ## seat -> true: did not report at the change of the watch
var hands := {} ## seat -> number of the job whose thing they carry
var brig := -1
var brig_until := 0.0
var shut := {} ## number of a door -> until when it is locked
var door_at := 0.0
var story: Array = [] ## what happened, for the end: [seconds, text]
var found_ := {} ## seat -> pieces of evidence they found

func ready_up() -> void:
	raise(Freighter.build)
	for i in seats.size(): if not seats[i].bot: _seat(i, true)

func _seat(i: int, first := false) -> void:
	var at := Freighter.seat(i, seats.size())
	var d := Freighter.TABLE - at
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
	track = []
	mem = []
	case_ = []
	case_of = -1
	missing = {}
	hands = {}
	brig = -1
	shut = {}
	story = []
	found_ = {}
	watch_ = 0
	posts = range(n)
	marks_ = []
	began = s.time
	paused = s.time
	clock = s.time
	for i in range(n - 1, 0, -1): # everybody gets a post by chance
		var j := rng.randi_range(0, i)
		var was: int = posts[i]
		posts[i] = posts[j]
		posts[j] = was
	for k in 3: # every trait fits half of the crew
		var half := range(n)
		for i in n: if marks_.size() < n: marks_.append(0)
		for i in n: if i < n / 2: marks_[half.pop_at(rng.randi_range(0, half.size() - 1))] |= 1 << k
	for i in n:
		bad.append(false)
		iced.append(seats[i].state == "out")
		if seats[i].state == "out": known[i] = true
		ice_at.append(INF)
		bells.append(1)
		var own: Array = Stowaway.ROLES[posts[i]][1]
		var l := []
		for k in Freighter.JOBS.size(): l.append([(0.0 if Freighter.JOBS[k][0] in own else 1.0) + rng.randf(), k]) # the most of them where one has the duty
		l.sort()
		jobs.append(l.slice(0, int(options.jobs)).map(func(x): return [x[1], false]))
		track.append([-9, 0.0, -9])
		mem.append({})
		if seats[i].bot: bots[i] = {"path": PackedVector3Array([Freighter.seat(i, n)]), "t0": 0.0, "v": Stowaway.SPEED, "wait": 0.0, "goal": [], "sus": [], "say": [], "vote_at": 0.0}
	for i in bots: for j in n: bots[i].sus.append(rng.randf() * 0.26)
	var can := range(n).filter(func(i): return not iced[i])
	for k in 2 if can.size() >= 8 else 1: bad[can.pop_at(rng.randi_range(0, can.size() - 1))] = true
	var wish := preload("res://scripts/main.gd").arg("--bad") # only for tests: who is the Stowaway
	for i in n: if seats[i].name == wish or wish == "crew" and seats[i].bot:
		bad.fill(false)
		bad[i] = true

# ------------------------------------------------------------------ who and where
func _alive() -> Array: return range(seats.size()).filter(func(i): return not iced[i])
func _place(i: int) -> Vector3:
	if bots.has(i): return Freighter.along(bots[i].path, s.time - bots[i].t0, bots[i].v)[0]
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
		"ice_at": ice_at[i] if i >= 0 and bad[i] else 0.0, "cut_at": cut_at, "door_at": door_at, "votes": votes.keys(), "bodies": [], "ways": {}, "posts": posts, "marks": marks_, "clock": clock, "case": _case(), "case_of": case_of,
		"missing": missing.keys(), "hands": hands, "brig": brig, "shut": shut, "mem": _memory(i) if i >= 0 and mode in [Stowaway.MUSTER, Stowaway.INQUIRY] else {}}
	for b in bodies: if ghost or b.told.has(p.id): out.bodies.append([b.i, b.pos])
	for j in bots: if not iced[j]: out.ways[j] = [bots[j].path, bots[j].t0, bots[j].get("face", 0.0), bots[j].v]
	return out

# ------------------------------------------------------------------ the course of the game
func tick(dt: float) -> void:
	sec += dt
	match mode:
		Stowaway.EPILOGUE: if s.time >= ends:
			finish(range(seats.size()).map(func(i): return {"id": seats[i].id, "place": 1 if bad[i] == (won == "bad") else 2, "note": _note(i)}))
		Stowaway.INTRO, Stowaway.VERDICT: if s.time >= ends:
			if not _check(): _work()
		Stowaway.WORK:
			_tell_bodies()
			_open_doors()
			if broken and broken.ends > 0.0 and s.time >= broken.ends: return _win("bad", "Nobody closed the valves. The Halcyon freezes from bow to stern." if broken.what == "leak" else "The Halcyon misses its port and drifts on into the dark.")
			if broken.get("what", "") == "course": for k in broken.fixed.keys(): if s.time - broken.fixed[k] > Stowaway.HELMS: # one helm alone doesn't hold
				broken.fixed.erase(k)
				tell("broken", {"broken": broken, "cut_at": cut_at})
			if brig >= 0 and s.time >= brig_until: _release()
			for i in bots: if won == "" and mode == Stowaway.WORK: _bot(i, bots[i])
			if won == "" and mode == Stowaway.WORK and sec >= 1.0:
				sec = 0.0
				_look_round()
				_trail()
				if _watch() != watch_: _change()
		Stowaway.INQUIRY:
			_open_doors()
			for i in bots: if mode == Stowaway.INQUIRY and not iced[i]: _bot_inquiry(i, bots[i])
			if mode == Stowaway.INQUIRY and (s.time >= ends or case_.all(func(x): return x.found or x.gone)): _muster(caller, case_of)
		Stowaway.MUSTER:
			for i in bots: if not iced[i]: _bot_muster(i, bots[i])
			if s.time >= ends: _count()

func _note(i: int) -> String:
	var out := ["Stowaway" if bad[i] else Stowaway.ROLES[posts[i]][0]]
	if iced[i] and not bad[i]: out.append("lost")
	if found_.get(i, 0) and not bad[i]: out.append("%d pieces of evidence" % found_[i] if found_[i] > 1 else "1 piece of evidence")
	return ", ".join(out)

func _watch() -> int: return int((s.time - clock) / Stowaway.WATCH)

func _work() -> void:
	mode = Stowaway.WORK
	clock += s.time - paused
	ends = 0.0
	busy = {}
	case_ = []
	case_of = -1
	cut_at = s.time + 18.0
	door_at = s.time + 18.0
	bell_at = s.time + 15.0
	for i in seats.size():
		ice_at[i] = s.time + 20.0 if bad[i] else INF
		if bots.has(i): bots[i].wait = s.time + rng.randf_range(0.3, 3.0)
	for p in here(): show(p)

## The watch changes: everybody reports, and whoever is in the ice doesn't.
func _change() -> void:
	watch_ = _watch()
	var new := []
	for b in bodies: if not missing.has(b.i) and s.time - b.t > 12.0:
		missing[b.i] = true
		new.append(b.i)
		_note_down("%s did not report for the watch." % seats[b.i].name)
	tell("watch", {"n": watch_, "missing": missing.keys(), "new": new})
	for i in new: # two of the crew go to look, or one goes to the bell
		var b: Dictionary = bodies.filter(func(x): return x.i == i)[0]
		var near_ := bots.keys().filter(func(k): return not iced[k] and not bad[k] and k != brig)
		near_.sort_custom(func(x, y): return _place(x).distance_to(b.pos) < _place(y).distance_to(b.pos))
		if near_ and bell_at < s.time + 30.0 and rng.randf() < 0.5:
			var k: int = near_[rng.randi() % near_.size()]
			if bells[k] > 0:
				bots[k].rings = maxf(bell_at, s.time + rng.randf_range(2.0, 8.0))
				continue
		for k in near_.slice(0, 2):
			bots[k].goal = []
			_go(k, b.pos)
			bots[k].wait = bots[k].there + 2.0

func _note_down(text: String) -> void: story.append([roundi(s.time - began), text])

func _check() -> bool:
	if won != "": return true
	var there := _alive()
	var b := there.filter(func(i): return bad[i]).size()
	var hands_: int = there.size() - b
	var lost := range(seats.size()).filter(func(i): return iced[i] and not bad[i]).size()
	var rest := " Nobody was lost." if lost == 0 else " %d of %d hands are there to see it." % [hands_, hands_ + lost]
	if b == 0: _win("good", "The Stowaway is off the ship, and the Halcyon flies on." + rest)
	elif hands_ <= b: _win("bad", "Nobody is left to stop the Stowaway. The Halcyon arrives without a word.")
	elif _progress() >= 1.0: _win("good", "All jobs are done. The Halcyon reaches its port, and the guards are waiting at the gate." + rest)
	return won != ""

func _win(side: String, text: String) -> void:
	if won != "": return
	won = side
	why = text
	mode = Stowaway.EPILOGUE
	ends = s.time + Stowaway.EPILOGUE_TIME / Games.haste
	_note_down(text.get_slice(".", 0) + ".")
	tell("over", {"ends": ends, "story": story.slice(-8), "names": range(seats.size()).map(func(i): return seats[i].name), "won": side, "why": text, "bad": range(seats.size()).filter(func(i): return bad[i])})

func _ice(i: int, j: int) -> void:
	iced[j] = true
	ice_at[i] = s.time + Stowaway.COOL
	busy.erase(j)
	var at := _place(j)
	hands.erase(j)
	var b := {"i": j, "pos": at, "told": {}, "t": s.time, "by": i, "prints": Vector3.ZERO, "duct": false, "to": -1, "saw": []}
	var room_: int = track[j][0]
	b.room = room_
	b.near = range(seats.size()).filter(func(k): return k != j and seats[k].state == "in" and not known.has(k) and (track[k][0] == room_ or track[k][2] == room_ and s.time - track[k][1] < 20.0)) if room_ >= 0 else []
	for k in seats.size(): b.saw.append(_memory(k, 9.0)) # what everybody could swear to
	bodies.append(b)
	_note_down("%s was frozen %s." % [seats[j].name, "on the Bridge" if room_ == 0 else ("in the " + _room(room_) if room_ > 0 else "in a corridor")])
	if bots.has(j):
		bots[j].wait = s.time + 14.0
		tell("way", {"i": j, "path": PackedVector3Array(), "t0": s.time, "face": 0.0, "v": 1.0})
	else: _ghost(j)
	_tell_bodies()
	for k in bots: if k != j and not iced[k] and not bad[k] and (_sees(_place(k), _place(i)) and _sees(_place(k), at)): # caught in the act
		bots[k].sus[i] = 2.0
		bots[k].found = s.time + 0.5
	_check()

static func _room(i: int) -> String: return Freighter.ROOMS[i][0] if i >= 0 else "corridor"

## Where the Stowaway went after it: seconds later there are prints of frost, and they lead somewhere.
func _trail() -> void:
	for b in bodies:
		var age: float = s.time - b.t
		var at := _place(b.by)
		if b.prints == Vector3.ZERO and age >= 1.0: b.prints = at if at.distance_to(b.pos) > 2.0 else Vector3.ZERO
		if b.to == -1 and age >= 5.0 and age < 20.0 and track[b.by][0] >= 0 and track[b.by][0] != b.room: b.to = track[b.by][0]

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
		elif what == "say" and a.size() > 2 and a[0] is String and Stowaway.SAYS.has(a[0]) and a[1] is int and a[2] is int: _say(i, a[0], a[1], a[2])
		return
	if mode == Stowaway.INQUIRY and not iced[i] and n >= 0 and n < case_.size() and me.distance_to(case_[n].at) < Stowaway.REACH + 0.6:
		match what:
			"look": busy[i] = ["look", n, s.time]
			"looked": if busy.get(i, [""])[0] == "look" and busy[i][1] == n and s.time - busy[i][2] > 1.0: _find(i, n)
			"wipe": if bad[i] and _alone(i): _wipe(n)
		return
	if mode != Stowaway.WORK or i == brig: return
	match what:
		"job": # starts one
			for j in jobs[i]: if j[0] == n and not j[1] and me.distance_to(Freighter.job_at(n)) < Stowaway.REACH and (Freighter.JOBS[n][2] != "carry" or hands.get(i, -1) == n): busy[i] = ["job", n, s.time]
		"done":
			if busy.get(i, [""])[0] != "job" or busy[i][1] != n or s.time - busy[i][2] < 1.2 or me.distance_to(Freighter.job_at(n)) > Stowaway.REACH + 1.0: return
			busy.erase(i)
			_hold(i, -1)
			if not bad[i]: _done(i, n)
		"take": for j in jobs[i]: if j[0] == n and not j[1] and Freighter.JOBS[n][2] == "carry" and not iced[i] and me.distance_to(Freighter.from_at(n)) < Stowaway.REACH: _hold(i, n)
		"fix":
			if not iced[i] and broken and n >= 0 and n < Freighter.PANELS.size() and me.distance_to(Freighter.panel_at(n)) < Stowaway.REACH: busy[i] = ["fix", n, s.time]
		"fixed":
			if iced[i] or busy.get(i, [""])[0] != "fix" or busy[i][1] != n or s.time - busy[i][2] < 1.0: return
			busy.erase(i)
			_fix(n)
		"ice":
			if bad[i] and not iced[i] and s.time >= ice_at[i] and n >= 0 and n < seats.size() and not iced[n] and not bad[n] and seats[n].state == "in" and me.distance_to(_place(n)) < Stowaway.REACH + 0.6: _ice(i, n)
		"report": if not iced[i] and bodies.any(func(b): return me.distance_to(b.pos) < 5.5): _inquire(i, bodies.filter(func(b): return me.distance_to(b.pos) < 5.5)[0])
		"bell":
			if not iced[i] and (bells[i] > 0 or missing) and s.time >= bell_at and broken.get("what", "") not in ["leak", "course", "comms"] and me.distance_to(Freighter.BELL) < 5.5:
				if missing.is_empty(): bells[i] -= 1
				_muster(i, missing.keys()[0] if missing else -1)
		"cut": if bad[i] and not iced[i] and a[0] is String: _cut(a[0], i)
		"duct":
			if bad[i] and not iced[i] and n >= 0 and n < Freighter.DUCTS.size(): for k in Freighter.DUCTS[n][2]:
				if me.distance_to(Freighter.duct_at(k)) < Stowaway.REACH:
					_duct(i, k)
					move(who(q), Station.body(), spot(Freighter.duct_at(n)), who(q).yaw)
					return

func _duct(i: int, from: int) -> void: # the prints of the last one they iced end here, and no door knows of it
	for b in bodies: if b.by == i and s.time - b.t < 20.0 and not b.duct:
		b.duct = true
		b.prints = Freighter.duct_at(from)

func _hold(i: int, n: int) -> void: # something in the hands, for all to see
	if n < 0 and not hands.has(i): return
	if n < 0: hands.erase(i)
	else: hands[i] = n
	tell("hold", {"i": i, "n": n})

func _done(i: int, n: int) -> void:
	for j in jobs[i]: if j[0] == n: j[1] = true
	tell("done", {"done": _progress()})
	say(who(seats[i]), "mine", {"jobs": jobs[i]})
	_check()

func _cut(what: String, by := -1) -> void:
	if what == "doors": return _shut(by)
	if s.time < cut_at or broken or not Stowaway.TROUBLES.has(what): return
	cut_at = s.time + Stowaway.CUT
	var long: float = Stowaway.TROUBLES[what][1]
	broken = {"what": what, "ends": s.time + long if long > 0.0 else 0.0, "fixed": {}}
	for i in seats.size(): if bad[i]: ice_at[i] = maxf(ice_at[i], s.time + 3.0) # everybody looks at the alarm for a moment
	if what == "lights": _lamps(false)
	_note_down({"lights": "The lights went out.", "leak": "Coolant leaked.", "course": "The Halcyon left its course.", "comms": "The radio fell silent."}[what])
	tell("broken", {"broken": broken, "cut_at": cut_at})

## The doors of the room somebody is in, or the closest one.
func _shut(by: int) -> void:
	if by < 0 or s.time < door_at: return
	var at := _place(by)
	var r := Freighter.room(at)
	var all := Freighter.doors()
	var l := range(all.size()).filter(func(k): return all[k].room == r) if r >= 0 else []
	if l.is_empty():
		l = range(all.size())
		l.sort_custom(func(x, y): return all[x].at.distance_to(at) < all[y].at.distance_to(at))
		l = l.slice(0, 1)
	door_at = s.time + Stowaway.SHUT_COOL
	_lock(l, s.time + Stowaway.SHUT)

func _lock(l: Array, until_: float) -> void:
	for k in l: # not on somebody's nose
		if range(seats.size()).all(func(i): return iced[i] or _place(i).distance_to(Freighter.doors()[k].at) > 1.7): shut[k] = until_
	_doors_changed(l)
	for i in bots: if not iced[i] and s.time < bots[i].get("there", 0.0): _go(i, bots[i].path[-1], bots[i].get("face", 0.0)) # another way, or wait

func _open_doors() -> void:
	var l := shut.keys().filter(func(k): return s.time >= shut[k])
	for k in l: shut.erase(k)
	if l: _doors_changed(l)

func _doors_changed(l: Array) -> void:
	var out := []
	for k in l: for q in Freighter.doors()[k].cells: for y in range(1, 4): out.append([q.x, y, q.y, Data.bid("station_barrier") if shut.has(k) else 0])
	if stage: stage.change(s, out)
	tell("doors", {"shut": shut, "door_at": door_at})

func _release() -> void:
	brig = -1
	for k in Freighter.doors().size(): if Freighter.ROOMS[Freighter.doors()[k].room][0] == "Brig": shut[k] = 0.0
	_open_doors()
	tell("brig", {"i": -1})

func _fix(n: int) -> void:
	if not broken or Freighter.PANELS[n][0] != broken.what: return
	broken.fixed[n] = s.time
	if range(Freighter.PANELS.size()).all(func(k): return Freighter.PANELS[k][0] != broken.what or broken.fixed.has(k)): _whole()
	tell("broken", {"broken": broken, "cut_at": cut_at})

func _whole() -> void:
	if broken.get("what", "") == "lights": _lamps(true)
	broken = {}

func _lamps(on: bool) -> void:
	if stage: stage.change(s, Freighter.lamps().map(func(l): return [l[0], l[1], l[2], Data.bid(l[3] if on else "station_hull_dark")]))

# ------------------------------------------------------------------ the muster
## What somebody remembers: where they were and whom they saw where, in the last seconds.
func _memory(i: int, last := 30.0) -> Dictionary:
	if case_of >= 0: for b in bodies: if b.i == case_of: return b.saw[i]
	var saw := []
	for j in mem[i]: if s.time - mem[i][j][1] < last: saw.append([j, mem[i][j][0]])
	return {"room": Freighter.room(_place(i)), "saw": saw}

## Somebody was found. Time stands still for the jobs, and all look for evidence.
func _inquire(by: int, b: Dictionary) -> void:
	mode = Stowaway.INQUIRY
	paused = s.time
	ends = s.time + Stowaway.INQUIRE / (3.0 if Games.haste > 1.0 else 1.0)
	caller = by
	case_of = b.i
	busy = {}
	votes = {}
	_whole()
	for k in hands.keys(): _hold(k, -1)
	for i in seats.size(): if iced[i]: known[i] = true
	var trait_ := rng.randi() % 3
	var at := func(p: Vector3) -> Vector3:
		var k := Freighter.spot(p)
		return Vector3(k.x + 0.5, 1, k.y + 0.5)
	case_ = [{"k": "ice", "at": b.pos, "x": [roundi(s.time - b.t), b.room]},
		{"k": "left", "at": at.call(b.pos + Vector3(rng.randf_range(-2, 2), 0, rng.randf_range(-2, 2))), "x": [trait_, (marks_[b.by] >> trait_) & 1]},
		{"k": "log", "at": Freighter.log_at(), "x": [b.room, b.near]}]
	if b.prints != Vector3.ZERO: case_.append({"k": "prints", "at": at.call(b.prints), "x": [-2 if b.duct else b.to]})
	for x in case_: x.merge({"found": false, "by": -1, "gone": false})
	_note_down("%s found %s in the ice." % [seats[by].name, seats[b.i].name])
	for i in bots: if not iced[i]:
		var q: Dictionary = bots[i]
		q.found = 0.0
		q.goal = []
		q.wait = s.time + rng.randf_range(0.5, 2.5)
	tell("inquiry", {"by": by, "body": b.i, "ends": ends, "known": known.keys(), "case": _case()})
	for q in seats: if not q.bot and q.state == "in": say(who(q), "mem", _memory(seats.find(q)))
	if case_[0].at.distance_to(_place(by)) < 6.0: _find(by, 0)

func _case() -> Array: return case_.map(func(x): return {"k": x.k, "at": x.at, "found": x.found, "by": x.by, "x": x.x} if x.found else {"k": "", "at": x.at, "found": false, "gone": x.gone, "by": -1, "x": []})
func _alone(i: int) -> bool: return _alive().all(func(j): return j == i or not _sees(_place(j), _place(i)))

func _find(i: int, n: int) -> void:
	var x: Dictionary = case_[n]
	busy.erase(i)
	if x.found or x.gone: return
	x.found = true
	x.by = i
	found_[i] = found_.get(i, 0) + 1
	tell("case", {"case": _case(), "new": n})
	for k in bots: if not bad[k] and not iced[k]: # they think about it
		var sus: Array = bots[k].sus
		match x.k:
			"left": for j in seats.size(): if j != k: sus[j] += 0.12 if ((marks_[j] >> x.x[0]) & 1) == x.x[1] else -0.13
			"log": if x.x[1]: for j in seats.size(): if j != k: sus[j] += 0.14 if j in x.x[1] else -0.08
			"prints": if x.x[0] >= 0: for j in mem[k]: if mem[k][j][0] == x.x[0] and s.time - mem[k][j][1] < 40.0: sus[j] += 0.15

func _wipe(n: int) -> void:
	if case_[n].found or case_[n].gone: return
	case_[n].gone = true
	tell("case", {"case": _case(), "new": -1})

## All meet at the table on the bridge. body: whom it is about, found or only missing.
func _muster(by: int, body: int) -> void:
	if mode == Stowaway.WORK:
		paused = s.time
		_note_down("%s rang the bell%s." % [seats[by].name, " for " + seats[body].name if body >= 0 else ""])
	mode = Stowaway.MUSTER
	ends = s.time + float(options.talk) / (3.0 if Games.haste > 1.0 else 1.0)
	votes = {}
	busy = {}
	_whole()
	for k in hands.keys(): _hold(k, -1)
	for i in seats.size(): if iced[i]: known[i] = true
	if case_.is_empty() and body >= 0: # nobody found them: only the door log and what the others remember
		case_of = body
		var b: Dictionary = bodies.filter(func(x): return x.i == body)[0]
		case_ = [{"k": "last", "at": b.pos, "found": true, "gone": false, "by": by, "x": [b.room]}, {"k": "log", "at": Freighter.log_at(), "found": true, "gone": false, "by": by, "x": [b.room, b.near]}]
	for k in shut.keys(): shut[k] = 0.0
	_open_doors()
	brig = -1
	for i in seats.size(): if not iced[i]:
		mem[i]["now"] = _memory(i)
		if bots.has(i): bots[i].path = PackedVector3Array([Freighter.seat(i, seats.size())])
		else: _seat(i)
	var len_: float = ends - s.time
	for i in bots:
		var b: Dictionary = bots[i]
		b.rings = 0.0
		b.was = mem[i].get("now", {"room": -1, "saw": []})
		b.found = 0.0
		b.goal = []
		b.vote_at = s.time + len_ * rng.randf_range(0.5, 0.88)
		b.say = [[s.time + len_ * rng.randf_range(0.03, 0.2), "where"], [s.time + len_ * rng.randf_range(0.15, 0.4), "saw"], [s.time + len_ * rng.randf_range(0.35, 0.6), "sus"]]
	for i in seats.size(): mem[i].erase("now")
	told_ = {}
	tell("muster", {"by": by, "body": case_of, "ends": ends, "known": known.keys(), "missing": missing.keys()})
	for p in here(): show(p)
	bodies = []
	missing = {}

var told_ := {} ## seat -> the room they say they were in
func _say(i: int, kind: String, n: int, m := -1) -> void:
	if kind in ["suspect", "clear", "saw", "act"] and (n < 0 or n >= seats.size() or n == i): return
	if kind == "where" and (n < -1 or n >= Freighter.ROOMS.size()) or m < -1 or m >= Freighter.ROOMS.size(): return
	if kind == "where": told_[i] = n
	tell("say", {"i": i, "what": kind, "n": n, "m": m})
	for k in bots: if k != i and not iced[k] and not bad[k]:
		var sus: Array = bots[k].sus
		var trust: float = clampf(1.0 - sus[i] * 1.5, 0.0, 1.0)
		match kind:
			"suspect":
				if n != k: sus[n] += 0.12 * trust
				else: sus[i] += 0.08
			"clear": if sus[n] < 1.0: sus[n] -= 0.08 * trust
			"act":
				if n != k: sus[n] += 0.3 * trust
				else: sus[i] += 0.5
			"saw":
				if n == k: sus[i] += 0.0 if m == bots[k].was.room else 0.2 # they know where they were themselves
				elif told_.has(n) and told_[n] != m: # these two don't fit together
					sus[n] += 0.14 * trust
					sus[i] += 0.05
				if case_ and case_[0].x and case_[0].x[-1] == m and n != k: sus[n] += 0.08 * trust
			"where":
				for x in case_: if x.k == "log" and x.found and i in x.x[1] and n != x.x[0]: sus[i] += 0.1
				for e in bots[k].was.saw: if e[0] == i and e[1] != n: sus[i] += 0.16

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
	var voters := _alive().filter(func(i): return seats[i].state == "in").size()
	mode = Stowaway.VERDICT
	ends = s.time + Stowaway.VERDICT_TIME / Games.haste
	last_votes = votes
	brig = -1
	if gone_ >= 0 and most * 2 <= voters: # not enough for the airlock: under lock and key until the next time
		brig = gone_
		brig_until = ends + Stowaway.LOCKED
		gone_ = -1
	if gone_ >= 0:
		iced[gone_] = true
		known[gone_] = true
		_note_down("%s left through the airlock. %s" % [seats[gone_].name, "That was the Stowaway." if bad[gone_] else "It was the wrong one."])
	elif brig >= 0:
		_note_down("%s was locked in the Brig." % seats[brig].name)
		if bots.has(brig): bots[brig].path = PackedVector3Array([Freighter.CELL])
		else: move(who(seats[brig]), Station.body(), spot(Freighter.CELL), PI / 2)
		for k in Freighter.doors().size(): if Freighter.ROOMS[Freighter.doors()[k].room][0] == "Brig": shut[k] = brig_until
		_doors_changed(shut.keys())
	var left := range(seats.size()).filter(func(i): return bad[i] and not iced[i]).size()
	tell("verdict", {"votes": votes, "out": gone_, "brig": brig, "was": gone_ >= 0 and bad[gone_], "left": left, "ends": ends, "known": known.keys()})
	if gone_ >= 0 and not bots.has(gone_): _ghost(gone_)
	for i in bots: if bad[i] == false and gone_ >= 0: # those who were wrong are less sure of the ones who led them there
		if not bad[gone_]: for k in votes: if votes[k] == gone_ and k != i: bots[i].sus[k] += 0.08

# ------------------------------------------------------------------ those who are run by the server
func _go(i: int, to: Vector3, face := 0.0) -> void:
	var b: Dictionary = bots[i]
	var no := []
	for k in shut: no.append_array(Freighter.doors()[k].cells)
	var from := _place(i)
	b.v = Stowaway.RUN if broken or mode == Stowaway.INQUIRY else Stowaway.SPEED
	b.path = Freighter.way(from, to, no)
	b.t0 = s.time
	b.face = face
	b.there = s.time + Freighter.length(b.path) / b.v
	if b.path[-1].distance_to(to) > 1.0: b.there = maxf(b.there, s.time + 4.0) # behind a locked door
	tell("way", {"i": i, "path": b.path, "t0": b.t0, "face": face, "v": b.v})

func _look_round() -> void:
	var there := _alive()
	var at := {}
	for i in there:
		at[i] = _place(i)
		var r := Freighter.room(at[i])
		if r != track[i][0]: track[i] = [r, s.time, track[i][0]]
	for i in there: for j in there: if i != j and _sees(at[i], at[j]): mem[i][j] = [Freighter.room(at[j]), s.time]

func _bot(i: int, b: Dictionary) -> void:
	if iced[i]: # goes on with the jobs, slowly
		if s.time >= b.wait and not bad[i]:
			b.wait = s.time + 14.0
			for j in jobs[i]: if not j[1]: return _done(i, j[0])
		return
	if i == brig: return
	var me := _place(i)
	if not bad[i]:
		if b.get("found", 0.0) > 0.0 and s.time >= b.found: # goes to tell the others
			b.found = 0.0
			var b_ := bodies.filter(func(x): return me.distance_to(x.pos) < 16.0)
			if b_: return _inquire(i, b_[0])
		if b.get("found", 0.0) == 0.0: for x in bodies: if me.distance_to(x.pos) < _sight() * 0.7 and Freighter.sees(me, x.pos):
			b.found = s.time + rng.randf_range(0.6, 1.4)
			return
		if missing and s.time >= b.get("rings", 0.0) and bells[i] > 0 and broken.is_empty() and s.time >= bell_at: # nobody found them: somebody rings
			if b.get("rings", 0.0) == 0.0: b.rings = s.time + rng.randf_range(20.0, 70.0)
			elif b.goal != ["ring"]:
				b.goal = ["ring"]
				_go(i, Freighter.BELL + Vector3(0, 0, 3.6))
				b.wait = b.there + 0.6
				return
			elif s.time >= b.wait: return _muster(i, missing.keys()[0])
		if broken and b.get("on", "") != str(broken.ends) + broken.what: # somebody has to repair it, the closest go
			b.on = str(broken.ends) + broken.what
			for k in Freighter.PANELS.size(): if Freighter.PANELS[k][0] == broken.what:
				var d := Freighter.panel_at(k).distance_to(me)
				if b.goal.slice(0, 1) != ["fix"] and range(seats.size()).filter(func(j): return bots.has(j) and not iced[j] and not bad[j] and j != brig and bots[j].goal.slice(0, 1) != ["fix"] and Freighter.panel_at(k).distance_to(_place(j)) < d).size() < (2 if broken.what == "leak" else 1):
					b.goal = ["fix", k]
					_go(i, Freighter.panel_at(k), _face(Freighter.PANELS[k][4]))
					b.wait = b.there + rng.randf_range(2.5, 5.0 if broken.what != "course" else 3.5)
					return
	elif _hunt(i, b, me): return
	if s.time < b.wait: return
	match b.goal[0] if b.goal else "":
		"take":
			_hold(i, b.goal[1])
			return _job(i, b, b.goal[1])
		"job":
			_hold(i, -1)
			if not bad[i]: _done(i, b.goal[1])
		"fix":
			_fix(b.goal[1])
			if broken.get("what", "") == "course": # holds the helm until the other one is held too
				b.wait = s.time + 2.0
				return
	b.goal = []
	if won != "": return
	var todo: Array = jobs[i].filter(func(j): return not j[1]).map(func(j): return j[0])
	var post: String = Stowaway.duty(posts[i], _watch())
	var there: Array = todo.filter(func(k): return Freighter.JOBS[k][0] == post)
	if there or todo and rng.randf() < 0.75: return _take(i, b, there[0] if there else todo[rng.randi() % todo.size()])
	# nothing to do: a break, or a look at the instruments, where the duty is
	var at := Freighter.pause(Freighter.named(post), rng.randi())
	_go(i, at[0], at[1])
	b.wait = b.there + rng.randf_range(8.0, 15.0)

func _take(i: int, b: Dictionary, k: int) -> void:
	if Freighter.JOBS[k][2] != "carry": return _job(i, b, k)
	b.goal = ["take", k]
	_go(i, Freighter.from_at(k), _face(Freighter.JOBS[k][6][3]))
	b.wait = b.there + 1.5

func _job(i: int, b: Dictionary, k: int) -> void:
	b.goal = ["job", k]
	_go(i, Freighter.job_at(k), _face(Freighter.JOBS[k][5]))
	b.wait = b.there + (2.0 if Freighter.JOBS[k][2] == "carry" else rng.randf_range(7.0, 14.0))

func _face(side: int) -> float: return [PI, PI / 2, 0.0, -PI / 2][side] # looks at the console

## The Stowaway looks for somebody who is alone.
func _hunt(i: int, b: Dictionary, me: Vector3) -> bool:
	if s.time >= cut_at and rng.randf() < 0.01: _cut(["leak", "lights", "course", "comms"][rng.randi() % 4])
	if s.time < ice_at[i] or won != "": return false
	var there := _alive().filter(func(j): return j != i and seats[j].state == "in" and _sees(me, _place(j)))
	if there.size() != 1 or bad[there[0]]:
		b.after = -1
		return false
	var j: int = there[0]
	var to := _place(j)
	if me.distance_to(to) < 2.4:
		if s.time >= door_at and rng.randf() < 0.3: _shut(i)
		_ice(i, j)
		b.after = -1
		if won != "": return true
		var ducts := range(Freighter.DUCTS.size()).filter(func(k): return me.distance_to(Freighter.duct_at(k)) < 7.0)
		if ducts and rng.randf() < 0.6: # away through the ducts
			_duct(i, ducts[0])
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

## They go where there still is something to find, and look.
func _bot_inquiry(i: int, b: Dictionary) -> void:
	if s.time < b.wait: return
	if b.goal and b.goal[0] == "look":
		var x: Dictionary = case_[b.goal[1]]
		b.goal = []
		b.wait = s.time + 1.0
		if x.found or x.gone or _place(i).distance_to(x.at) > 3.0: return
		if not bad[i]: _find(i, case_.find(x))
		elif _alone(i) and rng.randf() < 0.5: _wipe(case_.find(x))
		return
	var open := range(case_.size()).filter(func(k): return not case_[k].found and not case_[k].gone and not bots.values().any(func(q): return q.goal == ["look", k]))
	if open and rng.randf() < 0.6:
		var k: int = open[rng.randi() % open.size()]
		b.goal = ["look", k]
		_go(i, case_[k].at)
		b.wait = b.there + rng.randf_range(4.0, 9.0) # players may be faster
	else:
		var r: int = case_[0].x[1]
		var at := Freighter.pause(r, rng.randi()) if r >= 0 else [case_[0].at, 0.0]
		_go(i, at[0], at[1])
		b.wait = b.there + rng.randf_range(3.0, 7.0)

func _bot_muster(i: int, b: Dictionary) -> void:
	for e in b.say: if s.time >= e[0]:
		b.say.erase(e)
		match e[1]:
			"where": _say(i, "where", b.was.room if not bad[i] or rng.randf() < 0.6 else rng.randi() % Freighter.ROOMS.size())
			"saw":
				var there := _alive()
				if bad[i] and rng.randf() < 0.5: # a lie
					var j := _worst(i, b)
					if j >= 0 and case_: _say(i, "saw", j, case_[0].x[-1] if case_[0].x else -1)
					return
				for j in there: if b.sus[j] >= 1.9 and not bad[i]: return _say(i, "act", j)
				var l: Array = b.was.saw.filter(func(x): return x[0] in there and x[0] != i)
				var here_: Array = l.filter(func(x): return case_ and case_[0].x and x[1] == case_[0].x[-1])
				if here_: l = here_
				if l:
					var x: Array = l[rng.randi() % l.size()]
					_say(i, "saw", x[0], x[1])
			"sus":
				var j := _worst(i, b)
				var near: Array = b.was.saw.filter(func(x): return not iced[x[0]]).map(func(x): return x[0])
				if j >= 0 and (b.sus[j] > 0.36 or (bad[i] and rng.randf() < 0.6)): _say(i, "suspect", j)
				elif near: _say(i, "clear", near[rng.randi() % near.size()])
				else: _say(i, "no", 0)
		return
	if s.time >= b.vote_at and not votes.has(i):
		var j := _worst(i, b)
		_vote(i, j if j >= 0 and (b.sus[j] > 0.34 or (bad[i] and votes.values().has(j))) else -1)

func _worst(i: int, b: Dictionary) -> int:
	var best := -1
	for j in _alive(): if j != i and not (bad[i] and bad[j]) and (best < 0 or b.sus[j] > b.sus[best]): best = j
	return best

# ------------------------------------------------------------------ leaving, coming back, watching
func gone(q: Dictionary) -> void:
	var i := seats.find(q)
	if bad.is_empty() or q.state != "out": return
	busy.erase(i)
	_hold(i, -1)
	if i == brig: _release()
	if not iced[i]:
		iced[i] = true
		known[i] = true
	tell("known", {"known": known.keys(), "done": _progress()})
	_check()

func back(q: Dictionary) -> void:
	var i := seats.find(q)
	_seat(i, true)
	if not bad.is_empty() and iced[i]: lend(who(q), {"fly": true, "unseen": true})

func watch(p: Dictionary) -> void: lend(p, {"b": Station.body(), "pos": spot(Vector3(0.5, 3, -22.5)), "fly": true, "unseen": true})
func names() -> Array: return Games.CREW
