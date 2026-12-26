class_name Motes
extends Node3D
## Small things in the air around the player: two boxes of quads, one for the weather and one for the life of the place.
## The processor only sets a few numbers when the weather or the biome changes; all movement happens in the shader.

const FALL := {
	"rain": {"box": Vector3(26, 20, 26), "drift": Vector3(1.6, -19, 0.6), "size": Vector2(0.018, 0.75), "stretch": 1.0, "sway": 0.0, "a": Color(0.75, 0.84, 1.0, 0.42), "b": Color(0.6, 0.72, 0.95, 0.3)},
	"snow": {"box": Vector3(26, 16, 26), "drift": Vector3(1.4, -1.5, 0.5), "size": Vector2(0.075, 0.075), "sway": 0.5, "a": Color(1, 1, 1, 0.95), "b": Color(0.86, 0.93, 1, 0.8)},
	"dust": {"box": Vector3(30, 14, 30), "drift": Vector3(15, -0.6, 4), "size": Vector2(0.03, 0.7), "stretch": 1.0, "sway": 0.3, "a": Color(0.9, 0.66, 0.4, 0.5), "b": Color(0.75, 0.5, 0.3, 0.35)},
	"bubbles": {"box": Vector3(18, 12, 18), "drift": Vector3(0, 1.1, 0), "size": Vector2(0.06, 0.06), "sway": 0.25, "a": Color(0.8, 1, 1, 0.5), "b": Color(0.6, 0.9, 1, 0.35), "n": 0.1},
	"ash": {"box": Vector3(28, 16, 28), "drift": Vector3(0.9, -0.55, 0.3), "size": Vector2(0.07, 0.07), "sway": 0.7, "a": Color(0.36, 0.32, 0.31, 0.9), "b": Color(0.62, 0.56, 0.52, 0.8)},
}
const LIFE := {
	"pollen": {"box": Vector3(22, 10, 22), "drift": Vector3(0.25, 0.05, 0.1), "size": Vector2(0.03, 0.03), "sway": 0.6, "soft": 1.0, "a": Color(1, 0.93, 0.62, 0.75), "b": Color(1, 1, 0.9, 0.55), "n": 0.5},
	"leaves": {"box": Vector3(26, 14, 26), "drift": Vector3(0.7, -0.8, 0.3), "size": Vector2(0.11, 0.08), "sway": 0.9, "a": Color(0.85, 0.45, 0.15, 1), "b": Color(0.8, 0.65, 0.2, 1), "n": 0.22},
	"petals": {"box": Vector3(26, 14, 26), "drift": Vector3(0.7, -0.6, 0.3), "size": Vector2(0.09, 0.07), "sway": 0.9, "a": Color(1, 0.75, 0.87, 1), "b": Color(1, 0.62, 0.8, 1), "n": 0.4},
	"flies": {"box": Vector3(26, 7, 26), "drift": Vector3(0.05, 0.02, 0.05), "size": Vector2(0.08, 0.08), "sway": 1.3, "soft": 1.0, "glow": 1.0, "a": Color(0.75, 1.0, 0.3, 1), "b": Color(1.0, 0.9, 0.35, 1), "n": 0.2},
	"spores": {"box": Vector3(24, 12, 24), "drift": Vector3(0.1, 0.22, 0.05), "size": Vector2(0.08, 0.08), "sway": 0.8, "soft": 1.0, "glow": 0.8, "a": Color(0.72, 0.35, 1.0, 1), "b": Color(0.35, 0.8, 1.0, 1), "n": 0.4},
	"embers": {"box": Vector3(24, 14, 24), "drift": Vector3(0.4, 0.9, 0.2), "size": Vector2(0.05, 0.05), "sway": 0.7, "glow": 1.0, "a": Color(1.0, 0.42, 0.1, 1), "b": Color(1.0, 0.65, 0.2, 1), "n": 0.4},
	"glitter": {"box": Vector3(24, 12, 24), "drift": Vector3(0.2, -0.12, 0.1), "size": Vector2(0.035, 0.035), "sway": 0.5, "glow": 0.5, "a": Color(0.75, 0.92, 1, 1), "b": Color(1, 1, 1, 1), "n": 0.4},
	"plankton": {"box": Vector3(20, 12, 20), "drift": Vector3(0.12, 0.05, 0.08), "size": Vector2(0.03, 0.03), "sway": 0.4, "soft": 1.0, "a": Color(0.75, 1, 0.95, 0.5), "b": Color(0.5, 0.9, 1, 0.35), "n": 0.8},
}
const COUNT := [300, 1000, 3000, 8000] ## per graphics level, the most that is ever drawn
const TIGHT := [0.62, 0.8, 1.0, 1.15] ## fewer of them stay closer to the eye
var fall := MultiMeshInstance3D.new()
var life := MultiMeshInstance3D.new()
var on := true
var _now := {} ## what each of the two shows
var _roof: ImageTexture
var _roof_at := Vector2i(1 << 30, 0)
var _roof_old := 0

func _ready() -> void:
	add_to_group("quality")
	for n in [fall, life]:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/motes.gdshader")
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80))
		add_child(n)
	fall.sorting_offset = 5
	apply_quality()

func apply_quality() -> void:
	for n in [[fall, 0.7], [life, 0.3]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = QuadMesh.new()
		mm.instance_count = int(COUNT[Quality.level] * n[1])
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D())
			mm.set_instance_custom_data(i, Color(randf(), randf(), randf(), fposmod(i * 0.618034, 1.0)))
		n[0].multimesh = mm
	_now = {}

## Shows one kind of thing. Only what changes from frame to frame is sent again.
func _use(n: MultiMeshInstance3D, kind: String, d: Dictionary, amount: float, light: Vector3) -> void:
	n.visible = amount > 0.01
	if not n.visible: return
	var m: ShaderMaterial = n.material_override
	if _now.get(n) != kind:
		_now[n] = kind
		m.set_shader_parameter("box", d.box * TIGHT[Quality.level])
		for k in ["drift", "size"]: m.set_shader_parameter(k, d[k])
		for k in [["stretch", 0.0], ["sway", 0.3], ["soft", 0.0], ["glow", 0.0]]: m.set_shader_parameter(k[0], d.get(k[0], k[1]))
		m.set_shader_parameter("colour", d.a)
		m.set_shader_parameter("colour2", d.b)
	n.multimesh.visible_instance_count = ceili(minf(amount, 1.0) * n.multimesh.instance_count)
	m.set_shader_parameter("light", light)

func follow(v: View, pl: Dictionary, m: Dictionary, eye: Vector3, outer: bool) -> void:
	position = eye
	if not on or outer or v.bend_t > 0.0 or eye.y > 420.0:
		fall.visible = false
		life.visible = false
		return
	var w: Dictionary = v.weather
	var sun: Color = m.sun * float(m.light)
	var lit := Vector3(m.shade.r, m.shade.g, m.shade.b) * 0.75 + Vector3(sun.r, sun.g, sun.b) * 0.45 * v.day
	var kind := ""
	var most := 0.02
	for k in ["rain", "snow", "dust", "ash"]:
		if w[k] > most: kind = k; most = w[k]
	if v.underwater: kind = "bubbles"; most = FALL.bubbles.n
	_use(fall, kind, FALL.get(kind, {}), most if kind != "" else 0.0, lit * (1.0 if not v.underwater else 1.6))
	var at := Vector2i(v.ox + int(eye.x), v.oz + int(eye.z))
	var l := _life(pl.id, v.biome, v.day, v.underwater)
	if l != "" and w.rain + w.snow + w.dust > 0.3 and not v.underwater: l = ""
	_use(life, l, LIFE.get(l, {}), LIFE[l].n if l != "" else 0.0, lit * (1.0 if not v.underwater else 1.6))
	var roofed: bool = fall.visible and not v.underwater
	if roofed and ((at - _roof_at).length_squared() > 36 or Time.get_ticks_msec() > _roof_old): _look_up(v, at)
	for n in [fall, life]:
		if not n.visible: continue
		var b: Vector3 = n.material_override.get_shader_parameter("box")
		n.material_override.set_shader_parameter("home", Vector3(fposmod(v.ox + eye.x, b.x), fposmod(eye.y, b.y), fposmod(v.oz + eye.z, b.z)))
		n.material_override.set_shader_parameter("sea", Space.SEA - 0.2 if v.underwater else -999.0)
	if fall.visible: fall.material_override.set_shader_parameter("roof_at", Vector4(_roof_at.x - 32 - v.ox, _roof_at.y - 32 - v.oz, 1.0 / 64.0, float(roofed)))

## Rain stays outside: the highest block of every column around the player. Looked up again after a few steps, and
## every two seconds for what somebody built or broke.
func _look_up(v: View, at: Vector2i) -> void:
	_roof_at = at
	_roof_old = Time.get_ticks_msec() + 2000
	var im := Image.create_from_data(64, 64, false, Image.FORMAT_R8, v.here().roofs(at.x - 32, at.y - 32, 64))
	if _roof: _roof.update(im)
	else: _roof = ImageTexture.create_from_image(im)
	fall.material_override.set_shader_parameter("roof", _roof)

func _life(id: String, biome: String, day: float, wet: bool) -> String:
	if wet: return "plankton"
	match id:
		"earth":
			if day < 0.35: return "flies" if biome in ["grassland", "temperate_forest", "flower_meadow", "wetland", "rainforest", "mangrove", "cherry_grove"] else ""
			if biome == "cherry_grove": return "petals"
			if biome == "autumn_forest": return "leaves"
			return "pollen" if biome not in ["desert", "ice_cap", "tundra", "salt_flat", "mountains"] else ""
		"oruna": return "spores" if day < 0.5 or biome in ["bloom_thicket", "glow_marsh", "violet_highlands", "mushroom_forest", "crimson_grove", "blackwood", "purple_swamp", "blue_moss"] else "pollen"
		"ashka": return "embers"
		"mirel": return "glitter"
	return ""
