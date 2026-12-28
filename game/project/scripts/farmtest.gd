extends "res://scripts/crowdtest.gd"
## Farming, whole trees and dropped things with two real players and a server that dies in between.
## Run by tools/test_farm.sh.

const Y := 150 ## a floor in the sky, so nothing natural is in the way
const Z := 60000

func at(x: int, y: int, z: int) -> int:
	var w := core(P.b)
	w.ensure(x >> 5, z >> 5)
	return w.get_block(x, y, z)
func is_(x: int, y: int, z: int, id: String) -> bool: return at(x, y, z) == Data.bid(id)
func turn(yaw: float, pitch := 0.0) -> void:
	Net.send_state([P.seq, P.b, P.pos[0], P.pos[1], P.pos[2], yaw, pitch, 0, 0])
	await rest(0.3)
func give(item: String, n := 1) -> void:
	var had := count(item)
	cmd("give %s %s %d" % [who, item, n])
	await wait(func(): return count(item) >= had + n, 3)
	await hold(item)
func number(id: String) -> int: # blocks of this kind around the floor
	var n := 0
	for x in range(-14, 15): for y in range(Y, Y + 26): for z in range(Z - 14, Z + 15): if is_(x, y, z, id): n += 1
	return n
func lying() -> Array: return got.get("lying", {}).values()
func on_msg(k: String, d: Variant) -> void:
	super(k, d)
	if k != "drops": return
	if not got.has("lying"): got.lying = {}
	for e in d[0]: got.lying[e[0]] = e
	for e in d[1]: got.lying.erase(e[0])

func plant(what: String, x: int, z: int) -> void:
	Net.act("place", [x, Y + 1, z])
	await rest(0.15)
	if what != "": ok("%s can be planted" % what, is_(x, Y + 1, z, what), Data.blocks[at(x, Y + 1, z)].id)

func build() -> void: # Ann
	cmd("gamemode creative")
	await go(0.5, Y + 1, Z + 0.5)
	await rest(1.0)
	cmd("fill -14 %d %d 14 %d %d dirt" % [Y - 1, Z - 14, Y, Z + 14])
	cmd("setblock 2 %d %d air" % [Y, Z + 3])
	cmd("fill -14 %d %d 14 %d %d air" % [Y + 1, Z - 14, Y + 12, Z + 14])
	await rest(0.5)
	cmd("gamemode survival")
	await rest(0.3)
	# --- fields
	await give("iron_hoe")
	for x in [1, 2, 3]:
		Net.act("apply", [x, Y, Z])
		await rest(0.12)
	ok("a hoe makes farmland, pale without water", is_(1, Y, Z, "farmland") and is_(3, Y, Z, "farmland"))
	await give("wheat_seeds", 5)
	Net.act("place", [1, Y + 1, Z + 1])
	await rest(0.2)
	ok("seeds don't grow on bare soil", is_(1, Y + 1, Z + 1, "air"))
	await plant("wheat_sprout", 1, Z)
	await give("water_bucket")
	Net.act("farm_pour", [2, Y, Z + 3])
	ok("a bucket pours water and is empty after", await wait(func(): return is_(2, Y, Z + 3, "water") and count("bucket") == 1 and count("water_bucket") == 0, 2))
	ok("farmland near water turns dark", await wait(func(): return is_(1, Y, Z, "farmland_wet"), 9))
	await hold("bucket")
	Net.act("apply", [2, Y, Z + 3])
	ok("the bucket takes the water up again", await wait(func(): return count("water_bucket") == 1 and not is_(2, Y, Z + 3, "water"), 2))
	ok("farmland dries out", await wait(func(): return is_(1, Y, Z, "farmland"), 14))
	await give("tomato_seeds", 2)
	await plant("tomato_sprout", 2, Z)
	await give("carrot", 2)
	await plant("carrot_sprout", 3, Z)
	for i in 2:
		cmd("grow 8")
		await rest(0.4)
	ok("crops ripen", is_(1, Y + 1, Z, "wheat_crop") and is_(2, Y + 1, Z, "tomato_crop") and is_(3, Y + 1, Z, "carrot_crop"), Data.blocks[at(1, Y + 1, Z)].id)
	var seeds := count("tomato_seeds")
	Net.act("use", [2, Y + 1, Z])
	ok("a ripe tomato plant is picked by hand and grows again", await wait(func(): return count("tomato") > 0 and not is_(2, Y + 1, Z, "tomato_crop"), 2) and not is_(2, Y + 1, Z, "air"), "%d tomatoes, %d seeds before" % [count("tomato"), seeds])
	Net.act("break", [1, Y + 1, Z])
	ok("wheat is harvested straight into the bag", await wait(func(): return count("wheat") > 0, 2))
	await give("berry_bush", 1)
	await plant("berry_bush_bare", -1, Z)
	cmd("grow 8")
	await rest(0.4)
	Net.act("use", [-1, Y + 1, Z])
	ok("berries are picked, the bush stays", await wait(func(): return is_(-1, Y + 1, Z, "berry_bush_bare") and count("berries") > 0, 3))
	# --- trees
	await give("oak_sapling", 3)
	Net.act("place", [-3, Y + 1, Z])
	await rest(0.2)
	cmd("grow 8")
	await wait(func(): return number("oak_leaves") > 8, 3)
	var logs := number("oak_log")
	ok("a sapling grows into a tree", logs >= 4 and is_(-3, Y + 1, Z, "oak_log"), "%d logs, %d leaves" % [logs, number("oak_leaves")])
	await give("iron_axe")
	var had := count("oak_log")
	Net.act("break", [-3, Y + 1, Z])
	if logs > 40: await _thick()
	ok("cutting the lowest log fells the whole tree, all of it into the bag", await wait(func(): return number("oak_log") == 0 and count("oak_log") == had + logs, 3), "%d of %d logs" % [count("oak_log") - had, logs])
	var many := number("oak_leaves")
	await rest(3.0)
	var later := number("oak_leaves")
	ok("the leaves go little by little", later < many and later > 0, "%d, then %d" % [many, later])
	ok("and are all gone soon", await wait(func(): return number("oak_leaves") == 0, 20))
	ok("they left a sapling or something else", count("oak_sapling") + count("stick") + count("apple") > 2, "%d saplings, %d sticks" % [count("oak_sapling"), count("stick")])
	await hold("oak_log")
	for i in 3:
		Net.act("place", [0, Y + 1 + i, Z - 3])
		await rest(0.15)
	await hold("iron_axe")
	Net.act("break", [0, Y + 1, Z - 3])
	await rest(1.0)
	ok("what a player built of logs stays standing", is_(0, Y + 2, Z - 3, "oak_log") and is_(0, Y + 3, Z - 3, "oak_log") and is_(0, Y + 1, Z - 3, "air"))
	await give("shears")
	cmd("setblock 0 %d %d oak_leaves" % [Y + 1, Z - 3])
	await rest(0.3)
	var before := count("oak_leaves")
	Net.act("break", [0, Y + 1, Z - 3])
	ok("shears keep the leaves", await wait(func(): return count("oak_leaves") == before + 1, 2))
	# --- for after the restart
	await give("oak_sapling", 1)
	Net.act("place", [-3, Y + 1, Z])
	await rest(0.2)
	var young: String = Data.blocks[at(-3, Y + 1, Z)].id
	cmd("grow 3.6")
	await rest(0.6)
	await hold("carrot")
	ok("a second tree stands", is_(-3, Y + 1, Z, "oak_log"), "%s, then %s, %s" % [young, Data.blocks[at(-3, Y + 1, Z)].id, chat.slice(-2)])
	# --- dropping things for a friend
	print("ANN READY")
	ok("Ben is here", await wait(func(): return peers.has("Ben"), 20))
	await rest(4.0)
	await give("diamond" if Data.items.has("diamond") else "iron_ingot", 5)
	var gift: String = inv[0][0]
	await turn(PI) # towards larger z, where Ben stands
	Net.act("drop", [0, 2])
	ok("dropping takes it out of the bag", await wait(func(): return count(gift) == 3, 2))
	ok("Ben got it", await wait(func(): return chat.any(func(t): return "thanks 2" in t), 12), str(chat.slice(-3)))
	await turn(0.0)
	Net.act("drop", [0, 3])
	ok("Ann sees what lies there", await wait(func(): return lying().any(func(e): return e[4] == gift and e[5] == 3), 3), str(lying()))
	await rest(2.5)
	ok("it doesn't jump back to who dropped it", count(gift) == 0)
	Net.act("drop", [slot_of("oak_log"), 1])
	await rest(3.0)

## Now and then a big oak grows: its trunk is two blocks thick, and it falls when all of them are cut.
func _thick() -> void:
	for x in range(-5, 0): for z in range(Z - 2, Z + 3): if is_(x, Y + 1, z, "oak_log"):
		Net.act("break", [x, Y + 1, z])
		await rest(1.0)

func late() -> void: # Ben
	await go(0.5, Y + 1, Z + 3.5)
	var gift := "diamond" if Data.items.has("diamond") else "iron_ingot"
	ok("Ben picks up what Ann drops, without a click", await wait(func(): return count(gift) == 2, 30), str(lying()))
	Net.act("chat", ["thanks %d" % count(gift)])
	ok("Ben sees the rest lying there", await wait(func(): return lying().any(func(e): return e[4] == gift and e[5] == 3), 6))
	await rest(2.0)

func after() -> void: # Ann again, after the server was killed
	var gift := "diamond" if Data.items.has("diamond") else "iron_ingot"
	await go(6.5, Y + 1, Z + 0.5)
	await rest(1.5)
	ok("dropped things survive a crash of the server", lying().any(func(e): return e[4] == gift and e[5] == 3), str(lying()))
	await go(-1.5, Y + 1, Z + 1.5)
	for i in 4:
		for e in lying(): if e[4] == gift: await go(e[1], e[2], e[3])
		await rest(0.4)
	ok("and can still be picked up", count(gift) == 3)
	await go(-1.5, Y + 1, Z + 0.5)
	await hold("iron_axe")
	var logs := number("oak_log")
	Net.act("break", [-3, Y + 1, Z])
	await rest(1.0)
	await _thick()
	ok("a tree grown from a sapling still falls whole after a restart", logs > 4 and number("oak_log") == 2, "%d logs before, %d now" % [logs, number("oak_log")])
	await rest(16.0)
	ok("its leaves are gone too", number("oak_leaves") == 0, str(number("oak_leaves")))
