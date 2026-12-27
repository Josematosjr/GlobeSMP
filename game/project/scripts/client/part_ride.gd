extends ClientPart
## A taxi of Meridian on the player's side. The player sits at the controls as far as the server knows, but the driver
## flies: this part tells the ship's autopilot what to do, and the keys and the mouse of the player only look around, see
## Flight.guest. Choosing where to go is in ride_screen.gd, the server's half in server/part_ride.gd.

var now := {} ## what the server says: {} or {"to": a stop, "pay", "state", "ship", "who", "npc"}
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
	c.part("jobs")._fresh()
	return true

func state() -> String: return now.get("state", "")
## Does the player sit in a taxi that somebody of Meridian flies?
func guest() -> bool: return now.get("npc", false) and c.player.veh != "" and c.player.veh == now.get("ship", "") and c.player.pilot
func to() -> Dictionary: return now.get("to", {})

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
			if f.auto.on or _wait > 0.0 or to().is_empty(): return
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
