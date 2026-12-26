extends ServerPart
## Ships in a fight and in the shipyard: blasters, shield and hull, and what is built in. The numbers are in
## data/space.json, the rules both sides share in scripts/refit.gd. A ship is never lost: when its hull gives in, the
## people aboard wake up at home, and the ship lands by itself or is towed to the station.

const NEAR := 40.0 ## how far the shot may start from where the server knows the ship, plus what it flies in the meantime

var worn := {} ## ship id -> {"hull", "shield": what is left, "hit": when it was hit, "at": when this was worked out}
var hot := {} ## ship id -> {"heat", "at", "next", "stuck"}
var track := {} ## ship id -> {"b", "pos", "at", "v"}: speeds of ships with a pilot
var hushed := {} ## player id -> when they were told that nobody shoots here

var yards: Yards ## where ships are worked on

func start() -> void: yards = Yards.new(s)
func acts() -> Dictionary: return {"space_fire": 4, "space_yard": 2}
func act(p: Dictionary, kind: String, a: Array) -> void:
	if kind == "space_fire": fire(p, a)
	elif kind == "space_yard": yards.act(p, a)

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
	var full := {"hull": sound(ship), "shield": Refit.shield(ship)}
	if not worn.has(ship.id): return {"hull": full.hull, "shield": full.shield, "hit": -99.0, "at": s.time}
	var w: Dictionary = worn[ship.id]
	var from := maxf(w.at, w.hit + float(Refit.book().blaster.wait))
	if s.time > from:
		w.shield = minf(full.shield, w.shield + (s.time - from) * Refit.back(ship))
		w.hull = minf(full.hull, w.hull + (s.time - from) * full.hull * (0.004 if ship.pilot != 0 else 0.03))
	w.at = s.time
	return w

## The hull it can have now: dents stay until a mechanic takes them out.
func sound(ship: Dictionary) -> float: return Refit.hull(ship) * (1.0 - float(ship.get("dent", 0.0)))

## Damage to a ship, from a shot, a rock or whatever comes. by: see CONTRACTS.md section 7.
func harm(ship: Dictionary, n: float, by := {}) -> void:
	if n <= 0.0 or ship.pilot == 0 or ship.id.begins_with("game:"): return # nobody shoots at a race
	var w := health(ship)
	worn[ship.id] = w
	w.hit = s.time
	var left := maxf(0.0, n - w.shield)
	w.shield = maxf(0.0, w.shield - n)
	w.hull -= left
	if left > 0.0:
		var d: Dictionary = Refit.book().dent
		ship.dent = minf(float(d.most), float(ship.get("dent", 0.0)) + left / Refit.hull(ship) * float(d.share))
		s.mark("ship", ship.id)
	_tell(ship, w, 2 if left > 0.0 else 1)
	if w.hull <= 0.0: _wreck(ship, by)

## how: 0 it only comes back, 1 the shield took it, 2 the hull did
func _tell(ship: Dictionary, w: Dictionary, how: int) -> void:
	var d := [ship.id, clampf(w.hull / Refit.hull(ship), 0, 1), clampf(w.shield / Refit.shield(ship), 0, 1), how]
	for p in s.players.values():
		if p.ready and (p.veh == ship.id or how > 0 and p.b == ship.b and _off(ship.b, ship.pos, p.pos).length() < 3000.0): s.send(p, "space_hull", d)

func _wreck(ship: Dictionary, by: Dictionary) -> void:
	var aboard: Array = ([ship.pilot] + ship.crew).filter(func(q): return s.players.has(q)).map(func(q): return s.players[q])
	worn[ship.id].merge({"hull": sound(ship) * 0.4, "shield": 0.0}, true)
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

func slow(dt: float) -> void:
	yards.tick(dt)
	for ship in s.ships.values(): if Ships.is_ship(ship.item) and (ship.pilot != 0 or ship.has("fuel")): _burn(ship, dt)
	for id in worn.keys():
		var ship: Dictionary = s.ships.get(id, {})
		if ship.is_empty():
			worn.erase(id)
			continue
		var w := health(ship)
		if s.time - w.hit > 1.0: _tell(ship, w, 0)
		if w.hull >= sound(ship) and w.shield >= Refit.shield(ship): worn.erase(id)

# ------------------------------------------------------------------ fuel, dents and the shipyard
func fresh() -> Dictionary: return {"kept": {}} ## kept: kind of ship -> what is built into the one in the bag

## At the counter of a mechanic: the ship comes in, the rest happens at the ship itself (yards.gd).
func serve(p: Dictionary, _stand: Trade.Stand, what: String, _a: Array) -> bool:
	if what not in ["refit", "paint"]: return false
	if s.station.here(p): yards.bring(p)
	return true

## The boost burns fuel. Standing still the tank fills by itself, so nobody is ever stuck.
func _burn(ship: Dictionary, dt: float) -> void:
	if ship.id.begins_with("game:"): return # the same for everybody in a race
	var f: Dictionary = Refit.book().fuel
	var was := Refit.tank(ship)
	var now := was
	if ship.pilot == 0: now += dt / (float(f.fills) * 60.0)
	elif ship.q.size() > 5 and float(ship.q[5]) > 0.5: now -= dt / (float(f.minutes) * 60.0) * float(Refit.vehicle(ship).get("burn", 1.0))
	now = clampf(now, 0.0, 1.0)
	if now == was: return
	ship.fuel = now
	if int(now * 50.0) == int(was * 50.0) and now > 0.0: return
	s.mark("ship", ship.id)
	var pilot: Dictionary = s.players.get(ship.pilot, {})
	if pilot: s.send(pilot, "space_fuel", [ship.id, now])

## Upgrades stay with the owner while the ship is in the bag.
func packed(p: Dictionary, ship: Dictionary) -> void:
	if ship.has("dent") or Refit.tank(ship) < 1.0: # packing is no way around the mechanic
		var used: Dictionary = mine(p).get_or_add("used", {})
		used[ship.item] = {"dent": ship.get("dent", 0.0), "fuel": Refit.tank(ship)}
		p.dirty = true
	if ship.get("fit", {}).is_empty(): return
	mine(p).kept[ship.item] = ship.fit
	p.dirty = true
func unpacked(p: Dictionary, ship: Dictionary) -> void:
	var used: Dictionary = mine(p).get("used", {})
	if used.has(ship.item):
		if used[ship.item].dent > 0.0: ship.dent = used[ship.item].dent
		ship.fuel = used[ship.item].fuel
		used.erase(ship.item)
		p.dirty = true
	var kept: Dictionary = mine(p).get("kept", {})
	if not kept.has(ship.item): return
	ship.fit = kept[ship.item]
	kept.erase(ship.item)
	yards.room(ship)
	p.dirty = true
