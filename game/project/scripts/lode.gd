class_name Lode
extends RefCounted
## The miner's path, the same on both sides: what a level is worth, what geodes hold, what the rock finder hears.
## Data: data/miner.json. The level is that of the reputation path "miner", so there is no second count of anything.

static var _d := {}
static var _ore := {} ## block number -> what it gives, "" for a block that is no ore
static func d() -> Dictionary:
	if _d.is_empty(): _d = JSON.parse_string(FileAccess.get_file_as_string("res://data/miner.json"))
	return _d

## What an ore gives, "" for anything else.
static func ore(id: int) -> String:
	if not _ore.has(id):
		var b: Dictionary = Data.blocks[id] if id > 0 else {}
		var got: String = b.drops[0].item if b.get("pattern", "") == "ore" and not b.get("drops", []).is_empty() else ""
		_ore[id] = got if d().ores.has(got) else ""
	return _ore[id]

static func rock(id: int) -> bool: return id > 0 and Data.blocks[id].get("tool") == "pickaxe" and Data.blocks[id].get("pattern", "") in ["stone", "ore", "marble", "noise"] and int(Data.blocks[id].get("tier", 0)) > 0

# ------------------------------------------------------------------ what a level is worth
static func more(level: int) -> float: return float(d().perks.more) * level ## chance of a second piece
static func care(level: int) -> float: return float(d().perks.care) * level ## chance that a tool doesn't wear
static func reach(level: int) -> int: return int(d().perks.reach) + level ## of the rock finder, in blocks
static func luck(level: int) -> float: return float(d().chance) * (1.0 + float(d().perks.luck) * level) ## of a geode in a stone
static func hears(level: int) -> Array: return d().ores.keys().filter(func(k): return int(d().ores[k][0]) <= level)
## What the next level brings besides a little more of everything, "" for nothing new.
static func news(level: int) -> String:
	var out: Array = d().ores.keys().filter(func(k): return int(d().ores[k][0]) == level).map(func(k): return Data.item_name(k).trim_prefix("Raw "))
	var t := "The rock finder hears %s" % ", ".join(out) if not out.is_empty() else ""
	if int(d().refine.level) == level: t += (". " if t else "") + "Refining at the bench"
	return t

# ------------------------------------------------------------------ geodes
static func geode_at(planet: Dictionary, y: int) -> String:
	if planet.kind in ["moon", "belt"]: return "star_geode"
	return "deep_geode" if y < int(d().below) else "geode"

## What is inside: [mineral, gem or ""]. a and b: 0 to 1, thrown by the server.
static func inside(geode: String, a: float, b: float) -> Array:
	var g: Dictionary = d().geodes[geode]
	return [_pick(g.minerals, a), _pick(g.gems, b)]
static func _pick(list: Array, k: float) -> String: # out of 100, what is missing to 100 is nothing
	var left := k * 100.0
	for q in list:
		left -= float(q[1])
		if left < 0.0: return q[0]
	return ""
static func minerals() -> Array:
	var out := []
	for g in d().geodes: for m in d().geodes[g].minerals: out.append(m[0])
	return out

# ------------------------------------------------------------------ the bench
static func ingot(raw: String) -> String:
	if not raw.begins_with("raw_"): return ""
	var id := raw.trim_prefix("raw_") + "_ingot"
	return id if Data.items.has(id) else ""
