extends ClientPart
## A taxi of Meridian on the player's side. The player sits at the controls as far as the server knows, but the driver
## flies: this part tells the ship's autopilot what to do, and the keys and the mouse of the player only look around, see
## Flight.guest. Choosing where to go is in ride_screen.gd, the server's half in server/part_ride.gd.

var now := {} ## what the server says: {} or {"to": a stop, "pay", "state", "ship", "who", "npc"}
var calling := false ## asked for, no answer yet
var enough := false ## the player wants out before they are there
var _t := 0.0
var _wait := 0.0

func reset() -> void:
	now = {}
	enough = false
	if c.player: c.player.flight.guest = false

func msg(kind: String, d: Variant) -> bool:
	if kind != "ride": return false
	now = d
	if calling and state() != "":
		calling = false
		c.sfx.play("chime", -6, 1.1)
		if c.ui.name_ in ["work", "map", "players"]: c.ui.close() # what they want to see now is the taxi
	c.part("jobs")._fresh()
	return true

func state() -> String: return now.get("state", "")
## Does the player sit in a taxi that somebody of Meridian flies?
func guest() -> bool: return now.get("npc", false) and c.player.veh != "" and c.player.veh == now.get("ship", "") and c.player.pilot
func to() -> Dictionary: return now.get("to", {})

# ------------------------------------------------------------------ calling one
## Where the ride begins. On the way that is where it began.
func from() -> Dictionary:
	if guest() and now.has("from"): return now.from
	if c.view.body >= 0: return {"b": c.view.body, "x": c.player.pos()[0], "z": c.player.pos()[2]}
	var pl := Space.nearest(c.player.pos())
	return {"b": pl.index, "x": 0.0, "z": pl.depth * 0.5}
func spot(called: String, b: int, at: Array) -> Dictionary: return Jobs.station().merged({"name": called}, true) if Data.planets[b].kind == "station" else {"place": "", "name": called, "b": b, "x": float(at[0]), "z": float(at[2])}
func fare(to_: Dictionary) -> int: return int(Jobs.fare(Jobs.of("taxi"), from(), to_))
## About how long the ride takes, in seconds. Measured, a driver doesn't dawdle.
func time(to_: Dictionary) -> float: return 25.0 + Jobs.away(from(), to_) / 1200.0 if int(from().b) == int(to_.b) else 80.0
## Why the player can't have a taxi right now, or "".
func cant() -> String:
	if not c.part("jobs").shift.is_empty(): return "You are on a shift yourself."
	if guest(): return ""
	if c.view.body < 0 or c.player.veh != "": return "Get out of your ship first, on a world or at the station."
	return ""
func call_to(id: String) -> void:
	calling = state() == ""
	Net.act("jobs_hail", [id])
	if not calling: c.ui.close()

## A click on the map: what is offered there, or {}. `mark` is what stands under the pointer, see MapView._marks.
func on_map(b: int, x: float, z: float, mark: Dictionary) -> Dictionary:
	var pl: Dictionary = Data.planets[b]
	if cant() != "" or state() not in ["", "ride"] or pl.kind == "belt" or z < 40.0 or z > pl.depth - 40.0: return {}
	var q := {"id": "at:%d:%d:%d" % [b, int(x), int(z)], "name": "Here", "to": spot("Here", b, [x, 0.0, z])}
	if pl.kind == "station": q = {"id": "station", "name": "Meridian Station", "to": Jobs.station()}
	elif mark.has("ride"): q = {"id": mark.ride, "name": mark.name, "to": spot(mark.name, b, [mark.x, 0.0, mark.z])}
	elif not mark.is_empty(): q = {"id": "at:%d:%d:%d" % [b, int(mark.x), int(mark.z)], "name": mark.name, "to": spot(mark.name, b, [mark.x, 0.0, mark.z])}
	q.cost = maxi(0, fare(q.to) - (int(now.get("pay", 0)) if state() == "ride" else 0))
	return q

func step(dt: float) -> void:
	var f: Flight = c.player.flight
	var g: bool = guest()
	if g != f.guest:
		f.guest = g
		enough = false
		_t = 0.0
		_wait = 0.0
	if g: _drive(f, dt)

func _drive(f: Flight, dt: float) -> void:
	var p: Player = c.player
	_wait -= dt
	match f.mode:
		Flight.GROUND:
			_t += dt
			if enough or state() == "there":
				if _t > 1.2 and _wait <= 0.0:
					_wait = 2.0
					p.step_out()
			elif _t > 2.2 and state() == "ride" and _wait <= 0.0:
				_wait = 2.0
				f.undock()
		Flight.FLY:
			_t = 0.0
			if _wait > 0.0 or to().is_empty(): return
			if f.auto.on and not (to().place == "station" and p.view.body == Station.body()): return
			if enough:
				if p.view.body >= 0: _down(f)
			elif to().place == "station":
				if p.view.body == Station.body(): _down(f)
				else: f.auto.go(Data.planets[Station.body()].id)
			elif p.view.body == int(to().b) and f.auto.home_far(Autopilot.JOB) < 150.0: _down(f)
			else: f.auto.go(Autopilot.JOB)
		_: _t = 0.0

func _down(f: Flight) -> void:
	_wait = 2.5
	if f.auto.on: f.auto.stop()
	f.land()

## F on the way: land here and get out.
func stop() -> void:
	var f: Flight = c.player.flight
	if f.mode == Flight.GROUND: return c.player.step_out()
	if c.player.view.body < 0: return c.ui.tip("Not out here. You can get out over a world or at the station.")
	if enough: return
	enough = true
	Net.act("ride_out", [])
	c.ui.tip("Your driver looks for a place to land.")
	if f.mode == Flight.FLY: f.auto.stop()

## Where the autopilot flies, see part_jobs.gd.
func goal() -> Dictionary:
	var st := to()
	return {} if st.is_empty() or st.place == "station" else {"b": int(st.b), "pos": st.get("at", [st.x, 90.0, st.z]), "name": st.name}
