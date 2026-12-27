class_name Indoors
extends RefCounted
## Being inside: a house somebody built, a ruin somebody found, a cave. The core walks through the air around the eye and counts
## what closes it off (GlobeWorld.room). Weather, wind and haze stay outside, and a room that people made feels like home:
## warmer lamps, a warm edge around the picture, muffled rain, a crackling fire and a few specks in the air.
## Everything that asks "is there a roof?" uses the picture of roofs made here (shaders/roof.gdshaderinc).

const SIDE := 64 ## blocks: the picture of roofs around the player
const CLEAR := 10.0 ## blocks of clean air around somebody who is inside
const WARM := Color("#c98a4b") ## what the panels of the HUD lean towards at home

var inside := 0.0 ## 1 in a closed room or a cave, 0 under the open sky
var home := 0.0 ## 1 in a room that people made
var fire := 0.0 ## how close the nearest fire is, 1 right beside it. Set by part_nature.gd
var _light := Vector2(1, 0) ## daylight and lamplight where the player is, 0 to 1
var _lit := Vector2(1, 0)
var _to := [0.0, 0.0]
var _at := Vector3i(0, -999, 0)
var _old := 0.0
var _roof: ImageTexture
var _roof_at := Vector2i(1 << 30, 0)
var _roof_old := 0.0
var _roof_y := 0
var _body := -9

## What the counted sides mean: [how much it is a room, how much it is a home], 0 to 1.
## deep: 1 far below the ground, where bare rock is a cave and no hut.
static func judge(r: PackedInt32Array, deep: float) -> Array:
	if r.is_empty(): return [0.0, 0.0]
	var closed := 1.0 - smoothstep(0.14, 0.29, float(r[1]) / maxf(1.0, r[0] + r[1])) # an open door or a hole in the roof is fine, a porch is no room
	var built := smoothstep(0.1, 0.35, float(r[2]) / maxf(1.0, r[0])) + 0.1 * minf(r[3], 5.0)
	return [closed, closed * clampf(maxf(built, 0.5 * (1.0 - deep)), 0.0, 1.0)]

## Called by View._weather twice a second and after each step the player takes.
func look(v: View, eye: Vector3, outer: bool, deep: float, dt: float) -> void:
	_old -= dt
	var at := Vector3i(v.ox + floori(eye.x), floori(eye.y), v.oz + floori(eye.z))
	if v.aboard: _to = [1.0, 0.0] # in the room of a ship
	elif outer or v.underwater: _to = [0.0, 0.0]
	elif _old <= 0.0 or at != _at and _old < 1.2:
		_old = 1.5
		_at = at
		_to = judge(v.here().room(at.x, at.y, at.z), deep)
		if _to[1] > 0.0: _light = v.here().light_near(at.x, at.y, at.z)
	if v.body != _body: # another world: nothing of the last one is left
		_body = v.body
		inside = _to[0]
		home = _to[1]
		_roof_old = 0.0
	var step := 1.0 if v.wish else minf(1.0, dt * 2.2)
	inside = lerpf(inside, _to[0], step)
	home = lerpf(home, _to[1], step)
	_lit = _lit.lerp(_light, step)
	_roofs(v, eye, outer, dt)
	var flicker := 1.0 + 0.035 * fire * (sin(v.clock * 9.0) + sin(v.clock * 5.3 + 1.0)) # lamplight breathes a little near a fire
	RenderingServer.global_shader_parameter_set("g_home", home * flicker)

## The soft light on people, animals and the player's own hands, who don't have the light of the blocks around them.
## outdoors: what they get under the sky. The lamps are those of shaders/held.gdshaderinc.
func soft(outdoors: Vector3) -> Vector3:
	return outdoors.lerp(outdoors * _lit.x * _lit.x + Vector3(1.0, 0.76, 0.48) * pow(_lit.y, 1.35) * 0.95 + Vector3(0.13, 0.105, 0.095), home)

## The highest cover of every column around the player. Looked up again after a few steps, and every two seconds for what
## somebody built or broke.
func _roofs(v: View, eye: Vector3, outer: bool, dt: float) -> void:
	var use: bool = not outer and eye.y < 420.0 and v.bend_t <= 0.0
	_roof_old -= dt
	var at := Vector2i(v.ox + floori(eye.x), v.oz + floori(eye.z))
	if use and (_roof_old <= 0.0 or (at - _roof_at).length_squared() > 36 or absf(eye.y - _roof_y) > 12.0):
		_roof_old = 2.0
		_roof_at = at
		_roof_y = int(eye.y)
		var im := Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_R8, v.here().roofs(at.x - SIDE / 2, at.y - SIDE / 2, SIDE, _roof_y))
		if _roof: _roof.update(im)
		else:
			_roof = ImageTexture.create_from_image(im)
			RenderingServer.global_shader_parameter_set("g_roof", _roof)
	RenderingServer.global_shader_parameter_set("g_roof_at", Vector4(_roof_at.x - SIDE / 2 - v.ox, _roof_at.y - SIDE / 2 - v.oz, 1.0 / SIDE, float(use)))
