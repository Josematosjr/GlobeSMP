class_name SpaceTest
extends RefCounted
## `-- --selftest space`: ships in a fight, what the shipyard builds in, asteroids. With the real parts of the server
## and the real shots, but without a network: Yard stands in for server.gd.

class Yard: ## as much of the server as these parts ask for
	var time := 100.0
	var players := {}
	var by_id := {}
	var ships := {}
	var beasts := {}
	var parts: Array = []
	var store = null
	var said := {} ## player id -> [[kind, data]]
	var lost := [] ## [player id, damage, why]
	var paid := 0
	var marked := {}
	var worlds := {}
	var nations = self
	var yard = self
	var station = self
	var ferries := {}
	func busy(id: String) -> bool: return ferries.has(id)
	func used(ship: Dictionary) -> bool: return ship.pilot != 0 or not ship.get("crew", []).is_empty()
	func here(p: Dictionary) -> bool: return Data.planets[p.b].kind == "station"
	func own_ship(p: Dictionary) -> Dictionary:
		for q in ships.values(): if q.owner == p.id: return q
		return {}
	func pad_freed(id: String) -> void: ships[id].yard = ""
	func fly(ship: Dictionary, plan: Dictionary) -> void:
		ferries[ship.id] = plan
		ship.pos = plan.to.duplicate()
	func landed() -> void:
		time += 60.0
		ferries.clear()
	func claimed(_b: int, _x: int, _z: int) -> bool: return false
	func part(n: String) -> ServerPart:
		for q in parts: if q.name == n: return q
		return null
	func having(what: String) -> Array: return parts.filter(func(q): return q.get_script().get_script_method_list().any(func(m): return m.name == what))
	func send(p: Dictionary, kind: String, d: Variant = null) -> void: said[p.id].append([kind, d])
	func tell(p: Dictionary, t: String, _c := "") -> void: said[p.id].append(["chat", t])
	func send_to(to: Array, kind: String, d: Variant) -> void: for k in to: if players.has(k): send(players[k], kind, d)
	func broadcast(kind: String, d: Variant) -> void: for p in players.values(): send(p, kind, d)
	func mark(kind: String, id: String) -> void: marked[kind + id] = true
	func did(_p: Dictionary, _w: String, _i := "", _n := 1) -> void: pass
	func hurt(p: Dictionary, n: float, why: String, _by := {}) -> String:
		lost.append([p.id, n, why])
		return "hit"
	func world(b: int) -> GlobeWorld:
		if not worlds.has(b): worlds[b] = Data.make_world(Data.planets[b].id)
		return worlds[b]
	func add(who: String, item: String, b: int, pos: Array, learned := true) -> Dictionary:
		var peer := players.size() + 2
		var id := "ship" + who
		var p := {"id": who, "name": who, "peer": peer, "b": b, "pos": pos.duplicate(), "q": [0.0, 0.0, 0.0, 1.0], "veh": id, "ready": true, "started": true, "more": {}, "tut": -1 if learned else 0, "nation": "", "inv": [], "slot": 0, "hp": 20.0, "mode": "survival", "dirty": false}
		p.inv.resize(41)
		var cargo := []
		cargo.resize(int(Data.item(item).vehicle.cargo))
		ships[id] = {"id": id, "item": item, "owner": who, "owner_name": who, "b": b, "pos": pos.duplicate(), "q": [0.0, 0.0, 0.0, 1.0], "pilot": peer, "crew": [], "cargo": cargo}
		players[peer] = p
		by_id[who] = p
		said[who] = []
		return p
	func run(sec: float, each := Callable()) -> void:
		var t := 0.0
		var beat := 0
		while t < sec:
			t += 0.05
			time += 0.05
			if each.is_valid(): each.call()
			for q in parts:
				q.frame(0.05)
				if beat % 4 == 0: q.step(0.2)
				if beat % 10 == 0: q.slow(0.5)
			beat += 1

static func yard() -> Yard:
	var y := Yard.new()
	for n in ["combat", "space"]:
		var q: ServerPart = load("res://scripts/server/part_%s.gd" % n).new()
		q.s = y
		q.name = n
		y.parts.append(q)
	for q in y.parts: q.start()
	return y

static func run(ok: Callable) -> void:
	_fight(ok)
	_refit(ok)
	_tank(ok)
	_yard(ok)

static func _fire(y: Yard, p: Dictionary, n: int, dir := Vector3.FORWARD, drift := Vector3.ZERO) -> void:
	y.part("space").act(p, "space_fire", [n, p.pos.duplicate(), dir, drift])

static func _fight(ok: Callable) -> void:
	var y := yard()
	var far := [200000.0, 5000.0, 90000.0]
	var a := y.add("Ann", "ship_wren", -1, far)
	var b := y.add("Ben", "ship_wren", -1, [far[0], far[1], far[2] - 600.0])
	var sp: ServerPart = y.part("space")
	var air: Shots = y.part("combat").shots
	y.run(0.5)
	# holding the button
	var shots := [0, 0]
	var flew := func() -> int: return air.next - 1
	y.run(12.0, func() -> void:
		shots[0] += 1
		_fire(y, a, shots[0]))
	var many: int = flew.call()
	ok.call("guns shoot fast and get hot", many > 25 and many < 60, "%d shots in 12 seconds" % many)
	var w: Dictionary = sp.health(y.ships.shipBen)
	ok.call("a ship loses its shield first, then the hull", y.lost.size() > 0 and y.lost[0][0] == "Ben", "%s, left %d and %d" % [y.lost, w.shield, w.hull])
	ok.call("a beaten ship is still there", y.ships.has("shipBen") and w.hull > 0)
	ok.call("the pilot sees every hit", y.said.Ben.any(func(q): return q[0] == "space_hull" and q[1][3] == 1) and y.said.Ben.any(func(q): return q[0] == "space_hull" and q[1][3] == 2))
	y.run(60.0)
	ok.call("shield and hull come back", not sp.worn.has("shipBen") or sp.health(y.ships.shipBen).shield >= Refit.shield(y.ships.shipBen))
	# somebody who last played when fighting had to be switched on
	b.more.combat = {"pvp": false, "mag": {}, "over": {}, "arrow": "fire_arrow"}
	y.part("combat").joined(b)
	ok.call("the old switch is gone from what is saved, the rest stays", not b.more.combat.has("pvp") and b.more.combat.arrow == "fire_arrow" and b.dirty)
	ok.call("and they can fight like everybody", y.part("combat").foes(a, b) and y.part("combat").foes(b, a))
	# whoever is still learning is left alone
	y = yard()
	a = y.add("Ann", "ship_wren", -1, far)
	b = y.add("Ben", "ship_wren", -1, [far[0], far[1], far[2] - 600.0], false)
	y.run(0.5)
	y.run(3.0, func() -> void: _fire(y, a, 1))
	ok.call("a ship whose pilot is in the tutorial can't be hit", y.part("space").worn.is_empty() and y.part("combat").shots.next > 5)
	# both fly fast, one behind the other
	y = yard()
	a = y.add("Ann", "ship_heron", -1, far)
	b = y.add("Ben", "ship_pelican", -1, [far[0], far[1], far[2] - 500.0])
	var v := Vector3(0, 0, -1500.0)
	var go := func() -> void:
		for p in [a, b]:
			p.pos[2] += v.z * 0.05
			y.ships[p.veh].pos = p.pos.duplicate()
	y.run(1.0, go)
	y.run(2.0, func() -> void:
		go.call()
		_fire(y, a, 1, Vector3.FORWARD, v))
	ok.call("shots meet a ship at 1,500 blocks a second", y.part("space").worn.has("shipBen"), str(y.part("space").worn))
	# what nobody may do
	y = yard()
	var m: Array = Space.POS.meridian
	a = y.add("Ann", "ship_wren", -1, [m[0] + 900.0, m[1], m[2]])
	y.run(1.0, func() -> void: _fire(y, a, 1))
	ok.call("nobody shoots near the station, and is told once", y.part("combat").shots.next == 1 and y.said.Ann.filter(func(q): return q[0] == "chat").size() == 1)
	a.pos = far.duplicate()
	y.part("space").act(a, "space_fire", [1, [far[0] + 5000.0, far[1], far[2]], Vector3.FORWARD, Vector3.ZERO])
	y.part("space").act(a, "space_fire", [1, far, Vector3.BACK, Vector3.ZERO])
	y.part("space").act(a, "space_fire", [1, far, Vector3.FORWARD, Vector3(0, 0, -900000.0)])
	y.part("space").act(a, "space_fire", ["1", "x", 3, null])
	ok.call("shots from elsewhere, backwards, too fast or broken are refused", y.part("combat").shots.next == 1)
	ok.call("shots do more damage in space", float(Arms.shot(Refit.shot(-1)).hit) > float(Arms.shot(Refit.shot(0)).hit) * 1.5)

static func _refit(ok: Callable) -> void:
	var bad := []
	for what in Refit.book().refits:
		var cost := 0
		for q in Refit.steps(what):
			if int(q.credits) <= cost: bad.append("%s gets cheaper" % q.name)
			cost = int(q.credits)
			for i in q.parts: if Data.item(i[0]).is_empty(): bad.append("%s needs %s" % [q.name, i[0]])
	ok.call("every step costs more than the one before and needs things that exist", bad.is_empty(), str(bad))
	for item in ["ship_wren", "ship_heron", "ship_pelican"]:
		var old := {"item": item}
		var new_ := {"item": item, "fit": {"guns": 3, "engines": 3, "shield": 3, "hold": 3}}
		var v := Refit.vehicle(new_)
		ok.call("%s gets better at each, and pays for it with something else" % item, v.speed_high > Refit.vehicle(old).speed_high and v.cargo > Refit.vehicle(old).cargo and Refit.shield(new_) > Refit.shield(old) and Refit.guns(new_).hit > Refit.guns(old).hit and v.agile < Refit.vehicle(old).agile and v.burn > 1.0 and Refit.vehicle({"item": item, "fit": {"shield": 3}}).speed_low < Refit.vehicle(old).speed_low and Refit.shield({"item": item, "fit": {"hold": 3}}) < Refit.shield(old))

## The mechanic: what it costs, who may, and that upgrades survive packing.
static func _yard(ok: Callable) -> void:
	var y := yard()
	var till := Till.new()
	till.s = y
	till.name = "trade"
	y.parts.append(till)
	var st: int = Data.planet_index.meridian
	var a := y.add("Ann", "ship_wren", st, [256.0, 100.0, 256.0])
	var sp: ServerPart = y.part("space")
	var ship: Dictionary = y.ships.shipAnn
	a.veh = ""
	ship.pilot = 0
	var want := func(what: String, k: String) -> void: sp.act(a, "space_yard", [what, k, ship.id])
	Game.add_to(a.inv, "iron_ingot", 36)
	want.call("refit", "hold")
	ok.call("nothing is changed away from a yard", not ship.has("fit") and till.took == 0 and Refit.yard(ship).is_empty())
	a.inv.fill(null)
	_hangar(ok, y, a, ship)
	want.call("refit", "hold")
	ok.call("nothing is built in without the parts", not ship.has("fit") and till.took == 0)
	Game.add_to(a.inv, "iron_ingot", 20)
	want.call("refit", "hold")
	ok.call("the hold gets larger, and it costs parts and credits", ship.fit.hold == 1 and ship.cargo.size() == 18 and Game.count_of(a.inv, "iron_ingot") == 4 and till.took == 300, "%s, %d slots" % [ship.fit, ship.cargo.size()])
	want.call("paint", "night")
	want.call("paint", "nothing")
	want.call("refit", "wings")
	ok.call("paint, and nothing that does not exist", ship.fit == {"hold": 1, "paint": "night"}, str(ship.fit))
	ship.owner = "Ben"
	want.call("paint", "gold")
	ok.call("only the owner may", ship.fit.paint == "night")
	ship.owner = "Ann"
	a.pos = [ship.pos[0] + 60.0, ship.pos[1], ship.pos[2]]
	want.call("paint", "gold")
	ok.call("and only next to the ship", ship.fit.paint == "night")
	a.pos = [ship.pos[0] + 6.0, ship.pos[1], ship.pos[2]]
	ship.dent = 0.25
	ok.call("a dented ship can take less", is_equal_approx(sp.sound(ship), Refit.hull(ship) * 0.75))
	var before := till.took
	want.call("repair", "")
	ok.call("the mechanic takes dents out, half as many for half the price", not ship.has("dent") and till.took - before == int(Refit.book().dent.credits) / 2, str(till.took - before))
	ship.dent = 0.3
	ship.fuel = 0.4
	sp.packed(a, ship)
	var other := {"id": "x", "item": "ship_heron", "cargo": []}
	sp.unpacked(a, other)
	var again := {"id": "x", "item": "ship_wren", "cargo": []}
	sp.unpacked(a, again)
	ok.call("upgrades stay with the owner while the ship is in the bag", not other.has("fit") and again.fit.hold == 1 and again.cargo.size() == 18 and a.more.space.kept.is_empty())
	ok.call("and so do its dents and its empty tank", again.get("dent", 0.0) == 0.3 and again.fuel == 0.4 and not other.has("dent"))

## Two lifts, a ship on each, and nobody keeps one who isn't there.
static func _hangar(ok: Callable, y: Yard, a: Dictionary, ship: Dictionary) -> void:
	var sp: ServerPart = y.part("space")
	a.pos = [250.0, 67.0, 262.0]
	sp.act(a, "space_yard", ["bring", "lift_b"])
	var way: PackedVector3Array = y.ferries[ship.id].pos if y.ferries.has(ship.id) else PackedVector3Array()
	ok.call("a ship floats into the hangar and onto the lift its owner chose", ship.yard == "lift_b" and way.size() > 30 and way[-1].length() < 0.1, "%s, %d points" % [ship.get("yard", ""), way.size()])
	var bad := []
	for i in way.size():
		var x: float = way[i].x + ship.pos[0]
		var up: float = way[i].y
		if x < 303.0 and up + Ships.spec(ship.item).high > 18.5: bad.append("%.1f high at %.0f" % [up, x])
		if x > ship.pos[0] + 14.0 and x < 298.0 and up < 5.8: bad.append("%.1f low at %.0f" % [up, x])
		if i > 0 and way[i].distance_to(way[i - 1]) > 3.0: bad.append("fast")
	ok.call("without touching the ceiling, the floor or a ship on the other lift", bad.is_empty(), str(bad.slice(0, 5)))
	sp.act(a, "space_yard", ["paint", "gold", ship.id])
	ok.call("nobody works on it before it stands", not ship.has("fit"))
	y.landed()
	ok.call("on the lift it stands in a yard that can do everything", Refit.yard(ship).get("tier", 0) == 3 and Refit.yard(ship).does.size() == 4)
	var b := y.add("Bob", "ship_pelican", Data.planet_index.meridian, [250.0, 67.0, 250.0])
	var d := y.add("Dan", "ship_heron", Data.planet_index.meridian, [252.0, 67.0, 250.0])
	for p in [b, d]:
		p.veh = ""
		y.ships["ship" + p.id].pilot = 0
	sp.act(b, "space_yard", ["bring", "lift_b"])
	ok.call("the next one gets the other lift", y.ships.shipBob.yard == "lift_a")
	y.landed()
	sp.act(d, "space_yard", ["bring"])
	ok.call("two lifts take two ships", y.ships.shipDan.get("yard", "") == "")
	b.pos = [250.0, 108.0, 250.0]
	for i in int(Yards.PATIENCE * 2.0) + 3: sp.yards.tick(0.5)
	ok.call("whoever leaves the hangar frees the lift", y.ships.shipBob.yard == "" and ship.yard == "lift_b")
	for q in ["Bob", "Dan"]:
		y.players.erase(y.by_id[q].peer)
		y.by_id.erase(q)
		y.ships.erase("ship" + q)
	y.ferries.clear()
	y.time += 60.0

## The boost empties the tank, standing still fills it, and without fuel a ship still flies.
static func _tank(ok: Callable) -> void:
	var y := yard()
	y.add("Ann", "ship_wren", -1, [0.0, 0.0, 0.0])
	var ship: Dictionary = y.ships.shipAnn
	var sp: ServerPart = y.part("space")
	ship.q = [0.0, 0.0, 0.0, 1.0, 1.0, 0.0, 0.0, 0.0]
	for i in 100: sp._burn(ship, 1.0)
	ok.call("flying without the boost needs no fuel", Refit.tank(ship) == 1.0)
	ship.q[5] = 1.0
	for i in 270: sp._burn(ship, 1.0)
	ok.call("half a tank is gone after half its minutes", absf(Refit.tank(ship) - 0.5) < 0.02, "%.2f" % Refit.tank(ship))
	for i in 400: sp._burn(ship, 1.0)
	ok.call("it never goes below empty", Refit.tank(ship) == 0.0)
	ship.pilot = 0
	for i in 601: sp._burn(ship, 1.0)
	ok.call("a parked ship is full again after a while", Refit.tank(ship) == 1.0, "%.2f" % Refit.tank(ship))

class Till extends ServerPart: ## takes any amount
	var took := 0
	func charge(_p: Dictionary, n: int, _why: String) -> bool:
		took += n
		return true
