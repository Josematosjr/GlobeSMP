class_name ShipTest
## Checks that a ship flying by itself never touches a block. Run with `-- --selftest ships`.

static func run(ok: Callable, only := "") -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 79
	var stone: int = Data.bid("stone")
	for id in ["earth", "oruna", "aeris"]:
		if only != "" and id != only: continue
		var pl := Space.planet(id)
		var w := Data.make_world(id)
		var trips := 0
		var hits := 0
		var none := 0
		var jump := 0.0
		var spin := 0.0
		var off := 0.0
		var missed := 0
		var longest := 0.0
		var tries := 0
		var want := 12 if pl.get("floating", false) else 30
		while trips < want and tries < (6000 if pl.get("floating", false) else 400): # islands are small, most places are open air
			tries += 1
			var x: float = rng.randf() * pl.width
			var z: float = rng.randf_range(0.12, 0.88) * pl.depth
			if w.height(int(x), int(z)) < Space.SEA + 1: continue
			var item: String = ["ship_wren", "ship_heron", "ship_pelican"][trips % 3]
			_load(w, x, z, 128)
			for i in 14: # towers and walls, as players build them
				var tx := int(x) + rng.randi_range(-60, 60)
				var tz := int(z) + rng.randi_range(-60, 60)
				var h := rng.randi_range(8, 70)
				var g := w.top_y(tx, tz)
				for y in range(g + 1, mini(255, g + h)): for q in 3: w.set_block(posmod(tx + q * (i % 2), pl.width), y, tz + q * ((i + 1) % 2), stone)
			var a := Ships.find_spot(w, pl, x, z, item, 0, 48, 0.0)
			if a.is_empty():
				none += 1
				continue
			var far: float = [40.0, 300.0, 900.0, 6000.0][rng.randi() % 4]
			var turn := rng.randf() * TAU
			var bx: float = x + cos(turn) * far
			var bz: float = z + sin(turn) * far
			if bz < 80 or bz > pl.depth - 80 or w.height(int(bx), int(bz)) < Space.SEA + 1: continue
			_load(w, bx, bz, 70)
			var b := Ships.find_spot(w, pl, bx, bz, item, 0, 48, 0.0, [[a[0], a[2], Ships.radius(item)]])
			if b.is_empty():
				none += 1
				continue
			trips += 1
			var plan := Ferry.make(w, pl, "t", item, a, rng.randf() * TAU, b, 0.0, false, trips % 7 == 0)
			longest = maxf(longest, plan.time)
			var last := {}
			var t := 0.0
			var touched := false
			while t < plan.time + 0.1:
				var o := Ferry.at(plan, t)
				if not touched and _touches(w, o, item):
					touched = true
					print("      hit: ", item, " leg ", o.part, " at ", o.pos, " t ", t, " of ", plan.time)
				if not last.is_empty():
					var d := Vector3(Space.wrap_dx(pl, o.pos[0] - last.pos[0]), o.pos[1] - last.pos[1], o.pos[2] - last.pos[2]).length()
					var cut: bool = plan.cut > 0 and d > 60.0 # the middle of a long trip is skipped
					if not cut: jump = maxf(jump, d - maxf(o.speed, last.speed) * 0.125)
					if not cut: spin = maxf(spin, (o.q as Quaternion).angle_to(last.q))
				last = o
				t += 0.1
			hits += int(touched)
			var early: float = rng.randf() * plan.time # nobody may build where it still has to pass
			for i in 60:
				var o := Ferry.at(plan, lerpf(early, plan.time - 0.05, rng.randf()))
				var d := Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf() * (Ships.radius(item) - 0.6)
				var y: float = o.pos[1] + rng.randf() * Ships.spec(item).high
				if y < 255 and not Ferry.blocks_way(plan, pl, early, int(floor(o.pos[0] + d.x)), int(floor(y)), int(floor(o.pos[2] + d.y))): missed += 1
			off = maxf(off, Vector3(Space.wrap_dx(pl, last.pos[0] - b[0]), last.pos[1] - b[1], last.pos[2] - b[2]).length())
		ok.call("%s called ships touch nothing" % id, hits == 0 and trips >= want * 5 / 6, "%d trips, %d hits, longest %.0f s, no room %d" % [trips, hits, longest, none])
		ok.call("%s no building in the way of a called ship" % id, missed == 0, "%d places missed" % missed)
		ok.call("%s called ships move smoothly" % id, jump < 2.6 and spin < 0.35, "largest step %.2f blocks and %.2f rad in 0.1 s" % [jump, spin])
		ok.call("%s called ships end on the ground" % id, off < 0.01, "%.3f blocks off" % off)

	_report(ok)

## What the launcher is told must put the ship exactly where the game would.
static func _report(ok: Callable) -> void:
	var a := Aloft.new(null)
	var pl := Space.planet("oruna")
	var q := Quaternion(Basis.from_euler(Vector3(-0.2, 1.1, 0.3)))
	var seat := {"near": "oruna", "space": false, "pos": [70000.0, 900.0, 50000.0], "q": [q.x, q.y, q.z, q.w], "item": "ship_wren", "air": true, "id": "1"}
	var r: Dictionary = a.report({"ready": false, "seat": seat})
	var t := 4321.0
	var turn := Basis(Vector3.UP, Space.spin(pl, t))
	var at: Vector3 = turn * Vector3(r.pos[0], r.pos[1], r.pos[2])
	var there := Space.diff(Space.to_space(pl, 70000.0, 900.0, 50000.0, t), Space.POS.oruna)
	var nose := (turn * Basis(Quaternion(r.q[0], r.q[1], r.q[2], r.q[3]))) * Vector3.FORWARD
	var real := (Space.basis(pl, 70000.0, 50000.0, t) * Basis(q)) * Vector3.FORWARD
	ok.call("the launcher shows a ship over a planet where it is", r.frame == "world" and at.distance_to(there) < 1.0 and nose.distance_to(real) < 0.001, "%.3f blocks and %.4f off" % [at.distance_to(there), nose.distance_to(real)])
	seat.merge({"near": "luna", "space": true, "pos": [1.0, 2.0, 3.0]}, true)
	r = a.report({"ready": false, "seat": seat})
	ok.call("and in space", r.frame == "space" and r.near == "luna" and r.pos == [1.0, 2.0, 3.0] and Quaternion(r.q[0], r.q[1], r.q[2], r.q[3]).is_equal_approx(q))
	seat.air = false
	ok.call("and nothing when it is parked", a.report({"ready": false, "seat": seat}) == null)
	_lake(ok)
	_autopilot(ok)

## From everywhere to everywhere: does the way it chooses stay clear of the other worlds, and does it arrive?
## Oruna has lakes in its hills, far above the sea: nothing lands on their beds.
static func _lake(ok: Callable) -> void:
	var w := Data.make_world("oruna")
	var pl := Space.planet("oruna")
	_load(w, 249404, 100938, 70)
	var wet := Data.watery(w.get_block(249404, w.top_y(249404, 100938) + 1, 100938))
	var a := Ships.find_spot(w, pl, 249404.5, 100938.5, "ship_wren", 0, 48, 0.0)
	ok.call("ships never land on the bottom of a lake", not wet or a.is_empty() or not Data.watery(w.get_block(int(a[0]), int(ceil(a[1])), int(a[2]))), "%s, a lake there: %s" % [a, wet])

static func _autopilot(ok: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var auto := Autopilot.new()
	var lost := []
	var low := INF
	for q in Data.planets: for goal in Data.planets:
		if q.id == goal.id: continue
		for n in 1 if q.kind == "belt" or goal.kind == "belt" else 8:
			var u := Vector3(rng.randfn(), rng.randfn() * 0.5, rng.randfn()).normalized()
			var start := (700.0 if q.kind == "station" else float(q.radius) + Space.TOP - Space.SEA)
			var at := []
			for i in 3: at.append(Space.POS[q.id][i] + u[i] * start)
			var there := false
			for k in 4000:
				if Space.dist(at, Space.POS[goal.id]) < Autopilot.close(goal) + 50.0:
					there = true
					break
				var go := auto.way(at, goal)
				var room := INF
				for o in Data.planets: room = minf(room, Space.dist(at, Space.POS[o.id]) - Autopilot.size(o))
				for i in 3: at[i] += go[i] * clampf(room * 0.05, 20.0, 5000.0)
				for o in Data.planets: if o.id != goal.id and not Space.flat(o): low = minf(low, Space.altitude(o, at))
			if not there: lost.append("%s to %s" % [q.id, goal.id])
	ok.call("holding R flies to every world without coming near another", lost.is_empty() and low > Space.TOP - Space.SEA - 150.0, "%s, closest %d above another world" % [lost, low])

	_home(ok, auto, rng)

## The same for home: around its world and to the edge of the air above it, wherever the ship starts.
static func _home(ok: Callable, auto: Autopilot, rng: RandomNumberGenerator) -> void:
	var lost := []
	var low := INF
	var far := 0.0
	for q in Data.planets: for goal in Data.planets:
		if Space.flat(goal): continue
		for n in 1 if q.kind == "belt" or goal.kind == "belt" else 8:
			var u := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			var at := []
			for i in 3: at.append(Space.POS[q.id][i] + u[i] * (700.0 if q.kind == "station" else float(q.radius) + 900.0 if q.kind == "belt" else float(q.radius) + Space.TOP - Space.SEA + 30.0))
			var home := [rng.randf() * goal.width, 100.0, (0.08 + rng.randf() * 0.84) * goal.depth]
			var there := false
			var off := -1.0
			for k in 6000:
				var to := Autopilot.gate(goal, home, at, 50.0)
				if Space.altitude(goal, at) < Space.TOP - Space.SEA - 150.0:
					off = Space.basis(goal, home[0], home[2], 50.0).y.angle_to(Space.diff(at, Space.POS[goal.id])) * goal.radius # along the ground, also over a pole
					far = maxf(far, off / goal.radius)
					there = off < maxf(17000.0, goal.radius * 1.35) # the rest is flown in the air
					break
				var go := auto.way(at, goal, to)
				var room := INF
				for o in Data.planets: room = minf(room, Space.dist(at, Space.POS[o.id]) - Autopilot.size(o))
				for i in 3: at[i] += go[i] * clampf(room * 0.03, 20.0, 5000.0)
				for o in Data.planets: if o.id != goal.id and not Space.flat(o): low = minf(low, Space.altitude(o, at))
			if not there: lost.append("%s to a home on %s, %d away at height %d" % [q.id, goal.id, off, Space.altitude(goal, at)])
	ok.call("holding R flies home from anywhere", lost.is_empty() and low > Space.TOP - Space.SEA - 150.0, "%s, closest %d above another world, enters the air at most %.2f rad from home" % [lost, low, far])

static func _load(w: GlobeWorld, x: float, z: float, r: float) -> void:
	for cz in range(int(z - r) >> 5, (int(z + r) >> 5) + 1): for cx in range(int(floor(x - r)) >> 5, (int(floor(x + r)) >> 5) + 1): w.ensure(cx, cz)

static func _touches(w: GlobeWorld, o: Dictionary, item: String) -> bool:
	if o.pos[1] >= 256: return false
	if not w.is_loaded(int(floor(o.pos[0])), int(floor(o.pos[2]))): return true
	return not Ships.clear(w, o.pos[0], o.pos[1], o.pos[2], o.yaw, item, 0.05 if o.part in [0, 1, 5, 6] else -0.5, Ships.spec(item).high)
