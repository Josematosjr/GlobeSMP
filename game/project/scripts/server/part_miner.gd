extends ServerPart
## The miner's path: what experience is worth while digging, geodes, and the miner's bench. Rules: scripts/lode.gd.
## Only rock that nobody ever touched counts, so nothing can be put down and dug up again for points.

var jobs := {} ## peer -> {"b", "at": Vector3i, "item", "t": seconds left}: who works at a bench

func fresh() -> Dictionary: return {"found": {}, "dug": 0, "opened": 0}
func acts() -> Dictionary: return {"miner_bench": 3, "miner_ping": 0}
func joined(p: Dictionary) -> void: s.send(p, "miner_found", mine(p).found)
func left(p: Dictionary) -> void: jobs.erase(p.peer)
func level(p: Dictionary) -> int: return s.part("rep").level(p, "miner")
func facts(p: Dictionary) -> Array: return [["r_miner", "Minerals found", "%d of %d" % [mine(p).found.size(), Lode.minerals().size()]]] + ([["r_miner", "Ore dug", str(int(mine(p).dug))]] if int(mine(p).dug) > 0 else [])

func broken(p: Dictionary, x: int, y: int, z: int, id: int, held: Dictionary) -> void:
	if p.mode == "creative" or not Lode.rock(id) or not s.world(p.b).was_natural() or not Game.can_drop(Data.blocks[id], held): return
	var n := level(p)
	var got := Lode.ore(id)
	if got != "":
		if randf() < Lode.more(n):
			s.give(p, got, 1)
			s.send(p, "miner_more", [p.b, x, y, z, got])
		mine(p).dug += 1
		p.dirty = true
		s.did(p, "ore", got, 1)
	var q = p.inv[p.slot]
	if n > 0 and q != null and int(q[2]) > 0 and int(q[2]) < int(Data.item(q[0]).get("durability", 0)) and randf() < Lode.care(n): q[2] = int(q[2]) + 1
	if randf() < Lode.luck(n):
		var g := Lode.geode_at(Data.planets[p.b], y)
		s.give(p, g, 1)
		s.send(p, "miner_geode", [p.b, x, y, z, g])
		s.did(p, "geode", g, 1)

func act(p: Dictionary, kind: String, a: Array) -> void:
	if p.b < 0 or p.veh != "": return
	var it = p.inv[p.slot]
	if kind == "miner_ping":
		if it == null or it[0] != "rock_finder" or s.time - float(p.get("pinged", -9.0)) < 1.5: return
		p.pinged = s.time
		s.wear(p)
		s.did(p, "prospect")
		return
	if jobs.has(p.peer) or it == null: return
	var at := Vector3i(int(a[0]), int(a[1]), int(a[2]))
	if not _bench(p, at): return
	var r: Dictionary = Lode.d().refine
	if Lode.d().geodes.has(it[0]): _begin(p, at, it[0], float(Lode.d().crack))
	elif Lode.ingot(it[0]) != "":
		if level(p) < int(r.level): return s.tell(p, "Refining takes a Miner of level %d. Dig a little more ore first." % int(r.level), "#ffd27a")
		if Game.count_of(p.inv, it[0]) < int(r.ore) or Game.count_of(p.inv, "coal") < int(r.coal): return s.tell(p, "Refining takes %d raw metal and %d coal at a time." % [int(r.ore), int(r.coal)], "#ffd27a")
		_begin(p, at, it[0], float(r.seconds))

func _bench(p: Dictionary, at: Vector3i) -> bool:
	if not s.reach_ok(p, at.x, at.y, at.z): return false
	var d := Data.base(maxi(0, s.near_world(p, at.x, at.y, at.z).get_block(at.x, at.y, at.z)))
	if d != "miners_bench": return false
	if p.role == "admin" or s.access.may(p, "use", p.b, at.x, at.z): return true
	s.tell(p, "This belongs to %s." % s.nations.owner_name(p.b, at.x, at.z), "#ffd27a")
	return false

func _begin(p: Dictionary, at: Vector3i, item: String, secs: float) -> void:
	jobs[p.peer] = {"b": p.b, "at": at, "item": item, "t": secs}
	_show(p.b, at, "miner_work", [p.b, at.x, at.y, at.z, item, secs])

func _show(b: int, at: Vector3i, kind: String, d: Array) -> void:
	for q in s.nearby.people(b, [at.x + 0.5, float(at.y), at.z + 0.5], 32.0): s.send(q, kind, d)

## Nothing is taken before the work is done: who walks away keeps everything.
func step(dt: float) -> void:
	for peer in jobs.keys():
		var j: Dictionary = jobs[peer]
		var p: Dictionary = s.players.get(peer, {})
		j.t -= dt
		if p.is_empty() or p.b != j.b or p.veh != "" or not s.reach_ok(p, j.at.x, j.at.y, j.at.z):
			jobs.erase(peer)
			_show(j.b, j.at, "miner_work", [j.b, j.at.x, j.at.y, j.at.z, "", 0.0])
		elif j.t <= 0.0:
			jobs.erase(peer)
			_done(p, j)

func _done(p: Dictionary, j: Dictionary) -> void:
	var r: Dictionary = Lode.d().refine
	var out := [] # [item, count]
	var first := false
	if Lode.d().geodes.has(j.item):
		if Game.count_of(p.inv, j.item) < 1: return
		Game.take_from(p.inv, j.item, 1)
		var got := Lode.inside(j.item, randf(), randf())
		first = not mine(p).found.has(got[0])
		mine(p).found[got[0]] = int(mine(p).found.get(got[0], 0)) + 1
		mine(p).opened += 1
		out.append([got[0], 1])
		if got[1] != "": out.append([got[1], 1])
		s.send(p, "miner_found", mine(p).found)
		s.did(p, "crack", j.item, 1)
		if first and mine(p).found.size() == Lode.minerals().size(): s.did(p, "all_minerals")
	else:
		if Game.count_of(p.inv, j.item) < int(r.ore) or Game.count_of(p.inv, "coal") < int(r.coal): return
		Game.take_from(p.inv, j.item, int(r.ore))
		Game.take_from(p.inv, "coal", int(r.coal))
		out.append([Lode.ingot(j.item), int(r.ingots)])
		s.did(p, "refine", out[0][0], int(r.ingots))
	for q in out: s.give(p, q[0], q[1])
	p.inv_dirty = true
	p.dirty = true
	_show(j.b, j.at, "miner_open", [j.b, j.at.x, j.at.y, j.at.z, j.item, out, first, p.peer])
