class_name ItemInfo
extends RefCounted
## Everything a player may want to know about an item, worked out from its data. A new item needs no code here:
## `info` is its sentence and `stats` [{"icon", "text"}] holds whatever has no field of its own.

const TOOLS := {"pickaxe": "stone and ore", "axe": "wood", "shovel": "soft ground", "hoe": "crops and leaves", "shears": "leaves and plants"}
const LEVELS := ["", "wooden", "stone", "iron", "titanium"] ## tool tiers
const KINDS := {"ingot": "Material", "lump": "Material", "gem": "Material", "stick": "Material", "gear": "Part", "plate": "Part", "part": "Part", "cell": "Part", "food": "Food", "seed": "Seeds", "helmet": "Headwear", "suit": "Clothing", "tank": "Gear"}
static var uses := {} ## item -> [names of what is made from it]
static var ore_of := {} ## tool level -> name of the hardest ore it can take
static var asked := {} ## item -> stats, all of it only depends on the data

## The line under the name: what sort of thing it is.
static func kind(id: String) -> String:
	var it := Data.item(id)
	if it.has("type"): return it.type
	if it.has("tool"): return "Weapon" if it.tool == "sword" else "Tool"
	if it.has("vehicle"): return {"ship": "Spaceship", "rover": "Land vehicle", "submersible": "Boat", "boat": "Boat"}.get(it.vehicle.get("kind", ""), "Vehicle")
	if it.has("slot"): return {"head": "Worn on the head", "body": "Worn on the body", "back": "Worn on the back"}.get(it.slot, "Worn")
	if float(it.get("food", 0)) > 0: return "Food"
	if it.has("block"):
		var b: Dictionary = Data.blocks[it.block]
		if b.pattern == "ore": return "Ore"
		if b.shape == "cross": return "Light" if int(b.light) > 6 and b.pattern == "leaves" and b.id.ends_with("torch") else "Plant"
		return "Block"
	return KINDS.get(it.get("icon", ""), "Item")

## Things that only differ in colour or material have the same family, and share a button where things are made.
const ALIKE := ["concrete", "wool", "dye", "planks", "bricks"]
static func family(id: String) -> String:
	var f: String = Data.item(id).get("family", "")
	if f != "": return f
	for a in ALIKE: if id.ends_with("_" + a): return a
	return "polished" if id.begins_with("polished_") else id

static func about(id: String) -> String:
	var it := Data.item(id)
	return it.info if it.get("info", "") != "" else used_for(id)

## "Used to make Furnace, Stone Bricks and 4 more."
static func used_for(id: String) -> String:
	if uses.is_empty():
		for r in Data.recipes:
			for i in r["in"]:
				for q in Data.groups.get(i.item, [i.item]):
					if not uses.has(q): uses[q] = []
					var n := Data.item_name(r.out.item)
					if n not in uses[q]: uses[q].append(n)
	var l: Array = uses.get(id, [])
	match l.size():
		0: return ""
		1: return "Used to make %s." % l[0]
		2: return "Used to make %s and %s." % l
		3: return "Used to make %s, %s and %s." % l
	return "Used to make %s, %s and %d more." % [l[0], l[1], l.size() - 2]

## [[icon, text]], what the item does in numbers.
static func stats(id: String) -> Array:
	if asked.has(id): return asked[id]
	var it := Data.item(id)
	var out := []
	var num := func(v: float) -> String: return ("%.1f" % v).trim_suffix(".0")
	if it.has("damage") and float(it.damage) > 0:
		out.append(["damage", "%s damage" % num.call(float(it.damage))])
		out.append(["speed", "%s %s a second" % [num.call(Game.pace(it)), "hit" if Game.pace(it) == 1.0 else "hits"]])
	if it.has("tool") and it.tool != "sword" and float(it.get("speed", 1)) > 1: out.append(["tool", "Breaks %s %s times faster" % [" and ".join(([it.tool] + it.get("tools", [])).map(func(q): return TOOLS.get(q, "some blocks"))), num.call(float(it.speed))]])
	if it.has("area"): out.append(["box", {"face": "3 by 3 blocks at once", "tunnel": "2 blocks at once", "trunk": "A whole trunk at once"}.get(it.area, "")])
	if it.get("tool", "") == "pickaxe" and ores().get(int(it.get("tier", 0)), "") != "": out.append(["star", "Strong enough for %s" % ores()[int(it.tier)]])
	if float(it.get("food", 0)) > 0: out.append(["food", "Restores %s food" % num.call(float(it.food))])
	if float(it.get("heal", 0)) > 0: out.append(["heart", "Heals %s health" % num.call(float(it.heal))])
	if it.has("armor"): out.append(["armor", "Blocks %d%% of damage" % (int(it.armor) * 4)])
	if float(it.get("breath_seconds", 0)) > 0: out.append(["air", "%s more air" % span(float(it.breath_seconds))])
	if float(it.get("fuel", 0)) >= 1: out.append(["fuel", "Smelts %s" % ("1 item" if int(it.fuel) == 1 else "%d items" % int(it.fuel))])
	if it.has("tank"): for cell in it.tank: out.append(["fuel", "%s: %s" % [Data.item_name(cell), amount(it, int(it.tank[cell]))]])
	if it.has("vehicle"):
		var v: Dictionary = it.vehicle
		var fast := float(v.get("speed_high", v.get("speed_mps", 0)))
		if fast > 0: out.append(["speed", "Up to %s metres a second" % Kit.commas(int(fast))])
		if int(v.get("seats", 0)) > 0: out.append(["seat", "1 seat" if int(v.seats) == 1 else "%d seats" % int(v.seats)])
		if int(v.get("cargo", 0)) > 0: out.append(["box", "Hold with %d slots" % int(v.cargo)])
	if it.has("block"): _block(Data.blocks[it.block], out)
	for q in it.get("stats", []): out.append([q.get("icon", "star"), q.text])
	if Data.rules.sell_prices.has(id): out.append(["trade", "Sells for %s" % Kit.money(int(Data.rules.sell_prices[id]))])
	asked[id] = out
	return out

static func _block(b: Dictionary, out: Array) -> void:
	var h := float(b.get("hardness", 1))
	var tool_ = b.get("tool")
	var tier := int(b.get("tier", 0))
	if h < 0: out.append(["durability", "Can't be broken"])
	elif tool_ != null and tier > 0:
		var level: String = LEVELS[mini(tier, 4)]
		out.append(["tool", "Needs %s %s %s" % ["an" if level[0] in "aeiou" else "a", level, tool_] + (" or better" if tier < 4 else "")])
	elif tool_ != null and h > 0.3: out.append(["tool", "Quickest with %s %s" % ["an" if String(tool_)[0] in "aeiou" else "a", tool_]])
	if int(b.get("light", 0)) > 0: out.append(["light", "Gives %s light" % ("a little" if int(b.light) < 6 else ("some" if int(b.light) < 11 else "bright"))])
	if float(b.get("grow_minutes", 0)) > 0: out.append(["time", "Grows in %s" % span(float(b.grow_minutes) * 60.0)])

static func ores() -> Dictionary:
	if ore_of.is_empty():
		for b in Data.blocks: # the first one listed for each level is the best known
			if b.get("pattern", "") == "ore" and not ore_of.has(int(b.tier)): ore_of[int(b.tier)] = b.name
	return ore_of

## What a wear or a filling of n means for this item.
static func amount(it: Dictionary, n: int) -> String:
	match it.get("gear", ""):
		"jet": return "%d seconds of flight" % (n / 10)
		"glider": return "%s of flight" % span(n)
	return "%s blocks" % Kit.commas(n) if it.has("tank") else "%s uses" % Kit.commas(n)

static func span(sec: float) -> String:
	if sec < 90: return "%d seconds" % int(sec)
	return "%d minutes" % roundi(sec / 60.0)

## The stats side by side as small pictures with text, breaking into lines.
static func row(id: String, px := 13, col := Kit.TEXT) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 14)
	f.add_theme_constant_override("v_separation", 3)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in stats(id): f.add_child(line(s, px, col))
	return f
static func line(s: Array, px := 13, col := Kit.TEXT) -> HBoxContainer:
	var h := Kit.row([Kit.icon(Glyph.tex(s[0] if Glyph.ART.has(s[0]) else "star"), px + 3), Kit.label(s[1], px, col)], 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h
