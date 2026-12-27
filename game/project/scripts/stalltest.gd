extends "res://scripts/hometest.gd"
## Stalls of players: tools/test_stalls.sh. Ann has a stall on open land, Ben buys and sells there, also while Ann is away
## and after the server died without warning.

var briefs := {}
var said := []
func _ready() -> void:
	Net.message.connect(func(k, d):
		if k == "stalls": for q in d: briefs[q[0]] = q
		if k == "chat": said.append(d[1]))
	await super()

func ask(what: String, v := [], x := 0, y := 0, z := 0) -> void:
	got.erase("stall")
	Net.act("stall", [at.x + x, at.y + y, at.z + z, what] + v)
	await wait(func(): return got.has("stall"), 1.5)
	await rest(0.15) # the bag and the money come right after it
func look() -> Dictionary:
	got.erase("stall")
	use(0, 0, 0)
	await wait(func(): return got.has("stall"), 3)
	return got.get("stall", {})
func mine_key() -> String: return "0:%d:%d:%d" % [at.x, at.y, at.z]
func rich(n: int) -> bool: return await wait(func(): return stats.credits == n, 3)

func one_ann() -> void:
	cmd("fill %d %d %d %d %d %d stone" % [at.x - 6, at.y - 1, at.z - 6, at.x + 6, at.y - 1, at.z + 6])
	await go(0, 0, 3)
	cmd("credits Ann 1000")
	await wait(func(): return stats.credits >= 1000)
	await take("bread", 20)
	await take("iron_pickaxe", 1)
	await take("trade_counter", 1)
	await put("trade_counter", 0, 0, 0)
	await wait(func(): return see(0, 0, 0).begins_with("trade_counter"), 3)
	var d := await look()
	ok("whoever places a counter has a stall", d.get("mine", false) and d.t == "Ann's stall", str(d))
	if not d.get("mine", false): return
	await ask("put", [slot_of("bread"), 7])
	ok("bread lies on it and is out of the bag", count("bread") == 0 and got.stall.g == [[["bread", 20, 0], 7]], str(got.stall.g))
	await ask("put", [slot_of("bread"), 7])
	await ask("put", [-3, 7])
	await ask("put", [slot_of("iron_pickaxe"), -50])
	ok("no price below one", got.stall.g.size() == 2 and got.stall.g[1][1] == 1, str(got.stall.g))
	await ask("price", [1, 400])
	await ask("take", [1])
	ok("goods can be taken back", count("iron_pickaxe") == 1 and got.stall.g.size() == 1)
	var had: int = stats.credits
	await ask("want", ["apple", 5, 3])
	ok("money for what it looks for is put aside", got.stall.w == [["apple", 5, 3]] and await rich(had - 15), str(stats.credits - had))
	await ask("want", ["coal", 900, 100000])
	await ask("want", ["no_such_thing", 1, 1])
	ok("nobody asks for more than they can pay", got.has("stall") == false or got.stall.w.size() == 1)
	await ask("title", ["  Ann's bakery, open all night long and longer  "])
	ok("it has a name", got.stall.t == "Ann's bakery, open all night", got.stall.t)
	ok("everybody near hears about it", await wait(func(): return briefs.has(mine_key()) and briefs[mine_key()][3] == ["bread"], 3), str(briefs))
	had = stats.credits
	ok("Ben's money arrives at once", await wait(func(): return stats.credits == had + 21, 30), str(stats.credits - had))
	ok("and two apples", await wait(func(): return got.get("stall", {}).get("x", []) == [["apple", 2, 0]], 10), str(got.get("stall")))
	await smash(0, 0, 0)
	await rest(0.4)
	ok("a full stall doesn't break", see(0, 0, 0).begins_with("trade_counter"), see(0, 0, 0))
	Net.act("stall", [at.x, at.y, at.z, "close"])
	await rest(2.5)

func one_ben() -> void:
	await go(2, 0, 3)
	ok("Ben sees the stall from its name", await wait(func(): return briefs.has(mine_key()) and briefs[mine_key()][1].begins_with("Ann's bakery"), 45), str(briefs))
	cmd("credits Ben 100")
	await wait(func(): return stats.credits >= 100)
	await take("apple", 8)
	var d := await look()
	ok("it is Ann's", d.get("n", "") == "Ann" and not d.mine and d.x.is_empty(), str(d))
	if d.is_empty(): return
	var had: int = stats.credits
	await ask("buy", [0, "bread", 3, 1])
	await ask("take", [0])
	await ask("price", [0, 1])
	await ask("put", [slot_of("apple"), 5])
	await ask("leave")
	await ask("buy", [5, "bread", 3, 7])
	await ask("buy", [0, "bread", -3, 0])
	ok("a wrong price or a visitor's hand changes nothing", count("bread") == 0 and count("apple") == 8 and stats.credits == had, "%d %d %d" % [count("bread"), count("apple"), stats.credits - had])
	await ask("sell", [0, "apple", 2, 3])
	ok("the stall buys two apples", await wait(func(): return count("apple") == 6, 3) and await rich(had + 6), "%d %d" % [count("apple"), stats.credits - had])
	await rest(0.5)
	await ask("buy", [0, "bread", 3, 7])
	ok("three loaves for 21", await wait(func(): return count("bread") == 3, 3) and await rich(had + 6 - 21), "%d %d" % [count("bread"), stats.credits - had])
	await smash(0, 0, 0)
	await rest(0.4)
	ok("Ben can't break it", see(0, 0, 0).begins_with("trade_counter"), see(0, 0, 0))
	Net.act("stall", [at.x + 0.5, "x", {}, "buy"])
	Net.act("stall", [at.x, at.y, at.z, 7])
	Net.act("stall", [at.x, at.y, at.z, "buy", [], {}, "a", "b"])
	await rest(2.5)

func away_ben() -> void: # Ann has left
	await go(2, 0, 3)
	var had: int = stats.credits
	await look()
	await ask("sell", [0, "apple", 99, 3])
	ok("the stall takes only as many as it wants", await wait(func(): return count("apple") == 3, 3) and await rich(had + 9), "%d %d" % [count("apple"), stats.credits - had])
	await ask("buy", [0, "bread", 2, 7])
	ok("it sells while Ann is away", await rich(had + 9 - 14), str(stats.credits - had))
	await rest(2.5)

func two_ann() -> void:
	ok("Ann hears what was sold", await wait(func(): return said.any(func(t): return t.begins_with("Your stalls sold 2 things")), 3), str(said))
	await go(0, 0, 3)
	var d := await look()
	ok("everything is still there", d.get("g", []) == [[["bread", 15, 0], 7]] and d.x == [["apple", 5, 0]] and d.w.is_empty(), str(d))
	if d.is_empty(): return
	ok("the money too", stats.credits == 1000 - 15 + 21 + 14 + int(Data.rules.starting_credits), str(stats.credits))
	await ask("collect")
	await ask("take", [0])
	ok("Ann takes it all", await wait(func(): return count("apple") == 5 and count("bread") == 15, 3), "%d %d" % [count("apple"), count("bread")])
	await hold("iron_pickaxe")
	await smash(0, 0, 0)
	ok("an empty stall can go", await wait(func(): return see(0, 0, 0) == "air", 3), see(0, 0, 0))
	# for rent, in a town
	var t := Towns.of("earth_little_harrow")
	at = Vector3i(int(t.x), 160, int(t.z))
	for i in [-1, 0, 1]: for j in [-1, 0, 1]: W.ensure((at.x >> 5) + i, (at.z >> 5) + j)
	cmd("gamemode creative")
	await go(0, 0, 3)
	for x in [0, 2]: cmd("setblock %d %d %d trade_counter" % [at.x + x, at.y, at.z])
	await rest(0.5)
	cmd("gamemode survival")
	await wait(func(): return stats.get("mode", "survival") == "survival", 2)
	await go(0, 0, 2)
	d = await look()
	ok("a counter in a town is for rent", d.get("town", "") == "earth_little_harrow" and not d.has("n"), str(d))
	var had: int = stats.credits
	await ask("put", [slot_of("bread"), 7])
	ok("nothing can be put on it before", count("bread") == 15)
	await ask("rent", [3])
	ok("three days cost 90", got.get("stall", {}).get("mine", false) and await rich(had - 90), str(stats.credits - had))
	await ask("rent", [7])
	await ask("rent", [1], 2)
	ok("a week ahead at most, and one in each town", stats.credits == had - 90, str(stats.credits - had))
	await look()
	await ask("put", [slot_of("bread"), 7])
	ok("then it is a stall like any other", got.stall.g.size() == 1 and count("bread") == 0)
	await ask("want", ["coal", 10, 2])
	await rich(had - 110)
	await ask("leave")
	ok("giving it up brings goods and money back", await wait(func(): return count("bread") == 15, 3) and await rich(had - 90), "%d %d" % [count("bread"), stats.credits - had])
	ok("and it is free again", not (await look()).has("n"))
	await rest(0.5)

# ------------------------------------------------------------------ meals by the serving
func eat_(x: int, y: int, z: int) -> void:
	Net.act("meals_take", [at.x + x, at.y + y, at.z + z])
	await rest(1.4)
	Net.act("meals_eat", [at.x + x, at.y + y, at.z + z])
	await rest(0.4)

func meal_ann() -> void: # a table with a pizza next to her stall, a second one in stock
	at.x += 60
	for i in [-1, 0, 1]: for j in [-1, 0, 1]: W.ensure((at.x >> 5) + i, (at.z >> 5) + j)
	cmd("fill %d %d %d %d %d %d stone" % [at.x - 6, at.y - 1, at.z - 6, at.x + 6, at.y - 1, at.z + 6])
	await go(0, 0, 3)
	await take("trade_counter", 1)
	await take("oak_table", 1)
	await take("pizza", 1)
	await put("trade_counter", 0, 0, 0)
	await put("oak_table", 3, 0, 0)
	await look()
	await put("pizza", 3, 1, 0)
	await take("pizza", 1)
	await look()
	await ask("put", [slot_of("pizza"), 60])
	await ask("menu", ["bread", 5])
	ok("only dishes are sold by the serving", (await look()).get("m", {0: 0}).is_empty(), str(got.get("stall")))
	await ask("menu", ["pizza", 9000])
	ok("Ben finds that too dear", await wait(func(): return said.any(func(q): return "too dear" in q), 60))
	await ask("menu", ["pizza", 6])
	ok("a serving of pizza costs 6", got.stall.m == {"pizza": 6}, str(got.stall.get("m")))
	ok("everybody near knows it", await wait(func(): return briefs.has(mine_key()) and briefs[mine_key()][5] == {"pizza": 6}, 3), str(briefs.get(mine_key())))
	var had: int = stats.credits
	ok("Ben eats and pays", await wait(func(): return stats.credits == had + 6, 40), str(stats.credits - had))
	had = stats.credits
	await eat_(3, 1, 0)
	ok("Ann eats at her own table for nothing", see(3, 1, 0).begins_with("pizza~left6") and stats.credits == had, "%s %d" % [see(3, 1, 0), stats.credits - had])
	await rest(2.5)

func meal_ben() -> void:
	at.x += 60
	for i in [-1, 0, 1]: for j in [-1, 0, 1]: W.ensure((at.x >> 5) + i, (at.z >> 5) + j)
	await go(3, 0, 3)
	ok("Ben reads what a serving costs", await wait(func(): return briefs.has(mine_key()) and briefs[mine_key()][5].has("pizza"), 45), str(briefs))
	var had: int = stats.credits
	await eat_(3, 1, 0)
	ok("who can't pay doesn't eat", see(3, 1, 0).begins_with("pizza") and not see(3, 1, 0).contains("left") and stats.credits == had, "%s %d" % [see(3, 1, 0), stats.credits - had])
	Net.act("chat", ["That is too dear."])
	await wait(func(): return briefs[mine_key()][5].pizza == 6, 10)
	await smash(3, 1, 0)
	await rest(0.4)
	ok("nobody carries it away", see(3, 1, 0).begins_with("pizza") and count("pizza") == 0, see(3, 1, 0))
	await eat_(3, 1, 0)
	ok("a serving for 6", see(3, 1, 0).begins_with("pizza~left7") and await rich(had - 6), "%s %d" % [see(3, 1, 0), stats.credits - had])
	await wait(func(): return see(3, 1, 0).begins_with("pizza~left6"), 15)
	await rest(5) # Ann goes
	for i in 6: await eat_(3, 1, 0)
	ok("the next pizza comes from the stock while Ann is away", see(3, 1, 0).begins_with("pizza") and not see(3, 1, 0).contains("left") and await rich(had - 42), "%s %d" % [see(3, 1, 0), stats.credits - had])
	ok("and the stock is empty", (await look()).get("g", [0]).is_empty(), str(got.get("stall")))
	await rest(2.5)

func paid_ann() -> void:
	ok("Ann hears what her tables brought", await wait(func(): return said.any(func(t): return t.begins_with("Your stalls sold 6 things")), 3), str(said))
