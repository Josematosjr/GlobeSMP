class_name Rocks
extends MultiMeshInstance3D
## A thin belt of rocks and old wreckage around the station: only to look at, they fade before a ship reaches them.
## Lives in the station's own frame. One draw call.

const COUNT := [60, 120, 200, 320] ## per graphics level
const MIDDLE := Vector3(256, 100, 256)

func _ready() -> void:
	add_to_group("quality")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/rock.gdshader")
	material_override = m
	visibility_range_end = 16000.0 # not from the ground
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = _rock()
	multimesh.instance_count = COUNT[3]
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in COUNT[3]:
		var a := rng.randf() * TAU + 0.6 * sin(i * 0.9)
		var r := 760.0 + 4200.0 * pow(rng.randf(), 1.4)
		var p := MIDDLE + Vector3(cos(a) * r, (rng.randf() - 0.5) * 420.0 + sin(a * 2.0) * 260.0 - 180.0, sin(a) * r)
		var wreck := rng.randf() < 0.14
		var s := rng.randf_range(6, 16) if wreck else 9.0 + 130.0 * pow(rng.randf(), 5.0) * minf(1.0, r / 2600.0)
		var flat_ := Vector3(1, 0.12, 0.7) if wreck else Vector3(1, rng.randf_range(0.6, 1.0), rng.randf_range(0.6, 1.0))
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(flat_ * s), p))
		var g := rng.randf_range(0.16, 0.34)
		multimesh.set_instance_color(i, Color(0.5, 0.55, 0.62) if wreck else Color(g * 1.08, g, g * 0.92))
		multimesh.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), 0, 0))
	apply_quality()

func apply_quality() -> void: multimesh.visible_instance_count = COUNT[Quality.level]

## A lump of seven boxes, about one block across.
static func _rock() -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 7:
		var b := BoxMesh.new()
		b.size = Vector3(rng.randf_range(0.35, 0.8), rng.randf_range(0.3, 0.7), rng.randf_range(0.35, 0.8)) if i else Vector3(0.75, 0.7, 0.75)
		t.append_from(b, 0, Transform3D(Basis(), Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3)) if i else Vector3.ZERO))
	return t.commit()
