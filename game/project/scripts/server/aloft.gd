class_name Aloft
extends RefCounted
## Whoever leaves the game in a craft comes back inside it, in the same place, however they left: by the menu, a
## lost connection, a crash of their game or a sudden stop of the server.
##
## Players save `seat`: the craft they sit in and where it was, {} on foot. In space a place is kept as the offset
## from the closest world or station, so it stays right when that one moves. A ship that was flying when the last
## person aboard left waits outside the world: its `b` is AWAY and `away` is its place. Its owner can still call it.

const AWAY := -2
var s ## the server

func _init(server) -> void: s = server

# ------------------------------------------------------------------ what is remembered
## Is this ship off the ground, or off its pad?
func flying(ship: Dictionary) -> bool:
	if not Ships.is_ship(ship.item) or ship.b < -1: return false
	if ship.b < 0: return true
	var pl: Dictionary = Data.planets[ship.b]
	if pl.kind == "station":
		var pad := int(ship.get("pad", -1))
		return not ship.get("stored", false) and (pad < 0 or Space.dist(ship.pos, Station.pad(pad).pos) > 1.0)
	if ship.pos[1] > 256.0: return true
	s.yard.load_near(ship.b, ship.pos[0], ship.pos[2], 1.0)
	return ship.pos[1] - Ships.floor_at(s.world(ship.b), pl, int(floor(ship.pos[0])), int(floor(ship.pos[2])), ship.pos[1]) > 1.6

func spot(ship: Dictionary) -> Dictionary:
	var near: Dictionary = Space.nearest(ship.pos) if ship.b < 0 else Data.planets[ship.b]
	var pos: Array = ship.pos.duplicate()
	if ship.b < 0: for i in 3: pos[i] -= Space.POS[near.id][i]
	return {"near": near.id, "space": ship.b < 0, "pos": pos, "q": ship.q.slice(0, 4)}

## Keeps a player's seat up to date. Called before every save and every report.
func note(p: Dictionary) -> void:
	if not p.ready: return # they are leaving: what was noted then counts
	var ship: Dictionary = s.ships.get(p.veh, {}) if p.veh != "" else {}
	if ship.is_empty() or ship.b < -1 or p.veh.begins_with("game:"): # what a race lends is no seat to come back to
		p.seat = {}
		return
	p.seat = spot(ship)
	p.seat.id = ship.id
	p.seat.item = ship.item
	p.seat.air = flying(ship)
	var room: ServerPart = s.part("deck")
	if room.place(p) != null: # they walked around in there, or sat
		var on: int = room.bench(p)
		var at: Vector3 = Deck.seats(ship.item)[on][2] if on >= 0 else room.place(p)
		p.seat.deck = [at.x, at.y, at.z]
		p.seat.bench = on

## For the launcher: the ship somebody is flying or left the game in, or null.
## Positions are measured from the centre of `near`; over a planet for the moment when its turn is 0.
func report(p: Dictionary) -> Variant:
	note(p)
	if p.seat.is_empty() or not p.seat.air: return null
	var pl: Dictionary = Data.planets[Data.planet_index[p.seat.near]]
	var pos: Array = p.seat.pos.duplicate()
	var turn := Quaternion(p.seat.q[0], p.seat.q[1], p.seat.q[2], p.seat.q[3])
	turn = turn.normalized() if turn.length() > 0.01 else Quaternion.IDENTITY
	var world: bool = not p.seat.space and not Space.flat(pl)
	if not p.seat.space:
		pos = Space.to_space(pl, pos[0], pos[1], pos[2], 0.0)
		for i in 3: pos[i] -= Space.POS[pl.id][i]
	if world: turn = (Space.basis(pl, p.seat.pos[0], p.seat.pos[2], 0.0) * Basis(turn)).get_rotation_quaternion()
	if pl.kind == "belt": # the launcher does not know belts, it gets the closest world
		var at := []
		for i in 3: at.append(pos[i] + Space.POS[pl.id][i])
		for q in Data.planets: if q.kind != "belt" and (pl.kind == "belt" or Space.altitude(q, at) < Space.altitude(pl, at)): pl = q
		for i in 3: pos[i] = at[i] - Space.POS[pl.id][i]
	return {"item": p.seat.item, "name": Data.item_name(p.seat.item), "near": pl.id, "frame": "world" if world else "space", "pos": pos, "q": [turn.x, turn.y, turn.z, turn.w]}

# ------------------------------------------------------------------ leaving
## The last person aboard is gone in mid-flight.
func park(ship: Dictionary) -> void:
	ship.away = spot(ship)
	ship.b = AWAY
	if s.station: s.station.pad_freed(ship.id)
	s.mark("ship", ship.id)

## After a start of the server: nobody is aboard yet. Whoever was flying at a sudden stop finds the ship there.
func start() -> void:
	for ship in s.ships.values():
		if ship.pilot != 0 and (ship.b < 0 or flying(ship)) and ship.b != AWAY: park(ship)
		ship.pilot = 0
		ship.crew = []
		if ship.b == -1: s.station.adopt(ship, Station.spawn())

# ------------------------------------------------------------------ coming back
## Puts a returning player back into their seat. False when they were on foot. What the game needs to know is
## left in `p.back`; it goes out with the welcome.
func back(p: Dictionary) -> bool:
	if p.seat.is_empty(): return false
	var seat: Dictionary = p.seat
	p.seat = {}
	p.dirty = true
	var ship: Dictionary = s.ships.get(seat.id, {})
	var why := ""
	if ship.is_empty(): why = "The ship you were in is gone."
	elif not s.yard.may_fly(p, ship) and not (seat.has("deck") and s.part("deck").may_visit(p, ship) and (s.yard.used(ship) or not seat.air)): why = "The ship belongs to %s, and you may not fly it now." % ship.owner_name
	elif s.yard.busy(ship.id) or ship.get("stored", false): why = "Your ship is %s." % ("being brought to someone" if s.yard.busy(ship.id) else "in the station's hangar")
	elif ship.b == AWAY: _return(ship)
	elif ship.pilot != 0: # someone else aboard flew on
		if not seat.air and not seat.has("deck"): why = "Someone else is using the %s." % Data.item_name(ship.item)
		elif not seat.has("deck") and s.part("deck").seated(ship) >= int(Data.item(ship.item).vehicle.seats): why = "There is no free seat in the %s." % Data.item_name(ship.item)
	elif not seat.air and not _same_place(ship, seat): why = "The %s was moved while you were away." % Data.item_name(ship.item)
	if why != "":
		_on_foot(p, seat)
		p.back = {"why": why}
		return true
	if ship.pilot == 0 and s.yard.may_fly(p, ship): ship.pilot = p.peer
	else: ship.crew.append(p.peer)
	p.veh = ship.id
	var room: ServerPart = s.part("deck")
	p.deck = []
	p.bench = -1
	var n := -1
	if seat.has("deck") and Deck.has(ship.item):
		n = int(seat.get("bench", -1))
		if n >= Deck.seats(ship.item).size() or n >= 0 and not room.is_free(ship, n): n = -1
		p.deck = [ship.id] + seat.deck
		if n >= 0: room.sit(p, ship, n)
	elif ship.pilot != p.peer and Deck.has(ship.item): # somebody else flies now
		n = int(room.ride(p, ship).seat)
	p.b = ship.b
	p.pos = ship.pos.duplicate()
	p.q = ship.q.duplicate()
	s.mark("ship", ship.id)
	s.broadcast("ship", ship)
	p.back = {"id": ship.id, "pilot": ship.pilot == p.peer, "air": flying(ship)}
	if p.deck: p.back.merge({"deck": p.deck.slice(1), "seat": n})
	return true

func _same_place(ship: Dictionary, seat: Dictionary) -> bool:
	return ship.b >= 0 and not seat.space and Data.planets[ship.b].id == seat.near and Vector2(Space.wrap_dx(Data.planets[ship.b], ship.pos[0] - seat.pos[0]), ship.pos[2] - seat.pos[2]).length() < 40.0

func _on_foot(p: Dictionary, seat: Dictionary) -> void:
	var b: int = Data.planet_index.get(seat.near, -1)
	if seat.space or b < 0 or Space.flat(Data.planets[b]):
		p.b = Data.planet_index["meridian"]
		p.pos = Station.spawn()
	else:
		p.b = b
		p.pos = [seat.pos[0], s.ground(b, seat.pos[0], seat.pos[2]), seat.pos[2]]

## Brings a waiting ship back into the world, in a place where nothing touches it.
func _return(ship: Dictionary) -> void:
	var at: Dictionary = ship.away
	ship.erase("away")
	ship.q = at.q.duplicate()
	ship.pos = at.pos.duplicate()
	if not Data.planet_index.has(at.near):
		s.station.adopt(ship, Station.spawn())
		return
	var pl: Dictionary = Data.planets[Data.planet_index[at.near]]
	if at.space:
		ship.b = -1
		for i in 3: ship.pos[i] += Space.POS[pl.id][i]
		for i in 20:
			if not _crowded(ship): break
			ship.pos[1] += 30.0
		return
	ship.b = pl.index
	var w: GlobeWorld = s.world(ship.b)
	var f := Basis(Quaternion(ship.q[0], ship.q[1], ship.q[2], ship.q[3]).normalized()).z
	var yaw := atan2(f.x, f.z)
	s.yard.load_near(ship.b, ship.pos[0], ship.pos[2], Ships.radius(ship.item) + 2.0)
	if not Ships.is_ship(ship.item): # the box it drives with; up only if someone built here
		for i in 250:
			if not w.overlaps(int(floor(ship.pos[0])), int(floor(ship.pos[2])), Vector3(ship.pos[0] - floorf(ship.pos[0]), ship.pos[1] + 0.05, ship.pos[2] - floorf(ship.pos[2])), 1.0, 1.6): return
			ship.pos[1] += 1.0
		return
	var moved := false
	for i in 90: # somebody may have built here, or the land is new: straight up into the open
		var free: bool = ship.pos[1] > 256.0 or Ships.clear(w, ship.pos[0], ship.pos[1], ship.pos[2], yaw, ship.item, -0.5, Ships.spec(ship.item).high) and (not moved or Ships.open_above(w, ship.pos, yaw, ship.item))
		if free and not _crowded(ship):
			if moved: ship.pos[1] += 6.0
			return
		ship.pos[1] += 4.0
		moved = true

func _crowded(ship: Dictionary) -> bool:
	for q in s.ships.values():
		if q.b != ship.b or q.id == ship.id: continue
		var d := Space.diff(q.pos, ship.pos)
		if q.b >= 0: d.x = Space.wrap_dx(Data.planets[q.b], d.x)
		if absf(d.y) < 12.0 and Vector2(d.x, d.z).length() < Ships.radius(q.item) + Ships.radius(ship.item) + 2.0: return true
	return false
