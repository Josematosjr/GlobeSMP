class_name Farm
## Rules of farming that both sides use, so what a player sees is what the server allows. The data is made by
## design/tools/farm.py; the server's part is server/part_farm.gd.

const SOIL := ["dirt", "mud", "oruna_soil", "coarse_dirt", "moss_block"] ## and every kind of turf
const WATER := 4 ## farmland this near to water is wet
const DRY := 1.7 ## how much longer plants take on dry farmland
const SHORN := 1 ## bits of an animal's look, as everybody is told: shorn, eating, young
const HANGING := ["vines", "hanging_vines", "glow_vine", "roots", "icicle"]

static func is_field(bl: Dictionary) -> bool: return bl.id == "farmland" or bl.id == "farmland_wet"
## Can a hoe make farmland of this?
static func is_soil(bl: Dictionary) -> bool:
	return bl.id in SOIL or (bl.get("pattern") == "grass" and not is_field(bl)) or (bl.get("tool") == "shovel" and "soil" in bl.get("groups", []))
static func is_log(bl: Dictionary) -> bool: return bl.get("pattern") == "log" and bl.id.ends_with("_log")
static func is_leaf(bl: Dictionary) -> bool: return bl.get("pattern") == "leaves" and bl.shape == "cube"
static func grows(bl: Dictionary) -> bool: return bl.has("grows_to") or bl.has("tree")

## Can this plant stand on this ground?
static func roots(plant: Dictionary, ground: Dictionary) -> bool:
	if plant.get("bed", false): return is_field(ground)
	if plant.has("tree"): return ground.get("tool") == "shovel"
	return ground.solid

static func wet(w: GlobeWorld, x: int, y: int, z: int) -> bool:
	for h in [y, y + 1]: for dz in range(-WATER, WATER + 1): for dx in range(-WATER, WATER + 1):
		if Data.watery(w.get_block(x + dx, h, z + dz)): return true
	return false

## Why nothing can be planted here, or "" when it can. x, y, z is where the plant would stand.
static func refuses(w: GlobeWorld, plant: Dictionary, x: int, y: int, z: int) -> String:
	var g: Dictionary = Data.blocks[maxi(0, w.get_block(x, y - 1, z))]
	if roots(plant, g): return ""
	if plant.get("bed", false): return "Seeds need farmland. Use a hoe on soil first."
	return "Saplings need soil." if plant.has("tree") else "This needs firm ground."
