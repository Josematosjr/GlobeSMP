class_name FightTrail
extends MeshInstance3D
## The glowing crescent behind a weapon that strikes, for one person. It remembers where the blade was for a moment and
## bends the way between two frames around the hand, so it is round at any frame rate.

const KEEP := 0.17 ## seconds
const BEND := 4 ## pieces between two frames
var color := Color.WHITE
var long := false ## that of a master stays a little longer
var _way: Array = [] ## [hand, way to the tip, age]

static var _mat: ShaderMaterial
static func glow() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://shaders/arc.gdshader")
	return _mat
## Each metal has its light, heavy weapons burn.
static func tint(id: String) -> Color:
	var it := Data.item(id)
	if it.get("arm", "") == "hammer" or it.get("tool", "") == "axe" and not it.has("arm"): return Color("#ffa23a") if not id.begins_with("tungsten") else Color("#c86bff")
	return {"titanium": Color("#28d8ff"), "tungsten": Color("#a86bff"), "iron": Color("#5aa8ff"), "wood": Color("#ffc67a"), "stone": Color("#ffd9a0")}.get(id.get_slice("_", 0), Color("#5aa8ff"))

## Two ends of cloth on the handle, in the same colour as the light. A child of the weapon, measured in dots like it.
static var _cloth: Mesh
static func ribbon(c: Color) -> MeshInstance3D:
	if _cloth == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for b in [[Vector3(0, 2.9, 0), Vector3(3.5, 1.7, 3.5), 0.0], [Vector3(-3.0, -0.6, 0.5), Vector3(0.5, 6.8, 1.2), -0.2], [Vector3(-2.9, 0.3, 2.1), Vector3(0.5, 4.8, 1.1), -0.32]]:
			var box := BoxMesh.new()
			box.size = b[1] * ToolArt.DOT
			st.append_from(box, 0, Transform3D(Basis.from_euler(Vector3(0.18 if b[2] else 0.0, 0, b[2])), b[0] * ToolArt.DOT))
		_cloth = st.commit()
	var m := MeshInstance3D.new()
	m.mesh = _cloth
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 0.9
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 0.4
	m.material_override = mat
	return m

func _init() -> void:
	top_level = true
	mesh = ImmediateMesh.new()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material_override = glow()
	visible = false

func at(who: Avatar, f: Dictionary, dt: float) -> void:
	var w := FightMoves.wind(f.kind, f.move)
	if f.t < w * 0.5 or f.t > w + 0.14: return fade(dt)
	var held: MeshInstance3D = who.hand.get_child(who.hand.get_child_count() - 1)
	var x := held.global_transform
	var from := x.origin
	var tip: Vector3 = x * Vector3(0, held.mesh.get_aabb().end.y, 0) - from
	if _way and (_way[-1][0] as Vector3).distance_to(from) > 3.0: _way.clear() # they were moved
	_way.append([from, tip * 1.06, 0.0])
	fade(dt)

func _keep() -> float: return KEEP * 1.8 if long else KEEP
func fade(dt: float) -> void:
	for q in _way: q[2] += dt
	while _way and _way[0][2] > _keep(): _way.pop_front()
	var im: ImmediateMesh = mesh
	im.clear_surfaces()
	visible = _way.size() > 1
	if not visible: return
	global_transform = Transform3D.IDENTITY
	var glow := color.srgb_to_linear()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _way.size() - 1:
		for j in BEND + (1 if i == _way.size() - 2 else 0):
			var q := float(j) / BEND
			var from: Vector3 = (_way[i][0] as Vector3).lerp(_way[i + 1][0], q)
			var out: Vector3 = (_way[i][1] as Vector3).slerp(_way[i + 1][1], q)
			im.surface_set_color(Color(glow, 1.0 - lerpf(_way[i][2], _way[i + 1][2], q) / _keep()))
			im.surface_set_uv(Vector2(0, 0))
			im.surface_add_vertex(from + out)
			im.surface_set_uv(Vector2(0, 1))
			im.surface_add_vertex(from + out * 0.42)
	im.surface_end()
