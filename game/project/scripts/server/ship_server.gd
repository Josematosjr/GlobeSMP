class_name ShipServer
extends RefCounted
## Everything the server decides about ships: placing, boarding, calling them, and bringing them down safely.

const CALL_WAIT := 60 ## seconds between calls
const CALL_FAR := 300.0 ## blocks a ship must be away
var s ## the server
var ferries := {} ## ship id -> flight plan
var waiting := {} ## ship id -> {player, since, columns} while the ground around it loads

var aloft: Aloft ## ships whose people left the game

func _init(server) -> void:
	s = server
	aloft = Aloft.new(server)

## Vehicle pads and landing pads, part_garage.gd. Null only while the server starts.
var garage: ServerPart: get = _garage
func _garage() -> ServerPart:
	for q in s.parts: if q.name == "garage": return q
	return null
func landing_on(pad: String) -> bool:
	return waiting.values().any(func(k): return k.get("pad", "") == pad) or ferries.values().any(func(k): return k.get("pad", "") == pad)

func busy(id: String) -> bool: return ferries.has(id) or waiting.has(id)
func others(b: int, but := "") -> Array: # circles no ship may land in
	var out := []
	for q in s.ships.values(): if q.b == b and q.id != but: out.append([q.pos[0], q.pos[2], Ships.radius(q.item)])
	if garage: out.append_array(garage.taken(b))
	return out
func people(b: int) -> Array:
	var out := []
	for p in s.players.values(): if p.ready and p.started and p.b == b and p.veh == "": out.append([p.pos[0], p.pos[2], 1.5])
	return out
func load_near(b: int, x: float, z: float, r: float) -> void:
	var w: GlobeWorld = s.world(b)
	for cz in range(int(floor(z - r)) >> 5, (int(floor(z + r)) >> 5) + 1): for cx in range(int(floor(x - r)) >> 5, (int(floor(x + r)) >> 5) + 1): w.ensure(cx, cz)

# ------------------------------------------------------------------ calling a ship
func recall(p: Dictionary) -> void:
	var ship: Dictionary = s.ships.get(p.ship, {})
	if ship.is_empty() or not Ships.is_ship(ship.item):
		ship = {}
		for q in s.ships.values(): if q.owner == p.id and Ships.is_ship(q.item): ship = q
		p.ship = ship.get("id", "")
	if ship.is_empty():
		s.tell(p, "You don't have a ship yet.", "#ffd27a")
		return
	if p.b < 0 or p.veh != "": return
	var pl: Dictionary = Data.planets[p.b]
	if pl.kind == "station":
		if s.has_method("station_recall"): s.station_recall(p)
		else: s.tell(p, "Ships can't be called inside the station.", "#ffd27a")
		return
	if pl.kind == "belt" and ship.pilot == 0 and not busy(ship.id): return s.part("rocks").fetch(p, ship)
	if busy(ship.id):
		s.tell(p, "Your ship is on its way.", "#9ff0b0")
		return
	if used(ship):
		s.tell(p, "Someone is flying it." if ship.pilot != 0 else "Somebody is inside.", "#ffd27a")
		return
	var name_: String = Data.item_name(ship.item)
	if ship.b == p.b:
		var d := Vector3(Space.wrap_dx(pl, ship.pos[0] - p.pos[0]), ship.pos[1] - p.pos[1], ship.pos[2] - p.pos[2]).length()
		if d < CALL_FAR:
			s.tell(p, "The %s is only %d blocks away. You can call it from %d blocks or more." % [name_, d, CALL_FAR], "#ffd27a")
			return
	var now := int(Time.get_unix_time_from_system())
	var left: int = int(p.recall) + CALL_WAIT - now
	if left > 0 and left <= CALL_WAIT:
		s.tell(p, "You can call it again in %d seconds." % left, "#ffd27a")
		return
	# the ground here has to be loaded to choose a place
	load_near(p.b, p.pos[0], p.pos[2], 52.0)
	var pad: Dictionary = garage.landing(p, ship)
	var to: Array = pad.pos.duplicate() if not pad.is_empty() else Ships.find_spot(s.world(p.b), pl, p.pos[0], p.pos[2], ship.item, Ships.radius(ship.item) + 4.0, 48.0, p.yaw, others(p.b, ship.id) + people(p.b), p.pos[1], p.pos[1])
	if to.is_empty(): # in a forest: the nearest clearing
		load_near(p.b, p.pos[0], p.pos[2], 124.0)
		to = Ships.find_spot(s.world(p.b), pl, p.pos[0], p.pos[2], ship.item, 51.0, 114.0, p.yaw, others(p.b, ship.id) + people(p.b), -99.0, p.pos[1])
	if to.is_empty():
		s.tell(p, "There is no level, open ground here to land on. Try a clearer place.", "#ffd27a")
		return
	p.recall = now
	p.dirty = true
	waiting[ship.id] = {"player": p.id, "to": to, "since": Time.get_ticks_msec(), "sky": ship.b != p.b, "yaw": p.yaw, "pad": pad.get("id", "")}
	if s.has_method("pad_freed"): s.pad_freed(ship.id)
	_load_way(waiting[ship.id], ship, p.b)
	s.tell(p, "The %s is on its way%s." % [name_, "" if pad.is_empty() else " to the landing pad"], "#9ff0b0")

const LOAD_TIME := 2500 ## ms to wait for the land along the way. Where it isn't known the ship stays above everything.

## Asks for the land around both ends of the flight and along the way it comes in, all at once and off the main thread.
func _load_way(k: Dictionary, ship: Dictionary, b: int) -> void:
	var pl: Dictionary = Data.planets[b]
	var want := {}
	for e in [[k.to, Ferry.LOAD]] + ([[ship.pos, Ferry.LOAD_FROM]] if ship.b == b else []):
		var r: float = e[1]
		for cz in range(int(floor(e[0][2] - r)) >> 5, (int(floor(e[0][2] + r)) >> 5) + 1):
			for cx in range(int(floor(e[0][0] - r)) >> 5, (int(floor(e[0][0] + r)) >> 5) + 1): want[Vector2i(cx, cz)] = true
	var from := _comes_from(k, ship, b)
	var lane := Vector2(Space.wrap_dx(pl, from[0] - k.to[0]), from[2] - k.to[2])
	var far := lane.length()
	var d := Ferry.LOAD - 32.0
	while d < minf(Ferry.LANE, far):
		for side: float in [-32.0, 0.0, 32.0]:
			var at: Vector2 = Vector2(k.to[0], k.to[2]) + lane / far * d + lane.orthogonal() / far * side
			want[Vector2i(int(floor(at.x)) >> 5, int(floor(at.y)) >> 5)] = true
		d += 16.0
	k.land = s.hold_land(b, want.keys())

func _loaded(k: Dictionary, b: int) -> bool:
	if b < 0 or Time.get_ticks_msec() - k.since > LOAD_TIME: return true
	var w: GlobeWorld = s.world(b)
	k.land = k.land.filter(func(c: Vector2i) -> bool: return not w.is_loaded(c.x << 5, c.y << 5))
	return k.land.is_empty()

## Where it appears: where it stands, or out of the sky the way its owner was looking.
func _comes_from(k: Dictionary, ship: Dictionary, b: int) -> Array:
	return ship.pos.duplicate() if ship.b == b and not k.sky else [k.to[0] - sin(k.yaw + 0.4) * 1000.0, 262.0, k.to[2] - cos(k.yaw + 0.4) * 1000.0]

func _start(id: String, k: Dictionary) -> void:
	var ship: Dictionary = s.ships.get(id, {})
	var p: Dictionary = s.by_id.get(k.player, {})
	if ship.is_empty() or p.is_empty() or ship.pilot != 0: return
	var b: int = p.b if p.b >= 0 and Data.planets[p.b].kind != "station" else -1
	if b < 0: return
	var pl: Dictionary = Data.planets[b]
	var w: GlobeWorld = s.world(b)
	load_near(b, k.to[0], k.to[2], 52.0)
	var pad_yaw := 0.0
	if k.pad != "": # still there and free?
		var pad: Dictionary = garage.landing(p, ship)
		k.pad = pad.get("id", "")
		if k.pad != "":
			k.to = pad.pos.duplicate()
			pad_yaw = pad.yaw
	if k.pad == "" and not k.get("firm", false): k.to = Ships.find_spot(w, pl, k.to[0], k.to[2], ship.item, 0.0, 36.0, 0.0, others(b, id) + people(b), k.to[1], k.to[1]) # still free?
	if k.to.is_empty():
		s.tell(p, "The landing place was blocked, so your ship turned back.", "#ffd27a")
		p.recall = 0
		return
	var f := Basis(Quaternion(ship.q[0], ship.q[1], ship.q[2], ship.q[3]).normalized()).z
	var yaw := atan2(f.x, f.z)
	var sky: bool = k.sky or ship.b != b
	if not sky: # parked under a roof or in a cave: it comes from orbit instead, so nobody loses a ship
		load_near(b, ship.pos[0], ship.pos[2], 14.0)
		sky = not Ships.open_above(w, ship.pos, yaw, ship.item)
	k.sky = sky
	var from := _comes_from(k, ship, b)
	var faces := []
	if k.pad != "": for i in 4: faces.append(pad_yaw + i * PI / 2)
	ship.b = b
	var plan := Ferry.make(w, pl, id, ship.item, from, yaw, k.to, s.time, false, sky, 0.0, [p.pos[0], p.pos[2]], faces)
	plan.pad = k.pad
	s.say("Called ship: land ready after %d ms, flight takes %.1f s" % [Time.get_ticks_msec() - k.since, plan.time])
	fly(ship, plan)

func fly(ship: Dictionary, plan: Dictionary) -> void:
	ferries[ship.id] = plan
	# saved as already there, so a crash or restart in the middle never leaves a ship in the air
	ship.pos = plan.to.duplicate()
	var q := Quaternion(Vector3.UP, plan.yaw)
	ship.q = [q.x, q.y, q.z, q.w]
	s.mark("ship", ship.id)
	s.broadcast("ferry", plan)
	s.broadcast("ship", ship)

## A landing place for a ship that has to come down: level ground close by, then further away, and in
## dense forest or a city on top of whatever is highest below it.
func _any_spot(b: int, x: float, z: float, item: String, id: String, y := 999.0) -> Array:
	var pl: Dictionary = Data.planets[b]
	var w: GlobeWorld = s.world(b)
	var taken := others(b, id) + people(b)
	for r in [[0.0, 54.0], [57.0, 120.0]]:
		load_near(b, x, z, r[1] + 10.0)
		var to := Ships.find_spot(w, pl, x, z, item, r[0], r[1], 0.0, taken, -99.0, y)
		if not to.is_empty(): return to
	var n := int(ceil(Ships.radius(item))) + 1
	var top := 1.0
	for dz in range(-n, n + 1): for dx in range(-n, n + 1): top = maxf(top, Ships.floor_at(w, pl, int(floor(x)) + dx, clampi(int(floor(z)) + dz, 0, pl.depth - 1), y))
	return [x, top, z]

## Out of the yard of a town, to the closest open ground around it.
func make_room(ship: Dictionary, from: Array) -> void:
	var pl: Dictionary = Data.planets[ship.b]
	var w: GlobeWorld = s.world(ship.b)
	load_near(ship.b, from[0], from[2], 130.0)
	var to := Ships.find_spot(w, pl, from[0], from[2], ship.item, 24.0, 120.0, 0.0, others(ship.b, ship.id) + people(ship.b), -99.0, from[1] + 30.0)
	if to.is_empty(): return
	var f := Basis(Quaternion(ship.q[0], ship.q[1], ship.q[2], ship.q[3]).normalized()).z
	var plan := Ferry.make(w, pl, ship.id, ship.item, ship.pos.duplicate(), atan2(f.x, f.z), to, s.time)
	plan.quiet = true
	fly(ship, plan)

## A ship whose pilot is gone comes down by itself.
func bring_down(ship: Dictionary) -> void:
	if ship.b < 0 or ship.pilot != 0 or busy(ship.id): return
	var pl: Dictionary = Data.planets[ship.b]
	if Space.flat(pl) or not Ships.is_ship(ship.item): return
	load_near(ship.b, ship.pos[0], ship.pos[2], 14.0)
	var w: GlobeWorld = s.world(ship.b)
	if ship.pos[1] < 256:
		if ship.pos[1] - Ships.floor_at(w, pl, int(floor(ship.pos[0])), int(floor(ship.pos[2])), ship.pos[1]) < 1.6: return
		var n := int(Ships.radius(ship.item))
		for dz in range(-n, n + 1): for dx in range(-n, n + 1): # it may rest on a slope, with a hollow under its middle
			if absf(ship.pos[1] - Ships.floor_at(w, pl, int(floor(ship.pos[0])) + dx, int(floor(ship.pos[2])) + dz, ship.pos[1])) < 1.1: return
	var to := _any_spot(ship.b, ship.pos[0], ship.pos[2], ship.item, ship.id, ship.pos[1])
	load_near(ship.b, to[0], to[2], Ferry.LOAD_FROM)
	var f := Basis(Quaternion(ship.q[0], ship.q[1], ship.q[2], ship.q[3]).normalized()).z
	var from: Array = ship.pos.duplicate()
	from[1] = minf(from[1], 420.0)
	fly(ship, Ferry.make(w, pl, ship.id, ship.item, from, atan2(f.x, f.z), to, s.time, true))

func tick() -> void:
	for id in waiting.keys():
		var k: Dictionary = waiting[id]
		if not _loaded(k, s.by_id[k.player].b if s.by_id.has(k.player) else -1): continue
		waiting.erase(id)
		_start(id, k)
	for id in ferries.keys():
		var plan: Dictionary = ferries[id]
		if not s.ships.has(id):
			ferries.erase(id)
			continue
		var o := Ferry.at(plan, s.time)
		if o.done:
			ferries.erase(id)
			s.broadcast("ship", s.ships[id])
			var own: Dictionary = s.by_id.get(s.ships[id].owner, {})
			if not own.is_empty() and not plan.get("quiet", false): s.tell(own, "The %s has landed." % Data.item_name(plan.item), "#9ff0b0")
		elif o.part == 4 and plan.hold < 10.0: # someone stands on the landing spot: wait above, up to 10 seconds
			for q in people(plan.b):
				if Vector2(Space.wrap_dx(Data.planets[plan.b], q[0] - plan.to[0]), q[1] - plan.to[2]).length() < Ships.radius(plan.item) - 0.5:
					plan.hold = maxf(plan.hold, s.time - plan.t0 - plan.spool - plan.wait * Ferry.DT + 0.5)
					s.broadcast("ferry", plan)
					break

## Players can't build in the path of a ship that is flying by itself.
func in_way(b: int, x: int, y: int, z: int) -> bool:
	for plan in ferries.values(): if plan.b == b and Ferry.blocks_way(plan, Data.planets[b], s.time, x, y, z): return true
	return false

## Anything else that changes blocks (commands, regrowing trees) makes the ship find a new way from where it is.
## `ch` is [x, y, z, block, ...].
func changed(b: int, ch: PackedInt32Array) -> void:
	for sid in ferries.keys():
		var plan: Dictionary = ferries[sid]
		if plan.b != b: continue
		var hit := false
		for i in range(0, ch.size(), 4):
			if Data.blocks[ch[i + 3]].solid and Ferry.blocks_way(plan, Data.planets[b], s.time, ch[i], ch[i + 1], ch[i + 2]):
				hit = true
				break
		if not hit: continue
		var o := Ferry.at(plan, s.time)
		var ship: Dictionary = s.ships[sid]
		var pl: Dictionary = Data.planets[b]
		ferries.erase(sid)
		var to := _any_spot(b, plan.to[0], plan.to[2], ship.item, sid, plan.to[1])
		fly(ship, Ferry.make(s.world(b), pl, sid, ship.item, o.pos, o.yaw, to, s.time, true, false, o.speed))

# ------------------------------------------------------------------ placing and riding
func place(p: Dictionary, x: int, y: int, z: int) -> void:
	var it: Array = p.inv[p.slot]
	var v: Dictionary = Data.item(it[0]).vehicle
	if not s.reach_ok(p, x, y, z): return
	if v.kind != "ship": # with its pad
		garage.place(p, it[0])
		return
	var pl: Dictionary = Data.planets[p.b]
	var yaw: float = p.yaw
	var pos := []
	if pl.kind == "station":
		s.station_place(p)
		return
	else:
		load_near(p.b, p.pos[0], p.pos[2], 42.0)
		pos = Ships.find_spot(s.world(p.b), pl, p.pos[0], p.pos[2], it[0], Ships.radius(it[0]) + 1.0, 30.0, yaw, others(p.b) + people(p.b), p.pos[1], p.pos[1])
		if pos.is_empty():
			s.tell(p, "The %s needs level, open ground. Try a clearer place." % Data.item_name(it[0]), "#ffd27a")
			return
	var id: String = s.new_id()
	var cargo := []
	cargo.resize(int(v.get("cargo", 9)))
	var q := Quaternion(Vector3.UP, yaw)
	s.ships[id] = {"id": id, "item": it[0], "owner": p.id, "owner_name": p.name, "b": p.b, "pos": pos, "q": [q.x, q.y, q.z, q.w], "cargo": cargo, "pilot": 0, "crew": []}
	s.part("space").unpacked(p, s.ships[id])
	s.part("deck").unpacked(p, s.ships[id])
	p.ship = id
	Game.take_slot(p.inv, p.slot, 1)
	p.inv_dirty = true
	s.mark("ship", id)
	s.broadcast("ship", s.ships[id])

func used(ship: Dictionary) -> bool: return ship.pilot != 0 or not ship.crew.is_empty() ## at the controls, in a seat or in the room inside

func may_fly(p: Dictionary, ship: Dictionary) -> bool:
	return ship.owner == p.id or p.role == "admin" or (p.nation != "" and s.nations.nation_of_id(ship.owner) == p.nation) or s.part("jobs").rides(p, ship)

func board(p: Dictionary, a: Array) -> void:
	var ship: Dictionary = s.ships.get(str(a[0]), {})
	if ship.is_empty() or p.veh != "" or ship.b != p.b or p.b < 0: return
	if busy(ship.id):
		s.tell(p, "Wait until it has landed.", "#ffd27a")
		return
	if Vector3(Space.wrap_dx(Data.planets[p.b], ship.pos[0] - p.pos[0]), ship.pos[1] - p.pos[1], ship.pos[2] - p.pos[2]).length() > 6.0 + Ships.radius(ship.item): return
	if ship.get("stored", false) or ship.get("yard", "") != "": # there is no way to fly out of the hangar's hall
		s.station.launch(p, ship.id)
		return
	var guest: bool = not may_fly(p, ship) and s.part("deck").may_ride(p, ship)
	if not may_fly(p, ship) and not guest:
		s.tell(p, "This belongs to %s. Join their nation to fly together." % ship.owner_name, "#ffd27a")
		return
	var seats := int(Data.item(ship.item).vehicle.seats)
	var room: bool = (guest or ship.pilot != 0) and s.part("deck").may_ride(p, ship) # they sit down in there
	if room and s.part("deck").free_seat(ship) < 0 or not room and ship.pilot != 0 and s.part("deck").seated(ship) >= seats:
		s.tell(p, "No free seat.", "#ffd27a")
		return
	if ship.pilot == 0 and not guest: ship.pilot = p.peer
	else: ship.crew.append(p.peer)
	p.veh = ship.id
	p.deck = []
	var where: Dictionary = s.part("deck").ride(p, ship) if room else {}
	p.dirty = true
	s.mark("ship", ship.id)
	p.pos = ship.pos.duplicate()
	p.q = ship.q.duplicate()
	if ship.pilot == p.peer and ship.owner == p.id and Data.item(ship.item).vehicle.kind == "ship": p.ship = ship.id
	s.broadcast("ship", ship)
	s.send(p, "aboard", {"id": ship.id, "pilot": ship.pilot == p.peer}.merged(where))
	if Data.item(ship.item).vehicle.kind == "ship": s.tut(p, "enter_ship", "", 1)

## `gone`: they left the game. A ship in flight then waits for them instead of landing.
func leave(p: Dictionary, gone := false) -> void:
	if p.veh == "": return
	var ship: Dictionary = s.ships.get(p.veh, {})
	p.veh = ""
	p.dirty = true
	if ship.is_empty(): return
	ship.crew.erase(p.peer)
	if ship.pilot == p.peer:
		ship.pilot = s.part("deck").next(ship)
		if ship.pilot != 0 and s.players.has(ship.pilot): s.send(s.players[ship.pilot], "aboard", {"id": ship.id, "pilot": true, "air": aloft.flying(ship)})
		if s.players.has(ship.pilot) and s.part("deck").place(s.players[ship.pilot]) != null: s.tell(s.players[ship.pilot], "The controls are free. The ship is yours to fly now.", "#ffd27a")
		if gone and ship.pilot == 0 and aloft.flying(ship): aloft.park(ship)
		elif ship.pilot == 0 and ship.b < 0:
			# left in open space: the autopilot brings it to the station
			s.station.adopt(ship, Station.spawn())
			p.b = ship.b
			p.pos = Station.spawn()
	s.mark("ship", ship.id)
	s.broadcast("ship", ship)
	bring_down(ship)

func pack(p: Dictionary, a: Array) -> void:
	var ship: Dictionary = s.ships.get(str(a[0]), {})
	if ship.is_empty() or ship.pilot != 0 or ship.b != p.b or ship.owner != p.id or busy(ship.id): return
	var why: String = s.part("deck").why_not(ship)
	if why != "":
		s.tell(p, why, "#ffd27a")
		return
	for c in ship.cargo:
		if c:
			s.tell(p, "Empty the hold first.", "#ffd27a")
			return
	if s.give(p, ship.item, 1) > 0: return
	s.part("space").packed(p, ship)
	s.part("deck").packed(p, ship)
	s.ships.erase(ship.id)
	s.mark("ship", ship.id)
	if p.ship == ship.id: p.ship = ""
	s.broadcast("ship_gone", ship.id)
	if s.has_method("pad_freed"): s.pad_freed(ship.id)
	garage.packed(ship)
