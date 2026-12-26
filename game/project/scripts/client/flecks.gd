class_name Flecks
extends MultiMeshInstance3D
## One pool of small flat pictures: falling leaves, rings on water, bubbles, footprints, sparks, puffs, drops, twinkles.
## Like Bits, the shader does all the movement: one draw call, and the processor only starts them.

const MOST := [160, 320, 520, 760] ## per graphics level
enum {LEAF, RING, BUBBLE, PRINT, SPARK, PUFF, DROP, STAR}
const LIFE := [9.0, 1.1, 3.0, 14.0, 0.8, 1.2, 2.0, 0.6] ## of each kind, when nothing else is said
var view: View
var on := true ## the setting for small things in the air. Steps, sparks and water come from what somebody does and stay.
var _turn := 0
var _base := [0.0, 0.0, 0.0] ## where the pool stands in blocks, so a moving view does not move them
var _until := -1.0 ## the last of them is gone then
var _prints := {} ## block they are on -> their numbers in the pool

func _ready() -> void:
	add_to_group("quality")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flecks.gdshader")
	material_override = m
	custom_aabb = AABB(Vector3.ONE * -1e6, Vector3.ONE * 2e6) # moved by the shader
	apply_quality()

func apply_quality() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = QuadMesh.new()
	multimesh.instance_count = MOST[Quality.level]
	for i in multimesh.instance_count: _hide(i)
	_turn = 0
	_until = -1.0
	_prints.clear()
	visible = false

func _hide(i: int) -> void: multimesh.set_instance_transform(i, Transform3D(Vector3.ZERO, Vector3(0, 0, 0.01), Vector3(-99, 0, 0), Vector3.ZERO))

## at: in the frame of the view. low: the ground under a leaf, the surface above a bubble, how hard a spark is pulled down.
## bright: 1 for what glows, light(at) for the rest. wait: seconds until it starts.
func add(kind: int, at: Vector3, col: Color, bright: float, size: float, low := 0.0, speed := Vector3.ZERO, turn := 0.0, life := 0.0, wait := 0.0) -> void:
	var now := view.clock
	var far := absf(position.x) + absf(position.z) > 3000.0 # numbers this large would make them shake
	if now > _until or far:
		if far: for i in multimesh.instance_count: _hide(i)
		_base = view.absolute(Vector3.ZERO)
		_until = now
		_prints.clear()
		visible = true
		follow()
	if life <= 0.0: life = LIFE[kind]
	_until = maxf(_until, now + wait + life)
	if kind != SPARK and kind != PUFF: low -= position.y
	var l := col.srgb_to_linear() * bright
	multimesh.set_instance_transform(_turn, Transform3D(speed, Vector3(low, size, life), Vector3(fposmod(now + wait, 3600.0), kind, turn), at - position))
	multimesh.set_instance_color(_turn, Color(l.r, l.g, l.b))
	_turn = (_turn + 1) % multimesh.instance_count

func light(at: Vector3) -> float: return view.bits._light(at)

## form: 0 boot, 1 paw, 2 hoof. yaw: where they walk. cell: the block they step on.
func step_on(cell: Vector3i, at: Vector3, yaw: float, form: int, col: Color, size: float) -> void:
	if not _prints.has(cell):
		if _prints.size() > 200: _prints.clear()
		_prints[cell] = []
	_prints[cell].append([_turn, view.clock])
	add(PRINT, at, col, light(at), size, at.y, Vector3(form, 0, 0), PI - yaw)

## A block changed: the footprints on it are gone.
func gone(cell: Vector3i) -> void:
	if not _prints.has(cell): return
	for q in _prints[cell]: if view.clock - q[1] < LIFE[PRINT] - 0.1 and _turn != q[0]: _hide(q[0])
	_prints.erase(cell)

## Every frame: stay where they were when the view's frame moves.
func follow() -> void:
	if not visible: return
	if view.clock > _until: visible = false
	if view.body < 0: position = Vector3(_base[0] - view.so[0], _base[1] - view.so[1], _base[2] - view.so[2])
	else: position = Vector3(Space.wrap_dx(Data.planets[view.body], _base[0] - view.ox), 0, _base[2] - view.oz)
