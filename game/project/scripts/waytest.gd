extends "res://scripts/combattest.gd"
## The six fighting styles in real fights, run by tools/test_ways.sh: Ann has the styles, Ben is the opponent and does what
## she writes after "!", Cleo stands between them as a Vanguard and does what she writes after "@".

func on_msg(k: String, d: Variant) -> void:
	super(k, d)
	if k == "chat" and who == "Cleo" and str(d[1]).contains("@") and d[0] == "Ann": obey(str(d[1]).get_slice("@", 1).split(" "))
func obey(a: PackedStringArray) -> void:
	if a[0] == "hit": Net.act("combat_hit", [2, peers.Ann.peer, yaw, pitch, Arms.ONE])
	elif a[0] == "way": Net.act("way", [a[1]])
	else: super(a)
func also(t: String) -> void:
	Net.act("chat", ["@" + t])
	await rest(0.25)

func pts(id: String) -> int: return int(got.get("way", {}).get("f", {}).get("pts", {}).get(id, 0))
func choose(id: String) -> void:
	Net.act("way", [id])
	ok("%s can be chosen" % Ways.of(id).name, await wait(func(): return got.get("way", {}).get("way", "") == id, 2))
func calm() -> void: # nobody changes their style in a fight
	await rest(10.3)
	await heal()
	cmd("heal Ann")
func heavy() -> Array:
	hits.clear()
	Net.act("combat_hit", [2, peers.Ben.peer, yaw, pitch, Arms.HEAVY])
	await wait(func(): return hits.size() > 0, 0.7)
	return hits[0] if hits else []

func one() -> void: # Blademaster, Marksman, Infiltrator
	await _place()
	await choose("blade")
	cmd("give Ann iron_shield")
	for g in ["bow", "arrow 9"]: cmd("give Ann " + g)
	await wait(func(): return bag("iron_shield") == 1)
	await wear("iron_shield")
	await wait(func(): return got.get("foes", []).size() == 1, 3)
	await rest(0.4)
	var a := []
	for i in 6: # the moment is short, and the way through two programs is not always the same
		await rest(1.2)
		got.erase("clash")
		Net.act("chat", ["!hit"])
		await rest(0.05)
		Net.act("combat_guard", [true])
		await wait(func(): return got.has("clash"), 0.7)
		if got.get("clash", ["", ""])[1] == "parried":
			a = await heavy()
			Net.act("combat_guard", [false])
			break
		Net.act("combat_guard", [false])
	ok("right after a parry a heavy blow needs no drawing", a and is_equal_approx(a[1], 6.0 * 1.6 * 0.7 * (1.2 if a[1] > 7.0 else 1.0)), str(a))
	ok("and that is practice", pts("blade") == 1, str(got.way))
	await rest(2.0)
	a = await heavy()
	ok("later it is a light one again", a and a[1] < 5.1, str(a))
	Net.act("way", ["mark"])
	await rest(0.4)
	ok("nobody changes their style in the middle of a fight", got.way.way == "blade")
	await calm()
	await choose("mark")
	await hold("bow")
	a = await trigger(1.1)
	ok("a quick arrow is like every other", a and pts("mark") == 0, str(a))
	await rest(0.4)
	a = await trigger(2.0)
	ok("a calm one slows", a and pts("mark") == 1, str(a))
	await calm()
	await choose("shade")
	await hold("iron_sword")
	await rest(1.0)
	await strike()
	ok("a blow is only a blow", pts("shade") == 0)
	Net.act("combat_dodge")
	await rest(0.4)
	await strike(0.6)
	ok("but not after a dodge", pts("shade") == 1, str(got.way))
	await say("quit alive")

func two() -> void: # Gunslinger, Brawler, and the Vanguard next to them
	await _place()
	await choose("gun")
	for g in ["blaster", "energy_cell 3"]: cmd("give Ann " + g)
	await wait(func(): return got.get("foes", []).size() == 1, 3)
	await hold("blaster")
	await rest(0.5)
	Net.act("combat_dodge")
	ok("a dodge fills a blaster", await wait(func(): return int(got.combat.mag.get("blaster", {}).get("n", 0)) == 12, 0.9), str(got.combat))
	await rest(0.3)
	Net.act("combat_aim", [true])
	await rest(0.3)
	var a := await trigger()
	ok("and a hit right after it is practice", a and pts("gun") == 1, "%s %s" % [a, got.way])
	Net.act("combat_aim", [false])
	await calm()
	await choose("brawl")
	await hold("iron_sword")
	await rest(1.0)
	for i in 3: a = await strike(0.68)
	ok("the third blow is practice", a and pts("brawl") == 1, "%s %s" % [a, got.way])
	await rest(0.5)
	Net.act("combat_dodge")
	await rest(0.5)
	var had := float(got.get("wind", 100.0))
	await say("hit")
	ok("a blow taken gives strength back", await wait(func(): return float(got.wind) > had + 5.0, 1.0), "%s %s" % [had, got.wind])
	# Cleo comes between them
	ok("others know her style", peers.Cleo.get("way", "") == "guard")
	await heal()
	await rest(2.0)
	a = await strike()
	ok("nobody protects Ben yet", a and a[5] == "hit", str(a))
	await also("guard 1")
	await rest(0.4)
	a = await strike()
	ok("a Vanguard's shield covers the friend behind it", a and a[5] == "blocked" and a[2] > 15.0, str(a))
	await also("turn 0")
	a = await strike()
	ok("but only on the side it is held up", a and a[5] == "hit", str(a))
	await also("quit alive")
	await say("quit alive")

func late() -> void:
	if who == "Ben":
		await super()
		return
	got.ready = true
	yaw = PI
	cmd("gamemode survival")
	await wait(func(): return peers.has("Ann") and peers.has("Ben"), 20)
	Net.act("way", ["guard"])
	cmd("give Cleo iron_shield")
	await rest(3.0)
	await go(0.5, Y + 1, Z - 1.0)
	await wear("iron_shield")
	await wait(func(): return got.has("quit"), 90)
	ok("covering somebody is worth three", pts("guard") == 3, str(got.way))
