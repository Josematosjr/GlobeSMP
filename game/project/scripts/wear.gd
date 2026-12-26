class_name Wear
extends RefCounted
## Clothes and accessories as things one owns. Client and server both use this.
## A piece is [slot, number in Look's list, colour, colour, colour], such as ["outfit", 1, 0, 3, 8] or ["ear_gear", 4].
## Everybody owns what they chose at the start. More comes from the shops (prices: data/wardrobe.json), and a wardrobe
## is where one changes. Species, gender, hair, face and skin are never part of it.

const SLOTS := ["outfit", "head", "ear_gear", "neck", "back", "shoulder", "waist", "emblem"]
const TITLES := {"outfit": "Clothes", "head": "Head", "ear_gear": "Ears", "neck": "Neck", "back": "Back", "shoulder": "Shoulders", "waist": "Waist", "emblem": "Badge"}

static func names(slot: String) -> Array:
	return {"outfit": Look.OUTFITS, "head": Look.HEADS, "ear_gear": Look.EAR_GEAR, "neck": Look.NECKS, "back": Look.BACKS, "shoulder": Look.SHOULDERS, "waist": Look.WAISTS, "emblem": Look.EMBLEMS}[slot]

## The colours a piece brings along, as keys of a Look.
static func dyes(slot: String, v: int) -> Array:
	match slot:
		"outfit": return ["c1", "c2", "c3"]
		"neck": return ["neck_c"] if v in [1, 2, 3, 5, 7] else []
		"back": return ["back_c"] if v else []
		"head": return ["back_c"] if v == 4 else (["head_c"] if v >= 7 else [])
	return []
