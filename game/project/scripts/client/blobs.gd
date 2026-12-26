class_name Blobs
extends MultiMeshInstance3D
## Soft spots of shade on the ground under people, animals and ships when the sun casts no real shadows (Low).
## Without them everything seems to float. Looked up for a few of them each frame.

const MOST := 24
const FAR := 45.0
var _last := {} ## node -> [height of the ground, frame it was looked up]
var _frame := 0

func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/blob.gdshader")
	material_override = m
	custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0) # they move every frame
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	var p := PlaneMesh.new()
	p.size = Vector2.ONE
	multimesh.mesh = p
	multimesh.instance_count = MOST
	multimesh.visible_instance_count = 0

## who: [node, width] each, their feet at the node's own place.
func step(v: View, who: Array) -> void:
	visible = not v.shadows and v.body >= 0 and v.bend_t <= 0.0
	if not visible: return
	_frame += 1
	var eye := v.cam.position
	var n := 0
	var kept := {}
	for w in who:
		if n >= MOST: break
		var at: Vector3 = w[0].position
		if at.distance_squared_to(eye) > FAR * FAR: continue
		var old: Array = _last.get(w[0], [])
		if old.is_empty() or (_frame + n) % 4 == 0: old = [_ground(v, at)]
		kept[w[0]] = old
		var up: float = at.y - old[0]
		var k := 0.5 * (1.0 - smoothstep(0.0, 7.0, up)) * (1.0 - smoothstep(FAR * 0.7, FAR, at.distance_to(eye))) * (0.35 + 0.65 * v.day)
		if k < 0.02: continue
		multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * w[1] * (1.0 + up * 0.1)), Vector3(at.x, old[0] + 0.03, at.z)))
		multimesh.set_instance_color(n, Color(0, 0, 0, k))
		n += 1
	_last = kept
	multimesh.visible_instance_count = n

## The first solid block below a point, from half a block above the feet.
func _ground(v: View, at: Vector3) -> float:
	var w := v.here()
	var x := v.ox + floori(at.x)
	var z := v.oz + floori(at.z)
	var y := floori(at.y + 0.4)
	for i in 9:
		var id := w.get_block(x, y - i, z)
		if id > 0 and Data.blocks[id].get("solid", true) and not Data.watery(id):
			var top := y - i + Pieces.top(id)
			if top > at.y + 0.1 and Data.blocks[id].shape == "model": continue # they sit in it: the shade is below
			return top
	return -99.0
