class_name SkyFalls
extends MultiMeshInstance3D
## Waterfalls that leave floating islands and end in the sea of clouds. The generator knows where they are (GlobeWorld.sky_falls),
## so nothing is searched or sent. One draw call for all of them, see skyfall.gdshader.

const MOST := [14, 28, 48, 64] ## per graphics level, the nearest ones
const FAR := 2600.0
var _at := Vector3(1e9, 0, 0)
var _body := -2

func _ready() -> void:
	add_to_group("quality")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/skyfall.gdshader")
	material_override = m
	custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = sheet(4, 9)
	apply_quality()

func apply_quality() -> void:
	multimesh.instance_count = MOST[Quality.level]
	multimesh.visible_instance_count = 0
	_body = -2

## A flat piece one wide to both sides and one long, bent by the shader.
static func sheet(across: int, along: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var ix := PackedInt32Array()
	for j in along + 1: for i in across + 1: v.append(Vector3(2.0 * i / across - 1.0, pow(float(j) / along, 1.6), 0))
	for j in along: for i in across:
		var a := j * (across + 1) + i
		ix.append_array([a, a + 1, a + across + 2, a, a + across + 2, a + across + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

func follow(v: View, pl: Dictionary, eye: Vector3, on: bool, light: Vector3) -> void:
	visible = on and pl.get("floating", false) and eye.y < 3000.0
	if not visible: return
	var here_ := Vector3(v.ox + eye.x, 0, v.oz + eye.z)
	if v.body != _body or here_.distance_squared_to(_at) > 40000.0:
		_at = here_
		_body = v.body
		_find(v, pl)
	position = Vector3(-v.ox, 0, -v.oz) # the frame of the view moves now and then: the places are kept in blocks
	material_override.set_shader_parameter("light", light)

func _find(v: View, pl: Dictionary) -> void:
	var raw: PackedFloat32Array = v.here().sky_falls(_at.x, _at.z, FAR)
	var list := []
	for i in range(0, raw.size(), 7):
		var x := _at.x + Space.wrap_dx(pl, raw[i] - _at.x)
		list.append([Vector2(x - _at.x, raw[i + 2] - _at.z).length_squared(), i, x])
	list.sort_custom(func(a, b): return a[0] < b[0])
	var n := 0
	for s in list.slice(0, multimesh.instance_count):
		var i: int = s[1]
		var out := Vector3(raw[i + 3], 0, raw[i + 4])
		multimesh.set_instance_transform(n, Transform3D(Basis(Vector3.UP.cross(-out), Vector3.UP, -out), Vector3(s[2], raw[i + 1], raw[i + 2])))
		multimesh.set_instance_custom_data(n, Color(raw[i + 5] + 0.4, raw[i + 1] - raw[i + 6] + 4.0, fposmod(raw[i] * 0.137, 1.0), 0.0))
		n += 1
	multimesh.visible_instance_count = n
