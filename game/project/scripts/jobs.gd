class_name Jobs
extends RefCounted
## Professions: the rules both sides share. A player signs on at an office of Meridian, borrows a vehicle, does one job
## after the other and brings the vehicle back. Offices are in data/jobs.json, each profession is a file in data/jobs/,
## found by itself; a new one needs no code when it is made of these: bring somebody or something from here to there,
## go round several stops, do something by hand at a place.
## Who decides: server/part_jobs.gd. The screens: client/part_jobs.gd. How to add one: CONTRACTS.md, "Professions".

const LENT := "jobs" ## ship.lent of every vehicle that belongs to an office
const HOME := {"earth": "a", "meridian": "a", "luna": "a", "oruna": "b", "ashka": "b", "mirel": "b"} ## which worlds are close together
const STOPS := ["town", "settlement", "city", "industrial", "science", "landmark", "mine", "monument"] ## kinds of places where people wait
const AWAY := ["cavern", "underground", "underwater", "region"] ## nobody can be set down there
const WIDE := 300.0 ## natural wonders larger than this are reached in their middle

static var book := {} ## data/jobs.json
static var all := {} ## id -> profession
static var height := Callable() ## height(body, x, z) of the land, set by the server, so that stops are not in the sea or on a cliff
static var _served := {} ## world -> places people go to

## The word a profession has for something: a taxi has a passenger, a mechanic has work. What it doesn't say is in jobs.json.
static func word(j: Dictionary, id: String) -> String: return j.words.get(id, book.words[id])

## Where it goes on now: to whoever waits, or on to the destination.
static func now_at(t: Dictionary) -> Dictionary: return t[t.side]
## What there is to do by hand where they are now, [] when nothing.
static func work(t: Dictionary) -> Array: return now_at(t).get("work", [])
## Everything by hand on this trip, all stops together.
static func all_work(t: Dictionary) -> Array:
	var out: Array = t.from.get("work", []).duplicate()
	if not t.get("stay", false): for st in [t.to] + t.get("more", []): out.append_array(st.get("work", []))
	return out
## What comes next on a piece of work, {} when it is done.
static func step(o: Dictionary) -> Dictionary: return o.steps[int(o.at)] if int(o.at) < o.steps.size() else {}
static func done(o: Dictionary) -> bool: return int(o.at) >= o.steps.size()
## What this step needs in the hands: something that is aboard the ship, or "".
static func wants(o: Dictionary) -> String: return step(o).get("put", step(o).get("need", ""))
## What it is called.
static func thing(id: String) -> String: return book.things.get(id, id)
## Is the work the last thing there is to do?
static func at_end(t: Dictionary) -> bool: return not work(t).is_empty() and (t.get("stay", false) or t.side == "to" and t.get("more", []).is_empty())
## Nobody stands there: the job came by radio.
static func silent(j: Dictionary, t: Dictionary) -> bool: return j.people.get(t.who.kind, {}).get("radio", false)

static func files() -> Array:
	var out := Array(DirAccess.get_files_at("res://data/jobs")).filter(func(f): return f.ends_with(".json"))
	out.sort()
	return out.map(func(f): return "res://data/jobs/" + f)

static func start() -> void:
	if not book.is_empty(): return
	book = JSON.parse_string(FileAccess.get_file_as_string("res://data/jobs.json"))
	for f in files():
		var d = JSON.parse_string(FileAccess.get_file_as_string(f))
		assert(d is Dictionary and d.has("id"), "bad data file " + f)
		all[d.id] = d
	var l := all.values() # in the order of the book, the rest behind it
	var place := func(j): return book.order.find(j.id) if j.id in book.order else 99
	l.sort_custom(func(a, b): return place.call(a) < place.call(b))
	all.clear()
	for d in l: all[d.id] = d

static func of(id: String) -> Dictionary: return all.get(id, {})
static func office(id: String) -> Dictionary:
	for o in book.offices: if o.id == id: return o
	return {}
static func world(o: Dictionary) -> String: return o.world if o.has("world") else Quests.place(o.get("place", o.get("building", ""))).get("planet", "")
## Does it stand on this server? Where a player had built first, there is no building or town.
static func open(o: Dictionary) -> bool: return o.has("at") or [o.get("building", ""), o.get("place", "")].any(func(id): return id != "" and not Data.places_off.has(id))
static func offers(o: Dictionary) -> Array: return all.values().filter(func(j): return j.id in o.get("jobs", [j.id]))

# ------------------------------------------------------------------ ranks
static func rank(j: Dictionary, points: float) -> int:
	var n := 0
	for i in j.ranks.size(): if points >= float(j.ranks[i].at): n = i
	return n
static func vehicles(j: Dictionary, points: float) -> Array: return j.vehicles.filter(func(v): return rank(j, points) >= int(v.rank))
static func vehicle(j: Dictionary, item: String) -> Dictionary:
	for v in j.vehicles: if v.item == item: return v
	return {}

# ------------------------------------------------------------------ places
## Everywhere somebody can be set down on a world. A town stands for the houses beside it (houses.json).
static func served(w: String) -> Array:
	if not _served.has(w): _served[w] = Data.places.get(w, []).filter(func(p): return not p.has("house") and p.get("kind", "") not in AWAY and not (p.get("natural", false) and p.r > 2500))
	return _served[w].filter(func(p): return not Data.places_off.has(p.id))

## "local" on one world, "near" between worlds that are close together, "far" to the others. The station counts as Earth's.
static func scope(a: String, b: String) -> String:
	if a == b or (a in ["earth", "meridian"] and b in ["earth", "meridian"]): return "local"
	return "near" if HOME.get(a, "") == HOME.get(b, "?") else "far"

## A place as a stop: where a taxi goes. The server finds level ground there when somebody comes near.
static func stop(p: Dictionary) -> Dictionary:
	var a: float = hash("stand:" + p.id) % 628 / 100.0
	var r: float = p.r + 12.0 if p.r <= WIDE else 0.0
	var b: int = Data.planet_index[p.planet]
	var pl: Dictionary = Data.planets[b]
	var best := {}
	var least := INF
	for i in (24 if height.is_valid() else 1): # the flattest side of the place, starting anywhere, and further out if that is all water
		if i == 12 and least < 100.0: break
		var far := (r + (60.0 if i >= 12 else 0.0)) if r > 0.0 else i * 25.0
		var s := {"place": p.id, "name": p.name, "b": b, "x": fposmod(p.x + cos(a + i * TAU / 12.0) * far, pl.width), "z": clampf(p.z + sin(a + i * TAU / 12.0) * far, 40.0, pl.depth - 40.0)}
		if not height.is_valid(): return s
		var lo := INF
		var hi := -INF
		for q in [[0, 0], [14, 0], [-14, 0], [0, 14], [0, -14]]:
			var h: float = height.call(b, s.x + q[0], s.z + q[1])
			lo = minf(lo, h)
			hi = maxf(hi, h)
		var bad := hi - lo + (100.0 if pl.get("liquid") and lo < Space.SEA + 1.0 else 0.0)
		if bad < least:
			least = bad
			best = s
		if bad < 4.0: break
	if least >= 100.0: best.wet = true
	return best
## One of these places as a stop, if possible one with dry land beside it.
static func _dry(l: Array, dice: RandomNumberGenerator) -> Dictionary:
	var s := {}
	for i in 6:
		s = stop(l[dice.randi() % l.size()])
		if not s.has("wet"): break
	return s
static func station() -> Dictionary: return {"place": "station", "name": "Meridian Station", "b": Station.body(), "x": 256.0, "z": 256.0}
static func world_of(s: Dictionary) -> String: return Data.planets[int(s.b)].id
static func away(a: Dictionary, b: Dictionary) -> float: ## blocks between two stops of one world
	return Vector2(Space.wrap_dx(Data.planets[int(a.b)], b.x - a.x), b.z - a.z).length() if a.b == b.b else 0.0

## Does this place belong to one of the kinds in the list? "#sights" are the profession's own.
static func fits(j: Dictionary, p: Dictionary, kinds: Array) -> bool:
	return p.kind in kinds or ("#sights" in kinds and p.kind in j.get("sights", book.sights))

## Somewhere to go: of these kinds, on this world, about `far` blocks from a stop.
static func goal(j: Dictionary, kinds: Array, w: String, from: Dictionary, far: float, dice: RandomNumberGenerator, but := "") -> Dictionary:
	if w == "meridian": return station()
	var l := served(w).filter(func(p): return fits(j, p, kinds) and p.id != from.get("place", "") and p.id != but)
	if l.is_empty(): l = served(w).filter(func(p): return p.id != from.get("place", "") and p.id != but)
	if l.is_empty(): return {}
	var best := {}
	var off := INF
	for i in 7:
		var q := _dry(l, dice)
		if int(q.b) != int(from.b): return q
		var d := away(from, q)
		if absf(d - far) < off and d > 1500.0:
			off = absf(d - far)
			best = q
	return best if not best.is_empty() else _dry(l, dice)

# ------------------------------------------------------------------ time and money
## About how long an unhurried flight takes, with starting and landing.
static func seconds(a: Dictionary, b: Dictionary) -> float:
	match scope(world_of(a), world_of(b)):
		"near": return 170.0
		"far": return 270.0
	return 80.0 + away(a, b) / 1300.0 if a.b == b.b else 130.0

## What a ride costs before the driver's rank and the passenger's kind.
static func fare(j: Dictionary, a: Dictionary, b: Dictionary) -> float:
	match scope(world_of(a), world_of(b)):
		"near": return j.pay.start + j.pay.near
		"far": return j.pay.start + j.pay.system
	return j.pay.start + (j.pay.far * pow(minf(1.0, away(a, b) / 150000.0), 0.7) if a.b == b.b else j.pay.near * 0.6)

## What is left of today's pay: in full up to a limit, after that a part. Players who pay a player always pay in full.
static func today(earned: float, n: float) -> int:
	var full := clampf(float(book.day) - earned, 0.0, n)
	return int(round(full + (n - full) * float(book.after)))

## What there is extra for a vehicle that is brought back to an office now.
static func back(sh: Dictionary) -> int: return mini(int(book.back_most), int(ceil(float(sh.pay) * float(book.back))))

static func clock(sec: float) -> String:
	return "%d seconds" % (ceili(sec / 5.0) * 5) if sec < 90 else "%d minutes" % roundi(sec / 60.0)

# ------------------------------------------------------------------ the next passenger
## The next thing to do: somebody who wants to be brought somewhere, a round with parcels, or work at a place.
## d: {"points", "seats", "b", "x", "z", "first": the office's place, "regs": {id: rides}, "rides"}
static func request(j: Dictionary, d: Dictionary, dice: RandomNumberGenerator) -> Dictionary:
	var here: String = Data.planets[int(d.b)].id
	var me := {"b": int(d.b), "x": float(d.x), "z": float(d.z)}
	var rank_ := rank(j, d.points)
	var may: Array = j.ranks[rank_].scope
	var kinds: Array = j.people.keys().filter(func(k):
		var q: Dictionary = j.people[k]
		if j.people.has(d.get("only", "")): return k == d.only
		return int(q.get("seats", 1)) < int(d.seats) and rank_ >= int(q.get("rank", 0)) and q.get("scope", may).any(func(v): return v in may))
	var kind: String = _pick(kinds, func(k): return float(j.people[k].weight), dice)
	var reg := {}
	if int(d.rides) >= 3 and dice.randf() < 0.14: # somebody they know, or will know
		var l2: Array = j.regulars.filter(func(r): return r.kind in kinds and int(d.regs.get(r.id, 0)) < r.rides.size())
		if not l2.is_empty(): reg = l2[dice.randi() % l2.size()]
	if not reg.is_empty(): kind = reg.kind
	var q: Dictionary = j.people[kind]
	var stay: bool = not q.has("to") # all of it happens in one place
	var scopes: Array = q.get("scope", may).filter(func(v): return v in may)
	if scopes.is_empty(): scopes = ["local"]
	var sc: String = _pick(scopes, func(v): return {"local": 6.0, "near": 3.0, "far": 2.0}[v], dice)
	var from := {}
	if d.get("first", "") != "" and not q.has("from"): from = station() if d.first == "station" else stop(Quests.place(d.first))
	elif here == "meridian" and not q.has("from") and dice.randf() < 0.6: from = station()
	else:
		var w := "earth" if here == "meridian" else here
		if stay and sc != "local": # the way there is the flight, so it may be far
			var far_ := HOME.keys().filter(func(v): return v != "meridian" and scope(here, v) == sc)
			if far_: w = far_[dice.randi() % far_.size()]
		var l := served(w).filter(func(p): return fits(j, p, q.get("from", STOPS)))
		if l.is_empty(): l = served(w)
		if w == here:
			var far := {}
			for p in l: far[p.id] = Vector2(Space.wrap_dx(Data.planets[me.b], p.x - me.x), p.z - me.z).length()
			l.sort_custom(func(a, b): return far[a.id] < far[b.id])
			l = l.slice(0, 7)
		from = _dry(l, dice)
	var to := from.duplicate() if stay else _to(j, q, sc, from, dice)
	var who := someone(j, world_of(from), kind, dice) if reg.is_empty() else {"kind": kind, "species": int(reg.species), "gender": int(reg.gender), "name": reg.name, "reg": reg.id, "seed": hash(reg.id) % 100000}
	var trip := {"who": who, "from": from, "to": to, "side": "from", "hold": {}, "state": "go", "comfort": 100.0, "load": q.get("load", j.get("load", "person"))}
	if stay:
		trip.stay = true
		trip.way = scope(here, world_of(from))
	if trip.load == "cargo" and not stay: to.who = someone(j, world_of(to), kind, dice)
	if q.has("stops"):
		trip.more = []
		var been := [from.place, to.place]
		for i in dice.randi_range(int(q.stops[0]), int(q.stops[1])) - 1:
			var last: Dictionary = trip.more[-1] if trip.more else to
			var st := goal(j, q.to, world_of(to), last, dice.randf_range(3000, 16000), dice, last.place)
			if st.is_empty() or st.place in been: continue
			been.append(st.place)
			st.who = someone(j, world_of(st), kind, dice)
			trip.more.append(st)
		trip.all = trip.more.size() + 1
	for side in q.get("work", {}): if trip[side].place != "station": # at Meridian people walk to the pad by themselves, and the clinic fetches them there
		trip[side].work = _pieces(j, q.work[side], trip, dice)
	if q.has("crates"): # they are carried aboard, and at each stop to the door
		var sum := 0
		for st in [to] + trip.get("more", []):
			var c := dice.randi_range(int(q.crates[0]), int(q.crates[1]))
			sum += c
			if st.place != "station": st.work = range(c).map(func(_i): return {"kind": "drop-" + q.thing, "name": st.who.name, "at": 0, "steps": [{"put": q.thing}]})
		if from.place != "station": from.work = range(sum).map(func(_i): return {"kind": "load-" + q.thing, "name": thing(q.thing).capitalize(), "at": 0, "steps": [{"take": q.thing}]})
		trip.crates = sum
	var lines: Array = q.text if reg.is_empty() else [reg.rides[int(d.regs.get(reg.id, 0))].text]
	trip.text = str(lines[dice.randi() % lines.size()]).format({"to": to.name, "from": from.name})
	if not reg.is_empty(): trip.extra = float(reg.rides[int(d.regs.get(reg.id, 0))].get("pay", 0.0))
	price(j, trip, rank_)
	return trip

## Pieces of work for a stop: the first "main" of the set, the rest is drawn. A step with "one" is one of several, such as what is wrong.
static func _pieces(j: Dictionary, d: Dictionary, trip: Dictionary, dice: RandomNumberGenerator) -> Array:
	var rest_: Array = d.set.duplicate()
	var list: Array = rest_.slice(0, int(d.get("main", 0)))
	rest_ = rest_.slice(list.size())
	var n := maxi(list.size(), dice.randi_range(int(d.count[0]), int(d.count[1])))
	while list.size() < n and rest_: list.append(rest_.pop_at(dice.randi() % rest_.size()))
	var out := []
	for o in list:
		var steps := []
		for p in o.steps:
			var v: Dictionary = p
			if p.has("one"):
				v = j.kits[p.one][dice.randi() % j.kits[p.one].size()]
			steps.append(v)
		var w := {"kind": o.kind, "name": o.name, "at": 0, "steps": steps}
		if d.get("find", false): w.find = true
		if o.kind == "patient": # somebody who lives there; the first is who called
			w.who = trip.who if out.is_empty() and trip.load == "person" and not trip.get("stay", false) else someone(j, world_of(trip.from), trip.who.kind, dice)
			w.name = w.who.name
		elif o.kind == "drop-stretcher": # who takes them in
			w.who = someone(j, world_of(trip.to), trip.who.kind, dice)
			w.who.kind = "doctor"
		out.append(w)
	return out

## A person who lives on that world.
static func someone(j: Dictionary, w: String, kind: String, dice: RandomNumberGenerator) -> Dictionary:
	var folk: Array = book.folk.get(w, [1, 1, 1, 1, 1, 1])
	var who := {"kind": kind, "seed": dice.randi() % 100000}
	who.species = _pick(range(folk.size()), func(i): return float(folk[i]), dice)
	who.gender = dice.randi() % 2
	var names: Array = j.get("names", book.names)[who.species]
	who.name = names[dice.randi() % names.size()]
	return who

## Fills in what it pays and how long there is for the bonus.
static func price(j: Dictionary, t: Dictionary, rank_: int) -> void:
	var q: Dictionary = j.people.get(t.who.kind, {})
	var steps := 0
	for o in all_work(t): steps += o.steps.size() + (1 if o.get("find", false) else 0)
	var pay: float = float(j.pay.start) + {"local": 0.0, "near": j.pay.near, "far": j.pay.system}[t.get("way", "local")] * 0.8 if t.get("stay", false) else fare(j, t.from, t.to)
	var sec := 0.0 if t.get("stay", false) else seconds(t.from, t.to) * 2.0
	pay += float(j.pay.get("work", 0.0)) * steps
	var last: Dictionary = t.to
	for st in t.get("more", []):
		pay += (fare(j, last, st) - float(j.pay.start)) * 0.5 + float(j.pay.get("stop", 0.0))
		sec += seconds(last, st) * 1.6
		last = st
	t.pay = roundf(pay * float(q.get("pay", 1.0)) * float(j.ranks[rank_].pay))
	t.limit = roundf((sec + 30.0 * steps) * float(q.get("hurry", 1.0)) / 15.0) * 15.0
	t.left = t.limit
	t.bonus = float(q.get("bonus", j.pay.bonus))

static func _to(j: Dictionary, q: Dictionary, sc: String, from: Dictionary, dice: RandomNumberGenerator) -> Dictionary:
	var w := world_of(from)
	var l: Array = HOME.keys().filter(func(v): return scope(w, v) == sc and (v != w or v != "meridian"))
	if q.has("stops") or q.has("work") and q.get("load", j.get("load", "person")) != "person": l.erase("meridian") # nothing to do on foot there, and only one stop
	var to_world: String = w
	if sc == "local" and w != "meridian" and dice.randf() > 0.15: to_world = w
	elif not l.is_empty(): to_world = l[dice.randi() % l.size()]
	return goal(j, q.to, to_world, from, dice.randf_range(5000, 45000), dice)

static func _pick(l: Array, weight: Callable, dice: RandomNumberGenerator) -> Variant:
	var sum := 0.0
	for v in l: sum += weight.call(v)
	var k := dice.randf() * sum
	for v in l:
		k -= weight.call(v)
		if k < 0.0: return v
	return l[-1]

# ------------------------------------------------------------------ what is paid
## {"pay", "bonus", "tip", "extra"} at the end of a ride, in credits.
static func bill(j: Dictionary, t: Dictionary) -> Dictionary:
	return {"pay": t.pay, "bonus": roundf(t.pay * t.bonus) if t.left > 0.0 else 0.0, "tip": roundf(t.pay * float(j.pay.tip) * clampf(t.comfort, 0.0, 120.0) / 100.0), "extra": roundf(t.pay * t.get("extra", 0.0))}

## Can this happen on this ride? Those with a "where" are chosen by where the taxi is, see part_jobs.gd.
static func event_fits(e: Dictionary, t: Dictionary, heard: Array) -> bool:
	if e.has("where") or e.id in heard: return false
	if e.has("kinds") and t.who.kind not in e.kinds: return false
	return not (t.who.kind == "urgent" and e.answers.any(func(a): return a.has("hurry") or a.has("clock")))
