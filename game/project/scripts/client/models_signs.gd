extends RefCounted
## Signs people write on, see scripts/signs.gd. The words are not part of the shape: client/part_signs.gd puts them on.

const W := Color(1, 1, 1)
const EDGE := Color(0.74, 0.72, 0.72)
const BRASS := Color("cf9d45")

## Where the words go, in sixteenths: how high the middle is, how far in front of the middle of the block, on the ground and on a wall.
const WORDS := {0: [11.4, 0.92], 1: [8.0, -6.38]}
const WIDE := 13.6 ## room for the words
const HIGH := 7.2

## A board with a frame, two planks inside, from y0 to y0 + 9. z0 and z1 are its faces, both: also drawn from behind.
func _board(m: Models.Maker, y0: float, z0: float, z1: float, both: bool) -> void:
	m.mat = Models.WOOD
	m.tint = 1
	m.bar(-7, y0 + 0.7, z0, 7, y0 + 4.6, z1, Color(0.95, 0.95, 0.95))
	m.bar(-7, y0 + 4.6, z0, 7, y0 + 8.4, z1, W)
	var back := z0 - 0.35 if both else z0
	for y in [y0, y0 + 8.1]: m.block(-7.6, y, back, 7.6, y + 0.9, z1 + 0.35, EDGE, 0.25)
	for x in [-7.6, 6.8]: m.bar(x, y0 + 0.9, back, x + 0.8, y0 + 8.1, z1 + 0.35, EDGE)
	m.tint = 0
	m.mat = Models.PLATE
	for x in [-7.2, 7.2]: for y in [y0 + 0.45, y0 + 8.55]: m.bar(x - 0.22, y - 0.22, back - (0.12 if both else 0.0), x + 0.22, y + 0.22, z1 + 0.47, BRASS)

func sign_post(m: Models.Maker) -> void:
	m.mat = Models.WOOD
	m.tint = 1
	m.block(-0.9, 0, -0.9, 0.9, 6.9, 0.9, EDGE, 0.25)
	_board(m, 6.9, -0.65, 0.65, true)

func sign_post_turned(m: Models.Maker) -> void:
	m.t = Transform3D(Basis(Vector3.UP, PI / 4), Vector3.ZERO)
	sign_post(m)

func sign_wall(m: Models.Maker) -> void: _board(m, 3.5, -8, -6.65, false)
