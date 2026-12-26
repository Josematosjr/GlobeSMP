extends ClientPart
## What a landscape does to the screen: hot air that shivers, a slight blue edge in the cold, a warm one at home, and panels that lean towards the
## colour of the land. None of the weather is felt indoors. One sheet covers the picture and only one of the effects is on it. On Low there is no shiver.

const HOT := {"desert": 1.0, "red_outback": 0.9, "salt_flat": 1.0, "canyonlands": 0.7, "savanna": 0.45, "oasis": 0.5, "scrubland": 0.35, "volcanic": 0.9, "rust_desert": 1.0,
	"glass_desert": 1.0, "ember_fields": 1.0, "sulfur_basin": 0.8, "mesa_lands": 0.6, "hex_barrens": 0.6, "petrified_forest": 0.4}
const COLD := {"tundra": 0.85, "ice_cap": 1.0, "taiga": 0.5, "frozen_sea": 1.0, "pale_cap": 0.9, "pale_forest": 0.4}
const NIGHT := 0.25 ## how much of the heat is left at night

var heat := 0.0
var cold := 0.0
var sheet := ColorRect.new()
var _hot := ShaderMaterial.new()
var _chill := ShaderMaterial.new()
var _tone := Color(Kit.BG, 0.0)

func setup() -> void:
	_hot.shader = preload("res://shaders/mood.gdshader")
	_chill.shader = preload("res://shaders/chill.gdshader")
	c.ui.full(sheet)
	sheet.visible = false
	c.ui.root.add_child(sheet)
	c.ui.root.move_child(sheet, 0)

func reset() -> void:
	heat = 0.0
	cold = 0.0
	sheet.visible = false

## How hot and how cold it feels in a place: [0 to 1, 0 to 1]
static func feel(planet: String, biome: String, y: float, day: float, weather: Dictionary) -> Array:
	var h: float = HOT.get(biome, 0.0) * lerpf(NIGHT, 1.0, day) * (1.0 - weather.rain)
	var k: float = maxf(COLD.get(biome, 0.0), weather.snow)
	if planet == "ashka": h = maxf(h, 0.85)
	elif planet == "mirel": h = 0.0; k = maxf(k, 0.8)
	elif planet == "luna": h = 0.0; k = 0.0
	elif biome in ["mountains", "redstone_mountains"]: k = maxf(k, smoothstep(150.0, 200.0, y) * 0.8)
	return [h if k <= 0.0 else 0.0, k]

func step(dt: float) -> void:
	var v: View = c.view
	var to := [0.0, 0.0]
	var id: String = Data.planets[v.body].id if v.body >= 0 else ""
	var out: bool = id != "" and v.body != Station.body() and v.bend_t <= 0.0
	if out and not v.underwater:
		to = feel(id, v.biome, v.cam.position.y, v.day, v.weather)
		for i in 2: to[i] *= 1.0 - maxf(v.cave, v.indoors.inside)
	var quick := lerpf(0.35, 1.4, v.indoors.inside) # coming in from the cold helps at once
	heat = move_toward(heat, to[0], dt * quick)
	cold = move_toward(cold, to[1], dt * quick)
	var shiver: bool = heat > 0.02 and Quality.level > 0 and v.motes.on
	var home: float = v.indoors.home if out else 0.0
	sheet.visible = shiver or cold > 0.02 or home > 0.02
	if shiver:
		sheet.material = _hot
		var size: Vector2 = c.get_viewport().get_visible_rect().size
		var ahead := -v.cam.global_basis.z
		var flat_ := Vector3(ahead.x, 0, ahead.z).normalized()
		var h := 0.5
		if flat_.dot(ahead) > 0.2: h = v.cam.unproject_position(v.cam.global_position + flat_ * 1000.0).y / size.y
		else: h = 3.0 if ahead.y > 0.0 else -3.0
		_hot.set_shader_parameter("heat", heat)
		_hot.set_shader_parameter("horizon", h)
		_hot.set_shader_parameter("wide", size.x / size.y)
		_hot.set_shader_parameter("clock", fposmod(v.clock, 628.3185))
	elif sheet.visible:
		sheet.material = _chill
		_chill.set_shader_parameter("cold", cold)
		_chill.set_shader_parameter("home", home * (0.75 + 0.25 * v.indoors.fire) * (1.0 - cold))
	_tint(id if out else "", v, dt)

## The panels of the HUD take a hint of the land: sandy in the desert, icy in the snow, green in the jungle.
func _tint(id: String, v: View, dt: float) -> void:
	var to := Color(Kit.BG, 0.0)
	if id != "":
		var l: Array = Air.LANDS.get(v.biome, [])
		var k := Color(l[0]) if l else Color("#3b6fd0")
		if id == "ashka": k = Color("#ff7a40")
		elif id == "mirel": k = Color("#8fdcff")
		k.s = minf(1.0, k.s * 1.7)
		to = Color(k, maxf(0.5, maxf(heat, cold)) if l or id in ["ashka", "mirel"] else 0.0)
		if v.indoors.home > 0.0: to = to.lerp(Color(Indoors.WARM, 0.6), v.indoors.home)
	_tone = _tone.lerp(to, minf(1.0, dt * 0.8))
	c.ui.tint(_tone)
