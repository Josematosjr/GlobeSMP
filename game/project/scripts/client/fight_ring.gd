class_name FightRing
extends MeshInstance3D
## The ring that runs over the ground where a hammer comes down.

const LIFE := 0.42
static var _flat: ArrayMesh
var age := 0.0
var wide := 3.0
var mat := ShaderMaterial.new()

static func burst(to: Node, at: Vector3, r: float, color := Color("#ffa23a")) -> void:
	var m := FightRing.new()
	m.wide = r
	m.mat.shader = preload("res://shaders/ring.gdshader")
	m.mat.set_shader_parameter("color", color)
	m.material_override = m.mat
	to.add_child(m)
	m.global_position = at + Vector3(0, 0.08, 0)
	m._process(0.0)

func _init() -> void:
	if _flat == null:
		var q := PlaneMesh.new()
		q.size = Vector2(2, 2)
		_flat = ArrayMesh.new()
		_flat.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q.get_mesh_arrays())
	mesh = _flat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _process(dt: float) -> void:
	age += dt
	if age > LIFE: return queue_free()
	var k := 1.0 - pow(1.0 - age / LIFE, 2.0)
	scale = Vector3(wide * k, 1.0, wide * k) + Vector3(0.1, 0, 0.1)
	mat.set_shader_parameter("k", age / LIFE)
