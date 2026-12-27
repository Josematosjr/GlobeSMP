extends RefCounted
## The living towns: `-- --selftest towns`, some of them only with `--only oruna`. Everybody stands on something, nobody walks
## through walls, there are always people about, and every shopkeeper has something to say.
## If the walls or floors fail after a town changed, run tools/folk/plan.py again.

static func run(ok: Callable) -> void:
	var part: GDScript = load("res://scripts/client/part_aliens.gd")
	var t := AlienRound.texts("a town")
	var only: String = preload("res://scripts/main.gd").arg("--only")
	var bad := []
	var known := {}
	for id in Towns.all():
		var town := Towns.of(id)
		var rec: Array = Data.places[town.world].filter(func(q): return q.id == id)
		if rec.is_empty() or int(rec[0].x) != int(town.x) or int(rec[0].z) != int(town.z): bad.append(id + " has moved")
		if Towns.at(Data.planet_index[town.world], town.x + 5.0, town.z) != id: bad.append(id + " is not found")
		var cast := AlienRound.cast(id)
		for q in cast.values():
			if known.has(q.id) or not (q.id.begins_with(id + "/") or q.has("house")) or q.name == "" or q.hello.is_empty() or q.ask.size() < 2: bad.append(q.id)
			for a in q.ask: if a.size() != 2 or a[1].length() > 230: bad.append(q.id + ": " + a[0])
			known[q.id] = true
		for s in town.shops: if Trade.shop(s).is_empty() or not cast.has(id + "/" + s): bad.append(id + ": nobody for " + s)
	ok.call("every town has its shopkeepers", bad.is_empty(), "%d towns, %d people with a name %s" % [Towns.all().size(), known.size(), str(bad.slice(0, 6))])
	for id in Towns.all(): if only == "" or id.begins_with(only):
		_town(ok, part, t, id)
		_tables(ok, id)

class Ground: ## as much of the server as GameSeats needs to look for chairs
	var s := self
	var w: GlobeWorld
	func world(_b: int) -> GlobeWorld: return w

## The Game Tables of a town stand where the data says, and at least five people can sit down at each.
static func _tables(ok: Callable, id: String) -> void:
	var town := Towns.of(id)
	var g := Ground.new()
	g.w = Data.make_world(town.world)
	var b: int = Data.planet_index[town.world]
	var seats := GameSeats.new(g)
	var said := []
	var good: bool = not town.get("tables", []).is_empty()
	for q in town.get("tables", []):
		g.w.ensure(int(q[0]) >> 5, int(q[2]) >> 5)
		var n := g.w.get_block(int(q[0]) - 1, int(q[1]), int(q[2]) - 1)
		if n <= 0 or Data.blocks[n].get("use", "") != "games":
			good = false
			said.append("no table at %s" % str(q))
			continue
		var at := seats.table_of(b, int(q[0]) - 1, int(q[1]), int(q[2]) - 1, n)
		var many := seats.chairs(at).size()
		good = good and many >= 5 and at.x == float(q[0]) and at.z == float(q[2])
		said.append("%d chairs" % many)
	g.s = null
	seats.hub = null
	ok.call(id + ": tables to play at", good, str(said))

static func _town(ok: Callable, part: GDScript, t: Dictionary, id: String) -> void:
	var town := Towns.of(id)
	var w := Data.make_world(town.world)
	var bad := {}
	var all := AlienRound.everybody(id)
	var least := 999
	var noon := 0
	var steps := 0
	var fast := 0.0
	var named := {}
	for a in all:
		if a.id: named[a.id] = true
		elif not t.hail.has(a.job): bad[a.job] = "no words"
		for q in a.acts: if q[3] != "home" and not part.DOES.has(q[3]): bad[q[3]] = "no such move"
	for id_ in AlienRound.cast(id): if not named.has(id_): bad[id_] = "lives nowhere"
	var day := all[0].round
	var from := -all[0].shift
	for k in int(day / 1.5):
		var clock := from + k * 1.5
		var out := 0
		for a in all:
			var was := a.pos
			var hid := a.gone
			a.go(clock)
			if a.gone: continue
			out += 1
			if a.walks: fast = maxf(fast, a.speed)
			if k and not hid and a.pos.distance_to(was) > 11.0: bad["%d jumps" % a.i] = [a.job, was, a.pos]
			if (k + a.i) % 3: continue
			steps += 1
			var x := floori(a.pos.x + town.x)
			var z := floori(a.pos.z + town.z)
			var y := floori(a.pos.y + 0.6)
			w.ensure(x >> 5, z >> 5)
			for h in ([0] if a.walks else [0, 1]): # on narrow stairs a hat may brush the ceiling
				var b := w.get_block(x, floori(a.pos.y + (0.85 if a.walks else 0.55)) + h, z)
				if b > 0 and Data.blocks[b].get("solid", true) and Data.blocks[b].shape == "cube": bad["%d in a wall" % a.i] = [a.job, a.doing(), x, y + h, z, Data.blocks[b].id]
			var under := 0.0 # how far below their feet the ground is; on steep stairs they are lifted a little early
			while under < 3.0 and w.get_block(x, floori(a.pos.y - 0.05 - under), z) == 0: under += 0.25
			if under > (2.1 if a.walks else 0.3): bad["%d in the air" % a.i] = [a.job, a.doing(), x, snappedf(a.pos.y, 0.01), z, a.walks, under]
		if k * 1.5 > day * 0.3 and k * 1.5 < day * 0.8: least = mini(least, out)
		if absf(k * 1.5 - day * 0.5) < 0.8: noon = out
	ok.call(id, bad.is_empty() and least >= 12 and fast < 6.5, "%d people, %d out at noon, never fewer than %d by day, %d places looked at %s" % [all.size(), noon, least, steps, "" if bad.is_empty() else str(bad.size()) + " " + str(bad).left(700)])
