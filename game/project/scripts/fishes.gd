class_name Fishes
extends RefCounted
## Rules of fishing that both sides share. The fish: data/fish.json.

const RARE := ["", "Common", "Uncommon", "Rare", "Legend"]
const TONE := ["", "#b9c7d6", "#7fd66a", "#6fb4ff", "#ffc24a"]
const WEIGHT := [0, 60, 22, 6, 1]
const FIRST := [0, 4, 10, 30, 80] ## credits for the first one of its kind
const WINDOW := 1.6 ## seconds to answer a bite
const FAR := 26.0
const GRAVITY := 18.0

static var list := []
static var by_id := {}

static func start() -> void:
	if not list.is_empty(): return
	list = JSON.parse_string(FileAccess.get_file_as_string("res://data/fish.json")).fish
	for f in list: by_id[f.id] = f

static func bites(world: String, biome: String, night: bool) -> Array:
	return list.filter(func(f): return f.world == world and biome in f.biomes and f.get("when", "night" if night else "day") == ("night" if night else "day"))

static func water(w: GlobeWorld, x: int, y: int, z: int) -> bool:
	var id := w.get_block(x, y, z)
	return id > 0 and Data.blocks[id].get("shape") == "liquid" and "water" in Data.blocks[id].id

## The surface under a throw: {"pos": [x, y, z]} or {} when it lands on something dry. from: [x, y, z], dir: where one looks.
static func throw(w: GlobeWorld, width: int, from: Array, dir: Vector3) -> Dictionary:
	var v := dir * 15.0 + Vector3(0, 4.0, 0)
	var at := Vector3.ZERO
	for i in 60:
		at += v * 0.05
		v.y -= GRAVITY * 0.05
		var x := posmod(int(floor(from[0] + at.x)), width)
		var y := int(floor(from[1] + at.y))
		var z := int(floor(from[2] + at.z))
		if water(w, x, y, z):
			while water(w, x, y + 1, z): y += 1
			return {"pos": [fposmod(from[0] + at.x, width), y + 0.9, from[2] + at.z]}
		var id := w.get_block(x, y, z)
		if id > 0 and Data.blocks[id].get("solid", false): return {}
	return {}

## The pull of a hooked fish while somebody reels. st: {"near" 1 far to 0 landed, "strain" 0 to 1}. True while it goes on.
static func pull(st: Dictionary, fight: int, reel: bool, surge: bool, dt: float) -> bool:
	if reel:
		st.strain += dt * (0.2 + 0.1 * fight) * (2.0 if surge else 0.8)
		st.near -= dt * (0.5 - 0.07 * fight) * (0.25 if surge else 1.0)
	else:
		st.strain = maxf(0.0, st.strain - dt * 0.85)
		st.near = minf(1.25, st.near + dt * 0.035 * fight * (2.0 if surge else 1.0))
	return st.strain < 1.0 and st.near > 0.0
