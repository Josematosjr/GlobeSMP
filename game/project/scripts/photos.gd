class_name Photos
extends RefCounted
## What a picture is worth, the same on both sides: the finder shows the stars, the server counts them.

const ZOOM := [1.0, 2.0, 4.0]
const FOV := 60.0 ## of the camera without zoom, whatever the player's own setting is
const FAR := 90.0

## to: from the eye to the middle of it, size: its longest side in blocks. {} when it isn't in the picture, else
## {"stars" 1 to 3, "worth" 0 to 1}.
static func rate(to: Vector3, look: Vector3, size: float, zoom: float) -> Dictionary:
	var far := to.length()
	if far > FAR * maxf(1.0, zoom * 0.7) or far < 0.6: return {}
	var half := deg_to_rad(FOV) / zoom * 0.5
	var off := look.angle_to(to) / half
	var fills := size / (2.0 * far * tan(half)) # share of the height of the picture
	if off > 0.95 or fills < 0.07: return {}
	var worth := clampf(fills / 0.42, 0.0, 1.0) * 0.62 + clampf(1.15 - off, 0.0, 1.0) * 0.38
	if fills > 1.35: worth *= 0.6 # too near, half of it is missing
	return {"stars": 1 + int(worth > 0.52) + int(worth > 0.8), "worth": worth}

static func long(k: Dictionary) -> float: return maxf(float(k.size[1]), float(k.size[2]) * 0.8)

## A built place or a wonder: worth more from a spot where all of it can be seen.
static func place(p: Dictionary, b: int, pos: Array, look: Vector3, zoom: float) -> Dictionary:
	var pl: Dictionary = Data.planets[b]
	var v := Vector2(Space.wrap_dx(pl, p.x - pos[0]), p.z - pos[2])
	var r := maxf(8.0, float(p.r))
	if v.length() > r + 130.0: return {}
	var off := 0.0 if v.length() < r * 0.5 else absf(Vector2(look.x, look.z).angle_to(v)) / (deg_to_rad(FOV) / zoom * 0.8)
	if off > 1.0 or look.y < -0.8: return {}
	var ideal := absf(v.length() - r * 0.9) / (r + 30.0)
	var worth := clampf(1.0 - ideal * 0.8, 0.1, 1.0) * 0.6 + (1.0 - off) * 0.4
	return {"stars": 1 + int(worth > 0.52) + int(worth > 0.82), "worth": worth}
