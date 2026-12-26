class_name Stall
extends RefCounted
## Stalls of players: rules shared by both sides. A stall is a trade counter (the block with "use": "stall"). What stands on
## it, who owns it and what it buys is kept by server/part_stalls.gd.

const GOODS := 12 ## different things for sale
const WANTS := 6 ## different things it buys
const KEPT := 24 ## stacks it bought and holds until the owner comes
const TOP := 100000 ## the highest price of one thing
const RENT := 30 ## credits a day for a stall in a town
const DAYS := 7 ## as far ahead as one can pay
const IN_ALL := 2 ## rented stalls of one player, never two in the same town
const TITLE := 28
const TABLES := 10.0 ## dishes on tables this near may be sold by the serving
const DAY := 86400.0

static func is_one(id: int) -> bool: return id > 0 and Data.blocks[id].get("use", "") == "stall"
static func price(v: Variant) -> int: return clampi(int(v), 1, TOP)
## What the nation of this land keeps of a sale.
static func tax(sum: int, percent: int) -> int: return sum * clampi(percent, 0, 100) / 100
## Nobody sells what belongs to a game or is bound to a person.
static func sellable(i: Variant) -> bool: return i != null and Data.items.has(i[0]) and not Data.item(i[0]).get("bound", false)
