extends "res://scripts/loottest.gd"
## Several new players at one crash site, each its own program, run by tools/test_camp.sh. Ann takes all the iron and
## digs, Ben still finds iron, Cat has finished the tutorial and may break nothing. The server dies once on the way.

var list := PackedInt32Array() ## the site's materials: [x, y, z, id, ...]

func _ready() -> void:
	var Main := preload("res://scripts/main.gd")
	who = Main.arg("--who")
	var part := Main.arg("--part")
	var planet := Main.arg("--planet", "earth")
	Net.message.connect(_news)
	Net.blocks.connect(func(b, d): for i in range(0, d.size(), 4): core(b).remote_block(d[i], d[i + 1], d[i + 2], d[i + 3]))
	Net.column.connect(func(b, x, z, d): core(b).set_edits(x, z, d))
	Net.join("127.0.0.1", int(Main.arg("--port", "24990")))
	ok("%s connects" % who, await wait(Net.online))
	Net.act("hello", [{"protocol": Data.PROTOCOL, "hash": Data.content_hash, "name": who, "token": "", "skin": SkinArt.paint(SkinArt.DEFAULT).save_png_to_buffer()}])
	await wait(func(): return got.has("welcome"))
	var b: int = Data.planet_index[planet]
	if not got.welcome.started:
		Net.act("start", [planet])
		await wait(func(): return got.has("arrive"))
	else: P = {"b": got.welcome.b, "pos": got.welcome.pos, "seq": got.welcome.seq}
	W = core(b)
	var s: PackedInt32Array = Data.sites[planet]
	for i in range(-3, 4): for j in range(-3, 4): W.ensure((s[8] >> 5) + i, (s[9] >> 5) + j)
	at = Vector3i(s[8], W.top_y(s[8], s[9]) + 1, s[9])
	list = W.starter(at.x, at.z)
	if who == "Cat": cmd("tutorial skip")
	if P.b == b: await go(at.x + 3.5, at.y + 1.0, at.z + 0.5)
	await rest(1.0)
	await call(part + "_" + who.to_lower())
	print("RESULT %s %s (%d failed)" % [who, "FAILED" if fails else "PASSED", fails])
	get_tree().quit(1 if fails else 0)

## Where the blocks of these kinds stand: [Vector3i]
func spots(kind: String) -> Array:
	var out := []
	for i in range(0, list.size(), 4): if Data.blocks[list[i + 3]].id.contains(kind): out.append(Vector3i(list[i], list[i + 1], list[i + 2]))
	return out
func missing(kind := "") -> int:
	var n := 0
	for i in range(0, list.size(), 4): if (kind == "" or Data.blocks[list[i + 3]].id.contains(kind)) and W.get_block(list[i], list[i + 1], list[i + 2]) != list[i + 3]: n += 1
	return n

## The foot of the first standing tree. Logs also lie on the ground, and those have nothing to fall.
func trunk() -> Vector3i:
	var logs := spots("_log")
	for p in logs: if not (p + Vector3i.DOWN) in logs and (p + Vector3i.UP) in logs and (p + Vector3i.UP * 2) in logs: return p
	return logs[0]

## Everything of wood or leaves around that tree, also what is out of reach.
func tree(kind: String) -> int:
	var p := trunk()
	var n := 0
	for x in range(p.x - 6, p.x + 7): for z in range(p.z - 6, p.z + 7): for y in range(p.y - 2, p.y + 16):
		if Data.blocks[maxi(0, W.get_block(x, y, z))].id.contains(kind): n += 1
	return n

## Breaks one block the way a player does: near it, and as fast as the tool allows.
func mine(p: Vector3i) -> bool:
	if Vector3(P.pos[0] - p.x, P.pos[1] - p.y, P.pos[2] - p.z).length() > 4.0: await go(p.x + 0.5, p.y + 2.0, p.z + 1.5)
	var id: int = W.get_block(p.x, p.y, p.z)
	if id <= 0: return false
	await rest(Game.break_time(Data.blocks[id], Data.item(inv[0][0]) if inv[0] else {}, false) + 0.06)
	Net.act("break", [p.x, p.y, p.z])
	return await wait(func(): return W.get_block(p.x, p.y, p.z) <= 0, 0.7)

func tool_(id: String) -> void:
	cmd("give %s %s" % [who, id])
	await wait(func(): return count(id) > 0, 3)
	await hold(id)

func one_ann() -> void:
	ok("the site has iron, copper, fuel, trees and rocks", spots("iron").size() >= 18 and spots("copper").size() >= 12 and spots("_log").size() >= 20, "%d places" % (list.size() / 4))
	ok("everything stands when a player arrives", missing() == 0, str(missing()))
	var leaves := tree("_leaves")
	var wood := tree("_log")
	Net.act("chat", ["Ann has counted"])
	await tool_("iron_pickaxe")
	var soil := Vector3i(at.x + 9, W.top_y(at.x + 9, at.z), at.z)
	ok("Ann may dig near her pod", await mine(soil), block(soil))
	ok("but not right under it", not await mine(Vector3i(at.x + 1, W.top_y(at.x + 1, at.z), at.z)))
	cmd("give Ann furnace 1")
	cmd("give Ann brick_block 1")
	await rest(0.4)
	await go(soil.x + 0.5, soil.y + 2.0, soil.z + 2.5)
	await hold("brick_block")
	Net.act("place", [soil.x, soil.y, soil.z])
	await rest(0.4)
	ok("no house near the pod", block(soil) != "brick_block" and count("brick_block") == 1, block(soil))
	await hold("furnace")
	var oven := Vector3i(soil.x + 2, W.top_y(soil.x + 2, soil.z) + 1, soil.z)
	Net.act("place", [oven.x, oven.y, oven.z])
	ok("the furnace may stand there", await wait(func(): return block(oven) == "furnace", 3), block(oven))
	await go(oven.x + 0.5, oven.y + 1.0, oven.z + 1.5)
	got.erase("box")
	Net.act("use", [oven.x, oven.y, oven.z])
	await wait(func(): return got.has("box"), 3)
	cmd("give Ann raw_copper 7")
	await rest(0.3)
	Net.act("quick", [slot_of("raw_copper")])
	await rest(0.3)
	ok("copper lies in the furnace", got.box[1].slots[0] != null and count("raw_copper") == 0, str(got.box[1].slots))
	Net.act("close", [])
	await hold("iron_pickaxe")
	for p in spots("iron_ore"): await mine(p)
	ok("Ann takes all the iron", await wait(func(): return missing("iron_ore") == spots("iron_ore").size() and count("raw_iron") == spots("iron_ore").size(), 3), "%d of %d, %d in the bag" % [missing("iron_ore"), spots("iron_ore").size(), count("raw_iron")])
	print("NOTE Ann done")
	var bare := await wait(func(): return tree("_leaves") < leaves, 30)
	await go(at.x + 3.5, at.y + 1.0, at.z + 0.5)
	ok("it grows back while Ben needs it", await wait(func(): return missing("iron_ore") < spots("iron_ore").size() - 2, 40), str(missing("iron_ore")))
	await wait(func(): return chat.has("Ben left"), 60)
	await wait(func(): return chat.has("Cat left"), 30)
	ok("what Ben broke is back when he leaves", await wait(func(): return missing("_log") == 0 and missing("iron_ore") == 0, 4), "%d logs, %d iron" % [missing("_log"), missing("iron_ore")])
	ok("also the whole tree with its leaves", bare and await wait(func(): return tree("_leaves") == leaves and tree("_log") == wood, 4), "%d of %d leaves, %d of %d logs" % [tree("_leaves"), leaves, tree("_log"), wood])
	ok("the hole Ann dug stays while she learns", block(soil) == "air")
	await hold("iron_pickaxe")
	for p in spots("coal").slice(0, 3) + spots("ember_ore").slice(0, 3): await mine(p)
	await rest(3.0) # saved by now
	print("NOTE Ann waits for the server to die")
	await wait(func(): return not Net.online(), 15)

func one_ben() -> void:
	await wait(func(): return chat.has("Ann has counted"), 6) # or she counts a tree that Ben has already cut
	await tool_("iron_axe")
	var foot := trunk()
	var before := count("#logs")
	var stood := tree("_log")
	for i in 3: await mine(foot + Vector3i.UP * i)
	ok("Ben may take wood, and a cut tree falls whole into the bag", await wait(func(): return count("#logs") >= before + 3 and count("#logs") - before == stood - tree("_log"), 3), "%d logs, %d gone" % [count("#logs") - before, stood - tree("_log")])
	await wait(func(): return missing("iron_ore") == spots("iron_ore").size(), 90)
	await wait(func(): return missing("iron_ore") == 0, 40)
	ok("Ben finds iron although Ann took all of it", missing("iron_ore") == 0, str(missing("iron_ore")))
	await tool_("iron_pickaxe")
	var took := await mine(spots("iron_ore")[0])
	ok("and can take it", await wait(func(): return count("raw_iron") == 1, 3), "broke it: %s, has %d" % [took, count("raw_iron")])

func one_cat() -> void:
	await tool_("iron_axe")
	var near := Vector3i.ZERO
	for p in spots("_log"): if Vector2(p.x - at.x, p.z - at.z).length() < 23: near = p
	ok("there is a tree near the pod", near != Vector3i.ZERO)
	ok("Cat has finished the tutorial and can't fell it", not await mine(near) and count("#logs") == 0, block(near))

# ------------------------------------------------------------------ after a sudden stop of the server
func two_ann() -> void:
	ok("Ann's broken blocks are remembered", missing() >= 3, str(missing()))
	var soil := at + Vector3i(9, 0, 0)
	var iron := count("raw_iron")
	cmd("tp %f %d %f" % [at.x + 300.5, at.y + 20, at.z + 0.5])
	await rest(0.5)
	cmd("tutorial skip")
	await rest(1.5)
	ok("the furnace and its copper are back in the bag", count("furnace") == 1 and count("raw_copper") + count("copper_ingot") == 7, "%d, %d" % [count("furnace"), count("raw_copper") + count("copper_ingot")])
	ok("and what she mined stays hers", count("raw_iron") == iron and iron > 0, str(iron))
	await go(at.x + 3.5, at.y + 1.0, at.z + 0.5)
	await rest(1.5)
	ok("everything has grown back", missing() == 0 and Data.fills(W.get_block(soil.x, W.height(soil.x, soil.z), soil.z)), "%d missing, %s" % [missing(), block(Vector3i(soil.x, int(W.height(soil.x, soil.z)), soil.z))])
	await tool_("iron_axe")
	ok("and now Ann can't break it either", not await mine(Vector3i(soil.x, int(W.height(soil.x, soil.z)), soil.z)))
