extends "res://scripts/selftest.gd"
## Several players in one world, each its own program, run by tools/test_crowd.sh. Everybody builds and
## breaks in the same place, where the planet's edges meet, and in the end all must see exactly the same.

const X0 := -7
const X1 := 7
const Y0 := 150
const Y1 := 156
var worlds := {}
var who := ""
var peers := {}
var friends := []
var mates := []
var z0 := 60000

func _ready() -> void:
	var Main := preload("res://scripts/main.gd")
	who = Main.arg("--who")
	seed(who.hash())
	Net.message.connect(_news)
	Net.blocks.connect(func(b, d):
		for i in range(0, d.size(), 4): core(b).remote_block(d[i], d[i + 1], d[i + 2], d[i + 3]))
	Net.column.connect(func(b, x, z, d): core(b).set_edits(x, z, d))
	Net.join("127.0.0.1", int(Main.arg("--port", "24990")))
	ok("%s connects" % who, await wait(Net.online))
	Net.act("hello", [{"protocol": Data.PROTOCOL, "hash": Data.content_hash, "name": who, "token": "", "skin": SkinArt.paint(SkinArt.DEFAULT).save_png_to_buffer()}])
	await wait(func(): return got.has("welcome"))
	Data.leave_out(got.welcome.off)
	if not got.welcome.started:
		Net.act("start", ["earth"])
		await wait(func(): return got.has("arrive"))
	else:
		P = {"b": got.welcome.b, "pos": got.welcome.pos, "seq": got.welcome.seq}
	if who == "Ann": cmd("gamemode creative")
	await rest(0.3)
	match Main.arg("--part"):
		"build": await build()
		"late": await late()
		"after": await after()
		_: await call(Main.arg("--part")) # combattest.gd, waytest.gd
	print("RESULT %s %s (%d failed)" % [who, "FAILED" if fails else "PASSED", fails])
	get_tree().quit(1 if fails else 0)

func core(b: int) -> GlobeWorld:
	if not worlds.has(b): worlds[b] = Data.make_world(Data.planets[b].id)
	return worlds[b]

func _news(k: String, d: Variant) -> void:
	on_msg(k, d)
	match k:
		"who": peers.get_or_add(d.name, {}).merge(d, true)
		"friends": friends = d
		"mates": mates = d
		"fly": pass

func go(x: float, y := 152.0, z := 60000.5) -> void:
	var s: int = P.seq
	cmd("tp %f %f %f" % [x, y, z])
	await wait(func(): return P.seq != s)
	await rest(0.15)

func here() -> GlobeWorld:
	var w := core(P.b)
	for cx in [-1, 0]: w.ensure(cx, z0 >> 5)
	return w

func picture() -> int:
	var w := here()
	var all := PackedInt32Array()
	for x in range(X0, X1): for y in range(Y0, Y1): for z in range(z0 - 3, z0 + 4): all.append(w.get_block(x, y, z))
	return hash(all)
func blocks_there() -> int:
	var n := 0
	for x in range(X0, X1): for y in range(Y0, Y1): for z in range(z0 - 3, z0 + 4): if here().get_block(x, y, z) > 0: n += 1
	return n

## Random building, shown at once on this side like in the real game.
func mess(n: int) -> void:
	var w := here()
	for i in n:
		var a := Vector3i(randi_range(X0, X1 - 1), randi_range(Y0, Y1 - 1), z0 + randi_range(-3, 3))
		Net.send_state([P.seq, P.b, P.pos[0], P.pos[1], P.pos[2], 0.0, 0.0, 0, 0])
		var id := w.get_block(a.x, a.y, a.z)
		if id > 0:
			w.set_block(a.x, a.y, a.z, 0)
			Net.act("break", [a.x, a.y, a.z])
		else:
			# Ben runs out of stone and goes on trying: the server has to correct him
			w.set_block(a.x, a.y, a.z, Data.bid(inv[0][0] if inv[0] else "stone"))
			Net.act("place", [a.x, a.y, a.z])
		await rest(0.05)

func build() -> void:
	cmd("give %s %s 99" % [who, {"Ann": "oak_planks", "Ben": "stone"}.get(who, "glass")])
	await wait(func(): return inv.size() and inv.any(func(q): return q != null))
	var i := 0
	while inv[i] == null: i += 1
	if i: Net.act("move", [i, 0, inv[i][1]])
	await rest(0.3)
	await go(1.5 if who == "Ann" else 315389.5, 156.5)
	await mess(120)
	if who == "Ann":
		await wait(func(): return peers.has("Ben"), 5)
		Net.act("friend", [peers.Ben.id, true])
		await mess(20)
	else:
		ok("Ben is asked to be friends", await wait(func(): return friends.size() == 1 and friends[0][2] == "wants", 12))
		# Ben leaves for the moon while Ann keeps building, then comes back
		cmd("tp luna")
		await rest(0.5)
		Net.act("friend", [friends[0][0], true])
	ok("%s has a friend" % who, await wait(func(): return friends.size() == 1 and friends[0][2] == "friend", 12))
	if who == "Ann":
		ok("Ann is told that Ben is on the moon", await wait(func(): return mates.size() == 1 and mates[0][1] == Data.planet_index.luna, 6), str(mates))
		await mess(60)
	else:
		await rest(4.0)
		cmd("tp earth")
		await rest(0.4)
	var x := 1.5 if who == "Ann" else 315389.5
	await go(x, 156.5)
	await rest(3.0)
	print("PICTURE %s %d (%d blocks)" % [who, picture(), blocks_there()])
	ok("%s still sees blocks" % who, blocks_there() > 20)
	await rest(4.0)

func late() -> void:
	await go(0.5, 156.5)
	await rest(2.0)
	ok("a stranger is not told where they are", mates.is_empty())
	print("PICTURE %s %d (%d blocks)" % [who, picture(), blocks_there()])

func after() -> void:
	await go(-3.5, 156.5)
	await rest(1.5)
	if who == "Ann": ok("still friends after the crash", friends.size() == 1 and friends[0][2] == "friend")
	print("PICTURE %s %d (%d blocks)" % [who, picture(), blocks_there()])
