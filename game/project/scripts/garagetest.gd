extends "res://scripts/selftest.gd"
## Vehicle pads and landing pads, run by tools/test_garage.sh. Each part is one visit.

const AT := [204045.5, 200.0, 35244.5] ## a platform in the air
var who := ""
var ships := {}
var pads := {}

func _ready() -> void:
	var Main := preload("res://scripts/main.gd")
	who = Main.arg("--who")
	var part := Main.arg("--part")
	Net.message.connect(_news)
	Net.blocks.connect(func(_b: int, d: PackedInt32Array) -> void: for i in range(0, d.size(), 4): W.remote_block(d[i], d[i + 1], d[i + 2], d[i + 3]))
	W = Data.make_world("earth")
	Net.column.connect(func(_b: int, cx: int, cz: int, d: PackedInt32Array) -> void: W.set_edits(cx, cz, d))
	Net.join("127.0.0.1", int(Main.arg("--port", "24971")))
	ok("%s connects (%s)" % [who, part], await wait(Net.online))
	Net.act("hello", [{"protocol": Data.PROTOCOL, "hash": Data.content_hash, "name": who, "token": "", "skin": PackedByteArray()}])
	await wait(func(): return got.has("welcome"))
	var w: Dictionary = got.get("welcome", {})
	if w.is_empty(): ok("welcomed", false)
	else:
		if not w.started:
			Net.act("start", ["earth"])
			await wait(func(): return got.has("arrive"))
		else: P = {"b": w.b, "pos": w.pos, "seq": w.seq}
		await rest(0.6)
		await call(part)
	print("RESULT %s %s (%d failed)" % [part, "FAILED" if fails else "PASSED", fails])
	Net.leave()
	get_tree().quit(1 if fails else 0)

func _news(k: String, d: Variant) -> void:
	on_msg(k, d)
	match k:
		"welcome": ships = d.ships.duplicate()
		"ship": ships[d.id] = d
		"ship_gone": ships.erase(d)
		"pads": pads = d
		"pad": pads[d.id] = d
		"pad_gone": pads.erase(d)

func go(at: Array) -> void:
	var n: int = P.seq
	cmd("tp %f %f %f" % at)
	await wait(func(): return P.seq != n)
	await rest(0.25)
func near(a: Array, b: Array, r := 0.05) -> bool: return Space.dist(a, b) < r
func ship(item: String) -> Dictionary:
	for q in ships.values(): if q.item == item: return q
	return {"b": -9, "pos": [0, 0, 0], "id": ""}
func pad(item: String) -> Dictionary:
	for q in pads.values(): if q.item == item: return q
	return {"pos": [0, 0, 0], "id": ""}
func block(x: float, y: float, z: float) -> String:
	W.ensure(int(floor(x)) >> 5, int(floor(z)) >> 5)
	return Data.blocks[W.get_block(int(floor(x)), int(floor(y)), int(floor(z)))].id
func give(item: String) -> void:
	cmd("give %s %s 1" % [who, item])
	await hold(item)
func put(item: String) -> bool:
	await give(item)
	got.erase("garage_new")
	Net.act("place", [int(P.pos[0]), int(P.pos[1]), int(P.pos[2]) - 2, 0])
	return await wait(func(): return got.has("garage_new"), 4)

func place() -> void:
	await go(AT)
	cmd("fill %d %d %d %d %d %d stone" % [AT[0] - 30, AT[1] - 2, AT[2] - 30, AT[0] + 30, AT[1] - 1, AT[2] + 30])
	cmd("setblock %d %d %d dirt" % [AT[0], AT[1], AT[2] - 5])
	await rest(0.5)
	await go(AT)
	ok("a rover comes with a pad", await put("rover"), str(chat.slice(-2)))
	var v := ship("rover")
	var q := pad("rover")
	if v.id == "" or q.id == "": return
	ok("they belong together", q.veh == v.id and v.home == q.id and near(v.pos, q.pos, 0.2), "%s %s" % [v.pos, q.pos])
	ok("the pad is part of the ground", block(q.pos[0], q.pos[1] - 1, q.pos[2]) == "pad_deck" and is_equal_approx(q.pos[1], AT[1]), "%s %s" % [q.pos, block(q.pos[0], q.pos[1] - 1, q.pos[2])])
	ok("a hovercraft keeps clear of it", await put("hovercraft") and absf(pad("hovercraft").pos[0] - q.pos[0]) + absf(pad("hovercraft").pos[2] - q.pos[2]) >= 5.0, str(pad("hovercraft").get("pos")))
	await give("landing_pad")
	await go([AT[0], AT[1], AT[2] + 6])
	Net.send_state([P.seq, 0, P.pos[0], P.pos[1], P.pos[2], PI, 0.0, 1, 0]) # looking away from the rover
	await rest(0.3)
	got.erase("garage_new")
	Net.act("apply", [int(P.pos[0]), int(P.pos[1]) - 1, int(P.pos[2]) + 2])
	ok("a landing pad can be set down", await wait(func(): return got.has("garage_new"), 4), str(chat.slice(-2)))
	# drive off and leave it there
	await go([v.pos[0] + 3, AT[1], v.pos[2]])
	Net.act("board", [v.id])
	ok("gets in", await wait(func(): return got.has("aboard")))
	cmd("gamemode creative") # no speed limit, so the drive is short
	await rest(0.3)
	for i in 12:
		Net.send_state([P.seq, 0, AT[0] - 20.0, AT[1] + 0.02, AT[2] + 3.0, 0.0, 0.0, 4, 0, [0.0, 0.0, 0.0, 1.0]])
		await rest(0.05)
	Net.act("exit", [])
	await rest(0.5)
	v = ship("rover")
	ok("the rover stays where it was left", v.pilot == 0 and near(v.pos, [AT[0] - 20.0, AT[1], AT[2] + 3.0], 0.3), str(v))

func gone() -> void: # Ben, while Ann is away
	await rest(1.5)
	var v := ship("rover")
	ok("the vehicles of a player who left are gone", v.b == Aloft.AWAY and ship("hovercraft").b == Aloft.AWAY, str(v.b))
	ok("the pads are still there", pads.size() == 3, str(pads.size()))
	await go([AT[0], AT[1], AT[2]])
	cmd("deop Ben") # admins may tidy up pads
	await rest(0.3)
	Net.act("garage_call", [pad("rover").id])
	Net.act("garage_pack", [pad("rover").id])
	await rest(0.8)
	ok("somebody else can't call it or take the pad", ship("rover").b == Aloft.AWAY and pads.size() == 3)

func back() -> void:
	var v := ship("rover")
	ok("back: the rover stands where it was left", await wait(func(): return ship("rover").b == 0, 3) and near(ship("rover").pos, [AT[0] - 20.0, AT[1], AT[2] + 3.0], 0.3), "%s %s %s" % [ship("rover").b, ship("rover").pos, ship("rover").get("away")])
	await go([AT[0], AT[1], AT[2]])
	Net.act("garage_call", [pad("rover").id])
	ok("the pad brings it back", await wait(func(): return got.has("garage_home"), 3) and near(ship("rover").pos, pad("rover").pos, 0.2), str(ship("rover").pos))
	var q := pad("rover")
	Net.act("garage_pack", [q.id])
	ok("both go back into the bag", await wait(func(): return not pads.has(q.id) and ship("rover").id == "" and count("rover") == 1, 3), "%d" % count("rover"))
	await rest(0.4)
	ok("and the land is as it was", block(q.pos[0], q.pos[1] - 1, q.pos[2]) == "stone" and block(AT[0], AT[1], AT[2] - 5) == "dirt", "%s %s" % [block(q.pos[0], q.pos[1] - 1, q.pos[2]), block(AT[0], AT[1], AT[2] - 5)])
	# leaving the game while sitting in one
	await go([pad("hovercraft").pos[0] + 3, AT[1], pad("hovercraft").pos[2]])
	Net.act("board", [ship("hovercraft").id])
	ok("sits in the hovercraft", await wait(func(): return got.has("aboard")))
	for i in 12:
		Net.send_state([P.seq, 0, AT[0] - 20.0, AT[1] + 0.6, AT[2] - 12.0, 0.0, 0.0, 4, 0, [0.0, 0.0, 0.0, 1.0]])
		await rest(0.05)
func seated() -> void:
	ok("still sits in it after coming back", got.welcome.back.has("id") and got.welcome.back.pilot and near(P.pos, [AT[0] - 20.0, AT[1], AT[2] - 12.0], 1.5), "%s %s" % [got.welcome.back, P.pos])
	Net.act("exit", [])
	await rest(0.4)
	# a ship that is called uses the landing pad
	var lp := pad("landing_pad")
	await give("ship_wren")
	await go([AT[0], AT[1] + 40, AT[2] + 400])
	cmd("fill %d %d %d %d %d %d stone" % [P.pos[0] - 12, P.pos[1] - 1, P.pos[2] - 12, P.pos[0] + 12, P.pos[1] - 1, P.pos[2] + 12])
	await rest(0.4)
	await go([AT[0], AT[1] + 40, AT[2] + 400])
	Net.act("place", [int(P.pos[0]), int(P.pos[1]), int(P.pos[2]) - 2, 0])
	ok("a ship far away", await wait(func(): return ship("ship_wren").id != "", 4), str(chat.slice(-2)))
	ok("without a pad of its own", pads.size() == 2)
	await go([AT[0], AT[1], AT[2]])
	Net.act("recall", [])
	ok("lands on the landing pad when called", await wait(func(): return near(ship("ship_wren").pos, lp.pos, 0.6), 45), "%s, pad %s, %s" % [ship("ship_wren").get("pos"), lp.pos, chat.slice(-2)])

## The yard of a town is a landing pad for everybody, and gets free again when the owner of a ship has left.
func town() -> void:
	var yard: Dictionary = Pads.yards(0)[0]
	await give("ship_wren")
	await go([yard.pos[0], 220.0, yard.pos[2] + 400.0])
	cmd("fill %d %d %d %d %d %d stone" % [P.pos[0] - 12, P.pos[1] - 1, P.pos[2] - 12, P.pos[0] + 12, P.pos[1] - 1, P.pos[2] + 12])
	await rest(0.4)
	await go([yard.pos[0], 220.0, yard.pos[2] + 400.0])
	Net.act("place", [int(P.pos[0]), int(P.pos[1]), int(P.pos[2]) - 2, 0])
	ok("a ship outside the town", await wait(func(): return ships.values().any(func(q): return q.item == "ship_wren" and q.owner_name == who), 4), str(chat.slice(-2)))
	var own := func() -> Dictionary: return ships.values().filter(func(q): return q.item == "ship_wren" and q.owner_name == who)[0]
	await go([yard.pos[0] + 14.0, yard.pos[1] + 1.0, yard.pos[2] + 14.0])
	Net.act("recall", [])
	ok("a called ship lands on the yard of the town", await wait(func(): return near(own.call().pos, yard.pos, 0.8), 45), "%s, yard %s, %s" % [own.call().get("pos"), yard.pos, chat.slice(-2)])
	await rest(3.0)
	ok("and stays while its owner is there", near(own.call().pos, yard.pos, 0.8))
	await go([AT[0], AT[1], AT[2]])
	ok("it makes room when they are gone", await wait(func(): return Space.dist(own.call().pos, yard.pos) > 20.0, 75), str(own.call().pos))
	ok("and waits close by on the ground", own.call().b == 0 and Space.dist(own.call().pos, yard.pos) < 140.0, str(own.call().pos))
