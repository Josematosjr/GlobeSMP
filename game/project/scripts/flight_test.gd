class_name FlightTest
extends RefCounted
## Flies the real ship code without a screen: `--selftest flight`. Keys are pressed by the test.

class Pilot extends PlayerDrive:
	var keys := {}
	func down(k: Key) -> float: return 1.0 if keys.get(k, false) else 0.0
	func send() -> void: pass
	func _borders() -> void:
		super()
		var s := view.recentre(l)
		l -= s

class Sound extends RefCounted:
	func play(_a = null, _b = null, _c = null) -> void: pass

class Screen extends RefCounted:
	var said := ""
	func tip(t: String) -> void: said = t

class Things extends RefCounted:
	var ships := {}
	var people := {}

class Game_ extends RefCounted:
	var ents := Things.new()
	var sfx := Sound.new()
	var ui := Screen.new()
	var home := {}
	var opt := {"invert": 1.0}
	func playing() -> bool: return true
	var jobs = null
	var garage = null
	func get_node_or_null(n): return {"part_jobs": jobs, "part_garage": garage}.get(n)
class Yard extends ClientPart: ## and for client/part_garage.gd: a landing pad right here
	var at := []
	var pads := {}
	func landing(_p, _reach: float) -> Dictionary: return {"pos": at, "yaw": 0.0, "b": 0, "item": "landing_pad"}
class Ride extends RefCounted: ## stands in for client/part_jobs.gd: a passenger at a place
	var at := []
	var slow := INF
	func goal() -> Dictionary: return {"b": 0, "pos": at, "name": "Somewhere"}
	func landing(p, reach: float) -> Dictionary: return {"pos": at, "yaw": 0.0, "b": 0} if p.view.body == 0 and p.view.loc(at).distance_to(p.l) < reach + 200.0 else {}
	func cap() -> float: return slow

static var _worlds := {}

static func pilot(b: int, at: Array, item := "ship_wren") -> Pilot:
	var p := Pilot.new()
	p.c = Game_.new()
	p.view = View.new()
	for q in Data.planets:
		if not _worlds.has(q.id):
			_worlds[q.id] = Data.make_world(q.id)
			if q.kind == "station": land_at(_worlds[q.id], 256, 256, 255)
		p.view.cores[q.id] = _worlds[q.id]
	p.view.set_frame(b, at)
	p.l = p.view.loc(at)
	p.c.ents.ships["s"] = {"id": "s", "item": item, "b": b, "pos": at, "q": [0, 0, 0, 1], "top": 0.0}
	p.veh = "s"
	p.pilot = true
	p.flight.setup(p)
	p.chase.p = p
	p.flight.enter(true)
	return p

static func point(p: Pilot, dir: Vector3) -> void:
	p.q = Quaternion(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT))
	p._angles_from(Basis(p.q))
	p.flight.aim = p.q

static func fly(p: Pilot, sec: float, each := Callable()) -> void:
	var t := 0.0
	while t < sec:
		p.view.time += 1.0 / 60
		p.flight.step(p.veh_info(), 1.0 / 60)
		t += 1.0 / 60
		if each.is_valid() and each.call(t): return

static func done(p: Pilot) -> void:
	p.view.free()
	p.free()

static func land_at(w: GlobeWorld, x: float, z: float, r: float) -> void:
	for cz in range(int(z - r) >> 5, (int(z + r) >> 5) + 1): for cx in range(int(x - r) >> 5, (int(x + r) >> 5) + 1): w.ensure(cx, cz)

static func run(ok: Callable, only := "") -> void:
	if only in ["", "autopilot"]: _autopilot(ok)
	if only in ["", "hold"]: _hold(ok)
	if only in ["", "landing"]: _landing(ok)
	if only in ["", "landing"]: _taxi(ok)
	_worlds.clear()

## Holding R never takes the speed away, the ship gets out of the station from every side, and it arrives.
static func _autopilot(ok: Callable) -> void:
	var starts := []
	for h in [130.0, 300.0, 2000.0]: starts.append(["earth", [204592.0, h, 38110.0], Vector3(0.3, 0.1, -1), 6.0])
	var pads := Station.pads()
	for i in range(0, pads.size(), maxi(1, pads.size() / 7)): starts.append(["meridian", [pads[i].pos[0], pads[i].pos[1] + 14.0, pads[i].pos[2]], Vector3(pads[i].dir[0], 0, pads[i].dir[1]), 0.0])
	starts.append(["space", [Space.POS.earth[0] + Space.planet("earth").radius * 1.6, Space.POS.earth[1], Space.POS.earth[2]], Vector3(0.3, 0.1, -1), 6.0])
	var lost := []
	var slow := []
	var crawl := []
	var longest := 0.0
	for start in starts:
		for to in ["luna", "meridian", "oruna", "earth", "home"]:
			if start[0] == to: continue
			var p := pilot(-1 if start[0] == "space" else Space.planet(start[0]).index, start[1])
			if to == "home": p.c.home = {"b": Data.planet_index.earth, "pos": [212592.0, 110.0, 38110.0]}
			point(p, start[2].normalized())
			p.keys[KEY_W] = true
			fly(p, start[3])
			p.keys[KEY_W] = false
			p.flight.auto.to = to # look at it, as a pilot must
			var see: Vector3 = p.flight.auto.steer(0.0).dir
			p.flight.auto.to = ""
			if start[3] > 0: point(p, Vector3(see.x, clampf(see.y, -0.5, 0.9), see.z).normalized() if p.view.body >= 0 else see)
			var far: float = p.flight.auto.left
			var o := {"before": p.speed, "least": INF, "crawl": 0.0, "t": 0.0, "log": [], "next": 0.0}
			p.flight.auto.go(to)
			fly(p, 150.0, func(t: float) -> bool:
				o.t = t
				if t >= o.next:
					o.next += 4.0
					o.log.append("%d/%d" % [p.speed, p.flight.top])
				if p.flight.auto.on and t < 4.0: o.least = minf(o.least, p.speed)
				if p.flight.auto.on and not p.flight.auto.stopping and t > 8.0 and p.speed < 25.0 and p.flight.auto.left > 150.0: o.crawl += 1.0 / 60
				return not p.flight.auto.on)
			var name := "%s %s to %s" % [start[0], start[1], to]
			if p.flight.auto.on: lost.append("%s: %s" % [name, " ".join(o.log)])
			if o.least < o.before * 0.8 and o.before > 20.0 and far > o.before * 9.0: # otherwise it has to brake
				slow.append("%s: from %d down to %d" % [name, o.before, o.least])
			if o.crawl > 2.0: crawl.append("%s: %.0f s, %s" % [name, o.crawl, " ".join(o.log)])
			longest = maxf(longest, o.t)
			done(p)
	ok.call("holding R arrives from everywhere", lost.is_empty(), "longest %.0f s %s" % [longest, lost])
	ok.call("it never takes the speed away", slow.is_empty() and crawl.is_empty(), "%s %s" % [slow, crawl])

## Speed kept by a tap of R, by a long press at nothing, and after taking over from the autopilot.
static func _hold(ok: Callable) -> void:
	var bad := []
	for boost in [false, true]:
		for how in ["tap", "long", "take over"]:
			var p := pilot(Data.planet_index.earth, [204592.0, 700.0, 38110.0])
			point(p, Vector3(1, -0.02, 0).normalized())
			p.keys = {KEY_W: true, KEY_SHIFT: boost}
			fly(p, 8.0)
			var was := p.speed
			if how == "take over":
				p.keys = {}
				p.flight.auto.go("luna")
				fly(p, 3.0)
				was = p.speed
				p.keys = {KEY_A: true}
				fly(p, 0.3)
			else:
				p.keys[KEY_R] = true
				p.flight.auto.press()
				fly(p, 0.1 if how == "tap" else 1.0)
			p.keys = {}
			fly(p, 6.0)
			if p.flight.auto.on or p.speed < was * 0.85: bad.append("%s%s: %d, then %d" % [how, " with boost" if boost else "", was, p.speed])
			p.keys = {KEY_S: true}
			fly(p, 6.0)
			p.keys = {}
			fly(p, 1.0)
			if p.speed > 20.0: bad.append("%s: S leaves it at %d" % [how, p.speed])
			p.keys = {KEY_W: true}
			fly(p, 10.0)
			if p.speed < p.flight.top * 0.8: bad.append("%s: W brings only %d of %d" % [how, p.speed, p.flight.top])
			done(p)
	ok.call("R keeps the speed, S and W change it", bad.is_empty(), str(bad))

## A taxi flies to its passenger and lands beside them by itself. Falling rocks slow it down.
static func _taxi(ok: Callable) -> void:
	var bad := []
	for start in [[0, [204592.0, 150.0, 38110.0]], [0, [212300.0, 150.0, 38110.0]], [-1, [Space.POS.earth[0] + Space.planet("earth").radius * 1.6, Space.POS.earth[1], Space.POS.earth[2]]]]:
		var p := pilot(start[0], start[1], "taxi_cab")
		p.c.jobs = Ride.new()
		land_at(_worlds.earth, 212592.0, 38110.0, 100.0)
		p.c.jobs.at = [212592.5, float(Ships.floor_at(_worlds.earth, Space.planet("earth"), 212592, 38110)), 38110.5]
		p.flight.auto.go(Autopilot.JOB)
		fly(p, 200.0, func(_t: float) -> bool: return p.flight.mode == Flight.GROUND)
		var off := p.view.loc(p.c.jobs.at) - p.l if p.view.body == 0 else Vector3.INF
		if p.flight.mode != Flight.GROUND or Vector2(off.x, off.z).length() > 4.0: bad.append("from %s: %s, mode %d" % [start[1], off, p.flight.mode])
		done(p)
	ok.call("a taxi lands beside its passenger by itself", bad.is_empty(), str(bad))
	var deep := pilot(0, [212620.0, 340.0, 38110.0], "taxi_cab") # the ground fell away under it: over a valley it stops higher up
	deep.c.jobs = Ride.new()
	deep.c.jobs.at = [212592.5, float(Ships.floor_at(_worlds.earth, Space.planet("earth"), 212592, 38110)), 38110.5]
	fly(deep, 1.0)
	var high: float = deep.flight.height
	deep.flight.land()
	fly(deep, 60.0, func(_t: float) -> bool: return deep.flight.mode == Flight.GROUND)
	ok.call("also from high above it", high > 170.0 and deep.flight.mode == Flight.GROUND, "%d blocks up, mode %d" % [high, deep.flight.mode])
	done(deep)
	var q := pilot(-1, [Space.POS.earth[0] + Space.planet("earth").radius * 3.0, Space.POS.earth[1], Space.POS.earth[2]], "taxi_cab")
	q.c.jobs = Ride.new()
	q.c.jobs.at = [212592.0, 110.0, 38110.0]
	point(q, Vector3.RIGHT)
	q.keys = {KEY_W: true}
	fly(q, 6.0)
	var free := q.speed
	q.c.jobs.slow = 420.0
	fly(q, 6.0)
	ok.call("rocks on the way slow it down", free > 600.0 and q.speed < 440.0, "%d, then %d" % [free, q.speed])
	done(q)

## F close to the ground: down, not up first.
static func _landing(ok: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var bad := []
	var longest := 0.0
	var rose := 0.0
	var n := 0
	for world in ["earth", "oruna", "luna"]:
		var pl: Dictionary = Space.planet(world)
		for i in 14:
			var x: float = (204592.0 if world == "earth" else pl.width * 0.4) + rng.randf_range(-600, 600)
			var z: float = (38110.0 if world == "earth" else pl.depth * 0.45) + rng.randf_range(-600, 600)
			var p := pilot(pl.index, [x, 200.0, z])
			land_at(p.world(), x, z, 230.0)
			var top := p.flight._top(int(floor(x)), int(floor(z)))
			for a in range(-6, 7, 2): for b in range(-6, 7, 2): top = maxf(top, p.flight._top(int(floor(x)) + a, int(floor(z)) + b))
			p.l.y = top + [3.0, 6.0, 15.0, 60.0][i % 4]
			point(p, Vector3(sin(i), 0, cos(i)))
			p.speed = [0.0, 0.0, 12.0, 45.0][(i / 4) % 4]
			p.vel = p.flight._fwd() * p.speed
			p.flight._measure()
			p.flight.land()
			if p.flight.mode != Flight.LAND: # no open ground there
				done(p)
				continue
			n += 1
			var o := {"y": p.l.y, "up": 0.0, "t": 0.0, "hit": false}
			var need: float = p.flight._legs[0].get("over", 0.0)
			fly(p, 40.0, func(t: float) -> bool:
				o.t = t
				o.up = maxf(o.up, p.l.y - o.y)
				return p.flight.landed)
			if not p.flight.landed: bad.append("%s %d never lands" % [world, i])
			elif o.up > maxf(0.4, need - o.y + 0.6): bad.append("%s %d rises %.1f, needs %.1f" % [world, i, o.up, need - o.y])
			if need <= o.y: rose = maxf(rose, o.up)
			longest = maxf(longest, o.t)
			done(p)
	var p2 := pilot(0, [204592.0, 200.0, 38110.0])
	p2.c.garage = Yard.new()
	p2.c.garage.at = [204600.0, 100.0, 38110.0]
	var alone: Array = p2.flight.place_to_land(Flight.PAD_REACH).pos
	p2.c.jobs = Ride.new()
	p2.c.jobs.at = [204652.0, 100.0, 38110.0]
	ok.call("a taxi lands at its stop, also with a landing pad closer by", alone == p2.c.garage.at and p2.flight.place_to_land(Flight.PAD_REACH).pos == p2.c.jobs.at, "")
	p2.c.garage.free()
	done(p2)
	ok.call("F goes straight down", bad.is_empty() and n > 20, "%d landings, longest %.1f s, rises at most %.2f when nothing is in the way %s" % [n, longest, rose, bad])
