extends "res://scripts/loottest.gd"
## Two ordinary players in a real ruin, run by tools/test_build.sh: they build in it and take each other's blocks away
## again, but nothing that belongs to the place, also after the server died without warning.

const PLACE := "earth_the_late_snow_hut" ## has walls, a furnace, furniture, a torch, crops, wild plants and a loot chest
const SEA := "earth_oil_platform"

var own := {} ## name -> Vector3i in the land as it was made
var fresh_: GlobeWorld ## the land as it was made, never told about changes

func _ready() -> void:
	var Main := preload("res://scripts/main.gd")
	who = Main.arg("--who")
	Net.message.connect(_news)
	Net.blocks.connect(func(b, d): for i in range(0, d.size(), 4): core(b).remote_block(d[i], d[i + 1], d[i + 2], d[i + 3]))
	Net.column.connect(func(b, x, z, d): core(b).set_edits(x, z, d))
	Net.join("127.0.0.1", int(Main.arg("--port", "24990")))
	ok("%s connects" % who, await wait(Net.online))
	Net.act("hello", [{"protocol": Data.PROTOCOL, "hash": Data.content_hash, "name": who, "token": "", "skin": SkinArt.paint(SkinArt.DEFAULT).save_png_to_buffer()}])
	await wait(func(): return got.has("welcome"))
	if not got.welcome.started:
		Net.act("start", ["earth"])
		await wait(func(): return got.has("arrive"))
		cmd("tutorial skip")
	else: P = {"b": got.welcome.b, "pos": got.welcome.pos, "seq": got.welcome.seq}
	fresh_ = Data.make_world("earth")
	look(PLACE)
	await call(Main.arg("--part") + "_" + who.to_lower())
	print("RESULT %s %s (%d failed)" % [who, "FAILED" if fails else "PASSED", fails])
	get_tree().quit(1 if fails else 0)

func was(p: Vector3i) -> Dictionary: return Data.blocks[maxi(0, fresh_.get_block(p.x, p.y, p.z))]
func air(p: Vector3i) -> bool: return was(p).id == "air"

## Finds one spot of each kind in the place.
func look(id: String) -> void:
	var q: Dictionary = Data.places.earth.filter(func(p): return p.id == id)[0]
	W = core(0)
	for z in range((q.z - q.r) >> 5, ((q.z + q.r) >> 5) + 1): for x in range((q.x - q.r) >> 5, ((q.x + q.r) >> 5) + 1):
		W.ensure(x, z)
		fresh_.ensure(x, z)
	own.clear()
	at = Vector3i(q.x, fresh_.top_y(q.x, q.z) + 1, q.z)
	for d in range(0, int(q.r) - 4): for z in range(q.z - d, q.z + d + 1): for x in range(q.x - d, q.x + d + 1):
		if maxi(absi(x - q.x), absi(z - q.z)) != d: continue
		var top := fresh_.top_y(x, z)
		for y in range(maxi(2, top - 12), maxi(top, int(Space.SEA)) + 2):
			var p := Vector3i(x, y, z)
			var bl := was(p)
			var up := air(p + Vector3i.UP) and air(p + Vector3i.UP * 2)
			var kind := ""
			if bl.get("of", bl.id) in ["torch", "furnace"]: kind = bl.get("of", bl.id)
			elif bl.get("use") == "loot": kind = "loot"
			elif bl.get("use") == "pick": kind = "crop"
			elif bl.shape == "model": kind = "model"
			elif bl.shape == "liquid" and air(p + Vector3i.UP): kind = "water"
			elif bl.shape == "cross" and Places.open(fresh_.get_block(x, y, z)) and up: kind = "plant"
			elif bl.shape == "cube" and bl.solid and "planks" in bl.id: kind = "wall"
			elif bl.shape == "cube" and bl.solid and y == top and up and air(p + Vector3i.UP * 3) and not Farm.is_leaf(bl):
				if range(-1, 3).all(func(i): return air(p + Vector3i(i, 1, 0)) and was(p + Vector3i(i, 0, 0)).solid): kind = "ground"
			if kind != "" and not own.has(kind): own[kind] = p

func near(p: Vector3i) -> void: await go(p.x + 0.5, p.y + 2.2, p.z + 1.6)
func put(item: String, p: Vector3i) -> void:
	await hold(item)
	Net.act("place", [p.x, p.y, p.z, 0])
func take(p: Vector3i) -> void:
	await hold("iron_pickaxe")
	await rest(0.9) # the server ignores hands that are too fast
	Net.act("break", [p.x, p.y, p.z])
func becomes(p: Vector3i, id: String, sec := 3.0) -> bool: return await wait(func(): return block(p) == id, sec)

func one_ben() -> void:
	ok("the place has something of everything", ["wall", "torch", "furnace", "model", "crop", "loot", "plant", "ground"].all(func(k): return own.has(k)), str(own))
	for i in ["iron_pickaxe 1", "cobblestone 20", "chest 1", "oak_table 1", "white_bed 1", "torch 3", "oak_door 1", "iron_hoe 1", "water_bucket 1", "poppy 2"]: cmd("give Ben " + i)
	await wait(func(): return count("poppy") == 2, 4)
	var g: Vector3i = own.ground + Vector3i.UP
	# what belongs to the place stays
	for k in ["wall", "torch", "furnace", "model", "crop", "loot", "plant", "ground"]:
		var p: Vector3i = own[k]
		var id := block(p)
		await near(p)
		await hold("iron_pickaxe")
		await take(p)
		await rest(0.5)
		ok("the %s of the place can't be broken" % k, block(p) == id, "%s, now %s" % [id, block(p)])
	ok("and players are told why", chat.any(func(t): return t.contains("You can build here")), str(chat.slice(-1)))
	for k in ["torch", "crop"]:
		await near(own[k])
		var id := block(own[k])
		await put("cobblestone", own[k])
		await rest(0.4)
		ok("nor built over: %s" % k, block(own[k]) == id and count("cobblestone") == 20, block(own[k]))
	for d in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK, Vector3i.UP]:
		var p: Vector3i = own.loot + d
		if not air(p): continue
		await near(own.loot)
		await put("cobblestone", p)
		await rest(0.4)
		ok("nobody walls up the loot chest", block(p) == "air" and chat[-1].contains("loot chest"), "%s, %s" % [block(p), chat[-1]])
		break
	await near(own.ground)
	await hold("iron_hoe")
	var soil := block(own.ground)
	Net.act("apply", [own.ground.x, own.ground.y, own.ground.z])
	await hold("water_bucket")
	Net.act("farm_pour", [g.x, g.y, g.z])
	await rest(0.5)
	ok("no digging up the ground and no flood", block(own.ground) == soil and block(g) == "air" and count("water_bucket") == 1, "%s, %s" % [block(own.ground), block(g)])
	# building
	await put("cobblestone", g)
	ok("Ben builds in the place", await becomes(g, "cobblestone") and await wait(func(): return count("cobblestone") == 19, 3), "%s, %d" % [block(g), count("cobblestone")])
	await take(g)
	ok("and takes it back", await becomes(g, "air") and await wait(func(): return count("cobblestone") == 20, 3), str(count("cobblestone")))
	var wild := block(own.plant)
	await near(own.plant)
	await put("cobblestone", own.plant)
	ok("he builds where a wild plant stood", await becomes(own.plant, "cobblestone"), block(own.plant))
	await take(own.plant)
	ok("and the plant comes back", await becomes(own.plant, wild), "%s, not %s" % [block(own.plant), wild])
	await near(own.ground)
	await hold("oak_table")
	Net.act("home_place", [g.x, g.y, g.z, 0, 0])
	ok("furniture may stand there", await wait(func(): return Data.base(maxi(0, W.get_block(g.x, g.y, g.z))) == "oak_table", 3), block(g))
	await take(g)
	ok("and be taken away", await becomes(g, "air") and await wait(func(): return count("oak_table") == 1, 3))
	await hold("white_bed")
	var turn := range(4).filter(func(t): return Pieces.plan("white_bed", g, t, 0).all(func(q): return q[0].z == g.z and air(q[0])))[0] as int
	Net.act("home_place", [g.x, g.y, g.z, turn, 0])
	ok("also a bed of two parts", await wait(func(): return Data.base(maxi(0, W.get_block(g.x, g.y, g.z))) == "white_bed", 3), block(g))
	await take(g)
	ok("which goes away whole", await wait(func(): return range(-1, 2).all(func(i): return block(g + Vector3i(i, 0, 0)) == "air") and count("white_bed") == 1, 4), "%s, %d in the bag" % [range(-1, 2).map(func(i): return block(g + Vector3i(i, 0, 0))), count("white_bed")])
	# what stays for Cat, and for after the restart
	await put("cobblestone", g)
	await becomes(g, "cobblestone")
	await put("chest", g + Vector3i(1, 0, 0))
	await wait(func(): return Data.base(maxi(0, W.get_block(g.x + 1, g.y, g.z))) == "chest", 3)
	got.erase("box")
	Net.act("use", [g.x + 1, g.y, g.z])
	await wait(func(): return got.has("box"), 3)
	Net.act("quick", [slot_of("torch")])
	ok("a chest there keeps things", await wait(func(): return got.has("box") and got.box[1].slots.any(func(q): return q != null and q[0] == "torch") and count("torch") == 0, 3))
	Net.act("close", [])
	Net.act("nation", ["claim"])
	await rest(0.4)
	ok("nobody can claim the place", not got.has("land") and chat.any(func(t): return t.contains("belongs to everyone")), str(chat.slice(-1)))
	print("NOTE Ben done")
	ok("Ben sees that Cat took his stone", await wait(func(): return block(g) == "air", 60))
	await rest(3.0) # saved by now
	print("NOTE Ben waits for the server to die")
	await wait(func(): return not Net.online(), 15)

func one_cat() -> void:
	var g: Vector3i = own.ground + Vector3i.UP
	cmd("give Cat iron_pickaxe")
	await near(own.ground)
	ok("Cat sees what Ben built", await wait(func(): return Data.base(maxi(0, W.get_block(g.x + 1, g.y, g.z))) == "chest" and block(g) == "cobblestone", 150))
	await rest(2.0)
	await hold("iron_pickaxe")
	await take(g)
	ok("Cat may take away what a player put there", await becomes(g, "air") and await wait(func(): return count("cobblestone") == 1, 3))
	# water comes back too
	look(SEA)
	ok("the platform stands in the sea", own.has("water"), str(own.get("water")))
	await near(own.water)
	await put("cobblestone", own.water)
	ok("Cat builds in the water of a place", await becomes(own.water, "cobblestone"), block(own.water))
	await hold("iron_pickaxe")
	await take(own.water)
	ok("and the water comes back", await becomes(own.water, "water"), block(own.water))

func two_ben() -> void:
	var g: Vector3i = own.ground + Vector3i.UP
	await near(own.ground)
	await wait(func(): return Data.base(maxi(0, W.get_block(g.x + 1, g.y, g.z))) == "chest", 5)
	got.erase("box")
	Net.act("use", [g.x + 1, g.y, g.z])
	ok("after a sudden stop the chest still stands and holds the torches", await wait(func(): return got.has("box") and got.box[1].slots.any(func(q): return q != null and q[0] == "torch" and q[1] >= 3), 3), str(got.get("box")))
	Net.act("close", [])
	await hold("iron_pickaxe")
	await take(own.ground)
	await rest(0.5)
	ok("the ground of the place is still protected", block(own.ground) == was(own.ground).id, block(own.ground))
	await take(g + Vector3i(1, 0, 0))
	ok("and what Ben built is still his to take, with the torches", await becomes(g + Vector3i(1, 0, 0), "air") and await wait(func(): return count("torch") >= 3 and count("chest") == 1, 3), "%d torches" % count("torch"))
	# a tree that somebody plants in the place grows around what stands there, and goes away whole
	var soil := Vector3i.ZERO
	for x in range(at.x - 16, at.x + 17): for z in range(at.z - 16, at.z + 17):
		var q := Vector3i(x, fresh_.top_y(x, z), z)
		if soil == Vector3i.ZERO and Farm.is_soil(was(q)) and range(1, 14).all(func(i): return range(-3, 4).all(func(k): return air(q + Vector3i(k, i, 0)) or i < 3 and Places.open(fresh_.get_block(q.x + k, q.y + i, q.z)))) and air(q + Vector3i.UP): soil = q
	var foot := soil + Vector3i.UP
	cmd("give Ben oak_sapling")
	cmd("give Ben iron_axe")
	await near(soil)
	await put("oak_sapling", foot)
	await becomes(foot, "oak_sapling")
	for i in 6: # the shape is left to chance, a big one may not fit
		cmd("grow 6")
		if await becomes(foot, "oak_log"): break
	ok("a sapling grows in the place", soil != Vector3i.ZERO and block(foot) == "oak_log", "%s: %s, %s" % [foot, block(foot), chat[-1]])
	await hold("iron_axe")
	await rest(0.9)
	Net.act("break", [foot.x, foot.y, foot.z])
	await rest(0.9)
	for i in range(-2, 3): for k in range(-2, 3): if block(foot + Vector3i(i, 0, k)) == "oak_log": # a big one has a trunk two blocks thick
		Net.act("break", [foot.x + i, foot.y, foot.z + k])
		await rest(0.9)
	ok("and falls whole", await wait(func(): return count("oak_log") >= 4 and range(12).all(func(i): return block(foot + Vector3i.UP * i) != "oak_log"), 3), "%d logs" % count("oak_log"))
	await wait(func(): return differs() == 0, 60) # leaves fade one after another, slower on a busy machine
	var changed := differs()
	ok("the place looks as it was made", changed == 0, "%d blocks differ %s" % [changed, odd])

var odd := "" ## one block that is not as it was made
func differs() -> int:
	var changed := 0
	for y in range(at.y - 12, at.y + 20): for z in range(at.z - 25, at.z + 26): for x in range(at.x - 25, at.x + 26):
		var p := Vector3i(x, y, z)
		if fresh_.get_block(x, y, z) >= 0 and block(p) != was(p).id:
			changed += 1
			odd = "%s: %s, was %s" % [p, block(p), was(p).id]
	if changed == 0: odd = ""
	return changed
