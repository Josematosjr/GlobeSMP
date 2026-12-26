class_name Air
extends RefCounted
## The mood of every world: colours of sky, sun and shade through the day, how thick the air is, clouds and weather.
## Each row is a height of the sun (sine of its angle): night, dusk, sunset, golden hour, day. In between it blends.

const KEYS := [-0.32, -0.13, 0.02, 0.17, 0.5]
const ROWS := ["zen", "hor", "side", "anti", "sun", "shade", "glow"]
## Per world and row five colours, then numbers: haze (thickness in 1 / 10000 blocks), haze_top (blocks), mist, clouds.
const MOODS := {
	"earth": {
		"zen": ["#040818", "#141a4a", "#33468f", "#3c78c4", "#2c74cf"],
		"hor": ["#122042", "#4b4384", "#d58a92", "#e6cdb4", "#a9d3f3"],
		"side": ["#142446", "#c4607a", "#ff8f45", "#ffce86", "#cfe6f5"],
		"anti": ["#0f1a38", "#2c2f68", "#96729f", "#b9b3cf", "#a3cdf0"],
		"sun": ["#7f9ae0", "#7f9ae0", "#ff8442", "#ffbf78", "#fff0d2"],
		"shade": ["#34467a", "#474d86", "#8a7492", "#9aa3bd", "#9dbde2"],
		"glow": ["#000000", "#b0405a", "#ff7a38", "#ffb060", "#ffe9c4"],
		"light": [0.2, 0.05, 0.95, 1.3, 1.38], "shine": [0.0, 0.35, 0.9, 0.7, 0.35], "shade_k": [0.62, 0.62, 0.6, 0.6, 0.62],
		"haze": 1.35, "haze_top": 260.0, "mist": [0.3, 0.45, 0.4, 0.3, 0.0], "cover": 0.5, "cirrus": 0.75, "lit": "#ffffff"},
	"oruna": {
		"zen": ["#0b0724", "#2a1a5c", "#5a4596", "#7a7fbe", "#5f92bd"],
		"hor": ["#2c1b52", "#8a4088", "#ef7a86", "#f8b284", "#fbd2a0"],
		"side": ["#301d56", "#e0566e", "#ffa040", "#ffcb68", "#ffe0ae"],
		"anti": ["#241646", "#51306f", "#a763a8", "#cf95a8", "#eec4a6"],
		"sun": ["#a48ae0", "#a48ae0", "#ff7a4a", "#ffb35c", "#ffe2ac"],
		"shade": ["#38285e", "#543a72", "#a06c86", "#b89892", "#c0b4a4"],
		"glow": ["#000000", "#d0406a", "#ff6a3a", "#ff9c40", "#ffd890"],
		"light": [0.2, 0.05, 0.95, 1.25, 1.35], "shine": [0.0, 0.4, 0.95, 0.8, 0.5], "shade_k": [0.62, 0.62, 0.62, 0.6, 0.6],
		"haze": 2.1, "haze_top": 240.0, "mist": [0.3, 0.5, 0.45, 0.35, 0.1], "cover": 0.42, "cirrus": 1.0, "lit": "#fff0dc"},
	"luna": {
		"zen": ["#010104", "#010104", "#010104", "#010104", "#010104"], "hor": ["#010104", "#010104", "#010104", "#010104", "#010104"],
		"side": ["#010104", "#010104", "#010104", "#010104", "#010104"], "anti": ["#010104", "#010104", "#010104", "#010104", "#010104"],
		"sun": ["#8fa8e8", "#fff2dc", "#fff2dc", "#fff4e4", "#fff8ee"], "shade": ["#222a40", "#262c3e", "#2a2e3c", "#30333f", "#363943"],
		"glow": ["#000000", "#000000", "#fff0d8", "#fff0d8", "#fff0d8"],
		"light": [0.1, 0.0, 1.5, 1.6, 1.65], "shine": [0.0, 0.0, 0.05, 0.05, 0.05], "shade_k": [0.6, 0.6, 0.6, 0.6, 0.6],
		"haze": 0.0, "haze_top": 100.0, "mist": [0.0, 0.0, 0.0, 0.0, 0.0], "cover": 0.0, "cirrus": 0.0, "lit": "#ffffff"},
	"ashka": {
		"zen": ["#0a0608", "#130a0c", "#251417", "#2f1b1b", "#33201e"], "hor": ["#28171a", "#3e2020", "#7c4c40", "#84584c", "#7a5650"],
		"side": ["#2c1512", "#6a3322", "#dc8658", "#d29a70", "#ac7c64"], "anti": ["#1f1012", "#2e1615", "#4c2a29", "#603a34", "#664038"],
		"sun": ["#c88470", "#c88470", "#ff7c40", "#ffb07a", "#ffc8a0"], "shade": ["#3a2a2e", "#443034", "#5c4444", "#6a5250", "#725a56"],
		"glow": ["#000000", "#b03818", "#ff6a28", "#ff8840", "#ff9c58"],
		"light": [0.14, 0.05, 0.7, 0.95, 1.05], "shine": [0.0, 0.4, 0.9, 0.7, 0.5], "shade_k": [0.62, 0.62, 0.6, 0.6, 0.6],
		"haze": 4.5, "haze_top": 130.0, "mist": [1.0, 1.0, 1.0, 0.8, 0.6], "cover": 0.5, "cirrus": 0.6, "lit": "#94706a"},
	"mirel": {
		"zen": ["#030818", "#071432", "#0e2450", "#143468", "#17407a"], "hor": ["#123058", "#1f4a7c", "#6a9cc4", "#7cb8d8", "#74bfe0"],
		"side": ["#123058", "#4a70a0", "#ffd0c0", "#d8ecf4", "#b0e0f2"], "anti": ["#0e2448", "#183a68", "#4a78a8", "#5a98c0", "#66b0d6"],
		"sun": ["#86a8f0", "#86a8f0", "#ffc8b0", "#eef4ff", "#f2f8ff"], "shade": ["#28406c", "#2e4a78", "#5478a0", "#6890b8", "#78a4cc"],
		"glow": ["#000000", "#6080c0", "#ffb8a0", "#d0e8ff", "#c8ecff"],
		"light": [0.22, 0.08, 0.8, 1.1, 1.15], "shine": [0.0, 0.2, 0.6, 0.5, 0.3], "shade_k": [0.62, 0.62, 0.6, 0.55, 0.52],
		"haze": 2.4, "haze_top": 90.0, "mist": [0.9, 0.9, 0.9, 0.7, 0.5], "cover": 0.0, "cirrus": 0.35, "lit": "#ffffff"},
}
static var _lin := {}

static func lin(hex: String) -> Color:
	if not _lin.has(hex): _lin[hex] = Color(hex).srgb_to_linear()
	return _lin[hex]

## Everything the shaders need for a world when the sun stands at height up (its sine). Colours are linear.
static func mood(id: String, up: float) -> Dictionary:
	var m: Dictionary = MOODS.get(id, MOODS.luna)
	var i := 0
	while i < KEYS.size() - 2 and up > KEYS[i + 1]: i += 1
	var t := smoothstep(KEYS[i], KEYS[i + 1], up)
	var o := {}
	for r in ROWS: o[r] = lin(m[r][i]).lerp(lin(m[r][i + 1]), t)
	for r in ["light", "shine", "shade_k", "mist"]: o[r] = lerpf(m[r][i], m[r][i + 1], t)
	for r in ["haze", "haze_top", "cover", "cirrus"]: o[r] = m[r]
	o.lit = lin(m.lit)
	return o

## The pictures of the sky: cloud pattern, cloud cover of whole planets, the milky way. Made by tools/bake_sky.gd.
static func pictures() -> Dictionary:
	var raw: Dictionary = bytes_to_var(FileAccess.get_file_as_bytes("res://data/sky.map"))
	var out := {}
	for k in raw:
		var im := Image.new()
		if k == "puffs": im.load_png_from_buffer(raw[k])
		else: im.load_webp_from_buffer(raw[k])
		im.convert(Image.FORMAT_RGB8 if k == "deep" else Image.FORMAT_L8)
		im.generate_mipmaps()
		out[k] = ImageTexture.create_from_image(im)
	return out
