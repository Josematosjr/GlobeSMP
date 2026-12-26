class_name TrafficTest
extends RefCounted
## Passing ships: do they come close, touch nothing, fly smoothly and stay out of worlds and the station?

static func run(ok: Callable) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 21
	for id in ["earth", "oruna", "luna"]:
		var pl := Space.planet(id)
		var w := Data.make_world(id)
		var made := 0
		var hits := 0
		var far := 0.0
		var jump := 0.0
		var turn := 0.0
		var longest := 0.0
		for n in 18:
			var x: float = r.randf() * pl.width
			var z: float = r.randf_range(0.1, 0.9) * pl.depth
			for cz in range(int(z - 190) >> 5, (int(z + 190) >> 5) + 1): for cx in range(int(floor(x - 190)) >> 5, (int(floor(x + 190)) >> 5) + 1): w.request(cx, cz)
			var until := Time.get_ticks_msec() + 4000
			while not w.is_loaded(int(x), int(z)) or not w.is_loaded(int(x) + 150, int(z) + 150) or not w.is_loaded(int(x) - 150, int(z) - 150):
				w.poll()
				OS.delay_msec(5)
				if Time.get_ticks_msec() > until: break
			var eye := {"pos": [x, float(w.top_y(int(x), int(z)) + 1), z], "yaw": r.randf() * TAU, "vel": Vector3.ZERO, "look": Vector3.FORWARD}
			var cast: String = Traffic.CASTS.keys()[n % Traffic.CASTS.size()]
			var p := Traffic.over(w, pl, eye, cast, r)
			if p.is_empty(): continue
			made += 1
			p.id = "t%d" % n
			p.t0 = 100.0
			longest = maxf(longest, Traffic.length(p))
			var e := _follow(p, func(o: Dictionary, size: Dictionary) -> bool:
				if o.pos[1] > 262.0: return false
				var b := Basis(o.q)
				for q in [Vector3.ZERO, b.x * size.half, -b.x * size.half, b.z * size.long, -b.z * size.long]:
					var at := [o.pos[0] + q.x, o.pos[1] + q.y, o.pos[2] + q.z]
					if w.is_loaded(int(floor(at[0])), int(floor(at[2]))) and w.get_block(int(floor(at[0])), int(floor(at[1])), int(floor(at[2]))) != 0: return true
					if not w.is_loaded(int(floor(at[0])), int(floor(at[2]))): return true
				return false, func(o: Dictionary) -> float: return Vector3(o.pos[0] - x, o.pos[1] - eye.pos[1], o.pos[2] - z).length())
			hits += e.hits
			far = maxf(far, e.near)
			jump = maxf(jump, e.jump)
			turn = maxf(turn, e.turn)
		ok.call("%s passing ships touch nothing" % id, made >= 15 and hits == 0, "%d of 18 places, %d hits, longest %.0f s" % [made, hits, longest])
		ok.call("%s they come close and fly smoothly" % id, far < 260.0 and jump < 60.0 and turn < 0.3, "farthest pass %.0f blocks, largest step %.0f blocks and %.2f rad in 0.1 s" % [far, jump, turn])
	# space: a player who drifts near each world, and one who flies fast
	var bad := []
	var made := 0
	var most := 0.0
	var turned := 0.0
	for q in Data.planets:
		for n in 30:
			var u := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized()
			var pos := []
			for i in 3: pos.append(Space.POS[q.id][i] + u[i] * ((2500.0 if q.kind == "station" else 3000.0 if q.kind == "belt" else float(q.radius) + Space.TOP) + r.randf() * 30000.0))
			var fast := n % 2 == 1
			var v := Vector3(r.randfn(), r.randfn(), r.randfn()).normalized() * r.randf_range(100.0, 5000.0) if fast else Vector3.ZERO
			var p := Traffic.space({"pos": pos, "vel": v, "look": Vector3(r.randfn(), r.randfn(), r.randfn()).normalized(), "yaw": 0.0}, Traffic.pick(r), r)
			if p.is_empty(): continue
			made += 1
			p.id = "s"
			p.t0 = 0.0
			var e := _follow(p, func(o: Dictionary, _s: Dictionary) -> bool:
				for i in 3: o.pos[i] += v[i] * o.t
				for g in Data.planets: if Space.altitude(g, o.pos) < (250.0 if Space.flat(g) else 5400.0): return true
				return false, func(o: Dictionary) -> float: return Vector3(o.pos[0] - pos[0] - v.x * o.t, o.pos[1] - pos[1] - v.y * o.t, o.pos[2] - pos[2] - v.z * o.t).length())
			if e.hits > 0: bad.append(q.id)
			most = maxf(most, e.near)
			turned = maxf(turned, e.turn)
	ok.call("in space they pass close by and never through a world", bad.is_empty() and made > 100 and most < 260.0 and turned < 0.3, "%d of 180, %s, farthest pass %.0f, %.2f rad in 0.1 s" % [made, bad, most, turned])
	var w := Data.make_world("meridian")
	var touched := 0
	var closest := INF
	for n in 24:
		var a := r.randf() * TAU
		var p := Traffic.station({"pos": [256.0 + cos(a) * 180.0, 110.0, 256.0 + sin(a) * 180.0], "vel": Vector3.ZERO, "yaw": 0.0, "look": Vector3.FORWARD}, Traffic.CASTS.keys()[n % Traffic.CASTS.size()], r)
		p.id = "m%d" % n
		p.t0 = 0.0
		var e := _follow(p, func(o: Dictionary, size: Dictionary) -> bool:
			var f := Space.to_flat(Space.planet("meridian"), o.pos, 0.0)
			return Vector2(f[0] - 256.0, f[2] - 256.0).length() < Station.ROUND + maxf(size.half, size.long), func(o: Dictionary) -> float: return Space.dist(o.pos, Space.POS.meridian))
		touched += e.hits
		closest = minf(closest, e.near)
	ok.call("they go around the station, not through it", touched == 0 and closest < 420.0, "%d hits, closest %.0f from the middle" % [touched, closest])

static func _follow(p: Dictionary, hit: Callable, off: Callable) -> Dictionary:
	var out := {"hits": 0, "near": 0.0, "jump": 0.0, "turn": 0.0}
	for i in p.ships.size():
		var near := INF
		var last := {}
		var t := 0.0
		while t < Traffic.length(p) + 1.0:
			var o := Traffic.at(p, i, p.t0 + t)
			t += 0.1
			if not o.on:
				last = {}
				continue
			o.t = t - 0.1
			if hit.call(o, Traffic.SHIPS[p.ships[i][0]]): out.hits += 1
			near = minf(near, off.call(o))
			if not last.is_empty():
				var d: Vector3 = Space.diff(o.pos, last.pos)
				out.jump = maxf(out.jump, d.length())
				out.turn = maxf(out.turn, (o.q as Quaternion).angle_to(last.q))
			last = o
		out.near = maxf(out.near, near)
	return out
