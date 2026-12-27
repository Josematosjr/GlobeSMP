class_name StationTest
## Checks who gets which landing pad, the hangar and getting ships back. Run with `-- --selftest station`.

class Yard:
	func busy(_id: String) -> bool: return false
	func used(ship: Dictionary) -> bool: return ship.pilot != 0 or not ship.get("crew", []).is_empty()
	func may_fly(p: Dictionary, ship: Dictionary) -> bool: return ship.owner == p.id

class Server: ## just enough of the real one to ask the station's half
	var ships := {}
	var players := {}
	var by_id := {}
	var yard := Yard.new()
	var said := {} ## peer -> last message to the station screen
	var w := Data.make_world("meridian")
	func send(p: Dictionary, k: String, d: Variant) -> void: if k == "station": said[p.peer] = d
	func broadcast(_k: String, _d: Variant) -> void: pass
	func mark(_k: String, _id: Variant) -> void: pass
	func tell(_p: Dictionary, _t: String, _c := "") -> void: pass
	func tut(_p: Dictionary, _a: String, _b: String, _n: int) -> void: pass
	func teleport(p: Dictionary, b: int, pos: Array) -> void:
		p.b = b
		p.pos = pos
	func world(_b: int) -> GlobeWorld: return w
	func pilot(i: int, pos: Array) -> Dictionary: # a player in the air in their own ship
		var id := "s%d" % i
		var p := {"peer": i + 1, "id": "p%d" % i, "name": "P%d" % i, "b": Station.body(), "pos": pos, "veh": id, "ship": id, "q": [0, 0, 0, 1], "yaw": 0.0, "ready": true, "started": true}
		players[p.peer] = p
		by_id[p.id] = p
		ships[id] = {"id": id, "item": "ship_wren", "owner": p.id, "owner_name": p.name, "b": p.b, "pos": pos.duplicate(), "q": [0, 0, 0, 1], "pilot": p.peer, "crew": [], "cargo": []}
		return p

static func run(ok: Callable) -> void:
	var s := Server.new()
	var st := StationServer.new(s)
	var info := Station.data()
	var cramped: Array = info.shops.filter(func(p): return not st.can_stand([p.x, p.y, p.z]) or not st.can_stand([p.x - sin(p.yaw) * 3.4, p.y, p.z - cos(p.yaw) * 3.4]))
	ok.call("room to stand on both sides of the counter in every shop", info.shops.size() == 4 and cramped.is_empty(), str(cramped))
	cramped = info.spots.filter(func(p): return p.use != "sit" and not st.can_stand([p.x, p.y, p.z]))
	ok.call("room for everybody who works, sells or looks", cramped.is_empty(), "%d places, bad: %s" % [info.spots.size(), str(cramped.slice(0, 5))])
	var seats := GameSeats.new({"s": s}) # six Game Tables, and room for six people at each
	var tables := []
	var wood := Data.bid("game_table")
	for x in range(80, 440): for z in range(80, 300):
		s.w.ensure(x >> 5, z >> 5)
		if s.w.get_block(x, 108, z) == wood: tables.append(seats.chairs(seats.table_of(Station.body(), x, 108, z, wood)).size())
	ok.call("tables to play at", tables.size() == 6 and tables.min() >= 5, "chairs: " + str(tables))
	seats.hub = null
	var life := StationLife.new() # moving things never go through a wall, and leave room above people's heads
	life._fill()
	var solid := func(p: Vector3) -> bool:
		if minf(p.x, p.z) < 0.0 or maxf(p.x, p.z) >= 512.0: return false
		s.w.ensure(int(p.x) >> 5, int(p.z) >> 5)
		return Data.blocks[maxi(0, s.w.get_block(int(p.x), int(p.y), int(p.z)))].solid
	var hit := {}
	var low := {}
	for m in life.movers:
		if m.kind in ["fish", "whale", "koi", "dish"]: continue # made of light, in water, on a roof
		for i in 160:
			var x: Transform3D = m.way.call(i * 1.913)
			var mid := x.origin + Vector3(0, 0.5 if m.kind in ["cleaner", "tug"] else 0.0, 0)
			for side in [-1, 1]:
				var p: Vector3 = mid + x.basis.x.normalized() * side * (1.0 if m.kind == "tram" else 0.45)
				if solid.call(p): hit["%s %s" % [m.kind, Vector3i(p)]] = true
			if m.kind in ["courier", "tram"]:
				for d in 3: if solid.call(mid - Vector3(0, 1 + d, 0)): low["%s %s" % [m.kind, Vector3i(mid)]] = true
	life.free()
	ok.call("moving things never touch a block", hit.is_empty(), "%d: %s" % [hit.size(), str(hit.keys().slice(0, 14))])
	ok.call("what flies stays above everybody's head", low.is_empty(), "%d: %s" % [low.size(), str(low.keys().slice(0, 14))])
	var n := Station.pads().size()
	var a: Dictionary = s.pilot(0, [256.0, 200.0, 560.0])
	var b: Dictionary = s.pilot(1, [256.0, 200.0, 562.0])
	st.dock(a, 5)
	st.dock(b, 5)
	ok.call("two pilots who want the same pad get two pads", s.said[1].pad == 5 and s.said[2].k == "dock" and s.said[2].pad != 5, "%s %s" % [s.said[1].pad, s.said[2].pad])
	st.docked(a)
	ok.call("too far away to be landed", s.ships.s0.pilot == 1)
	var land := func(p: Dictionary):
		s.ships[p.veh].pos = Station.pad(int(s.ships[p.veh].pad)).pos.duplicate()
		st.docked(p)
	land.call(a)
	land.call(b)
	for i in range(2, n):
		var p: Dictionary = s.pilot(i, [256.0 + i, 200.0, 560.0])
		st.dock(p, 5)
		land.call(p)
	ok.call("every ship has its own pad", st.taken().size() == n, "%d pads, %d taken" % [n, st.taken().size()])
	var out: bool = s.players.values().all(func(p): return p.veh == "" and st.can_stand(p.pos))
	ok.call("everyone stands on solid ground beside their pad", out, str(s.players.values().filter(func(p): return not st.can_stand(p.pos)).map(func(p): return p.pos)))
	var late: Dictionary = s.pilot(n, [256.0, 200.0, 600.0])
	st.dock(late, 5)
	ok.call("a full station says so", s.said[late.peer].k == "full")
	st.stow(late)
	ok.call("then the ship goes to the hangar", s.ships["s%d" % n].stored and late.veh == "" and st.can_stand(late.pos), str(late.pos))
	for i in range(n + 1, n + 11): st.stow(s.pilot(i, [256.0, 200.0, 600.0]))
	var bays := {}
	for q in s.ships.values(): if q.get("stored", false) and q.bay >= 0: bays[q.bay] = true
	ok.call("the hangar takes any number and shows eight", bays.size() == 8 and s.ships.values().filter(func(q): return q.get("stored", false)).size() == 11)
	st.launch(a)
	ok.call("getting the ship: seated above the station", a.veh == "s0" and s.ships.s0.pilot == a.peer and s.ships.s0.pos[1] > 260 and s.ships.s0.pad == -1, str(s.ships.s0.pos))
	st.launch(b)
	ok.call("two ships called at once don't touch", Space.dist(s.ships.s0.pos, s.ships.s1.pos) > 30.0, "%.0f blocks apart" % Space.dist(s.ships.s0.pos, s.ships.s1.pos))
	st.launch(late)
	ok.call("out of the hangar", late.veh != "" and not s.ships[late.veh].stored)
	st.dock(late, -1)
	ok.call("a freed pad can be used again", s.said[late.peer].k == "dock")
	st.dock(a, -1)
	s.by_id.erase("p9")
	st.dock(b, -1)
	ok.call("someone offline makes room", s.said[b.peer].k == "dock" and s.ships.s9.stored)
	s.ships.s0.b = -1
	st.coming.clear()
	st.tick(0.5)
	ok.call("flying away gives the pad back", s.ships.s0.pad == -1)
	for id in ["s1", late.veh]: # a pilot loses the connection in the middle of a landing
		s.ships[id].pilot = 0
	st.tick(0.5)
	ok.call("a ship left in the air ends up on its pad", s.ships.s1.pos == Station.pad(s.ships.s1.pad).pos)
	var gates: Array = Station.data().gates
	var bad := []
	for id in Station.data().places:
		if not st.can_stand(Station.place(id).pos): bad.append(id)
	ok.call("every transit stop has floor and room", bad.is_empty() and gates.size() > 0, str(bad))
	a.b = Station.body()
	a.veh = ""
	a.pos = [10.0, 5.0, 10.0]
	st.tick(0.5)
	ok.call("falling off the station brings you back", st.can_stand(a.pos), str(a.pos))
	# the autopilot: from anywhere around the station to every pad
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var hits := []
	var slow := 0
	for i in 3 * n:
		var from := Vector3.ZERO
		while from == Vector3.ZERO or Station.touches(s.w, from, 9.0): # any free place a ship may be
			var ang := rng.randf() * TAU
			var r := rng.randf_range(30.0, 520.0)
			from = Vector3(256.0 + sin(ang) * r, rng.randf_range(20.0, 330.0), 256.0 + cos(ang) * r)
		var pad := Station.pad(i % n)
		var t := Time.get_ticks_msec()
		var way := Station.route(s.w, from, pad)
		slow = maxi(slow, Time.get_ticks_msec() - t)
		var to := Vector3(pad.pos[0], pad.pos[1], pad.pos[2])
		way.append(to + Vector3(0, 13, 0))
		way.append(to + Vector3(0, 0.6, 0))
		var last := from
		for k in way.size():
			for q in 101:
				var at: Vector3 = last.lerp(way[k], q / 100.0)
				if Station.touches(s.w, at, 6.5):
					hits.append([i % n, k, way.size(), at])
					break
			last = way[k]
	ok.call("the autopilot never touches the station", hits.is_empty(), "%d of %d ways, slowest plan %d ms %s" % [hits.size(), 3 * n, slow, str(hits.slice(0, 5))])
