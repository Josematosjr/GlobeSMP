class_name Dining
## The plate and the fork of somebody who takes a serving from a dish. "dish:lasagna" stands for both wherever the game
## asks what a hand holds: the fork goes into the right hand, the plate into the left. When the bites are: meal.gd.

const PRE := "dish:"
const SCALE := 0.62 ## of a plate in the hand compared to one on the table

static var _meshes := {}
static var _look: StandardMaterial3D

static func is_dish(id: String) -> bool: return id.begins_with(PRE)
static func of(id: String) -> String: return id.trim_prefix(PRE)

## The shape of a block in its own size, around the middle of its floor.
static func mesh(id: String) -> ArrayMesh:
	if _meshes.has(id): return _meshes[id]
	var s := Models.solid(Data.bid(id))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = s.pos
	arr[Mesh.ARRAY_NORMAL] = s.nor
	arr[Mesh.ARRAY_COLOR] = s.col
	var m := ArrayMesh.new()
	if not s.pos.is_empty(): m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_meshes[id] = m
	return m

static func thing(id: String) -> MeshInstance3D:
	if _look == null:
		_look = StandardMaterial3D.new()
		_look.roughness = 0.9
		_look.vertex_color_use_as_albedo = true
		_look.vertex_color_is_srgb = true
	var n := MeshInstance3D.new()
	n.mesh = mesh(id)
	n.material_override = _look
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

## With a bite of the dish on its prongs, the child "bite".
static func fork(dish: String) -> MeshInstance3D:
	var f := thing("table_setting~fork")
	var b := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.085, 0.07, 0.075)
	var look := StandardMaterial3D.new()
	look.albedo_color = Meal.color(dish)
	look.roughness = 0.9
	b.name = "bite"
	b.mesh = box
	b.material_override = look
	b.layers = f.layers
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.position = Vector3(0, 0.49, 0.02)
	b.rotation = Vector3(0.2, 0.3, 0.1)
	f.add_child(b)
	return f

static func clear() -> void:
	_meshes.clear()
	_look = null

class Plate extends Node3D:
	var food: MeshInstance3D
	var dish := ""
	func _init(d: String) -> void:
		dish = d
		add_child(Dining.thing("table_setting~plate"))
		food = Dining.thing(d + "~plate")
		add_child(food)
		scale = Vector3.ONE * Dining.SCALE
	func left(k: float) -> void: food.scale = Vector3(k, lerpf(1.0, k, 0.5), k)
