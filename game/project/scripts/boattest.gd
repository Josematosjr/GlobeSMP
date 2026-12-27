extends "res://scripts/seattest.gd"
## A boat with two people, run by tools/test_boat.sh: its dock, what is built onto it there and what that costs, driving,
## the harpoon, what lives in the sea, sinking, mending at the dock, and a restart of the server.

const SEA := [239000.5, 97.0, 81192.5]
const STILL := [0.0, 0.0, 0.0, 1.0, 0.5, 0.0, 0.0, 0.0]
var hits: Array = []
var hurts := 0 ## how often this player was hurt themselves
var shark: Array = [] ## where the shark is, from [number, kind, x, y, z, ...]

func _ready() -> void:
	Net.states.connect(func(d: Array) -> void: for a in d[2]: if Data.animals[a[1]].id == "great_shark": shark = a.slice(2, 5))
	super()

func on_msg(k: String, d: Variant) -> void:
	super(k, d)
	if k == "struck": hits.append(d)
	elif k == "hurt": hurts += 1

func drive(at: Array, sec := 0.6) -> void:
	for i in int(sec / 0.05):
		Net.send_state([P.seq, 0, at[0], at[1], at[2], 0.0, 0.0, 4, 0, STILL])
		await rest(0.05)
func out(far: float) -> Array: return [ship.dock[0], ship.dock[1] - BoatShape.DRAFT, ship.dock[2] - far]
func says(t: String) -> bool: return chat.any(func(x): return t in str(x))
func build(what: String) -> void: Net.act("space_yard", ["refit", what, ship.id])
func fit(what: String) -> int: return int(ship.get("fit", {}).get(what, 0))
func board() -> bool:
	got.erase("aboard")
	Net.act("board", [ship.id])
	return await wait(func(): return got.has("aboard"))

# ------------------------------------------------------------------ Ann
func ann(_w: Dictionary) -> void:
	cmd("tutorial skip")
	cmd("gamemode creative")
	await go(SEA)
	cmd("give %s gull 1" % who)
	await hold("gull")
	Net.act("place", [int(SEA[0]), int(SEA[1]), int(SEA[2]) - 2])
	ok("a boat on the water, at a dock of its own", await wait(func(): return not ship.is_empty()) and ship.has("dock") and Refit.docked(ship), str(ship.get("dock")))
	if ship.is_empty(): return
	cmd("gamemode survival")
	await rest(0.3)
	build("harpoon")
	await rest(0.4)
	ok("nothing is built without materials", fit("harpoon") == 0 and says("needs"), str(chat.slice(-1)))
	for q in ["iron_ingot 30", "copper_ingot 12", "stick 4", "oak_planks 16", "red_dye 1"]: cmd("give %s %s" % [who, q])
	await wait(func(): return count("red_dye") == 1)
	var money: int = stats.get("credits", 0)
	build("harpoon")
	ok("a harpoon gun", await wait(func(): return fit("harpoon") == 1), str(ship.get("fit")))
	build("locker")
	ok("lockers, from any planks", await wait(func(): return fit("locker") == 1 and ship.cargo.size() == 27) and count("oak_planks") == 0, str(ship.cargo.size()))
	Net.act("space_yard", ["paint", "cherry", ship.id])
	ok("paint for a dye", await wait(func(): return ship.get("fit", {}).get("paint", "") == "cherry" and count("red_dye") == 0))
	ok("all of that without credits", stats.get("credits", 0) == money and count("iron_ingot") == 16, "%s %d" % [stats.get("credits"), count("iron_ingot")])
	build("guns")
	await rest(0.3)
	ok("no parts of ships", fit("guns") == 0)
	ok("she gets in", await board() and got.aboard.pilot)
	var t := 0
	print("NOTE ready")
	while ship.crew.is_empty() and t < 60: # Ben gets in
		await drive(out(0.0), 0.5)
		t += 1
	ok("Ben sits on the bench", ship.crew.size() == 1 and BoatShape.seat(ship, ship.crew[0]) == 1 and BoatShape.seat(ship, ship.pilot) == 0)
	for i in 30: await drive(out(i * 2.0), 0.1)
	var n := chat.size()
	build("motor")
	await drive(out(60.0), 0.4)
	ok("nothing is built away from the dock", fit("motor") == 0 and "dock" in str(chat.slice(n)), str(chat.slice(n)))
	# ---------------- the harpoon
	cmd("summon great_shark")
	await drive(out(60.0), 0.4)
	var gun := Vector3(ship.dock[0], ship.dock[1] + 0.9, ship.dock[2] - 62.3)
	Net.act("boat_fire", [1, [ship.dock[0], ship.dock[1] + 1.0, ship.dock[2] - 62.0], Vector3(0, 0, 1)])
	await drive(out(60.0), 0.3)
	ok("it can't shoot backwards", hits.is_empty())
	var c := 2
	while hits.is_empty() and c < 60:
		if shark: Net.act("boat_fire", [c, [gun.x, gun.y, gun.z], Vector3(shark[0] - gun.x, shark[1] + 0.6 - gun.y, shark[2] - gun.z).normalized()])
		c += 1
		await drive(out(60.0), 0.3)
	ok("a harpoon hits what is in the water", hits.size() > 0 and hits[0][1] >= 10.0, str(hits.slice(0, 1)))
	cmd("calm")
	# ---------------- the sea
	hurts = 0
	got.erase("space_hull")
	cmd("summon great_shark 2")
	t = 0
	while not got.has("space_hull") and t < 40:
		await drive(out(60.0), 0.5)
		t += 1
	ok("a shark goes for the boat", got.has("space_hull") and got.space_hull[1] < 1.0, str(got.get("space_hull")))
	ok("and not for the people in it", hurts == 0 and stats.hp >= 20.0, "%d %s" % [hurts, stats.get("hp")])
	cmd("summon great_shark 4")
	t = 0
	while not got.has("boat_sunk") and t < 160:
		await drive(out(60.0), 0.5)
		t += 1
	cmd("calm")
	ok("it sinks in the end", got.has("boat_sunk"), "after %d s" % (t / 2))
	await rest(0.5)
	ok("both swim", ship.pilot == 0 and ship.crew.is_empty() and near(P.pos, out(60.0), 6.0), str(P.pos))
	ok("the boat is back at its dock", Refit.docked(ship) and near(ship.pos, out(0.0), 1.0), str(ship.pos))
	var was := float(ship.get("dent", 0.0))
	ok("and badly hurt, with all that was built onto it", was > 0.4 and fit("harpoon") == 1, str(was))
	cmd("gamemode creative")
	await go(SEA)
	ok("it mends there by itself", await wait(func(): return float(ship.get("dent", 0.0)) < was - 0.04, 12.0), str(ship.get("dent")))
	Net.act("pack", [ship.id])
	ok("it packs up", await wait(func(): return got.has("ship_gone") and slot_of("gull") >= 0))
	ship = {}
	await hold("gull")
	Net.act("place", [int(SEA[0]), int(SEA[1]), int(SEA[2]) - 2])
	ok("and comes out as it was", await wait(func(): return ship.has("fit") and fit("harpoon") == 1) and float(ship.get("dent", 0.0)) > 0.3, str([ship.get("fit"), ship.get("dent")]))
	await rest(3.0)

func after(_w: Dictionary) -> void:
	ok("after a restart it lies at its dock", await wait(func(): return ship.has("dock") and Refit.docked(ship)) and fit("harpoon") == 1, str([ship.get("dock"), ship.pos, ship.b, ship.get("fit")]))
	var was := float(ship.get("dent", 0.0))
	ok("and goes on mending", await wait(func(): return float(ship.get("dent", 0.0)) < was, 12.0), str([was, ship.get("dent")]))
	cmd("gamemode creative")
	build("harpoon")
	ok("work goes on too", await wait(func(): return fit("harpoon") == 2))
	Net.act("place", [int(SEA[0]), int(SEA[1]), int(SEA[2]) - 2])
	await rest(0.2)

# ------------------------------------------------------------------ Ben
func ben(_w: Dictionary) -> void:
	cmd("tutorial skip")
	cmd("gamemode creative")
	await go([SEA[0] + 3, SEA[1], SEA[2] - 4])
	cmd("gamemode survival")
	cmd("give Ben iron_ingot 30")
	await rest(0.3)
	build("plates")
	await rest(0.4)
	ok("nobody changes the boat of somebody else", fit("plates") == 0 and says("owner"))
	ok("Ben gets a seat", await board() and not got.aboard.pilot)
	ok("he is in the water when it sinks", await wait(func(): return got.has("boat_sunk"), 130.0) and ship.crew.is_empty())
	ok("unhurt until then", hurts == 0, str(hurts))
