class_name Yards
extends RefCounted
## The shipyard in the world: a ship is only changed while it stands in a yard, and its owner walks around it. In the hangar
## of the station the ship floats in through the mouth and settles on a lift; in towns with a mechanic it has to be landed
## there. What a yard can do and what it costs: data/space.json. The rules both sides share: refit.gd.

const NEAR := 45.0 ## blocks between the owner and the ship while something is changed
const STAY := 80.0 ## an owner further away than this has left
const PATIENCE := 25.0 ## seconds until the ship of somebody who left goes back to its pad
const HIGH := 9.6 ## how high above the floor it floats in, over a ship on the other lift
const MOUTH := 47.0 ## from the middle of the hall to its opening

var s ## the server
var away := {} ## ship id -> seconds without its owner

func _init(server) -> void: s = server

func on(lift: String) -> Dictionary:
	for q in s.ships.values(): if q.get("yard", "") == lift: return q
	return {}

func act(p: Dictionary, a: Array) -> void: # what, more
	if a.is_empty() or not a.all(func(v): return v is String): return
	match a[0]:
		"bring": bring(p, a[1] if a.size() > 1 else "")
		"away":
			var ship: Dictionary = s.station.own_ship(p)
			if not ship.is_empty() and ship.get("yard", "") != "": leave(ship)
		"refit", "paint", "decal", "trail", "lights", "repair", "fuel":
			if a.size() < 3: return
			var ship := _here(p, a[2])
			if ship.is_empty(): return
			match a[0]:
				"refit": _build(p, ship, a[1])
				"paint", "decal", "trail", "lights": _look(p, ship, a[0], a[1])
				"repair": _repair(p, ship)
				"fuel": _fuel(p, ship)

func _tell(p: Dictionary, t: String) -> void: s.tell(p, t, "#ffd27a")

# ------------------------------------------------------------------ the lifts of the station
## The player's ship comes onto a lift in the hangar, from wherever it is.
func bring(p: Dictionary, want := "") -> void:
	if not s.station.here(p) or p.veh != "": return
	var ship: Dictionary = s.station.own_ship(p)
	if ship.is_empty(): return _tell(p, "You don't have a ship yet.")
	if s.yard.used(ship): return _tell(p, "Someone is flying your ship." if ship.pilot != 0 else "Somebody is inside your ship.")
	if ship.get("yard", "") != "": return _tell(p, "Your ship is on %s in the Storage Hangar." % Refit.lift(ship.yard).name)
	if s.yard.busy(ship.id): return _tell(p, "Your ship is still flying.")
	var free := ""
	for q in Refit.lifts():
		var there := on(q.id)
		if there.is_empty() and not _coming_out(q): free = q.id if free == "" or q.id == want else free
		elif away.get(there.get("id", ""), 0.0) > 3.0: leave(there)
	if free == "": return _tell(p, "Both lifts are taken. Try again in a moment.")
	s.station.pad_freed(ship.id)
	ship.b = Station.body()
	ship.yard = free
	ship.stored = false
	ship.pad = -1
	away.erase(ship.id)
	var to: Array = Refit.lift(free).pos
	var x: float = 256.0 + MOUTH
	var plan := Ferry.along(Data.planets[ship.b], ship.id, ship.item, [Vector3(x + 60, to[1] + HIGH + 3.0, to[2] + 14.0), Vector3(x + 26, to[1] + HIGH, to[2]), Vector3(x, to[1] + HIGH, to[2]), Vector3(to[0], to[1] + HIGH, to[2]), Vector3(to[0], to[1], to[2])], s.time, 16.0)
	plan.quiet = true
	s.yard.fly(ship, plan)
	s.tell(p, "Your %s is coming in to %s in the Storage Hangar." % [Data.item_name(ship.item), Refit.lift(free).name], "#9ff0b0")
	s.did(p, "yard", free, 1)

## Is a ship still rising from this lift?
func _coming_out(q: Dictionary) -> bool:
	return s.yard.ferries.values().any(func(f): return f.get("out", "") == q.id and s.time < f.t0 + 6.0)

## Off the lift and out of the hall. Then the station finds a pad for it.
func leave(ship: Dictionary) -> void:
	var q := Refit.lift(ship.get("yard", ""))
	if q.is_empty() or s.yard.busy(ship.id): return
	var from: Array = q.pos
	var x: float = 256.0 + MOUTH
	ship.yard = ""
	away.erase(ship.id)
	var plan := Ferry.along(Data.planets[ship.b], ship.id, ship.item, [Vector3(from[0], from[1], from[2]), Vector3(from[0], from[1] + HIGH, from[2]), Vector3(x, from[1] + HIGH, from[2]), Vector3(x + 26, from[1] + HIGH, from[2]), Vector3(x + 70, from[1] + HIGH + 6.0, from[2] + 20.0)], s.time, 0.0, float(q.yaw))
	plan.quiet = true
	plan.out = q.id
	s.yard.fly(ship, plan)

## Twice a second: whoever leaves the hangar doesn't keep a lift.
func tick(dt: float) -> void:
	for ship in s.ships.values():
		if ship.get("yard", "") == "": continue
		var q := Refit.lift(ship.yard)
		if q.is_empty() or ship.pilot != 0 or ship.b != Station.body():
			ship.yard = ""
			continue
		var p: Dictionary = s.by_id.get(ship.owner, {})
		if not p.is_empty() and p.b == ship.b and absf(p.pos[1] - q.pos[1]) < 20.0 and Space.dist(p.pos, q.pos) < STAY: away.erase(ship.id)
		else:
			away[ship.id] = away.get(ship.id, 0.0) + dt
			if away[ship.id] > PATIENCE: leave(ship)

# ------------------------------------------------------------------ the work
## The ship that stands in a yard with its owner beside it, or {} after saying what is wrong.
func _here(p: Dictionary, id: String) -> Dictionary:
	var ship: Dictionary = s.ships.get(id, {})
	var why := ""
	if ship.is_empty() or not Ships.is_ship(ship.item) and not Refit.is_boat(ship.item) or ship.has("lent"): why = "The mechanic only works on ships of your own."
	elif ship.owner != p.id: why = "Only its owner can have it changed."
	elif Refit.is_boat(ship.item) and Refit.yard(ship).is_empty(): why = "Bring your boat back to its dock first."
	elif s.yard.used(ship) or s.yard.busy(ship.id): why = "It has to stand still for that."
	elif Refit.yard(ship).is_empty(): why = "Bring your ship to a mechanic or a shipyard first."
	elif ship.b != p.b or Vector3(Space.wrap_dx(Data.planets[p.b], ship.pos[0] - p.pos[0]), ship.pos[1] - p.pos[1], ship.pos[2] - p.pos[2]).length() > NEAR: why = "Go to your ship for that."
	if why == "": return ship
	_tell(p, why)
	return {}

func _build(p: Dictionary, ship: Dictionary, what: String) -> void:
	if what not in Refit.parts(ship.item): return
	var n := Refit.level(ship, what)
	if n >= Refit.steps(what).size(): return
	var yard := Refit.yard(ship)
	if n >= int(yard.does.get(what, 0)): return _tell(p, "%s can't build that in. %s" % [yard.name, "Try the shipyard of a larger town, or the station." if yard.tier < 2 else "The station's shipyard can."])
	var o: Dictionary = Refit.steps(what)[n]
	if p.mode != "creative":
		for q in o.parts: if Game.count_of(p.inv, q[0]) < int(q[1]): return _tell(p, "%s needs %d %s." % [o.name, int(q[1]), Data.item_name(q[0])])
		if o.has("credits") and not s.part("trade").charge(p, int(o.credits), "ship"): return
		for q in o.parts: Game.take_from(p.inv, q[0], int(q[1]))
		p.inv_dirty = true
	var fit: Dictionary = ship.get("fit", {})
	fit[what] = n + 1
	ship.fit = fit
	done(p, ship, what)

## Paint, emblem, trail and lights: what only looks good.
func _look(p: Dictionary, ship: Dictionary, what: String, id: String) -> void:
	var o: Dictionary = Refit.looks(what).get(id, {})
	if o.is_empty() or Refit.look(ship.get("fit", {}), what) == id: return
	if Refit.is_boat(ship.item): # at a dock the owner does it with a dye
		if what != "paint": return
		var dye: String = Refit.boats().coat[id]
		if p.mode != "creative":
			if Game.count_of(p.inv, dye) < 1: return _tell(p, "%s needs a %s." % [o.name, Data.item_name(dye)])
			Game.take_from(p.inv, dye, 1)
			p.inv_dirty = true
	elif not s.part("trade").charge(p, int(o.credits), "paint"): return
	var fit: Dictionary = ship.get("fit", {})
	fit[what] = id
	ship.fit = fit
	done(p, ship, "paint")

func _repair(p: Dictionary, ship: Dictionary) -> void:
	if Refit.is_boat(ship.item): return # it mends itself at its dock
	if float(ship.get("dent", 0.0)) <= 0.0 or not s.part("trade").charge(p, Refit.repair_cost(ship), "repair"): return
	ship.erase("dent")
	s.part("space").worn.erase(ship.id)
	done(p, ship, "repair")

func _fuel(p: Dictionary, ship: Dictionary) -> void:
	if Refit.is_boat(ship.item) or Refit.tank(ship) >= 0.995: return
	if Game.count_of(p.inv, "fuel_cell") > 0 and Refit.tank(ship) <= 1.0 - float(Refit.book().fuel.cell) * 0.6:
		Game.take_from(p.inv, "fuel_cell", 1)
		p.inv_dirty = true
		ship.fuel = minf(1.0, Refit.tank(ship) + float(Refit.book().fuel.cell))
	elif s.part("trade").charge(p, Refit.fuel_cost(ship), "fuel"): ship.fuel = 1.0
	else: return
	done(p, ship, "fuel")

func done(p: Dictionary, ship: Dictionary, what: String) -> void:
	room(ship)
	s.mark("ship", ship.id)
	p.dirty = true
	s.broadcast("ship", ship)
	s.did(p, "refit", what, 1)
	s.send(p, "space_fit", what)

## The hold is as large as it should be. It never gets smaller, so nothing falls out.
func room(ship: Dictionary) -> void:
	var n := int(Refit.vehicle(ship).get("cargo", 9))
	if ship.cargo.size() < n: ship.cargo.resize(n)
