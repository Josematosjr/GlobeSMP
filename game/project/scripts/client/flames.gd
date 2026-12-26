class_name Flames
extends MultiMeshInstance3D
## The moving flames on torches, camp fires and fireplaces around the player. One draw call.

const MOST := 48
var _base := [0.0, 0.0, 0.0]
var spots := [] ## [place in blocks, height, sparks per second, smoke per second]

func _init() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flame.gdshader")
	material_override = m
	custom_aabb = AABB(Vector3(-64, -300, -64), Vector3(128, 600, 128))
	visible = false

func show_at(list: Array, base: Array) -> void:
	spots = list.slice(0, MOST)
	_base = base
	var n := 0
	for s in spots:
		multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * s[1]), Vector3(s[0][0] - base[0], s[0][1] - base[1], s[0][2] - base[2])))
		multimesh.set_instance_color(n, Color(fposmod(s[0][0] * 0.37 + s[0][2] * 0.73 + s[0][1] * 0.21, 1.0), s[4], 0))
		n += 1
	multimesh.visible_instance_count = n
	visible = n > 0

func follow(v: View) -> void: if visible: position = v.loc(_base)
