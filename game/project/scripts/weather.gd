class_name Weather
extends RefCounted
## The weather of every world. It follows only from the server's clock and the place, so all players see the same
## rain at the same time and nothing has to be sent. An admin can put another sky in its place for a while (/weather).
## Nothing here changes how anything plays.

const CELL := 2600.0 ## blocks from one front to the next
const SPAN := 420.0 ## seconds a front takes to come or go
const NONE := {"rain": 0.0, "snow": 0.0, "dust": 0.0, "ash": 0.0, "fog": 0.0, "storm": 0.0, "wind": 0.0}
const KINDS := {"clear": {"wind": 0.35}, "rain": {"rain": 0.75, "wind": 0.5}, "storm": {"rain": 1.0, "storm": 1.0, "wind": 1.0}, "snow": {"snow": 0.8, "wind": 0.4}, "dust": {"dust": 0.9, "wind": 1.0}, "fog": {"fog": 1.0, "wind": 0.2}}
const COLD := ["tundra", "ice_cap", "taiga", "frozen_sea", "pale_cap"]
const DRY := ["desert", "red_outback", "salt_flat", "canyonlands", "rust_desert", "glass_desert", "hex_barrens", "mesa_lands", "sulfur_basin", "ember_fields", "petrified_forest"]
const MISTY := ["temperate_forest", "taiga", "wetland", "rainforest", "redwood_forest", "karst_forest", "mangrove", "autumn_forest", "goldleaf_forest", "bloom_thicket", "glow_marsh", "mushroom_forest", "purple_swamp", "blackwood", "blue_moss", "pale_forest"]

static func _h(a: int, b: int, c: int, s: int) -> float:
	var n := (a * 374761393 + b * 668265263 + c * 1274126177 + s * 974634777) & 0xffffffff
	n = ((n ^ (n >> 13)) * 1103515245 + 12345) & 0xffffffff
	n = ((n ^ (n >> 15)) * 668265263) & 0xffffffff
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0

## 0 to 1, changes slowly over the land and with time, and joins where the world closes in itself.
static func front(p: Dictionary, x: float, z: float, t: float, s: int) -> float:
	var n := maxi(4, roundi(float(p.width) / CELL))
	var u := x / float(p.width) * n - t / SPAN * 0.7
	var v := z / CELL
	var w := t / SPAN
	var a := floori(u); var b := floori(v); var c := floori(w)
	var fu := smoothstep(0.0, 1.0, u - a); var fv := smoothstep(0.0, 1.0, v - b); var fw := smoothstep(0.0, 1.0, w - c)
	var o := 0.0
	for i in 8:
		var k := (fu if i & 1 else 1.0 - fu) * (fv if i & 2 else 1.0 - fv) * (fw if i & 4 else 1.0 - fw)
		if k > 0.0: o += k * _h(posmod(a + (i & 1), n), b + ((i >> 1) & 1), c + (i >> 2), s)
	return o

## Weather of a place, 0 to 1 each. forced: an admin's choice, one of KINDS, or "".
static func at(p: Dictionary, biome: String, x: float, y: float, z: float, t: float, forced := "") -> Dictionary:
	var o := NONE.duplicate()
	if p.kind == "station" or p.id == "luna": return o
	if p.id == "ashka": o.ash = 0.45
	if forced != "":
		o.merge(KINDS[forced], true)
		return o
	var f := front(p, x, z, t, 11 + Data.planet_index[p.id])
	var wet := smoothstep(0.58, 0.69, f)
	o.wind = 0.3 + 0.5 * smoothstep(0.5, 0.85, f)
	if p.get("floating", false): return _sky(p, biome, y, t, x, f, wet, o)
	match p.id:
		"ashka": o.ash = 0.45 + 0.55 * wet
		"mirel": o.snow = wet * 0.8
		_:
			if biome in DRY: o.dust = smoothstep(0.6, 0.71, f)
			elif biome in COLD or (biome in ["mountains", "redstone_mountains"] and y > 165.0): o.snow = wet
			else:
				o.rain = wet
				o.storm = smoothstep(0.7, 0.8, f)
			o.wind = maxf(o.wind, maxf(o.dust, o.storm))
			if biome in MISTY: # mornings in the forest
				var h := Space.local_time(p, x, t) * 24.0
				o.fog = smoothstep(0.45, 0.7, front(p, x, z, t, 77)) * smoothstep(4.0, 5.5, h) * (1.0 - smoothstep(7.5, 9.5, h)) * (1.0 - wet)
	return o

## Worlds over a sea of clouds: wind and sun above the sea of clouds, showers now and then, and storms where stormglass grows.
## Under the clouds it rains more often than not.
const STORMY := {"crystal_heights": 0.66, "storm_spires": 0.34, "broken_expanse": 0.46, "gloomwood": 0.60, "black_shores": 0.52, "ember_wastes": 0.80} ## where storms begin: the lower, the more of them
static func _sky(p: Dictionary, biome: String, y: float, t: float, x: float, f: float, wet: float, o: Dictionary) -> Dictionary:
	var from: float = STORMY.get(biome, 0.9)
	o.storm = smoothstep(from, from + 0.12, f)
	if Space.sunk(p, y):
		o.rain = maxf(o.storm, smoothstep(from - 0.12, from + 0.04, f) * 0.7)
		o.fog = 0.55 * (1.0 - o.storm) if biome == "gloomwood" else 0.0
		o.wind = maxf(0.35, o.storm)
	else:
		o.rain = maxf(o.storm * 0.8, wet * 0.6)
		var h := Space.local_time(p, x, t) * 24.0
		o.fog = 0.3 * smoothstep(4.5, 6.0, h) * (1.0 - smoothstep(7.0, 9.0, h)) * (1.0 - o.rain) if biome in ["blossom_vale", "elderwood"] else 0.0
		o.wind = maxf(0.75 if biome in ["windmeadow", "sunreed_plains"] else 0.45, maxf(o.storm, o.wind))
	return o

const SLOT := 8.0 ## seconds
const YARD := 700.0 ## blocks: at most one flash in each square of this size and slot
## Where lightning strikes around a place in the slot of time t: [x, z, moment] each. storm: how strong it is, when that is known already.
static func strikes(p: Dictionary, x: float, z: float, t: float, forced := "", storm := -1.0) -> Array:
	var out := []
	var n := maxi(4, roundi(float(p.width) / YARD))
	var size := float(p.width) / n
	var slot := floori(t / SLOT)
	for i in 9:
		var a := floori(x / size) + i % 3 - 1
		var b := floori(z / size) + i / 3 - 1
		var k := posmod(a, n)
		var sx := (a + 0.15 + 0.7 * _h(k, b, slot, 501)) * size
		var sz := (b + 0.15 + 0.7 * _h(k, b, slot, 502)) * size
		var s := storm * 1.6 if storm >= 0.0 else 1.0 if forced == "storm" else (0.0 if forced != "" else smoothstep(0.7, 0.8, front(p, sx, sz, t, 11 + Data.planet_index[p.id])))
		if _h(k, b, slot, 503) < 0.13 * s: out.append([sx, sz, (slot + 0.9 * _h(k, b, slot, 504)) * SLOT])
	return out
