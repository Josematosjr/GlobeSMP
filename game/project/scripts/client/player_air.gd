class_name PlayerAir
extends PlayerCore
## In the air: free fall, what is worn on the back (a parachute, a glider or a jetpack; Space in the air opens it) and the
## rope of a grappling hook. Each has its own way to move. The formulas are in gear.gd, poses in air_moves.gd, how gear
## looks in gear_view.gd, wind and trails in air_fx.gd.

var aloft := "" ## "chute", "glider", "jet" or "hook" while it is in use
var wing := Vector3.ZERO ## the way of a glider through the air, without sinking and wind
var push := 0.0 ## 0 to 1: how hard the jetpack works
var lean := 0.0 ## how far a glider leans into its turn
var open_t := 0.0 ## seconds since it was opened
var above := 99.0 ## blocks of air under the feet, up to 64, looked up a few times a second
var falls := false ## in free fall
var falls_t := 0.0
var dive := 0.0 ## 0 lying on the air, 1 head first
var tumble := 0.0 ## seconds left of a flip
var tumble_way := Vector2.ZERO ## x head over heels, y over the side
var heat := 0.0 ## of the jetpack, 0 to 1
var hot := false ## too hot: it only hovers
var recoil := Vector2.ZERO ## the view is thrown back by a push: how far, how fast
var sway := AirMoves.Sway.new() ## how they swing under a canopy
var rope := [] ## where the hook holds on, on the planet
var rope_t := 0.0 ## seconds since it was thrown
var _over := Vector3.ZERO ## over an edge: this way, for so long, although the wall is still before them
var _over_t := 0.0
var _burns := false
var _above_t := 0.0
var _wind := Vector3.ZERO

func worn() -> Variant: return c.inv[38] if c.inv.size() > 38 else null
func busy_hands() -> bool: return aloft in ["chute", "glider"]

func place_at(b: int, p: Array) -> void:
	super(b, p)
	aloft = ""
	falls = false
	_over_t = 0.0
	rope = []

## Before every step on foot or in the air.
func _air(dt: float) -> void:
	_look_down(dt)
	tumble = maxf(0.0, tumble - dt)
	_over_t = maxf(0.0, _over_t - dt) if not ground else 0.0
	if _over_t > 0.0: vel = Vector3(_over.x, vel.y, _over.z)
	recoil.y += (-recoil.x * 170.0 - recoil.y * 17.0) * dt
	recoil.x += recoil.y * dt
	if aloft != "jet":
		var h := Gear.heat(heat, hot, false, dt)
		heat = h[0]
		hot = h[1]
		push = 0.0
	if falls and (ground or in_water or fly or aloft not in ["", "jet"] or push > 0.1 or vel.y > -9.0): falls = false
	if not falls:
		tumble = 0.0
		dive = 0.0
		if aloft in ["", "jet"]: lean = lerpf(lean, 0.0, 1.0 - exp(-5.0 * dt))

func _look_down(dt: float) -> void:
	if ground:
		above = 0.0
		_above_t = 0.0
		return
	_above_t -= dt
	if _above_t > 0: return
	_above_t = 0.15
	var hit := world().raycast(view.ox, view.oz, l + Vector3(0, 0.3, 0), Vector3.DOWN, 64.0, true)
	above = maxf(0.0, l.y - float(hit.y) - 1.0) if hit.has("y") else 64.0
	_wind = Vector3.ZERO
	if aloft != "": for q in c.parts: _wind += q.wind(l)

## Space, pressed again in the air.
func _open() -> void:
	var s = worn()
	var k := Gear.kind_of(s)
	if fly or aloft in [k, "hook"] and aloft != "": return
	if k == "":
		if falls and tumble <= 0.0: _flip()
		return
	if not Gear.ready(s, planet()):
		if k == "jet": c.ui.tip("Your jetpack is empty. Put a fuel cell in your bag.")
		elif planet().kind != "station": c.ui.tip("There is no air here to carry it.")
		return
	_above_t = 0.0
	_look_down(0.0)
	if k == "chute" and (above < 5.0 or vel.y > -3.0): return # a hop is not worth a parachute
	if k == "glider" and above < 3.0: return
	aloft = k
	open_t = 0.0
	push = 0.0
	sway.reset(vel)
	wing = vel.limit_length(26.0) * 0.9
	if wing.length() < 4.0: wing = Vector3(-sin(yaw), 0, -cos(yaw)) * 4.0
	Net.act("gear_open", [])
	c.sfx.play("swish", 0, 0.55 if k != "jet" else 0.8)

func fold() -> void:
	if aloft == "": return
	if aloft != "jet": c.sfx.play("swish", -6, 0.8)
	var was := aloft
	aloft = ""
	rope = []
	if was == "hook": return
	Net.act("gear_fold", [])

## Nothing open and a long way down: the body itself is the wing. True: it moves by the rules of free fall.
func _fall_free(dt: float, g: float, ahead: float, dir: Vector3, wide: bool, burn: bool) -> bool:
	if aloft == "jet" and burn: return false
	if not falls:
		if vel.y > -Gear.FREE_FROM or above < Gear.FREE_ROOM or not Gear.airy(planet()) or push > 0.1: return false
		falls = true
		falls_t = 0.0
	falls_t += dt
	dive = lerpf(dive, Gear.diving(pitch, ahead), 1.0 - exp(-3.2 * dt))
	vel = Gear.fall(vel, dir, dive, wide, smoothstep(0.0, Gear.GRIP, falls_t), GRAVITY * g, dt)
	lean = lerpf(lean, clampf(-vel.rotated(Vector3.UP, -yaw).x * 0.06, -0.6, 0.6), 1.0 - exp(-4.0 * dt))
	return true

## A tumble for the fun of it: over the side they steer to, or head over heels.
func _flip() -> void:
	tumble = AirMoves.TUMBLE
	var v := vel.rotated(Vector3.UP, -yaw)
	tumble_way = Vector2(0, signf(v.x)) if absf(v.x) > maxf(2.0, absf(v.z)) else Vector2(1.0 if v.z > 1.0 else -1.0, 0)
	c.sfx.play("swish", -3, 0.6)

## Under a glider or a parachute.
func _sail(dt: float, g: float, dir: Vector3) -> void:
	open_t += dt
	if aloft == "chute":
		# the lines run out first, then the cloth grabs the air; close to the ground it flares by itself
		var down := lerpf(Gear.FALL_OPEN, Gear.LAND, smoothstep(5.0, 1.0, above)) * sqrt(g)
		vel = vel.lerp(dir * Gear.CHUTE_SPEED + Vector3.DOWN * down + _wind, 1.0 - exp(-lerpf(1.0, 4.4, smoothstep(0.1, 0.5, open_t)) * dt))
		lean = sway.step(dt, vel.rotated(Vector3.UP, -yaw)).x
		return
	var before := wing
	wing = Gear.glide(wing, yaw, pitch, g, dt)
	vel = wing + Vector3.DOWN * Gear.sink(wing, g) + _wind
	var turn := angle_difference(atan2(-before.x, -before.z), atan2(-wing.x, -wing.z)) / maxf(dt, 0.001)
	lean = lerpf(lean, clampf(turn * 0.42, -0.8, 0.8), 1.0 - exp(-5.0 * dt))

## With a jetpack: a hard kick, then a strong push for as long as Space is held and it isn't too hot.
func _jet(dt: float, g: float, up: float, dir: Vector3) -> void:
	open_t += dt
	var on := up > 0 and int(worn()[2] if worn() else 0) > 0
	var first := on and not _burns
	_burns = on
	var was := hot
	var h := Gear.heat(heat, hot, on, dt)
	heat = h[0]
	hot = h[1]
	if hot and not was: c.sfx.play("cough", -4)
	push = lerpf(push, (0.4 if hot else 1.0) if on else 0.0, 1.0 - exp(-(16.0 if on else 6.0) * dt))
	if not on: return
	var k := 1.0 - smoothstep(Gear.CEILING.x, Gear.CEILING.y, above)
	if first and not hot and k > 0.3:
		heat = minf(1.0, heat + Gear.KICK_HEAT)
		vel = Vector3(vel.x + dir.x * 2.5, minf(vel.y + Gear.KICK * k, Gear.CLIMB + 2.0), vel.z + dir.z * 2.5)
		recoil.y += 1.5
		shake = maxf(shake, 0.05)
		c.sfx.play("ignite", 0, 1.0)
	var to := Gear.HOVER if hot else Gear.CLIMB * k - 2.0 * (1.0 - k)
	vel.y = move_toward(vel.y, to + _wind.y, (GRAVITY * g + 26.0) * dt)

# ------------------------------------------------------------------ the grappling hook
## Right button with a hook in the hand. True: it holds on to something.
func throw_hook() -> bool:
	if aloft == "hook": return false
	var hit := world().raycast(view.ox, view.oz, eye(), look(), Gear.ROPE, false)
	if not hit.has("x") or not Gear.holds(hit.id):
		c.sfx.play("swish", -4, 1.2)
		return false
	fold()
	aloft = "hook"
	rope = view.absolute(eye() + look() * float(hit.dist))
	rope.append(Vector3i(hit.x, hit.y, hit.z))
	rope_t = 0.0
	open_t = 0.0
	c.sfx.play("swish", 0, 0.9)
	Net.act("hook", [hit.x, hit.y, hit.z, rope[0], rope[1], rope[2]])
	return true

func rope_end() -> Vector3: return view.loc(rope.slice(0, 3)) if rope else l

## On the rope. True: it pulls, and nothing else moves the player.
func _reel(dt: float, dir: Vector3, hop: bool) -> bool:
	var to := rope_end() - l - Vector3(0, 1.25, 0)
	var d := to.length()
	var was := rope_t
	rope_t += dt
	var there := d / Gear.FLIES
	if rope_t < there: return false # the hook still flies
	if was < there: c.sfx.play("clank", 0)
	var cell: Vector3i = rope[3]
	if hop or d > Gear.ROPE + 4.0 or not Gear.holds(world().get_block(cell.x, cell.y, cell.z)):
		if hop: vel.y = maxf(vel.y, 6.5)
		fold()
		return false
	if d < 1.5 and _over_edge(cell): return false
	vel = vel.lerp(to / maxf(d, 0.01) * Gear.PULL_UP * smoothstep(0.1, 2.2, d) + dir * 2.2, 1.0 - exp(-7.0 * dt))
	peak = l.y
	return true

## Arrived below an edge: a last pull carries them on top of it.
func _over_edge(cell: Vector3i) -> bool:
	for y in [cell.y + 1, cell.y + 2]: if Data.fills(maxi(0, world().get_block(cell.x, y, cell.z))): return false
	if l.y > cell.y + 1.0: return false
	var way := view.loc([cell.x + 0.5, cell.y, cell.z + 0.5]) - l
	_over = Vector3(way.x, 0, way.z).normalized() * 3.4
	_over_t = 0.75
	vel = Vector3.UP * sqrt(2.0 * GRAVITY * float(planet().gravity) * maxf(0.4, cell.y + 1.5 - l.y))
	fold()
	return true

## What a fall counts as: with something on the back only the speed matters, not from how high it began.
func _soften(g: float) -> void:
	if aloft in ["chute", "glider", "jet"]: peak = l.y + (vel.y * vel.y / (2.0 * GRAVITY * g) if vel.y < 0 else 0.0)

## A glider that flies into something.
func _bump(hit_x: bool, hit_z: bool, g: float) -> void:
	if aloft != "glider" or not (hit_x or hit_z): return
	var hard := maxf(absf(wing.x) if hit_x else 0.0, absf(wing.z) if hit_z else 0.0)
	if hit_x: wing.x = 0
	if hit_z: wing.z = 0
	if hard < 10.0: return
	c.sfx.play("wood", 2, 0.6)
	shake = minf(0.35, hard * 0.015)
	if hard * hard / (2.0 * GRAVITY * g) > 4.0 and not can_fly: Net.act("fall", [hard * hard / (2.0 * GRAVITY * g)])
	fold()
