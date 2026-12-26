class_name Plumes
extends MultiMeshInstance3D
## Smoke over volcanoes, steam over hot springs and spray under waterfalls. The generator knows where they are (GlobeWorld.plumes),
## so they also show from far away. A few large puffs each, never more than the level allows.

const PUFFS := [10, 12, 14, 18] ## per graphics level, for each place
const MOST := [4, 6, 8, 10] ## places at once
const FAR := [2600.0, 900.0, 420.0] ## volcano, spring, waterfall: how far each kind shows
var on := true
var _next := 0.0
var _at := Vector3(1e9, 0, 0)
var _body := -2
var _spots := []

func _ready() -> void:
	add_to_group("quality")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/plume.gdshader")
	m.render_priority = 5
	material_override = m
	custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6) # moved by the shader
	apply_quality()

func apply_quality() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = PUFFS[Quality.level] * MOST[Quality.level]
	multimesh.visible_instance_count = 0
	_next = 0.0

func follow(v: View, pl: Dictionary, eye: Vector3, outer: bool, light: Vector3, dt: float) -> void:
	if not on or outer or v.bend_t > 0.0 or v.underwater:
		visible = false
		return
	_next -= dt
	var here_ := Vector3(v.ox + eye.x, 0, v.oz + eye.z)
	if _next <= 0.0 or v.body != _body or here_.distance_squared_to(_at) > 10000.0:
		_next = 20.0
		_at = here_
		_body = v.body
		_find(v, pl)
	visible = not _spots.is_empty()
	if not visible: return
	# the frame of the view moves now and then: the places are kept in blocks
	position = Vector3(-v.ox, 0, -v.oz)
	material_override.set_shader_parameter("light", light)

func _find(v: View, pl: Dictionary) -> void:
	var raw: PackedFloat32Array = v.here().plumes(_at.x, _at.z, FAR[0])
	_spots.clear()
	for i in range(0, raw.size(), 5):
		var x := _at.x + Space.wrap_dx(pl, raw[i + 1] - _at.x)
		var d := Vector2(x - _at.x, raw[i + 3] - _at.z).length()
		if d < FAR[int(raw[i])]: _spots.append([d * (0.3 if raw[i] == 0.0 else 1.0), int(raw[i]), Vector3(x, raw[i + 2], raw[i + 3]), raw[i + 4]])
	_spots.sort_custom(func(a, b): return a[0] < b[0])
	_spots.resize(mini(_spots.size(), MOST[Quality.level]))
	var n := 0
	for s in _spots:
		for k in PUFFS[Quality.level]:
			multimesh.set_instance_transform(n, Transform3D(Basis(), s[2]))
			multimesh.set_instance_color(n, Color(s[1] / 4.0, clampf(s[3] / 64.0, 0.02, 1.0), float(k) / PUFFS[Quality.level], fposmod(k * 0.618 + s[2].x * 0.013, 1.0)))
			n += 1
	multimesh.visible_instance_count = n
