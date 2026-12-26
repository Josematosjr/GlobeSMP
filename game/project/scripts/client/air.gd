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
		"zen": ["#0d0506", "#160807", "#260d0a", "#30110c", "#34130d"], "hor": ["#3c120c", "#55190e", "#86301a", "#94401f", "#8a3a1e"],
		"side": ["#3c120c", "#7a2410", "#e2602a", "#e07c38", "#b85a2c"], "anti": ["#2a0d0b", "#3a120d", "#54201a", "#6a2c1c", "#70301c"],
		"sun": ["#d86a4a", "#d86a4a", "#ff6a34", "#ff9a5c", "#ffb884"], "shade": ["#40201c", "#4c241c", "#5e3026", "#6a3a2c", "#70402f"],
		"glow": ["#000000", "#c03010", "#ff5a20", "#ff7a30", "#ff8a40"],
		"light": [0.14, 0.05, 0.7, 0.95, 1.05], "shine": [0.0, 0.4, 0.9, 0.7, 0.5], "shade_k": [0.62, 0.62, 0.6, 0.6, 0.6],
		"haze": 7.0, "haze_top": 130.0, "mist": [1.2, 1.2, 1.2, 1.0, 0.8], "cover": 0.5, "cirrus": 0.8, "lit": "#8a4a3a"},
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

## Clouds as heights, 256 by 256 cells, every side fits the opposite one. Evenly spread from 0 to 1, so a cover of 0.4 fills 40%.
static func puffs() -> Image:
	var n := FastNoiseLite.new()
	n.seed = 7
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.017
	n.fractal_octaves = 4
	n.fractal_gain = 0.52
	n.domain_warp_enabled = true
	n.domain_warp_amplitude = 14.0
	n.domain_warp_frequency = 0.02
	return _even(n.get_seamless_image(256, 256))

static func _even(im: Image) -> Image:
	im.convert(Image.FORMAT_L8)
	var d := im.get_data()
	var count := PackedInt32Array()
	count.resize(256)
	for v in d: count[v] += 1
	var sum := 0
	for i in 256:
		sum += count[i]
		count[i] = int(255.0 * sum / d.size())
	for i in d.size(): d[i] = count[d[i]]
	return Image.create_from_data(im.get_width(), im.get_height(), false, Image.FORMAT_L8, d)

## Cloud cover around a whole planet: bands and swirls that also show from space. Runs on a worker thread.
static func weather(id: String) -> Image:
	var W := 512
	var H := 256
	var n := FastNoiseLite.new()
	n.seed = hash(id) & 0xffff
	n.frequency = 1.5
	n.fractal_octaves = 5
	n.fractal_gain = 0.55
	n.domain_warp_enabled = true
	n.domain_warp_amplitude = 0.55
	n.domain_warp_frequency = 1.1
	var d := PackedByteArray()
	d.resize(W * H)
	for j in H:
		var f := PI * (0.5 - (j + 0.5) / H)
		var c := cos(f)
		var band := 0.10 * cos(f * 6.0) - 0.04 # wet at the equator and in the middle, dry between
		for i in W:
			var l := TAU * (i + 0.5) / W
			d[j * W + i] = int(255.0 * clampf(0.5 + band + n.get_noise_3d(cos(l) * c, sin(f) * 1.7, sin(l) * c) * 0.95, 0.0, 1.0))
	return Image.create_from_data(W, H, false, Image.FORMAT_L8, d)

## The milky way and coloured nebulae, once around the sky. Baked by a worker thread at the start.
static func deep() -> Image:
	var W := 512
	var H := 256
	var n := FastNoiseLite.new()
	n.frequency = 1.6
	n.fractal_octaves = 5
	n.domain_warp_enabled = true
	n.domain_warp_amplitude = 0.4
	n.domain_warp_frequency = 1.5
	var d := PackedByteArray()
	d.resize(W * H * 3)
	var axis := Vector3(0.35, 0.8, -0.48).normalized()
	for j in H:
		var f := PI * (0.5 - (j + 0.5) / H)
		for i in W:
			var l := TAU * ((i + 0.5) / W - 0.5)
			var v := Vector3(cos(f) * cos(l), sin(f), cos(f) * sin(l))
			var k := v.dot(axis)
			var a := n.get_noise_3dv(v) * 0.5 + 0.5
			var b := n.get_noise_3dv(v * 1.9 + Vector3(5, 1, 3)) * 0.5 + 0.5
			var e := n.get_noise_3dv(v * 0.8 + Vector3(9, 4, 7)) * 0.5 + 0.5
			var band := exp(-pow(k * 3.4 + (a - 0.5) * 1.3, 2.0)) * smoothstep(0.28, 0.75, b)
			var lane := smoothstep(0.02, 0.22, absf(k * 1.1 + (b - 0.5) * 0.5))
			var cloud := smoothstep(0.52, 0.85, e) * smoothstep(0.35, 0.8, a)
			var c := Color(0.36, 0.30, 0.52) * band * (0.35 + 0.65 * lane) + Color(0.42, 0.13, 0.55) * cloud * 0.62 + Color(0.08, 0.2, 0.5) * smoothstep(0.45, 0.9, 1.0 - e) * b * 0.42
			var at := (j * W + i) * 3
			d[at] = int(255.0 * clampf(c.r, 0, 1)); d[at + 1] = int(255.0 * clampf(c.g, 0, 1)); d[at + 2] = int(255.0 * clampf(c.b, 0, 1))
	return Image.create_from_data(W, H, false, Image.FORMAT_RGB8, d)
