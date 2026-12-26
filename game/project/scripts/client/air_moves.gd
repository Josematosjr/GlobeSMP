class_name AirMoves
## How a body moves in the air: under a wing, on the lines of a canopy, on two flames, in free fall, tumbling and on a
## rope. The avatar (avatar.gd) asks for the pose and does the rest. Angles are in radians, bones are those of Figure.

const TUMBLE := 0.75 ## seconds for one turn
const TOP := Vector3(0, 3.0, 0) ## the middle of a canopy over the middle of the body: it swings from here

## The arms, legs and back of a body. t: seconds, v: speed in the body's own frame, dive: 0 to 1, turned: 0 to 1 through a tumble.
static func pose(anim: int, t: float, v: Vector3, dive: float, turned: float) -> Dictionary:
	var k := sin(t * 1.6)
	match anim:
		Avatar.CHUTE: return _limbs(Vector3(2.75, 0, 0.12), 0.25, Vector3(2.75, 0, -0.12), 0.25, Vector3(0.35 + k * 0.1, 0, 0.07), -0.55, Vector3(0.12 - k * 0.1, 0, -0.07), -0.35, 0.0)
		Avatar.JET: return _limbs(Vector3(-0.15, 0, 0.42 + k * 0.03), 0.45, Vector3(-0.15, 0, -0.42 - k * 0.03), 0.45, Vector3(0.25 + k * 0.04, 0, 0.08), -0.7, Vector3(-0.12, 0, -0.08), -0.3, -0.06)
		Avatar.FALL:
			var shiver := sin(t * 23.0) * 0.035 + sin(t * 31.0) * 0.02
			var side := clampf(v.x / 10.0, -1, 1)
			var wide := _limbs(Vector3(-0.3 + shiver, 0, 1.5 + side * 0.3), 0.0, Vector3(-0.3 - shiver, 0, -1.5 + side * 0.3), 0.0, Vector3(-0.28 - shiver, 0, 0.36), -0.75 + shiver, Vector3(-0.28 + shiver, 0, -0.36), -0.75 - shiver, 0.22)
			var slim := _limbs(Vector3(-0.42, 0, 0.3 + shiver), 0.05, Vector3(-0.42, 0, -0.3 - shiver), 0.05, Vector3(0.02, 0, 0.06), -0.1 + shiver, Vector3(-0.04, 0, -0.06), -0.14 - shiver, 0.0)
			wide[Figure.FORE_R] = Vector3(0.1, 0, 1.0 + shiver) # hands beside the head
			wide[Figure.FORE_L] = Vector3(0.1, 0, -1.0 + shiver)
			for b in wide: wide[b] = wide[b].lerp(slim[b], dive)
			return wide
		Avatar.FLIP:
			var tuck := sin(clampf(turned, 0, 1) * PI)
			return _limbs(Vector3(0.9 * tuck, 0, 1.3 - 1.0 * tuck), 0.5 + 0.9 * tuck, Vector3(0.9 * tuck, 0, -1.3 + 1.0 * tuck), 0.5 + 0.9 * tuck, Vector3(1.9 * tuck, 0, 0.2), -0.6 - 1.4 * tuck, Vector3(1.9 * tuck, 0, -0.2), -0.6 - 1.4 * tuck, -0.5 * tuck)
		Avatar.HOOK: return _limbs(Vector3(2.7, 0, 0.05), 0.1, Vector3(0.5, 0, -0.55 + k * 0.06), 0.7, Vector3(-0.15 + k * 0.08, 0, 0.05), -0.45, Vector3(0.55 - k * 0.08, 0, -0.06), -1.0, 0.05)
	return _limbs(Vector3(1.3, 0, 0.1), 0.55, Vector3(1.3, 0, -0.1), 0.55, Vector3(0.12 + k * 0.05, 0, 0.05), -0.3 - k * 0.06, Vector3(0.04 - k * 0.05, 0, -0.05), -0.18 + k * 0.06, 0.1)

static func _limbs(arm_r: Vector3, fore_r: float, arm_l: Vector3, fore_l: float, leg_r: Vector3, shin_r: float, leg_l: Vector3, shin_l: float, torso: float) -> Dictionary:
	return {Figure.ARM_R: arm_r, Figure.FORE_R: Vector3(fore_r, 0, 0), Figure.ARM_L: arm_l, Figure.FORE_L: Vector3(fore_l, 0, 0), Figure.LEG_R: leg_r, Figure.SHIN_R: Vector3(shin_r, 0, 0),
		Figure.LEG_L: leg_l, Figure.SHIN_L: Vector3(shin_l, 0, 0), Figure.TORSO: Vector3(torso, 0, 0), Figure.HIPS: Vector3.ZERO}

## How far the whole body tips forward, negative is forward.
static func tip(anim: int, v: Vector3, dive: float) -> float:
	var speed := Vector2(v.x, v.z).length()
	match anim:
		Avatar.GLIDE: return clampf(atan2(v.y + 1.5, maxf(speed, 4.0)), -0.7, 0.6) * 0.7 - 1.0
		Avatar.CHUTE: return clampf(v.z / 30.0, -0.2, 0.2)
		Avatar.JET: return -0.06 + clampf(v.z / 20.0, -0.4, 0.4)
		Avatar.FALL, Avatar.FLIP: return lerpf(-1.45 + clampf(v.z / 10.0, -1, 1) * 0.3, -2.55, dive)
		Avatar.HOOK: return clampf(v.z / 26.0, -0.35, 0.2)
	return 0.0

## Capes and hair in the wind: the angle at which they stand off the back.
static func hang(anim: int, t: float, v: Vector3, dive: float) -> float:
	if anim in [Avatar.FALL, Avatar.FLIP]: return lerpf(1.7, 0.12, dive) + sin(t * 17.0) * 0.16 + sin(t * 27.0) * 0.08
	return 0.05 + Vector2(v.x, v.z).length() * 0.13

## What swings under a canopy: pushed by every change of speed and by a wind that never quite rests.
class Sway:
	var a := Vector2.ZERO ## x to the side, y forwards and backwards
	var _v := Vector2.ZERO
	var _last := Vector3.ZERO
	var _t := randf() * 100.0

	func reset(way: Vector3) -> void:
		a = Vector2.ZERO
		_v = Vector2(randf_range(-0.5, 0.5), -0.9) # the jerk of the opening
		_last = way

	func step(dt: float, way: Vector3) -> Vector2:
		_t += dt
		var jolt := (way - _last).limit_length(3.0)
		_last = way
		_v += Vector2(jolt.x, -jolt.z) * 0.13
		_v += (Vector2(sin(_t * 0.83) + 0.6 * sin(_t * 1.7 + 1.0), sin(_t * 0.67 + 2.0) * 0.7) * 0.42 - a * 4.6 - _v * 0.75) * dt
		a = (a + _v * dt).limit_length(0.5)
		return a
