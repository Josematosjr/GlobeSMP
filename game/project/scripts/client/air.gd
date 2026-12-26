class_name Air
extends RefCounted
## The mood of every world: colours of sky, sun and shade through the day, how thick the air is, clouds and weather.
## Each row is a height of the sun (sine of its angle): night, dusk, sunset, golden hour, day. In between it blends.

const KEYS := [-0.32, -0.13, 0.02, 0.17, 0.5]
const ROWS := ["zen", "hor", "side", "anti", "sun", "shade", "glow", "white", "under"]
## Clean, strong colours: this is a drawn world, not a photograph (see STYLE.md).
## shade: what white looks like in the shade. sun: what the sun adds; at noon both together are white. white and under: the sunny
## and the shady side of clouds. Then numbers: haze (thickness in 1 / 10000 blocks), haze_top (blocks), mist, clouds.
const MOODS := {
	"earth": {
		"zen": ["#141f5c", "#2b2c82", "#5a68cc", "#4a94ea", "#3a8cf2"],
		"hor": ["#2f4c9c", "#9364b4", "#ffa59c", "#ffe2bc", "#a4e2fc"],
		"side": ["#33509f", "#ff7c74", "#ffb350", "#ffe093", "#c8effc"],
		"anti": ["#26408a", "#4e4aa0", "#b88cd4", "#c8ccf2", "#98dafa"],
		"sun": ["#7f9ae0", "#7f9ae0", "#ff9a50", "#ffc27a", "#ffe6b0"],
		"shade": ["#4a5aa6", "#5a5aa8", "#8a76b8", "#928fc6", "#939fd2"],
		"glow": ["#000000", "#e0506a", "#ff8a3c", "#ffb860", "#fff0c8"],
		"white": ["#4c62ac", "#b06cac", "#ffc8a8", "#fff0da", "#ffffff"], "under": ["#2c3d86", "#5c4c9c", "#c088b8", "#d8c4de", "#c4dcf8"],
		"light": [0.42, 0.1, 0.95, 1.3, 1.38], "shine": [0.0, 0.4, 1.1, 0.8, 0.35],
		"haze": 2.4, "haze_top": 260.0, "mist": [0.35, 0.5, 0.5, 0.4, 0.1], "cover": 0.36, "cirrus": 0.8},
	"oruna": {
		"zen": ["#1c1250", "#3f2a8c", "#7a5cc4", "#8c86dc", "#74a8e8"],
		"hor": ["#45308c", "#b050a8", "#ff8a98", "#ffbc92", "#ffd8a4"],
		"side": ["#4a3290", "#ff6a80", "#ffac48", "#ffd272", "#ffe6b0"],
		"anti": ["#382878", "#683c98", "#c070c4", "#e4a4c0", "#f8cab4"],
		"sun": ["#a48ae0", "#a48ae0", "#ff8a54", "#ffba68", "#ffe0a4"],
		"shade": ["#5a4a9c", "#6a4e9c", "#946cb0", "#9c84c0", "#9c94c8"],
		"glow": ["#000000", "#e0486c", "#ff7a40", "#ffa848", "#ffdc90"],
		"white": ["#6a54b0", "#c060a8", "#ffbc98", "#ffe4bc", "#fff4dc"], "under": ["#40307c", "#6c3f94", "#c878ac", "#dca4bc", "#ecc4bc"],
		"light": [0.42, 0.1, 0.95, 1.28, 1.35], "shine": [0.0, 0.4, 1.0, 0.8, 0.45],
		"haze": 2.8, "haze_top": 240.0, "mist": [0.3, 0.5, 0.45, 0.35, 0.1], "cover": 0.37, "cirrus": 1.0},
	"luna": {
		"zen": ["#010104", "#010104", "#010104", "#010104", "#010104"], "hor": ["#010104", "#010104", "#010104", "#010104", "#010104"],
		"side": ["#010104", "#010104", "#010104", "#010104", "#010104"], "anti": ["#010104", "#010104", "#010104", "#010104", "#010104"],
		"sun": ["#8fa8e8", "#fff2dc", "#fff2dc", "#fff4e4", "#fff8ee"], "shade": ["#3c4a78", "#42507c", "#4a5684", "#525c8a", "#565f8c"],
		"glow": ["#000000", "#000000", "#fff0d8", "#fff0d8", "#fff0d8"],
		"white": ["#ffffff", "#ffffff", "#ffffff", "#ffffff", "#ffffff"], "under": ["#ffffff", "#ffffff", "#ffffff", "#ffffff", "#ffffff"],
		"light": [0.2, 0.0, 1.5, 1.6, 1.65], "shine": [0.0, 0.0, 0.05, 0.05, 0.05],
		"haze": 0.0, "haze_top": 100.0, "mist": [0.0, 0.0, 0.0, 0.0, 0.0], "cover": 0.0, "cirrus": 0.0},
	"ashka": {
		"zen": ["#2a0c18", "#38101c", "#641a20", "#7c2422", "#8a2c26"], "hor": ["#702820", "#9c3420", "#f06a34", "#f4804a", "#f2844e"],
		"side": ["#782a1c", "#c04420", "#ff9a48", "#ffa860", "#ffa468"], "anti": ["#5a1f1e", "#7c2820", "#c04c30", "#d86440", "#de6c46"],
		"sun": ["#c88470", "#c88470", "#ff8c50", "#ffb078", "#ffc490"], "shade": ["#6c4a5c", "#744c5a", "#946068", "#a06c70", "#a87676"],
		"glow": ["#000000", "#d04818", "#ff7a30", "#ff9848", "#ffb060"],
		"white": ["#803830", "#a84430", "#f88c58", "#fca070", "#ffac7c"], "under": ["#481c20", "#5c2020", "#983c30", "#a84c3c", "#b05444"],
		"light": [0.25, 0.05, 0.75, 1.0, 1.08], "shine": [0.0, 0.4, 0.9, 0.7, 0.5],
		"haze": 5.0, "haze_top": 130.0, "mist": [1.0, 1.0, 1.0, 0.8, 0.6], "cover": 0.34, "cirrus": 0.6},
	"mirel": {
		"zen": ["#0e1c54", "#16307c", "#2c5cb4", "#2f7cd0", "#3088dc"], "hor": ["#24569c", "#3c78c0", "#a4c8f4", "#a4e4fc", "#a0eeff"],
		"side": ["#24569c", "#7c94d8", "#ffd4dc", "#dcf4ff", "#c4f6ff"], "anti": ["#1c4688", "#2c60ac", "#80a8e4", "#88ccf4", "#90e0fc"],
		"sun": ["#86a8f0", "#86a8f0", "#ffc8b4", "#f0f0f4", "#fff4dc"], "shade": ["#465cac", "#4c68b4", "#7c94d0", "#8ca8dc", "#9cb4e4"],
		"glow": ["#000000", "#6888d0", "#ffb8a8", "#d0f0ff", "#d0f4ff"],
		"white": ["#4c6cb4", "#7890cc", "#fff0f4", "#ffffff", "#ffffff"], "under": ["#2c4890", "#4060a8", "#a0b4e0", "#b8d4f4", "#bce0fc"],
		"light": [0.42, 0.1, 0.8, 1.08, 1.1], "shine": [0.0, 0.2, 0.6, 0.5, 0.3],
		"haze": 2.6, "haze_top": 90.0, "mist": [0.9, 0.9, 0.9, 0.7, 0.5], "cover": 0.0, "cirrus": 0.8},
	"aeris": { # pastel, and the sea of clouds glows by itself at night
		"zen": ["#1e1a5e", "#3c3490", "#7468d0", "#6c84ec", "#5c94f8"], "hor": ["#4c4aa6", "#a873c4", "#ff9cac", "#ffc0c4", "#ffbce0"],
		"side": ["#5250ac", "#ff8fa4", "#ffb468", "#ffd498", "#ffd4e4"], "anti": ["#403c94", "#6e56b0", "#c08ce0", "#d0b0f4", "#c4c0ff"],
		"sun": ["#92a0ec", "#92a0ec", "#ff9c6c", "#ffc890", "#ffe8c0"], "shade": ["#5a5cb0", "#6a60ac", "#a088bc", "#a69ecc", "#a9a8d4"],
		"glow": ["#000000", "#e8608c", "#ff9470", "#ffc088", "#fff0d8"],
		"white": ["#7c88f0", "#c884d0", "#ffc4c4", "#ffdce4", "#ffe4f6"], "under": ["#3c44b4", "#6c50b0", "#a868c8", "#a884e4", "#8a8cf0"],
		"light": [0.46, 0.12, 0.95, 1.26, 1.32], "shine": [0.0, 0.4, 1.1, 0.8, 0.35],
		"haze": 1.7, "haze_top": 170.0, "mist": [0.3, 0.4, 0.45, 0.4, 0.3], "cover": 1.0, "cirrus": 0.9},
	"aeris_deep": { # under that sea: no sun, only what comes through the clouds
		"zen": ["#0a0820", "#0c0a26", "#141030", "#18133a", "#1b1640"], "hor": ["#131032", "#18143c", "#241c4c", "#2c2458", "#322a62"],
		"side": ["#161238", "#1e1742", "#2c2250", "#362a5e", "#3c3068"], "anti": ["#100d2c", "#141034", "#1e1842", "#26204e", "#2c2456"],
		"sun": ["#5c64a8", "#5c64a8", "#8c84b8", "#9c9cc8", "#a4a8d0"], "shade": ["#343468", "#3a3870", "#504c84", "#5c5c94", "#64689e"],
		"glow": ["#000000", "#000000", "#000000", "#000000", "#000000"],
		"white": ["#2c2a5c", "#34306a", "#504a86", "#5e5c9a", "#666aa6"], "under": ["#1c1a44", "#24204e", "#3a3468", "#464478", "#4e5084"],
		"light": [0.1, 0.05, 0.2, 0.3, 0.34], "shine": [0.0, 0.0, 0.0, 0.0, 0.0],
		"haze": 26.0, "haze_top": 90.0, "mist": [0.8, 0.8, 0.8, 0.8, 0.8], "cover": 1.0, "cirrus": 0.0},
}
## Worlds with a sea of clouds: the clouds fill the heights between these two (as in sky.h), and below them the air is another.
const SEA_LOW := 90.0
const SEA_HIGH := 106.0
const BILLOW := 119.0 ## the tops of the tallest
## How far under such a sea an eye is: 0 above it, 1 below. On other worlds always 0.
static func sunk(p: Dictionary, y: float) -> float:
	return 1.0 - smoothstep(SEA_LOW - 2.0, SEA_HIGH - 4.0, y) if p.get("floating", false) else 0.0
## Every kind of land has one colour in its air: horizon, sky overhead, how strong, how much thicker the haze is.
const LANDS := {
	"rainforest": ["#8ce8bc", "#48bcc4", 0.8, 2.6], "karst_forest": ["#9ce8c4", "#50b4d8", 0.6, 2.2],
	"wetland": ["#b4e494", "#74c8b0", 0.7, 2.8], "mangrove": ["#a4e4a0", "#64c4b8", 0.7, 2.6],
	"desert": ["#ffe2a8", "#58c4ec", 0.75, 3.2], "oasis": ["#ffeebc", "#58d4ec", 0.6, 1.4], "salt_flat": ["#fff0dc", "#7cd4f4", 0.6, 2.8],
	"red_outback": ["#ffc48c", "#6cc0e8", 0.75, 3.0], "canyonlands": ["#ffcc94", "#64bcec", 0.7, 2.4],
	"savanna": ["#ffe8a8", "#58bcf0", 0.65, 1.8], "steppe": ["#f8ecb8", "#54b0f0", 0.5, 1.3], "scrubland": ["#ffe6b4", "#5cb8ec", 0.55, 1.3],
	"taiga": ["#c4dcfc", "#5c98e4", 0.6, 1.8], "tundra": ["#d4dcff", "#7ca8f0", 0.7, 2.8], "ice_cap": ["#d8e0ff", "#80acf4", 0.8, 3.6], "frozen_sea": ["#d0e0ff", "#78acf4", 0.75, 3.0],
	"cherry_grove": ["#ffcce4", "#90b4fc", 0.8, 1.8], "autumn_forest": ["#ffd898", "#70b4ec", 0.65, 1.8], "redwood_forest": ["#c0ecc8", "#58acd8", 0.65, 2.6],
	"mountains": ["#c0e0ff", "#3480f0", 0.4, 1.0], "flower_meadow": ["#c8f0ec", "#4c9cf8", 0.4, 1.1],
	"volcanic": ["#f0b090", "#8c84a8", 0.7, 2.2], "basalt_coast": ["#c4ccd8", "#6c94c4", 0.5, 1.8],
	"bloom_thicket": ["#ffa0dc", "#a078e8", 0.75, 2.0], "glow_marsh": ["#8ceedc", "#6890e0", 0.75, 2.4], "violet_highlands": ["#d8a8ff", "#8478ec", 0.7, 1.6],
	"crystal_fields": ["#e0b8ff", "#84a0f4", 0.6, 1.3], "crimson_grove": ["#ff9c94", "#b070c4", 0.75, 2.0], "rust_desert": ["#ffb474", "#80a4e0", 0.7, 2.4],
	"mesa_lands": ["#ffbc84", "#78a8e8", 0.6, 1.3], "blue_moss": ["#94c4ff", "#6c80ec", 0.7, 2.0], "mushroom_forest": ["#d098ff", "#7c74dc", 0.75, 2.2],
	"sulfur_basin": ["#f8ec80", "#a4b478", 0.7, 2.0], "purple_swamp": ["#bc8cf0", "#7468c0", 0.75, 2.8], "blackwood": ["#9c8cd4", "#5c5cac", 0.7, 2.6],
	"glass_desert": ["#ffe8cc", "#80c8ec", 0.6, 2.2], "ember_fields": ["#ff9c68", "#a06c98", 0.7, 1.8], "pale_cap": ["#ece4ff", "#94a8f4", 0.7, 1.8], "pale_forest": ["#e8e4fc", "#98a8ec", 0.7, 2.0],
	"blossom_vale": ["#ffcfe6", "#8ca4fa", 0.55, 1.2], "windmeadow": ["#d8f0e4", "#5c9cf8", 0.55, 1.0], "elderwood": ["#c0ecdc", "#68acdc", 0.6, 1.9],
	"sunreed_plains": ["#ffe6b0", "#70a8f8", 0.6, 1.1], "golden_ridges": ["#ffdca0", "#6c98ec", 0.6, 1.2],
	"crystal_heights": ["#dcecff", "#6c94f4", 0.6, 1.2], "liftstone_reach": ["#e8bcff", "#8a80f4", 0.6, 1.2],
	"broken_expanse": ["#343060", "#17143a", 0.4, 0.9], "gloomwood": ["#2a3c84", "#1a1450", 0.65, 1.1], "storm_spires": ["#4a2c78", "#1c1244", 0.6, 0.8],
	"ember_wastes": ["#8a3420", "#30101c", 0.8, 1.0], "black_shores": ["#20284e", "#0e1028", 0.6, 0.9],
	"lantern_meadow": ["#ffd8a8", "#8c8ce4", 0.5, 1.5], "goldleaf_forest": ["#ffdc8c", "#80a4e4", 0.6, 1.8], "obsidian_highlands": ["#b89cd8", "#6460ac", 0.6, 1.6],
	"glassleaf_wood": ["#b4f0ec", "#74a4ec", 0.65, 1.8], "petrified_forest": ["#f4d4b4", "#90a4d4", 0.6, 1.8],
	"sulfur_plains": ["#f4c450", "#8c5824", 0.7, 1.1], "violet_veins": ["#d868b0", "#5c2058", 0.6, 1.0], "aurora_gardens": ["#a8f8e4", "#3c98d8", 0.6, 1.1],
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
	for r in ["light", "shine", "mist"]: o[r] = lerpf(m[r][i], m[r][i + 1], t)
	for r in ["haze", "haze_top", "cover", "cirrus"]: o[r] = m[r]
	return o

## The mood of a planet at a height, for worlds that have two airs.
static func at(p: Dictionary, up: float, y: float) -> Dictionary:
	var k := sunk(p, y)
	if k >= 1.0: return mood(p.id + "_deep", up)
	var m := mood(p.id, up)
	if k > 0.0:
		var d := mood(p.id + "_deep", up)
		for r in m: m[r] = lerp(m[r], d[r], k)
	return m

## What a kind of land does to the air: [horizon, overhead, strength, thickness]. Plain land changes nothing.
static func land(id: String) -> Array:
	var l: Array = LANDS.get(id, ["#ffffff", "#ffffff", 0.0, 1.0])
	return [lin(l[0]), lin(l[1]), l[2], l[3]]

## Gives a mood the colour of the land, fully by day and less in the evening.
static func tint(m: Dictionary, l: Array, up: float) -> void:
	var k: float = l[2] * lerpf(0.45, 1.0, smoothstep(0.02, 0.4, up))
	if k <= 0.001: return
	var bright := lerpf(0.13, 1.0, smoothstep(-0.2, 0.3, up))
	for r in ["hor", "side", "anti"]: m[r] = (m[r] as Color).lerp(l[0] * bright, k * (0.6 if r == "side" else 1.0))
	m.zen = (m.zen as Color).lerp(l[1] * bright, k)
	var h: Color = l[0]
	m.shade = (m.shade as Color).lerp(h * (m.shade as Color).get_luminance() / maxf(h.get_luminance(), 0.05), k * 0.3)
	m.under = (m.under as Color).lerp(l[0] * bright, k * 0.3)
	m.haze *= lerpf(1.0, l[3], k / l[2])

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
