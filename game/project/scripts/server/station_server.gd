class_name StationServer
extends RefCounted
## What the server decides at the station: who gets which landing pad, the storage hangar, getting a ship back,
## and the transit gates. A ship at the station has "pad" (a pad number, or -1) or "stored" with a "bay".

const AWAY := 26.0 ## blocks from its pad at which a ship that took off gives it back
const LANDING_TIME := 120000 ## ms a pad is held for a ship on its way in
const OWNER_GONE := 300.0 ## seconds a ship may keep its pad after its owner left the game
const BAYS := [[8, -22], [8, 22], [24, -22], [24, 22], [-8, -22], [-8, 22], [-24, -22], [-24, 22]] ## places to show stored ships, seen first by whoever arrives
var s ## the server
var body := Station.body()
var coming := {} ## ship id -> when it was given its pad, while it is landing
var gone := {} ## ship id -> seconds its owner has been offline

func _init(server) -> void: s = server

func here(p: Dictionary) -> bool: return p.b == body
func name_of(ship: Dictionary) -> String: return Data.item_name(ship.item)
func say(p: Dictionary, d: Dictionary) -> void: s.send(p, "station", d)

# ------------------------------------------------------------------ pads and the hangar
func taken() -> Dictionary: # pad -> ship id
	var out := {}
	for q in s.ships.values(): if int(q.get("pad", -1)) >= 0: out[int(q.pad)] = q.id
	return out

## A pad for a ship: the wanted one, else the nearest free one, else one whose owner is offline. -1 when all are in use.
func free_pad(ship: Dictionary, near: Array, want := -1) -> int:
	var t := taken()
	if want >= 0 and not Station.pad(want).is_empty() and not t.has(want): return want
	var id := Station.free_pad(near, t)
	if id >= 0: return id
	for k in t:
		var q: Dictionary = s.ships[t[k]]
		if q.id != ship.id and not s.yard.used(q) and not s.by_id.has(q.owner):
			store(q)
			return k
	return -1

func turn(yaw: float) -> Array:
	var q := Quaternion(Vector3.UP, yaw)
	return [q.x, q.y, q.z, q.w]

func changed(ship: Dictionary) -> void:
	s.mark("ship", ship.id)
	s.broadcast("ship", ship)

func put_on_pad(ship: Dictionary, id: int) -> void:
	var pad := Station.pad(id)
	ship.b = body
	ship.pos = pad.pos.duplicate()
	ship.q = turn(pad.yaw)
	ship.pad = id
	ship.stored = false
	ship.bay = -1
	coming.erase(ship.id)
	changed(ship)

func store(ship: Dictionary) -> void:
	var used := {}
	for q in s.ships.values(): if q.get("stored", false) and q.id != ship.id: used[int(q.get("bay", -1))] = true
	ship.bay = -1
	for i in BAYS.size(): if ship.bay < 0 and not used.has(i): ship.bay = i
	var at: Array = BAYS[maxi(0, ship.bay)]
	ship.b = body
	ship.pos = [256.0 + at[0], float(Station.place("hangar").pos[1]), 256.0 + at[1]]
	ship.q = turn(PI if at[1] < 0 else 0.0)
	ship.pad = -1
	ship.stored = true
	coming.erase(ship.id)
	changed(ship)

## Finds a home at the station for a ship nobody flies. Returns where it is, in words.
func adopt(ship: Dictionary, near: Array) -> String:
	var id := free_pad(ship, near)
	if id >= 0: put_on_pad(ship, id)
	else: store(ship)
	return where(ship)

func where(ship: Dictionary) -> String:
	if ship.get("yard", "") != "": return "on %s in the storage hangar" % Refit.lift(ship.yard).name
	return "in the storage hangar" if ship.get("stored", false) else "on pad %02d" % (int(ship.get("pad", -1)) + 1)

## The ship left the station, was packed up or flew away: its place is free again.
func pad_freed(id: String) -> void:
	coming.erase(id)
	gone.erase(id)
	var ship: Dictionary = s.ships.get(id, {})
	if ship.is_empty() or (int(ship.get("pad", -1)) < 0 and not ship.get("stored", false) and ship.get("yard", "") == ""): return
	ship.yard = ""
	ship.pad = -1
	ship.stored = false
	ship.bay = -1
	changed(ship)

# ------------------------------------------------------------------ landing
func _flown(p: Dictionary) -> Dictionary: # the ship this player flies at the station
	var ship: Dictionary = s.ships.get(p.veh, {})
	return ship if not ship.is_empty() and ship.pilot == p.peer and ship.b == body and Ships.is_ship(ship.item) else {}

## The pilot wants to land. The answer is a pad that is now theirs, or "full".
func dock(p: Dictionary, want: int) -> void:
	var ship := _flown(p)
	if ship.is_empty(): return
	if not coming.has(ship.id): # standing on a pad, or asking for the first time
		var id := free_pad(ship, ship.pos, want)
		if id < 0:
			say(p, {"k": "full"})
			return
		ship.pad = id
		changed(ship)
	coming[ship.id] = Time.get_ticks_msec()
	say(p, {"k": "dock", "pad": int(ship.pad)})

func docked(p: Dictionary) -> void:
	var ship := _flown(p)
	if ship.is_empty() or not coming.has(ship.id): return
	var id := int(ship.pad)
	if Space.dist(ship.pos, Station.pad(id).pos) > 60: return
	put_on_pad(ship, id)
	var e: Array = Station.pad(id).exit
	_all_out(ship, e, atan2(e[0] - 256.0, e[2] - 256.0), "")

## Only when every pad is taken: the ship goes into the hangar and everyone aboard with it.
func stow(p: Dictionary) -> void:
	var ship := _flown(p)
	if ship.is_empty(): return
	if not coming.has(ship.id) and free_pad(ship, ship.pos) >= 0:
		dock(p, -1)
		say(p, {"k": "light"})
		return
	store(ship)
	var pl := Station.place("hangar")
	_all_out(ship, pl.pos, pl.yaw, "The %s is stored in the hangar." % name_of(ship))

func _all_out(ship: Dictionary, at: Array, yaw: float, text: String) -> void:
	var all: Array = [ship.pilot] + ship.crew
	ship.pilot = 0
	ship.crew = []
	changed(ship)
	var i := 0
	for peer in all:
		var q: Dictionary = s.players.get(peer, {})
		if q.is_empty(): continue
		q.veh = ""
		move(q, [at[0] + [0.0, 0.7, -0.7, 0.0][i % 4], at[1], at[2] + [0.0, 0.0, 0.0, 0.8][i % 4]], yaw, text)
		i += 1

func move(p: Dictionary, pos: Array, yaw: float, text := "") -> void:
	s.teleport(p, body, pos)
	p.yaw = yaw
	say(p, {"k": "in", "yaw": yaw, "text": text})

# ------------------------------------------------------------------ getting the ship back
func own_ship(p: Dictionary) -> Dictionary:
	var best: Dictionary = s.part("ride").waits(p) if s.has_method("part") else {} # the taxi they called stands at the dock
	if not best.is_empty() and best.b == body: return best
	best = {}
	for q in s.ships.values():
		if q.owner != p.id or not Ships.is_ship(q.item) or q.has("lent") and q.id != p.ship: continue # a taxi counts only while its driver is on shift
		if best.is_empty() or (q.b == body) and best.b != body or q.id == p.ship and (q.b == body or best.b != body): best = q
	return best

## From a dock door or the hangar: the player sits in their ship above the station.
func launch(p: Dictionary, id := "") -> void:
	if not here(p) or p.veh != "": return
	var ship: Dictionary = s.ships.get(id, {}) if id != "" else own_ship(p)
	var why := ""
	if ship.is_empty(): why = "You don't have a ship yet."
	elif not s.yard.may_fly(p, ship): why = "This belongs to %s." % ship.owner_name
	elif s.yard.busy(ship.id): why = "The %s is still flying. Wait until it has landed." % name_of(ship)
	elif ship.pilot != 0: why = "Someone is flying the %s." % name_of(ship)
	if why != "":
		s.tell(p, why, "#ffd27a")
		say(p, {"k": "light"})
		return
	pad_freed(ship.id)
	var spot := _air_spot()
	ship.b = body
	ship.pos = spot
	ship.q = turn(atan2(spot[0] - 256.0, spot[2] - 256.0)) # the whole station in view, with Earth behind it
	ship.pilot = p.peer # whoever is in the room inside comes along
	if ship.owner == p.id: p.ship = ship.id
	p.veh = ship.id
	p.deck = []
	p.pos = ship.pos.duplicate()
	p.q = ship.q.duplicate()
	changed(ship)
	s.send(p, "aboard", {"id": ship.id, "pilot": true, "air": true})
	say(p, {"k": "out"})
	s.tut(p, "enter_ship", "", 1)

## A free place in the air above the station, first on the side away from Earth.
func _air_spot() -> Array:
	for y in [285.0, 325.0, 365.0]:
		for i in 24:
			var a := TAU * float((i + 1) / 2) / 24.0 * (1.0 if i % 2 else -1.0)
			var at := [256.0 + sin(a) * 235.0, y, 256.0 + cos(a) * 235.0]
			var ok := true
			for q in s.ships.values(): if q.b == body and q.pilot != 0 and Space.dist(q.pos, at) < 34.0: ok = false
			if ok: return at
	return [256.0, 420.0, 491.0]

## G at the station: tells where the ship is, or has it brought here.
func recall(p: Dictionary) -> void:
	var ship := own_ship(p)
	if ship.is_empty():
		s.tell(p, "You don't have a ship yet.", "#ffd27a")
		return
	if ship.pilot != 0 or s.yard.busy(ship.id):
		s.tell(p, "Someone is flying it." if ship.pilot != 0 else "It is still flying.", "#ffd27a")
		return
	if ship.b != body or ship.get("yard", "") == "" and int(ship.get("pad", -1)) < 0 and not ship.get("stored", false): adopt(ship, p.pos)
	s.tell(p, "The %s is %s. Go to a dock door to get in." % [name_of(ship), where(ship)], "#9ff0b0")

## A ship set down from the bag inside the station goes to a pad.
func place(p: Dictionary) -> void:
	var it: Array = p.inv[p.slot]
	var id: String = s.new_id()
	var cargo := []
	cargo.resize(int(Data.item(it[0]).vehicle.get("cargo", 9)))
	var ship := {"id": id, "item": it[0], "owner": p.id, "owner_name": p.name, "b": body, "pos": p.pos.duplicate(), "q": turn(0), "cargo": cargo, "pilot": 0, "crew": []}
	s.part("space").unpacked(p, ship)
	s.ships[id] = ship
	p.ship = id
	Game.take_slot(p.inv, p.slot, 1)
	p.inv_dirty = true
	var spot := adopt(ship, p.pos)
	s.tell(p, "The %s is %s. Go to a dock door to get in." % [name_of(ship), spot], "#9ff0b0")

# ------------------------------------------------------------------ walking around
func transit(p: Dictionary, to: String) -> void:
	if not here(p) or p.veh != "" or not Station.data().places.has(to): return
	for g in Station.data().gates:
		if Space.dist(g.pos, p.pos) < 5.0:
			var pl := Station.place(to)
			move(p, pl.pos, pl.yaw, pl.name)
			return
	say(p, {"k": "light"})

## True when a walker can stand here: room for the body and something under the feet.
func can_stand(pos: Array) -> bool:
	if Station.lost(pos): return false
	var w: GlobeWorld = s.world(body)
	var x := int(floor(pos[0])); var y := int(floor(pos[1] + 0.05)); var z := int(floor(pos[2]))
	w.ensure(x >> 5, z >> 5)
	for i in 2: if Data.blocks[maxi(0, w.get_block(x, y + i, z))].solid: return false
	for i in range(1, 5): if y - i >= 0 and Data.blocks[maxi(0, w.get_block(x, y - i, z))].solid: return true
	return false

## Someone joins: the station may have been rebuilt since, or they left in the middle of a landing.
func check_player(p: Dictionary) -> void:
	if p.started and p.b == body and not can_stand(p.pos): p.pos = Station.spawn()

func rescue(p: Dictionary) -> void:
	var best := Station.place("dock0")
	for i in 12: if Space.dist(Station.place("dock%d" % i).pos, p.pos) < Space.dist(best.pos, p.pos): best = Station.place("dock%d" % i)
	move(p, best.pos, best.yaw, "A service drone brought you back.")

## Twice a second. Keeps pads, hangar and ships in agreement, whatever happened to a pilot.
func tick(dt: float) -> void:
	for ship in s.ships.values():
		if not Ships.is_ship(ship.item): continue
		var pad := int(ship.get("pad", -1))
		if ship.pilot != 0:
			if pad < 0 and not ship.get("stored", false): continue
			var d: float = Space.dist(ship.pos, Station.pad(pad).pos) if ship.b == body and pad >= 0 else INF
			if coming.has(ship.id) and ship.b == body and Time.get_ticks_msec() - coming[ship.id] < LANDING_TIME: continue
			if d > AWAY: pad_freed(ship.id)
		elif ship.b == body and not s.yard.busy(ship.id):
			if ship.get("stored", false) or ship.get("yard", "") != "": continue
			if pad < 0: adopt(ship, ship.pos)
			elif ship.pos != Station.pad(pad).pos: put_on_pad(ship, pad)
			if s.by_id.has(ship.owner): gone.erase(ship.id)
			else:
				gone[ship.id] = gone.get(ship.id, 0.0) + dt
				if gone[ship.id] > OWNER_GONE and ship.crew.is_empty():
					gone.erase(ship.id)
					store(ship)
		elif pad >= 0 or ship.get("stored", false): pad_freed(ship.id)
	for p in s.players.values():
		if p.ready and p.started and p.b == body and p.veh == "" and Station.lost(p.pos) and p.get("lent", "") == "": rescue(p)

func act(p: Dictionary, a: Array) -> void: # what, detail
	match str(a[0]):
		"dock": dock(p, int(a[1]) if a.size() > 1 and (a[1] is int or a[1] is float) else -1)
		"docked": docked(p)
		"stow": stow(p)
		"launch": launch(p)
		"transit": if a.size() > 1: transit(p, str(a[1]))
