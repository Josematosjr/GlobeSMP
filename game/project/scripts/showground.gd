class_name Showground
extends RefCounted
## Showpiece: a building game. Everybody gets the same theme, the same plot and any block there is, and when time is up
## all of them walk past every plot and give stars. What server and client share: the ground, the plots, what may be
## placed, and the jury. The words are in data/showground.json. The game itself: server/round_showpiece.gd and
## client/game_showpiece.gd.

enum {CHOOSE, BUILD, TOUR, END}
const SIZE := 26 ## a plot is so many blocks wide and long
const APART := 36 ## from the middle of one to the next in its row
const ROW := 19 ## the middle of a row from the middle of the way between the two
const HIGH := 48 ## and one may build so high
const DEEP := 3 ## and dig so deep
const FILL := 1200 ## the most blocks for one filling
const CHOICE := 14.0 ## seconds to choose a theme
const LOOK := 16.0 ## seconds in front of each plot
const TELL := 6.0 ## seconds for the stars
const NOT := ["loot", "defense", "nation_claim", "exchange", "stall", "games"] ## blocks with such a use would do something
const COLORS := ["#FFA63D", "#5CE1FF", "#8B5CF6", "#7BE07B", "#FF6B8A", "#FFD75C", "#4FA8FF", "#F2F5FF"]

static var _data := {}
static func data() -> Dictionary:
	if _data.is_empty(): _data = Data.read_json("showground")
	return _data
static func setting(id: String) -> Dictionary: return data().settings.get(id, data().settings.meadow)

# ------------------------------------------------------------------ the ground
static func cols(plots: int) -> int: return ceili(plots / 2.0)
## The middle of a plot, on its ground.
static func mid(i: int, plots: int) -> Vector3: return Vector3((floorf(i / 2.0) - (cols(plots) - 1) / 2.0) * APART, 1, ROW * (1 if i % 2 else -1))
static func corner(i: int, plots: int) -> Vector3i:
	var m := mid(i, plots)
	return Vector3i(int(m.x) - SIZE / 2, 0, int(m.z) - SIZE / 2)
## How one looks at this plot from the way.
static func turn(i: int) -> float: return PI if i % 2 else 0.0
static func holds(i: int, plots: int, p: Vector3i) -> bool: ## may something be built here, as part of this plot?
	var c := corner(i, plots)
	return p.x >= c.x and p.z >= c.z and p.x < c.x + SIZE and p.z < c.z + SIZE and p.y > -DEEP and p.y <= HIGH
static func plot_at(plots: int, p: Vector3) -> int:
	for i in plots: if holds(i, plots, Vector3i(floori(p.x), 1, floori(p.z))): return i
	return -1
## Where the n-th of so many people stands to look at a plot, a little above the way.
static func stand(i: int, plots: int, n: int, of: int) -> Vector3:
	return Vector3(mid(i, plots).x + (n - (of - 1) / 2.0) * minf(3.0, 26.0 / maxi(1, of)), 7.5, 4.5 * (1 if i % 2 == 0 else -1))

static func ground(y: int, set_: Dictionary) -> int: ## what a plot is made of before anybody comes
	return Data.bid(set_.top if y == 0 else set_.under) if y <= 0 else 0

static func build(st: Stage, plots: int, set_: Dictionary) -> void:
	var half := cols(plots) * APART / 2 + 3
	var way := Data.bid(set_.way)
	var trim := Data.bid(set_.trim)
	var long := ROW + SIZE / 2 + 4
	st.fill(Vector3i(-half, 0, -long), Vector3i(half, 0, long if plots > 1 else 7), way)
	for i in plots:
		var c := corner(i, plots)
		st.fill(c - Vector3i(1, DEEP + 1, 1), c + Vector3i(SIZE, 0, SIZE), trim)
		for y in range(-DEEP, 1): st.fill(c + Vector3i(0, y, 0), c + Vector3i(SIZE - 1, y, SIZE - 1), ground(y, set_))
		for x in [-2, SIZE + 1]: for z in [-2, SIZE + 1]:
			st.fill(c + Vector3i(x, 1, z), c + Vector3i(x, 2, z), trim)
			st.put(c.x + x, 3, c.z + z, Data.bid(set_.lamp))

# ------------------------------------------------------------------ what may be placed
static var _may := {}
static func may(item: String) -> bool:
	if not _may.has(item):
		var it: Dictionary = Data.item(item) if Data.items.has(item) else {}
		var n := Data.bid(it.places) if it.has("places") else 0
		_may[item] = n > 0 and not it.has("vehicle") and not Data.blocks[n].get("admin", false) and Data.blocks[n].get("use", "") not in NOT
	return _may[item]

# ------------------------------------------------------------------ the jury
## Three who know what they like, and say so before anybody starts. built: {place: block} of what differs from the empty plot.
## Each gives 1 to 5 stars, so it is worth building alone, and there is somebody to please when friends can't agree.
static func jury(built: Dictionary) -> Array:
	var kinds := {}
	var tall := 0
	var full := 0
	var fine := 0
	var light := false
	for p in built:
		var n: int = built[p]
		if n <= 0: continue
		var b: Dictionary = Data.blocks[n]
		if b.shape == "liquid": continue
		full += 1
		tall = maxi(tall, p.y)
		var k: String = b.get("of", b.id)
		kinds[k] = kinds.get(k, 0) + 1
		if b.shape != "cube": fine += 1
		if b.get("light", 0): light = true
	var some := kinds.keys().filter(func(k): return kinds[k] >= 3).size() # one of each is no pattern
	var most := 0
	for k in kinds: most = maxi(most, kinds[k])
	var big := _stars(sqrt(full / 1600.0) * 0.6 + minf(1.0, tall / 30.0) * 0.4)
	var bright := _stars(some / 13.0 * (1.0 if full == 0 or float(most) / full < 0.6 else 0.7))
	var cosy := _stars(sqrt(fine / 110.0) * 0.8 + (0.2 if light else 0.0))
	return [big, bright, cosy] if full > 0 else [1, 1, 1]
static func _stars(x: float) -> int: return clampi(1 + roundi(x * 4.0), 1, 5)

## All stars together: those of players count twice as much as those of the jury.
static func score(given: Array, jury_: Array) -> float:
	var sum := 0.0
	for n in given: sum += n * 2.0
	for n in jury_: sum += n
	return sum / maxf(1.0, given.size() * 2.0 + jury_.size())
