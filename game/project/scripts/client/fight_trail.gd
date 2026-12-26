class_name FightTrail
extends MeshInstance3D
## The flat streak behind a weapon that strikes, for one person. It remembers where the blade was for a moment.

const KEEP := 0.13 ## seconds
var color := Color.WHITE
var _way: Array = [] ## [tip, further down the blade, age]

func _init() -> void:
	top_level = true
	mesh = ImmediateMesh.new()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	material_override = m
	visible = false

func at(who: Avatar, f: Dictionary, dt: float) -> void:
	var w := FightMoves.wind(f.kind, f.move)
	if f.t < w * 0.5 or f.t > w + 0.14: return fade(dt)
	var held: MeshInstance3D = who.hand.get_child(who.hand.get_child_count() - 1)
	var top: float = held.mesh.get_aabb().end.y
	var x := held.global_transform
	_add(x * Vector3(0, top, 0), x * Vector3(0, top * 0.45, 0), dt)

func _add(tip: Vector3, low: Vector3, dt: float) -> void:
	if _way and (_way[-1][0] as Vector3).distance_to(tip) > 3.0: _way.clear() # they were moved
	_way.append([tip, low, 0.0])
	fade(dt)

func fade(dt: float) -> void:
	for q in _way: q[2] += dt
	while _way and _way[0][2] > KEEP: _way.pop_front()
	var im: ImmediateMesh = mesh
	im.clear_surfaces()
	visible = _way.size() > 1
	if not visible: return
	global_transform = Transform3D.IDENTITY
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _way.size():
		var k: float = 1.0 - _way[i][2] / KEEP
		im.surface_set_color(Color(color.lerp(Color.WHITE, 0.45), ceilf(k * 3.0) / 3.0 * 0.6))
		im.surface_add_vertex(_way[i][0])
		im.surface_add_vertex((_way[i][0] as Vector3).lerp(_way[i][1], k))
	im.surface_end()
