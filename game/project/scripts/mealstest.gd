extends "res://scripts/hometest.gd"
## Two players and a server with a kitchen and a table, run by tools/test_meals.sh. Ann cooks and serves, Ben is an
## ordinary guest. Part two comes after the server died without warning.

var alerts := []
var pots := []
var tracks := {}

func _news(k: String, d: Variant) -> void:
	super(k, d)
	match k:
		"alert": alerts.append(d)
		"meals_pot": pots.append(d)
		"track": tracks[d[0]] = d[1]

func left(id: String) -> int: ## servings in the first dish of this kind in the bag
	for q in inv: if q != null and q[0] == id: return int(q[2])
	return 0
func serving(x: int, y: int, z: int, sec := 1.4) -> void: ## one whole serving, as the game does it
	Net.act("meals_take", [at.x + x, at.y + y, at.z + z])
	await rest(sec)
	Net.act("meals_eat", [at.x + x, at.y + y, at.z + z])
	await rest(0.25)

func one_ann() -> void:
	cmd("fill %d %d %d %d %d %d stone" % [at.x - 12, at.y - 1, at.z - 12, at.x + 12, at.y - 1, at.z + 12])
	await go(0, 0, 3)
	cmd("gamemode survival Ann")
	for q in [["dough", 4], ["cheese", 4], ["tomato", 4], ["raw_meat", 2], ["raw_fish", 4]]: await take(q[0], q[1])
	var meat := count("raw_meat")
	Net.act("craft", ["meals_lasagna", 1])
	ok("no stove, no lasagna", await wait(func(): return chat.any(func(t): return "near a stove" in t), 3) and pots.is_empty() and count("dough") == 4)
	await put("stove", 0, 0, 0)
	await put("oak_table", 3, 0, 0)
	Net.act("craft", ["meals_lasagna", 1])
	ok("everybody near sees the pot", await wait(func(): return pots.size() == 1, 3) and pots[0][4] == 10.0, str(pots))
	ok("nothing is taken before it is done", count("dough") == 4 and count("raw_meat") == meat)
	Net.act("craft", ["meals_lasagna", 1])
	ok("one dish at a time", await wait(func(): return chat.any(func(t): return "isn't done yet" in t), 3))
	await go(10, 0, 10)
	ok("who walks away loses nothing", await wait(func(): return chat.any(func(t): return "left the stove" in t), 3) and count("dough") == 4 and pots[-1][4] == 0.0)
	await go(1, 0, 2)
	Net.act("craft", ["meals_lasagna", 1])
	ok("ten seconds later the lasagna is done", await wait(func(): return count("lasagna") == 1, 14) and count("dough") == 2 and count("raw_meat") == meat - 1 and count("cheese") == 2, str(inv.slice(0, 9)))
	ok("one dish with six servings", left("lasagna") == 6)
	print("SCENE cooked")
	ok("Ben has come", await wait(func(): return chat.any(func(t): return "hungry" in t), 30))
	await put("lasagna", 3, 1, 0, 1)
	ok("it stands on the table", await now(3, 1, 0, "lasagna~1") and count("lasagna") == 0, see(3, 1, 0))
	ok("Ben eats twice, Ann sees it shrink", await wait(func(): return see(3, 1, 0) == "lasagna~left4~1", 20), see(3, 1, 0))
	await go(3, 0, 2)
	stats.food = 0
	await serving(3, 1, 0)
	ok("Ann takes one herself", await now(3, 1, 0, "lasagna~left3~1"), see(3, 1, 0))
	ok("good company keeps hunger away for longer", await wait(func(): return tracks.get("fed", {}).get("seconds", 0.0) >= Meals.fed(2) - 5.0, 3), str(tracks.get("fed")))
	await serving(3, 1, 0, 0.2)
	ok("nobody swallows a serving at once", see(3, 1, 0) == "lasagna~left3~1", see(3, 1, 0))
	await smash(3, 1, 0)
	ok("a started dish goes back into the bag with what is left", count("lasagna") == 1 and left("lasagna") == 3 and see(3, 1, 0) == "air", str(left("lasagna")))
	await put("lasagna", 3, 1, 0)
	ok("and onto the table again", await now(3, 1, 0, "lasagna~left3"), see(3, 1, 0))
	# the last one
	await put("fish_platter", -3, 0, 0)
	for i in 4: await serving(-3, 0, 0)
	ok("an empty dish is gone", see(-3, 0, 0) == "air" and count("fish_platter") == 0, see(-3, 0, 0))
	# without a table
	await put("oak_table", -3, 0, 3)
	await put("berry_cake", -3, 1, 3)
	await now(-3, 1, 3, "berry_cake")
	await go(-3, 0, 5)
	await serving(-3, 1, 3)
	await smash(-3, 0, 3)
	await now(-3, 1, 3, "air")
	await go(-3, 0, 3)
	ok("a cake falls when its table goes", await wait(func(): return see(-3, 1, 3) == "air" and count("berry_cake") == 1, 6) and left("berry_cake") == 7, "%s %d" % [see(-3, 1, 3), left("berry_cake")])
	await go(3, 0, 2)
	await put("berry_cake", 4, 0, 0)
	await rest(3.0)

func one_ben() -> void:
	await wait(func(): return pots.size() > 0, 30)
	ok("Ben sees the pot on the stove", pots.size() > 0)
	await wait(func(): return see(0, 0, 0) == "stove" and see(3, 0, 0) == "oak_table", 20)
	await go(3, 0, 2)
	await rest(0.5)
	Net.act("chat", ["hungry"])
	ok("Ben is told that somebody serves", await wait(func(): return alerts.any(func(d): return "serves a meal" in d.title and "6 servings" in d.text), 30), str(alerts))
	await now(3, 1, 0, "lasagna~1")
	for i in 2:
		await serving(3, 1, 0)
	ok("two servings are gone", await now(3, 1, 0, "lasagna~left4~1"), see(3, 1, 0))
	ok("Ben is well fed", tracks.get("fed", {}).get("seconds", 0.0) >= Meals.ALONE - 5.0, str(tracks))
	await go(9, 0, 9)
	await serving(3, 1, 0)
	ok("nobody eats from far away", see(3, 1, 0) in ["lasagna~left4~1", "lasagna~left3~1"], see(3, 1, 0))
	await rest(4.0)

func two_ben() -> void:
	await go(3, 0, 2)
	ok("the dishes still stand as they were left", await wait(func(): return see(3, 1, 0) == "lasagna~left3" and see(4, 0, 0) == "berry_cake~left7", 6), "%s %s" % [see(3, 1, 0), see(4, 0, 0)])
	await wait(func(): return tracks.has("fed"), 4)
	ok("and Ben is still well fed", tracks.get("fed", {}).get("seconds", 0.0) > 10.0, str(tracks))
	await serving(3, 1, 0)
	ok("Ben eats on", await now(3, 1, 0, "lasagna~left2"), see(3, 1, 0))
