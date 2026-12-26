extends ClientPart
## Professions on the player's side: the counter of an office, the Work screen, the tag over the flight that says where to
## and how long, and landing at the passenger's side. The screens are in jobs_screen.gd, what stands in the world in
## taxi_ride.gd, the rules in scripts/jobs.gd. The server decides (server/part_jobs.gd).

var me := {} ## what the server says about this player: points, rides, earned, today, shift, fare
var shift: Dictionary: get = _shift
var ride := TaxiRide.new()
var office := "" ## the counter the player stands at
var last := {} ## how the last shift ended
var screen: JobsScreen
var starting := false ## the player has just signed on, the counter closes when the shift is there
var eta := 0.0
var _eta := 0.0

func setup() -> void:
	Jobs.start()
	add_child(ride)
	ride.setup(self)

func reset() -> void:
	me = {}
	office = ""
	last = {}
	ride.reset()

func _shift() -> Dictionary: return me.get("shift", {})
func job() -> Dictionary: return Jobs.of(shift.get("job", ""))
func trip() -> Dictionary: return shift.get("trip", {})
## Where to now: to the passenger, or where they want to go.
func stop() -> Dictionary:
	var t := trip()
	return {} if t.is_empty() else (t.from if t.state in ["go", "board"] else t.to)

func screens() -> Dictionary: return {"office": {"draw": _open.bind(true), "key": 0}, "work": {"draw": _open.bind(false), "key": KEY_Y, "tab": ["taxi", "Work", "Y"]}} if Jobs.book.get("on", false) else {}

func _open(counter: bool) -> void:
	screen = JobsScreen.new()
	screen.open(c, self, office if counter else "")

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
			_fresh()
		"jobs_office":
			office = d
			last = {}
			c.ui.open("office")
		"jobs_no":
			starting = false
			if screen and c.ui.name_ in ["office", "work"]: screen.no(d)
		"jobs_ask": pass # the card comes from part_news.gd
		"jobs_paid": _paid(d)
		"jobs_done": _done(d)
		_: return false
	return true

func _input(e: InputEvent) -> void:
	if screen == null or c.ui.name_ not in ["office", "work"] or not e is InputEventKey or not e.pressed or e.echo: return
	if screen.key(e.physical_keycode if e.physical_keycode else e.keycode): get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ the end of a ride and of a shift
func _paid(d: Dictionary) -> void:
	ride.bye(d.trip)
	c.sfx.play("chime", -3, 1.2)
	var b: Dictionary = d.bill
	var rows := [["seat", "Fare", Kit.money(int(b.pay))]]
	if b.bonus > 0.0: rows.append(["time", "In time", "+" + Kit.money(int(b.bonus))])
	if b.tip > 0.0: rows.append(["heart", "Tip", "+" + Kit.money(int(b.tip))])
	if b.extra > 0.0: rows.append(["star", "Something extra", "+" + Kit.money(int(b.extra))])
	rows.append(["trade", "Paid to you", Kit.money(int(b.got)), "#ffa63d"])
	var o := {"id": "jobs:bill", "title": "Ride complete", "text": b.get("words", ""), "icon": "taxi", "color": "#ffa63d", "seconds": 9, "rows": rows}
	if d.trip.who.has("species"): o.who = d.trip.who
	c.part("news").alert(o)

func _done(d: Dictionary) -> void:
	last = d
	if c.ui.name_ in ["office", "work"]: return _fresh()
	var j := Jobs.of(d.job)
	var rows := [["seat", str(j.words.many).capitalize(), str(int(d.rides))], ["trade", "Earned", Kit.money(int(d.pay)), "#ffa63d"]]
	if int(d.more) != 0: rows.append(["taxi", "Taxi brought back" if int(d.more) > 0 else "Taxi fetched", ("+" if int(d.more) > 0 else "-") + Kit.money(absi(int(d.more)))])
	c.part("news").alert({"id": "jobs:end", "title": "Shift complete", "text": "Your own ship is where you left it.", "icon": "taxi", "color": "#ffa63d", "seconds": 10, "rows": rows})

## Offices, the closest first: [{"o", "far": blocks or -1 on another world}, ...]
func offices() -> Array:
	var out := []
	for o in Jobs.book.offices:
		var q: Dictionary = {"x": o.at[0], "z": o.at[2]} if o.has("at") else Quests.place(o.place)
		if q.is_empty() or Data.places_off.has(o.get("place", "")): continue
		var here: bool = c.view.body >= 0 and Data.planets[c.view.body].id == Jobs.world(o)
		var at: Array = c.player.pos()
		out.append({"o": o, "far": Vector2(Space.wrap_dx(c.player.planet(), q.x - at[0]), q.z - at[2]).length() if here else -1.0})
	out.sort_custom(func(a, b): return (a.far if a.far >= 0.0 else 1e9) < (b.far if b.far >= 0.0 else 1e9))
	return out

func show_way(o: Dictionary) -> void:
	var q: Dictionary = {"x": o.at[0], "z": o.at[2], "y": o.at[1]} if o.has("at") else Quests.place(o.place)
	var w := Jobs.world(o)
	c.part("news").track("jobs:way", {"title": "Meridian office", "text": o.name + ("" if c.view.body >= 0 and Data.planets[c.view.body].id == w else ", " + Data.planets[Data.planet_index[w]].name), "icon": "taxi", "color": "#ffa63d", "mark": o.name, "seconds": 600, "at": [Data.planet_index[w], q.x, q.get("y", 96.0) + 3.0, q.z]})

func bump(n: float) -> void: Net.act("jobs_bump", [snappedf(n, 0.1)])

# ------------------------------------------------------------------ flying there
func flies() -> bool: return not shift.is_empty() and c.player.veh == shift.ship and c.player.pilot

## The stop as a goal for the autopilot, like the player's home: {"b", "pos", "name"}. The station is a goal of its own.
func goal() -> Dictionary:
	var st := stop()
	if st.is_empty() or not flies() or trip().state not in ["go", "ride"] or st.place == "station": return {}
	return {"b": int(st.b), "pos": st.get("at", [st.x, 90.0, st.z]), "name": st.name}

## Room to land right beside the stop, for F and for the autopilot.
func landing(p: Player, reach: float) -> Dictionary:
	var g := goal()
	if g.is_empty() or g.b != p.view.body or not stop().has("at"): return {}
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
	const TOP := 9000.0 # blocks a second between the worlds
	var bend := TOP / 0.6
	return maxf(0.0, l - bend) / TOP + log(maxf(1.0, minf(l, bend) / 1500.0)) / 0.6 + 40.0

## The line at the top right of the picture while flying: {"title", "text", "at": which way}
func card_eta() -> Dictionary:
	if not flies() or trip().is_empty(): return {}
	var st := stop()
	var word: String = {"go": "Pick up " + trip().who.name, "board": trip().who.name + " gets in", "ride": "To " + st.name, "off": trip().who.name + " gets out"}[trip().state]
	return {"title": word, "text": "%s   |   ETA %d:%02d" % [Ui.dist_text(far()), int(eta) / 60, int(eta) % 60] if trip().state in ["go", "ride"] else "Please wait"}

func step(dt: float) -> void:
	if me.is_empty(): return
	var n: Dictionary = c.part("spots").near
	if str(n.get("id", "")).begins_with("office:"): n.hint = "Begin a taxi shift" if shift.is_empty() else "End your shift"
	if not shift.is_empty() or ride.gone or ride.state != "": ride.step(dt)
	if flies() and trip():
		_eta -= dt
		eta = maxf(0.0, eta - dt)
		if _eta <= 0.0:
			_eta = 1.0
			var now := _time()
			eta = now if absf(now - eta) > 20.0 else lerpf(eta, now, 0.3)

func marks() -> Array:
	if shift.is_empty() or c.view.body != Station.body() or c.player.veh != "": return []
	var s: Dictionary = c.ents.ships.get(shift.ship, {})
	if s.is_empty() or not s.get("stored", false): return []
	var at: Vector3 = c.view.loc([293.0, 69.0, 256.0])
	return [{"name": "Way to your taxi", "at": at, "dist": at.distance_to(c.player.l), "color": Kit.WARM, "main": true}]
