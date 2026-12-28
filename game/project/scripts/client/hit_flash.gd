class_name HitFlash
extends RefCounted
## How somebody who was hit lights up: white for a moment, then red that lets go in steps. The same for animals, enemies
## and people. Three materials for everybody, laid over whatever they are made of.

const LONG := 0.36 ## seconds
const STEPS := [[0.3, Color(1.0, 0.95, 0.9, 0.85)], [0.13, Color(1.0, 0.1, 0.06, 0.62)], [0.0, Color(1.0, 0.12, 0.08, 0.34)]] ## [from this many seconds left, colour]
static var _made: Array = []

## left: seconds of LONG that are still to come. null once it is over.
static func at(left: float) -> Material:
	if left <= 0.0: return null
	if _made.is_empty():
		for q in STEPS:
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = q[1]
			m.grow = true # just outside of the body, or the two would flicker into each other
			m.grow_amount = 0.012
			_made.append(m)
	for i in STEPS.size(): if left > STEPS[i][0]: return _made[i]
	return _made[-1]
