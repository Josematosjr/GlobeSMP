extends "res://scripts/selftest.gd"
## Leaving the game in a craft and coming back inside it, run by tools/test_seat.sh. Each part is one visit.

const PAD := [204045.5, 200.0, 35244.5] ## a platform in the air
const AIR := [204045.25, 230.0, 35330.75]
const FAR := [203400.0, 420.0, 36100.0]
const MEET := [204045.5, 270.0, 35100.5]
const TURN := [0.1, 0.7, -0.05, 0.7]
var who := ""
var ship := {} ## the only ship
var joined := 0 ## how often somebody took a seat beside the pilot

func _ready() -> void:
	var Main := preload("res://scripts/main.gd")
	who = Main.arg("--who")
	var part := Main.arg("--part")
	Net.message.connect(_news)
	Net.join("127.0.0.1", int(Main.arg("--port", "24970")))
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
		for id in w.ships: ship = w.ships[id]
		await call(part, w)
	print("RESULT %s %s (%d failed)" % [part, "FAILED" if fails else "PASSED", fails])
	if part != "lost": Net.leave() # that one just stops, as a crash does
	get_tree().quit(1 if fails else 0)

func _news(k: String, d: Variant) -> void:
	on_msg(k, d)
	if k == "ship":
		if ship and ship.crew.is_empty() and not d.crew.is_empty(): joined += 1
		ship = d

func go(at: Array) -> void:
	var n: int = P.seq
	cmd("tp %f %f %f" % at)
	await wait(func(): return P.seq != n)
	await rest(0.2)
func luna(o: Array) -> Array: return [Space.POS.luna[0] + o[0], Space.POS.luna[1] + o[1], Space.POS.luna[2] + o[2]]
func fly(b: int, at: Array, sec := 0.6) -> void:
	for i in int(sec / 0.05):
		Net.send_state([P.seq, b, at[0], at[1], at[2], 0.0, 0.0, 4, 0, TURN + [0.5, 0.0, 0.0, 0.0]])
		await rest(0.05)
func near(a: Array, b: Array, r := 0.01) -> bool: return Space.dist(a, b) < r
func turned(q: Array) -> bool:
	return absf(Quaternion(q[0], q[1], q[2], q[3]).normalized().dot(Quaternion(TURN[0], TURN[1], TURN[2], TURN[3]).normalized())) > 0.9999
func inside(w: Dictionary, name_: String, b: int, at: Array, pilot: bool, air := true, r := 0.01) -> void:
	var k: Dictionary = w.get("back", {})
	ok(name_, k.has("id") and k.pilot == pilot and k.air == air and w.b == b and near(w.pos, at, r) and ship.b == b and near(ship.pos, at, r), "%s, at %d %s, ship at %d %s" % [k, w.b, w.pos, ship.get("b", -9), ship.get("pos")])

# ------------------------------------------------------------------ Ann alone
func first(_w: Dictionary) -> void:
	cmd("gamemode creative")
	await go(PAD)
	cmd("fill %d %d %d %d %d %d stone" % [PAD[0] - 26, PAD[1] - 1, PAD[2] - 26, PAD[0] + 26, PAD[1] - 1, PAD[2] + 26])
	cmd("give %s ship_heron 1" % who)
	await hold("ship_heron")
	Net.act("place", [int(PAD[0]) + 2, int(PAD[1]), int(PAD[2])])
	ok("a ship can stand on a platform somebody built", await wait(func(): return not ship.is_empty()) and absf(ship.pos[1] - PAD[1]) < 0.2, str(ship.get("pos")))
	await go([ship.pos[0] + 5, PAD[1], ship.pos[2]])
	Net.act("board", [ship.id])
	ok("gets in", await wait(func(): return got.has("aboard")))
	await rest(0.4)
func lost(w: Dictionary) -> void:
	inside(w, "leaving in a parked ship: still seated in it", 0, ship.pos, true, false)
	await fly(0, AIR)
func again(w: Dictionary) -> void:
	inside(w, "a crash over a planet: back in the air, same place", 0, AIR, true)
	ok("and same direction", turned(ship.q), str(ship.q))
func built(w: Dictionary) -> void:
	var k: Dictionary = w.get("back", {})
	ok("somebody built there: back above it", k.has("id") and k.air and w.pos[1] > 241.0 and w.pos[1] < 275.0 and near([w.pos[0], 0, w.pos[2]], [AIR[0], 0, AIR[2]]), str(w.pos))
	await fly(-1, luna([14000.5, 9200.25, -300.0]))
func space(w: Dictionary) -> void:
	inside(w, "in space: back at the same place beside Luna", -1, luna([14000.5, 9200.25, -300.0]), true)
	ok("and same direction there", turned(ship.q))

# ------------------------------------------------------------------ with Ben
func builder(w: Dictionary) -> void:
	ok("the waiting ship is out of the world", ship.b == Aloft.AWAY and not w.back.has("id"), str(ship.b))
	cmd("gamemode creative")
	await go([AIR[0], 250.0, AIR[2]])
	cmd("fill %d %d %d %d %d %d stone" % [AIR[0] - 10, 224, AIR[2] - 10, AIR[0] + 10, 240, AIR[2] + 10])
	await rest(0.4)
	Net.act("board", [ship.id])
	await rest(0.4)
	ok("nobody else can get into it", not got.has("aboard"))
func pilot(_w: Dictionary) -> void:
	var t := 0
	while ship.crew.is_empty() and t < 30: # Ben gets in
		await fly(0, MEET, 0.5)
		t += 1
	ok("Ben rides along", not ship.crew.is_empty())
func rider(_w: Dictionary) -> void:
	await rest(1.0)
	await go([MEET[0] + 5, MEET[1], MEET[2]])
	for i in 12: # Ann may still be on her way into the game
		if not ship.is_empty(): Net.act("board", [ship.id])
		if await wait(func(): return got.has("aboard"), 1): break
	ok("gets a seat", got.has("aboard") and not got.aboard.pilot)
	ok("the pilot leaves: Ben has the controls in the air", await wait(func(): return got.has("aboard") and got.aboard.pilot and got.aboard.air, 15))
	if fails: return
	print("NOTE flying on")
	joined = 0
	while joined < 2: await fly(0, FAR, 0.3) # Ann comes, goes and comes again
	await fly(0, FAR, 0.6)
func passenger(w: Dictionary) -> void:
	inside(w, "the ship flew on without Ann: back as a passenger", 0, FAR, false)
func taker(w: Dictionary) -> void:
	inside(w, "a passenger comes back to their seat", 0, FAR, false)
	ok("Ben leaves: Ann has the controls", await wait(func(): return got.has("aboard") and got.aboard.pilot and got.aboard.air, 15))
	await fly(-1, luna([-900.0, 7000.0, 50.0]), 5.0)
	print("NOTE stop the server")
	await fly(-1, luna([-900.0, 7000.0, 50.0]), 3.0)
func after(w: Dictionary) -> void:
	inside(w, "a sudden stop of the server: back in space", -1, luna([-900.0, 7000.0, 50.0]), true)
	ok("and same direction after the stop", turned(ship.q))
	await rest(12.0) # Ben starts his game meanwhile, slowly beside other tests
func friend(w: Dictionary) -> void:
	inside(w, "Ben is back beside Ann", -1, luna([-900.0, 7000.0, 50.0]), false)
