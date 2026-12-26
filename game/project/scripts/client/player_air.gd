class_name PlayerAir
extends PlayerCore
## Falling and flying with what is worn on the back: a parachute, a glider or a jetpack. Space in the air opens it.
## The formulas are in gear.gd, how it looks is in gear_view.gd.

var aloft := "" ## "chute", "glider" or "jet" while it is in use
var wing := Vector3.ZERO ## the way of a glider through the air, without sinking and wind
var push := 0.0 ## 0 to 1: how hard the jetpack works
var lean := 0.0 ## how far a glider leans into its turn
var open_t := 0.0 ## seconds since it was opened
var above := 99.0 ## blocks of air under the feet, up to 64, looked up a few times a second
var _above_t := 0.0
var _wind := Vector3.ZERO

func worn() -> Variant: return c.inv[38] if c.inv.size() > 38 else null
func busy_hands() -> bool: return aloft in ["chute", "glider"]

func place_at(b: int, p: Array) -> void:
	super(b, p)
	aloft = ""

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
	if k == "" or fly or aloft == k: return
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
	wing = vel.limit_length(26.0) * 0.9
	if wing.length() < 4.0: wing = Vector3(-sin(yaw), 0, -cos(yaw)) * 4.0
	Net.act("gear_open", [])
	c.sfx.play("swish", 0, 0.55 if k != "jet" else 0.8)

func fold() -> void:
	if aloft == "": return
	if aloft != "jet": c.sfx.play("swish", -6, 0.8)
	aloft = ""
	Net.act("gear_fold", [])

## Under a glider or a parachute.
func _sail(dt: float, g: float, dir: Vector3) -> void:
	open_t += dt
	if aloft == "chute":
		vel = vel.lerp(dir * Gear.CHUTE_SPEED + Vector3.DOWN * Gear.FALL_OPEN * sqrt(g) + _wind, 1.0 - exp(-2.6 * dt))
		lean = lerpf(lean, sin(c.now * 1.6) * 0.08, 1.0 - exp(-3.0 * dt))
		return
	var before := wing
	wing = Gear.glide(wing, yaw, pitch, g, dt)
	vel = wing + Vector3.DOWN * Gear.sink(wing, g) + _wind
	var turn := angle_difference(atan2(-before.x, -before.z), atan2(-wing.x, -wing.z)) / maxf(dt, 0.001)
	lean = lerpf(lean, clampf(turn * 0.42, -0.8, 0.8), 1.0 - exp(-5.0 * dt))

## With a jetpack: it pushes for as long as Space is held.
func _jet(dt: float, g: float, up: float) -> void:
	open_t += dt
	var on := up > 0 and int(worn()[2] if worn() else 0) > 0
	push = lerpf(push, 1.0 if on else 0.0, 1.0 - exp(-12.0 * dt))
	lean = 0.0
	if not on: return
	var k := 1.0 - smoothstep(Gear.CEILING.x, Gear.CEILING.y, above)
	vel.y = move_toward(vel.y, Gear.CLIMB * k - 2.0 * (1.0 - k) + _wind.y, (GRAVITY * g + 22.0) * dt)

## What a fall counts as: with something on the back only the speed matters, not from how high it began.
func _soften(g: float) -> void:
	if aloft != "": peak = l.y + (vel.y * vel.y / (2.0 * GRAVITY * g) if vel.y < 0 else 0.0)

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
