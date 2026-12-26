extends Round
## Orbit on the server: whose turn it is, what the seats without a player do, and the points. The rules: scripts/orbit.gd.

const TURN := 25.0 ## seconds to think
const BETWEEN := 7.0 ## seconds between two rounds

var o := Orbit.new()
var points: Array = []
var ends := 0.0 ## server time at which the turn is over
var think_at := 0.0 ## and at which a seat without a player moves
var first := 0
var last := {} ## how the round before ended: {seat, points, hands}

func begin() -> void:
	o = Orbit.new()
	points = seats.map(func(_q): return 0)
	first = rng.randi_range(0, seats.size() - 1)
	_deal()

func _deal() -> void:
	o = Orbit.new()
	o.stack = int(options.get("stack", 1)) == 1
	for i in seats.size(): if seats[i].state == "out": o.out[i] = true
	if o.out.has(first): first = _next(first)
	last = {}
	o.deal(seats.size(), first, rng)
	for i in o.out: o.leaves(i)
	_turn()

func _next(i: int) -> int:
	for k in range(1, seats.size() + 1): if seats[(i + k) % seats.size()].state != "out": return (i + k) % seats.size()
	return i

func _turn() -> void:
	ends = s.time + TURN
	think_at = s.time + rng.randf_range(1.3, 2.8) / Games.haste

func tick(_dt: float) -> void:
	if not last.is_empty():
		if s.time >= ends:
			_deal()
			_news([["deal"]])
		return
	var q: Dictionary = seats[o.turn]
	if (q.bot or q.state == "away") and s.time >= think_at: _move(o.think(), q.bot)
	elif s.time >= ends: _move([-1], false)
	elif o.bare >= 0 and s.time >= think_at - 0.5: # those who are run by the server notice it, but not always
		for i in seats.size(): if seats[i].bot and i != o.bare and rng.randf() < 0.06: return _news(o.catch(i))

func _move(m: Array, clever: bool) -> void:
	var i := o.turn
	if m[0] < 0:
		_news(o.draw() if o.drew < 0 else o.pass_on())
		return
	if clever and o.hands[i].size() == 2 and rng.randf() < 0.85: if o.call_last(i): _news([["call", i]], false)
	_news(o.play(m[0], m[1]))

func act(q: Dictionary, what: String, a: Array) -> void:
	var i := seats.find(q)
	if q.state != "in" or not last.is_empty() or o.out.has(i): return
	match what:
		"play": if i == o.turn and a.size() > 1 and a[0] is int and a[1] is int: _news(o.play(a[0], a[1]))
		"draw": if i == o.turn: _news(o.draw())
		"call": if o.call_last(i): _news([["call", i]], false)
		"catch": _news(o.catch(i), false)

func _news(ev: Array, moved := true) -> void:
	if ev.is_empty(): return
	for e in ev: if e[0] == "win": _won(e[1])
	if moved and last.is_empty(): _turn()
	var d := _table()
	d.ev = ev
	hub.tables.tell(self, "now", {"d": d})
	for p in here(): say(p, "now", d.merged(_own(p)))

func _own(p: Dictionary) -> Dictionary:
	var i := seats.find(seat(p.id))
	return {} if i < 0 or o.hands.is_empty() or o.out.has(i) else {"hand": o.hands[i], "drew": o.drew if i == o.turn else -1}

func _table() -> Dictionary:
	return {"counts": o.hands.map(func(h): return h.size()), "top": o.top(), "world": o.world, "turn": o.turn, "dir": o.dir, "due": o.due, "bare": o.bare, "safe": o.safe, "deck": o.deck.size(), "ends": ends, "points": points, "last": last}

func board() -> Dictionary: return _table() if phase in [Games.PLAY, Games.RESULTS] and not o.hands.is_empty() else {}
func back(q: Dictionary) -> void: hub.tables.sit(self, who(q))

func facts(p: Dictionary) -> Dictionary: return {"me": seats.find(seat(p.id)), "stack": o.stack} if o.hands.is_empty() else _table().merged(_own(p)).merged({"me": seats.find(seat(p.id)), "stack": o.stack})

func _won(i: int) -> void:
	var n := o.points(i)
	points[i] += n
	last = {"seat": i, "points": n, "hands": o.hands.duplicate(true)}
	ends = s.time + BETWEEN
	first = _next(i)
	if points[i] >= int(options.get("goal", 1)): _end(i)

func _end(winner: int) -> void:
	var ranks := []
	for i in seats.size(): if seats[i].state != "out":
		var better := range(seats.size()).filter(func(k): return seats[k].state != "out" and points[k] > points[i]).size()
		ranks.append({"id": seats[i].id, "place": 1 if i == winner else maxi(2, better + 1), "note": "%d points" % points[i]})
	finish.call_deferred(ranks)

func gone(q: Dictionary) -> void:
	var i := seats.find(q)
	if q.state != "out" or phase != Games.PLAY or o.hands.is_empty(): return
	o.leaves(i)
	var left := o.left()
	if left.size() == 1: _end(left[0])
	else: _news([["leave", i]])
