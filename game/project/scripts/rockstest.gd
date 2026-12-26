extends "res://scripts/selftest.gd"
## Asteroid belts with a running server, run by tools/test_rocks.sh: digging, missing a rock, calling a ship, and a belt that drifts on.

var who := ""
var ships := {}
var B := 0
var turns := {}

func _ready() -> void:
	var Main := preload("res://scripts/main.gd")
	who = Main.arg("--who")
	var part := Main.arg("--part")
	B = Data.planet_index["lantern"]
	Net.message.connect(_news)
	Net.blocks.connect(func(b: int, d: PackedInt32Array) -> void: if b == B: for i in range(0, d.size(), 4): W.remote_block(d[i], d[i + 1], d[i + 2], d[i + 3]))
	W = Data.make_world("lantern")
	Net.column.connect(func(b: int, cx: int, cz: int, d: PackedInt32Array) -> void: if b == B: W.set_edits(cx, cz, d))
	Net.join("127.0.0.1", int(Main.arg("--port", "24665")))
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
	if k == "belts": # before anything is made of it, as in the game
		turns = d
		var old: int = Data.turns.get("lantern", 0)
		for id in d: Data.turns[id] = int(d[id])
		if old != int(d.lantern): W = Data.make_world("lantern")
	on_msg(k, d)
	match k:
		"welcome": ships = d.ships.duplicate()
		"ship": ships[d.id] = d
		"ship_gone": ships.erase(d)

func go(line: String) -> void:
	var n: int = P.seq
	cmd(line)
	await wait(func(): return P.seq != n)
	await rest(0.3)
func own() -> Dictionary:
	for q in ships.values(): if q.owner_name == who: return q
	return {"b": -9, "pos": [0, 0, 0], "id": "", "pilot": 0}
func at(x: float, y: float, z: float) -> int:
	W.ensure(int(floor(x)) >> 5, int(floor(z)) >> 5)
	return W.get_block(int(floor(x)), int(floor(y)), int(floor(z)))
func on_rock(pos: Array) -> bool: return (at(pos[0], pos[1] - 1, pos[2]) > 0 or at(pos[0], pos[1] - 2, pos[2]) > 0) and at(pos[0], pos[1] + 0.1, pos[2]) == 0 # a ship stands as high as the highest block under it
func said(t: String) -> bool: return chat.any(func(q): return t in str(q))

func dig() -> void:
	ok("the game knows which rocks each belt has", turns.size() == 5, str(turns))
	await go("tp lantern")
	ok("arrives on top of an asteroid", P.b == B and on_rock(P.pos), "%s" % [P])
	cmd("give %s drill 1" % who) if Data.items.has("drill") else cmd("give %s iron_pickaxe 1" % who)
	await rest(0.4)
	cmd("gamemode creative") # breaks at once
	await rest(0.3)
	var x := int(floor(P.pos[0])); var y := int(P.pos[1]) - 1; var z := int(floor(P.pos[2]))
	for i in 3:
		Net.act("break", [x + 1, y - i, z])
		await rest(0.35)
	ok("digs into it", await wait(func(): return at(x + 1, y - 2, z) == 0, 4), str(at(x + 1, y, z)))
	cmd("gamemode survival")
	await hold_new("chest")
	Net.act("place", [x + 1, y + 1, z])
	ok("a chest can't stay there", await wait(func(): return said("nothing can be kept"), 4) and at(x + 1, y + 1, z) == 0, str(chat.slice(-2)))
	await hold_new("cobblestone")
	Net.act("place", [x + 1, y + 1, z])
	ok("but blocks can be placed", await wait(func(): return at(x + 1, y + 1, z) == Data.bid("cobblestone"), 4))
	Net.act("nation", ["claim"])
	ok("nobody owns an asteroid", await wait(func(): return said("Nobody can own"), 4), str(chat.slice(-2)))
	# missing the rock
	var n: int = P.seq
	Net.send_state([P.seq, B, P.pos[0], -60.0, P.pos[2], 0.0, 0.0, 0, 0])
	ok("who misses the rock is carried back", await wait(func(): return P.seq != n, 5) and on_rock(P.pos), str(P))
	# a ship left at home comes here
	await go("tp earth 204592 38110")
	await hold_new("ship_wren")
	Net.act("place", [int(P.pos[0]), int(P.pos[1]), int(P.pos[2]) - 3, 0])
	ok("puts a ship down on Earth", await wait(func(): return own().id != "", 5), str(chat.slice(-2)))
	await go("tp lantern")
	Net.act("recall", [])
	ok("it comes to the asteroid", await wait(func(): return own().b == B, 5), str(chat.slice(-2)))
	var s := own()
	ok("and lands on firm ground close by", on_rock(s.pos) and Space.dist(s.pos, P.pos) < 60.0, "%s %s" % [s.pos, P.pos])
	await rest(14.0) # until it has landed

func drift() -> void: # Ben, while Ann is away; her ship stands there
	var was := W.rocks()
	cmd("drift lantern")
	ok("the belt drifts on", await wait(func(): return int(turns.get("lantern", 0)) == 1, 5), str(chat.slice(-2)))
	await rest(0.4)
	ok("its rocks are others", W.rocks() != was)
	for q in ships.values(): if q.b == B: ok("a ship that was left there stands on one of them", on_rock(q.pos), str(q.pos))
	ok("there was a ship", ships.values().any(func(q): return q.b == B))

func back() -> void: # Ann again
	ok("comes back to the belt", P.b == B, str(P))
	ok("the game made the new rocks", int(turns.lantern) == 1)
	ok("and stands on firm ground beside the ship", on_rock(P.pos) and Space.dist(own().pos, P.pos) < 12.0, "%s %s" % [P.pos, own().pos])

func hold_new(item: String) -> void:
	cmd("give %s %s 1" % [who, item])
	await rest(0.4)
	await hold(item)
