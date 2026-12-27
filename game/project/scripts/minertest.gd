extends "res://scripts/hometest.gd"
## A miner's bench, geodes, ore and the rock finder with two players, run by tools/test_miner.sh. Part two comes after
## the server died without warning.

var found := {}
var seen := [] ## [message, item] of what happens at benches
var pts := 0.0

func _news(k: String, d: Variant) -> void:
	super(k, d)
	match k:
		"miner_found": found = d
		"miner_work", "miner_open": seen.append([k, d[4]])
		"rep": pts = float(d.pts.get("miner", 0.0))

func _ready() -> void:
	Repute.start()
	super()

## The points when nothing is on its way any more.
func calm() -> float:
	var was := -1.0
	while was != pts:
		was = pts
		await rest(2.5)
	return pts

func bench() -> void: Net.act("miner_bench", [at.x, at.y, at.z])
func opened() -> int: return found.values().reduce(func(a, b): return a + b, 0)
func wearing() -> int: return inv[0][2] if inv and inv[0] != null else 0

func one_ann() -> void:
	cmd("fill %d %d %d %d %d %d stone" % [at.x - 12, at.y - 1, at.z - 12, at.x + 12, at.y - 1, at.z + 12])
	await go(0, 0, 3)
	await put("miners_bench", 0, 0, 0)
	ok("the bench stands", await now(0, 0, 0, "miners_bench"), see(0, 0, 0))
	await take("coal", 10)
	await take("raw_iron", 9)
	bench()
	ok("refining takes some experience", await wait(func(): return chat.any(func(t): return "Refining takes a Miner" in t), 3) and count("raw_iron") == 9)
	await take("geode", 9)
	await take("deep_geode", 9)
	bench()
	await rest(0.5)
	await go(0, 0, 11)
	await rest(1.8)
	ok("who walks away keeps the geode", count("deep_geode") == 9 and opened() == 0, "%d, %d" % [count("deep_geode"), opened()])
	await go(0, 0, 3)
	print("SCENE geodes")
	for i in 17:
		await hold("deep_geode" if i < 9 else "geode")
		bench()
		if not await wait(func(): return opened() == i + 1, 5): break
	ok("every geode gives a mineral", opened() == 17 and count("deep_geode") == 0 and count("geode") == 1 and Lode.minerals().reduce(func(a, m): return a + count(m), 0) == 17, str(found))
	ok("and makes a better miner", await wait(func(): return Repute.level(pts) >= 2, 3), str(pts))
	await hold("raw_iron")
	bench()
	ok("now four raw metal and one coal give five ingots", await wait(func(): return count("iron_ingot") == 5, 6) and count("raw_iron") == 5 and count("coal") == 9, "%d ingots, %d raw, %d coal" % [count("iron_ingot"), count("raw_iron"), count("coal")])
	bench()
	await wait(func(): return count("iron_ingot") == 10, 6)
	await rest(0.3)
	bench()
	ok("one piece of ore is not enough", await wait(func(): return chat.any(func(t): return "at a time" in t), 3) and count("raw_iron") == 1)
	await put(found.keys()[0], 2, 0, 0)
	ok("a mineral stands on the ground", await now(2, 0, 0, found.keys()[0]), see(2, 0, 0))
	await take("rock_finder")
	var was := wearing_of("rock_finder")
	Net.act("miner_ping", [])
	Net.act("miner_ping", [])
	await rest(0.6)
	ok("the rock finder wears, not faster than one can listen", wearing_of("rock_finder") == was - 1, "%d, %d" % [was, wearing_of("rock_finder")])
	await ore()

func wearing_of(id: String) -> int:
	for q in inv: if q != null and q[0] == id: return q[2]
	return 0

func ore() -> void: # some that grew there, and some that somebody put there
	var spots := []
	for x in range(-24, 25): for z in range(-24, 25): for y in range(30, 90):
		if spots.size() < 12 and Lode.ore(maxi(0, W.get_block(at.x + x, y, at.z + z))) in ["raw_iron", "raw_copper", "raw_tin", "raw_silver"]: spots.append(Vector3i(x, y - at.y, z))
	await take("tungsten_pickaxe")
	var before := pts
	var dug := 0
	for q in spots:
		await go(q.x, q.y + 1.0, q.z)
		await smash(q.x, q.y, q.z)
		if see(q.x, q.y, q.z) == "air": dug += 1
	await calm()
	ok("ore that grew there makes a better miner", dug > 4 and pts > before + dug * 0.25, "%d dug, %.1f to %.1f" % [dug, before, pts])
	before = pts
	await go(0, 0, 3)
	for i in 4:
		cmd("setblock %d %d %d gold_ore" % [at.x + 1, at.y, at.z + 2])
		await now(1, 0, 2, "gold_ore")
		await smash(1, 0, 2)
	await calm()
	ok("ore that somebody put there doesn't", pts == before and count("raw_gold") >= 4, "%.1f to %.1f, %d" % [before, pts, count("raw_gold")])

func one_ben() -> void:
	await wait(func(): return see(0, 0, 0) == "miners_bench", 30)
	await go(2, 0, 4)
	ok("Ben sees Ann work and what comes out", await wait(func(): return seen.any(func(q): return q[0] == "miner_work" and q[1] == "deep_geode") and seen.any(func(q): return q[0] == "miner_open"), 30), str(seen.slice(0, 3)))
	ok("but it isn't his", found.is_empty())

func two_ann() -> void:
	ok("the collection and the level are still there", await wait(func(): return opened() == 17 and Repute.level(pts) >= 2, 5), "%d, %.1f" % [opened(), pts])
