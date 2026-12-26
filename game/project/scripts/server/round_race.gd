extends Round
## Races by ship, over the sea and on land. The course is real land of a real world; everybody is lent the same craft.
## The server knows where everybody is anyway and looks who passed which gate. Rivals run by it follow a plan that both
## sides work out by themselves, see race.gd.

var track: Race
var laps := 2
var go := 0.0 ## server time of the start
var slots: Array = [] ## where each seat stands at the start
var plans := {} ## seat -> how a rival drives
var got: Array = [] ## how many gates each seat has passed
var time_: Array = [] ## when they were through, 0 for those who still race
var was := {} ## seat -> [place, server time]
var ends := 0.0
var crafts := {} ## seat -> id of the vehicle

func ready_up() -> void:
	track = Race.new(str(options.course), s.world(Data.planet_index[Race.of(str(options.course)).world]))
	laps = int(options.laps)
	go = 0.0
	ends = 0.0
	plans = {}
	was = {}
	got = []
	time_ = []
	slots = range(seats.size())
	for i in range(slots.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var k: int = slots[i]
		slots[i] = slots[j]
		slots[j] = k
	for i in seats.size():
		got.append(0)
		time_.append(0.0)
		if seats[i].bot: plans[i] = track.rival(rng, slots[i], int(options.rivals))
		else: _place(i)

func _place(i: int) -> void:
	var p := who(seats[i])
	if p.is_empty(): return
	var g := track.grid(slots[i])
	var pos := track.world(g[0])
	var kind: String = track.course.kind
	if kind != "air": pos[1] = s.ground(track.body, pos[0], pos[2]) + (0.7 if kind == "sea" else 0.1)
	var yaw := Race.turn_of(g[1])
	lend(p, {"b": track.body, "pos": pos, "yaw": yaw})
	var q := Quaternion(Vector3.UP, yaw)
	var ship := {"id": "game:%s:%d" % [id, i], "item": track.kind.craft, "owner": "", "owner_name": p.name, "b": track.body, "pos": pos.duplicate(), "q": [q.x, q.y, q.z, q.w], "cargo": [], "pilot": p.peer, "crew": [], "seen": int(Time.get_unix_time_from_system())}
	crafts[i] = ship.id
	s.ships[ship.id] = ship
	p.veh = ship.id
	p.q = ship.q.duplicate()
	s.broadcast("ship", ship)
	s.send(p, "aboard", {"id": ship.id, "pilot": true, "air": kind == "air"})

func begin() -> void:
	go = s.time + Race.START / Games.haste
	for p in here(): show(p)

func facts(p: Dictionary) -> Dictionary:
	return {"course": options.course, "laps": laps, "go": go, "me": seats.find(seat(p.id)), "slots": slots, "plans": plans, "got": got, "time": time_}

func tick(_dt: float) -> void:
	if s.time < go or go == 0.0: return
	for i in seats.size():
		if seats[i].bot:
			if time_[i] == 0.0 and track.gone(plans[i], s.time - go) >= track.long * laps: _through(i, track.takes(plans[i], track.long * laps))
			continue
		var p := who(seats[i])
		if seats[i].state != "in" or p.is_empty() or time_[i] > 0.0 or p.b != track.body: continue
		var here_ := track.local(p.pos)
		if was.has(i):
			var a: Vector3 = was[i][0]
			var long: float = s.time - was[i][1]
			if a.distance_to(here_) < track.kind.speed * 2.6 * long + 25.0: # further is a leap back to a gate
				var f := track.passes(got[i], a, here_)
				if f >= 0.0:
					got[i] += 1
					var t: float = maxf(0.01, was[i][1] + f * long - go)
					if got[i] >= track.need(laps): _through(i, t)
					else: tell("pass", {"i": i, "n": got[i], "t": t})
		was[i] = [here_, s.time]
	var racing := range(seats.size()).filter(func(i): return not seats[i].bot and seats[i].state == "in" and time_[i] == 0.0)
	if racing.is_empty(): ends = minf(ends, s.time + 3.0) if ends > 0.0 else s.time + 3.0
	if s.time > (ends if ends > 0.0 else go + track.par(laps, 0) * 2.5): _over()

func _through(i: int, t: float) -> void:
	time_[i] = t
	got[i] = track.need(laps)
	var p := who(seats[i])
	var record := false
	if not seats[i].bot:
		record = hub.best(p, "race:%s:%d" % [options.course, laps], snappedf(t, 0.01))
		if ends == 0.0: ends = s.time + 45.0 / Games.haste # the others get some more time
	tell("through", {"i": i, "t": t, "ends": ends, "record": record})

func _over() -> void:
	for i in plans: if time_[i] == 0.0: time_[i] = track.takes(plans[i], track.long * laps) # where they would have been
	var l := range(seats.size()).filter(func(i): return seats[i].state != "out")
	l.sort_custom(func(a, b): return _score(a) < _score(b))
	var ranks := []
	for k in l.size():
		var i: int = l[k]
		var m := track.medal(laps, time_[i]) if time_[i] > 0.0 else -1
		ranks.append({"id": seats[i].id, "place": k + 1, "note": (Race.clock(time_[i]) + (", " + Race.MEDALS[m].to_lower() if m >= 0 else "")) if time_[i] > 0.0 else "gate %d of %d" % [got[i], track.need(laps)]})
	finish(ranks)

func _score(i: int) -> float: return time_[i] if time_[i] > 0.0 else 1000000.0 - (track.done(got[i], was[i][0]) if was.has(i) else 0.0)

func watch(p: Dictionary) -> void:
	var g := track.grid(4)
	lend(p, {"b": track.body, "pos": track.world(g[0] + Vector3(0, 14, 0)), "yaw": Race.turn_of(g[1]), "fly": true, "unseen": true})

func gone(q: Dictionary) -> void: _take(seats.find(q))
func over() -> void: for i in crafts.keys(): _take(i)
func _take(i: int) -> void:
	if not crafts.has(i): return
	var k: String = crafts[i]
	crafts.erase(i)
	if not s.ships.has(k): return
	var p := who(seats[i]) if i < seats.size() else {}
	if not p.is_empty() and p.veh == k: p.veh = ""
	s.ships.erase(k)
	s.mark("ship", k)
	s.broadcast("ship_gone", k)
