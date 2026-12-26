extends "res://scripts/selftest.gd"
## Two players and a server with furniture, doors and beds, run by tools/test_home.sh. Ann sets the scene, Ben is an
## ordinary player. Part two comes after the server died without warning.

var who := ""
var at := Vector3i.ZERO ## the middle of the platform they build on
var sat := []
var home := {} ## what the map shows as home
var swung := 0
var died := 0
var cozy := [] ## [x, z, moves or stands still] of furniture that moves
var lids := [] ## [open or shut, x] of every lid that moved

func _ready() -> void:
	var Main := preload("res://scripts/main.gd")
	who = Main.arg("--who")
	var part := Main.arg("--part")
	W = Data.make_world("earth")
	Net.message.connect(_news)
	Net.blocks.connect(func(_b, d): for i in range(0, d.size(), 4): W.remote_block(d[i], d[i + 1], d[i + 2], d[i + 3]))
	Net.column.connect(func(_b, x, z, d): W.set_edits(x, z, d))
	Net.join("127.0.0.1", int(Main.arg("--port", "24980")))
	ok("%s connects" % who, await wait(Net.online))
	Net.act("hello", [{"protocol": Data.PROTOCOL, "hash": Data.content_hash, "name": who, "token": "", "skin": start_skin()}])
	await wait(func(): return got.has("welcome"))
	if not got.welcome.started:
		await before_start()
		Net.act("start", ["earth"])
		await wait(func(): return got.has("arrive"))
	else: P = {"b": got.welcome.b, "pos": got.welcome.pos, "seq": got.welcome.seq}
	var s: PackedInt32Array = Data.sites.earth
	at = Vector3i(posmod(s[0] + 700, Data.planets[0].width), 200, s[1])
	for i in [-1, 0, 1]: for j in [-1, 0, 1]: W.ensure((at.x >> 5) + i, (at.z >> 5) + j)
	await go(0, 0, 6)
	await call(part + "_" + who.to_lower())
	print("RESULT %s %s (%d failed)" % [who, "FAILED" if fails else "PASSED", fails])
	get_tree().quit(1 if fails else 0)

func start_skin() -> PackedByteArray: return SkinArt.paint(SkinArt.DEFAULT).save_png_to_buffer()
func before_start() -> void: pass

func _news(k: String, d: Variant) -> void:
	on_msg(k, d)
	match k:
		"home_sit": sat.append(d)
		"home_swing": swung += 1
		"cozy": cozy.append([posmod(d[1] - at.x, Data.planets[0].width), d[3] - at.z, d[4]])
		"home": home = d
		"died": died += 1
		"home_lid": lids.append([d[4], posmod(d[1] - at.x, Data.planets[0].width)])
func go(x: float, y: float, z: float) -> void:
	var s: int = P.seq
	cmd("tp %f %f %f" % [at.x + x + 0.5, at.y + y, at.z + z + 0.5])
	await wait(func(): return P.seq != s)
	await rest(0.25)
func see(x: int, y: int, z: int) -> String: return Data.blocks[maxi(0, W.get_block(at.x + x, at.y + y, at.z + z))].id
func use(x: int, y: int, z: int) -> void: Net.act("use", [at.x + x, at.y + y, at.z + z])
func take(id: String, n := 1) -> void:
	if count(id) < n: cmd("give %s %s %d" % [who, id, n])
	await wait(func(): return count(id) >= n)
	await hold(id)
func put(id: String, x: int, y: int, z: int, turn := 0, flip := 0) -> void:
	await take(id)
	Net.act("home_place", [at.x + x, at.y + y, at.z + z, turn, flip])
	await rest(0.25)
func smash(x: int, y: int, z: int) -> void:
	await rest(0.5)
	Net.act("break", [at.x + x, at.y + y, at.z + z])
	await rest(0.3)
func now(x: int, y: int, z: int, id: String) -> bool: return await wait(func(): return see(x, y, z) == id, 3)
func lives(x: int, z: int) -> bool: return home.has("pos") and absf(home.pos[0] - at.x - x - 0.5) < 0.1 and absf(home.pos[2] - at.z - z - 0.5) < 0.1
func die() -> bool:
	var n := died
	Net.act("fall", [60.0])
	return await wait(func(): return died > n, 4)
func far(x: float, z: float) -> float: return Vector2(P.pos[0] - at.x - x - 0.5, P.pos[2] - at.z - z - 0.5).length()

func one_ann() -> void:
	cmd("fill %d %d %d %d %d %d stone" % [at.x - 12, at.y - 1, at.z - 12, at.x + 12, at.y - 1, at.z + 12])
	await go(0, 0, 3)
	await put("oak_door", 0, 0, 0)
	ok("a door is two blocks high", await now(0, 0, 0, "oak_door") and see(0, 1, 0) == "oak_door~part1", see(0, 1, 0))
	await put("oak_door", 1, 0, 0, 0, 1)
	ok("a second one has its hinge on the other side", await now(1, 0, 0, "oak_door~flip"), see(1, 0, 0))
	use(0, 1, 0)
	ok("both open together, whichever half is used", await now(0, 0, 0, "oak_door~on") and await now(1, 1, 0, "oak_door~part1-on-flip"), see(1, 1, 0))
	ok("and swing on the screen first", swung == 1)
	print("SCENE door open")
	ok("Ben closes them", await wait(func(): return see(0, 0, 0) == "oak_door", 20))
	await rest(1.0) # Ben has to see it closed too, before it opens again
	use(0, 0, 0)
	await now(0, 0, 0, "oak_door~on")
	await go(0, 0, 0.4)
	use(1, 0, 0)
	await rest(0.6)
	ok("nobody is shut into a door", see(0, 0, 0) == "oak_door~on", see(0, 0, 0))
	await go(0, 0, 3)
	var n := count("oak_door")
	await smash(0, 1, 0)
	ok("breaking the upper half gives one whole door", see(0, 0, 0) == "air" and see(0, 1, 0) == "air" and count("oak_door") == n + 1, "%s %d %d" % [see(0, 0, 0), n, count("oak_door")])
	# half blocks
	await put("oak_slab", -2, 0, 2)
	await put("oak_slab", -2, 0, 2, 0, 1)
	ok("two slabs make a block", await now(-2, 0, 2, "oak_planks"), see(-2, 0, 2))
	await put("oak_stairs", -3, 0, 2, 1, 1)
	ok("stairs stand as asked", await now(-3, 0, 2, "oak_stairs~flip~1"), see(-3, 0, 2))
	# storage
	await put("wardrobe", 3, 0, 1)
	use(3, 1, 1)
	ok("a wardrobe opens at both halves and has 36 places", await wait(func(): return got.has("box") and got.box[1].slots.size() == 36, 3))
	await take("gold_ingot", 5)
	var from := -1
	for i in inv.size(): if inv[i] and inv[i][0] == "gold_ingot": from = i
	Net.act("move", [from, 105, 5])
	ok("something goes in", await wait(func(): return count("gold_ingot") == 0, 3))
	Net.act("close", [])
	await smash(3, 1, 1)
	ok("and comes out when it is broken", count("gold_ingot") == 5 and see(3, 0, 1) == "air", str(count("gold_ingot")))
	# rugs, colours
	await put("red_rug", 2, 0, 4)
	await put("white_sofa", 2, 0, 4)
	ok("furniture takes the place of a rug, which comes back", await now(2, 0, 4, "white_sofa") and count("red_rug") == 1, see(2, 0, 4))
	await take("blue_dye")
	Net.act("apply", [at.x + 2, at.y, at.z + 4])
	ok("dye colours a sofa", await now(2, 0, 4, "blue_sofa") and await wait(func(): return count("blue_dye") == 0, 2), see(2, 0, 4))
	Net.act("home_sit", [at.x + 2, at.y, at.z + 4])
	ok("Ann sits down", await wait(func(): return sat.size() == 1, 3))
	print("SCENE seated")
	# lamps
	await put("floor_lamp", 4, 0, 4)
	use(4, 1, 4)
	ok("a lamp switches on", await now(4, 0, 4, "floor_lamp~on") and await now(4, 1, 4, "floor_lamp~part1-on"), see(4, 1, 4))
	# a piece never goes where there is no room
	cmd("setblock %d %d %d stone" % [at.x - 5, at.y + 1, at.z + 3])
	await rest(0.3)
	await put("wardrobe", -5, 0, 3)
	await rest(0.3)
	ok("no room, no wardrobe", see(-5, 0, 3) == "air" and count("wardrobe") >= 1, see(-5, 0, 3))
	print("SCENE done")
	ok("Ben is ready", await wait(func(): return chat.any(func(t): return "all set" in t), 40))
	await go(-4, 0, -4)
	await smash(-6, 0, -6) # Ben's bed. Ann is an admin, and nobody claimed this land
	ok("Ben's bed is gone", see(-6, 0, -6) == "air" and see(-6, 0, -7) == "air", see(-6, 0, -6))
	await rest(1.0)

func one_ben() -> void:
	ok("Ben sees the open door", await wait(func(): return see(0, 0, 0) == "oak_door~on" and see(0, 1, 0) == "oak_door~part1-on", 30))
	await go(0, 0, 3)
	use(0, 0, 0)
	ok("and closes it", await now(0, 0, 0, "oak_door"))
	ok("Ben sees the blue sofa", await wait(func(): return see(2, 0, 4) == "blue_sofa", 30))
	await go(2, 0, 6)
	await rest(1.0)
	Net.act("home_sit", [at.x + 2, at.y, at.z + 4])
	await wait(func(): return chat.any(func(t): return "already sits" in t), 3)
	ok("but not on Ann's lap", sat.is_empty() and chat.any(func(t): return "already sits" in t))
	# beds
	await go(-4, 0, -4)
	await put("green_bed", -6, 0, -6)
	ok("a bed is two long", await now(-6, 0, -6, "green_bed") and see(-6, 0, -7) == "green_bed~part1", see(-6, 0, -7))
	use(-6, 0, -7)
	ok("it becomes the place to come back to", await wait(func(): return lives(-6, -6), 3), str(home))
	await go(9, 0, 9)
	ok("after an accident", await die())
	await rest(0.4)
	ok("Ben wakes up beside it", far(-6, -6.5) < 2.6 and absf(P.pos[1] - at.y) < 0.1, str(P.pos))
	Net.act("chat", ["all set"])
	ok("Ben hears that it is gone", await wait(func(): return home.has("pos") and not lives(-6, -6), 20), str(home))
	ok("after another accident", await die())
	await rest(0.4)
	ok("he starts from the crash site", far(0, 0) > 300, str(P.pos))
	await go(-4, 0, 6)
	await put("bed", -6, 0, 6)
	use(-6, 0, 6)
	ok("a camp bed works too", await wait(func(): return lives(-6, 6), 3))
	await rest(3.0) # everything is on the disk within two seconds

func two_ben() -> void:
	ok("the server remembers the bed", await wait(func(): return lives(-6, 6), 5), str(home))
	await go(0, 0, 0)
	ok("the furniture is still there", await wait(func(): return see(2, 0, 4) == "blue_sofa" and see(4, 0, 4) == "floor_lamp~on" and see(-6, 0, 6) == "bed", 6), "%s %s %s" % [see(2, 0, 4), see(4, 0, 4), see(-6, 0, 6)])
	ok("an accident after the restart", await die())
	await rest(0.4)
	ok("Ben wakes up beside the camp bed", far(-6, 6) < 2.0, str(P.pos))

# ---------------------------------------------------------------- torches, chests and furnaces, on a server of their own
func fill(item: String, n: int, to: int) -> void:
	await take(item, n)
	for i in inv.size(): if inv[i] and inv[i][0] == item: return Net.act("move", [i, 100 + to, n])

func hot_ann() -> void:
	cmd("fill %d %d %d %d %d %d stone" % [at.x - 12, at.y - 1, at.z - 12, at.x + 12, at.y - 1, at.z + 12])
	cmd("setblock %d %d %d stone" % [at.x, at.y + 1, at.z - 5])
	await now(0, 1, -5, "stone")
	await go(0, 0, -1)
	await put("torch", 0, 1, -4, 0, 1)
	ok("a torch hangs on a wall", await now(0, 1, -4, "torch~flip"), see(0, 1, -4))
	await put("torch", 1, 1, -5, 3, 1)
	ok("and finds the wall by itself", await now(1, 1, -5, "torch~flip~1"), see(1, 1, -5))
	await put("torch", 2, 0, -4, 2, 0)
	ok("on the ground it stands as it always did", await now(2, 0, -4, "torch"), see(2, 0, -4))
	await put("torch", 3, 2, -3, 0, 1)
	ok("it doesn't hang in the air", see(3, 2, -3) == "air" and count("torch") >= 1, see(3, 2, -3))
	await take("diamond_pickaxe" if Data.items.has("diamond_pickaxe") else "iron_pickaxe")
	var n := count("torch")
	await smash(0, 1, -5)
	ok("torches come down with their wall, into the bag", await now(0, 1, -4, "air") and await now(1, 1, -5, "air") and count("torch") == n + 2, "%d %d" % [n, count("torch")])
	cmd("setblock %d %d %d air" % [at.x + 2, at.y - 1, at.z - 4])
	ok("and when the ground goes without a player", await now(2, 0, -4, "air"), see(2, 0, -4))
	# a chest
	await put("chest", 2, 0, 0, 1)
	ok("the front of a chest looks at who puts it down", await now(2, 0, 0, "chest~1"), see(2, 0, 0))
	await wait(func(): return chat.any(func(t): return "watching" in t), 40)
	use(2, 0, 0)
	ok("it opens", await wait(func(): return got.has("box") and got.box[1].slots.size() == 27, 3))
	await fill("gold_ingot", 3, 4)
	await rest(1.0)
	Net.act("close", [])
	ok("the lid went up and down", await wait(func(): return lids == [[1, 2], [0, 2]], 3), str(lids))
	cmd("setblock %d %d %d stone" % [at.x + 2, at.y + 1, at.z])
	await now(2, 1, 0, "stone")
	got.erase("box")
	use(2, 0, 0)
	ok("a full block on top keeps it shut", await wait(func(): return chat.any(func(t): return "on top" in t), 3) and not got.has("box") and lids.size() == 2)
	cmd("setblock %d %d %d oak_slab" % [at.x + 2, at.y + 1, at.z])
	await now(2, 1, 0, "oak_slab")
	use(2, 0, 0)
	ok("half a block doesn't", await wait(func(): return got.has("box") and got.box[1].slots[4] != null, 3))
	Net.act("close", [])
	# a furnace
	await put("furnace", -2, 0, 0, 2)
	ok("a new furnace is dark", await now(-2, 0, 0, "furnace~2") and Data.blocks[Data.bid("furnace~2")].light == 0, see(-2, 0, 0))
	use(-2, 0, 0)
	await fill("raw_copper", 1, 0)
	await rest(0.8)
	ok("still dark without fuel", see(-2, 0, 0) == "furnace~2", see(-2, 0, 0))
	await fill("coal", 1, 1)
	ok("it burns while it smelts", await now(-2, 0, 0, "furnace~on~2") and Data.blocks[Data.bid("furnace~on~2")].light > 5, see(-2, 0, 0))
	ok("and goes out when everything is done, with heat left", await wait(func(): return see(-2, 0, 0) == "furnace~2", 20) and got.has("box") and got.box[1].slots[2] != null and got.box[1].burn > 0, str(got.box[1]))
	await fill("raw_copper", 20, 0)
	await fill("coal", 9, 1)
	ok("and burns again", await now(-2, 0, 0, "furnace~on~2"), see(-2, 0, 0))
	await put("stove", -4, 0, 0)
	use(-4, 0, 0)
	await fill("raw_copper", 1, 0)
	await fill("coal", 1, 1)
	ok("a stove does the same", await now(-4, 0, 0, "stove~on") and await wait(func(): return see(-4, 0, 0) == "stove", 20), see(-4, 0, 0))
	use(2, 0, 0) # the server dies while this chest is open
	await rest(3.0)

func hot_ben() -> void:
	await go(0, 0, 4)
	ok("Ben sees the chest", await wait(func(): return see(2, 0, 0) == "chest~1", 40))
	Net.act("chat", ["watching"])
	ok("and its lid, though only Ann looks inside", await wait(func(): return lids.size() >= 2, 20) and lids[0] == [1, 2] and lids[1] == [0, 2] and see(2, 0, 0) == "chest~1", str(lids))
	ok("Ben sees the furnace burn", await wait(func(): return see(-2, 0, 0) == "furnace~on~2", 30))

func cold_ben() -> void:
	await go(0, 0, 3)
	ok("after a sudden stop the furnace goes on burning", await wait(func(): return see(-2, 0, 0) == "furnace~on~2", 6), see(-2, 0, 0))
	ok("and the chest is shut", see(2, 0, 0) == "chest~1" and lids.is_empty(), see(2, 0, 0))
	use(2, 0, 0)
	ok("with everything in it", await wait(func(): return got.has("box") and got.box[1].slots[4] == ["gold_ingot", 3, 0], 3), str(got.get("box")))
	use(-2, 0, 0)
	ok("looking elsewhere shuts it", await wait(func(): return lids == [[1, 2], [0, 2]], 3), str(lids))
	await wait(func(): return got.has("box") and got.box[1].type == "furnace" and got.box[1].slots[0] != null, 3)
	var had := count("raw_copper")
	Net.act("quick", [100])
	await wait(func(): return count("raw_copper") > had, 3) # the bag may come after the dark furnace
	ok("a furnace that is emptied goes dark", await now(-2, 0, 0, "furnace~2"), see(-2, 0, 0))
	var n := count("raw_copper")
	await smash(-2, 0, 0)
	ok("and gives itself and its things when it is broken", see(-2, 0, 0) == "air" and count("coal") > 0 and count("copper_ingot") > 0 and count("raw_copper") == n, "%s %d %d" % [see(-2, 0, 0), count("coal"), count("copper_ingot")])

# ---------------------------------------------------------------- to relax: places for several, things that move
func sit(x: int, z: int) -> Array:
	var n := sat.size()
	Net.act("home_sit", [at.x + x, at.y, at.z + z])
	return sat[-1] if await wait(func(): return sat.size() > n, 1.5) else []
func moves(x: int, z: int, on: int) -> bool: return await wait(func(): return cozy.any(func(q): return q == [x, z, on]), 4)

func soft_ann() -> void:
	cmd("op Ben")
	cmd("fill %d %d %d %d %d %d stone" % [at.x - 10, at.y - 1, at.z - 10, at.x + 10, at.y - 1, at.z + 10])
	await rest(0.5)
	await go(3, 0, 3)
	await put("hot_tub", 4, 0, 0)
	ok("a hot tub takes four blocks", see(4, 0, 0) == "hot_tub" and see(5, 0, 1) == "hot_tub~part3", see(5, 0, 1))
	await put("picnic_table", 0, 0, 0, 1)
	ok("a picnic table takes six", see(0, 0, 0) == "picnic_table~1" and see(2, 0, -1) == "picnic_table~part5~1", see(2, 0, -1))
	await put("hanging_chair", 7, 0, 3)
	await put("orange_bean_bag", 7, 0, 5)
	await put("aquarium", 7, 0, 7)
	await put("plush_bear", 5, 0, 7)
	print("SCENE ready")
	ok("Ben has come", await wait(func(): return chat.any(func(t): return "here I am" in t), 40))
	await go(4, 0, 2)
	var mine := await sit(4, 0)
	ok("Ann soaks", mine.size() == 6 and await moves(4, 0, 1), str(mine))
	cmd("say in the tub")
	ok("Ben found another place", await wait(func(): return chat.any(func(t): return "me too" in t), 20))
	Net.act("home_up", [])
	await rest(0.3)
	await go(6, 0, 3)
	cozy.clear()
	ok("she takes the hanging chair", (await sit(7, 3)).size() == 6 and await moves(7, 3, 1))
	cmd("say swinging")
	ok("Ben asked for it too", await wait(func(): return chat.any(func(t): return "no room" in t), 20))
	Net.act("home_up", [])
	ok("the chair comes to rest", await moves(7, 3, 0))
	await go(6, 0, 5)
	await take("blue_dye")
	Net.act("apply", [at.x + 7, at.y, at.z + 5])
	ok("dye colours a bean bag", await now(7, 0, 5, "blue_bean_bag"), see(7, 0, 5))
	await go(2, 0, -6)
	await put("green_bed", 0, 0, -6)
	home = {}
	sat.clear()
	use(0, 0, -6)
	ok("a bed is home, and one lies in it", await wait(func(): return lives(0, -6) and sat.size() == 1, 3), str([home, sat]))
	await go(0, 0, 8) # leaves the bed without a word
	await rest(1.0)
	cmd("say bed is free")
	ok("Ben is done", await wait(func(): return chat.any(func(t): return "good night" in t), 30))

func soft_ben() -> void:
	ok("Ben sees the scene", await wait(func(): return see(5, 0, 7) == "plush_bear", 40))
	await go(5, 0, 2)
	cmd("say here I am")
	ok("Ann sits in the tub", await wait(func(): return chat.any(func(t): return "in the tub" in t), 30) and await moves(4, 0, 1))
	var mine := await sit(4, 0)
	ok("there is another place for Ben", mine.size() == 6, str(mine))
	cmd("say me too")
	ok("Ann swings", await wait(func(): return chat.any(func(t): return "swinging" in t), 30))
	Net.act("home_up", [])
	await go(6, 0, 4)
	ok("and nobody else fits in", (await sit(7, 3)).is_empty() and chat.any(func(t): return "already sits" in t))
	cmd("say no room")
	await go(6, 0, 7)
	cozy.clear()
	use(7, 0, 7)
	ok("the fish are fed", await moves(7, 7, 1))
	use(5, 0, 7)
	ok("the bear is squeezed", await moves(5, 7, 1))
	await go(3, 0, 0)
	var who_sits := []
	for z in [0, -1]: who_sits.append(await sit(0, z))
	ok("two places on one bench", who_sits.all(func(q): return q.size() == 6) and who_sits[0][5] != who_sits[1][5], str(who_sits))
	ok("the bed is free", await wait(func(): return chat.any(func(t): return "bed is free" in t), 40))
	await go(1, 0, -6)
	ok("Ben lies in it", (await sit(0, -6)).size() == 6)
	cmd("say good night")
	await rest(0.5)

func hard_ben() -> void:
	ok("the tub stands after the server died", await wait(func(): return see(4, 0, 0) == "hot_tub", 30) and see(5, 0, 1) == "hot_tub~part3")
	ok("nothing that moved was saved", see(7, 0, 3) == "hanging_chair" and see(7, 0, 7) == "aquarium" and see(7, 0, 5) == "blue_bean_bag", str([see(7, 0, 3), see(7, 0, 7), see(7, 0, 5)]))
	await go(6, 0, 3)
	ok("and its places are free", (await sit(4, 0)).size() == 6)
	Net.act("home_up", [])
	await smash(5, 0, 1)
	ok("breaking one part takes the whole tub", see(4, 0, 0) == "air" and see(5, 0, 0) == "air" and see(4, 0, 1) == "air", see(4, 0, 0))
