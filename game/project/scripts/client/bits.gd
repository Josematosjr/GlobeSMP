class_name Bits
extends MultiMeshInstance3D
## One pool of small flat coloured cubes for everything that breaks, lands, splashes or puffs (see STYLE.md).
## The shader does all the movement, so a hundred of them cost one draw call and nothing per frame.

const MOST := [96, 160, 256, 384] ## per graphics level
## speed outwards, speed up, fall, size, life, how much they turn, how far apart they start
const KINDS := {
	"crumb": [2.6, 4.2, 15.0, 0.15, 0.75, 1.0, 0.36], ## a block that breaks
	"chip": [1.5, 2.4, 15.0, 0.08, 0.45, 1.0, 0.1], ## while it is being mined
	"puff": [2.3, 0.9, 0.0, 0.14, 0.5, 0.3, 0.2], ## dust: feet, landing, a block put down
	"bite": [0.8, 1.3, 9.0, 0.03, 0.5, 1.0, 0.05], ## crumbs while somebody eats
	"nibble": [0.38, 0.75, 5.0, 0.008, 0.55, 1.0, 0.07], ## the same right in front of the own eyes
	"splash": [1.8, 5.0, 14.0, 0.13, 0.7, 0.4, 0.3], ## water
	"steam": [0.1, 1.0, 0.0, 0.09, 1.1, 0.3, 0.05], ## above something hot
	"spark": [3.2, 3.0, 5.0, 0.07, 0.5, 1.0, 0.1], ## something good happened
}
var view: View
var _turn := 0
var _base := [0.0, 0.0, 0.0] ## where the pool stands in blocks, so a moving view does not move them
var _last := -99.0

func _ready() -> void:
	add_to_group("quality")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/bits.gdshader")
	material_override = m
	custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6) # moved by the shader
	apply_quality()

func apply_quality() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = BoxMesh.new()
	multimesh.instance_count = MOST[Quality.level]
	for i in multimesh.instance_count: multimesh.set_instance_transform(i, Transform3D(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO))
	_turn = 0
	visible = false

## at: in the frame of the view. floor_y: where they bounce, the ground below when it is left out.
func pop(at: Vector3, col: Color, n := 6, kind := "crumb", floor_y := INF) -> void:
	if view.clock - _last > 3.0 or absf(position.x) + absf(position.z) > 3000.0:
		_base = view.absolute(Vector3.ZERO)
	_last = view.clock
	visible = true
	follow() # now, or the first ones would appear where the view stood before
	at -= position
	var k: Array = KINDS[kind]
	var low := at.y - 0.5 if floor_y == INF else floor_y - position.y
	var bright := _light(at + position)
	var born := fposmod(view.clock, 3600.0)
	for i in n:
		var a := TAU * (i + randf() * 0.7) / n # spread evenly, so few pieces still look like a burst
		var out := Vector3(cos(a), 0, sin(a))
		var speed: Vector3 = out * k[0] * randf_range(0.6, 1.2) + Vector3(0, k[1] * randf_range(0.6, 1.2), 0)
		var size: float = k[3] * (1.35 if i % 3 == 0 else randf_range(0.7, 1.0))
		var from: Vector3 = at + out * k[6] + Vector3(0, randf_range(-1, 1) * k[6], 0)
		var c := (col if i % 3 else col.lightened(0.18)) if i % 3 != 1 else col.darkened(0.14)
		var l := c.srgb_to_linear() * bright
		multimesh.set_instance_transform(_turn, Transform3D(speed, Vector3(minf(low, from.y), size, k[4] * randf_range(0.75, 1.15)), Vector3(born, k[2], randf_range(-1, 1) * k[5]), from))
		multimesh.set_instance_color(_turn, Color(l.r, l.g, l.b))
		_turn = (_turn + 1) % multimesh.instance_count

## How bright it is there: daylight outside, lamps and the glow of caves below.
func _light(at: Vector3) -> float:
	if view.body < 0: return 0.9
	var l: Vector2 = view.here().light_near(int(floorf(at.x)) + view.ox, int(floorf(at.y + 0.3)), int(floorf(at.z)) + view.oz)
	return clampf(maxf(l.x * l.x * lerpf(0.3, 1.0, view.day), pow(l.y, 1.5)), 0.16, 1.0)

## Every frame: stay where they were when the view's frame moves.
func follow() -> void:
	if not visible: return
	if view.clock - _last > 3.0: visible = false
	if view.body < 0: position = Vector3(_base[0] - view.so[0], _base[1] - view.so[1], _base[2] - view.so[2])
	else: position = Vector3(Space.wrap_dx(Data.planets[view.body], _base[0] - view.ox), 0, _base[2] - view.oz)
