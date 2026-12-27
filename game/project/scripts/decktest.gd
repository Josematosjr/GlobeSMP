extends "res://scripts/seattest.gd"
## Two people in the room of a Pelican, run by tools/test_deck.sh: coming in by the door, walking, things on the shelf,
## who may visit, getting up in flight, handing over the controls, leaving the game and coming back in the same place.

const ON := [204045.5, 200.0, 35244.5]
const SOFA := [0.6, 1.34, -0.2]
const GALLEY := [0.0, 1.34, 2.4]
var folk := {} ## peer -> the place in the room others see them at

func _ready() -> void:
	Net.states.connect(func(d: Array) -> void: for e in d[1]: folk[e[0]] = [e[8], e[16] if e.size() > 16 else []])
	super()

func up_there(at: Array, sec := 0.4, b := 0, pos: Array = []) -> void: ## stands or walks in the room, for as long as that
	var p: Array = pos if pos else ship.pos
	var q: Array = ship.q.slice(0, 4) + [0.0, 0.0, 0.0, 0.0]
	for i in int(sec / 0.05):
		Net.send_state([P.seq, b, p[0], p[1], p[2], 0.0, 0.0, 1, 0, q, 0.0, 0, false, 0, at])
		await rest(0.05)
func fly(b: int, at: Array, sec := 0.6) -> void:
	await super(b, at, sec)
	ship.pos = at.duplicate() # others hear of it now and then only
func deck(what: Array) -> void:
	got.erase("aboard")
	Net.act("deck", what)
func shelf() -> Array: return ship.get("room", {}).get("shelf", []).filter(func(q): return q != null)
func seen(at: Array) -> bool: return folk.values().any(func(f): return f[1].size() == 3 and Vector3(f[1][0], f[1][1], f[1][2]).distance_to(Vector3(at[0], at[1], at[2])) < 0.05)
func say(t: String) -> void: print("NOTE " + t)
func beside() -> void: await go([ship.pos[0] + 5, ON[1], ship.pos[2]])

# ------------------------------------------------------------------ Ann
func first(_w: Dictionary) -> void:
	cmd("gamemode creative")
	await go(ON)
	cmd("fill %d %d %d %d %d %d stone" % [ON[0] - 26, ON[1] - 1, ON[2] - 26, ON[0] + 26, ON[1] - 1, ON[2] + 26])
	cmd("give %s ship_pelican 1" % who)
	await hold("ship_pelican")
	Net.act("place", [int(ON[0]) + 2, int(ON[1]), int(ON[2])])
	ok("the ship stands", await wait(func(): return not ship.is_empty()))
	await go([ship.pos[0] + 25, ON[1], ship.pos[2]])
	deck(["in", ship.id])
	await rest(0.4)
	ok("nobody gets in from far away", not got.has("aboard"))
	await beside()
	deck(["in", ship.id])
	ok("in by the door, standing", await wait(func(): return got.has("aboard")) and got.aboard.has("deck") and got.aboard.pilot, str(got.get("aboard")))
	await up_there(SOFA)
	deck(["cloth", "ocean"])
	deck(["cloth", "none such"])
	deck(["light", "dim"])
	ok("cloth and light change", await wait(func(): return ship.get("room", {}).get("cloth") == "ocean" and ship.room.light == "dim"), str(ship.get("room")))
	cmd("give %s torch 1" % who)
	await hold("torch")
	deck(["shelf"])
	await rest(0.3)
	ok("the shelf is out of reach from the sofa's other side", shelf().is_empty() or count("torch") == 0)
	if shelf().is_empty():
		await up_there([-0.8, 1.34, 0.86])
		deck(["shelf"])
	ok("a thing goes onto the shelf", await wait(func(): return shelf().size() == 1) and shelf()[0][0] == "torch", str(shelf()))
	await wait(func(): return count("torch") == 0)
	ok("and is gone from the bag", count("torch") == 0)
	await up_there(GALLEY)
func back(w: Dictionary) -> void:
	inside_room(w, "back in the galley after leaving the game there", GALLEY)
	ok("the room is as it was", ship.room.cloth == "ocean" and shelf().size() == 1, str(ship.get("room")))
	deck(["guests", 0])
	await wait(func(): return ship.room.guests == 0)
	say("shut")
	var t := 0
	while t < 40 and not chat.any(func(x): return "Ben is now" in str(x) or "Ben joined" in str(x)):
		await up_there(GALLEY, 0.5)
		t += 1
	await up_there(GALLEY, 3.0) # Ben tries the shut door meanwhile
	deck(["guests", 2])
	await wait(func(): return ship.room.guests == 2)
	say("open")
	t = 0
	while ship.crew.is_empty() and t < 40: # Ben comes in
		await up_there(GALLEY, 0.5)
		t += 1
	ok("Ben is aboard", not ship.crew.is_empty())
	t = 0
	while not seen(SOFA) and t < 15:
		await up_there(GALLEY, 0.2)
		t += 1
	ok("Ann sees Ben on the sofa", seen(SOFA), str(folk))
	await up_there(GALLEY, 1.5)
	await up_there([0.0, 2.37, -3.6])
	got.erase("deck")
	Net.act("deck", ["helm"])
	ok("she takes the controls", await wait(func(): return got.has("deck") and got.deck.k == "sit"), str(got.get("deck")))
	await fly(0, AIR, 1.5)
	say("in the air")
	await fly(0, AIR, 1.5)
	Net.act("deck", ["up"])
	await up_there(GALLEY, 2.0, 0, AIR)
	await up_there(SOFA, 0.3, 0, AIR)
	got.erase("deck")
	Net.act("deck", ["seat", 3])
	await up_there(SOFA, 0.4, 0, AIR)
	ok("nobody sits on Ben's lap", not got.has("deck") and chat.any(func(x): return "Somebody sits there" in str(x)), str(chat.slice(-1)))
	Net.act("deck", ["seat", 4])
	ok("the seat next to Ben is free", await wait(func(): return got.has("deck") and got.deck.k == "seat" and int(got.deck.n) == 4), str(got.get("deck")))
	await rest(2.0)
	ok("she gets up in flight and stays the pilot", ship.crew.size() == 1 and ship.pilot != 0 and ship.pilot != ship.crew[0], str([ship.pilot, ship.crew]))
func inside_room(w: Dictionary, name_: String, at: Array) -> void:
	var k: Dictionary = w.get("back", {})
	var d: Array = k.get("deck", [])
	ok(name_, d.size() == 3 and Vector3(d[0], d[1], d[2]).distance_to(Vector3(at[0], at[1], at[2])) < 0.1, str(k))
func again(w: Dictionary) -> void:
	ok("Ben flew on: she is back in the same seat, in flight", int(w.get("back", {}).get("seat", -1)) == 4, str(w.get("back")))
	Net.act("deck", ["stand"])
	await rest(0.2)
	ok("as a passenger", not w.back.pilot and w.back.air, str(w.back))
	await up_there([0.0, 2.37, -3.6])
	deck(["helm"])
	ok("the owner takes over from the guest who walks around", await wait(func(): return got.has("aboard")) and got.aboard.pilot, str(got.get("aboard")))
	await fly(0, AIR, 0.5)
	ok("Ben is a passenger again", ship.crew.size() == 1)
	for i in 10: await fly(0, [ship.pos[0], ship.pos[1], ship.pos[2]], 0.1)
	await fly(0, [ON[0] + 2, ON[1], ON[2]], 1.0)
	say("landed")
	await fly(0, [ON[0] + 2, ON[1], ON[2]], 2.5)
	ok("Ben went out by the door", ship.crew.is_empty(), str(ship.crew))
	Net.act("deck", ["up"])
	await up_there([-0.5, 1.34, -1.0])
	got.erase("deck")
	Net.act("deck", ["rest"])
	ok("she rests in the bed", await wait(func(): return got.has("deck") and got.deck.k == "rest"))
	await up_there(SOFA, 6.0) # players are saved every few seconds
	say("stop the server")
	await up_there(SOFA, 3.0)
func after(w: Dictionary) -> void:
	inside_room(w, "a sudden stop of the server: back on the sofa", SOFA)
	ok("the shelf is still full", shelf().size() == 1)
	await up_there([1.3, 1.34, -1.58])
	var n: int = P.seq
	deck(["out", ship.pos[0] + 5.0, ship.pos[1], ship.pos[2]])
	ok("out by the door", await wait(func(): return P.seq != n and ship.pilot == 0))
	Net.act("pack", [ship.id])
	await rest(0.4)
	ok("no packing while things are on the shelf", not got.has("ship_gone") and chat.any(func(t): return "shelf" in str(t)), str(chat.slice(-2)))
	deck(["in", ship.id])
	await wait(func(): return got.has("aboard"))
	await up_there([-0.8, 1.34, 0.86])
	for i in inv.size(): if inv[i] == null and i < 9:
		Net.act("slot", [i])
		break
	await rest(0.2)
	deck(["shelf"])
	ok("the thing comes back into the bag", await wait(func(): return shelf().is_empty() and count("torch") == 1), str(shelf()))
	await up_there([1.3, 1.34, -1.58])
	deck(["out", ship.pos[0] + 5.0, ship.pos[1], ship.pos[2]])
	await wait(func(): return ship.pilot == 0)
	Net.act("pack", [ship.id])
	ok("now it packs up", await wait(func(): return got.has("ship_gone") and slot_of("ship_pelican") >= 0))
	ship = {}
	await hold("ship_pelican")
	Net.act("place", [int(ON[0]) + 2, int(ON[1]), int(ON[2])])
	ok("placed again, with the same cloth", await wait(func(): return not ship.is_empty() and ship.get("room", {}).get("cloth") == "ocean"), str(ship.get("room")))

# ------------------------------------------------------------------ Ben
func guest(_w: Dictionary) -> void:
	cmd("gamemode creative")
	await beside()
	cmd("deop Ben") # admins may fly every ship
	await rest(0.3)
	deck(["in", ship.id])
	await rest(0.6)
	ok("a shut door stays shut", not got.has("aboard") and ship.room.guests == 0, str(chat.slice(-1)))
	await wait(func(): return ship.room.guests == 2, 20)
	got.erase("aboard")
	Net.act("board", [ship.id])
	ok("an open one lets guests in, straight into the first seat", await wait(func(): return got.has("aboard")) and not got.aboard.pilot and int(got.aboard.get("seat", -1)) == 0, str(got.get("aboard")))
	Net.act("deck", ["stand"])
	await up_there(SOFA, 0.6)
	ok("Ben sees Ann in the galley", seen(GALLEY), str(folk))
	deck(["cloth", "forest"])
	Net.act("hold", [ship.id])
	await up_there([0.0, 2.37, -3.6], 0.6)
	deck(["helm"])
	await rest(0.3)
	ok("a guest changes nothing and does not fly", ship.room.cloth == "ocean" and not got.has("aboard"))
	await up_there(SOFA, 0.3)
	while folk.values().any(func(f): return f[1].size() == 3): await up_there(SOFA, 0.1) # she sits at the controls
	while not seen(GALLEY): await up_there(SOFA, 0.1) # and walks again, in the air now
	got.erase("deck")
	Net.act("deck", ["seat", 8])
	await rest(0.3)
	ok("no seat from far away", not got.has("deck"))
	Net.act("deck", ["seat", 3])
	ok("he sits down on the sofa", await wait(func(): return got.has("deck")) and got.deck.k == "seat" and int(got.deck.n) == 3, str(got.get("deck")))
	await rest(3.0) # Ann wants the same seat
	Net.act("deck", ["stand"])
	await up_there([1.3, 1.34, -1.58], 0.3)
	var n: int = P.seq
	deck(["out"])
	await rest(0.4)
	ok("the airlock stays shut in flight", P.seq == n and chat.any(func(x): return "airlock" in str(x)))
	ok("Ann leaves the game: the guest keeps the ship in the air", await wait(func(): return got.has("aboard") and got.aboard.pilot and got.aboard.air, 20), str(got.get("aboard")))
	joined = 0
	while joined < 1: await up_there(SOFA, 0.2, 0, AIR)
	await up_there(SOFA, 0.2, 0, AIR)
	got.erase("aboard")
	var t := 0
	while not got.has("aboard") and t < 60:
		await up_there(SOFA, 0.2, 0, AIR)
		t += 1
	ok("and gives the controls back", got.has("aboard") and not got.aboard.pilot, str(got.get("aboard")))
	t = 0
	while t < 60 and chat.all(func(x): return not "outside" in str(x)): # until it has landed
		n = P.seq
		await up_there([1.3, 1.34, -1.58], 0.3)
		deck(["out", ON[0] + 8.0, ON[1], ON[2]])
		if await wait(func(): return P.seq != n, 0.4): break
		t += 1
	ok("out by the door after landing", P.seq != n)
