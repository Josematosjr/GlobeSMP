class_name Meals
## Dishes that several people share, the same on both sides. Made by design/tools/meals.py, rules in CONTRACTS.md section 6.
## In the bag the wear of a dish is its servings left. On the table it is a block, "left" says how many are still in it.

const NEAR := 24.0 ## who sees that somebody serves, and how far the host may be while strangers eat
const STOVE := 6.5 ## how far the cook may walk from the stove
const MILK := {"cow": true, "goat": true, "shale_goat": true} ## animals that give milk
const ALONE := 120.0 ## seconds without hunger after a serving
const EACH := 60.0 ## more for everybody else who ate from the same dish
const MOST := 360.0

static func dish(id: int) -> Dictionary: ## the block if it is a dish on a table, or {}
	if id <= 0: return {}
	var b: Dictionary = Data.blocks[id]
	return b if b.has("servings") and int(b.left) > 0 else {}

## The block of a dish with so many servings left, 0 when it is empty.
static func block(id: String, turn: int, left: int) -> int:
	if left <= 0: return 0
	var b: Dictionary = Data.blocks[Data.bid(id)]
	return Data.turned(b.num, turn, "" if left >= int(b.servings) else "left%d" % left)

## How long nobody gets hungry who ate from a dish that so many people shared.
static func fed(people: int) -> float: return minf(MOST, ALONE + EACH * maxi(0, people - 1))
