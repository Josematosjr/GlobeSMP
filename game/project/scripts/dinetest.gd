extends "res://scripts/hometest.gd"
## A restaurant and a salon with two players: tools/test_dine.sh. Ann eats, Ben gets up before the food is there. Then both
## go to the barbers next door.

const TOWN := "earth_riviera_town"
var h: Dictionary
var bill := [] ## of the order that runs
var over := [] ## whose orders have ended
var people: Array[AlienRound]

func start_skin() -> PackedByteArray: return SkinArt.paint(Look.of(3)).save_png_to_buffer()
func _news(k: String, d: Variant) -> void:
	super(k, d)
	match k:
		"dine_mine": bill = d
		"dine_done": over.append(d[1])

func ready_(house: String) -> void:
	h = Towns.houses()[house]
	at = Vector3i(int(h.x), 0, int(h.z))
	people = AlienRound.everybody(TOWN)
func who_(id: String) -> AlienRound: return people.filter(func(a): return a.id == id)[0]
func stand_by(id: String, x: float, z: float) -> AlienRound: ## beside somebody of the house
	var a := who_(id)
	a.go(0.0)
	await go(a.pos.x + Towns.of(TOWN).x - h.x + x - 0.5, a.pos.y + 0.05, a.pos.z + Towns.of(TOWN).z - h.z + z - 0.5)
	return a
func seated(n: int) -> bool: return await wait(func(): return sat.size() > n, 4)
func where_() -> Dictionary: return Dine.place(0, sat[-1][1], sat[-1][2], sat[-1][3]) if sat.size() else {}

func one_ann() -> void:
	ready_("earth_table_riviera_town")
	cmd("credits Ann 200")
	await wait(func(): return stats.credits >= 200)
	var w := await stand_by(h.id + "/waiter", 0, 2.5)
	var had: int = stats.credits
	Net.act("dine_order", [0])
	await rest(0.5)
	ok("nothing is served to those who stand", stats.credits == had and bill.is_empty())
	Net.act("dine_in", [w.i + 1])
	await rest(0.4)
	ok("only the waiter has tables", sat.is_empty())
	Net.act("dine_in", [w.i])
	ok("the waiter leads to a table", await seated(0) and where_().get("free", false) and where_().house.id == h.id, str(sat))
	print("SCENE seated")
	Net.act("dine_order", [99])
	Net.act("dine_order", ["x"])
	Net.act("dine_order", [0])
	ok("a dish costs what the menu says", await wait(func(): return bill.size() and stats.credits == had - int(Dine.menu(h.id)[0][2]), 4), "%d" % (had - stats.credits))
	Net.act("dine_order", [1])
	Net.act("dine_bite", [])
	await rest(0.5)
	ok("one order at a time, and nothing to eat before it is there", stats.credits == had - int(Dine.menu(h.id)[0][2]) and got.welcome.id not in over)
	cmd("feed Ann 5")
	var bites := 0
	while got.welcome.id not in over and bites < 40:
		Net.act("dine_bite", [])
		bites += 1
		await rest(1.3)
	ok("the meal is eaten in three goes after the waiter came", bites >= 3 and bites < 40, "%d tries" % bites)
	await rest(4.0)
	# the barber
	ready_("earth_salon_riviera_town")
	had = stats.credits
	var n := sat.size()
	var b := await stand_by(h.id + "/barber", 1.5, 0)
	got.erase("shop")
	Net.act("aliens_trade", [b.i, TOWN])
	ok("a barber puts the player into a chair and starts at once", await seated(n) and Data.base(sat[-1][4]) == "barber_chair" and await wait(func(): return got.has("shop"), 3) and got.shop.id == "barber", str(got.get("shop")))
	var d := Trade.Stand.from(got.shop)
	ok("a barber only does hair", d.only() == "hair" and d.goods().is_empty())
	var now := Wear.STYLES.map(func(k): return Wear.who(start_skin())[k])
	now[0] = 15
	Net.act("trade_serve", ["hair", now])
	ok("the cut is paid from the chair", await wait(func(): return stats.credits == had - Wear.style_price("hair"), 4), "%d" % (had - stats.credits))
	print("SCENE cut")
	await rest(6.0)

func one_ben() -> void:
	ready_("earth_table_riviera_town")
	cmd("credits Ben 200")
	await wait(func(): return stats.credits >= 200)
	await rest(5.0)
	var w := await stand_by(h.id + "/waiter", 0, 2.5)
	Net.act("dine_in", [w.i])
	ok("the next guest gets a table, too", await seated(0) and where_().get("free", false), str(sat))
	var had: int = stats.credits
	Net.act("dine_order", [1])
	ok("Ben orders", await wait(func(): return bill.size() and stats.credits < had, 4))
	over.clear()
	Net.act("home_up", [])
	await go(0, 99.1, 2)
	ok("whoever gets up before it is there gets the money back", await wait(func(): return stats.credits == had and over.has(got.welcome.id), 6), "%d %s" % [had - stats.credits, over])
	# places of those who live there
	var r: Array = h.rounds[0]
	cmd("time %f" % ((r[0] + 40.0) / 50.0))
	await rest(1.0)
	var free := 0
	for q in h.tables[int(r[1])].seats:
		var n := sat.size()
		await go(q[0], q[1] + 0.6, q[2] + 1.2)
		Net.act("home_sit", [int(h.x) + int(q[0]), int(q[1]), int(h.z) + int(q[2])])
		if await wait(func(): return sat.size() > n, 1.2): free += 1
	ok("nobody sits down on a guest", free < h.tables[int(r[1])].seats.size() and chat.any(func(t): return "already sits" in t), "%d free" % free)
	# by hand into a barber's chair
	ready_("earth_salon_riviera_town")
	var b := who_(h.id + "/barber2")
	b.go(0.0)
	var c := Vector3i(floori(b.pos.x + Towns.of(TOWN).x), floori(b.pos.y + 0.1), floori(b.pos.z + Towns.of(TOWN).z))
	for i in [-1, 0, 1]: for j in [-1, 0, 1]: W.ensure((c.x >> 5) + i, (c.z >> 5) + j)
	var chair := Vector3i.ZERO
	for dx in range(-4, 5): for dz in range(-4, 5): if Data.base(maxi(0, W.get_block(c.x + dx, c.y, c.z + dz))) == "barber_chair": chair = c + Vector3i(dx, 0, dz)
	await stand_by(h.id + "/barber2", 0, 1.2)
	var n := sat.size()
	got.erase("shop")
	Net.act("home_sit", [chair.x, chair.y, chair.z])
	ok("sitting down in the chair is enough", await seated(n) and await wait(func(): return got.has("shop"), 3) and got.shop.id == "barber", str(chair))
