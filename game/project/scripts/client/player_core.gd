class_name PlayerCore
extends Node3D
## What every part of the local player shares: where it is, what it looks at, what it holds, what it is in.
## The player is one object written in layers: PlayerCore > PlayerWalk > PlayerDrive > PlayerHold > PlayerHands > Player.

const GRAVITY := 27.0

var c ## the client
var view: View
var l := Vector3.ZERO ## feet, in the view's frame
var vel := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var ground := false
var fly := false
var can_fly := false
var in_water := false
var head_wet := false
var peak := 0.0
var slot := 0
var third := 0 ## 0 eyes, 1 behind, 2 in front
var veh := "" ## ship id
var pilot := false
var seq := 0
var stepped := 0.0
var bob := 0.0
var tap_w := 0.0
var tap_space := 0.0
var sprinting := false
var sit := {} ## the seat under this player, {"yaw"}: no walking until part_home.gd lets go
var avatar: Avatar
var body_yaw := 0.0 ## where the body points; yaw is where the eyes look
var swings := 0 ## counts arm swings, so others see them
var meal := 0.0 ## seconds into eating what is in the hand, 0 when not eating
var dish := "" ## the dish on a table that the serving comes from, or "" when the hand holds the food
var dish_at := Vector3i.ZERO
var served := false ## somebody brought this plate to the table, see part_dine.gd
var dish_until := 0.0 ## the plate stays in the hands for a moment after a serving
var shoulder := 0.0 ## 0 to 1: how far the camera is over the shoulder, for fighting in third person
var sent := 0.0
var news := 0.066 ## seconds between two messages of where the player is: the server says how often
var shake := 0.0
var fov_now := 75.0
var smooth_y := 0.0
var pos_ok := false
var fight ## part_combat.gd: stance, guard, aiming
var pace := 1.0 ## how fast they can walk with what they do: behind a shield, aiming, stunned
var zoom := 1.0 ## the view is this many times closer: aiming (part_combat.gd) and the camera (part_photo.gd)
var slip := 0.0 ## seconds in which a push carries them on
var _rush := Vector3.ZERO ## a lunge or a dodge: this speed for so long
var _rush_t := 0.0

## Walking around in the room of a ship, see deck.gd. The ship flies on meanwhile: yaw, pitch, q and speed are the ship's.
var bench := -1 ## the seat they sit in there, see Deck.seats
var on_deck := false
var deck := Vector3.ZERO ## the feet, in the ship's own metres
var head := Vector2.ZERO ## yaw and pitch of the eyes in there

## Vehicle state lives here because the camera, the display and the network all read it.
var q := Quaternion.IDENTITY ## vehicle attitude in the current frame
var speed := 0.0
var roll := 0.0
var cruise := false
var landing := -1.0
var bank := 0.0
var drive_yaw := 0.0

func world() -> GlobeWorld: return view.here()

func planet() -> Dictionary: return Data.planets[view.body] if view.body >= 0 else {}

func pos() -> Array: return view.absolute(l)

func eye() -> Vector3:
	var e := l + Vector3(0, Game.EYE - low(), 0)
	return e + Basis(Vector3.UP, sit.yaw) * Vector3(0, 0, Avatar.REST[sit.pose].eye.y) if sit.get("pose", Avatar.SIT) in Avatar.REST else e # who leans back has the head further back

## How much lower the eyes are than of somebody who stands.
func low() -> float: return Avatar.REST.get(sit.get("pose"), {"eye": Vector2(0.36, 0)}).eye.x if not sit.is_empty() else (0.2 if crouching() else 0.0)

func crouching() -> bool: return veh == "" and not fly and Controls.down(KEY_SHIFT) > 0 and c.playing()

func look() -> Vector3: return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))

func rush(way: Vector3, fast: float, sec: float) -> void:
	_rush = Vector3(way.x, 0, way.z).normalized() * fast
	_rush_t = sec

func held() -> Dictionary:
	var s = c.inv[slot] if c.inv.size() > slot else null
	return Data.item(s[0]) if s else {}

## What the hands show: the thing in the slot, or fork and plate, see dining.gd.
func in_hand() -> String:
	if dish != "" and (meal > 0.0 or c.now < dish_until): return Dining.PRE + dish
	return c.inv[slot][0] if c.inv.size() > slot and c.inv[slot] else ""

func afoot() -> bool: return veh == "" or on_deck ## the hands are free
func veh_info() -> Dictionary:
	return Refit.vehicle(c.ents.ships[veh]) if veh != "" and c.ents.ships.has(veh) else {}

func place_at(b: int, p: Array) -> void:
	view.set_frame(b, p)
	l = view.loc(p)
	vel = Vector3.ZERO
	peak = l.y
	smooth_y = 0.0
	pos_ok = true

## How far a key, or the same button of a controller, is pressed: 0 to 1.
func down(k: Key) -> float: return Controls.down(k) if c.playing() and not on_deck else 0.0

func send() -> void:
	var p := pos()
	if view.body >= 0 and not Space.flat(planet()): p[0] = fposmod(p[0], planet().width)
	var a := [seq, view.body, p[0], p[1], p[2], head.x if on_deck else yaw, head.y if on_deck else pitch, anim(), slot]
	a.append(attitude() if veh != "" else [])
	a.append_array([body_yaw, swings, meal > 0.0, fight.wire() if fight else 0])
	if on_deck: a.append([deck.x, deck.y, deck.z])
	Net.send_state(a)

func attitude() -> Array: return [q.x, q.y, q.z, q.w]

func anim() -> int:
	if veh != "": return 4
	if in_water and not ground: return 3
	var h := Vector2(vel.x, vel.z).length()
	return 0 if h < 0.4 else (2 if h > 5.0 else 1)

var flow := Vector3.ZERO ## how the water around the player moves, blocks per second
var flow_t := 0.0

## Water carries whatever floats in it. Looked up a few times a second and smoothed in between.
func current(dt: float, on := true) -> Vector3:
	flow_t -= dt
	if flow_t <= 0:
		flow_t = 0.12
		flow_want = Vector3.ZERO
		var at := l + Vector3(0, 0.5, 0)
		if not liquid(at): at = l - Vector3(0, 0.4, 0) # floating, with the feet right at the surface
		if on and liquid(at): flow_want = world().current(view.ox + int(floor(at.x)), int(floor(at.y)), view.oz + int(floor(at.z)))
	flow = flow.lerp(flow_want if on else Vector3.ZERO, 1.0 - exp(-3 * dt))
	return flow
var flow_want := Vector3.ZERO

func liquid(p: Vector3) -> bool:
	if view.body < 0: return false
	var id := world().get_block(view.ox + int(floor(p.x)), int(floor(p.y)), view.oz + int(floor(p.z)))
	return Data.watery(id)

## Ground or water height straight below.
func surface(p: Vector3) -> float:
	var w := world()
	var hit := w.raycast(view.ox, view.oz, p + Vector3(0, 0.5, 0), Vector3.DOWN, 300.0, true) if p.y < 300 else {}
	if hit.has("y"): return hit.y + 1.0
	if Space.flat(planet()): return -1000.0
	return maxf(w.height_at(view.ox + int(floor(p.x)), view.oz + int(floor(p.z)), p.y) + 1.0, Space.SEA + 1.0 if planet().get("liquid") else 0.0)

func _angles_from(b: Basis) -> void:
	var f := -b.z
	yaw = atan2(-f.x, -f.z)
	pitch = asin(clampf(f.y, -1, 1))
	var r := (Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)).transposed() * b
	roll = atan2(r.x.y, r.x.x)
