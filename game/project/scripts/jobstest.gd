extends "res://scripts/coretest.gd"
## Shifts, the borrowed taxi, passengers and pay, with a real server and players who are only made up: `-- --jobstest`.
## tools/test_jobs.sh runs it.

class Ear extends "res://scripts/server/server.gd": ## a server that writes down what it sends
	var sent := []
	func send(p: Dictionary, kind: String, data: Variant = null) -> void: sent.append([p.id, kind, data])

var w # the part

func _ready() -> void:
	s = Ear.new()
	add_child(s)
	s.set_process(false)
	w = s.part("jobs")
	w.dice.seed = 11
	Jobs.book.on = true
	shifts()
	trips()
	moments()
	cards()
	away()
	together()
	cabs()
	more_jobs()
	cost()
	print("RESULT %s (%d failed)" % ["PASSED" if fails == 0 else "FAILED", fails])
	get_tree().quit(1 if fails else 0)

func heard(who: String, kind: String) -> Array: return s.sent.filter(func(t): return t[0] == who and t[1] == kind).map(func(t): return t[2])
func put(p: Dictionary, b: int, at: Array) -> void:
	p.b = b
	p.pos = at.duplicate()
	if p.veh != "":
		s.ships[p.veh].b = b
		s.ships[p.veh].pos = at.duplicate()
		for q in s.ships[p.veh].crew: s.players[q].merge({"b": b, "pos": at.duplicate()}, true)
func pass_(sec: float) -> void:
	for i in int(sec * 2):
		s.time += 0.5
		w.slow(0.5)
func veto(p: Dictionary, kind: String, a: Array) -> bool: return s.parts.any(func(q): return q.stops(p, kind, a))
func ask(p: Dictionary, kind: String, a: Array) -> void: s.on_act(p.peer, kind, a)
func own(p: Dictionary, b: int, at: Array) -> Dictionary: ## a ship of their own
	var id: String = s.new_id()
	s.ships[id] = {"id": id, "item": "ship_heron", "owner": p.id, "owner_name": p.name, "b": b, "pos": at.duplicate(), "q": [0.0, 0.0, 0.0, 1.0], "cargo": [["iron_ingot", 3, 0]], "pilot": 0, "crew": []}
	p.ship = id
	return s.ships[id]
## The office of a town, looked for as if somebody walked up to it.
func desk(id: String) -> Dictionary:
	var o := Jobs.office(id)
	if not w.desks.has(id):
		var st := Jobs.stop(Quests.place(o.place))
		s.yard.load_near(st.b, st.x, st.z, 60.0)
		w.settle_office(o, st)
	return w.desks[id]
func sign_on(p: Dictionary, id: String) -> Dictionary:
	var d := desk(id)
	put(p, d.b, d.pos)
	ask(p, "jobs_start", [id, "taxi", "taxi_cab"])
	return s.ships.get(w.shift(p).get("ship", ""), {})
func get_in(p: Dictionary) -> void:
	var ship: Dictionary = s.ships[w.shift(p).ship]
	p.b = ship.b
	p.pos = ship.pos.duplicate()
	ask(p, "board", [ship.id])
func get_out(p: Dictionary) -> void: ask(p, "exit", [])
## Flies the taxi to a stop and lands there.
func fly(p: Dictionary, st: Dictionary) -> void:
	if p.veh == "":
		if st.place == "station" and p.b == Station.body(): return # it stands on its pad already
		aboard_again(p)
	var pad := int(s.ships[p.veh].get("pad", -1)) if p.veh != "" else -1
	if pad >= 0: s.pad_freed(p.veh)
	if st.place == "station":
		put(p, st.b, [256.0, 300.0, 480.0])
		s.station.dock(p, -1)
		var ship: Dictionary = s.ships[p.veh]
		put(p, st.b, Station.pad(int(ship.pad)).pos)
		s.station.docked(p)
		return
	put(p, int(st.b), [st.x, 300.0, st.z])
	s.yard.load_near(int(st.b), st.x, st.z, 70.0)
	pass_(1.0)
	if not st.has("at"):
		print("FAIL  no stand ", st, trip(p), p.veh, p.b, p.pos, w.loads)
		return
	put(p, int(st.b), st.at)
func trip(p: Dictionary) -> Dictionary: return w.shift(p).get("trip", {})
## Waits for the next request and takes it.
func take(p: Dictionary) -> void:
	for i in 60:
		if w.asks.has(p.id): break
		pass_(0.5)
	ask(p, "news_answer", ["jobs:offer", 0])
## From here to the passenger, and until they sit.
func pick_up(p: Dictionary) -> void:
	fly(p, trip(p).from)
	pass_(6.0)
	if p.veh == "": aboard_again(p)
func aboard_again(p: Dictionary) -> void:
	var ship: Dictionary = s.ships[w.shift(p).ship]
	if Data.planets[ship.b].kind == "station": s.station.launch(p)
	else: get_in(p)

func shifts() -> void:
	var ann := player("Ann", 2)
	var ben := player("Ben", 3)
	var d := desk("riviera")
	var pl: Dictionary = Data.planets[d.b]
	_all_offices()
	_office_left_out(ann)
	ok("the office stands beside a place for the taxi", w._far(d.b, d.pos, d.stand) > Ships.radius("taxi_liner") + 3.0 and w._far(d.b, d.pos, d.stand) < 45.0 and absf(d.pos[1] - d.stand[1]) < 8.0, [d, w._far(d.b, d.pos, d.stand)])
	ok("at the edge of its town", absf(Quests.off(d.b, d.pos, Quests.place("earth_riviera_town"))) < 90.0, Quests.off(d.b, d.pos, Quests.place("earth_riviera_town")))
	var mine_ := own(ann, d.b, [d.pos[0] + 60.0, d.pos[1], d.pos[2]])
	var was := var_to_str(mine_)
	put(ann, d.b, [d.pos[0] + 300.0, d.pos[1], d.pos[2]])
	ask(ann, "jobs_start", ["riviera", "taxi", "taxi_cab"])
	ok("nobody signs on from far away", not w.on(ann))
	put(ann, d.b, d.pos)
	ask(ann, "jobs_start", ["riviera", "taxi", "taxi_liner"])
	ok("a beginner doesn't get the large one", not w.on(ann))
	ann.tut = 3
	ask(ann, "jobs_start", ["riviera", "taxi", "taxi_cab"])
	ok("nor does anybody during the tutorial", not w.on(ann))
	ann.tut = -1
	var ship := sign_on(ann, "riviera")
	ok("a shift starts with a taxi", w.on(ann) and not ship.is_empty() and ship.lent == "jobs" and ann.ship == ship.id, ship)
	ok("which stands on free ground", Ships.clear(s.world(d.b), ship.pos[0], ship.pos[1], ship.pos[2], 0.0, "taxi_cab", 0.3, 4.0), ship.pos)
	ask(ann, "jobs_start", ["riviera", "taxi", "taxi_cab"])
	ok("one shift at a time", w.out.size() == 1)
	ok("others can't take it", veto(ben, "board", [ship.id]) and not s.yard.may_fly(ben, ship))
	ben.role = "admin"
	put(ben, ship.b, ship.pos)
	ask(ben, "board", [ship.id])
	ok("not even an admin by mistake", ben.veh == "")
	ben.role = "player"
	ok("no packing, no hold, no mechanic", veto(ann, "pack", [ship.id]) and veto(ann, "hold", [ship.id]) and veto(ann, "trade_serve", ["paint", ["#ffffff", ship.id]]))
	ok("one's own ship waits", veto(ann, "board", [mine_.id]) and not veto(ann, "pack", ["nothing"]))
	ok("nobody is taken elsewhere on a shift", w.tied(ann) != "" and w.tied(ben) == "")
	get_in(ann)
	ok("the driver gets in", ann.veh == ship.id and ship.pilot == ann.peer)
	ok("a taxi doesn't shoot", veto(ann, "space_fire", [1, ann.pos, Vector3.FORWARD, Vector3.ZERO]))
	ask(ann, "jobs_end", ["riviera"])
	ok("nobody signs off in the seat", w.on(ann))
	get_out(ann)
	ann.credits = 500
	put(ann, d.b, d.pos)
	ask(ann, "jobs_end", ["riviera"])
	ok("signing off gives the taxi back", not w.on(ann) and not s.ships.has(ship.id) and w.out.is_empty() and w.tied(ann) == "")
	ok("and the own ship is as it was", ann.ship == mine_.id and var_to_str(mine_) == was and ann.credits == 500, [ann.ship, ann.credits])
	ship = sign_on(ann, "riviera")
	put(ann, d.b, [d.pos[0] + 900.0, d.pos[1], d.pos[2]])
	ask(ann, "jobs_end", [""])
	ok("far from an office Meridian fetches it for a fee", not w.on(ann) and ann.credits == 500 - int(Jobs.book.fetch), ann.credits)
	ann.credits = 3
	sign_on(ann, "riviera")
	put(ann, d.b, [d.pos[0] + 900.0, d.pos[1], d.pos[2]])
	ask(ann, "jobs_end", [""])
	ok("which never makes debts", not w.on(ann) and ann.credits == 0, ann.credits)
	sign_on(ann, "riviera")
	w.rest[ann.id] = 1e9
	pass_(float(Jobs.book.idle) + 2.0)
	ok("a taxi nobody drives is fetched", not w.on(ann) and w.out.is_empty())
	# at the station
	pass_(3.0)
	var hq: Dictionary = w.desks.headquarters
	ok("the head office is at the station", hq.b == Station.body() and s.station.can_stand([hq.pos[0] + 4.0, hq.pos[1], hq.pos[2]]), hq)
	put(ann, hq.b, [hq.pos[0] + 3.0, hq.pos[1], hq.pos[2]])
	ask(ann, "jobs_start", ["headquarters", "taxi", "taxi_cab"])
	ship = s.ships.get(w.shift(ann).get("ship", ""), {})
	ok("there the taxi stands in the hall", ship.get("stored", false) and ship.b == Station.body(), ship)
	s.station.adopt(mine_, Station.spawn())
	ok("the way out leads to the taxi, not to the own ship", not veto(ann, "station", ["launch"]) and s.station.own_ship(ann).id == ship.id)
	s.station.launch(ann)
	ok("and out it flies", ann.veh == ship.id and ship.pilot == ann.peer)
	s.station.dock(ann, -1)
	put(ann, ann.b, Station.pad(int(ship.pad)).pos)
	s.station.docked(ann)
	put(ann, hq.b, [hq.pos[0] + 3.0, hq.pos[1], hq.pos[2]])
	ask(ann, "jobs_end", ["headquarters"])
	ok("and back", not w.on(ann) and not s.ships.has(ship.id) and s.ships.has(mine_.id))

func trips() -> void:
	var cal := player("Cal", 4)
	own(cal, 0, [1000.0, 100.0, 50000.0])
	sign_on(cal, "riviera")
	s.sent.clear()
	take(cal)
	var t := trip(cal)
	ok("the first passenger waits in the town of the office", t and t.from.place == "earth_riviera_town" and t.state == "go", t)
	ok("the request says who, where and how much", heard("Cal", "alert")[0].rows.size() >= 4 and heard("Cal", "alert")[0].answers == ["Accept Job", "Decline"], heard("Cal", "alert")[0])
	get_in(cal)
	put(cal, cal.b, [cal.pos[0], 300.0, cal.pos[2]])
	fly(cal, t.from)
	ok("the stop is level ground for the taxi", t.from.has("at") and w._flat(0, t.from.at, t.from) < 130.0, t.from)
	var man: Array = t.from.man
	ok("the passenger stands beside it, not in it", w._far(0, man, t.from.at) > Ships.spec("taxi_cab").half and w._far(0, man, t.from.at) < 14.0, [man, t.from.at])
	pass_(1.0)
	ok("they get in", t.state == "board", t.state)
	put(cal, 0, [t.from.at[0], t.from.at[1] + 40.0, t.from.at[2]])
	pass_(1.0)
	ok("unless the taxi leaves", t.state == "go", t.state)
	put(cal, 0, t.from.at)
	pass_(6.0)
	ok("then the ride begins", t.state == "ride" and not t.has("next"), t)
	ask(cal, "jobs_end", [""])
	ok("nobody signs off with a passenger", w.on(cal))
	cal.credits = 0
	var left: float = t.left
	pass_(10.0)
	ok("the clock runs", t.left < left - 9.0)
	fly(cal, t.to)
	pass_(5.0)
	var bill: Dictionary = heard("Cal", "jobs_paid")[-1].bill
	ok("at the end they pay, with bonus and tip", trip(cal).is_empty() and cal.credits == bill.got and bill.got == int(bill.pay + bill.bonus + bill.tip) and bill.bonus > 0 and bill.tip > 0, [cal.credits, bill])
	ok("and it counts", w.mine(cal).rides.taxi == 1 and w.shift(cal).rides == 1 and w.mine(cal).points.taxi >= 1.0)
	# late, and shaken
	take(cal)
	pick_up(cal)
	t = trip(cal)
	t.erase("next")
	t.had = true
	t.left = 0.2
	for i in 20:
		s.time += 1.0
		ask(cal, "jobs_bump", [3])
	fly(cal, t.to)
	pass_(5.0)
	bill = heard("Cal", "jobs_paid")[-1].bill
	ok("late and shaken still pays the fare, nothing more", bill.got == int(bill.pay) and bill.bonus == 0 and bill.tip == 0, bill)
	# many rides
	var worst := []
	var worlds := {}
	w.mine(cal).points.taxi = 200.0
	for i in 26:
		take(cal)
		if trip(cal).is_empty():
			worst.append("no request")
			break
		t = trip(cal)
		worlds[Jobs.world_of(t.from)] = true
		worlds[Jobs.world_of(t.to)] = true
		pick_up(cal)
		if t.state != "ride": worst.append(["pick up", t.from.name, t.state, t.from])
		t.erase("next")
		t.had = true
		fly(cal, t.to)
		pass_(5.0)
		if not trip(cal).is_empty(): worst.append(["set down", t.to.name, t.state, t.to])
		if cal.veh == "": aboard_again(cal)
		if worst.size() > 2: break
	ok("26 rides in a row, on many worlds", worst.is_empty() and worlds.size() >= 4, [worst, worlds.keys()])
	ok("a promotion is told", w.mine(cal).rides.taxi >= 27)
	var before: int = cal.credits
	w.mine(cal).today = 1e6
	take(cal)
	pick_up(cal)
	t = trip(cal)
	t.had = true
	t.erase("next")
	fly(cal, t.to)
	pass_(5.0)
	bill = heard("Cal", "jobs_paid")[-1].bill
	ok("after a long day it pays half", bill.got == int(round((bill.pay + bill.bonus + bill.tip + bill.extra) * 0.5)) and cal.credits == before + bill.got, bill)
	# back at another office
	if cal.veh == "": aboard_again(cal)
	var d := desk("maple_court")
	put(cal, d.b, d.stand)
	get_out(cal)
	put(cal, d.b, d.pos)
	before = cal.credits
	var home := desk("riviera")
	ask(cal, "jobs_end", ["maple_court", true])
	ok("another office takes the taxi, pays something extra and brings the driver back to the first", not w.on(cal) and cal.credits == before + int(Jobs.book.back_most) and w._far(0, cal.pos, home.pos) < 12.0, [cal.credits - before, cal.pos, home.pos])

func moments() -> void:
	var dee := player("Dee", 5)
	var j := Jobs.of("taxi")
	w.mine(dee).points.taxi = 200.0
	sign_on(dee, "riviera")
	var bad := []
	take(dee)
	pick_up(dee)
	for e in j.events:
		for n in maxi(1, e.get("answers", []).size()):
			var t := trip(dee)
			t.had = false
			t.erase("next")
			t.comfort = 80.0
			t.left = 100.0
			t.bonus = 0.2
			t.pay = 100.0
			t.to = Jobs.stop(Quests.place("earth_maple_court"))
			w.happen(dee, e)
			if e.has("hazard"):
				if not t.has("rough"): bad.append(e.id + " does not begin")
				pass_(float(e.seconds) + 1.0)
				if t.has("rough") or t.pay <= 100.0: bad.append(e.id + " does not end")
				continue
			var a: Dictionary = e.answers[n]
			if not w.moments.has(dee.id): bad.append(e.id + " asks nothing")
			ask(dee, "news_answer", ["jobs:event", n])
			if a.has("pay") and not a.has("hurry") and absf(t.pay - 100.0 * (1.0 + float(a.pay))) > 1.0: bad.append("%s %d pays %d" % [e.id, n, t.pay])
			if a.get("turn", false) and (t.to.place == "earth_maple_court" or t.left < 60.0): bad.append(e.id + " does not turn")
			if a.has("hurry") and (t.left > 60.0 or t.bonus < 0.4): bad.append("%s %s %s" % [e.id, t.left, t.bonus])
			if a.has("comfort") and t.comfort == 80.0: bad.append(e.id + " is not felt")
			if heard("Dee", "alert")[-1].id not in ["jobs:word"] : bad.append(e.id + " says nothing back")
			for id in s.part("calls").open.keys(): s.part("calls")._close(id, "")
	ok("every moment on the way begins, has answers and an end", bad.is_empty(), bad)
	var t := trip(dee)
	s.part("jobs").felled(dee, {}, "")
	ok("an accident ends the ride but not the shift", trip(dee).is_empty() and w.on(dee))
	if dee.veh: get_out(dee)
	ask(dee, "jobs_end", [""])

func cards() -> void: ## what the driver sees, and the command of admins
	var kai := player("Kai", 31)
	ok("the command does nothing without a shift", w.admin(kai, ["points", "50"]) == "Sign on for a shift first.")
	sign_on(kai, "riviera")
	w.admin(kai, ["points", "50"])
	s.sent.clear()
	w.admin(kai, ["ask", "oruna_amber_harbor"])
	var c: Dictionary = heard(kai.id, "alert").back()
	var rows := {}
	for r in c.rows: rows[r[1]] = r[2]
	ok("the request shows a face, where to, how much and how long", c.who.has("species") and rows.Destination == "Amber Harbor (Interstellar)" and rows.Payment.ends_with(" credits") and rows["Time limit"] == "9 minutes (Bonus +20%)" and c.answers == ["Accept Job", "Decline"], c)
	ok("a place nobody knows is not a place", w.admin(kai, ["ask", "atlantis"]) == "There is no such place.")
	ok("no event without a passenger", w.admin(kai, ["event", "rocks"]).begins_with("Nothing"))
	take(kai)
	get_in(kai)
	pick_up(kai)
	s.sent.clear()
	w.admin(kai, ["event", "window"])
	c = heard(kai.id, "alert").back()
	ok("a question on the way shows who asks", c.who.name == trip(kai).who.name and c.text == "Can I open a window?" and c.answers.size() == 2, c)
	fly(kai, trip(kai).to)
	s.sent.clear()
	pass_(6.0)
	var b: Array = heard(kai.id, "jobs_paid")
	ok("the bill has a word of the passenger", b.size() == 1 and b[0].bill.words != "" and b[0].bill.got > 0, b)
	get_out(kai)
	w._close(kai, 0, "")

func away() -> void:
	var eve := player("Eve", 6)
	eve.credits = 100
	var mine_ := own(eve, 0, [2000.0, 100.0, 50000.0])
	var ship := sign_on(eve, "riviera")
	take(eve)
	pick_up(eve)
	var t := trip(eve)
	var at := [t.from.at[0], 250.0, t.from.at[2]]
	put(eve, 0, at)
	leave(eve)
	ok("who is cut off in the air leaves the taxi there", ship.b == Aloft.AWAY and s.ships.has(ship.id))
	eve = back("Eve", 7)
	ok("and comes back into it, with the passenger", eve.veh == ship.id and ship.pilot == 7 and trip(eve).state == "ride" and trip(eve).who.name == t.who.name and Space.dist(ship.pos, at) < 40.0, [eve.veh, trip(eve), ship])
	put(eve, 0, trip(eve).from.at)
	get_out(eve)
	leave(eve)
	pass_(3.0)
	ok("one that stands empty is put away", ship.b == Aloft.AWAY)
	eve = back("Eve", 8)
	ok("and is there again", ship.b == 0 and w.on(eve) and eve.ship == ship.id and s.ships.has(mine_.id), ship)
	leave(eve)
	pass_(3.0)
	gone.Eve.more.jobs.shift.seen -= int(Jobs.book.away) + 60
	s.sent.clear()
	eve = back("Eve", 9)
	ok("after half an hour the shift is over", not w.on(eve) and not s.ships.has(ship.id) and eve.ship == mine_.id and eve.veh == "" and heard("Eve", "jobs_done").size() == 1, [eve.ship, heard("Eve", "jobs_done")])
	ship = sign_on(eve, "riviera")
	get_in(eve)
	put(eve, -1, [40000.0, 9000.0, 40000.0])
	leave(eve)
	gone.Eve.more.jobs.shift.seen -= int(Jobs.book.away) + 60
	eve = back("Eve", 10)
	ok("also for who was in space: they stand in the station", not w.on(eve) and eve.b == Station.body() and s.station.can_stand(eve.pos), [eve.b, eve.pos])
	# what a sudden stop of the server leaves
	ship = sign_on(eve, "riviera")
	ok("everything can be saved and read again", str_to_var(s.player_text(eve)).more.jobs.shift.ship == ship.id)
	ship.seen -= int(Jobs.book.away) + 60
	leave(eve)
	ship.seen = int(Time.get_unix_time_from_system()) - int(Jobs.book.away) - 60
	w.out.clear()
	w.start()
	ok("a forgotten taxi doesn't stay in the world", not s.ships.has(ship.id))
	eve = back("Eve", 11)
	ok("and its driver is off duty, with their own ship", not w.on(eve) and eve.ship == mine_.id)

var gone := {} ## who left, as they were saved
func leave(p: Dictionary) -> void:
	s._on_leave(p.peer)
	gone[p.id] = p
## They join again: what hello() does after it has read their save.
func back(id: String, peer: int) -> Dictionary:
	var p: Dictionary = s.fresh_player()
	p.merge({"id": id, "name": id, "peer": peer}, true)
	var d = str_to_var(s.player_text(gone[id]))
	for k in d: p[k] = d[k]
	s.late.erase(id)
	gone.erase(id)
	s.players[peer] = p
	s.by_id[id] = p
	for q in s.parts: q.loaded(p)
	s.settle(p)
	p.ready = true
	for q in s.parts: q.joined(p)
	return p

func together() -> void:
	var fay := player("Fay", 12)
	var gus := player("Gus", 13)
	var hal := player("Hal", 14)
	var ship := sign_on(fay, "riviera")
	w.shift(fay).first = false
	get_in(fay)
	var d := desk("riviera")
	put(gus, 0, [d.pos[0] + 40.0, d.pos[1], d.pos[2]])
	gus.credits = 10
	ask(gus, "jobs_hail", ["earth_maple_court"])
	ok("nobody calls a taxi they can't pay", not w.fares.has("Gus") and gus.credits == 10)
	gus.credits = 300
	ask(gus, "jobs_hail", ["earth_maple_court"])
	var cost: int = 300 - gus.credits
	ok("a player calls a taxi, the money is set aside", w.fares.has("Gus") and cost > 20 and cost < 100 and s.purse("pot:ride:Gus") == cost, cost)
	pass_(1.0)
	ask(fay, "news_answer", ["jobs:offer", 0])
	ok("a driver takes it", trip(fay).who.get("player") == "Gus" and w.fares.Gus.driver == "Fay", trip(fay))
	pass_(1.0)
	var spot: Array = trip(fay).from.get("at", gus.pos)
	ok("it lands beside them, never on them", w._flat(0, spot, {"x": gus.pos[0], "z": gus.pos[2]}) >= Ships.radius(ship.item) and w._flat(0, spot, {"x": gus.pos[0], "z": gus.pos[2]}) < 60.0, [spot, gus.pos])
	put(fay, 0, spot)
	pass_(1.0)
	ok("the passenger hears that it is here", heard("Gus", "track").back()[1].text == "Fay is here. Get in.", heard("Gus", "track").back())
	put(fay, 0, [gus.pos[0], gus.pos[1], gus.pos[2]])
	ask(hal, "board", [ship.id])
	put(hal, 0, gus.pos)
	ask(hal, "board", [ship.id])
	ok("only who called may get in", hal.veh == "")
	ask(gus, "board", [ship.id])
	pass_(1.0)
	ok("the passenger sits in the back", gus.veh == ship.id and ship.pilot == fay.peer and trip(fay).state == "ride", [gus.veh, ship])
	fay.credits = 0
	fly(fay, trip(fay).to)
	pass_(2.0)
	ok("the driver gets what was set aside", trip(fay).is_empty() and fay.credits == cost and s.purse("pot:ride:Gus") == 0 and w.fares.is_empty(), [fay.credits, cost])
	ask(gus, "exit", [])
	gus.credits = 300
	ask(gus, "jobs_hail", ["earth_riviera_town"])
	ask(gus, "jobs_unhail", [])
	ok("called off, the money comes back", heard("Gus", "track").any(func(d): return d[1].get("title") == "Taxi called") and not w.fares.has("Gus") and gus.credits == 300 and w.fares.is_empty())
	ask(gus, "jobs_hail", ["earth_riviera_town"])
	w.fares.Gus.no["Fay"] = true
	pass_(w.s.part("ride").PATIENCE + 3.0)
	ok("Meridian sends a driver when no player comes", w.fares.Gus.driver == w.NPC and s.part("ride").cabs.has("Gus") and s.purse("pot:ride:Gus") > 0)
	ask(gus, "jobs_unhail", [])
	drive(1.0)
	ok("called off, that one leaves again and the money comes back", gus.credits == 300 and w.fares.is_empty() and s.part("ride").cabs.is_empty())
	ask(gus, "jobs_hail", ["earth_riviera_town"])
	leave(gus)
	ok("and when they leave", gone.Gus.credits == 300 or s.purse("pot:owed:Gus") + gone.Gus.credits == 300, [gone.Gus.credits, s.purse("pot:owed:Gus")])
	gus = back("Gus", 15)
	ok("they have it then", gus.credits == 300 and s.purse("pot:ride:Gus") == 0, gus.credits)
	ask(gus, "jobs_hail", ["earth_riviera_town"])
	for i in 80:
		if w.asks.get("Fay", {}).get("trip", {}).get("who", {}).has("player"): break
		if w.asks.has("Fay"): ask(fay, "news_answer", ["jobs:offer", 1])
		pass_(0.5)
	ask(fay, "news_answer", ["jobs:offer", 0])
	put(fay, 0, gus.pos)
	ask(gus, "board", [ship.id])
	pass_(1.0)
	put(fay, 0, [gus.pos[0], 260.0, gus.pos[2]])
	ok("whoever is sent off is told what becomes of it", w.midway(gus).slow and w.midway(fay).text.contains("money back") and w.midway(hal).is_empty())
	leave(gus)
	pass_(20.0)
	gus = back("Gus", 17)
	ok("a passenger who loses the connection sits in the back again", gus.veh == ship.id and ship.pilot == fay.peer and trip(fay).state == "ride", [gus.veh, ship.crew])
	leave(gus)
	fay.credits = 0
	pass_(w.LOST + 2.0)
	var cost2: int = fay.credits
	gus = back("Gus", 18)
	ok("and after a while the ride is over, half and half", trip(fay).is_empty() and cost2 > 5 and gus.credits == 300 - cost2 and gus.veh == "" and w.fares.is_empty(), [cost2, gus.credits, gus.veh])
	gus.credits = 300
	d = desk("riviera")
	put(gus, 0, [d.pos[0] + 900.0, d.pos[1], d.pos[2]])
	ask(gus, "jobs_hail", ["earth_maple_court"])
	for i in 80:
		if w.asks.get("Fay", {}).get("trip", {}).get("who", {}).has("player"): break
		if w.asks.has("Fay"): ask(fay, "news_answer", ["jobs:offer", 1])
		pass_(0.5)
	ask(fay, "news_answer", ["jobs:offer", 0])
	put(fay, 0, gus.pos)
	ask(gus, "board", [ship.id])
	pass_(1.0)
	put(fay, 0, [gus.pos[0], 260.0, gus.pos[2]])
	leave(fay)
	ok("a driver who is cut off leaves nobody falling: the passenger flies and has their money back", gus.veh == ship.id and ship.pilot == gus.peer and ship.b == 0 and gus.credits == 300, [gus.veh, ship.pilot, gus.credits])
	ask(gus, "exit", [])

## The drivers Meridian sends: down to the caller wherever they are, and off to wherever they like.
func drive(sec: float) -> void:
	for i in int(sec * 2):
		s.time += 0.5
		for k in s.yard.waiting.values(): k.since = 0 # the land comes off another thread
		s.yard.tick()
		w.slow(0.5)
		s.part("ride").slow(0.5)
func cab(p: Dictionary) -> Dictionary: return s.part("ride").cabs.get(p.id, {})
func come(p: Dictionary, what: String) -> Dictionary: ## calls one and waits until it stands there
	ask(p, "jobs_hail", [what])
	for i in 120: if cab(p).get("state", "") == "come": drive(0.5)
	return s.ships.get(cab(p).get("ship", ""), {})
func cabs() -> void:
	var ivy := player("Ivy", 21)
	var jon := player("Jon", 22)
	var kim := player("Kim", 23)
	var d := desk("riviera")
	var ground := [d.pos[0] + 60.0, d.pos[1], d.pos[2] + 30.0]
	put(ivy, 0, ground)
	ivy.credits = 500
	var before: int = s.ships.size()
	var ship := come(ivy, "earth_maple_court")
	ok("a taxi comes though no player is on duty", cab(ivy).get("state", "") == "here" and ship.get("cab", false), cab(ivy))
	ok("it lands beside them", w._flat(0, ship.pos, {"x": ivy.pos[0], "z": ivy.pos[2]}) < 60.0 and w._flat(0, ship.pos, {"x": ivy.pos[0], "z": ivy.pos[2]}) > Ships.radius(ship.item), [ship.pos, ivy.pos])
	ok("they are told who drives", heard("Ivy", "ride").back().who.name != "" and heard("Ivy", "alert").any(func(a): return a.id == "ride:in"), heard("Ivy", "ride").back())
	put(kim, 0, ship.pos)
	ask(kim, "board", [ship.id])
	ok("nobody else takes it", kim.veh == "")
	ask(ivy, "news_answer", ["ride:in", 0])
	drive(1.0)
	ok("one key and they sit in it", ivy.veh == ship.id and cab(ivy).state == "ride", [ivy.veh, cab(ivy)])
	ask(ivy, "hold", [ship.id])
	ok("nothing can be packed or put away in it", veto(ivy, "pack", [ship.id]) and veto(ivy, "hold", [ship.id]))
	var pot: int = s.purse("pot:ride:Ivy")
	ask(ivy, "jobs_hail", ["earth_riviera_town"])
	ok("the place they come from is no place to go", w.fares.Ivy.to.place == "earth_maple_court" or w.fares.Ivy.to.place == "earth_riviera_town")
	ask(ivy, "jobs_hail", ["earth_maple_court"])
	s.yard.load_near(0, w.fares.Ivy.to.x, w.fares.Ivy.to.z, 70.0)
	put(ivy, 0, [w.fares.Ivy.to.x, 200.0, w.fares.Ivy.to.z])
	drive(1.0)
	ok("a landing place is found there", w.fares.Ivy.to.has("at"), w.fares.Ivy.to)
	put(ivy, 0, w.fares.Ivy.to.at)
	drive(1.0)
	ok("there: the fare is paid once", w.fares.is_empty() and s.purse("pot:ride:Ivy") == 0 and ivy.credits == 500 - pot and pot > 0, [ivy.credits, pot])
	ask(ivy, "exit", [])
	drive(40.0)
	ok("the taxi flies off and is gone", cab(ivy).is_empty() and not s.ships.has(ship.id) and s.ships.size() == before, [s.ships.size(), before])
	# friends
	put(jon, 0, [ground[0] + 700.0, ground[1], ground[2]])
	ask(ivy, "jobs_hail", ["friend:Jon"])
	ok("no rides to strangers", w.fares.is_empty() and heard("Ivy", "jobs_no").back().contains("friends"), heard("Ivy", "jobs_no"))
	ask(ivy, "friend", ["Jon", true])
	ask(jon, "friend", ["Ivy", true])
	ivy.credits = 500
	ship = come(ivy, "friend:Jon")
	ok("a ride to a friend", w.fares.Ivy.to.friend == "Jon" and cab(ivy).state == "here", w.fares)
	ask(ivy, "news_answer", ["ride:in", 0])
	put(jon, 0, [ground[0] + 1100.0, ground[1], ground[2]])
	drive(6.0)
	ok("the ride follows a friend who walks on", absf(w.fares.Ivy.to.x - jon.pos[0]) < 1.0, w.fares.Ivy.to)
	s.yard.load_near(0, jon.pos[0], jon.pos[2], 70.0)
	put(ivy, 0, [jon.pos[0], 200.0, jon.pos[2]])
	drive(1.0)
	put(ivy, 0, w.fares.Ivy.to.at)
	drive(1.0)
	ok("they are let out beside the friend", w.fares.is_empty() and w._flat(0, ivy.pos, {"x": jon.pos[0], "z": jon.pos[2]}) < 90.0)
	ask(ivy, "exit", [])
	drive(40.0)
	# water, home, the station, somewhere on the map, work
	var sea := _sea()
	put(ivy, 0, sea)
	ivy.credits = 500
	ship = come(ivy, "station")
	ok("a swimmer is picked up too", cab(ivy).get("state", "") == "here", [cab(ivy), sea])
	ask(ivy, "news_answer", ["ride:in", 0])
	ok("and gets in", ivy.veh != "" and ivy.veh == ship.get("id", "-"))
	drive(1.0)
	leave(ivy)
	drive(20.0)
	ok("their seat is kept when they lose the connection", cab(ivy).has("lost") and w.fares.has("Ivy"))
	ivy = back("Ivy", 24)
	drive(1.0)
	ok("they sit in it again", ivy.veh == ship.id and cab(ivy).state == "ride" and not cab(ivy).has("lost"), [ivy.veh, cab(ivy)])
	ask(ivy, "ride_out", [])
	ask(ivy, "exit", [])
	drive(1.0)
	ok("out on the way costs half", w.fares.is_empty() and ivy.credits < 500 and ivy.credits > 250, ivy.credits)
	drive(40.0)
	put(ivy, Station.body(), Station.spawn())
	ivy.spawn = {"b": 0, "pos": ground}
	ivy.credits = 900
	ship = come(ivy, "home")
	ok("home from the station", cab(ivy).get("state", "") == "here" and w.fares.Ivy.to.name == "Home" and int(ship.get("pad", -1)) >= 0, [cab(ivy), ship])
	ask(ivy, "station", ["launch"])
	drive(1.0)
	ok("any door of the dock leads to it", ivy.veh == ship.id and cab(ivy).state == "ride", [ivy.veh, ship.id])
	put(ivy, 0, [ground[0], 200.0, ground[2]])
	drive(1.0)
	put(ivy, 0, w.fares.Ivy.to.get("at", ground))
	drive(1.0)
	ask(ivy, "exit", [])
	drive(40.0)
	ivy.credits = 0
	put(ivy, 0, [ground[0] + 900.0, ground[1], ground[2]])
	come(ivy, "office:riviera")
	ok("to work it costs nothing", w.fares.get("Ivy", {}).get("pay", -1) == 0 and cab(ivy).get("state", "") == "here", [w.fares, cab(ivy)])
	ask(ivy, "jobs_unhail", [])
	ivy.credits = 500
	come(ivy, "at:0:%d:%d" % [int(ground[0]) - 2000, int(ground[2])])
	ok("a spot on the map", w.fares.get("Ivy", {}).get("to", {}).get("x", 0.0) == fposmod(floorf(ground[0]) - 2000.0, Data.planets[0].width), w.fares)
	ask(ivy, "jobs_unhail", [])
	for bad in ["at:0:nan:5", "at:99:5:5", "at:0:inf:5", "friend:", "friend:Nobody", "office:x", "nowhere", "at"]: ask(ivy, "jobs_hail", [bad])
	ok("nonsense leads nowhere", w.fares.is_empty() and ivy.credits == 500, w.fares)
	drive(60.0)
	ok("no taxi is left behind", s.ships.size() == before and s.part("ride").leaving.is_empty(), [s.ships.values().filter(func(q): return q.has("cab")), s.part("ride").leaving, s.time])
func _sea() -> Array:
	for i in 400:
		var x := 1000.0 + i * 700.0
		var z := 60000.0
		s.yard.load_near(0, x, z, 60.0)
		if range(-40, 41, 20).all(func(k): return s.world(0).top_y(int(x) + k, int(z)) < Space.SEA - 4 and s.world(0).top_y(int(x), int(z) + k) < Space.SEA - 4): return [x, Space.SEA + 0.5, z]
	return []

## The professions beside the taxi: a round, work at one place, a part that is fetched first, people hurt somewhere.
func begin(p: Dictionary, job: String, item: String, kind: String, rank_ := 0) -> Dictionary:
	var d := desk("riviera")
	put(p, d.b, d.pos)
	w.mine(p).points[job] = float(Jobs.of(job).ranks[rank_].at)
	ask(p, "jobs_start", ["riviera", job, item])
	w.only = kind
	for i in 60: if not w.asks.has(p.id): pass_(0.5)
	w.only = ""
	get_in(p)
	ask(p, "news_answer", ["jobs:offer", 0])
	return trip(p)
## Their feet beside it, and F.
func use(p: Dictionary, id: String) -> void:
	var o: Dictionary = s.part("spots").things.get(id, {})
	if o.is_empty(): return
	put(p, o.b, [o.x + 1.0, o.y, o.z])
	pass_(0.5)
	s.part("spots").slow(1.0) # it is shown to them
	ask(p, "spots_use", [id])
## The next thing anybody would do with their hands at this stop. False: there is nothing left.
func hand(p: Dictionary, slips := 0) -> bool:
	var t := trip(p)
	if t.is_empty() or t.state != "work": return false
	var l := Jobs.work(t)
	var ship: String = "hatch:" + p.id
	if t.hold and int(t.hold.n) >= 0:
		use(p, ship)
		return true
	for i in l.size():
		var o: Dictionary = l[i]
		if Jobs.done(o): continue
		if o.get("find", false) and not o.get("found", false):
			put(p, p.b, [o.x + 2.0, o.y, o.z])
			pass_(0.5)
		var want := Jobs.wants(o)
		if want and t.hold.is_empty():
			use(p, ship)
			ask(p, "jobs_take", [want])
			return not t.hold.is_empty()
		use(p, "work:%s:%d" % [p.id, i])
		if Jobs.step(o).has("do"):
			pass_(2.0)
			ask(p, "jobs_worked", [i, slips])
		return true
	return false
func handwork(p: Dictionary, slips := 0) -> int:
	if p.veh != "": get_out(p)
	for i in 60: if not hand(p, slips): return i
	return -1

func more_jobs() -> void:
	var things: Dictionary = s.part("spots").things
	var wet := 0
	for i in 60: # on foot nobody can work on the water
		var a := Jobs.request(Jobs.of(["mechanic", "medic", "survey"][i % 3]), {"points": 200.0, "seats": 3, "b": 0, "x": fposmod(i * 5300.0, 314000.0), "z": 30000.0 + i * 600.0, "regs": {}, "rides": 0}, w.dice)
		if a.from.has("wet") or a.to.has("wet"): wet += 1
	ok("stops have dry land", wet <= 1, wet)
	var ivy := player("Ivy", 16)
	var t := begin(ivy, "post", "post_courier", "round")
	ok("a round has several stops", int(t.all) >= 2 and t.more.size() == int(t.all) - 1 and t.load == "cargo", t)
	var parcels: int = Jobs.work(t).size()
	ok("each stop gets something, all of it is loaded by hand", parcels == t.to.work.size() + t.more.reduce(func(n, st): return n + st.work.size(), 0) and parcels >= stops_of(t), t)
	fly(ivy, t.from)
	pass_(1.0)
	ok("the freight waits beside the place to land", t.state == "work" and range(parcels).all(func(i): return things.has("work:%s:%d" % [ivy.id, i])) and Jobs.work(t).all(func(o): return Vector2(o.x - t.from.man[0], o.z - t.from.man[2]).length() < 8.0), [t.state, Jobs.work(t)])
	ok("and the ship is open", things.has("hatch:" + ivy.id) and not things["hatch:" + ivy.id].has("hint"), things.get("hatch:" + ivy.id, {}))
	pass_(12.0)
	ok("it doesn't load itself", t.state == "work", t.state)
	get_out(ivy)
	hand(ivy)
	ok("one is in the hands now, and gone from the ground", t.hold.get("n", -1) == 0 and not things.has("work:%s:0" % ivy.id) and str(things["hatch:" + ivy.id].hint).begins_with("Load"), [t.hold, things.get("hatch:" + ivy.id, {})])
	if parcels > 1:
		use(ivy, "work:%s:1" % ivy.id)
		ok("nobody carries two", t.hold.get("n", -1) == 0 and things.has("work:%s:1" % ivy.id), t.hold)
	hand(ivy)
	ok("then it is aboard", t.hold.is_empty() and Jobs.done(t.from.work[0]), t.from.work)
	handwork(ivy)
	pass_(3.0)
	aboard_again(ivy)
	ok("with all of it aboard the round begins", t.state == "ride" and t.side == "to" and t.from.work.all(func(o): return Jobs.done(o)), t)
	var seen := [t.from.name]
	var stops := int(t.all)
	for i in stops:
		ok("stop %d is another place, and somebody waits there" % (i + 1), trip(ivy).to.name not in seen and trip(ivy).to.who.name != "" and t.more.size() == stops - 1 - i, [trip(ivy).to, seen])
		seen.append(trip(ivy).to.name)
		var before: int = int(w.mine(ivy).rides.get("post", 0))
		ok("it is not paid before the last one", before == 0, before)
		fly(ivy, trip(ivy).to)
		pass_(1.0)
		ok("at the door it has to be carried again", t.state == "work" and str(things["hatch:" + ivy.id].get("hint", "")).begins_with("Take out"), [t.state, things.get("hatch:" + ivy.id, {})])
		handwork(ivy)
		pass_(3.0)
		if i == 0 and stops > 1: ok("the next stop is told", heard("Ivy", "say").any(func(m): return str(m).contains("Next stop")) or w.shift(ivy).trip.state == "ride", s.sent.slice(-6))
	ok("a round counts as one delivery of the post", w.mine(ivy).rides.get("post", 0) == 1 and not w.mine(ivy).rides.has("taxi") and not trip(ivy), w.mine(ivy))
	ok("and nothing is left lying about", not things.has("hatch:" + ivy.id), things.keys())

	var max_ := player("Max", 17)
	t = begin(max_, "mechanic", "repair_tug", "mast")
	var l: Array = t.from.work
	ok("a repair happens in one place", t.get("stay", false) and l.size() >= 2 and l[0].kind == "mast", t)
	fly(max_, t.from)
	pass_(1.0)
	var mine := things.values().filter(func(o): return o.get("to", "") == max_.id and o.get("from", "") == "jobs" and str(o.id).begins_with("work:"))
	ok("what is broken stands around the ship", t.state == "work" and mine.size() == l.size() and mine.all(func(o): return o.has("hint") and Vector2(o.x - t.from.at[0], o.z - t.from.at[2]).length() > Ships.radius("repair_tug") and Vector2(o.x - t.from.at[0], o.z - t.from.at[2]).length() < 45.0), [t, mine])
	var ids := mine.map(func(o): return [o.x, o.z])
	ok("not on top of each other", ids.all(func(q): return ids.all(func(b): return q == b or Vector2(q[0] - b[0], q[1] - b[1]).length() > 4.0)), ids)
	ask(max_, "jobs_worked", [0, 0])
	ok("nobody repairs from the seat", int(l[0].at) == 0)
	get_out(max_)
	put(max_, max_.b, [l[0].x + 1.0, l[0].y, l[0].z])
	ask(max_, "jobs_worked", [0, 0])
	ok("or without having begun", int(l[0].at) == 0)
	use(max_, "work:%s:0" % max_.id)
	ask(max_, "jobs_worked", [0, 0])
	ok("or in no time", int(l[0].at) == 0)
	pass_(2.0)
	put(max_, max_.b, [l[0].x + 60.0, l[0].y, l[0].z])
	ask(max_, "jobs_worked", [0, 0])
	ok("or from far away", int(l[0].at) == 0)
	ok("the task opens for them", heard("Max", "jobs_work") == [0], heard("Max", "jobs_work"))
	hand(max_)
	var need := Jobs.wants(l[0])
	ok("now they know which part is missing", int(l[0].at) == 1 and need in Jobs.of("mechanic").parts, l[0])
	use(max_, "work:%s:0" % max_.id)
	ok("nothing can be fitted with empty hands", heard("Max", "jobs_work") == [0, 0], heard("Max", "jobs_work"))
	use(max_, "hatch:" + max_.id)
	ok("the tug has them all to choose from", heard("Max", "jobs_rack").size() == 1 and heard("Max", "jobs_rack")[0].size() == 5, heard("Max", "jobs_rack"))
	ask(max_, "jobs_take", ["crate"])
	ok("but only what is there", t.hold.is_empty(), t.hold)
	var other: String = Jobs.of("mechanic").parts.filter(func(q): return q != need)[0]
	ask(max_, "jobs_take", [other])
	var calm: float = t.comfort
	use(max_, "work:%s:0" % max_.id)
	ok("the wrong part doesn't fit, and costs a little", t.hold.get("thing", "") == other and t.comfort < calm and int(l[0].at) == 1, t)
	use(max_, "hatch:" + max_.id)
	ok("it can be put back", t.hold.is_empty(), t.hold)
	handwork(max_, 1)
	ok("then all of it is done, and slips cost comfort", l.all(func(o): return Jobs.done(o)) and t.comfort < 100.0 - l.size() * 4.0, t)
	ok("a lamp shows it", things["work:%s:0" % max_.id].kind.ends_with(":1") and not things["work:%s:0" % max_.id].has("hint"), things["work:%s:0" % max_.id])
	var had: int = s.purse(max_.id)
	pass_(4.0)
	ok("and it is paid on the spot", w.mine(max_).rides.get("mechanic", 0) == 1 and s.purse(max_.id) > had, [w.mine(max_), had, s.purse(max_.id)])

	var pia := player("Pia", 18)
	t = begin(pia, "mechanic", "repair_tug", "part", 1)
	fly(pia, t.from)
	pass_(1.0)
	handwork(pia)
	pass_(3.0)
	aboard_again(pia)
	ok("a part is fetched first", t.state == "ride" and t.load == "cargo" and not t.has("stay"), t)
	fly(pia, t.to)
	pass_(1.0)
	ok("and fitted where it is missing", t.state == "work" and Jobs.now_at(t) == t.to and t.to.work.any(func(o): return o.steps.any(func(q): return q.get("need", "") == "machine_part")), t)
	handwork(pia)
	pass_(4.0)
	ok("then it is paid", w.mine(pia).rides.get("mechanic", 0) == 1 and not trip(pia), w.mine(pia))

	var lea := player("Lea", 19)
	t = begin(lea, "medic", "medic_ambulance", "accident", 3)
	fly(lea, t.from)
	pass_(1.0)
	l = t.from.work
	ok("at an accident people are treated first", t.state == "work" and Jobs.now_at(t) == t.from and l.all(func(o): return o.kind == "patient" and o.who.has("species") and o.steps[0].do == "exam" and o.steps[1].has("ail")), t)
	get_out(lea)
	for i in 2: hand(lea)
	ok("one of them needs a doctor", Jobs.step(l[0]).get("take", "") == "stretcher", l[0])
	hand(lea)
	ok("and lies on the stretcher", t.hold.get("thing", "") == "stretcher", t.hold)
	calm = t.comfort
	ask(lea, "jobs_bump", [2.0])
	ok("which must not fall", t.comfort < calm, [calm, t.comfort])
	handwork(lea)
	pass_(4.0)
	aboard_again(lea)
	ok("then one of them flies along", t.state == "ride", t)
	fly(lea, t.to)
	pass_(1.0)
	ok("at the doctor's the stretcher comes out again", t.state == "off" if t.to.place == "station" else t.state == "work" and Jobs.wants(t.to.work[0]) == "stretcher", t) # the clinic of the station fetches them
	ask(lea, "jobs_drop", [])
	pass_(1.0)
	ok("nothing stays behind of a job that was given up", not trip(lea) and not things.keys().any(func(q): return str(q).ends_with(lea.id) or str(q).begins_with("work:" + lea.id)), things.keys())

	var kay := player("Kay", 20)
	t = begin(kay, "survey", "survey_scout", "sample")
	fly(kay, t.from)
	pass_(1.0)
	l = t.from.work
	ok("nobody tells where to look", t.state == "work" and l.all(func(o): return Vector2(o.x - t.from.at[0], o.z - t.from.at[2]).length() > 20.0) and not things.has("work:%s:0" % kay.id), [t.state, l])
	get_out(kay)
	put(kay, kay.b, [l[0].x + 12.0, l[0].y, l[0].z])
	pass_(1.0)
	ok("close is not enough", not l[0].get("found", false))
	put(kay, kay.b, [l[0].x + 3.0, l[0].y, l[0].z])
	pass_(1.0)
	ok("the scanner finds it", l[0].get("found", false) and things.has("work:%s:0" % kay.id) and heard("Kay", "jobs_found").size() == 1, l[0])
	hand(kay)
	hand(kay)
	ok("the samples are in the hands", t.hold.get("thing", "") == "samples", t.hold)
	w._tidy(kay) # as after a restart of the server: only what is saved is left
	w.loaded(kay)
	w.joined(kay)
	ok("half done work is there again after coming back", things.has("work:%s:0" % kay.id) and t.hold.is_empty() and l[0].get("found", false) and int(l[0].at) == 1, [t, things.keys()])
	hand(kay)
	get_in(kay)
	pass_(1.0)
	ok("who gets in with something in the hands has it aboard", t.hold.is_empty() and Jobs.done(l[0]), t)
	handwork(kay)
	pass_(3.0)
	aboard_again(kay)
	fly(kay, t.to)
	pass_(1.0)
	ok("they go to a laboratory", t.state == "work" and t.to.work.size() == 2, t)
	handwork(kay)
	pass_(4.0)
	ok("and that is paid", w.mine(kay).rides.get("survey", 0) == 1 and not trip(kay), w.mine(kay))
func stops_of(t: Dictionary) -> int: return 1 + t.get("more", []).size()

func cost() -> void: ## forty drivers with a passenger, a minute long
	for q in s.players.values(): if w.on(q): w._close(q, 0, "")
	for i in 40:
		var p := player("Dr%d" % i, 40 + i)
		sign_on(p, "riviera")
		var t := Jobs.request(Jobs.of("taxi"), {"points": 0.0, "seats": 3, "b": 0, "x": p.pos[0], "z": p.pos[2], "first": "earth_riviera_town", "regs": {}, "rides": 0}, w.dice)
		t.merge({"state": "ride", "rode": 0.0}, true)
		w.shift(p).trip = t
		get_in(p)
		put(p, 0, [t.from.x, 200.0, t.from.z])
	var t0 := Time.get_ticks_usec()
	pass_(60.0)
	var ms := (Time.get_ticks_usec() - t0) / 60000.0
	ok("forty drivers cost next to nothing", w.out.size() >= 40 and ms < 3.0, "%d taxis, %.2f ms a second" % [w.out.size(), ms])
	print("COST %.3f ms for each second with %d drivers" % [ms, w.out.size()])

## Somebody built where an office far from any town would stand: it is left out, and everything else goes on.
func _office_left_out(p: Dictionary) -> void:
	var was: Dictionary = Data.places_off.duplicate()
	var gone: Dictionary = Jobs.office("red_centre")
	Data.leave_out(was.merged({gone.building: true}))
	w.find_stands()
	ok("an office whose ground was taken is left out", not w.stands.has("red_centre") and not Jobs.open(gone) and w.stands.size() == Jobs.book.offices.filter(func(q): return not q.has("at")).size() - 1, w.stands.keys())
	var near: String = s.part("ride")._nearest(p)
	ok("and a taxi still knows the closest other one", near != "" and near != "red_centre" and not s.part("ride")._aim(p, "office:" + near).is_empty(), near)
	Data.leave_out(was)
	w.find_stands()

## Every office stands on dry ground near its town, and the way that is shown leads to its counter.
func _all_offices() -> void:
	for o in Jobs.book.offices:
		if o.has("at"): continue
		if not w.desks.has(o.id):
			s.yard.load_near(w.stands[o.id].b, w.stands[o.id].x, w.stands[o.id].z, 60.0)
			var about: Array = w._desks()[o.id]
			w.settle_office(o, w.stands[o.id])
			ok("%s: the way leads close to it before anybody was there" % o.id, w._flat(w.desks[o.id].b, about, {"x": w.desks[o.id].pos[0], "z": w.desks[o.id].pos[2]}) < 120.0, about)
		var d: Dictionary = w.desks[o.id]
		var pl: Dictionary = Data.planets[d.b]
		var wet := 0
		for dz in range(-6, 7, 2): for dx in range(-6, 7, 2):
			s.world(d.b).ensure((int(floor(d.pos[0])) + dx) >> 5, (int(floor(d.pos[2])) + dz) >> 5)
			if pl.get("liquid") and s.world(d.b).top_y(int(floor(d.pos[0])) + dx, int(floor(d.pos[2])) + dz) < Space.SEA: wet += 1
		ok("%s: dry ground around the office" % o.id, wet < 5, wet)
		ok("%s: the mark is at the counter" % o.id, w._desks()[o.id] == d.pos)
