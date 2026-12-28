extends RefCounted
## Meridian offices, barbers and restaurants: `-- --selftest houses`, some of them only with `--only oruna`.
## Everybody who works there stands on a floor, barbers have a chair, every table can be served, and no meal earns money.

static func run(ok: Callable) -> void:
	var only: String = preload("res://scripts/main.gd").arg("--only")
	var bad := []
	var recs := {}
	for w in Data.places: for p in Data.places[w]: if p.has("house"): recs[p.id] = p
	var cards := Towns.houses()
	for id in recs:
		if not cards.has(id) or int(cards[id].x) != int(recs[id].x) or int(cards[id].z) != int(recs[id].z): bad.append(id + " was not planned, or has moved")
		elif Towns.house(Data.planet_index[cards[id].world], float(recs[id].x) + 3.0, float(recs[id].z)).get("id", "") != id: bad.append(id + " is not found")
		if Quests.has_board(recs[id]): bad.append(id + " has a notice board")
	for id in cards: if not recs.has(id): bad.append(id + " does not exist")
	var kinds := {}
	for h in cards.values(): kinds[h.what] = kinds.get(h.what, 0) + 1
	ok.call("every house is known", bad.is_empty() and kinds.size() == 3, "%s %s" % [kinds, bad.slice(0, 6)])
	bad = []
	Jobs.start()
	for h in cards.values(): if h.what == "meridian":
		var o: Array = Jobs.book.offices.filter(func(q): return q.get("building", "") == h.id)
		var want: Dictionary = recs[h.id].house
		if o.size() != 1 or str(o[0].get("desk")) != str(want.desk) or str(o[0].get("park")) != str(want.park): bad.append(h.id)
	ok.call("every office building has its counter in jobs.json", bad.is_empty(), str(bad) + (" run tools/folk/offices.py" if bad.size() else ""))
	_menus(ok, cards)
	bad = []
	var chairs := 0
	var ways := 0
	var worst := 0.0
	for id in cards:
		if only != "" and not id.begins_with(only): continue
		var h: Dictionary = cards[id]
		var w := Data.make_world(h.world)
		var crowd := Towns.crowd(id)
		var out: Array[AlienRound] = AlienRound.everybody(crowd).filter(func(a): return a.card.get("house", "") == id)
		var town := Towns.of(crowd)
		var off := Vector3(Space.wrap_dx(Data.planets[Data.planet_index[h.world]], float(h.x) - float(town.x)), 0, float(h.z) - float(town.z))
		if out.size() != h.people.size(): bad.append(id + ": somebody is missing")
		for a in out:
			a.go(300.0)
			var at := a.pos - off
			if a.gone or not _stands(w, h, at): bad.append("%s stands badly at %s" % [a.id, at])
			if a.job == "barber":
				var n := _chairs(w, h, at)
				chairs += n
				if n == 0 or a.card.get("shop", "") != "barber": bad.append(a.id + " has no chair")
			elif a.card.get("does", "") == "shop": bad.append(a.id + " sells something")
		if h.what != "table": continue
		var o := Dine.waiter(out, id)
		if o == null: bad.append(id + ": no waiter"); continue
		for t in h.tables.size():
			for q in h.tables[t].seats:
				var b := _block(w, h, Vector3(q[0] + 0.5, q[1], q[2] + 0.5))
				if not Pieces.of(maxi(0, b)).has("seat"): bad.append("%s: no chair at table %d" % [id, t])
				var got := Dine.place(Data.planet_index[h.world], int(h.x) + int(q[0]), int(q[1]), int(h.z) + int(q[2]))
				if got.is_empty() or got.table != t: bad.append("%s: a chair of table %d is not found" % [id, t])
			ways += 1
			worst = maxf(worst, o.waiter.there(t))
			var why := _serves(w, h, o, t, off)
			if why != "": bad.append("%s, table %d: %s" % [id, t, why])
		if not h.tables.any(func(t): return t.seats.any(func(q): return int(q[3]) == 1)): bad.append(id + ": no place for players")
	ok.call("who works there has their place", bad.is_empty(), "%d chairs at barbers, %d tables, furthest %.1f s %s" % [chairs, ways, worst, bad.slice(0, 8)])
	_markets(ok, only)

static func _menus(ok: Callable, cards: Dictionary) -> void:
	var bad := []
	var said := {}
	var best := 0.0
	for h in cards.values(): if h.what == "table":
		var m := Dine.menu(h.id)
		if m.size() < 3: bad.append(h.id + ": a short menu")
		for d in m:
			if d.size() != 5 or not Data.block_id.has(d[1]) or int(d[2]) < 5 or int(d[3]) < 5: bad.append("%s: %s" % [h.id, d[0]])
			if said.has(d[0]) or said.has(d[4]): bad.append("%s: %s is said twice" % [h.id, d[0]])
			said[d[0]] = true
			said[d[4]] = true
			best = maxf(best, float(d[3]) / float(d[2]))
	ok.call("every restaurant has its own menu", bad.is_empty(), "%d dishes, at most %.2f food for a credit %s" % [said.size() / 2, best, bad])

static func _block(w: GlobeWorld, h: Dictionary, at: Vector3) -> int:
	var x := posmod(floori(at.x + float(h.x)), Data.planets[Data.planet_index[h.world]].width)
	var z := floori(at.z + float(h.z))
	w.ensure(x >> 5, z >> 5)
	return w.get_block(x, floori(at.y + 0.01), z)
static func _hard(b: int) -> bool: return b > 0 and Data.blocks[b].get("solid", true) and Data.blocks[b].shape == "cube"
static func _stands(w: GlobeWorld, h: Dictionary, at: Vector3) -> bool: return not _hard(_block(w, h, at + Vector3(0, 0.6, 0))) and not _hard(_block(w, h, at + Vector3(0, 1.6, 0))) and _block(w, h, at - Vector3(0, 0.1, 0)) > 0

static func _chairs(w: GlobeWorld, h: Dictionary, at: Vector3) -> int:
	var n := 0
	for dx in range(-7, 8): for dz in range(-7, 8): for dy in [-1, 0, 1]: if Pieces.of(maxi(0, _block(w, h, at + Vector3(dx, dy, dz)))).get("of", "") == "barber_chair": n += 1
	return n

## An order: out of the kitchen, to the table, back to their place, without a jump and without a wall in the way.
static func _serves(w: GlobeWorld, h: Dictionary, o: AlienRound, t: int, off: Vector3) -> String:
	o.waiter.orders = []
	var now := 1000.0
	var from := o.waiter.ready_at(now)
	o.waiter.add(t, from, "pizza", "somebody")
	if from < now + Waiter.COOK - 0.01: return "too early"
	o.go(from - 0.05)
	var was := o.pos
	var clock := from
	var brought := false
	while clock < from + o.waiter.takes(t):
		o.go(clock)
		if o.pos.distance_to(was) > Waiter.SPEED * 0.1 + 0.35: return "jumps %.1f blocks after %.1f s" % [o.pos.distance_to(was), clock - from]
		if not _stands(w, h, o.pos - off): return "in a wall or the air at %s" % (o.pos - off)
		if clock > from + 0.3 and (o.waiter.tray != "") != (clock - from < o.waiter.there(t) + Waiter.PUT * 0.5): return "the tray is wrong"
		if o.waiter.puts:
			brought = true
			if Vector2(o.pos.x - off.x - h.tables[t].at[0] - 0.5, o.pos.z - off.z - h.tables[t].at[2] - 0.5).length() > 2.3: return "too far from the table"
		was = o.pos
		clock += 0.1
	if o.waiter.ready_at(from + 0.5) < from + o.waiter.takes(t): return "takes two orders at once"
	o.waiter.drop("somebody")
	return "" if brought and o.waiter.orders.is_empty() else "never gets there"

## Every town has a barber on its market or in a salon of its own.
static func _markets(ok: Callable, only: String) -> void:
	var bad := []
	var n := 0
	for id in Towns.all():
		if only != "" and not id.begins_with(only): continue
		var h := Towns.of(id)
		var w := Data.make_world(h.world)
		for a in AlienRound.everybody(id):
			if a.job != "barber" or a.card.has("house"): continue
			n += 1
			var at := -a.shift + a.round * 0.35
			while a.doing() != "sell" or a.walks or a.gone:
				at += 5.0
				a.go(at)
				if at > a.round * 2.0: break
			if _chairs(w, h, a.pos) == 0: bad.append(a.id + " has no chair")
		if not h.shops.has("barber") and Towns.beside(id).all(func(q): return q.what != "salon"): bad.append(id + " has no barber")
	var st := Data.make_world(Data.planets[Station.body()].id)
	for a in AlienRound.everybody():
		if a.card.get("shop", "") != "barber": continue
		a.go(0.0)
		for x in [2.3, -2.3]: # where the server seats players, see _chair() in server/part_aliens.gd
			var at := a.pos + Basis(Vector3.UP, a.yaw) * Vector3(x, 0.5, 0.15)
			st.ensure(floori(at.x) >> 5, floori(at.z) >> 5)
			if st.get_block(floori(at.x), floori(at.y), floori(at.z)) <= 0: bad.append("no chair on the station")
	ok.call("every town has a barber with a chair", bad.is_empty(), "%d on markets %s" % [n, bad])
