class_name Chase
extends RefCounted
## The camera of every craft: behind it with a little weight, or in the seat. Holding a mouse button and dragging
## looks around; the view goes back by itself afterwards.

var p
var q := Quaternion.IDENTITY ## smoothed direction of the craft
var look := Vector2.ZERO ## turned right and up by the player
var idle := 9.0
var sway := Vector3.ZERO ## the pilot's head or the camera, pushed by the ship
var far := 1.0

func dragging() -> bool: return p.c.playing() and (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))

func reset() -> void:
	q = p.q
	look = Vector2.ZERO
	sway = Vector3.ZERO
	idle = 9.0
	far = 1.0

func turn(b: Basis) -> void: q = Quaternion((b * Basis(q)).orthonormalized()) ## the frame changed

func drag(rel: Vector2, k: float) -> void:
	look.x -= rel.x * k * 1.3
	look.y = clampf(look.y - rel.y * k * 1.3 * p.c.opt.invert, -1.25, 1.0)
	idle = 0.0
	if p.third == 0: look = Vector2(clampf(look.x, -2.4, 2.4), clampf(look.y, -0.8, 0.9))
	else: look.x = wrapf(look.x, -PI, PI)

## steer: rad/s, push: felt acceleration -1..1, hold: keep the view where the player put it.
func step(dt: float, spec: Dictionary, rates: Vector3, push: float, boost: float, hold: bool, tilt: float) -> Transform3D:
	idle += dt
	if not dragging() and idle > 1.2 and not hold: look = look.lerp(Vector2.ZERO, 1.0 - exp(-2.6 * dt))
	var ship := Basis(p.q)
	var around := Basis(Vector3.UP, look.x) * Basis(Vector3.RIGHT, look.y)
	if p.third == 0:
		sway = sway.lerp(Vector3(rates.y * 0.05, -rates.x * 0.04, push * 0.1 + boost * 0.04), 1.0 - exp(-5 * dt))
		q = p.q
		return Transform3D(ship * around, p.l + ship * (spec.eye + sway))
	# behind: follows with a small delay and takes only part of the bank
	var goal := Quaternion((ship * Basis(Vector3.BACK, -p.roll * 0.62)).orthonormalized())
	q = q.slerp(goal, 1.0 - exp(-5.0 * dt)).normalized()
	far = lerpf(far, 1.0 + push * 0.13 + boost * 0.1, 1.0 - exp(-3.0 * dt))
	sway = sway.lerp(Vector3(rates.y * 0.5, 0, 0), 1.0 - exp(-3 * dt))
	var b := Basis(q) * around * Basis(Vector3.RIGHT, tilt)
	var back: float = spec.cam * far
	var o: Vector3 = p.l + ship.y * spec.high * 0.5
	var arm: Vector3 = b.z * back + b.y * back * 0.17 + b.x * sway.x * back * 0.06
	if p.view.body >= 0 and p.l.y < 262:
		var n := arm.length()
		var hit: Dictionary = p.world().raycast(p.view.ox, p.view.oz, o, arm / n, n + 0.6, false)
		if hit.has("dist"): arm *= clampf((hit.dist - 0.6) / n, 0.08, 1.0)
	return Transform3D(b, o + arm)
