class_name AlienBubble
extends Node3D
## A few words over somebody's head: a white bubble that pops up, overshoots a little, and shrinks away.

static var _mat: ShaderMaterial
static var _quad: QuadMesh
static func clear() -> void:
	_mat = null
	_quad = null

var _age := 0.0
var _long := 3.0
var _done: Callable
var words := Label3D.new()
var back := MeshInstance3D.new()

func show_text(text: String, sec: float, done: Callable) -> void:
	_long = sec
	_done = done
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://shaders/bubble.gdshader")
		_mat.render_priority = 20
		_quad = QuadMesh.new()
	words.text = text
	words.font_size = 40
	words.outline_size = 0
	words.pixel_size = 0.0042
	words.width = 520
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.modulate = Color("#2a2636")
	words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	words.render_priority = 21
	words.outline_render_priority = 21
	add_child(words)
	var f := words.font if words.font else ThemeDB.fallback_font
	var s := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, 520, 40) * 0.0042 + Vector2(0.3, 0.2)
	back.mesh = _quad
	back.material_override = _mat
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	back.set_instance_shader_parameter("size", s + Vector2(0, 0.16))
	back.custom_aabb = AABB(Vector3(-1.5, -1, -1.5), Vector3(3, 2, 3))
	add_child(back)
	position.y = 2.25 + s.y * 0.5
	scale = Vector3.ONE * 0.01

func _process(dt: float) -> void:
	_age += dt
	var k := minf(1.0, _age / 0.24)
	var s := 1.0 + 2.7 * pow(k - 1.0, 3.0) + 1.7 * pow(k - 1.0, 2.0)
	if _age > _long: s = 1.0 - (_age - _long) / 0.14
	if s <= 0.0 and _age > _long:
		_done.call()
		queue_free()
		return
	scale = Vector3.ONE * maxf(0.01, s)
