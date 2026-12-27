class_name BowRig
extends Node3D
## A bow with a string that can be pulled and an arrow on it. It shoots towards -z, the fist is at the origin.

var _string := MeshInstance3D.new()
var _arrow: MeshInstance3D
var _ends: Array = []
var _was := -1.0
var _on := false
var arrow_id := "arrow"
var mark := 1 ## layers it is drawn on
var size := 1.0

func take(id: String, scale_: float) -> void:
	var t := ToolArt.get_tool(id)
	var m := MeshInstance3D.new()
	m.mesh = t[0]
	m.material_override = t[1]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.layers = mark
	scale = Vector3.ONE * scale_
	add_child(m)
	_ends = ArmArt.bow_ends(id)
	_string.mesh = ImmediateMesh.new()
	_string.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_string.layers = mark
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("#f4efe2")
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_string.material_override = mat
	add_child(_string)
	load_arrow(arrow_id)
	pull(0.0, false)

func load_arrow_if(id: String) -> void: if id and id != arrow_id: load_arrow(id)
func load_arrow(id: String) -> void:
	arrow_id = id
	if _arrow: _arrow.queue_free()
	_arrow = Avatar.held_mesh(id, 0.26)
	_arrow.layers = mark
	_arrow.rotation = Vector3(-PI * 0.5, 0, 0)
	_arrow.visible = false
	add_child(_arrow)

## k: how far, 0 to 1. on: an arrow lies on the string.
func pull(k: float, on: bool) -> void:
	k = 1.0 - pow(1.0 - k, 1.6)
	_arrow.visible = on
	if absf(k - _was) < 0.004 and on == _on: return
	_was = k
	_on = on
	var nock := Vector3(0, 0, _ends[0].z + _ends[2] * k)
	_arrow.position = Vector3(0, 0, nock.z - 11.6 * ToolArt.DOT)
	var im: ImmediateMesh = _string.mesh
	im.clear_surfaces()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.009
	for e in 2:
		for side in [Vector3(w, 0, 0), Vector3(0, 0, w)]:
			for v in [_ends[e] - side, _ends[e] + side, nock + side, _ends[e] - side, nock + side, nock - side]: im.surface_add_vertex(v)
	im.surface_end()
