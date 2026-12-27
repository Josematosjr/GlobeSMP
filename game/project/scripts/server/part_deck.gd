extends ServerPart
## The room inside a large ship, see deck.gd. Whoever walks around in there is aboard like anybody in a seat: `veh` is the
## ship, and `deck` is [ship, x, y, z], where they stand in the ship's own metres. So the ship can fly meanwhile. The pilot
## stays the pilot when they get up: their game goes on flying it, by the autopilot or at a halt, until they or somebody
## else with the right to fly takes the seat.
##
## What belongs to the room is saved with the ship, `ship.room`: "light", "cloth", "guests" (0 nobody, 1 friends and
## nation, 2 everybody) and "shelf", the things shown there.

const LIGHTS := ["warm", "bright", "dim"]
const CLOTHS := ["ember", "ocean", "forest", "dusk"]
const SHELF := 3
const NEW := {"light": "warm", "cloth": "ember", "guests": 1, "shelf": [null, null, null]}

func fresh() -> Dictionary: return {"bed": "", "rooms": {}} # the ship they slept in, and rooms of ships that are packed up
func acts() -> Dictionary: return {"deck": 1}

## Where they stand in the ship they are in, null in a seat or on foot.
func place(p: Dictionary) -> Variant:
	var d: Array = p.get("deck", [])
	return Vector3(d[1], d[2], d[3]) if p.veh != "" and d.size() == 4 and d[0] == p.veh else null
func walks(peer: int) -> bool: return s.players.has(peer) and place(s.players[peer]) != null
func seated(ship: Dictionary) -> int: return ([ship.pilot] + ship.crew).filter(func(q): return q != 0 and not walks(q)).size()

func room(ship: Dictionary) -> Dictionary:
	if not ship.has("room"): ship.room = NEW.duplicate(true)
	return ship.room
func may_visit(p: Dictionary, ship: Dictionary) -> bool:
	if s.yard.may_fly(p, ship): return true
	var g := int(ship.get("room", NEW).guests)
	return g == 2 or g == 1 and s.friends.ok(p.id, ship.owner)

## Who flies when the pilot is gone: somebody in a seat, or else somebody who walks around. In the air a guest has to do.
func next(ship: Dictionary) -> int:
	var best := 0
	var most := -1
	for q in ship.crew:
		if not s.players.has(q): continue
		var fit: int = int(s.yard.may_fly(s.players[q], ship)) * 2 + int(not walks(q))
		if fit > most and (fit > 1 or s.yard.aloft.flying(ship)):
			most = fit
			best = q
	ship.crew.erase(best)
	return best

# ------------------------------------------------------------------ in, out, up and down
func act(p: Dictionary, _kind: String, a: Array) -> void:
	var what := str(a[0])
	var more: Variant = a[1] if a.size() > 1 else ""
	if what == "in": return _in(p, str(more))
	var ship: Dictionary = s.ships.get(p.veh, {})
	if ship.is_empty() or not Deck.has(ship.item): return
	if what == "up":
		if place(p) == null: _stand(p, ship, Deck.PLANS[ship.item].helm)
		return
	if place(p) == null: return
	var near := func(spot: String) -> bool: return _off(ship, place(p), spot)
	match what:
		"helm": if near.call("helm"): _sit(p, ship)
		"out": if near.call("door"): _out(p, ship, a)
		"rest": if near.call("bed"): _rest(p, ship)
		"hold":
			if s.yard.may_fly(p, ship): s.act_hold(p, [ship.id])
			else: s.tell(p, "The hold belongs to %s." % ship.owner_name, "#ffd27a")
		"shelf": if near.call("shelf"): _shelf(p, ship)
		"light", "cloth", "guests":
			if not s.yard.may_fly(p, ship) or what == "guests" and ship.owner != p.id: return
			if what == "guests" and not (more is int or more is float) or what != "guests" and more not in (LIGHTS if what == "light" else CLOTHS): return
			room(ship)[what] = clampi(int(more), 0, 2) if what == "guests" else str(more)
			_changed(ship)

func _changed(ship: Dictionary) -> void:
	s.mark("ship", ship.id)
	s.broadcast("ship", ship)

func _off(ship: Dictionary, at: Vector3, spot: String) -> bool:
	var o: Array = Deck.PLANS[ship.item].spots[spot]
	return Vector2(o[0].x - at.x, o[0].z - at.z).length() < float(o[2]) + 0.6

func _stand(p: Dictionary, ship: Dictionary, at: Vector3) -> void: p.deck = [ship.id, at.x, at.y, at.z]

func _in(p: Dictionary, id: String) -> void:
	var ship: Dictionary = s.ships.get(id, {})
	if ship.is_empty() or p.veh != "" or p.b < 0 or ship.b != p.b or not Deck.has(ship.item) or ship.has("lent"): return
	if Vector3(Space.wrap_dx(Data.planets[p.b], ship.pos[0] - p.pos[0]), ship.pos[1] - p.pos[1], ship.pos[2] - p.pos[2]).length() > 6.0 + Ships.radius(ship.item): return
	var why := ""
	if s.yard.busy(ship.id) or s.yard.aloft.flying(ship): why = "Wait until it has landed."
	elif ship.get("yard", "") != "" or ship.get("stored", false): why = "The door is shut while the ship stands in the hangar."
	elif not may_visit(p, ship): why = "%s keeps the door of this ship shut." % ship.owner_name
	elif ship.crew.size() >= int(Data.item(ship.item).vehicle.seats) + 6: why = "It is full."
	else: for q in s.parts: if why == "": why = q.tied(p)
	if why != "": return s.tell(p, why, "#ffd27a")
	if ship.pilot == 0 and s.yard.may_fly(p, ship): ship.pilot = p.peer
	else: ship.crew.append(p.peer)
	p.veh = ship.id
	p.dirty = true
	p.pos = ship.pos.duplicate()
	p.q = ship.q.duplicate()
	if ship.pilot == p.peer and ship.owner == p.id: p.ship = ship.id
	var plan: Dictionary = Deck.PLANS[ship.item]
	_stand(p, ship, plan.door)
	_changed(ship)
	s.send(p, "aboard", {"id": ship.id, "pilot": ship.pilot == p.peer, "deck": p.deck.slice(1), "yaw": plan.door_yaw})
	if ship.owner == p.id: s.tut(p, "enter_ship", "", 1)

func _sit(p: Dictionary, ship: Dictionary) -> void:
	if not s.yard.may_fly(p, ship) and ship.pilot != p.peer: return s.tell(p, "%s decides who flies this ship." % ship.owner_name, "#ffd27a")
	if ship.pilot == p.peer:
		p.deck = []
		return s.send(p, "deck", {"k": "sit"})
	var other: int = ship.pilot
	if other != 0 and not walks(other): # the seat beside the pilot
		if seated(ship) >= int(Data.item(ship.item).vehicle.seats): return s.tell(p, "No free seat.", "#ffd27a")
	else:
		ship.crew.erase(p.peer)
		ship.pilot = p.peer
		if s.players.has(other):
			ship.crew.append(other)
			s.send(s.players[other], "aboard", {"id": ship.id, "pilot": false})
			s.tell(s.players[other], "%s is at the controls now." % p.name, "#9ff0b0")
	p.deck = []
	_changed(ship)
	s.send(p, "aboard", {"id": ship.id, "pilot": ship.pilot == p.peer, "air": s.yard.aloft.flying(ship), "sit": true})

func _out(p: Dictionary, ship: Dictionary, a: Array) -> void:
	if s.yard.busy(ship.id) or s.yard.aloft.flying(ship): return s.tell(p, "The airlock stays shut in flight. Land first.", "#ffd27a")
	p.deck = []
	s.act_exit(p, a.slice(1) if a.size() == 4 and a.slice(1).all(func(v): return (v is float or v is int) and is_finite(v)) else [])

# ------------------------------------------------------------------ living there
func _rest(p: Dictionary, ship: Dictionary) -> void:
	mine(p).bed = ship.id
	p.dirty = true
	s.send(p, "deck", {"k": "rest"})
	s.tell(p, "You will come back to this ship from now on, whenever it stands on the ground.", "#9ff0b0")

## They slept somewhere else since.
func forget(p: Dictionary) -> void: if mine(p).get("bed", "") != "":
	mine(p).bed = ""
	p.dirty = true

func wake(p: Dictionary) -> Dictionary:
	var ship: Dictionary = s.ships.get(mine(p).get("bed", ""), {})
	if ship.is_empty() or ship.b < 0 or ship.get("stored", false) or ship.get("yard", "") != "" or s.yard.busy(ship.id) or not may_visit(p, ship) or s.yard.aloft.flying(ship): return {}
	var pl: Dictionary = Data.planets[ship.b]
	if pl.kind == "station": return {"b": ship.b, "pos": Station.pad(int(ship.get("pad", 0))).exit.duplicate()}
	var f := Basis(Quaternion(ship.q[0], ship.q[1], ship.q[2], ship.q[3]).normalized())
	var w: GlobeWorld = s.world(ship.b)
	var r := Ships.radius(ship.item) + 1.5
	s.yard.load_near(ship.b, ship.pos[0], ship.pos[2], r + 2.0)
	for d: Vector3 in [f.x, -f.x, f.z, -f.z]:
		var x: float = ship.pos[0] + d.x * r
		var z: float = ship.pos[2] + d.z * r
		for up in [0, 1, -1, 2, -2, 3, -3]:
			var y: int = int(floor(ship.pos[1] + 0.1)) + up
			var full := func(i: int) -> bool: return Data.blocks[maxi(0, w.get_block(int(floor(x)), y + i, int(floor(z))))].solid
			if not full.call(0) and not full.call(1) and full.call(-1): return {"b": ship.b, "pos": [x, float(y), z]}
	return {}

## The thing in the hand goes onto the shelf, or with an empty hand the last one comes back.
func _shelf(p: Dictionary, ship: Dictionary) -> void:
	if not s.yard.may_fly(p, ship): return s.tell(p, "These belong to %s." % ship.owner_name, "#ffd27a")
	var on: Array = room(ship).shelf
	var held: Variant = p.inv[p.slot]
	if held == null:
		for i in range(SHELF - 1, -1, -1):
			if on[i] == null: continue
			if s.give(p, on[i][0], 1, on[i][2] if on[i].size() > 2 else 0) > 0: return
			on[i] = null
			return _changed(ship)
		return s.tell(p, "Take something into your hand to put it on the shelf.", "#ffd27a")
	var free := on.find(null)
	if free < 0: return s.tell(p, "The shelf is full. With an empty hand you take the last thing back.", "#ffd27a")
	on[free] = [held[0], 1] + held.slice(2)
	Game.take_slot(p.inv, p.slot, 1)
	p.inv_dirty = true
	p.dirty = true
	_changed(ship)

## The room of a packed ship waits with its owner. The shelf has to be empty, like the hold.
func why_not(ship: Dictionary) -> String:
	if ship.pilot != 0 or ship.crew.size(): return "Somebody is inside."
	return "Take your things off the shelf first." if ship.has("room") and ship.room.shelf.any(func(q): return q != null) else ""
func packed(p: Dictionary, ship: Dictionary) -> void:
	if not ship.has("room"): return
	mine(p).get_or_add("rooms", {})[ship.item] = ship.room
	p.dirty = true
func unpacked(p: Dictionary, ship: Dictionary) -> void:
	var kept: Dictionary = mine(p).get("rooms", {})
	if not kept.has(ship.item): return
	ship.room = kept[ship.item]
	kept.erase(ship.item)
	p.dirty = true
