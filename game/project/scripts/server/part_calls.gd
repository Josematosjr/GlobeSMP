extends ServerPart
## Distress calls: now and then somebody who is out and about hears one. They answer with J or leave it with K.
## What it turns out to be is data/calls.json: nothing, credits, things or a trap. A trap can always be seen coming
## (its words are a little off) and always be got away from. One timer for everybody, nothing is asked every tick.

const FIRST := 420.0 ## seconds of play before the first one
const REST := [900.0, 1500.0] ## and between two for the same player
const LAST := 600.0 ## how long one can be answered
const NEAR := 300.0 ## others this close hear it too
var data: Array = []
var next := {} ## player id -> server time when they may hear one
var open := {} ## call id -> {"c", "end", "who": {player id: true}, "at", "b", "until"}
var bombs := [] ## [server time, body, pos]
var tolls := {} ## player id -> {"until", "from", "cost"}
var wait := 20.0
var count := 0
var dice := RandomNumberGenerator.new()

func start() -> void:
	data = Data.read_json("calls").calls
	dice.randomize()
func acts() -> Dictionary: return {}
func joined(p: Dictionary) -> void: next[p.id] = s.time + FIRST
func left(p: Dictionary) -> void:
	next.erase(p.id)
	tolls.erase(p.id)
	for id in open.keys(): _leave(id, p)

func slow(dt: float) -> void:
	for b in bombs.duplicate(): if s.time >= b[0]:
		bombs.erase(b)
		s.part("combat").boom_at(b[1], b[2], 6.0, 8.0, "fire")
	for id in tolls.keys(): _toll(id)
	for id in open.keys(): if s.time > open[id].until: _close(id, "The signal has gone quiet.")
	wait -= dt
	if wait > 0.0: return
	wait = 20.0
	var l: Array = s.players.values().filter(func(p): return _may(p))
	if not l.is_empty(): call_for(l[dice.randi() % l.size()])

func _may(p: Dictionary) -> bool:
	if not p.ready or not p.started or s.time < float(next.get(p.id, INF)) or busy(p) or p.mode == "creative" or s.part("tutorial").learning(p): return false
	return _where(p) != "" and not s.part("combat").fighting(p)
func busy(p: Dictionary) -> bool: return open.values().any(func(o): return o.who.has(p.id))

## What kind of call can reach this player here.
func _where(p: Dictionary) -> String:
	if p.b < 0: return "space" if p.veh != "" else ""
	if Data.planets[p.b].kind == "station": return ""
	if p.pos[1] > 400 or p.pos[1] < s.ground(p.b, p.pos[0], p.pos[2]) - 12: return "" # flying high, or down in a cave
	return "sea" if Data.planets[p.b].get("liquid") and s.world(p.b).height(int(p.pos[0]), int(p.pos[2])) < Space.SEA - 3 else "land"

## Makes a call for this player. which and end only for tests and admins: a call's id, and the number of its end.
func call_for(p: Dictionary, which := "", end := -1) -> String:
	var kind := _where(p)
	var l := data.filter(func(d): return d.id == which if which else d.where == kind)
	if l.is_empty(): return ""
	var d: Dictionary = l[dice.randi() % l.size()]
	var e: Dictionary = d.ends[end] if end >= 0 else _pick(d.ends)
	var at := _place(p, d)
	if at.is_empty(): return ""
	count += 1
	var id := "call:%d" % count
	var o := {"c": d, "end": e, "who": {}, "b": p.b, "at": at, "until": s.time + 40.0, "asked": {}}
	open[id] = o
	var words: Array = d.traps if e.has("trap") else d.text
	var far := "%s m" % (str(int(round(_far(p, o) / 10.0) * 10)))
	for q in s.players.values():
		if q != p and (not _may(q) or q.b != p.b or _between(q, p.b, p.pos) > NEAR): continue
		o.asked[q.id] = true
		next[q.id] = s.time + dice.randf_range(REST[0], REST[1])
		s.part("news").alert(q, {"id": id, "title": d.title, "text": "%s\n%s away" % [words[dice.randi() % words.size()], far], "icon": "sos", "color": "#ff7a5c", "seconds": 35, "answers": ["Go there", "Leave it"], "from": name})
	return id

func _pick(ends: Array) -> Dictionary:
	var sum := 0
	for e in ends: sum += int(e.weight)
	var k := dice.randi() % sum
	for e in ends:
		k -= int(e.weight)
		if k < 0: return e
	return ends[0]

func _place(p: Dictionary, d: Dictionary) -> Array:
	if d.where == "space":
		var v := Vector3(dice.randf_range(-1, 1), dice.randf_range(-0.4, 0.4), dice.randf_range(-1, 1)).normalized() * dice.randf_range(2200, 3800)
		for w in Data.planets: if Space.dist([p.pos[0] + v.x, p.pos[1] + v.y, p.pos[2] + v.z], Space.POS[w.id]) < float(w.get("radius", 400)) + 6500: v = -v # away from the ground, not into it
		return [p.pos[0] + v.x, p.pos[1] + v.y, p.pos[2] + v.z]
	var pl: Dictionary = Data.planets[p.b]
	for i in 24:
		var a := dice.randf() * TAU
		var r := dice.randf_range(130, 260)
		var x := fposmod(p.pos[0] + cos(a) * r, pl.width)
		var z := clampf(p.pos[2] + sin(a) * r, 40, pl.depth - 40)
		var deep: bool = pl.get("liquid", null) != null and s.world(p.b).height(int(x), int(z)) < Space.SEA - 2
		if deep != (d.where == "sea") or Places.no_claim(p.b, int(x), int(z)) or s.nations.claimed(p.b, int(x), int(z)): continue
		if d.where == "sea": return [x, Space.SEA + 0.8, z]
		return [x, s.world(p.b).height(int(x), int(z)) + 1.0, z]
	return []

func _between(p: Dictionary, b: int, at: Array) -> float: return Space.dist(p.pos, at) if b < 0 else Vector2(Space.wrap_dx(Data.planets[b], at[0] - p.pos[0]), at[2] - p.pos[2]).length()
func _far(p: Dictionary, o: Dictionary) -> float: return _between(p, o.b, o.at)

func answered(p: Dictionary, id: String, n: int) -> void:
	if not open.has(id) or not open[id].asked.has(p.id): return
	var o: Dictionary = open[id]
	o.asked.erase(p.id)
	if n != 0:
		if o.asked.is_empty() and o.who.is_empty(): open.erase(id)
		return
	if o.who.is_empty():
		o.until = s.time + LAST
		var spot := {"id": id, "kind": o.c.look, "from": name, "b": o.b, "x": o.at[0], "z": o.at[2], "yaw": dice.randf() * TAU, "name": o.c.name, "hint": o.c.hint, "look": {"smoke": true}, "reach": 5.0, "see": 6000 if o.b < 0 else 280}
		if o.b < 0:
			spot.space = o.at
			spot.reach = 260
		elif o.c.where == "sea": spot.merge({"float": true, "reach": 6.0})
		if o.b >= 0:
			s.part("spots")._settle(spot)
			o.at = [spot.x, spot.y, spot.z] # the marker and whatever waits there go by where it really lies
		s.part("spots").add(spot)
	o.who[p.id] = true
	var line := {"title": o.c.title, "text": o.c.hint, "icon": "sos", "color": "#ff7a5c", "seconds": int(o.until - s.time), "mark": o.c.name}
	if o.b >= 0: line.at = [o.b] + [o.at[0], o.at[1] + 5.0, o.at[2]]
	else: line.at = [-1] + o.at
	s.part("news").track(p, "call", line)

func spot(p: Dictionary, k: Dictionary) -> void:
	if not open.has(k.id): return
	var o: Dictionary = open[k.id]
	var here: Array = s.players.values().filter(func(q): return o.who.has(q.id) and q.b == o.b and _far(q, o) < (900.0 if o.b < 0 else 45.0))
	if p not in here: here.append(p) # who only came by helps as well
	var e: Dictionary = o.end
	for q in here:
		var got := []
		if e.has("pay"):
			var n := dice.randi_range(int(e.pay[0]), int(e.pay[1]))
			if here.size() > 1: n = int(ceil(n * (0.5 + 0.5 / here.size()))) # together it is safer, not richer
			s.pay("globe", q.id, n, "help")
			got.append("%d credits" % n)
		for i in e.get("items", {}):
			s.give(q, i, int(e.items[i]))
			got.append("%d x %s" % [e.items[i], Data.item_name(i)])
		if not e.has("trap"): s.did(q, "help", o.c.id)
		s.part("news").alert(q, {"id": "called", "title": "It was a trap" if e.has("trap") else o.c.title, "text": e.text + ("\n" + ", ".join(got) if got else ""), "icon": "sos" if e.has("trap") else "check", "color": "#ff5a5a" if e.has("trap") else "#8be36b", "seconds": 9})
	match e.get("trap", ""):
		"pack": _pack(here, o)
		"mine": bombs.append([s.time + 3.2, o.b, [k.x, k.y, k.z]])
		"toll": for q in here: tolls[q.id] = {"until": s.time + 14.0, "from": q.pos.duplicate(), "cost": mini(30, maxi(0, s.purse(q.id) / 4))}
	if e.get("trap", "") == "mine": s.part("combat").near(o.b, [k.x, k.y, k.z], 60.0, "call_ticks", [k.x, k.y, k.z])
	_close(k.id, "", 3.2 if e.get("trap", "") == "mine" else 60.0)

## Something hungry was waiting. It never leaves the spot, so walking away is enough.
func _pack(here: Array, o: Dictionary) -> void:
	var life: ServerPart = s.part("creatures")
	var sea: bool = o.c.where == "sea"
	var world: String = Data.planets[o.b].id
	var kinds := Data.animals.filter(func(a): return a.get("temper", "") == "hunter" and not a.get("huge", false) and (a.get("habitat", "") == "water") == sea and world in a.get("planets", [a.get("planet", world)]))
	if kinds.is_empty(): kinds = Data.animals.filter(func(a): return a.id == ("reef_shark" if sea else "wolf"))
	var kind: String = kinds[dice.randi() % kinds.size()].id
	for i in mini(2 + here.size(), 5):
		var a := TAU * i / 5.0 + dice.randf()
		var x: float = o.at[0] + cos(a) * 9.0
		var z: float = o.at[2] + sin(a) * 9.0
		s.world(o.b).ensure(int(floor(x)) >> 5, int(floor(z)) >> 5)
		var y := Space.SEA - 2.0 if sea else float(s.world(o.b).top_y(int(floor(x)), int(floor(z)))) + 1.0
		var id: int = life.spawn(kind, o.b, [x, y, z], {"target": here[i % here.size()].peer, "home": [o.at, 34.0], "power": 0.8})
		if id >= 0: _later(o.b, id)

func _later(b: int, id: int) -> void: s.get_tree().create_timer(150.0).timeout.connect(func(): s.part("creatures").remove(b, id))

## They want money for the way out. Whoever is quick enough pays nothing.
func _toll(id: String) -> void:
	var t: Dictionary = tolls[id]
	var p: Dictionary = {}
	for q in s.players.values(): if q.id == id: p = q
	if p.is_empty() or p.b >= 0 or Space.dist(p.pos, t.from) > 2500.0:
		tolls.erase(id)
		if not p.is_empty(): s.part("news").alert(p, {"id": "toll", "title": "Got away", "text": "They were not as fast as they looked.", "icon": "check", "color": "#8be36b"})
		return
	s.part("news").track(p, "toll", {"title": "Get away from here", "text": "They want %d credits" % t.cost, "icon": "sos", "color": "#ff5a5a", "have": int(Space.dist(p.pos, t.from)), "count": 2500, "seconds": maxi(0, int(t.until - s.time))})
	if s.time < t.until: return
	tolls.erase(id)
	s.part("news").track(p, "toll", {})
	if t.cost > 0: s.pay(p.id, "globe", t.cost, "toll")
	s.part("news").alert(p, {"id": "toll", "title": "A toll, they call it", "text": "They took %d credits and wished you a pleasant flight." % t.cost, "icon": "sos", "color": "#ff5a5a"})

func _leave(id: String, p: Dictionary) -> void:
	var o: Dictionary = open[id]
	o.who.erase(p.id)
	o.asked.erase(p.id)
	if o.who.is_empty() and o.asked.is_empty(): _close(id, "")

func _close(id: String, why: String, stays := 0.0) -> void: ## stays: seconds that the wreck can still be seen
	var o: Dictionary = open[id]
	open.erase(id)
	var spots: ServerPart = s.part("spots")
	if stays > 0 and spots.things.has(id):
		spots.things[id].erase("hint")
		spots.things[id].until = s.time + stays
		spots.again(id)
	else: spots.drop(id)
	for q in s.players.values(): if o.who.has(q.id):
		s.part("news").track(q, "call", {})
		if why: s.part("news").alert(q, {"id": "called", "title": o.c.title, "text": why, "icon": "sos"})
