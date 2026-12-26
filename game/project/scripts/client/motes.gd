class_name Motes
extends Node3D
## Small things in the air around the player: two boxes of quads, one for the weather and one for the life of the place.
## Weather stays outside: the shader asks for the roof over every one of them (see indoors.gd).
## The processor only sets a few numbers when the weather or the biome changes; all movement happens in the shader.

const SQUARE := "#####/#####/#####/#####/#####"
const CORE := "...../.###./.###./.###./....."
const DOT := "...../...../..#../...../....."
const PLUS := "...../..#../.###./..#../....."
const STAR := "..#../..#../##.##/..#../..#.."
const FLAKE := "#.#.#/.###./##.##/.###./#.#.#"
const RING := ".###./#...#/#...#/#...#/.###."
const LEAF := "...##/.####/.###./####./#...."
const LEAF2 := "..#../.###./#####/.###./..#.."
const PETAL := ".##../####./#####/.####/..##."
const FALL := {
	"rain": {"box": Vector3(20, 15, 20), "drift": Vector3(1.6, -17, 0.6), "size": Vector2(0.032, 0.62), "stretch": 1.0, "sway": 0.0, "splash": 0.3, "a": Color(0.72, 0.84, 1.0, 0.7), "b": Color(0.56, 0.72, 1.0, 0.6)},
	"snow": {"box": Vector3(20, 13, 20), "drift": Vector3(1.9, -1.7, 0.7), "size": Vector2(0.17, 0.17), "sway": 0.8, "spin": 0.6, "shapes": [FLAKE, CORE, PLUS, CORE], "a": Color(1, 1, 1), "b": Color(0.88, 0.94, 1)},
	"dust": {"box": Vector3(20, 10, 20), "drift": Vector3(17, -0.5, 5), "size": Vector2(0.05, 0.34), "stretch": 1.0, "sway": 0.8, "shapes": [SQUARE, SQUARE, CORE, DOT], "a": Color(1.0, 0.84, 0.58), "b": Color(0.96, 0.74, 0.5)},
	"bubbles": {"box": Vector3(18, 12, 18), "drift": Vector3(0, 1.1, 0), "size": Vector2(0.13, 0.13), "sway": 0.3, "spin": 0.0, "shapes": [RING, RING, CORE, RING], "a": Color(0.86, 1, 1, 0.85), "b": Color(0.62, 0.92, 1, 0.75), "n": 0.1},
	"ash": {"box": Vector3(28, 16, 28), "drift": Vector3(0.9, -0.7, 0.3), "size": Vector2(0.13, 0.13), "sway": 0.8, "shapes": [CORE, PLUS, PETAL, DOT], "a": Color(0.42, 0.34, 0.36), "b": Color(0.7, 0.6, 0.58)},
}
const LIFE := {
	"pollen": {"box": Vector3(22, 10, 22), "drift": Vector3(0.25, 0.05, 0.1), "size": Vector2(0.06, 0.06), "sway": 0.7, "shapes": [CORE, CORE, PLUS, CORE], "a": Color(1, 0.94, 0.62, 0.95), "b": Color(1, 1, 0.88, 0.95), "n": 0.22},
	"leaves": {"box": Vector3(26, 14, 26), "drift": Vector3(1.0, -0.9, 0.4), "size": Vector2(0.24, 0.24), "sway": 1.3, "spin": 1.4, "shapes": [LEAF, LEAF2, LEAF, PETAL], "a": Color(0.94, 0.5, 0.16), "b": Color(0.98, 0.76, 0.24), "n": 0.05},
	"petals": {"box": Vector3(26, 14, 26), "drift": Vector3(0.9, -0.7, 0.3), "size": Vector2(0.17, 0.17), "sway": 1.2, "spin": 1.4, "shapes": [PETAL, LEAF2, PETAL, PETAL], "a": Color(1, 0.78, 0.89), "b": Color(1, 0.62, 0.8), "n": 0.1},
	"flies": {"box": Vector3(30, 9, 30), "drift": Vector3(0.05, 0.02, 0.05), "size": Vector2(0.17, 0.17), "sway": 1.7, "spin": 0.0, "glow": 1.0, "shapes": [PLUS, CORE, PLUS, CORE], "a": Color(0.86, 1.0, 0.4), "b": Color(1.0, 0.86, 0.34), "n": 0.4},
	"spores": {"box": Vector3(24, 12, 24), "drift": Vector3(0.1, 0.3, 0.05), "size": Vector2(0.12, 0.12), "sway": 0.9, "spin": 0.3, "glow": 0.8, "shapes": [CORE, PLUS, CORE, STAR], "a": Color(0.86, 0.5, 1.0), "b": Color(0.5, 0.9, 1.0), "n": 0.28},
	"embers": {"box": Vector3(24, 14, 24), "drift": Vector3(0.5, 1.2, 0.2), "size": Vector2(0.1, 0.1), "sway": 0.9, "glow": 1.0, "shapes": [CORE, SQUARE, CORE, PLUS], "a": Color(1.0, 0.5, 0.14), "b": Color(1.0, 0.78, 0.3), "n": 0.3},
	"glitter": {"box": Vector3(24, 12, 24), "drift": Vector3(0.2, -0.15, 0.1), "size": Vector2(0.14, 0.14), "sway": 0.5, "spin": 0.2, "glow": 1.0, "shapes": [STAR, PLUS, STAR, DOT], "a": Color(0.8, 0.95, 1), "b": Color(1, 1, 1), "n": 0.2},
	"hearth": {"box": Vector3(11, 6, 11), "drift": Vector3(0.03, 0.025, 0.02), "size": Vector2(0.028, 0.028), "sway": 0.35, "spin": 0.2, "shapes": [CORE, DOT, CORE, PLUS], "a": Color(1.0, 0.9, 0.7, 0.75), "b": Color(1.0, 0.8, 0.5, 0.6), "n": 0.07},
	"plankton": {"box": Vector3(20, 12, 20), "drift": Vector3(0.12, 0.05, 0.08), "size": Vector2(0.05, 0.05), "sway": 0.4, "shapes": [CORE, DOT, CORE, PLUS], "a": Color(0.8, 1, 0.95, 0.8), "b": Color(0.6, 0.92, 1, 0.7), "n": 0.5},
}
const COUNT := [320, 900, 2000, 3800] ## per graphics level, the most that is ever drawn
const BEHIND := 3.0 ## so many times more of the weather while indoors, where most of it is hidden by the roof and the rest is seen through windows
const TIGHT := [0.62, 0.8, 1.0, 1.15] ## fewer of them stay closer to the eye
var fall := MultiMeshInstance3D.new()
var life := MultiMeshInstance3D.new()
var on := true
var _now := {} ## what each of the two shows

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
	for n in [[fall, 0.7 * BEHIND], [life, 0.3]]:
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

## A picture of 5 by 5 pixels as one number.
static func bits(picture: String) -> int:
	var n := 0
	var t := picture.replace("/", "")
	for i in 25: if t[i] == "#": n |= 1 << i
	return n

## Shows one kind of thing. Only what changes from frame to frame is sent again.
## wide: how much further out than usual.
func _use(n: MultiMeshInstance3D, kind: String, d: Dictionary, amount: float, light: Vector3, wide := 1.0) -> void:
	n.visible = amount > 0.01
	if not n.visible: return
	var m: ShaderMaterial = n.material_override
	if _now.get(n) != [kind, wide]:
		_now[n] = [kind, wide]
		m.set_shader_parameter("box", d.box * TIGHT[Quality.level] * Vector3(wide, 1.0, wide))
		for k in ["drift", "size"]: m.set_shader_parameter(k, d[k])
		for k in [["stretch", 0.0], ["sway", 0.3], ["spin", 1.0], ["glow", 0.0], ["splash", 0.0]]: m.set_shader_parameter(k[0], d.get(k[0], k[1]))
		var pics := PackedInt32Array()
		for i in 4: pics.append(bits(d.get("shapes", [SQUARE, SQUARE, SQUARE, SQUARE])[i]))
		m.set_shader_parameter("shapes", Vector4i(pics[0], pics[1], pics[2], pics[3]))
		m.set_shader_parameter("colour", d.a)
		m.set_shader_parameter("colour2", d.b)
	n.multimesh.visible_instance_count = ceili(minf(amount, 1.0) * n.multimesh.instance_count / (BEHIND if n == fall and wide <= 1.0 else 1.0))
	if kind == "snow": light = light.lerp(Vector3(0.96, 1.0, 1.08) * light[light.max_axis_index()], 0.7) * 1.25 # white, whatever the sun does
	m.set_shader_parameter("light", light)

func follow(v: View, pl: Dictionary, m: Dictionary, eye: Vector3, outer: bool) -> void:
	position = eye
	if not on or outer or v.bend_t > 0.0 or eye.y > 420.0:
		fall.visible = false
		life.visible = false
		return
	var w: Dictionary = v.weather
	var sun: Color = m.sun * float(m.light)
	var lit := (Vector3(m.shade.r, m.shade.g, m.shade.b) + Vector3(sun.r, sun.g, sun.b) * 0.6 * v.day).lerp(Vector3.ONE * 0.4, v.cave * 0.7)
	var kind := ""
	var most := 0.02
	for k in ["rain", "snow", "dust", "ash"]:
		if w[k] > most: kind = k; most = w[k]
	if v.underwater: kind = "bubbles"; most = FALL.bubbles.n
	if kind == "dust": lit = lit.lerp(Vector3(0.11, 0.085, 0.065), 1.0 - v.day) # sand stays sand at night
	if kind == "rain" and pl.get("floating", false): lit = lit.lerp(Vector3(1.0, 0.97, 1.05) * lit[lit.max_axis_index()], 0.65) # the shade there is so violet that drops turned blue
	_use(fall, kind, FALL.get(kind, {}), most if kind != "" else 0.0, lit, 1.6 if v.indoors.inside > 0.5 and not v.underwater else 1.0) # from a room one sees the weather out there, behind the windows
	var l := _life(pl.id, v.biome, v.day, v.underwater)
	if v.cave > 0.5 and l not in ["spores", "embers", "glitter"]: l = ""
	if l != "" and w.rain + w.snow + w.dust > 0.3 and not v.underwater: l = ""
	if v.indoors.home > 0.5 and not v.underwater: # specks that hang in warm lamplight
		l = "hearth"
		lit = Vector3(1.0, 0.8, 0.52) * (0.5 + 0.5 * v.indoors.home)
	_use(life, l, LIFE.get(l, {}), LIFE[l].n if l != "" else 0.0, lit)
	for n in [fall, life]:
		if not n.visible: continue
		var b: Vector3 = n.material_override.get_shader_parameter("box")
		n.material_override.set_shader_parameter("home", Vector3(fposmod(v.ox + eye.x, b.x), fposmod(eye.y, b.y), fposmod(v.oz + eye.z, b.z)))
		n.material_override.set_shader_parameter("sea", Space.SEA - 0.2 if v.underwater else -999.0)
	fall.material_override.set_shader_parameter("roofed", float(not v.underwater))
	life.material_override.set_shader_parameter("roofed", -1.0 if l == "hearth" else float(v.indoors.inside > 0.4 and v.cave < 0.5))

func _life(id: String, biome: String, day: float, wet: bool) -> String:
	if wet: return "plankton"
	match id:
		"earth":
			if day < 0.35: return "flies" if biome in ["grassland", "temperate_forest", "flower_meadow", "wetland", "rainforest", "mangrove", "cherry_grove", "savanna", "karst_forest", "redwood_forest", "autumn_forest", "oasis", "steppe"] else ""
			if biome == "cherry_grove": return "petals"
			if biome == "autumn_forest": return "leaves"
			return "pollen" if biome not in ["desert", "ice_cap", "tundra", "salt_flat", "mountains"] else ""
		"oruna": return "spores" if day < 0.5 or biome in ["bloom_thicket", "glow_marsh", "violet_highlands", "mushroom_forest", "crimson_grove", "blackwood", "purple_swamp", "blue_moss"] else "pollen"
		"ashka": return "embers"
		"mirel": return "glitter"
		"aeris": return {"blossom_vale": "petals" if day > 0.3 else "flies", "windmeadow": "pollen" if day > 0.3 else "flies", "sunreed_plains": "pollen" if day > 0.3 else "flies", "elderwood": "spores", "gloomwood": "spores", "liftstone_reach": "glitter", "crystal_heights": "glitter", "storm_spires": "glitter", "ember_wastes": "embers"}.get(biome, "")
	return ""
