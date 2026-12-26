class_name Gusts
extends MultiMeshInstance3D
## Curling white lines of wind around the player, a few at a time, more in a storm. One draw call, moved only by the shader.

const MOST := [4, 8, 12, 16] ## per graphics level, in a storm
const PIECES := [24, 36, 48, 48]
var on := true

func _ready() -> void:
	add_to_group("quality")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/gusts.gdshader")
	material_override = m
	custom_aabb = AABB(Vector3.ONE * -80, Vector3.ONE * 160)
	apply_quality()

func apply_quality() -> void:
	var v := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	var n: int = PIECES[Quality.level]
	for i in n + 1:
		for k in 2:
			v.append(Vector3.ZERO)
			u.append(Vector2(float(i) / n, k))
	for i in n: ix.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = u; arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = mesh
	multimesh.instance_count = MOST[Quality.level]
	for i in multimesh.instance_count:
		multimesh.set_instance_transform(i, Transform3D())
		multimesh.set_instance_custom_data(i, Color(randf(), randf(), randf(), fposmod(i * 0.618034, 1.0)))

func follow(v: View, pl: Dictionary, m: Dictionary, eye: Vector3, outer: bool) -> void:
	var wind: float = maxf(v.weather.wind, 0.3) if on and not outer and not v.underwater and v.bend_t <= 0.0 and pl.get("id", "") != "luna" else 0.0
	wind = wind * (1.0 - v.cave) if v.open_sky or v.indoors.inside > 0.3 or v.weather.wind > 0.6 else 0.0 # indoors one sees it through the windows
	visible = wind > 0.05 and eye.y < 420.0
	if not visible: return
	position = eye
	multimesh.visible_instance_count = clampi(roundi(wind * multimesh.instance_count), 1, multimesh.instance_count)
	var c: Color = (m.white as Color).lerp(Color(1, 1, 1), 0.35 * v.day)
	material_override.set_shader_parameter("colour", Vector3(c.r, c.g, c.b))
	material_override.set_shader_parameter("strength", clampf(wind * 1.6, 0.4, 1.2))
	material_override.set_shader_parameter("home", Vector3(fposmod(v.ox + eye.x, 56.0), 0.0, fposmod(v.oz + eye.z, 56.0)))
