class_name JobsTest
## The rules and data of professions: `-- --selftest jobs`.

const TASKS := ["gauge", "cables", "code", "course", "sort", "route", "lights", "leak", "exam", "beat", "wrap", "probe", "level"] ## see client/stowaway_job.gd and job_task.gd

static func run(ok: Callable) -> void:
	Jobs.start()
	var bad := []
	for o in Jobs.book.offices:
		if not o.has("at") and Quests.place(o.get("place", o.get("building", ""))).is_empty(): bad.append(o.id)
		if Jobs.offers(o).is_empty(): bad.append(o.id + " offers nothing")
	ok.call("every office has a place and work", bad.is_empty(), str(bad))
	var worlds := {}
	for o in Jobs.book.offices: worlds[Jobs.world(o)] = true
	ok.call("there is an office on every world with people", worlds.size() == 7, str(worlds.keys()))
	ok.call("close and far", Jobs.scope("earth", "earth") == "local" and Jobs.scope("meridian", "earth") == "local" and Jobs.scope("earth", "luna") == "near" and Jobs.scope("oruna", "mirel") == "near" and Jobs.scope("luna", "ashka") == "far")
	for j in Jobs.all.values(): _job(ok, j)

static func _job(ok: Callable, j: Dictionary) -> void:
	var bad := []
	var up := -1.0
	for r in j.ranks:
		if float(r.at) <= up or r.scope.any(func(v): return not j.counts.has(v)): bad.append(r.name)
		up = float(r.at)
	for v in j.vehicles:
		var it := Data.item(v.item)
		if it.is_empty() or not Ships.is_ship(v.item) or not Ships.SPEC.has(v.item) or int(it.vehicle.cargo) != 0 or int(it.vehicle.seats) != int(v.seats) or not it.get("bound", false): bad.append(v.item)
	for e in j.events:
		if e.text.is_empty() or (not e.has("hazard") and (e.answers.size() < 2 or e.answers.size() > 3 or e.answers.any(func(a): return a.say.length() > 28 or not a.has("tell")))): bad.append(e.id)
		for a in e.get("answers", []):
			if a.has("item") and not Data.items.has(a.item[0]): bad.append(a.item[0])
			if a.has("rep") and not JSON.parse_string(FileAccess.get_file_as_string("res://data/reputation.json")).paths.any(func(q): return q.id == a.rep[0]): bad.append(a.rep[0])
	for r in j.regulars: if not j.people.has(r.kind) or r.rides.is_empty(): bad.append(r.id)
	ok.call(j.name + ": ranks, vehicles, moments and regulars fit together", bad.is_empty(), str(bad))

	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var pays := {"local": [], "near": [], "far": []}
	var kinds := {}
	var short := 0
	bad = []
	for w in Jobs.HOME: for i in 260:
		var pts := float(j.ranks[i % j.ranks.size()].at)
		var pl := Space.planet(w)
		var d := {"points": pts, "seats": Jobs.vehicles(j, pts)[-1].seats, "b": pl.index, "x": dice.randf() * pl.width, "z": pl.depth * dice.randf_range(0.2, 0.8), "first": "", "regs": {}, "rides": i % 6}
		var t := Jobs.request(j, d, dice)
		if t.from.is_empty() or t.to.is_empty() or (t.from.place == t.to.place) != t.get("stay", false): bad.append([w, i, "goes nowhere"])
		else:
			var stay: bool = t.get("stay", false)
			var sc := Jobs.scope(w if stay else Jobs.world_of(t.from), Jobs.world_of(t.to))
			if sc not in j.ranks[i % j.ranks.size()].scope: bad.append([w, sc, "not for this rank"])
			if t.from.b != pl.index and w != "meridian" and not stay: bad.append([w, "waits on another world"])
			if int(j.people[t.who.kind].get("seats", 1)) >= int(d.seats): bad.append("too many for the seats")
			if "{" in t.text or t.who.name == "": bad.append(t.text)
			var q: Dictionary = j.people[t.who.kind]
			if int(q.get("rank", 0)) > i % j.ranks.size(): bad.append([t.who.kind, "too early"])
			if stay and t.from.get("work", []).is_empty(): bad.append([t.who.kind, "nothing to do"])
			var things := {} # what goes aboard and what comes out of the ship again
			for st in ([t.from] if stay else [t.from, t.to] + t.get("more", [])):
				if st.get("work", []) and st.place == "station": bad.append([t.who.kind, "work inside the station"])
				if st.get("work", []).size() > 8: bad.append([t.who.kind, "too much to do"])
				if q.has("crates") and st.place != "station" and st.get("work", []).is_empty(): bad.append([t.who.kind, "nothing to carry"])
				for o in st.get("work", []): for v in o.steps:
					if v.has("do") and v.do not in TASKS: bad.append(v)
					if v.has("take"): things[v.take] = things.get(v.take, 0) + 1
					if v.has("put"): things[v.put] = things.get(v.put, 0) - 1
					if v.has("need") and v.need not in j.get("parts", []): things[v.need] = things.get(v.need, 0) - 1
					for w_ in ["take", "put", "need"]: if v.has(w_) and not Jobs.book.things.has(v[w_]): bad.append([v, "has no name"])
			if t.from.place != "station" and t.to.place != "station" and things.values().any(func(x): return x != 0): bad.append([t.who.kind, "what goes in must come out", things])
			if q.has("stops"):
				var all: Array = [t.from, t.to] + t.more
				if t.all != t.more.size() + 1 or t.more.is_empty(): short += 1
				for a in all.size(): for b in a: if all[a].place == all[b].place: bad.append([t.who.kind, "twice at the same place"])
				if t.more.any(func(st): return st.b != t.to.b or not st.has("who")): bad.append([t.who.kind, "stops"])
			if t.load == "cargo" and not stay and not t.to.has("who"): bad.append([t.who.kind, "nobody takes it"])
			var b := Jobs.bill(j, t)
			pays[sc].append([b.pay, b.pay + b.bonus + b.tip, t.limit])
			kinds[t.who.kind] = kinds.get(t.who.kind, 0) + 1
	ok.call("every request can be driven by who gets it", bad.is_empty(), str(bad.slice(0, 5)))
	ok.call("nearly every round has several stops", short < 40, str(short))
	for w in ["go", "ride", "board", "off", "work", "pay", "tip", "title", "ask", "crew", "from", "to", "car", "one", "many", "fine", "so_so", "bad", "lost", "dropped", "waits", "hands"]: if Jobs.word(j, w) == "": bad.append(w)
	ok.call("it has words for everything", bad.is_empty(), str(bad.slice(0, 5)))
	ok.call("all kinds of people ask", kinds.size() == j.people.size(), str(kinds))
	for sc in pays:
		pays[sc].sort_custom(func(a, b): return a[1] < b[1])
		var l: Array = pays[sc]
		var most: float = ({"local": 260.0, "near": 290.0, "far": 340.0} if j.pay.has("work") else {"local": 190.0, "near": 210.0, "far": 330.0})[sc] # hard work earns more
		ok.call("%s pays little enough and enough" % sc, l.size() > 20 and l[0][0] >= 20 and l[-1][1] <= most, "%d rides, %d / %d / %d credits, %d to %d s" % [l.size(), l[0][1], l[l.size() / 2][1], l[-1][1], l.map(func(q): return q[2]).min(), l.map(func(q): return q[2]).max()])
	ok.call("a day pays in full up to a limit, then half", Jobs.today(0, 100) == 100 and Jobs.today(float(Jobs.book.day) - 50, 100) == 75 and Jobs.today(5000, 100) == 50)
	var n := 0
	for w in Jobs.HOME: n += Jobs.served(w).size()
	ok.call("there are many places to go", n > 250, str(n))
	var same := Jobs.stop(Quests.place("earth_riviera_town"))
	ok.call("a place always has the same stop", same == Jobs.stop(Quests.place("earth_riviera_town")), str(same))
