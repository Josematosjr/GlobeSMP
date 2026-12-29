extends ClientPart
## Professions on the player's side: the counter of an office, the Work screen, the tag over the flight that says where to
## and how long, and landing at the passenger's side. The screens are in jobs_screen.gd, what stands in the world in
## taxi_ride.gd, the rules in scripts/jobs.gd. The server decides (server/part_jobs.gd).

var me := {} ## what the server says about this player: points, rides, earned, today, shift, fare
var shift: Dictionary: get = _shift
var ride := TaxiRide.new()
var hands := JobHands.new()
var rack: JobRack
var shelf: Array = [] ## what can be taken from the ship
var office := "" ## the counter the player stands at
var desks := {} ## office id -> [x, y, z], where its counter stands
var seeks := "" ## the office the player asked the way to
var last := {} ## how the last shift ended
var screen: JobsScreen
var page := "ride" ## which page of that screen: "ride" or "work"
var wish := "taxi" ## the profession the player looked at last
var starting := false ## the player has just signed on, the counter closes when the shift is there
var eta := 0.0
var _eta := 0.0

func setup() -> void:
	Jobs.start()
	add_child(ride)
	ride.setup(self)
	add_child(hands)
	hands.setup(self)

func reset() -> void:
	me = {}
	office = ""
	seeks = ""
	last = {}
	ride.reset()
	hands.reset()

func _shift() -> Dictionary: return me.get("shift", {})
func job() -> Dictionary: return Jobs.of(shift.get("job", ""))
func trip() -> Dictionary: return shift.get("trip", {})
## Where to now: to the passenger, or where they want to go.
func stop() -> Dictionary:
	if c.player.flight.guest: return c.part("ride").to()
	var t := trip()
	return {} if t.is_empty() else Jobs.now_at(t)

## Who employs the player now, for the screen while playing: {} when nobody does. "back": what the vehicle brings when it goes back now.
func status() -> Dictionary:
	if shift.is_empty(): return {}
	var j := job()
	var task: String = c.part("news").tracks.get("jobs", {}).get("text", "")
	return {"icon": j.icon, "color": j.color, "title": j.title, "task": task, "rides": int(shift.rides), "pay": int(shift.pay), "back": Jobs.back(shift), "keys": [["Y", "Work"]]}

func screens() -> Dictionary: return {"office": {"draw": _open.bind(true), "key": 0}, "jobwork": {"draw": _bench, "key": 0}, "jobrack": {"draw": _rack, "key": 0}, "work": {"draw": _open.bind(false), "key": KEY_Y, "tab": ["taxi", "Taxi", "Y"]}} if Jobs.book.get("on", false) else {}

func _open(counter: bool) -> void:
	if not shift.is_empty(): page = "work"
	screen = JobsScreen.new()
	screen.open(c, self, office if counter else "")

## A piece of work on foot: a small task over the middle of the picture, the same ones as on the freighter of Stowaway.
var bench := {} ## {"n": which piece, "table"}
## It stands in the middle, where on the freighter the screen of a console is.
class WorkView extends GameView:
	func screen_rect() -> Rect2:
		var s: Vector2 = c.ui.hud.size
		var w := minf(s.x * 0.44, s.y * 0.8)
		return Rect2((s - Vector2(w, w * 0.65)) / 2.0, Vector2(w, w * 0.65))
	func finished(_what: String, n: int) -> void: part.worked(n)

func _bench() -> void:
	var l := Jobs.work(trip()) if trip() else []
	if int(bench.n) >= l.size() or Jobs.done(l[bench.n]): return c.ui.close.call_deferred()
	var o: Dictionary = l[bench.n]
	var t := JobTask.new()
	t.c = c
	t.view = WorkView.new()
	t.view.c = c
	t.view.part = self
	t.view.visible = false
	t.add_child(t.view)
	t.what = "work"
	t.number = bench.n
	t.kind = Jobs.step(o).do
	t.title = Jobs.step(o).hint
	if int(o.at) + 1 < o.steps.size(): t.next = o.steps[int(o.at) + 1]
	bench.table = t
	c.ui.screen.add_child(t)
func _rack() -> void:
	var why := ""
	if trip(): for o in Jobs.work(trip()): if Jobs.wants(o) in shelf and why == "": why = "%s: %s" % [o.name, Jobs.step(o).get("say", "")]
	rack = JobRack.new()
	rack.open(c, shelf, why)
func worked(n: int) -> void:
	Net.act("jobs_worked", [n, bench.table.slips])
	c.sfx.play("chime", -8, 1.4)
	var say: String = bench.table.next.get("say", "")
	if c.ui.name_ == "jobwork": c.ui.close()
	if say: c.ui.tip(say) # what they found out

func _fresh() -> void:
	if screen and c.ui.name_ in ["office", "work"]: screen.fresh()

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"jobs":
			me = d
			if starting and not shift.is_empty():
				starting = false
				if c.ui.name_ == "office": c.ui.close()
				c.sfx.play("chime", -4, 1.0)
				_welcome()
			_fresh()
		"jobs_desks":
			desks = d
			if seeks and c.part("news").tracks.has("jobs:way"): show_way(Jobs.office(seeks))
		"jobs_office":
			office = d
			if seeks == d: found()
			last = {}
			c.ui.open("office")
		"jobs_no":
			starting = false
			if screen and c.ui.name_ in ["office", "work"]: screen.no(d)
		"jobs_work":
			bench = {"n": int(d)}
			c.ui.open("jobwork")
		"jobs_rack":
			shelf = d
			c.ui.open("jobrack")
		"jobs_found":
			c.sfx.play("chime", -6, 1.5)
			c.ui.tip("The scanner found it: %s." % (str(d)[0].to_lower() + str(d).substr(1)))
		"jobs_ask": pass # the card comes from part_news.gd
		"jobs_paid": _paid(d)
		"jobs_done": _done(d)
		_: return false
	return true

func _input(e: InputEvent) -> void:
	if c.ui.name_ == "jobwork" and e is InputEventKey and e.pressed and not e.echo and is_instance_valid(bench.get("table")):
		if bench.table.key(e.physical_keycode if e.physical_keycode else e.keycode): get_viewport().set_input_as_handled()
		return
	if c.ui.name_ == "jobrack" and rack and e is InputEventKey and e.pressed and not e.echo:
		if rack.key(e.physical_keycode if e.physical_keycode else e.keycode): get_viewport().set_input_as_handled()
		return
	if screen == null or c.ui.name_ not in ["office", "work"] or not e is InputEventKey or not e.pressed or e.echo: return
	if screen.key(e.physical_keycode if e.physical_keycode else e.keycode): get_viewport().set_input_as_handled()

## What somebody new has to know about a shift, on their first few.
func _welcome() -> void:
	if me.get("rides", {}).values().reduce(func(a, b): return a + b, 0) >= 3: return
	var j := job()
	c.part("news").alert({"id": "jobs:hint", "title": "Welcome to " + j.name, "text": "Requests come by radio. To give one up or to end the shift, open the Taxi page%s." % ("" if Controls.pad else " with Y") + "", "icon": j.icon, "color": j.color, "seconds": 14,
		"rows": [["home", "Bring the %s back" % Jobs.word(j, "car"), "+%d%% bonus" % roundi(float(Jobs.book.back) * 100), "#7be07b"]]})

# ------------------------------------------------------------------ the end of a ride and of a shift
func _paid(d: Dictionary) -> void:
	ride.bye(d.trip)
	c.sfx.play("chime", -3, 1.2)
	var b: Dictionary = d.bill
	var j := job() if job() else Jobs.of("taxi")
	var rows := [[j.icon if j.id != "taxi" else "seat", Jobs.word(j, "pay"), Kit.money(int(b.pay))]]
	if b.bonus > 0.0: rows.append(["time", "In time", "+" + Kit.money(int(b.bonus))])
	if b.tip > 0.0: rows.append(["heart", Jobs.word(j, "tip"), "+" + Kit.money(int(b.tip))])
	if b.extra > 0.0: rows.append(["star", "Something extra", "+" + Kit.money(int(b.extra))])
	rows.append(["trade", "Paid to you", Kit.money(int(b.got)), j.color])
	if not shift.is_empty(): rows.append(["home", "Bonus for bringing the %s back" % Jobs.word(j, "car"), "+%d so far" % Jobs.back({"pay": shift.pay + b.got}), "#7be07b"])
	var o := {"id": "jobs:bill", "title": Jobs.word(j, "title"), "text": b.get("words", ""), "icon": j.icon, "color": j.color, "seconds": 9, "rows": rows}
	var who: Dictionary = d.trip.to.get("who", d.trip.who)
	if who.has("species"): o.who = who
	c.part("news").alert(o)

func _done(d: Dictionary) -> void:
	last = d
	if c.ui.name_ in ["office", "work"]: return _fresh()
	var j := Jobs.of(d.job)
	var rows := [[j.icon, str(j.words.many).capitalize(), str(int(d.rides))], ["trade", "Earned", Kit.money(int(d.pay)), "#ffa63d"]]
	if int(d.more) != 0: rows.append([j.icon, Jobs.word(j, "car").capitalize() + (" brought back" if int(d.more) > 0 else " fetched"), ("+" if int(d.more) > 0 else "-") + Kit.money(absi(int(d.more)))])
	c.part("news").alert({"id": "jobs:end", "title": "Shift complete", "text": "Your own ship is where you left it.", "icon": j.icon, "color": j.color, "seconds": 10, "rows": rows})

## Offices, the closest first: [{"o", "far": blocks or -1 on another world}, ...]
func offices() -> Array:
	var out := []
	for o in Jobs.book.offices:
		var q := desk(o)
		if q.is_empty() or not Jobs.open(o): continue
		var here: bool = c.view.body >= 0 and Data.planets[c.view.body].id == Jobs.world(o)
		var at: Array = c.player.pos()
		out.append({"o": o, "far": Vector2(Space.wrap_dx(c.player.planet(), q.x - at[0]), q.z - at[2]).length() if here else -1.0})
	out.sort_custom(func(a, b): return (a.far if a.far >= 0.0 else 1e9) < (b.far if b.far >= 0.0 else 1e9))
	return out

## Its counter, not the middle of its town: {"x", "y", "z"}
func desk(o: Dictionary) -> Dictionary:
	var at: Array = o.get("at", desks.get(o.id, []))
	return Quests.place(o.get("place", "")) if at.is_empty() else {"x": at[0], "y": at[1], "z": at[2]}

func found() -> void:
	seeks = ""
	c.part("news").track("jobs:way", {})

func show_way(o: Dictionary) -> void:
	var q := desk(o)
	seeks = o.id
	var w := Jobs.world(o)
	c.part("news").track("jobs:way", {"title": "Meridian office", "text": o.name + ("" if c.view.body >= 0 and Data.planets[c.view.body].id == w else ", " + Data.planets[Data.planet_index[w]].name), "icon": "taxi", "color": "#ffa63d", "mark": o.name, "at": [Data.planet_index[w], q.x, q.get("y", 96.0) + 3.0, q.z]})

func bump(n: float) -> void: Net.act("jobs_bump", [snappedf(n, 0.1)])

# ------------------------------------------------------------------ flying there
func flies() -> bool: return not shift.is_empty() and c.player.veh == shift.ship and c.player.pilot

## The stop as a goal for the autopilot, like the player's home: {"b", "pos", "name"}. The station is a goal of its own.
func goal() -> Dictionary:
	if c.player.flight.guest: return c.part("ride").goal()
	var st := stop()
	if st.is_empty() and seeks and flies(): # between two jobs: back to an office
		var o := Jobs.office(seeks)
		var q := desk(o)
		return {"b": Data.planet_index[Jobs.world(o)], "pos": [q.x, q.get("y", 90.0), q.z], "name": o.name} if not o.has("at") else {}
	if st.is_empty() or not flies() or trip().state not in ["go", "ride"] or st.place == "station": return {}
	return {"b": int(st.b), "pos": st.get("at", [st.x, 90.0, st.z]), "name": st.name}

## Room to land right beside the stop, for F and for the autopilot.
func landing(p: Player, reach: float) -> Dictionary:
	var g := goal()
	if c.part("ride").enough and p.flight.guest or g.is_empty() or g.b != p.view.body or stop().is_empty() or not stop().has("at"): return {}
	var d: Vector3 = p.view.loc(g.pos) - p.l
	return {} if Vector2(d.x, d.z).length() > reach else {"pos": g.pos, "yaw": p.yaw, "b": g.b, "name": "Taxi stand"}

func cap() -> float: return ride.cap()

## How far it still is, in blocks. Over the ground on the same world.
func far() -> float:
	var st := stop()
	if st.is_empty(): return 0.0
	var p: Player = c.player
	if st.place == "station": return maxf(0.0, Space.dist(p.flight.auto._here(), Space.POS.meridian) - 240.0)
	if p.view.body == int(st.b):
		var at: Array = p.pos()
		return Vector2(Space.wrap_dx(p.planet(), st.x - at[0]), st.z - at[2]).length()
	return Space.dist(p.flight.auto._here(), Space.to_space(Data.planets[int(st.b)], st.x, 90.0, st.z, p.view.time))

## About how long that takes: fast through space, slower close by, and a while to land.
func _time() -> float:
	var l := far()
	var p: Player = c.player
	if p.view.body == int(stop().b) and stop().place != "station": return l / clampf(absf(p.speed), 700.0, 1300.0) + clampf(l / 40.0, 4.0, 25.0)
	return log(maxf(1.0, l / 1500.0)) / 0.2 + 18.0 # measured: the autopilot is faster the further it still is

## The line at the top right of the picture while flying: {"title", "text", "at": which way}
func card_eta() -> Dictionary:
	if c.part("games").view: return {}
	if c.player.flight.guest and c.part("ride").state() == "ride": return {"title": "To " + stop().name, "text": "%s   |   ETA %d:%02d" % [Ui.dist_text(far()), int(eta) / 60, int(eta) % 60]}
	if not flies() or trip().is_empty(): return {}
	var st := stop()
	var t := trip()
	var word: String = {"go": "To " + st.name if job().id != "taxi" else "Pick up " + t.who.name, "ride": "To " + st.name}.get(t.state, Jobs.word(job(), t.state).format({"who": st.get("who", t.who).name, "to": st.name, "from": t.from.name, "what": "Get out and look around"}))
	return {"title": word, "text": "%s   |   ETA %d:%02d" % [Ui.dist_text(far()), int(eta) / 60, int(eta) % 60] if trip().state in ["go", "ride"] else "Please wait"}

func push(p: Player, dt: float) -> void: hands.push(p, dt)

func step(dt: float) -> void:
	if me.is_empty(): return
	hands.step(dt)
	var n: Dictionary = c.part("spots").near
	if str(n.get("id", "")).begins_with("office:"): n.hint = "Work for Meridian" if shift.is_empty() else "Hand the %s back" % Jobs.word(job(), "car") + (", +%d bonus" % Jobs.back(shift) if shift.pay > 0 else "")
	if not shift.is_empty() or ride.gone or ride.state != "": ride.step(dt)
	if flies() and trip() or c.player.flight.guest and not stop().is_empty():
		_eta -= dt
		eta = maxf(0.0, eta - dt)
		if _eta <= 0.0:
			_eta = 1.0
			var now := _time()
			eta = now if absf(now - eta) > 20.0 else lerpf(eta, now, 0.3)

func _mark(out: Array, t: String, at: Array, sign_ := "") -> void:
	var q: Vector3 = c.view.loc(at)
	if q.distance_to(c.player.l) > 4.5: out.append({"name": t, "at": q, "dist": q.distance_to(c.player.l), "color": Color(job().color), "main": true, "sign": sign_ if sign_ else Badge.of(job().icon, "goal")})

func marks() -> Array:
	if trip().get("state", "") == "work" and c.view.body == int(stop().b):
		var out := []
		var h: Dictionary = trip().hold
		var ship := false # is it the ship's turn?
		if h and int(h.n) >= 0: ship = true
		else: for o in Jobs.work(trip()):
			if Jobs.done(o) or not o.has("x") or o.get("find", false) and not o.get("found", false): continue
			var want := Jobs.wants(o)
			if want and h.is_empty(): ship = true
			elif h.is_empty() or want == h.thing or Jobs.step(o).has("need"): _mark(out, o.name, [o.x, o.y + 2.6, o.z])
		if ship: for d in c.part("spots").there.values(): if d.id.begins_with("hatch:"):
			_mark(out, Jobs.word(job(), "car").capitalize(), [d.x, d.y + 2.6, d.z], Badge.of_ride(str(c.ents.ships.get(shift.get("ship", ""), {}).get("item", ""))))
		return out
	if shift.is_empty() or c.view.body != Station.body() or c.player.veh != "": return []
	var s: Dictionary = c.ents.ships.get(shift.ship, {})
	if s.is_empty() or not s.get("stored", false): return []
	var at: Vector3 = c.view.loc([293.0, 69.0, 256.0])
	return [{"name": "Way to your " + Jobs.word(job(), "car"), "at": at, "dist": at.distance_to(c.player.l), "color": Kit.WARM, "main": true, "sign": Badge.of_ride(s.item)}]
