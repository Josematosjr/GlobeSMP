extends ServerPart
## Decides when and where other ships pass by: only close to people who are playing, every few minutes. See traffic.gd.

const FIRST := [35.0, 80.0] ## seconds after somebody arrives in a place
const AGAIN := [110.0, 230.0]
const AT_STATION := [45.0, 110.0] ## it is a port
const TOGETHER := 2000.0 ## people this close to each other see the same ships
const IDLE := 90.0 ## seconds without moving or looking around: nobody is there

var rng := RandomNumberGenerator.new()
var eyes := {} ## player id -> {b, pos, at, vel, look, yaw, awake, due}
var count := 0
var soon := {} ## player id -> {cast, seed, eye, land, until}: waiting for the land the ships fly over

func start() -> void: rng.randomize()
func left(p: Dictionary) -> void:
	eyes.erase(p.id)
	soon.erase(p.id)

func step(_dt: float) -> void:
	for id in soon.keys():
		var k: Dictionary = soon[id]
		var p: Dictionary = s.by_id.get(id, {})
		if p.is_empty() or p.b != k.eye.b:
			soon.erase(id)
			continue
		var w: GlobeWorld = s.world(p.b)
		k.land = k.land.filter(func(c: Vector2i) -> bool: return not w.is_loaded(c.x << 5, c.y << 5))
		if not k.land.is_empty() and Time.get_ticks_msec() < k.until: continue
		soon.erase(id)
		_send(p, Traffic.over(w, Data.planets[p.b], k.eye, k.cast, _dice(k.seed)))

func _dice(n: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = n
	return r

func slow(_dt: float) -> void:
	for p in s.players.values():
		if not p.ready or not p.started: continue
		var e := _watch(p)
		if s.time < e.due or s.time - e.awake > IDLE: continue
		if send_by(p, "") == "": e.due = s.time + 15.0 # not here, not now

## What the server knows about how somebody moves.
func _watch(p: Dictionary) -> Dictionary:
	var now: float = s.time
	var e: Dictionary = eyes.get(p.id, {})
	if e.is_empty() or e.b != p.b or absf(now - e.at) > 60.0: # new here, or an admin moved the clock
		var due: float = now + rng.randf_range(FIRST[0], FIRST[1])
		if not e.is_empty() and absf(now - e.at) < 60.0: due = minf(e.due, due)
		e = {"b": p.b, "pos": p.pos.duplicate(), "at": now, "vel": Vector3.ZERO, "yaw": p.yaw, "look": Vector3.FORWARD, "awake": now, "due": due}
		eyes[p.id] = e
	var dt: float = now - e.at
	if dt > 0.3:
		var d := Space.diff(p.pos, e.pos)
		if p.b >= 0: d.x = Space.wrap_dx(Data.planets[p.b], d.x)
		e.vel = d / dt
		if d.length() > 0.3 or absf(angle_difference(e.yaw, p.yaw)) > 0.02 or p.veh != "": e.awake = now
		e.pos = p.pos.duplicate()
		e.at = now
		e.yaw = p.yaw
	if p.veh != "" and p.q.size() >= 4:
		var q := Basis(Quaternion(p.q[0], p.q[1], p.q[2], p.q[3]).normalized())
		e.look = -q.z
		e.up = q.y
	return e

## Ships pass by this player now. Returns what kind, or "" if there is no way for them here.
func send_by(p: Dictionary, cast: String) -> String:
	if not Traffic.CASTS.has(cast): cast = Traffic.pick(rng)
	var e := _watch(p)
	var plan := {}
	if p.b < 0: plan = Traffic.space(e, cast, rng)
	elif Space.belt(p.b): return "" # too crowded with rocks
	elif Data.planets[p.b].kind == "station": plan = Traffic.station(e, cast, rng)
	else:
		var w: GlobeWorld = s.world(p.b)
		var top := Ships.floor_at(w, Data.planets[p.b], int(floor(p.pos[0])), int(floor(p.pos[2])))
		if top > p.pos[1] + 14.0: return "" # deep under the ground
		var k := {"cast": cast, "seed": rng.randi(), "eye": e.duplicate(true), "until": Time.get_ticks_msec() + 2500}
		var miss := {}
		plan = Traffic.over(w, Data.planets[p.b], e, cast, _dice(k.seed), miss)
		if plan.is_empty(): return ""
		if not miss.is_empty(): # fetch that land first, so they can fly low
			k.land = s.hold_land(p.b, miss.keys())
			soon[p.id] = k
			e.due = s.time + 20.0
			return cast
	if plan.is_empty(): return ""
	_send(p, plan)
	return cast

## To the player and everybody close by.
func _send(p: Dictionary, plan: Dictionary) -> void:
	if plan.is_empty(): return
	count += 1
	plan.id = "npc%d" % count
	plan.t0 = s.time + 0.3
	var here: Array = p.pos if p.b < 0 else Space.to_space(Data.planets[p.b], p.pos[0], p.pos[1], p.pos[2], s.time)
	var port: bool = p.b >= 0 and Data.planets[p.b].kind == "station"
	var gap: Array = AT_STATION if port else AGAIN
	for q in s.players.values():
		if not q.ready or not q.started: continue
		var there: Array = q.pos if q.b < 0 else Space.to_space(Data.planets[q.b], q.pos[0], q.pos[1], q.pos[2], s.time)
		if q != p and (Space.dist(here, there) > TOGETHER or plan.along != Vector3.ZERO): continue
		s.send(q, "traffic", plan)
		_watch(q).due = s.time + Traffic.length(plan) + rng.randf_range(gap[0], gap[1])
