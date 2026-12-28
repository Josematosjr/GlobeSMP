extends ServerPart
## Professions: offices of Meridian where a player signs on for a shift, the vehicle they borrow for it, and one job after
## the other until it goes back. The rules and data are in scripts/jobs.gd; the first profession is the taxi.
##
## The player's own ship is never touched: it stays where it is, and G calls it again after the shift. The borrowed one is
## an ordinary ship with "lent": "jobs". Nobody else can take it, it carries no weapons and no cargo, it can't be packed or
## changed, and it is gone when the shift ends. Whoever loses the connection finds the shift, the taxi and the passenger
## as they were; after half an hour the shift ends by itself.
##
## A trip: {"who", "from", "to": stops, "state", "pay", "limit", "left", "bonus", "comfort", "text"}. States: "go" (on the
## way to the passenger), "board", "ride", "off". A stop: {"place", "name", "b", "x", "z"} and, once somebody was near it,
## "at": where to land, "man": where the passenger waits.
## With more than one stop: "more", the stops still to come, "all" how many there are, and each stop's "who" receives it.
## With work by hand: a stop's "work", a list of {"kind": its shape, "name", "steps", "at": which step, "x", "y", "z", "yaw"},
## and the state "work" while it is done. A step: {"do": a small task, "need": what has to be in the hands for it}, {"take"}:
## a thing that goes to the ship, {"put"}: one that comes from it. "side" says which stop it is now, "hold" what the player
## carries: {"thing", "n": the piece it was taken from, -1 from the ship}. "find": nobody knows where until they are close.
## "stay": there is nowhere to go afterwards. The places to work at are things of part_spots.gd which only this player sees.

const SPOTS := preload("res://scripts/server/part_spots.gd")
const NEAR := 9.0 ## blocks from the counter
const REACH := 34.0 ## a taxi that stands this close to its stop is there
const SHOW := 1400.0 ## from here on the land around a stop is looked at
const ASK := 28.0 ## seconds a request can be answered
const UNSEEN := 95.0 ## and how long it waits to be seen at all, a little more than the alerts do
const NPC := "meridian" ## in `fares`: one of Meridian's own drivers comes, see part_ride.gd
const STEP_OUT := 90.0 ## seconds a player who rides along may stay outside before the ride is over
const LOST := 150.0 ## and how long their seat is kept when they lose the connection
const SITE := 58.0 ## blocks around a stop that are looked at before anything is put there
const MANY := 8 ## pieces of work at one stop, at most
const FOUND := 5.5 ## blocks: the scanner has it
const QUICK := 1.2 ## seconds: nobody does a piece of work faster

var desks := {} ## office id -> {"b", "pos", "yaw", "stand"}
var stands := {} ## office id -> the stop where it is put up
var out := {} ## ids of vehicles that are lent
var rest := {} ## player id -> seconds until the next request
var asks := {} ## player id -> the trip they are asked about, and "until"
var moments := {} ## player id -> the event they are asked about
var loads := {} ## "player or office" -> {"cols", "since", "turn"}: land that is on its way
var fares := {} ## player id -> their own call for a taxi: {"to", "pay", "send": when Meridian sends a driver, "driver", "out"}
var hands := {} ## player id -> [which piece of work they are at, since when]
var bumped := {} ## player id -> when they last hit something
var still := {} ## vehicle id -> where it was half a second ago, near its stop
var only := "" ## admins may ask for one kind of job
var acc := 0.0
var dice := RandomNumberGenerator.new()

func fresh() -> Dictionary: return {"points": {}, "rides": {}, "earned": 0, "day": 0, "today": 0.0, "regs": {}, "heard": [], "shift": {}}
func acts() -> Dictionary: return {"jobs_open": 0, "jobs_start": 3, "jobs_end": 1, "jobs_drop": 0, "jobs_bump": 1, "jobs_worked": 2, "jobs_take": 1, "jobs_hail": 1, "jobs_unhail": 0}

func start() -> void:
	Jobs.start()
	Jobs.height = func(b: int, x: float, z: float) -> float: return s.world(b).height(posmod(int(floor(x)), Data.planets[b].width), int(floor(z)))
	find_stands()
	for st in stands.values(): s.world(int(st.b)) # opening a world takes up to half a second: now, not when somebody joins
	dice.randomize()
	var now := int(Time.get_unix_time_from_system())
	for id in s.ships.keys():
		var q: Dictionary = s.ships[id]
		if q.get("lent", "") != Jobs.LENT: continue
		if now - int(q.get("seen", now)) > int(Jobs.book.away): _remove(id)
		else: out[id] = true

## An office far from any town has no place in a world where somebody had built there before it came.
func find_stands() -> void:
	stands.clear()
	for o in Jobs.book.offices:
		var st := {} if o.has("at") else _stand(o)
		if not st.is_empty(): stands[o.id] = st

func shift(p: Dictionary) -> Dictionary: return mine(p).shift
func on(p: Dictionary) -> bool: return not mine(p).shift.is_empty()
func job(p: Dictionary) -> Dictionary: return Jobs.of(mine(p).shift.get("job", ""))
func _points(p: Dictionary, id: String) -> float: return float(mine(p).points.get(id, 0.0))
func _word_of(p: Dictionary, id: String) -> String: return Jobs.word(job(p), id)
func _say(p: Dictionary, text: String, color := "#ffd27a") -> void: s.tell(p, text, color)
func _no(p: Dictionary, text: String) -> void:
	_say(p, text)
	s.send(p, "jobs_no", text)

# ------------------------------------------------------------------ offices
## Offices stand on level ground at the edge of their town. The place is looked for when the first player comes near.
func _offices() -> void:
	for o in Jobs.book.offices:
		if desks.has(o.id) or not Jobs.open(o): continue
		if o.has("at"):
			_open(o, Data.planet_index[o.world], o.at.slice(0, 3), float(o.at[3]), [])
			continue
		var st: Dictionary = stands.get(o.id, {})
		if st.is_empty(): continue
		if not s.players.values().any(func(p): return p.ready and p.started and p.b == st.b and p.pos[1] < 700 and _flat(p.b, p.pos, st) < 700.0): continue
		if not _land("office:" + o.id, st, 50.0): continue
		settle_office(o, st)

## Around here an office is put up: in its own building, beside its town, or where the data says so. {} when it has no place at all.
func _stand(o: Dictionary) -> Dictionary:
	var house := _house(o)
	if not house.is_empty(): return {"place": o.get("place", o.building), "name": o.name, "b": Data.planet_index[house.planet], "x": float(house.x), "z": float(house.z)}
	if not o.has("place"): return {}
	var st := Jobs.stop(Quests.place(o.place))
	if o.has("spot"): st.merge({"x": float(o.spot[0]), "z": float(o.spot[1])}, true)
	return st

## Where the offices stand, for the marks that lead there: {id: [x, y, z]}. Until somebody was near one, about there.
func _desks() -> Dictionary:
	var d := {}
	for o in Jobs.book.offices:
		if not Jobs.open(o): continue
		if desks.has(o.id): d[o.id] = desks[o.id].pos
		elif stands.has(o.id): d[o.id] = [stands[o.id].x, maxf(Space.SEA, s.world(int(stands[o.id].b)).height(int(stands[o.id].x), int(stands[o.id].z))) + 1.0, stands[o.id].z]
	return d

## The building an office was made for, {} when it has none or a player had built there first.
func _house(o: Dictionary) -> Dictionary: return Quests.place(o.building) if o.has("building") and not Data.places_off.has(o.building) else {}

## A spot in that building: [dx, dy, dz] in blocks from the lowest corner of its first piece, turned like the place is.
func _within(o: Dictionary, st: Dictionary, d: Array) -> Array:
	var house := _house(o)
	for q in s.world(st.b).places():
		if q.id != house.id: continue
		var c: Dictionary = house.pieces[0]
		var at := Vector2(float(c.get("dx", 0)) + d[0], float(c.get("dz", 0)) + d[2])
		at = [at, Vector2(-at.y, at.x), -at, Vector2(at.y, -at.x)][int(house.get("turn", 0)) & 3]
		return [fposmod(q.x + at.x + 0.5, Data.planets[st.b].width), float(q.pieces[0]) + d[1], q.z + at.y + 0.5]
	return []

func settle_office(o: Dictionary, st: Dictionary) -> void:
	var pl: Dictionary = Data.planets[st.b]
	var w: GlobeWorld = s.world(st.b)
	if o.has("desk") and not _house(o).is_empty():
		var at_ := _within(o, st, o.desk)
		if not at_.is_empty(): return _open(o, st.b, at_, float(o.desk[3]) - int(_house(o).get("turn", 0)) * PI / 2, _within(o, st, o.park))
	var big: String = "taxi_liner"
	var stand: Array = Ships.find_spot(w, pl, st.x, st.z, big, 0.0, 40.0)
	if stand.is_empty(): stand = s.yard._any_spot(st.b, st.x, st.z, big, "")
	var r := Ships.radius(big)
	var at: Array = Ships.find_spot(w, pl, stand[0], stand[2], "ship_wren", r + 6.0, r + 22.0, 0.0, [[stand[0], stand[2], r]])
	if at.is_empty(): at = [fposmod(stand[0] + r + 5.0, pl.width), s.ground(st.b, stand[0] + r + 5.0, stand[2]), stand[2]]
	_open(o, st.b, at, atan2(Space.wrap_dx(pl, stand[0] - at[0]), stand[2] - at[2]), stand)

func _open(o: Dictionary, b: int, at: Array, yaw: float, stand: Array) -> void:
	desks[o.id] = {"b": b, "pos": at, "yaw": yaw, "stand": stand}
	s.part("spots").add({"id": "office:" + o.id, "kind": o.get("look", "office"), "from": name, "b": b, "x": at[0], "y": at[1], "z": at[2], "yaw": yaw, "name": o.name, "hint": "Sign on for a shift", "see": 260, "reach": NEAR - 3.0})
	for p in s.players.values(): if p.ready: s.send(p, "jobs_desks", _desks()) # now it is known exactly

func spot(p: Dictionary, o: Dictionary) -> void:
	if o.id.begins_with("office:"): show(p, o.id.get_slice(":", 1))
	elif o.id.begins_with("hatch:"): at_hatch(p)
	else: at_work(p, int(o.n))

func at_desk(p: Dictionary, id: String) -> bool:
	return desks.has(id) and p.veh == "" and p.b == desks[id].b and _far(p.b, p.pos, desks[id].pos) < NEAR

## What the counter's screen needs.
func show(p: Dictionary, id: String) -> void: s.send(p, "jobs_office", id)

# ------------------------------------------------------------------ where things are
func _far(b: int, a: Array, c: Array) -> float: return Vector3(Space.wrap_dx(Data.planets[b], a[0] - c[0]), a[1] - c[1], a[2] - c[2]).length() if b >= 0 else Space.dist(a, c)
func _flat(b: int, a: Array, st: Dictionary) -> float: return Vector2(Space.wrap_dx(Data.planets[b], a[0] - st.x), a[2] - st.z).length()

## Asks for the land around a stop, off the main thread. True when it is there.
func _land(key: String, st: Dictionary, r: float) -> bool:
	var w: GlobeWorld = s.world(st.b)
	var cols := []
	for cz in range(int(floor(st.z - r)) >> 5, (int(floor(st.z + r)) >> 5) + 1): for cx in range(int(floor(st.x - r)) >> 5, (int(floor(st.x + r)) >> 5) + 1): cols.append(Vector2i(cx, cz))
	if cols.all(func(c): return c.y < 0 or c.y >= int(Data.planets[st.b].depth) >> 5 or w.is_loaded(posmod(c.x << 5, Data.planets[st.b].width), c.y << 5)):
		loads.erase(key)
		return true
	if s.time > float(loads.get(key, -1.0)):
		loads[key] = s.time + 6.0
		s.hold_land(st.b, cols, 12.0)
	return false

## Finds where to land at a stop and where the passenger stands.
func find_stand(st: Dictionary, item: String) -> void:
	var b := int(st.b)
	var pl: Dictionary = Data.planets[b]
	var w: GlobeWorld = s.world(b)
	var at: Array = Ships.find_spot(w, pl, st.x, st.z, item, 0.0, 48.0, 0.0, s.yard.others(b))
	if at.is_empty(): at = s.yard._any_spot(b, st.x, st.z, item, "")
	st.at = at
	st.man = at.duplicate()
	var r := Ships.radius(item) + 3.0
	var turn := atan2(Space.wrap_dx(pl, Quests.place(st.get("place", "")).get("x", at[0] + 1.0) - at[0]), Quests.place(st.get("place", "")).get("z", at[2]) - at[2])
	for i in 16: # towards the place if there is room
		var a := turn + ceili(i / 2.0) * (1 if i % 2 else -1) * 0.4
		var x := fposmod(at[0] + sin(a) * r, pl.width)
		var z: float = at[2] + cos(a) * r
		w.ensure(int(floor(x)) >> 5, int(floor(z)) >> 5)
		var y := Ships.floor_at(w, pl, int(floor(x)), int(floor(z)))
		if absf(y - at[1]) < 1.6 and w.get_block(int(floor(x)), int(y), int(floor(z))) == 0:
			st.man = [floorf(x) + 0.5, y, floorf(z) + 0.5]
			break

func _look(p: Dictionary, st: Dictionary, item: String) -> void:
	if st.has("at") or st.place == "station" or p.b != int(st.b) or _flat(p.b, p.pos, st) > SHOW: return
	if not _land(p.id, st, SITE): return
	find_stand(st, item)
	var t: Dictionary = shift(p).trip
	if st.has("work"): _place(p, t, st, item)
	p.dirty = true
	tell(p)

# ------------------------------------------------------------------ work by hand
## Finds level ground for each piece of work: things to carry stand together where somebody waits, the rest all around the ship,
## and what has to be found is further out.
func _place(p: Dictionary, t: Dictionary, st: Dictionary, item: String) -> void:
	_tidy(p)
	var b := int(st.b)
	var w: GlobeWorld = s.world(b)
	var pl: Dictionary = Data.planets[b]
	var near := Ships.radius(item) + 3.0
	var used := [[st.at[0], st.at[2], near], [st.man[0], st.man[2], 1.3 if t.load == "cargo" else 2.5]]
	var turn := dice.randf() * TAU
	var n: int = st.work.size()
	for i in n:
		var o: Dictionary = st.work[i]
		var close: bool = o.kind.contains("-") or i == 0 and o.has("who") and st == t.from and not t.get("stay", false)
		var best := []
		var least := INF
		for k in (40 if close else 14):
			var a := turn + (i + (k % 5) * 0.19) * TAU / n
			var far := near + 3.0 + dice.randf_range(0.0, 14.0)
			var at := []
			if o.get("find", false): far = dice.randf_range(26.0, SITE - 8.0)
			if close: # one beside the other
				var x: float = st.man[0] + cos(k * 2.4 + turn) * (1.7 + k * 0.12)
				var z: float = st.man[2] + sin(k * 2.4 + turn) * (1.7 + k * 0.12)
				var y := Ships.floor_at(w, pl, int(floor(x)), int(floor(z)))
				if w.get_block(int(floor(x)), int(y), int(floor(z))) == 0: at = [fposmod(floorf(x) + 0.5, pl.width), y, floorf(z) + 0.5, absf(y - st.man[1]) * 6.0]
			else: at = SPOTS.level(w, b, st.at[0] + sin(a) * far, st.at[2] + cos(a) * far, k)
			if at.is_empty() or used.any(func(u): return Vector2(Space.wrap_dx(pl, at[0] - u[0]), at[2] - u[1]).length() < u[2] - (1.6 if close and u[2] == near else 0.0)): continue
			var bad: float = float(at[3]) + absf(at[1] - st.at[1]) * (0.0 if close or o.get("find", false) else 1.5)
			if bad < least:
				least = bad
				best = at
			if bad < (1.0 if close else 8.0): break
		if best.is_empty(): best = [fposmod(st.at[0] + sin(turn + i * TAU / n) * (near + 3.0), pl.width), 0.0, clampf(st.at[2] + cos(turn + i * TAU / n) * (near + 3.0), 2.0, pl.depth - 2.0)]
		if best[1] == 0.0: best[1] = Ships.floor_at(w, pl, int(floor(best[0])), int(floor(best[2])), st.at[1] + 8.0)
		used.append([best[0], best[2], 1.3 if close and o.kind.contains("-") else 5.0])
		o.merge({"x": best[0], "y": best[1], "z": best[2], "yaw": atan2(Space.wrap_dx(pl, st.at[0] - best[0]), st.at[2] - best[2])}, true)
	_show(p, t)

func _spot(p: Dictionary, i: int) -> String: return "work:%s:%d" % [p.id, i]
## Everything there is to see and to do at this stop, as the player can use it right now.
func _show(p: Dictionary, t: Dictionary) -> void:
	var list := Jobs.work(t) if t.state != "ride" else (t.to.get("work", []) as Array)
	if list.is_empty() or not list[0].has("x"): return
	var st: Dictionary = t.to if t.state == "ride" else Jobs.now_at(t)
	var hold: Dictionary = t.hold
	for i in list.size():
		var o: Dictionary = list[i]
		var gone: bool = hold.get("n", -1) == i or Jobs.done(o) and o.steps[-1].has("take") or o.get("find", false) and not o.get("found", false)
		var hint := ""
		if t.state == "work" and not Jobs.done(o):
			var want := Jobs.wants(o)
			var step := Jobs.step(o)
			if want and hold.get("thing", "") != want: hint = _missing(p, step) if step.has("need") else ""
			elif step.has("take"): hint = "" if hold else ("Lift onto stretcher" if step.take == "stretcher" else "Pick up " + Jobs.thing(step.take))
			elif step.has("put"): hint = "Set down " + Jobs.thing(step.put) if step.put != "stretcher" else "Hand over"
			elif not hold or step.has("need"): hint = ("Examine" if step.do == "exam" else "Treat") if o.kind == "patient" else step.hint
		_put(p, _spot(p, i), "" if gone else "job:%s:%d" % [o.kind, 1 if Jobs.done(o) else 0], hint, {"n": i, "b": int(st.b), "x": o.x, "y": o.y, "z": o.z, "yaw": o.yaw, "name": o.name, "see": 170, "reach": 3.4 if o.kind.contains("-") else 4.2})
	_hatch(p, t)

## What a machine still lacks, in words.
func _missing(p: Dictionary, step: Dictionary) -> String:
	var hold: Dictionary = shift(p).trip.hold
	return "Needs new " + Jobs.thing(step.need) if hold.is_empty() else "Try " + Jobs.thing(hold.thing)

## Shows, changes or takes away one of these spots.
func _put(p: Dictionary, id: String, kind: String, hint: String, d: Dictionary) -> void:
	var q: ServerPart = s.part("spots")
	var it: Dictionary = q.things.get(id, {})
	if kind == "": return q.drop(id)
	if not it.is_empty() and it.kind == kind and it.get("hint", "") == hint and it.x == fposmod(d.x, Data.planets[d.b].width) and it.z == d.z: return
	if it.is_empty() or it.x != fposmod(d.x, Data.planets[d.b].width) or it.z != d.z: it = q.add({"id": id, "from": name, "to": p.id}.merged(d))
	it.kind = kind
	if hint: it.hint = hint
	else: it.erase("hint")
	q.again(id)

## Behind the ship, or beside it where there is no room: things go in and out here.
func _hatch(p: Dictionary, t: Dictionary) -> void:
	var id: String = "hatch:" + p.id
	var ship: Dictionary = s.ships.get(shift(p).ship, {})
	var lift: bool = Jobs.work(t).any(func(o): return o.steps.any(func(v): return v.has("take") or v.has("put") or v.has("need")))
	if t.state != "work" or not lift or ship.is_empty() or ship.b != int(Jobs.now_at(t).b): return _put(p, id, "", "", {})
	var pl: Dictionary = Data.planets[ship.b]
	var w: GlobeWorld = s.world(ship.b)
	var turn := Basis(Quaternion(ship.q[0], ship.q[1], ship.q[2], ship.q[3])).get_euler().y
	var sp := Ships.spec(shift(p).item)
	var best := []
	for d in [Vector3(0, 0, sp.long + 1.2), Vector3(sp.half + 1.2, 0, 0), Vector3(-sp.half - 1.2, 0, 0), Vector3(0, 0, -sp.long - 1.2)]:
		var v: Vector3 = Basis(Vector3.UP, turn) * d
		var x := fposmod(ship.pos[0] + v.x, pl.width)
		var z: float = ship.pos[2] + v.z
		var y := Ships.floor_at(w, pl, int(floor(x)), int(floor(z)), ship.pos[1] + 2.0)
		if best.is_empty(): best = [x, ship.pos[1], z, atan2(v.x, v.z)]
		var man: Array = Jobs.now_at(t).get("man", [])
		if man and Vector2(Space.wrap_dx(pl, man[0] - x), man[2] - z).length() < 6.0: continue # a few steps are part of it
		if absf(y - ship.pos[1]) < 1.6:
			best = [x, y, z, atan2(v.x, v.z)]
			break
	var hint := ""
	if t.hold: hint = ("Load " if int(t.hold.n) >= 0 else "Put back ") + Jobs.thing(t.hold.thing)
	else:
		var l := _wanted(p, t)
		if not l.is_empty(): hint = "Choose a part" if _rack(p, t).size() > 1 else "Take out " + Jobs.thing(l[0])
	_put(p, id, "job:hatch:%d" % (1 if hint else 0), hint, {"b": ship.b, "x": best[0], "y": best[1], "z": best[2], "yaw": best[3], "name": Data.item_name(shift(p).item), "see": 120, "reach": 3.4})

## What is needed from the ship now.
func _wanted(p: Dictionary, t: Dictionary) -> Array: return Jobs.work(t).map(func(o): return Jobs.wants(o)).filter(func(v): return v != "") if on(p) else []
## What one can choose from there: a mechanic has all parts with them, others only what is asked for.
func _rack(p: Dictionary, t: Dictionary) -> Array:
	var l := _wanted(p, t)
	var out_: Array = job(p).get("parts", []).duplicate() if l.any(func(v): return v in job(p).get("parts", [])) else []
	for v in l: if v not in out_: out_.append(v)
	return out_

func _tidy(p: Dictionary) -> void:
	hands.erase(p.id)
	for i in MANY: s.part("spots").drop(_spot(p, i))
	s.part("spots").drop("hatch:" + p.id)

func _at_work(p: Dictionary, t: Dictionary) -> void:
	t.hold = {}
	_turn(p, t, "work")
	_show(p, t)

## May they do something with their hands here and now? The trip, or {}.
func _busy(p: Dictionary) -> Dictionary:
	if not on(p) or p.veh != "": return {}
	var t: Dictionary = shift(p).trip
	return t if t and t.state == "work" else {}

func _change(p: Dictionary, t: Dictionary) -> void:
	p.dirty = true
	_show(p, t)
	tell(p)

## The player stands at one of them: they pick it up, set something down, or their screen shows what to do.
func at_work(p: Dictionary, i: int) -> void:
	var t := _busy(p)
	if t.is_empty() or i >= Jobs.work(t).size() or Jobs.done(Jobs.work(t)[i]): return
	var o: Dictionary = Jobs.work(t)[i]
	var step := Jobs.step(o)
	var want := Jobs.wants(o)
	if step.has("take"):
		if t.hold: return _say(p, "Your hands are full.")
		t.hold = {"thing": step.take, "n": i}
		return _change(p, t)
	if want and t.hold.get("thing", "") != want:
		if t.hold and step.has("need"): # the wrong part: it costs a little
			t.comfort = maxf(0.0, t.comfort - 5.0)
			return _say(p, "The %s doesn't fit. %s" % [Jobs.thing(t.hold.thing), step.say])
		return _say(p, "Fetch the %s from the %s." % [Jobs.thing(want), _word_of(p, "car")] if not step.has("need") else step.say)
	if step.has("put"):
		t.hold = {}
		return _on(p, t, o)
	hands[p.id] = [i, s.time]
	s.send(p, "jobs_work", i)

## At the hatch of their ship: in with it, or out with it.
func at_hatch(p: Dictionary) -> void:
	var t := _busy(p)
	if t.is_empty(): return
	if t.hold:
		var n := int(t.hold.n)
		t.hold = {}
		if n >= 0: _on(p, t, Jobs.work(t)[n])
		else: _change(p, t)
		return
	var l := _rack(p, t)
	if l.size() > 1: s.send(p, "jobs_rack", l)
	elif not l.is_empty(): take(p, l[0])

func take(p: Dictionary, what: String) -> void:
	var t := _busy(p)
	if t.is_empty() or t.hold or what not in _rack(p, t): return
	var it: Dictionary = s.part("spots").things.get("hatch:" + p.id, {})
	if it.is_empty() or not s.part("spots").reach(p, it): return
	t.hold = {"thing": what, "n": -1}
	_change(p, t)

## They say it is done. slips: how often they went wrong.
func worked(p: Dictionary, i: int, slips: int) -> void:
	var t := _busy(p)
	if t.is_empty() or not hands.has(p.id) or hands[p.id][0] != i or s.time - hands[p.id][1] < QUICK or i >= Jobs.work(t).size() or Jobs.done(Jobs.work(t)[i]): return
	var it: Dictionary = s.part("spots").things.get(_spot(p, i), {})
	if it.is_empty() or not s.part("spots").reach(p, it): return
	var o: Dictionary = Jobs.work(t)[i]
	if Jobs.step(o).has("need"):
		if t.hold.get("thing", "") != Jobs.step(o).need: return
		t.hold = {}
	hands.erase(p.id)
	t.comfort = maxf(0.0, t.comfort - clampi(slips, 0, 5) * 5.0)
	_on(p, t, o)

## One step of a piece of work is done. When all of it is, the trip goes on.
func _on(p: Dictionary, t: Dictionary, o: Dictionary) -> void:
	o.at = int(o.at) + 1
	_change(p, t)
	if not Jobs.work(t).all(func(q): return Jobs.done(q)): return
	if t.get("stay", false):
		t.to = t.from
		t.side = "to"
		return _turn(p, t, "off", float(job(p).off))
	_turn(p, t, "board" if t.side == "from" else "off", 1.5)

## Twice a second while they work: what the scanner has found, and whether they got in with something in their hands.
func _watch(p: Dictionary, t: Dictionary, ship: Dictionary) -> void:
	var news := false
	for o in Jobs.work(t): if o.get("find", false) and not o.get("found", false) and o.has("x") and p.veh == "" and p.b == int(Jobs.now_at(t).b) and _far(p.b, p.pos, [o.x, o.y, o.z]) < FOUND:
		o.found = true
		news = true
		s.send(p, "jobs_found", o.name)
	if t.hold and p.veh != "":
		var n := int(t.hold.n)
		t.hold = {}
		if n >= 0 and p.veh == ship.id: return _on(p, t, Jobs.work(t)[n]) # they took it with them
		news = true
	if news: _change(p, t)
	else: _hatch(p, t) # the ship may have moved

## Does the vehicle stand at its stop?
func there(ship: Dictionary, st: Dictionary) -> bool:
	if ship.b != int(st.b) or s.yard.busy(ship.id): return false
	if st.place == "station": return ship.get("stored", false) or int(ship.get("pad", -1)) >= 0 and ship.pilot == 0 and Space.dist(ship.pos, Station.pad(int(ship.pad)).pos) < 1.0
	if not st.has("at") or _flat(ship.b, ship.pos, {"x": st.at[0], "z": st.at[2]}) > REACH or absf(ship.pos[1] - st.at[1]) > 14.0: return false
	var was: Array = still.get(ship.id, [])
	still[ship.id] = ship.pos.duplicate()
	if was.is_empty() or Space.dist(was, ship.pos) > 0.3: return false # it moves
	s.yard.load_near(ship.b, ship.pos[0], ship.pos[2], 1.0)
	return ship.pos[1] - Ships.floor_at(s.world(ship.b), Data.planets[ship.b], int(floor(ship.pos[0])), int(floor(ship.pos[2]))) < 3.5

# ------------------------------------------------------------------ requests of the player
func act(p: Dictionary, kind: String, a: Array) -> void:
	match kind:
		"jobs_open": tell(p)
		"jobs_start": if a[0] is String and a[1] is String and a[2] is String: begin(p, a[0], a[1], a[2])
		"jobs_end": if a[0] is String: end(p, a[0], a.size() > 1 and a[1] is bool and a[1])
		"jobs_drop": if on(p) and shift(p).trip: _drop(p, _word_of(p, "dropped"))
		"jobs_bump": if a[0] is int or a[0] is float: bump(p, float(a[0]))
		"jobs_worked": if (a[0] is int or a[0] is float) and (a[1] is int or a[1] is float): worked(p, int(a[0]), int(a[1]))
		"jobs_take": if a[0] is String: take(p, a[0])
		"jobs_hail": if a[0] is String: hail(p, a[0])
		"jobs_unhail": unhail(p, "You called the taxi off.")

## Signs on. `where` is the office, `item` the vehicle.
func begin(p: Dictionary, where: String, id: String, item: String) -> void:
	var j := Jobs.of(id)
	var o := Jobs.office(where)
	if j.is_empty() or o.is_empty() or j not in Jobs.offers(o) or not at_desk(p, where): return
	if on(p): return _no(p, "You are on a shift already.")
	if s.part("tutorial").learning(p): return _no(p, "Finish the tutorial first. The job will still be here.")
	for q in s.parts: if q.tied(p) != "": return _no(p, q.tied(p))
	if fares.has(p.id): return _no(p, "You are waiting for a taxi.")
	if Jobs.vehicles(j, _points(p, id)).all(func(v): return v.item != item): return _no(p, "This one is for drivers with more experience.")
	var d: Dictionary = desks[where]
	var ship := {"id": s.new_id(), "item": item, "owner": p.id, "owner_name": p.name, "lent": Jobs.LENT, "plate": "M-%03d" % dice.randi_range(1, 999), "b": d.b, "pos": [], "q": [0.0, 0.0, 0.0, 1.0], "cargo": [], "pilot": 0, "crew": [], "seen": int(Time.get_unix_time_from_system())}
	if d.stand.is_empty(): # in the hall of the station
		s.ships[ship.id] = ship
		ship.pos = d.pos.duplicate()
		s.station.store(ship)
	else:
		s.yard.load_near(d.b, d.stand[0], d.stand[2], 60.0)
		ship.pos = Ships.find_spot(s.world(d.b), Data.planets[d.b], d.stand[0], d.stand[2], item, 0.0, 45.0, 0.0, s.yard.others(d.b) + s.yard.people(d.b) + [[d.pos[0], d.pos[2], 5.0]], d.stand[1])
		if ship.pos.is_empty(): return _no(p, "There is no room for a ship here. Something stands in its place.")
		var q := Quaternion(Vector3.UP, d.yaw + PI / 2)
		ship.q = [q.x, q.y, q.z, q.w]
		s.ships[ship.id] = ship
		s.mark("ship", ship.id)
		s.broadcast("ship", ship)
	out[ship.id] = true
	mine(p).shift = {"job": id, "office": where, "ship": ship.id, "item": item, "own": p.ship, "rides": 0, "pay": 0, "idle": 0.0, "first": true, "trip": {}, "plate": ship.plate}
	p.ship = ship.id
	p.dirty = true
	rest[p.id] = float(j.first)
	s.did(p, "shift", id)
	_say(p, "Your shift has started. %s %s waits %s." % [Data.item_name(item), ship.plate, "in the hall. The way out is on the far side" if d.stand.is_empty() else "outside"], "#9ff0b0")
	tell(p)

## Ends a shift. At an office the vehicle is handed over and there is something extra; anywhere else Meridian fetches it.
func end(p: Dictionary, where: String, home := false) -> void:
	if not on(p): return
	var sh := shift(p)
	var ship: Dictionary = s.ships.get(sh.ship, {})
	if p.veh != "": return _no(p, "Land and get out first.")
	if not ship.is_empty() and (ship.pilot != 0 or not ship.crew.is_empty()): return _no(p, "Somebody is still aboard.")
	if sh.trip and sh.trip.state in ["ride", "off"]: return _no(p, "Finish this %s first." % Jobs.word(job(p), "one"))
	var back: bool = at_desk(p, where) and (ship.is_empty() or ship.b == p.b and (desks[where].stand.is_empty() or _far(p.b, ship.pos, p.pos) < 150.0))
	var more := 0
	if back: more = Jobs.back(sh)
	else: more = -mini(int(Jobs.book.fetch), maxi(0, s.purse(p.id)))
	if more > 0: s.pay("globe", p.id, more, "shift")
	elif more < 0: s.pay(p.id, "globe", -more, "shift")
	var from: Dictionary = desks.get(sh.office, {})
	_close(p, more, "")
	if home and back and not from.is_empty() and sh.office != where and s.parts.all(func(q): return q.tied(p) == ""): # the staff bus
		var at := [from.pos[0] + sin(from.yaw) * 4.0, from.pos[1], from.pos[2] + cos(from.yaw) * 4.0]
		if Data.planets[from.b].kind == "station": s.station.move(p, at, from.yaw)
		else: s.teleport(p, from.b, [fposmod(at[0], Data.planets[from.b].width), from.pos[1] if not _house(Jobs.office(sh.office)).is_empty() else s.ground(from.b, at[0], at[2]), at[2]])

## The shift is over, whatever the reason.
func _close(p: Dictionary, more: int, why: String) -> void:
	var m := mine(p)
	var sh: Dictionary = m.shift
	if sh.is_empty(): return
	if sh.trip: _forget(p, sh.trip)
	_tidy(p)
	m.shift = {}
	_remove(sh.ship)
	p.ship = sh.own if s.ships.has(sh.own) else ""
	p.dirty = true
	for q in [rest, asks, moments, loads]: q.erase(p.id)
	if p.ready:
		for id in ["jobs:offer", "jobs:event"]: s.part("news").drop(p, id)
		s.part("news").track(p, name, {})
		s.send(p, "jobs_done", {"job": sh.job, "rides": sh.rides, "pay": sh.pay, "more": more, "why": why})
		tell(p)

func _remove(id: String) -> void:
	out.erase(id)
	still.erase(id)
	if not s.ships.has(id): return
	s.pad_freed(id)
	s.ships.erase(id)
	s.mark("ship", id)
	s.broadcast("ship_gone", id)

# ------------------------------------------------------------------ twice a second
func slow(dt: float) -> void:
	acc += dt
	if acc >= 2.0:
		acc = 0.0
		if Jobs.book.on and desks.size() < Jobs.book.offices.size(): _offices()
		for id in out: _put_away(id)
		for id in fares.keys(): _fare(id)
	if out.is_empty(): return
	for id in out.keys():
		var p: Dictionary = s.by_id.get(s.ships[id].owner, {}) if s.ships.has(id) else {}
		if not p.is_empty() and p.ready and on(p): _run(p, shift(p), dt)

## Nobody here to fly it: it waits outside the world until its driver is back.
func _put_away(id: String) -> void:
	var ship: Dictionary = s.ships.get(id, {})
	if ship.is_empty() or s.by_id.has(ship.owner): return
	if ship.pilot != 0 or not ship.crew.is_empty() or ship.b == Aloft.AWAY or s.yard.busy(id): return
	ship.seen = int(Time.get_unix_time_from_system())
	s.yard.aloft.park(ship)
	s.broadcast("ship", ship)

func _run(p: Dictionary, sh: Dictionary, dt: float) -> void:
	var ship: Dictionary = s.ships[sh.ship]
	if p.ship != sh.ship: # they unpacked one of their own
		if p.ship != "": sh.own = p.ship
		p.ship = sh.ship
	if sh.trip: return _ride(p, sh, sh.trip, ship, dt)
	sh.idle += dt
	if sh.idle > float(Jobs.book.idle) and p.veh == "" and ship.pilot == 0 and ship.crew.is_empty():
		_say(p, "You haven't taken a request for a while, so Meridian has fetched the %s. Your shift is over." % _word_of(p, "car"))
		return _close(p, 0, "idle")
	if asks.has(p.id):
		if s.time < asks[p.id].until: return
		asks.erase(p.id)
		rest[p.id] = 6.0
	rest[p.id] = float(rest.get(p.id, 5.0)) - dt
	if rest[p.id] <= 0.0 and not s.part("calls").busy(p): offer(p, sh)

func offer(p: Dictionary, sh: Dictionary) -> void:
	var j := job(p)
	for id in fares: # another player waits for a taxi
		var f: Dictionary = fares[id]
		if j.id == "taxi" and f.driver == "" and not f.no.has(p.id) and _reaches(p, j, f):
			f.no[p.id] = true
			var q: Dictionary = s.by_id[id]
			return _ask(p, j, {"who": {"kind": "player", "name": q.name, "player": id}, "from": _by(q), "to": f.to, "side": "from", "hold": {}, "state": "go", "comfort": 100.0, "load": "person", "text": "I need a ride to %s." % f.to.name, "pay": float(f.pay), "limit": Jobs.seconds(_by(q), f.to) * 2.0, "left": Jobs.seconds(_by(q), f.to) * 2.0, "bonus": 0.0})
	var here := _by(p)
	var m := mine(p)
	var t := Jobs.request(j, {"points": _points(p, j.id), "seats": Data.item(sh.item).vehicle.seats, "b": here.b, "x": here.x, "z": here.z, "first": Jobs.office(sh.office).get("place", Jobs.office(sh.office).get("building", "station")) if sh.first else "", "regs": m.regs, "rides": int(m.rides.get(j.id, 0)), "only": only}, dice)
	_ask(p, j, t)

func _ask(p: Dictionary, j: Dictionary, t: Dictionary) -> void:
	asks[p.id] = {"trip": t, "until": s.time + UNSEEN} # it may stand in line behind other questions; the clock starts in saw()
	var far: String = {"local": "", "near": ", " + Data.planets[int(t.to.b)].name, "far": " (Interstellar)"}[Jobs.scope(Jobs.world_of(t.from), Jobs.world_of(t.to))]
	var kind := str(j.people.get(t.who.kind, {}).get("name", "Player"))
	var rows := [["people", Jobs.word(j, "crew"), "%s, %s" % [t.who.name, kind.to_lower()] if t.load == "person" else t.who.name], ["home", Jobs.word(j, "from"), _away(p, t)]]
	if not t.get("stay", false): rows.append(["pin", Jobs.word(j, "to"), t.to.name + far])
	if t.has("all"): rows.append(["map", "Stops", str(int(t.all))])
	var by_hand: int = (t.from if t.from.has("work") else t.to).get("work", []).size()
	if by_hand > 0: rows.append(["hands", "By hand", Jobs.word(j, "hands").format({"n": by_hand})])
	rows.append(["trade", "Payment", "%s credits" % Kit.commas(int(t.pay)), j.color])
	if t.bonus > 0.0: rows.append(["time", "Time limit", "%s (Bonus +%d%%)" % [Jobs.clock(t.limit), roundi(t.bonus * 100)]])
	var d := {"id": "jobs:offer", "title": Jobs.word(j, "ask"), "text": t.text, "icon": j.icon, "color": j.color, "seconds": ASK, "first": true, "answers": ["Accept Job", "Decline"], "from": name, "rows": rows}
	if t.who.has("species"): d.who = t.who
	s.part("news").alert(p, d)
	s.send(p, "jobs_ask", t)

## Where the passenger waits. A player stands anywhere: how far that is says more than a name.
func _away(p: Dictionary, t: Dictionary) -> String:
	if not t.who.has("player"): return t.from.name
	if p.b != int(t.from.b) or p.b < 0: return Data.planets[int(t.from.b)].name
	var m := _flat(p.b, p.pos, t.from)
	return "%d m away" % m if m < 1000.0 else "%.1f km away" % (m / 1000.0)

## Where somebody is, as a stop. In space: the closest world.
func _by(p: Dictionary) -> Dictionary:
	if p.b >= 0: return {"place": "", "name": "%s's place" % p.name, "b": p.b, "x": p.pos[0], "z": p.pos[2]}
	var pl := Space.nearest(p.pos)
	var at := Space.to_flat(pl, p.pos, s.time)
	return {"place": "", "name": pl.name, "b": pl.index, "x": at[0], "z": clampf(at[2], 0.0, pl.depth)}

## The card is on their screen now: the time to answer begins.
func saw(p: Dictionary, id: String) -> void: if id == "jobs:offer" and asks.has(p.id): asks[p.id].until = s.time + ASK + 1.0

func answered(p: Dictionary, id: String, n: int) -> void:
	if not on(p): return
	var sh := shift(p)
	if id == "jobs:event": return _choose(p, sh, n)
	if id != "jobs:offer" or not asks.has(p.id): return
	var t: Dictionary = asks[p.id].trip
	asks.erase(p.id)
	if n != 0 or sh.trip:
		rest[p.id] = dice.randf_range(4.0, 9.0)
		return
	if t.who.has("player"):
		var f: Dictionary = fares.get(t.who.player, {})
		var q: Dictionary = s.by_id.get(t.who.player, {})
		if f.is_empty() or q.is_empty() or f.driver != "": return _say(p, "Somebody else was faster.")
		f.driver = p.id
		t.from = _by(q)
		s.part("news").track(q, "taxi", {"title": "Your taxi", "text": "%s is on the way. Wait here." % p.name, "icon": "taxi", "color": "#ffa63d"})
	sh.trip = t
	sh.first = false
	sh.idle = 0.0
	p.dirty = true
	tell(p)

# ------------------------------------------------------------------ a trip
func _ride(p: Dictionary, sh: Dictionary, t: Dictionary, ship: Dictionary, dt: float) -> void:
	if t.who.has("player"): return _with_player(p, sh, t, ship, dt)
	match t.state:
		"go":
			_look(p, t.from, sh.item)
			if there(ship, t.from):
				if t.from.has("work"): _at_work(p, t)
				else: _turn(p, t, "board", float(job(p).board))
		"board":
			t.wait -= dt
			if t.from.has("work"):
				if t.wait <= 0.0: _off(p, t) # all that goes along is in their hands already
			elif not there(ship, t.from): _turn(p, t, "go")
			elif t.wait <= 0.0: _off(p, t)
		"work":
			if not s.part("calls").busy(p): t.left -= dt
			_watch(p, t, ship)
		"ride":
			if not s.part("calls").busy(p): t.left -= dt
			t.rode += dt
			_look(p, t.to, sh.item)
			if there(ship, t.to):
				moments.erase(p.id)
				s.part("news").drop(p, "jobs:event")
				if t.to.has("work"):
					t.side = "to"
					return _at_work(p, t)
				return _turn(p, t, "off", float(job(p).off))
			_way(p, sh, t, ship, dt)
		"off":
			t.wait -= dt
			if t.wait > 0.0: return
			if not t.get("more", []): return _pay(p, sh, t)
			_leave(p)
			t.to = t.more.pop_front() # the next stop of the round
			_turn(p, t, "ride")
			_say(p, "Next stop: %s. %s waits there." % [t.to.name, t.to.who.name] if t.to.has("who") else "Next stop: %s." % t.to.name, "#9ff0b0")

func _turn(p: Dictionary, t: Dictionary, state: String, wait := 0.0) -> void:
	t.state = state
	t.wait = wait
	p.dirty = true
	tell(p)

## They sit, and off it goes.
func _off(p: Dictionary, t: Dictionary) -> void:
	t.rode = 0.0
	var m := mine(p)
	if int(m.rides.get(shift(p).job, 0)) > 0 and dice.randf() < 0.7: # not on the very first one
		var e := _event(p, t)
		if not e.is_empty(): t.next = {"id": e.id, "in": dice.randf_range(12.0, maxf(20.0, t.limit * 0.25))}
	_leave(p)
	t.side = "to"
	_turn(p, t, "ride")

func _event(p: Dictionary, t: Dictionary) -> Dictionary:
	var j := job(p)
	if t.get("stay", false): return {}
	if Jobs.scope(Jobs.world_of(t.from), Jobs.world_of(t.to)) != "local" and dice.randf() < 0.45:
		for e in j.events: if e.get("where", "") == "space": return e
	var l: Array = j.events.filter(func(e): return Jobs.event_fits(e, t, mine(p).heard))
	return Jobs._pick(l, func(e): return float(e.weight), dice) if not l.is_empty() else {}

func moment(j: Dictionary, id: String) -> Dictionary:
	for e in j.events: if e.id == id: return e
	return {}

## What happens on the way.
func _way(p: Dictionary, sh: Dictionary, t: Dictionary, ship: Dictionary, dt: float) -> void:
	var j := job(p)
	if t.has("rough"):
		t.rough.left -= dt
		if t.rough.left > 0.0: return
		var e := moment(j, t.rough.id)
		t.erase("rough")
		if t.comfort > 60.0: t.pay = roundf(t.pay * (1.0 + float(e.get("pay", 0.0))))
		_word(p, t, e.tell)
		return tell(p)
	if moments.has(p.id) or t.get("had", false): return
	if t.has("next"):
		t.next.in = float(t.next.in) - dt
		var e := moment(j, t.next.id)
		if t.next.in > 0.0 or e.get("where", "") == "space" and not _in_the_open(p): return
		t.erase("next")
		return happen(p, e)
	if p.b >= 0 and t.rode > 15.0 and int(t.rode * 2) % 8 == 0 and p.pos[1] < 400.0 and ship.pilot == p.peer and _rough(p):
		for e in j.events: if e.get("where", "") == "weather": return happen(p, e)

func _in_the_open(p: Dictionary) -> bool: return p.b < 0 and Space.altitude(Space.nearest(p.pos), p.pos) > 9000.0
func _rough(p: Dictionary) -> bool:
	var pl: Dictionary = Data.planets[p.b]
	var w: GlobeWorld = s.world(p.b)
	var x := int(floor(p.pos[0]))
	var z := clampi(int(floor(p.pos[2])), 0, pl.depth - 1)
	var q := Weather.at(pl, Data.biome_info(pl.id, w.biome(x, z)).get("id", ""), x, p.pos[1], z, s.time, s.sky)
	return maxf(maxf(q.storm, q.dust), maxf(q.ash - 0.2, q.snow - 0.1)) > 0.6

## Something happens on this ride, now. Also for admins and tests.
func happen(p: Dictionary, e: Dictionary) -> void:
	var sh := shift(p)
	if sh.is_empty() or not sh.trip or sh.trip.state != "ride" or e.is_empty(): return
	var t: Dictionary = sh.trip
	var j := job(p)
	t.had = true
	if e.has("hazard"):
		t.rough = {"id": e.id, "kind": e.hazard, "left": float(e.seconds)}
		s.part("news").alert(p, {"id": "jobs:event", "title": e.title, "text": e.text[0], "icon": "sos", "color": "#ff7a5c", "seconds": 9})
		return tell(p)
	var o := {"e": e}
	if e.has("to"):
		o.to = Jobs.goal(j, e.to, Jobs.world_of(t.to), _by(p) if p.b == int(t.to.b) else t.to, dice.randf_range(4000, 25000), dice, t.to.place)
		if o.to.is_empty(): return
	if e.answers.any(func(a): return a.has("hurry")): o.clock = maxf(45.0, roundf(t.left * 0.55 / 15.0) * 15.0)
	moments[p.id] = o
	var m := mine(p)
	m.heard = (m.heard + [e.id]).slice(-6)
	var text: String = e.text[dice.randi() % e.text.size()].format({"to": o.get("to", t.to).name, "clock": Jobs.clock(o.get("clock", 0.0))})
	var d := {"id": "jobs:event", "title": e.title, "text": text, "icon": j.icon, "color": j.color, "seconds": 22, "answers": e.answers.map(func(a): return a.say), "from": name}
	if t.who.has("species"): d.who = t.who
	s.part("news").alert(p, d)

## The command "job" of admins, also for films. ask: the next request goes to this place.
func admin(p: Dictionary, a: Array) -> String:
	if not on(p): return "Sign on for a shift first."
	var j := job(p)
	var v: String = a[1] if a.size() > 1 else ""
	match a[0] if a else "":
		"points":
			mine(p).points[j.id] = maxf(0.0, float(v))
			p.dirty = true
			tell(p)
			return "%s: %s" % [p.name, j.ranks[Jobs.rank(j, _points(p, j.id))].name]
		"event":
			var e := moment(j, v) if v else _event(p, shift(p).trip)
			if e.is_empty() or not shift(p).trip or shift(p).trip.state != "ride": return "Nothing happens. You have to be on your way."
			happen(p, e)
			return ""
		"ask":
			if shift(p).trip: return "You have something to do."
			if j.people.has(v): # one of this kind
				only = v
				v = ""
			offer(p, shift(p))
			only = ""
			if v and asks.has(p.id) and not asks[p.id].trip.get("stay", false):
				var t: Dictionary = asks[p.id].trip
				var to := Jobs.station() if v == "station" else Jobs.stop(Quests.place(v)) if Quests.place(v) else {}
				if to.is_empty(): return "There is no such place."
				if t.to.has("who"): to.who = t.to.who
				t.to = to
				Jobs.price(j, t, Jobs.rank(j, _points(p, j.id)))
				if j.id == "taxi": t.text = "I need a ride to %s." % to.name
				_ask(p, j, t)
			return ""
		"walk": # on foot, to the next piece of work
			var t: Dictionary = shift(p).trip
			if not t or t.state != "work" or p.veh != "": return "Get out where there is work to do."
			var b := int(Jobs.now_at(t).b)
			var ways: Array = Jobs.work(t).filter(func(o): return not Jobs.done(o) and (Jobs.wants(o) == "" or Jobs.wants(o) == t.hold.get("thing", "")))
			var hatch: Dictionary = s.part("spots").things.get("hatch:" + p.id, {})
			var o: Dictionary = hatch if hatch.has("hint") and (int(t.hold.get("n", -1)) >= 0 or not t.hold and ways.is_empty()) or ways.is_empty() else ways[0]
			if o.is_empty(): return "There is nothing to do."
			var at := Vector2(sin(o.yaw + 0.3), cos(o.yaw + 0.3)) * 2.6
			s.teleport(p, b, [o.x + at.x, s.ground(b, o.x + at.x, o.z + at.y, o.y + 4.0) + 0.1, o.z + at.y])
			return ""
	return "job event [name] | points <n> | ask [place or kind] | walk"

func _choose(p: Dictionary, sh: Dictionary, n: int) -> void:
	var o: Dictionary = moments.get(p.id, {})
	moments.erase(p.id)
	if o.is_empty() or not sh.trip or sh.trip.state != "ride" or n >= o.e.answers.size(): return
	var t: Dictionary = sh.trip
	var a: Dictionary = o.e.answers[n]
	if a.get("turn", false):
		if t.to.has("who"): o.to.who = t.to.who
		t.to = o.to
		t.left = roundf(Jobs.seconds(_by(p), o.to) * 2.0 + 30.0)
		t.limit = maxf(t.limit, t.left)
	if a.has("hurry"):
		t.left = minf(t.left, o.clock)
		t.bonus += float(a.get("pay", 0.0)) # only when they are in time
	elif a.has("pay"): t.pay = maxf(1.0, roundf(t.pay * (1.0 + float(a.pay))))
	t.comfort = clampf(t.comfort + float(a.get("comfort", 0.0)), 0.0, 120.0)
	t.left += float(a.get("clock", 0.0))
	if a.has("rep"): s.part("rep").gain(p, a.rep[0], float(a.rep[1]), false)
	if a.has("item"): s.give(p, a.item[0], int(a.item[1]))
	var words: String = a.tell
	if a.get("call", false):
		var id: String = s.part("calls").call_for(p)
		if id == "": words = "It has gone quiet again. Maybe somebody else was closer."
		else:
			s.part("news").drop(p, id)
			s.part("calls").answered(p, id, 0)
	p.dirty = true
	_word(p, t, words)
	tell(p)

func _word(p: Dictionary, t: Dictionary, text: String) -> void:
	s.part("news").alert(p, {"id": "jobs:word", "title": t.who.name, "text": "\"%s\"" % text, "icon": "people", "color": "#5ce1ff", "seconds": 7})

## A hard landing or a rock: the passenger feels it.
func bump(p: Dictionary, n: float) -> void:
	if not on(p) or not shift(p).trip or shift(p).trip.state != "ride" and not (shift(p).trip.state == "work" and shift(p).trip.hold) or s.time - float(bumped.get(p.id, -9.0)) < 0.7: return
	bumped[p.id] = s.time
	shift(p).trip.comfort = maxf(0.0, shift(p).trip.comfort - clampf(n, 0.0, 3.0) * 7.0)
	tell(p)

func _pay(p: Dictionary, sh: Dictionary, t: Dictionary) -> void:
	var j := job(p)
	var m := mine(p)
	var b := Jobs.bill(j, t)
	if m.day != s.today():
		m.day = s.today()
		m.today = 0.0
	var all: float = b.pay + b.bonus + b.tip + b.extra
	var n := Jobs.today(m.today, all)
	m.today += all
	s.pay("globe", p.id, n, "job")
	b.got = n
	var words := Jobs.word(j, "fine" if t.comfort > 70.0 else ("bad" if t.comfort < 35.0 else "so_so"))
	if t.who.has("reg"):
		var k := int(m.regs.get(t.who.reg, 0))
		for r in j.regulars: if r.id == t.who.reg and k < r.rides.size(): words = r.rides[k].tell
		m.regs[t.who.reg] = k + 1
	b.words = words
	_count(p, sh, t, n)
	_over(p, sh, t, b)

## A ride that counts: for the rank, for quests and for reputation.
func _count(p: Dictionary, sh: Dictionary, t: Dictionary, n: int) -> void:
	var j := job(p)
	var m := mine(p)
	var was := Jobs.rank(j, _points(p, j.id))
	m.points[j.id] = _points(p, j.id) + float(j.counts[Jobs.scope(Jobs.world_of(t.from), Jobs.world_of(t.to))])
	m.rides[j.id] = int(m.rides.get(j.id, 0)) + 1
	m.earned = int(m.earned) + n
	sh.rides += 1
	sh.pay += n
	s.did(p, "deliver", j.id)
	var now := Jobs.rank(j, _points(p, j.id))
	if now > was: s.part("news").alert(p, {"id": "jobs:rank", "title": j.ranks[now].name, "text": "Meridian has promoted you. Longer routes and better pay from now on.", "icon": "star", "color": "#e3b04b", "seconds": 10})

## What was repaired stays to be seen for a while.
func _leave(p: Dictionary) -> void:
	hands.erase(p.id)
	s.part("spots").drop("hatch:" + p.id)
	for i in MANY:
		var it: Dictionary = s.part("spots").things.get(_spot(p, i), {})
		if it: it.until = s.time + 90.0

func _over(p: Dictionary, sh: Dictionary, t: Dictionary, b: Dictionary) -> void:
	_leave(p)
	sh.trip = {}
	sh.idle = 0.0
	rest[p.id] = dice.randf_range(job(p).rest[0], job(p).rest[1])
	p.dirty = true
	s.send(p, "jobs_paid", {"trip": t, "bill": b})
	tell(p)

## The trip ends before its time. Nobody pays, and nobody is angry.
func _drop(p: Dictionary, words: String) -> void:
	var sh := shift(p)
	_forget(p, sh.trip)
	_tidy(p)
	sh.trip = {}
	for q in [moments, loads]: q.erase(p.id)
	s.part("news").drop(p, "jobs:event")
	rest[p.id] = 12.0
	p.dirty = true
	_say(p, words)
	tell(p)

## A player who waited or rode along looks for somebody else, or gets their money back.
func _forget(p: Dictionary, t: Dictionary) -> void:
	var f: Dictionary = fares.get(t.who.get("player", ""), {})
	if f.is_empty() or f.driver != p.id: return
	if t.state == "ride": return _refund(t.who.player, "Your driver had to stop. You have your money back.")
	f.driver = ""
	f.send = s.time + 5.0
	if s.by_id.has(t.who.player): s.part("news").track(s.by_id[t.who.player], "taxi", {"title": "Taxi called", "text": "Looking for another driver.", "icon": "taxi", "color": "#ffa63d"})

# ------------------------------------------------------------------ players who ride along
## A player calls a taxi to where they are. What it costs is set aside until they are there.
func hail(p: Dictionary, place: String) -> void:
	if fares.has(p.id):
		var cab: Dictionary = s.part("ride").cabs.get(p.id, {})
		if cab: s.part("ride").turn(p, place)
		else: _no(p, "You have called one already.")
		return
	if on(p): return _no(p, "You are on a shift yourself.")
	if s.part("tutorial").learning(p): return _no(p, "Finish the tutorial first.")
	if p.b < 0: return
	for q in s.parts: if q.tied(p) != "": return _no(p, q.tied(p))
	if p.veh != "": return _no(p, "Get out of your ship first.")
	var a: Dictionary = s.part("ride").aim(p, place)
	if a.has("no"): return _no(p, a.no)
	var to: Dictionary = a.to
	var n := 0 if a.get("free", false) else int(Jobs.fare(Jobs.of("taxi"), _by(p), to))
	if n > 0 and (s.purse(p.id) < n or not s.pay(p.id, "pot:ride:" + p.id, n, "taxi")): return _no(p, "The ride costs %d credits." % n)
	fares[p.id] = {"to": to, "from": _by(p), "pay": n, "send": s.time, "driver": "", "no": {}, "out": 0.0}
	if n > 0: # players who are on duty and free hear it at once, and have a moment to take it
		for id in out:
			var q: Dictionary = s.by_id.get(s.ships.get(id, {}).get("owner", ""), {})
			if q.is_empty() or not on(q) or shift(q).trip or not _reaches(q, job(q), fares[p.id]): continue
			if not asks.has(q.id): rest[q.id] = 0.0
			fares[p.id].send = s.time + s.part("ride").PATIENCE
	if fares[p.id].send > s.time: s.part("news").track(p, "taxi", {"title": "Taxi called", "text": "To %s for %d credits. Players on duty are asked first." % [to.name, n], "icon": "taxi", "color": "#ffa63d"})
	else: _fare(p.id)
	s.part("ride").tell(p)

func _reaches(p: Dictionary, j: Dictionary, f: Dictionary) -> bool:
	var may: Array = j.ranks[Jobs.rank(j, _points(p, j.id))].scope
	return j.id == "taxi" and Jobs.scope(Jobs.world_of(_by(p)), Jobs.world_of(f.to)) in may

func unhail(p: Dictionary, why: String) -> void:
	var f: Dictionary = fares.get(p.id, {})
	if f.is_empty(): return
	if s.part("ride").cabs.get(p.id, {}).get("state", "") == "ride": return _no(p, "You are on your way already. Press [key:F] to get out here.")
	var d: Dictionary = s.by_id.get(f.driver, {})
	if not d.is_empty() and on(d) and shift(d).trip:
		if shift(d).trip.state == "ride": return _no(p, "You are on your way already.")
		f.driver = ""
		_refund(p.id, why)
		return _drop(d, "%s has called the ride off." % p.name)
	_refund(p.id, why)

func _refund(id: String, why: String) -> void:
	fares.erase(id)
	var n: int = s.purse("pot:ride:" + id)
	if n > 0: s.pay("pot:ride:" + id, id, n, "taxi")
	if s.by_id.has(id):
		s.part("news").track(s.by_id[id], "taxi", {})
		if why != "": _say(s.by_id[id], why)

func _fare(id: String) -> void:
	var f: Dictionary = fares[id]
	if f.driver != "" or s.time < f.send or not s.by_id.has(id): return
	f.driver = NPC
	var why: String = s.part("ride").send(s.by_id[id])
	if why != "": _refund(id, why + " You have your money back.")

## A ride with a driver of Meridian is over: they keep this part of the fare.
func settle(id: String, part: float, why: String) -> void:
	var n := int(s.purse("pot:ride:" + id) * part)
	if n > 0: s.pay("pot:ride:" + id, "globe", n, "taxi")
	_refund(id, why)

func _with_player(p: Dictionary, sh: Dictionary, t: Dictionary, ship: Dictionary, dt: float) -> void:
	var id: String = t.who.player
	var q: Dictionary = s.by_id.get(id, {})
	var f: Dictionary = fares.get(id, {})
	if f.is_empty() or q.is_empty() and t.state == "go": return _drop(p, "Your passenger is gone.")
	if t.state == "go":
		if q.veh == ship.id:
			f.out = 0.0
			t.rode = 0.0
			s.part("news").track(q, "taxi", {"title": "On the way", "text": "%s takes you to %s." % [p.name, t.to.name], "icon": "taxi", "color": "#ffa63d"})
			return _turn(p, t, "ride")
		if q.b != int(t.from.b) and q.b >= 0 or q.b >= 0 and _flat(q.b, q.pos, t.from) > 40.0: # they walked on
			t.from = _by(q)
			tell(p)
		elif not t.from.has("at") and q.b >= 0: # room beside them, never on top of them
			var at: Array = Ships.find_spot(s.world(q.b), Data.planets[q.b], q.pos[0], q.pos[2], sh.item, Ships.radius(sh.item) + 1.0, 40.0, 0.0, s.yard.others(q.b) + s.yard.people(q.b))
			t.from.merge({"at": at if not at.is_empty() else q.pos.duplicate(), "man": q.pos.duplicate()})
			tell(p)
		var here: bool = there(ship, t.from)
		if here != t.get("here", false):
			t.here = here
			s.part("news").track(q, "taxi", {"title": "Your taxi", "text": "%s is here. Get in." % p.name if here else "%s is on the way. Wait here." % p.name, "icon": "taxi", "color": "#ffa63d"}.merged({"at": [ship.b, ship.pos[0], ship.pos[1] + 3.0, ship.pos[2]], "mark": "Your taxi"} if here else {}))
		return
	t.left -= dt
	t.rode += dt
	if t.to.has("friend"): s.part("ride").follow(t, t.to, p)
	_look(p, t.to, sh.item)
	if there(ship, t.to): return _paid(p, sh, t, 1.0)
	if q.is_empty(): # they lost the connection: the seat stays theirs for a while
		f.lost = f.get("lost", 0.0) + dt
		if f.lost > LOST: _paid(p, sh, t, 0.5)
		return
	f.lost = 0.0
	if q.veh == "" and q.b == int(t.to.b) and _flat(q.b, q.pos, t.to) < 160.0: return _paid(p, sh, t, 1.0)
	f.out = 0.0 if q.veh == ship.id else f.out + dt
	if f.out > STEP_OUT: _paid(p, sh, t, 0.5)

## The passenger was a player: the driver gets what was set aside, or part of it when they got out on the way.
func _paid(p: Dictionary, sh: Dictionary, t: Dictionary, part: float) -> void:
	var id: String = t.who.player
	var n := int(s.purse("pot:ride:" + id) * part)
	if n > 0: s.pay("pot:ride:" + id, p.id, n, "taxi")
	_refund(id, "%s has brought you to %s." % [p.name, t.to.name] if part == 1.0 else "The ride ended on the way. Half of your money is back.")
	var pair := "%s:%d" % [id, s.today()]
	if part == 1.0 and sh.get("with", "") != pair: # the same two count once a shift and day
		sh.with = pair
		_count(p, sh, t, n)
	else: sh.pay += n
	_over(p, sh, t, {"pay": float(n), "bonus": 0.0, "tip": 0.0, "extra": 0.0, "got": n})

## May this player sit in a taxi that isn't theirs? Asked by ShipServer.may_fly.
func rides(p: Dictionary, ship: Dictionary) -> bool:
	if ship.get("cab", false): return s.part("ride").rides(p, ship)
	return ship.get("lent", "") == Jobs.LENT and ship.pilot != 0 and fares.get(p.id, {}).get("driver", "-") == ship.owner

# ------------------------------------------------------------------ what doesn't go on a shift
func tied(p: Dictionary) -> String: return "You are on a shift. End it first." if on(p) else ("You are waiting for a taxi." if fares.has(p.id) else "")

func _lent(id: String) -> bool: return s.ships.get(id, {}).get("lent", "") == Jobs.LENT and not s.ships[id].has("cab")
func stops(p: Dictionary, kind: String, a: Array) -> bool:
	if out.is_empty(): return false
	match kind:
		"board":
			var id := str(a[0])
			if _lent(id):
				if s.ships[id].owner == p.id: return false
				if rides(p, s.ships[id]): return false
				_say(p, "This ship is on duty. You can call a taxi in the Work screen." if not fares.get(p.id, {}).get("driver", "") == s.ships[id].owner else "Wait until your driver sits at the controls.")
				return true
			if on(p) and s.ships.has(id) and Ships.is_ship(s.ships[id].item):
				_say(p, "You are on a shift. Take the %s, or end the shift first." % _word_of(p, "car"))
				return true
		"station":
			if str(a[0]) == "launch" and on(p):
				var q: Dictionary = s.station.own_ship(p)
				if not q.is_empty() and q.id != shift(p).ship:
					_say(p, "You are on a shift, and your %s is elsewhere. Press [key:G] to have it brought here." % _word_of(p, "car"))
					return true
		"pack", "hold":
			if _lent(str(a[0])):
				_say(p, "This belongs to Meridian." if kind == "pack" else "This one has no hold for your things.")
				return true
		"space_fire": return _lent(p.veh)
		"trade_serve":
			if a.size() > 1 and a[1] is Array and a[1].any(func(v): return v is String and _lent(v)):
				_say(p, "Meridian looks after its own ships.")
				return true
	return false

func felled(p: Dictionary, _by_: Dictionary, _why: String) -> void:
	if on(p) and shift(p).trip and shift(p).trip.state != "go": _drop(p, _word_of(p, "lost"))
	if fares.has(p.id):
		var d: Dictionary = s.by_id.get(fares[p.id].driver, {})
		if not d.is_empty() and on(d) and shift(d).trip: _drop(d, "Your passenger had an accident.")
		if fares.has(p.id): _refund(p.id, "")

# ------------------------------------------------------------------ coming and going
func left(p: Dictionary) -> void:
	for q in [asks, moments, loads, rest, bumped, hands]: q.erase(p.id)
	if on(p):
		shift(p).seen = int(Time.get_unix_time_from_system())
		p.dirty = true
		var t: Dictionary = shift(p).trip
		if t and t.who.has("player"): # nobody waits for somebody who may not come back
			_forget(p, t)
			shift(p).trip = {}
	if fares.has(p.id):
		var d: Dictionary = s.by_id.get(fares[p.id].driver, {})
		if not d.is_empty() and on(d) and shift(d).trip:
			if shift(d).trip.state == "ride": return # see _with_player
			else:
				fares[p.id].driver = ""
				_refund(p.id, "")
				_drop(d, "%s has left the game." % p.name)
		if fares.has(p.id) and s.part("ride").cabs.get(p.id, {}).get("state", "") != "ride": _refund(p.id, "")

## Their save was read. A shift that is too old, or whose taxi is gone, has ended while they were away.
func loaded(p: Dictionary) -> void:
	var m := mine(p)
	for k in fresh(): if not m.has(k): m[k] = fresh()[k]
	var sh: Dictionary = m.shift
	for id in out.keys(): if s.ships.has(id) and s.ships[id].owner == p.id and id != sh.get("ship", ""): _remove(id)
	if sh.is_empty(): return
	var gone: int = int(Time.get_unix_time_from_system()) - int(sh.get("seen", 0)) if sh.has("seen") else 0
	if not s.ships.has(sh.ship) or gone > int(Jobs.book.away) or Jobs.of(sh.job).is_empty():
		p.jobs_over = {"job": sh.job, "rides": sh.rides, "pay": sh.pay, "more": 0, "why": "away"}
		_close(p, 0, "away")
	elif sh.trip and (sh.trip.who.has("player") or not sh.trip.has("side")): sh.trip = {} # nobody waited, or it was begun by an older version
	elif sh.trip: sh.trip.hold = {}

## What becomes of all this when somebody is sent off because they do nothing, see part_idle.gd.
func midway(p: Dictionary) -> Dictionary:
	if on(p):
		var t: Dictionary = shift(p).trip
		var min_ := int(Jobs.book.away) / 60
		if t and t.who.has("player"): return {"text": "%s gets their money back, and your shift is kept for %d minutes." % [t.who.name, min_]}
		if t and t.state != "go": return {"text": _word_of(p, "waits").format({"who": t.who.name, "min": min_})}
		return {"text": "Your shift is kept for %d minutes. After that Meridian fetches the %s." % [min_, _word_of(p, "car")]}
	if not fares.has(p.id): return {}
	if s.ships.has(p.veh) and _lent(p.veh): return {"slow": true, "text": "Your seat is kept for a moment, then the taxi flies on and half of the fare comes back to you."}
	return {"text": "The taxi is called off and you have your money back."}

func joined(p: Dictionary) -> void:
	if fares.has(p.id) and fares[p.id].driver != "" and p.veh == "": # the taxi went on, or stands somewhere
		var d: Dictionary = s.by_id.get(fares[p.id].driver, {})
		if not d.is_empty() and on(d) and shift(d).trip: _paid(d, shift(d), shift(d).trip, 0.5)
	if not fares.has(p.id) and s.purse("pot:ride:" + p.id) > 0: _refund(p.id, "The taxi you called never came. You have your money back.")
	if p.has("jobs_over"):
		s.send(p, "jobs_done", p.jobs_over)
		_say(p, "Your shift ended while you were away. Meridian has fetched its ship.")
		p.erase("jobs_over")
	if on(p):
		var ship: Dictionary = s.ships[shift(p).ship]
		out[ship.id] = true
		if ship.b == Aloft.AWAY: # they were on foot
			s.yard.aloft._return(ship)
			s.mark("ship", ship.id)
			s.broadcast("ship", ship)
			s.yard.bring_down(ship)
		rest[p.id] = 8.0
		if shift(p).trip: _show(p, shift(p).trip)
	if Jobs.book.on: s.send(p, "jobs_desks", _desks())
	tell(p)

# ------------------------------------------------------------------ what the player sees
## Everything the screens and the drawing of the passenger need, after each change.
func tell(p: Dictionary) -> void:
	var m := mine(p)
	s.send(p, "jobs", {"points": m.points, "rides": m.rides, "earned": m.earned, "today": m.today if m.day == s.today() else 0.0, "shift": m.shift, "fare": fares.get(p.id, {}).get("to", {}).get("name", "")})
	if not on(p): return
	var j := job(p)
	var t: Dictionary = m.shift.trip
	if not t:
		s.part("news").track(p, name, {"title": j.name, "text": "On duty. The next request comes by radio.", "icon": j.icon, "color": j.color})
		return
	var st := Jobs.now_at(t)
	var words := {"who": st.get("who", t.who).name, "to": st.name, "from": t.from.name, "what": ""}
	var d := {"title": j.name, "icon": j.icon, "color": j.color, "mark": t.who.name if t.state == "go" and not Jobs.silent(j, t) else st.name, "at": [int(st.b)] + _point(st)}
	if t.has("all") and t.state in ["ride", "off"]: d.title += "   %d/%d" % [int(t.all) - t.more.size(), int(t.all)]
	if t.state == "work":
		var l := Jobs.work(t)
		words.what = _task(p, t)
		d.erase("at") # each place has a mark of its own, see client/part_jobs.gd
		d.have = l.filter(func(o): return Jobs.done(o)).size()
		d.count = l.size()
	d.text = Jobs.word(j, "after" if t.state == "off" and Jobs.at_end(t) else t.state).format(words)
	if t.state == "go" and not t.who.has("player") and not d.text.contains(st.name): d.text += ", " + st.name
	if t.state in ["ride", "work"] and t.left > 0.0 and t.bonus > 0.0: d.seconds = int(t.left)
	s.part("news").track(p, name, d)

## What to do next with one's hands, as a sentence.
func _task(p: Dictionary, t: Dictionary) -> String:
	if t.hold: return ("Bring the %s to your ship" if int(t.hold.n) >= 0 else "Carry the %s to the marked place") % Jobs.thing(t.hold.thing)
	var open: Array = Jobs.work(t).filter(func(o): return not Jobs.done(o))
	var seen: Array = open.filter(func(o): return not o.get("find", false) or o.get("found", false))
	if seen.is_empty(): return "Walk and search with the scanner" if not open.is_empty() else ""
	var step := Jobs.step(seen[0])
	if step.has("take"): return ("Lift %s onto the stretcher" % seen[0].name) if step.take == "stretcher" else "Pick up the " + Jobs.thing(step.take)
	if step.has("put"): return "Fetch the %s from your ship" % Jobs.thing(step.put)
	if step.has("need"): return step.say + " Look in your ship."
	return "%s: %s" % [seen[0].name, step.hint]

func _point(st: Dictionary) -> Array:
	if st.has("at"): return [st.at[0], st.at[1] + 5.0, st.at[2]]
	if st.place == "station": return [256.0, 140.0, 256.0]
	return [st.x, maxf(Space.SEA, s.world(int(st.b)).height(int(st.x), int(st.z))) + 6.0, st.z]
