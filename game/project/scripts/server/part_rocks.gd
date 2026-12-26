extends ServerPart
## The asteroid belts: how much was dug out of each, and when one drifts on. A belt that was mined and that nobody has
## been in for a while is a new one the next time somebody comes: other rocks, full of ore again. So there is always
## something to dig up without wearing the planets down. Because of that nobody can live there: no land, beds or chests.

const LOW := -45.0 ## below this somebody on foot has missed every rock
const NOT_HERE := ["bed", "chest", "furnace", "nation_claim", "exchange"] ## things that would be lost
const CLOSE := 24.0 ## a ship this near doesn't have to be called
const WATCH := 30000.0 ## somebody who flies this close by would see the rocks change

var belts_ := {} ## id -> {"n": times it has drifted on, "mined": blocks taken since, "at": when somebody was last there}
var look := 0.0
var rocks_ := {} ## body -> what GlobeWorld.rocks() says, until it drifts on
var gone := {} ## swarm of loose rocks (Drifters) -> {rock: when it is there again}
var hurt := {} ## the same -> {rock: health left}
var by_swarm := {} ## player id -> the swarm they are close to and know the broken rocks of
var dice := RandomNumberGenerator.new()

func kinds() -> Dictionary: return {"belt": belts_}
func fresh() -> Dictionary: return {"belt": "", "n": 0} # the belt a player stood in last, and which one it was then

func start() -> void:
	belts_ = s.store.things("belt")
	for p in Data.planets:
		if p.kind != "belt": continue
		if not belts_.has(p.id): belts_[p.id] = {"n": 0, "mined": 0, "at": _now()}
		Data.turns[p.id] = int(belts_[p.id].n)

func _now() -> int: return int(Time.get_unix_time_from_system())
func _turns() -> Dictionary:
	var out := {}
	for id in belts_: out[id] = int(belts_[id].n)
	return out

func loaded(p: Dictionary) -> void: s.send(p, "belts", _turns()) # before the game makes the land they see

# ------------------------------------------------------------------ what may be done there
func stops(p: Dictionary, kind: String, _a: Array) -> bool:
	if not Space.belt(p.b): return false
	if kind == "nation" and not _a.is_empty() and str(_a[0]) == "claim":
		s.tell(p, "Nobody can own an asteroid. The belt drifts on.", "#ffd27a")
		return true
	if kind != "place" and kind != "home_place": return false
	var held = p.inv[p.slot]
	var id: int = Data.bid(Data.item(held[0]).get("places")) if held else 0
	if id == 0 or Data.blocks[id].get("use", "") not in NOT_HERE: return false
	s.tell(p, "The rocks here drift on, so nothing can be kept on them. Use the hold of your ship.", "#ffd27a")
	if _a.size() > 2: s.undo(p, int(_a[0]), int(_a[1]), int(_a[2]))
	return true

func broken(p: Dictionary, _x: int, _y: int, _z: int, _id: int, _held: Dictionary) -> void:
	if not Space.belt(p.b): return
	var id: String = Data.planets[p.b].id
	belts_[id].mined += 1
	s.mark("belt", id)

# ------------------------------------------------------------------ drifting on
func slow(dt: float) -> void:
	_swarms()
	look -= dt
	if look > 0.0: return
	look = 10.0
	for id in belts_: _watch(id)

func _watch(id: String) -> void:
	var b: int = Data.planet_index.get(id, -1)
	if b < 0: return
	var e: Dictionary = belts_[id]
	if s.players.values().any(func(p): return p.ready and (p.b == b or p.b == -1 and Space.dist(p.pos, Space.POS[id]) < WATCH)):
		if _now() - int(e.at) > 300: s.mark("belt", id)
		e.at = _now()
		return
	var rule: Dictionary = Data.belts.drift
	if int(e.mined) >= int(rule.mined) and _now() - int(e.at) >= int(rule.empty_minutes) * 60: drift(id)

## Everything that was dug, built or dropped there goes with the old rocks. Ships that were left stand on new ones.
func drift(id: String) -> void:
	var b: int = Data.planet_index[id]
	var e: Dictionary = belts_[id]
	e.merge({"n": int(e.n) + 1, "mined": 0, "at": _now()}, true)
	Data.turns[id] = int(e.n)
	s.mark("belt", id)
	s.forget_body(b)
	rocks_.erase(b)
	for d in s.part("drops").drops_.keys(): if s.part("drops").drops_[d].b == b: s.part("drops")._gone(d)
	for ship in s.ships.values():
		if ship.b != b or ship.pilot != 0 or s.yard.busy(ship.id): continue
		var to := landing(b, ship.pos, ship.item, ship.id)
		if to.is_empty(): s.station.adopt(ship, Station.spawn())
		else: ship.pos = to
		s.mark("ship", ship.id)
		s.broadcast("ship", ship)
	s.broadcast("belts", _turns())
	s.say("%s drifted on" % Data.planets[b].name)

# ------------------------------------------------------------------ places on the rocks
## The asteroids of a belt, the closest first: [distance, x, y, z, radius, kind, height of the level top or 0].
func near(b: int, pos: Array) -> Array:
	if not rocks_.has(b): rocks_[b] = s.world(b).rocks()
	var r: PackedFloat32Array = rocks_[b]
	var out := []
	for i in range(0, r.size(), 7): out.append([Vector2(r[i] - pos[0], r[i + 2] - pos[2]).length(), r[i], r[i + 1], r[i + 2], r[i + 3], int(r[i + 4]), r[i + 5]])
	out.sort_custom(func(x, y): return x[0] < y[0])
	return out

## The closest level top with room for a craft: [x, y, z], or [].
func landing(b: int, pos: Array, item: String, id := "") -> Array:
	var w: GlobeWorld = s.world(b)
	var taken: Array = s.yard.others(b, id) + s.yard.people(b)
	var tries := 0
	for q in near(b, pos):
		if q[6] <= 0.0 or q[4] < Ships.radius(item) + 6.0: continue
		s.yard.load_near(b, q[1], q[3], q[4])
		var to := Ships.find_spot(w, Data.planets[b], q[1], q[3], item, 0.0, q[4] * 0.6, 0.0, taken)
		if not to.is_empty(): return to
		tries += 1
		if tries >= 12: break
	return []

## Firm ground for somebody on foot: beside their ship when it is in this belt, otherwise on top of the closest rock.
func footing(p: Dictionary) -> Array:
	var ship: Dictionary = s.ships.get(p.ship, {})
	if not ship.is_empty() and ship.b == p.b and ship.pilot == 0:
		s.yard.load_near(p.b, ship.pos[0], ship.pos[2], 14.0)
		var r := Ships.radius(ship.item) + 0.8
		for i in 16:
			var at := [floorf(ship.pos[0] + cos(TAU * i / 16.0) * r) + 0.5, 0.0, floorf(ship.pos[2] + sin(TAU * i / 16.0) * r) + 0.5]
			at[1] = s.ground(p.b, at[0], at[2])
			if absf(at[1] - ship.pos[1]) < 3.0: return at
	return top(p.b, p.pos)

## On top of the closest large rock.
func top(b: int, pos: Array) -> Array:
	for q in near(b, pos):
		if q[6] <= 0.0: continue
		var y: float = s.ground(b, q[1], q[3])
		if y > 8.0: return [floorf(q[1]) + 0.5, y, floorf(q[3]) + 0.5]
	return []

## A player who left in a belt comes back. It may be another one by now.
func settle(p: Dictionary) -> void:
	var id: String = Data.planets[p.b].id
	var m := mine(p)
	if m.belt == id and int(m.n) == int(belts_[id].n) and p.pos[1] > LOW: return
	_note(p)
	var to := footing(p)
	if to.is_empty():
		p.b = Station.body()
		to = Station.spawn()
	p.pos = to

func _note(p: Dictionary) -> void:
	var id: String = Data.planets[p.b].id
	var m := mine(p)
	if m.belt == id and int(m.n) == int(belts_[id].n): return
	m.belt = id
	m.n = int(belts_[id].n)
	p.dirty = true

## Nobody is lost out there: the suit brings those back who missed a rock.
func step(_dt: float) -> void:
	for p in s.players.values():
		if not p.ready or not p.started or not Space.belt(p.b): continue
		_note(p)
		if p.veh != "" or p.fly and p.pos[1] > LOW * 6.0: continue
		var pl: Dictionary = Data.planets[p.b]
		if p.pos[1] > LOW and p.pos[0] > -90.0 and p.pos[2] > -90.0 and p.pos[0] < pl.width + 90.0 and p.pos[2] < pl.depth + 90.0: continue
		var to := footing(p)
		if to.is_empty(): s.station.rescue(p)
		else:
			s.teleport(p, p.b, to)
			s.tell(p, "Your suit's jets carried you back to firm ground.", "#9fd8ff")

# ------------------------------------------------------------------ calling a ship to an asteroid
func fetch(p: Dictionary, ship: Dictionary) -> void:
	var name_: String = Data.item_name(ship.item)
	if ship.b == p.b and Space.dist(ship.pos, p.pos) < CLOSE: return s.tell(p, "The %s is right here." % name_, "#ffd27a")
	var now := _now()
	var left: int = int(p.recall) + s.yard.CALL_WAIT - now
	if left > 0 and left <= s.yard.CALL_WAIT: return s.tell(p, "You can call it again in %d seconds." % left, "#ffd27a")
	s.yard.load_near(p.b, p.pos[0], p.pos[2], 60.0)
	var pl: Dictionary = Data.planets[p.b]
	var to := Ships.find_spot(s.world(p.b), pl, p.pos[0], p.pos[2], ship.item, Ships.radius(ship.item) + 3.0, 45.0, p.yaw, s.yard.others(p.b, ship.id) + s.yard.people(p.b), p.pos[1])
	if to.is_empty(): return s.tell(p, "No level, open ground here. Climb to the top of a large asteroid.", "#ffd27a")
	p.recall = now
	p.dirty = true
	s.pad_freed(ship.id)
	ship.erase("away")
	ship.b = p.b
	var from := [to[0] - sin(p.yaw) * 120.0, to[1] + 170.0, to[2] - cos(p.yaw) * 120.0]
	s.yard.load_near(p.b, from[0], from[2], 20.0)
	s.yard.fly(ship, Ferry.make(s.world(p.b), pl, ship.id, ship.item, from, p.yaw + PI, to, s.time, true))
	s.tell(p, "The %s is on its way." % name_, "#9ff0b0")

# ------------------------------------------------------------------ loose rocks in open space
func acts() -> Dictionary: return {"rocks_bump": 4}
func act(p: Dictionary, kind: String, a: Array) -> void: if kind == "rocks_bump" and a.size() > 1 and a[0] is int and a[1] is int: _bump(p, a[0], a[1])

func in_way(b: int, from: Array, dir: Vector3, far: float, shot: Dictionary) -> Dictionary:
	if b >= 0: return {}
	var i := Drifters.near(from)
	if i < 0: return {}
	var h := Drifters.hit(i, Space.diff(from, Drifters.all()[i].at), dir, far, float(shot.k.r), gone.get(i, {}))
	return {"dist": h.dist, "what": [i, h.n]} if h else {}

func shot_hit(what: Variant, shot: Dictionary, _at: Array) -> void:
	var i: int = what[0]
	var n: int = what[1]
	if gone.get(i, {}).has(n): return
	var left: float = hurt.get_or_add(i, {}).get(n, Drifters.health(i, n)) - float(shot.hit)
	var p: Dictionary = s.by_id.get(shot.by.get("player", ""), {})
	if left > 0.0:
		hurt[i][n] = left
		if p: s.send(p, "loose_hit", [i, n, left / Drifters.health(i, n)])
		return
	_break(i, n)
	if p: _load(p, Drifters.loot(i, n, dice))

func _break(i: int, n: int) -> void:
	hurt.get(i, {}).erase(n)
	gone.get_or_add(i, {})[n] = s.time + float(Drifters.book().back) * 60.0
	for p in s.players.values(): if by_swarm.get(p.id, -1) == i: s.send(p, "loose_broke", [i, n])

## The pieces go into the hold of the ship somebody flies, and into their bag when it is full.
func _load(p: Dictionary, list: Array) -> void:
	var ship: Dictionary = s.ships.get(p.veh, {})
	for q in list:
		var left: int = q[1]
		if not ship.is_empty() and Ships.is_ship(ship.item) and not ship.has("lent"):
			left = Game.add_to(ship.cargo, q[0], q[1], 0, ship.cargo.size())
			if left < q[1]: s.send(p, "got", [q[0], q[1] - left])
		if left > 0: s.give(p, q[0], left)
	if not ship.is_empty(): s.mark("ship", ship.id)
	s.did(p, "rock", "loose", 1)

## A ship flew into one: it breaks, nothing is won, and the shield pays.
func _bump(p: Dictionary, i: int, n: int) -> void:
	var ship: Dictionary = s.ships.get(p.veh, {})
	if p.b >= 0 or ship.is_empty() or ship.pilot != p.peer or i < 0 or i >= Drifters.all().size() or n < 0 or n >= Drifters.rocks(i).size() or gone.get(i, {}).has(n): return
	var rock: Array = Drifters.rocks(i)[n]
	if (Space.diff(p.pos, Drifters.all()[i].at) - rock[0]).length() > rock[1] + 900.0: return
	_break(i, n)
	s.part("space").harm(ship, float(Drifters.book().bump), {})

## Who is close to which swarm, and rocks that are there again.
func _swarms() -> void:
	for i in gone.keys():
		var back: Array = gone[i].keys().filter(func(n): return s.time >= gone[i][n])
		if back.is_empty(): continue
		for n in back: gone[i].erase(n)
		for p in s.players.values(): if by_swarm.get(p.id, -1) == i: s.send(p, "loose_back", [i, back])
	for p in s.players.values():
		if not p.ready: continue
		var i: int = Drifters.near(p.pos, Drifters.FAR + 3000.0) if p.b < 0 else by_swarm.get(p.id, -1) if Space.flat(Data.planets[p.b]) else -1
		if i == by_swarm.get(p.id, -1): continue
		by_swarm[p.id] = i
		if i >= 0: s.send(p, "loose_gone", [i, gone.get(i, {}).keys()])
	for id in by_swarm.keys(): if not s.by_id.has(id): by_swarm.erase(id)
