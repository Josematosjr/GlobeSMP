extends ServerPart
## A taxi for everybody: where a player may ask to go, and the drivers Meridian sends when no player takes the call.
## The call itself, the money that is set aside and players as drivers are in part_jobs.gd (`fares`).
##
## Meridian's taxi is an ordinary ship with "lent": "jobs" and "cab": true. It comes like a called ship, down to the caller.
## The caller sits at the controls as far as the server knows; their game flies it by itself and leaves the keys alone
## (client/part_ride.gd). States: "come" (on its way), "here" (it waits), "ride", "there" (arrived, they get out).
##
## Where to: "station", "home", "friend:<player id>", "office:<office id>", "at:<world number>:<x>:<z>" or a place's id.

const PATIENCE := 22.0 ## seconds players on duty have to take the call before Meridian sends a driver
const WAIT := 240.0 ## seconds a taxi waits beside whoever called it
const STEP_OUT := 60.0 ## and when they got out on the way
const LOST := 150.0 ## and when they lost the connection
const WALKED := 90.0 ## further away than this the taxi comes after them
const ITEM := "taxi_cab"

var jobs ## part_jobs.gd
var cabs := {} ## player id -> {"ship", "state", "who", "wait", "tries", "out", "lost"}
var leaving := {} ## ship id -> when it is out of sight
var told := {} ## player id -> what their game knows
var acc := 0.0

func acts() -> Dictionary: return {"ride_in": 0, "ride_out": 0}

func start() -> void:
	jobs = s.part("jobs")
	for id in s.ships.keys(): if s.ships[id].get("cab", false): jobs._remove(id) # nobody is riding when the server starts

# ------------------------------------------------------------------ where to
## {"to": a stop, "free": it costs nothing} or {"no": why not}.
func aim(p: Dictionary, what: String) -> Dictionary:
	var here: Dictionary = jobs._by(p)
	var a := _aim(p, what)
	if a.has("no"): return a
	if a.is_empty(): return {"no": "A taxi can't go there."}
	var close := 300.0 if what.get_slice(":", 0) not in ["friend", "at", "home", "office"] else 60.0
	if a.to.b == here.b and p.b >= 0 and (a.to.place == "station" or Jobs.away(here, a.to) < close): return {"no": "%s is right here." % a.to.name if a.to.has("friend") else "You are there already."}
	return a

func _aim(p: Dictionary, what: String) -> Dictionary:
	var arg := what.get_slice(":", 1)
	match what.get_slice(":", 0):
		"station": return {"to": Jobs.station()}
		"home":
			if p.spawn.is_empty(): return {"no": "You have no bed yet."}
			return _spot("Home", int(p.spawn.b), p.spawn.pos)
		"office":
			var o := Jobs.office(arg)
			if o.is_empty() or not Jobs.open(o): return {}
			if o.has("at"): return {"to": Jobs.station(), "free": Jobs.world_of(jobs._by(p)) in ["earth", "meridian"]}
			var d: Dictionary = jobs.desks.get(arg, {})
			var st: Dictionary = jobs.stands[arg]
			var at: Array = d.stand if d and d.stand else [st.x, 0.0, st.z]
			var a := _spot(o.name, int(st.b), at)
			if a.has("to"): a.free = int(st.b) == p.b and arg == _nearest(p) # the way to work costs nothing
			return a
		"friend":
			var q: Dictionary = s.by_id.get(arg, {})
			if q.is_empty() or not q.ready or not q.started: return {"no": "They are not here right now."}
			if not mates(p, q): return {"no": "You can only visit friends and people of your nation."}
			if q.get("lent", "") != "": return {"no": "%s is in the middle of a game." % q.name}
			if s.part("bounty").last_seen().has(q.id): return {"no": "There is a bounty on %s. Nobody knows where they are right now." % q.name}
			if q.b < 0: return {"no": "%s is out in space. Try again when they have landed." % q.name}
			var a := _spot(q.name, q.b, q.pos)
			if a.has("to"): a.to.friend = q.id
			return a
		"at":
			if not (arg.is_valid_int() and what.get_slice(":", 2).is_valid_float() and what.get_slice(":", 3).is_valid_float()): return {}
			var b := int(arg)
			if b < 0 or b >= Data.planets.size(): return {}
			return _spot("the spot you chose", b, [float(what.get_slice(":", 2)), 0.0, float(what.get_slice(":", 3))])
	var pl := Quests.place(what)
	if pl.is_empty() or Data.places_off.has(what) or pl.get("kind", "") in Jobs.AWAY: return {}
	return {"to": Jobs.stop(pl)}

## The office closest to a player on the same world, or "".
func _nearest(p: Dictionary) -> String:
	var best := ""
	var least := INF
	for id in jobs.stands:
		if int(jobs.stands[id].b) != p.b: continue
		var far: float = jobs._flat(p.b, p.pos, jobs.stands[id])
		if far < least:
			least = far
			best = id
	return best

func _spot(called: String, b: int, at: Array) -> Dictionary:
	var pl: Dictionary = Data.planets[b]
	if pl.kind == "station":
		var st := Jobs.station()
		st.name = called
		return {"to": st}
	if Space.flat(pl): return {"no": "Taxis don't land on asteroids."}
	if not (is_finite(float(at[0])) and is_finite(float(at[2]))): return {}
	return {"to": {"place": "", "name": called, "b": b, "x": fposmod(float(at[0]), pl.width), "z": clampf(float(at[2]), 40.0, pl.depth - 40.0)}}

func mates(p: Dictionary, q: Dictionary) -> bool: return s.friends.ok(p.id, q.id) or p.nation != "" and p.nation == q.nation

# ------------------------------------------------------------------ a driver of Meridian
## Sends a taxi to this player. "" or why it can't come.
func send(p: Dictionary) -> String:
	if p.b < 0 or p.veh != "": return "Get out of your ship first."
	if cabs.has(p.id): # called off a moment ago and called again: the same one
		var old: Dictionary = s.ships.get(cabs[p.id].ship, {})
		if cabs[p.id].state in ["come", "here"] and old.get("b", -1) == p.b:
			cabs[p.id].merge({"wait": 0.0, "tries": 0}, true)
			return ""
		if not old.is_empty(): _go(p.id, cabs[p.id], old)
	var pl: Dictionary = Data.planets[p.b]
	var station: bool = pl.kind == "station"
	var to := []
	if not station:
		to = _room(p)
		if to.is_empty(): return "There is no level, open ground here for a taxi. Try a clearer place."
	var ship := {"id": s.new_id(), "item": ITEM, "owner": "", "owner_name": "Meridian", "lent": Jobs.LENT, "cab": true, "plate": "M-%03d" % jobs.dice.randi_range(1, 999), "b": p.b, "pos": [], "q": [0.0, 0.0, 0.0, 1.0], "cargo": [], "pilot": 0, "crew": []}
	s.ships[ship.id] = ship
	cabs[p.id] = {"ship": ship.id, "state": "come", "who": Jobs.someone(Jobs.of("taxi"), Jobs.world_of({"b": p.b}), "driver", jobs.dice), "wait": 0.0, "tries": 0, "out": 0.0}
	if station:
		ship.pos = p.pos.duplicate()
		s.station.adopt(ship, p.pos)
	else:
		ship.pos = [to[0], Ferry.TOP, to[2]]
		_fetch(p, ship, to)
	return ""

func _room(p: Dictionary) -> Array:
	var b: int = p.b
	var r := Ships.radius(ITEM)
	s.yard.load_near(b, p.pos[0], p.pos[2], 52.0)
	var taken: Array = s.yard.others(b) + s.yard.people(b)
	var to := Ships.find_spot(s.world(b), Data.planets[b], p.pos[0], p.pos[2], ITEM, r + 3.0, 45.0, p.yaw, taken, p.pos[1], p.pos[1])
	if to.is_empty() and Data.planets[b].kind != "belt": to = s.yard._any_spot(b, p.pos[0], p.pos[2], ITEM, "") # a forest, a cave, a city: the closest place under the open sky
	return to

func _fetch(p: Dictionary, ship: Dictionary, to: Array) -> void:
	if Data.planets[p.b].kind == "belt": # among the rocks, see part_rocks.gd
		var from := [to[0] - sin(p.yaw) * 120.0, to[1] + 170.0, to[2] - cos(p.yaw) * 120.0]
		s.yard.load_near(p.b, from[0], from[2], 20.0)
		return s.yard.fly(ship, Ferry.make(s.world(p.b), Data.planets[p.b], ship.id, ship.item, from, p.yaw + PI, to, s.time, true))
	var k := {"player": p.id, "to": to, "since": Time.get_ticks_msec(), "sky": true, "yaw": p.yaw, "pad": "", "firm": true}
	s.yard.waiting[ship.id] = k
	s.yard._load_way(k, ship, p.b)

static func _way(to: Dictionary) -> String: return "home" if to.name == "Home" else "to " + str(to.name)

func rides(p: Dictionary, ship: Dictionary) -> bool:
	for id in cabs:
		if cabs[id].ship != ship.id: continue
		if id == p.id: return true
		return ship.pilot != 0 and s.by_id.has(id) and mates(p, s.by_id[id]) # whoever they take along
	return false

## The caller's own taxi while it waits for them, or {}.
func waits(p: Dictionary) -> Dictionary: return s.ships.get(cabs[p.id].ship, {}) if cabs.has(p.id) and cabs[p.id].state == "here" else {}

func act(p: Dictionary, kind: String, _a: Array) -> void:
	match kind:
		"ride_in":
			var ship := waits(p)
			if ship.is_empty() or p.veh != "" or p.b != ship.b: return
			if Data.planets[p.b].kind == "station": return s.station.launch(p, ship.id)
			if jobs._flat(p.b, ship.pos, {"x": p.pos[0], "z": p.pos[2]}) > WALKED: return
			p.pos = ship.pos.duplicate() # also from a boat, a wood or the bottom of a mine
			s.yard.board(p, [ship.id])
		"ride_out": # enough: it lands and they stay here
			if cabs.has(p.id) and cabs[p.id].state == "ride": cabs[p.id].enough = true

func answered(p: Dictionary, id: String, n: int) -> void: if id == "ride:in" and n == 0: act(p, "ride_in", [])

# ------------------------------------------------------------------ twice a second
func slow(dt: float) -> void:
	for id in leaving.keys(): if s.time > leaving[id]:
		leaving.erase(id)
		s.yard.ferries.erase(id)
		jobs._remove(id)
	for id in cabs.keys(): _run(id, cabs[id], s.by_id.get(id, {}), dt)
	acc += dt
	if acc < 1.0 and cabs.is_empty(): return
	acc = 0.0
	for id in jobs.fares.keys() + told.keys(): if s.by_id.has(id): tell(s.by_id[id])

func _run(id: String, cab: Dictionary, p: Dictionary, dt: float) -> void:
	var ship: Dictionary = s.ships.get(cab.ship, {})
	var f: Dictionary = jobs.fares.get(id, {})
	if ship.is_empty():
		cabs.erase(id)
		if f: jobs._refund(id, "Your taxi is gone. You have your money back.")
		return
	if ship.pilot != 0 and (p.is_empty() or ship.pilot != p.peer) and ship.b >= 0: # friends who came along don't fly it
		for peer in [ship.pilot] + ship.crew: if s.players.has(peer) and s.players[peer].veh == ship.id: s.act_exit(s.players[peer], [])
	if cab.has("lost"):
		if s.time - cab.lost > LOST:
			jobs.settle(id, 0.5, "")
			_go(id, cab, ship)
		return
	if cab.state != "there" and f.is_empty(): return _go(id, cab, ship) # called off
	match cab.state:
		"come":
			if s.yard.busy(ship.id): return
			if ship.pos[1] == Ferry.TOP and Data.planets[ship.b].kind != "station": # it didn't get down
				cab.tries += 1
				var to := _room(p) if cab.tries < 4 and p.b == ship.b else []
				if to.is_empty(): return jobs._refund(id, "Your taxi found no place to land. You have your money back.")
				return _fetch(p, ship, to)
			cab.state = "here"
			cab.wait = 0.0
			s.part("news").alert(p, {"id": "ride:in", "from": name, "title": "Your taxi is here", "text": "%s takes you %s." % [cab.who.name, _way(f.to)], "icon": "taxi", "color": "#ffa63d", "seconds": 60.0, "first": true, "answers": ["Get in"], "who": cab.who})
		"here":
			if p.veh == ship.id:
				cab.state = "ride"
				cab.out = 0.0
				s.part("news").drop(p, "ride:in")
				return
			cab.wait += dt
			if cab.wait > WAIT: return jobs._refund(id, "Your taxi has waited long enough and is off to the next call. You have your money back.")
			if p.b == ship.b and p.veh == "" and Data.planets[p.b].kind == "planet" and jobs._flat(p.b, ship.pos, {"x": p.pos[0], "z": p.pos[2]}) > WALKED: # they walked on: it comes along
				var to := _room(p)
				if to.is_empty(): return
				cab.state = "come"
				_fetch(p, ship, to)
				s.yard.waiting[ship.id].sky = false
		"ride": _ride(id, cab, ship, f, p, dt)
		"there":
			cab.wait += dt
			if p.veh != ship.id and ship.crew.is_empty() and cab.wait > 2.0: _go(id, cab, ship)

func _ride(id: String, cab: Dictionary, ship: Dictionary, f: Dictionary, p: Dictionary, dt: float) -> void:
	var to: Dictionary = f.to
	cab.to = to
	if to.has("friend"): follow(cab, to, p)
	if not to.has("at") and to.place != "station" and p.b == int(to.b) and jobs._flat(p.b, p.pos, to) < jobs.SHOW and jobs._land("ride:" + id, to, jobs.SITE): jobs.find_stand(to, ship.item)
	var out: bool = p.veh == ""
	if jobs.there(ship, to) or out and p.b == int(to.b) and (to.place == "station" or jobs._flat(p.b, p.pos, to) < 160.0):
		jobs.settle(id, 1.0, "%s has brought you %s." % [cab.who.name, _way(to)])
		cab.state = "there"
		cab.wait = 0.0
		return
	cab.out = cab.out + dt if out else 0.0
	if out and (cab.get("enough", false) or cab.out > STEP_OUT):
		jobs.settle(id, 0.5, "The ride ended on the way. Half of your money is back.")
		cab.state = "there"

## A friend doesn't stand still.
func follow(cab: Dictionary, to: Dictionary, p: Dictionary) -> void:
	if s.time < float(cab.get("look", 0.0)): return
	cab.look = s.time + 4.0
	var q: Dictionary = s.by_id.get(to.friend, {})
	if q.is_empty() or s.part("bounty").last_seen().has(q.id) or q.b != int(to.b) or to.place == "station" or jobs._flat(q.b, q.pos, to) < 40.0: return
	if p.b == q.b and jobs._flat(p.b, p.pos, to) < 220.0: return # nearly down
	to.x = q.pos[0]
	to.z = clampf(q.pos[2], 40.0, Data.planets[q.b].depth - 40.0)
	for k in ["at", "man"]: to.erase(k)

## Somewhere else, asked for on the way.
func turn(p: Dictionary, what: String) -> void:
	var f: Dictionary = jobs.fares[p.id]
	var a := aim(p, what)
	if a.has("no"): return jobs._no(p, a.no)
	var more := maxi(0, (0 if a.get("free", false) else int(Jobs.fare(Jobs.of("taxi"), f.from, a.to))) - int(f.pay))
	if more > 0 and (s.purse(p.id) < more or not s.pay(p.id, "pot:ride:" + p.id, more, "taxi")): return jobs._no(p, "That costs %d credits more." % more)
	f.pay += more
	f.to = a.to
	tell(p)

## The taxi leaves: up, away and out of sight.
func _go(id: String, cab: Dictionary, ship: Dictionary) -> void:
	cabs.erase(id)
	s.yard.waiting.erase(ship.id)
	if ship.b < 0 or Space.flat(Data.planets[ship.b]) or ship.pos[1] == Ferry.TOP or s.yard.busy(ship.id) or ship.pilot != 0: return jobs._remove(ship.id)
	var pl: Dictionary = Data.planets[ship.b]
	var f := Basis(Quaternion(ship.q[0], ship.q[1], ship.q[2], ship.q[3]).normalized()).z
	var yaw := atan2(f.x, f.z)
	var z: float = ship.pos[2] - cos(yaw) * 2500.0
	if z < 200.0 or z > pl.depth - 200.0: z = ship.pos[2]
	var plan := Ferry.make(s.world(ship.b), pl, ship.id, ship.item, ship.pos.duplicate(), yaw, [ship.pos[0] - sin(yaw) * 2500.0, 200.0, z], s.time)
	plan.quiet = true
	leaving[ship.id] = s.time + plan.spool + plan.cut * Ferry.DT - 0.3
	s.yard.fly(ship, plan)

# ------------------------------------------------------------------ what doesn't go with it
func _cab(id: String) -> bool: return s.ships.get(id, {}).get("cab", false)
func stops(p: Dictionary, kind: String, a: Array) -> bool:
	if cabs.is_empty() and leaving.is_empty(): return false
	match kind:
		"board":
			if not _cab(str(a[0])) or not leaving.has(a[0]) and rides(p, s.ships[a[0]]): return false
			jobs._say(p, "This taxi is for somebody else. Call one of your own with [key:Y].")
			return true
		"pack", "hold":
			if not _cab(str(a[0])): return false
			jobs._say(p, "This belongs to Meridian." if kind == "pack" else "This one has no hold for your things.")
			return true
		"space_fire": return _cab(p.veh)
		"trade_serve": return a.size() > 1 and a[1] is Array and a[1].any(func(v): return v is String and _cab(v))
	return false

func left(p: Dictionary) -> void:
	told.erase(p.id)
	if cabs.has(p.id) and jobs.fares.has(p.id) and cabs[p.id].state == "ride": cabs[p.id].lost = s.time # their seat is kept for a while
func joined(p: Dictionary) -> void:
	if cabs.has(p.id): cabs[p.id].erase("lost")
	tell(p)

## What the player's screens and the taxi's autopilot need, when it changed.
func tell(p: Dictionary) -> void:
	var f: Dictionary = jobs.fares.get(p.id, {})
	var cab: Dictionary = cabs.get(p.id, {})
	var d := {}
	if f: d = {"to": f.to, "pay": f.pay, "from": f.from, "state": "ask"}
	if cab: d.merge({"to": f.get("to", cab.get("to", {})), "state": cab.state, "ship": cab.ship, "who": cab.who, "npc": true}, true)
	elif f and f.driver != "":
		var q: Dictionary = s.by_id.get(f.driver, {})
		if not q.is_empty() and jobs.on(q) and jobs.shift(q).trip: d.merge({"state": "ride" if jobs.shift(q).trip.state == "ride" else "here" if jobs.shift(q).trip.get("here", false) else "come", "ship": jobs.shift(q).ship, "who": {"name": q.name}}, true)
	var h := d.hash()
	if told.get(p.id, {}.hash()) == h: return
	if d.is_empty(): told.erase(p.id)
	else: told[p.id] = h
	s.send(p, "ride", d)
	_line(p, d)

## The line at the edge of the screen.
func _line(p: Dictionary, d: Dictionary) -> void:
	if d.is_empty() or d.state == "there": return s.part("news").track(p, "taxi", {})
	if not d.get("npc", false): return # part_jobs.gd says how far the driver is
	var line := {"title": "Your taxi", "icon": "taxi", "color": "#ffa63d"}
	var ship: Dictionary = s.ships.get(d.ship, {})
	match d.state:
		"come": line.text = "%s is on the way to you." % d.who.name
		"here":
			line.text = "%s waits at the dock. Any dock door leads there." % d.who.name if Data.planets[ship.b].kind == "station" else "%s is here. Get in." % d.who.name
			if Data.planets[ship.b].kind != "station": line.merge({"at": [ship.b, ship.pos[0], ship.pos[1] + 3.0, ship.pos[2]], "mark": "Your taxi"})
		"ride": line.text = _way(d.to).capitalize() if d.to.name == "Home" else "To " + d.to.name
	s.part("news").track(p, "taxi", line)
