extends ServerPart
## Ships in a fight and in the shipyard: blasters, shield and hull, and what is built in. The numbers are in
## data/space.json, the rules both sides share in scripts/refit.gd. A ship is never lost: when its hull gives in, the
## people aboard wake up at home, and the ship lands by itself or is towed to the station.

const NEAR := 40.0 ## how far the shot may start from where the server knows the ship, plus what it flies in the meantime

var worn := {} ## ship id -> {"hull", "shield": what is left, "hit": when it was hit, "at": when this was worked out}
var hot := {} ## ship id -> {"heat", "at", "next", "stuck"}
var track := {} ## ship id -> {"b", "pos", "at", "v"}: speeds of ships with a pilot
var hushed := {} ## player id -> when they were told that nobody shoots here

func acts() -> Dictionary: return {"space_fire": 4}
func act(p: Dictionary, kind: String, a: Array) -> void:
	if kind == "space_fire": fire(p, a)

func _fight() -> ServerPart: return s.part("combat")
func _point(v: Variant) -> bool: return v is Array and v.size() == 3 and v.all(func(q): return (q is float or q is int) and is_finite(q))

# ------------------------------------------------------------------ blasters
## a: the player's count, where it starts [x, y, z], direction, the ship's own speed
func fire(p: Dictionary, a: Array) -> void:
	var ship: Dictionary = s.ships.get(p.veh, {})
	if ship.is_empty() or ship.pilot != p.peer or not Ships.is_ship(ship.item): return
	if not (a[0] is int and _point(a[1]) and a[2] is Vector3 and a[3] is Vector3 and a[2].is_finite() and a[3].is_finite()): return
	if _fight().has(p, "jam"): return
	if Refit.quiet(p.b, p.pos):
		if s.time > hushed.get(p.id, 0.0):
			s.tell(p, "The station keeps weapons locked around it.", "#ffd27a")
			hushed[p.id] = s.time + 20.0
		return
	var dir: Vector3 = a[2].normalized()
	var drift: Vector3 = a[3]
	var most := float(Refit.vehicle(ship).speed_high) * 27.0
	if drift.length() > most or _off(p.b, p.pos, a[1]).length() > NEAR + drift.length() * 0.7: return
	var nose := Quaternion(ship.q[0], ship.q[1], ship.q[2], ship.q[3]).normalized() * Vector3.FORWARD
	if nose.dot(dir) < 0.7: return
	var g := Refit.guns(ship)
	var h: Dictionary = hot.get(ship.id, {"heat": 0.0, "at": s.time, "next": 0.0, "stuck": false})
	h.heat = maxf(0.0, h.heat - (s.time - h.at) * g.cool)
	h.at = s.time
	hot[ship.id] = h
	if h.stuck and h.heat > g.again + 0.1 or s.time < h.next - 0.12: return # a little later or earlier is the network
	h.stuck = false
	h.next = maxf(h.next, s.time - 0.12) + g.gap
	h.heat += g.heat
	if h.heat >= 1.1: h.stuck = true
	var kind := Refit.shot(p.b)
	var k := Arms.shot(kind)
	_fight().shoot(p.b, [float(a[1][0]), float(a[1][1]), float(a[1][2])], dir * float(k.speed) + drift, kind, {"player": p.id}, {"n": a[0], "hit": float(k.hit) * g.hit, "drift": drift})

func _off(b: int, from: Array, to: Array) -> Vector3:
	return Vector3(Space.wrap_dx(Data.planets[b], to[0] - from[0]) if b >= 0 else to[0] - from[0], to[1] - from[1], to[2] - from[2])

# ------------------------------------------------------------------ hits
func in_way(b: int, from: Array, dir: Vector3, far: float, shot: Dictionary) -> Dictionary:
	var best := {}
	for id in track:
		var t: Dictionary = track[id]
		if t.b != b: continue
		var ship: Dictionary = s.ships.get(id, {})
		if ship.is_empty() or ship.pilot == 0: continue
		var at: Vector3 = _off(b, from, ship.pos) + t.v * clampf(s.time - t.at, 0.0, 0.3)
		var size := Ships.spec(ship.item)
		var reach: float = Ships.radius(ship.item) + float(shot.k.r)
		var along := clampf(at.dot(dir), 0.0, far)
		if (at - dir * along).length() > reach: continue
		var pilot: Dictionary = s.players.get(ship.pilot, {})
		if pilot.is_empty() or not _aimed(shot.by, pilot, ship): continue
		var turn := Basis(Quaternion(ship.q[0], ship.q[1], ship.q[2], ship.q[3]).normalized()).transposed()
		var r: float = shot.k.r
		var d := Arms.box(turn * -at, turn * dir, far, Vector3(-size.half * 0.85 - r, -r, -size.long - r), Vector3(size.half * 0.85 + r, size.high + r, size.long + r))
		if d >= 0.0 and (best.is_empty() or d < best.dist): best = {"dist": d, "what": id}
	return best

## May this shot hit that ship? Not the shooter's own, and only whom the rules of fighting allow.
func _aimed(by: Dictionary, pilot: Dictionary, ship: Dictionary) -> bool:
	if by.has("foe"): return by.foe.call(pilot)
	if not by.has("player"): return true
	var q: Dictionary = s.by_id.get(by.player, {})
	return not q.is_empty() and q.veh != ship.id and _fight().foes(q, pilot)

func shot_hit(what: Variant, shot: Dictionary, _at: Array) -> void: if s.ships.has(what): harm(s.ships[what], shot.hit, shot.by)

func has_say(p: Dictionary) -> bool: return p.b < 0
func versus(p: Dictionary, q: Dictionary) -> int: ## in open space it is enough that both have switched fighting on
	return 1 if p.b < 0 and q.b < 0 and _fight().mine(p).pvp and _fight().mine(q).pvp and not Refit.quiet(-1, q.pos) else 0

## Brings what a ship has left up to now.
func health(ship: Dictionary) -> Dictionary:
	var full := {"hull": Refit.hull(ship), "shield": Refit.shield(ship)}
	if not worn.has(ship.id): return {"hull": full.hull, "shield": full.shield, "hit": -99.0, "at": s.time}
	var w: Dictionary = worn[ship.id]
	var from := maxf(w.at, w.hit + float(Refit.book().blaster.wait))
	if s.time > from:
		w.shield = minf(full.shield, w.shield + (s.time - from) * Refit.back(ship))
		w.hull = minf(full.hull, w.hull + (s.time - from) * full.hull * (0.004 if ship.pilot != 0 else 0.03))
	w.at = s.time
	return w

## Damage to a ship, from a shot, a rock or whatever comes. by: see CONTRACTS.md section 7.
func harm(ship: Dictionary, n: float, by := {}) -> void:
	if n <= 0.0 or ship.pilot == 0: return
	var w := health(ship)
	worn[ship.id] = w
	w.hit = s.time
	var left := maxf(0.0, n - w.shield)
	w.shield = maxf(0.0, w.shield - n)
	w.hull -= left
	_tell(ship, w, 2 if left > 0.0 else 1)
	if w.hull <= 0.0: _wreck(ship, by)

## how: 0 it only comes back, 1 the shield took it, 2 the hull did
func _tell(ship: Dictionary, w: Dictionary, how: int) -> void:
	var d := [ship.id, clampf(w.hull / Refit.hull(ship), 0, 1), clampf(w.shield / Refit.shield(ship), 0, 1), how]
	for p in s.players.values():
		if p.ready and (p.veh == ship.id or how > 0 and p.b == ship.b and _off(ship.b, ship.pos, p.pos).length() < 3000.0): s.send(p, "space_hull", d)

func _wreck(ship: Dictionary, by: Dictionary) -> void:
	var aboard: Array = ([ship.pilot] + ship.crew).filter(func(q): return s.players.has(q)).map(func(q): return s.players[q])
	worn[ship.id].merge({"hull": Refit.hull(ship) * 0.4, "shield": 0.0}, true)
	_fight().boom_at(ship.b, ship.pos.duplicate(), 9.0, 0.0, "plasma", by)
	for p in aboard:
		s.tell(p, "Your ship gave in. Nothing is lost: it finds a safe place by itself, and you can call it again.", "#ffd27a")
		s.hurt(p, 9999.0, "ship", by.duplicate())
	_tell(ship, worn[ship.id], 0)

# ------------------------------------------------------------------ keeping up
func step(dt: float) -> void:
	for id in track.keys(): if not s.ships.has(id) or s.ships[id].pilot == 0: track.erase(id)
	for p in s.players.values():
		if p.veh == "" or not s.ships.has(p.veh) or s.ships[p.veh].pilot != p.peer: continue
		var ship: Dictionary = s.ships[p.veh]
		var t: Dictionary = track.get(ship.id, {})
		var v := Vector3.ZERO
		if t and t.b == ship.b and s.time > t.at: v = _off(ship.b, t.pos, ship.pos) / maxf(dt, s.time - t.at)
		track[ship.id] = {"b": ship.b, "pos": ship.pos.duplicate(), "at": s.time, "v": v}

func slow(_dt: float) -> void:
	for id in worn.keys():
		var ship: Dictionary = s.ships.get(id, {})
		if ship.is_empty():
			worn.erase(id)
			continue
		var w := health(ship)
		if s.time - w.hit > 1.0: _tell(ship, w, 0)
		if w.hull >= Refit.hull(ship) and w.shield >= Refit.shield(ship): worn.erase(id)

# ------------------------------------------------------------------ the shipyard
const REACH := 500.0 ## the mechanic works on a ship that stands this close

func fresh() -> Dictionary: return {"kept": {}} ## kept: kind of ship -> what is built into the one in the bag

## The ship a mechanic would work on, or {} after saying what is wrong.
func _on_the_lift(p: Dictionary, id: String) -> Dictionary:
	var ship: Dictionary = s.ships.get(id, {})
	var why := ""
	if ship.is_empty(): why = "Bring your ship here first."
	elif not Ships.is_ship(ship.item): why = "The mechanic only works on ships."
	elif ship.owner != p.id: why = "Only its owner can have a ship changed."
	elif ship.pilot != 0 or s.yard.busy(ship.id): why = "Your ship has to stand still for that."
	elif ship.b != p.b or _off(p.b, p.pos, ship.pos).length() > REACH: why = "Bring your ship here first."
	if why == "": return ship
	s.tell(p, why, "#ffd27a")
	return {}

func serve(p: Dictionary, _stand: Trade.Stand, what: String, a: Array) -> bool:
	if what not in ["refit", "paint"]: return false
	if a.size() < 2 or not (a[0] is String and a[1] is String): return true
	var ship := _on_the_lift(p, a[1])
	if ship.is_empty(): return true
	if what == "refit": _build(p, ship, a[0])
	else: _paint(p, ship, a[0])
	return true

func _build(p: Dictionary, ship: Dictionary, what: String) -> void:
	if not Refit.book().refits.has(what): return
	var n := Refit.level(ship, what)
	if n >= Refit.steps(what).size(): return
	var o: Dictionary = Refit.steps(what)[n]
	if p.mode != "creative":
		for q in o.parts:
			if Game.count_of(p.inv, q[0]) < int(q[1]):
				s.tell(p, "%s needs %d %s." % [o.name, int(q[1]), Data.item_name(q[0])], "#ffd27a")
				return
		if not s.part("trade").charge(p, int(o.credits), "ship"): return
		for q in o.parts: Game.take_from(p.inv, q[0], int(q[1]))
		p.inv_dirty = true
	var fit: Dictionary = ship.get("fit", {})
	fit[what] = n + 1
	ship.fit = fit
	_done(p, ship, what)

func _paint(p: Dictionary, ship: Dictionary, id: String) -> void:
	var o: Dictionary = Refit.book().paints.get(id, {})
	if o.is_empty() or ship.get("fit", {}).get("paint", "white") == id or not s.part("trade").charge(p, int(o.credits), "paint"): return
	var fit: Dictionary = ship.get("fit", {})
	fit.paint = id
	ship.fit = fit
	_done(p, ship, "paint")

func _done(p: Dictionary, ship: Dictionary, what: String) -> void:
	_room(ship)
	s.mark("ship", ship.id)
	p.dirty = true
	s.broadcast("ship", ship)
	s.did(p, "refit", what, 1)
	s.send(p, "space_fit", what)

## The hold is as large as it should be. It never gets smaller, so nothing falls out.
func _room(ship: Dictionary) -> void:
	var n := int(Refit.vehicle(ship).get("cargo", 9))
	if ship.cargo.size() < n: ship.cargo.resize(n)

## Upgrades stay with the owner while the ship is in the bag.
func packed(p: Dictionary, ship: Dictionary) -> void:
	if ship.get("fit", {}).is_empty(): return
	mine(p).kept[ship.item] = ship.fit
	p.dirty = true
func unpacked(p: Dictionary, ship: Dictionary) -> void:
	var kept: Dictionary = mine(p).get("kept", {})
	if not kept.has(ship.item): return
	ship.fit = kept[ship.item]
	kept.erase(ship.item)
	_room(ship)
	p.dirty = true
