extends Round
## The training yard: up to four people go through the same drill, each in a court of their own. The targets are creatures
## that never move by themselves ("post" in data/animals.arena.json), so every weapon works on them as on anything else.
## Drills, points and places: scripts/training.gd.

var state := Training.INTRO
var ends := 0.0
var plan: Array = []
var step_ := 0 ## which drill of the plan
var course: Array = []
var lanes: Array = [] ## seat -> {on, group, until, born, up: {number: target}, points, total, felled, hits, bolts, next, streak}
var bodies := {} ## number of a target -> seat
var note := []
var sec := 0.0
var rail_on := false

func ready_up() -> void:
	raise(Training.raise)
	plan = Training.plan(str(options.drill))
	step_ = 0
	state = Training.INTRO
	ends = s.time + 999.0
	_lanes(true)
	_prepare()
	for id in watchers: watch(s.by_id.get(id, {}))
func begin() -> void:
	state = Training.INTRO
	ends = s.time + Training.INTRO_TIME / Games.haste
	_tell()

func _lanes(new: bool) -> void:
	for i in seats.size():
		if new or i >= lanes.size():
			if i < lanes.size(): lanes[i] = {}
			else: lanes.append({})
			lanes[i].total = []
		lanes[i].merge({"on": seats[i].state == "in", "group": -1, "until": 0.0, "born": 0.0, "up": {}, "points": 0.0, "felled": 0, "bolts": 0, "next": 0.0, "wait": 0.0}, true)

func drill() -> Dictionary: return Training.drill(plan[mini(step_, plan.size() - 1)])
## Everybody to their place with what this drill needs.
func _prepare() -> void:
	var d := drill()
	course = Training.course(d.id)
	var line: bool = d.get("line", false)
	if line != rail_on:
		rail_on = line
		stage.change(s, Training.counter(line))
	for i in seats.size(): _place(i)
func _place(i: int) -> void:
	var p := who(seats[i])
	if p.is_empty() or seats[i].state != "in": return
	var d := drill()
	lend(p, {"b": Station.body(), "pos": spot(Training.start(i, d.id)), "yaw": 0.0, "inv": d.inv, "worn": {Game.SLOT_OF.off: d.off} if d.has("off") else {}})
	var c = s.part("combat")
	c.woke(p)
	c.state(p).safe = 0.0
func watch(p: Dictionary) -> void:
	if p.is_empty() or stage == null: return
	lend(p, {"b": Station.body(), "pos": spot(Training.watch(randi() % 8)), "yaw": 0.0, "fly": true, "unseen": true})

func facts(_p: Dictionary) -> Dictionary: return {"slot": stage.slot if stage else 0, "s": _card()}
func _card() -> Dictionary:
	return {"state": state, "ends": ends, "drill": drill().id, "step": step_, "steps": plan.size(), "note": note,
		"lanes": lanes.map(func(l): return {"on": l.on, "points": roundi(l.points), "total": l.total, "group": l.group, "bolts": l.bolts, "done": _done(l)}), "groups": course.size()}
func _tell() -> void: tell("state", _card())
func _done(l: Dictionary) -> bool: return not l.on or l.group >= course.size()

# ------------------------------------------------------------------ the course of a round
func tick(dt: float) -> void:
	sec += dt
	match state:
		Training.INTRO: if s.time >= ends: _ready()
		Training.READY: if s.time >= ends: _go()
		Training.FIGHT:
			for i in lanes.size(): if not _done(lanes[i]): _lane(i)
			if sec >= 0.4:
				sec = 0.0
				_inside()
			if lanes.all(_done): _over()
		Training.BETWEEN: if s.time >= ends:
			step_ += 1
			_ready()
		Training.END: if s.time >= ends: _finish()

func _ready() -> void:
	_lanes(false)
	_prepare()
	state = Training.READY
	ends = s.time + Training.READY_TIME / Games.haste
	_tell()
func _go() -> void:
	state = Training.FIGHT
	for l in lanes: l.wait = s.time
	_tell()

func _lane(i: int) -> void:
	var l: Dictionary = lanes[i]
	if l.up.is_empty() or s.time >= l.until: # the next group, after a breath
		if not l.up.is_empty():
			_sweep(i)
			l.wait = s.time + 0.5
		if s.time < l.wait: return
		l.group += 1
		if l.group >= course.size():
			_tell()
			return
		l.born = s.time
		l.until = s.time + course[l.group].sec
		for t in course[l.group].list: _raise(i, t)
		l.next = s.time + 1.5
		tell("group", {"i": i, "g": l.group, "until": l.until})
	var d := drill()
	if d.has("bolts"): _bolts(i, l, d)

func _raise(i: int, t: Dictionary) -> void:
	var p := who(seats[i])
	if p.is_empty(): return
	var at: Vector3 = Training.mid(i) + Vector3(t.at.x, t.at.y - 1.0, t.at.z)
	var life = s.part("creatures")
	var id: int = life.spawn("training_" + t.kind, Station.body(), spot(at), {"only": [p.peer], "loot": false, "health": float(t.hp) / float(Data.animal_by_id["training_" + t.kind].health), "gone": _gone})
	if id == 0: return
	var a: Dictionary = s.beasts[Station.body()][id]
	a.yaw = Training.yaw(t.at) if not t.get("gaze", "") == "round" else rng.randf() * TAU
	a.gaze = t.get("gaze", "")
	if t.has("rail"): a.rail = {"x": a.x, "wide": float(t.rail), "beat": t.beat, "from": s.time}
	if t.has("off"):
		a.off = t.off
		s.part("combat").npc.duel(a)
		s.part("combat").npc.guard(Station.body(), id, true)
	bodies[id] = i
	lanes[i].up[id] = t
func _sweep(i: int) -> void:
	var l: Dictionary = lanes[i]
	var had: Array = l.up.keys()
	l.up = {}
	for id in had:
		bodies.erase(id)
		s.part("creatures").remove(Station.body(), id)

func _gone(id: int, by: Dictionary) -> void:
	if not bodies.has(id): return
	var i: int = bodies[id]
	var l: Dictionary = lanes[i]
	var t: Dictionary = l.up[id]
	bodies.erase(id)
	l.up.erase(id)
	if state != Training.FIGHT or by.get("id", "") != seats[i].id: return
	if t.kind == "friend": return _score(i, -Training.FRIEND, "friend")
	l.felled += 1
	_score(i, t.share * Training.speed((s.time - l.born) / course[l.group].sec), "felled")
	if not l.up.values().any(func(q): return q.kind != "friend"): # only friends are left
		_sweep(i)
		l.wait = s.time + 0.7

func _score(i: int, n: float, why: String) -> void:
	lanes[i].points = clampf(lanes[i].points + n, 0.0, Training.FULL)
	tell("points", {"i": i, "n": roundi(n), "all": roundi(lanes[i].points), "why": why})

## The turrets take turns, faster and faster.
func _bolts(i: int, l: Dictionary, d: Dictionary) -> void:
	if s.time < l.next: return
	var many := int(d.bolts)
	if l.bolts >= many:
		if s.time > l.next: l.until = minf(l.until, s.time) # the last one has arrived
		return
	var p := who(seats[i])
	if p.is_empty(): return
	var ids: Array = l.up.keys()
	var id: int = ids[hash("%s %d" % [d.id, l.bolts]) % ids.size()]
	l.bolts += 1
	l.next = s.time + (lerpf(d.every[0], d.every[1], float(l.bolts) / many) if l.bolts < many else 2.2)
	s.part("creatures").fire_at(Station.body(), id, p, 0.55)

func _over() -> void:
	for i in lanes.size():
		_sweep(i)
		lanes[i].total.append(roundi(lanes[i].points) if lanes[i].on else 0)
	note = []
	for i in seats.size():
		var p := who(seats[i])
		var id: String = drill().id
		var got: int = lanes[i].total[-1]
		var now := Training.medal(id, got)
		var had: int = int(hub.mine(p).get("best", {}).get("train_" + id, 0)) if p else 0
		var better: bool = p and lanes[i].on and got > had and hub.best(p, "train_" + id, got, false)
		if better: for m in range(Training.medal(id, had), now): s.did(p, "medal", id) # each medal counts once
		note.append({"points": got, "medal": now, "best": maxi(got, had), "new": better})
	var last := step_ >= plan.size() - 1
	state = Training.END if last else Training.BETWEEN
	ends = s.time + (Training.END_TIME if last else Training.BETWEEN_TIME) / Games.haste
	_tell()

func _sum(i: int) -> int:
	var n := 0
	for x in lanes[i].total: n += x
	return n
func _finish() -> void:
	var order := range(seats.size()).map(_sum)
	order.sort()
	order.reverse()
	var ranks := []
	var alone := seats.size() < 2
	for i in seats.size():
		var medals := 0
		for k in lanes[i].total.size(): medals = maxi(medals, Training.medal(plan[k], lanes[i].total[k]))
		var place: int = order.find(_sum(i)) + 1
		if alone and medals == 0: place = 2
		ranks.append({"id": seats[i].id, "place": place, "note": "%d points%s" % [_sum(i), ", " + Training.MEDALS[medals].to_lower() if medals and plan.size() == 1 else ""]})
	finish(ranks)

func finished() -> void: _clear()
func over() -> void: _clear()
func _clear() -> void: for i in lanes.size(): _sweep(i)

# ------------------------------------------------------------------ people
func allows(_p: Dictionary, kind: String, _a: Array) -> bool: return kind.begins_with("combat_") and kind != "combat_pvp" or kind == "hit"
## Nobody is hurt here, it only costs points.
func soften(p: Dictionary, _n: float, _why: String, by: Dictionary) -> float:
	var i := seats.find(seat(p.id))
	if state == Training.FIGHT and i >= 0 and by.get("what", "") == "training_bolt" and not by.get("met", false): _score(i, -Training.HURT, "hurt")
	return 0.0
func clashed(p: Dictionary, how: String, o: Dictionary) -> void:
	var i := seats.find(seat(p.id))
	if state != Training.FIGHT or i < 0 or o.get("what", "") != "training_bolt": return
	var worth := float(Training.FULL) / float(drill().get("bolts", 24))
	match how:
		"parried": _score(i, worth * Training.PARRY, "parried")
		"blocked":
			o.met = true
			_score(i, worth * Training.BLOCK, "blocked")
		"hit": _score(i, worth * Training.RETURN, "returned")

func gone(q: Dictionary) -> void:
	var i := seats.find(q)
	if i < 0 or i >= lanes.size(): return
	_sweep(i)
	lanes[i].on = false
	_tell()
func back(q: Dictionary) -> void: if stage: watch(who(q)) # they are in again with the next drill

func act(_q: Dictionary, what: String, _a: Array) -> void:
	if what == "again" and state in [Training.FIGHT, Training.END, Training.BETWEEN] and stake == 0 and seats.filter(func(x): return x.state == "in").size() == 1: # alone one may start over at any time
		_clear()
		step_ = 0
		_lanes(true)
		_ready()

func _inside() -> void:
	var line: bool = drill().get("line", false)
	for i in seats.size():
		var p := who(seats[i])
		if not lanes[i].on or p.is_empty(): continue
		var at := Stage.local(stage.slot, p.pos) - Training.mid(i)
		if absf(at.x) > 12.6 or at.z > 13.0 or at.z < (2.0 if line else -14.0) or at.y < -1.5 or at.y > 6.0: move(p, Station.body(), spot(Training.start(i, drill().id)), 0.0)
