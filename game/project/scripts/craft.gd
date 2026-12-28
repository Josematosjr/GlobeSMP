class_name Craft
extends RefCounted
## How things are sorted where they are made or taken, and how to make something together with the parts that are missing.
## Everything comes from the data: a new item lands in a shelf by its kind (ItemInfo.kind), nothing is written here for it.

## [id, name, the item that stands for it, [kinds in it]]. The last one takes whatever no other one wants.
const SHELVES := [
	["tools", "Tools", "iron_pickaxe", ["Tool", "Item", "Mining", "Instrument", "Record", "Music"]],
	["combat", "Combat", "iron_sword", ["Weapon", "Worn on the left arm", "Ammunition", "To throw", "Defense", "Nation"]],
	["build", "Building", "oak_planks", ["Block", "Building piece", "Door"]],
	["home", "Home", "oak_chair", ["Furniture", "Light"]],
	["food", "Food", "bread", ["Food", "Meal to share", "Ingredient", "Seeds"]],
	["travel", "Travel", "rover", ["Spaceship", "Land vehicle", "Boat", "Vehicle", "Worn on the head", "Worn on the body", "Worn on the back"]],
	["nature", "Nature", "poppy", ["Plant", "Ore", "Mineral", "Geode"]],
	["parts", "Materials", "iron_ingot", ["Material", "Part"]],
]
## Heads over the parts of a shelf where the kind alone says too little.
const TOOLS := {"pickaxe": "Pickaxes and drills", "axe": "Axes and saws", "shovel": "Shovels", "hoe": "Hoes", "shears": "Shears"}
const FIRST := ["Pickaxes and drills", "Axes and saws", "Shovels", "Hoes", "Shears", "Other tools", "Gear", "Weapons", "Shields", "Ammunition", "Ships", "Boats", "On land"] ## these heads come first, in this order
const LAST := ["Mining", "Music"]
const MADE_OF := ["wood", "stone", "iron", "steel", "titanium", "tungsten"] ## from the first to the best
const MOST := 600 ## recipes looked at for one plan

static var _made: Dictionary = {} ## item -> recipes that make it

static func shelf(id: String) -> String:
	var k := ItemInfo.kind(id)
	for s in SHELVES: if k in s[3]: return s[0]
	return "parts"

static func part_of(id: String) -> String:
	var k := ItemInfo.kind(id)
	if k == "Tool": return TOOLS.get(Data.item(id).get("tool", ""), "Other tools")
	return {"Item": "Gear", "Block": "Blocks", "Building piece": "Fences, stairs and more", "Door": "Doors", "Weapon": "Weapons", "Worn on the left arm": "Shields", "To throw": "To throw", "Instrument": "Music", "Record": "Music",
		"Worn on the head": "To wear", "Worn on the body": "To wear", "Worn on the back": "To wear", "Spaceship": "Ships", "Boat": "Boats", "Land vehicle": "On land", "Vehicle": "On land",
		"Plant": "Plants", "Material": "Materials", "Part": "Parts for machines", "Light": "Lights", "Meal to share": "Meals to share", "Ingredient": "Ingredients", "Ore": "Ores", "Mineral": "Minerals", "Geode": "Geodes"}.get(k, k)

static func heads(l: Array) -> Array:
	return FIRST.filter(func(h): return h in l) + l.filter(func(h): return not h in FIRST and not h in LAST) + LAST.filter(func(h): return h in l)

## Things that share one tile: those that only differ in colour or material, and the same tool from wood to tungsten.
static func family(id: String) -> String:
	var it := Data.item(id)
	if it.has("tool") or it.has("weapon") or it.has("arm"):
		for m in MADE_OF: if id.begins_with(m + "_"): return "of:" + id.trim_prefix(m + "_")
	return ItemInfo.family(id)
## Its place among its family.
static func rank(id: String) -> int:
	for i in MADE_OF.size(): if id.begins_with(MADE_OF[i] + "_"): return i
	return 0

static func made(id: String) -> Array:
	if _made.is_empty():
		for r in Data.recipes:
			if not _made.has(r.out.item): _made[r.out.item] = []
			_made[r.out.item].append(r)
	return _made.get(id, [])

## Everything a player has to make, one after the other, to end up with recipe r: [[recipe id, times], ...], or [] when
## something is missing that can't be made from what they carry. at(station) says whether that station is close by.
static func steps(slots: Array, r: Dictionary, at: Callable, times := 1) -> Array:
	var have := {}
	for i in mini(slots.size(), Game.INV): if slots[i] != null: have[slots[i][0]] = have.get(slots[i][0], 0) + slots[i][1]
	var out := []
	return out if _go(have, r, times, 3, [r.out.item], at, out, [MOST]) else []

static func _go(have: Dictionary, r: Dictionary, times: int, deep: int, on: Array, at: Callable, out: Array, left: Array) -> bool:
	left[0] -= 1
	if left[0] < 0 or r.station not in ["hand", "crafting_table"] or not at.call(r.station): return false
	for i in r["in"]:
		var want: int = int(i.count) * times
		if _count(have, i.item) < want and (deep == 0 or not _more(have, i.item, want, deep, on, at, out, left)): return false
		for id in have.keys():
			if want <= 0: break
			if not Data.matches(i.item, id): continue
			var n := mini(want, have[id])
			have[id] -= n
			want -= n
	have[r.out.item] = have.get(r.out.item, 0) + int(r.out.count) * times
	out.append([r.id, times])
	return true

static func _more(have: Dictionary, item: String, want: int, deep: int, on: Array, at: Callable, out: Array, left: Array) -> bool:
	for id in Data.groups.get(item, [item]):
		if id in on: continue
		for q in made(id):
			var h := have.duplicate()
			var o := out.duplicate()
			if not _go(h, q, ceili(float(want - _count(have, item)) / int(q.out.count)), deep - 1, on + [id], at, o, left) or _count(h, item) < want: continue
			have.clear()
			have.merge(h)
			out.clear()
			out.append_array(o)
			return true
	return false

static func _count(have: Dictionary, item: String) -> int:
	var n := 0
	for id in have: if Data.matches(item, id): n += have[id]
	return n
