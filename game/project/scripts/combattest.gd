extends "res://scripts/crowdtest.gd"
## Fighting between two real players: Ann strikes and shoots, Ben does what Ann writes in the chat after a "!".
## Run by tools/test_combat.sh.

const Y := 150 ## a floor in the sky, so nothing natural is in the way
const Z := 60000
var hits: Array = [] ## what "struck" said
var flown := {} ## shot -> how it ended
var turns := 0
var loads := 0
var shots_ := 0 ## how often this player pulled a trigger
var booms: Array = []
var nations := {}
var turret := {} ## place -> [state, target, health, shots]
var yaw := 0.0
var pitch := 0.0

func on_msg(k: String, d: Variant) -> void:
	super(k, d)
	match k:
		"struck": hits.append(d)
		"nation": if d[1] != null: nations[d[0]] = d[1]
		"turret": if d[2] >= 0: turret[d[1]] = d.slice(2)
		"shot_end": flown[d[0]] = d[2]
		"shot_turn": turns += 1
		"boom": booms.append(d)
		"loading": if d: loads += 1
		"chat": if who == "Ben" and "!" in str(d[1]) and str(d[0]).ends_with("Ann"): obey(str(d[1]).trim_prefix("!").split(" "))

func _process(_dt: float) -> void: # like the game does, so the server knows where they look
	if P.has("pos") and got.has("ready"): Net.send_state([P.seq, P.b, P.pos[0], P.pos[1], P.pos[2], yaw, pitch, 0, 0])

func obey(a: PackedStringArray) -> void:
	match a[0]:
		"guard": Net.act("combat_guard", [a[1] == "1"])
		"dodge": Net.act("combat_dodge")
		"friend": Net.act("friend", [peers.Ann.id, a.size() < 2])
		"strike": Net.act("combat_hit", [2, peers.Ann.peer, yaw, pitch, Arms.ONE])
		"join": Net.act("nation", ["join", a[1]])
		"leave": Net.act("nation", ["leave"])
		"back": cmd("tp 0.5 %d %f" % [Y + 1, Z + 0.5 - float(a[1])])
		"turn": yaw = float(a[1])
		"hold": hold(a[1])
		"wear": wear(a[1])
		"quit": got.quit = a.size() < 2

func say(t: String) -> void:
	Net.act("chat", ["!" + t])
	await rest(0.25)
func heal() -> void:
	cmd("heal Ben")
	await rest(0.15)
## One blow at Ben. Returns what the server said about it, or [].
func strike(gap := 1.0, aimed := true) -> Array:
	await rest(gap)
	hits.clear()
	Net.act("combat_hit", [2 if aimed else 0, peers.Ben.peer if aimed else 0, yaw, pitch, Arms.ONE])
	await wait(func(): return hits.size() > 0, 0.7)
	return hits[0] if hits else []
func shoot(kind: String, sec := 1.5) -> Array: # what it did to Ben, and how it ended
	hits.clear()
	flown.clear()
	booms.clear()
	cmd("shoot " + kind)
	await wait(func(): return flown.size() > 0, sec)
	await rest(0.1)
	return [hits[0] if hits else [], flown.values()[0] if flown else -1]

func _place(learned := true) -> void: # Ann makes a floor and takes Ben there
	cmd("gamemode creative")
	await go(0.5, Y + 1, Z + 0.5)
	await rest(0.8)
	cmd("fill -8 %d %d 8 %d %d stone" % [Y, Z - 14, Y, Z + 8])
	cmd("fill -8 %d %d 8 %d %d air" % [Y + 1, Z - 14, Y + 8, Z + 8])
	got.ready = true
	ok("Ben is there", await wait(func(): return peers.has("Ben"), 20))
	var since := Time.get_ticks_msec()
	if learned: for q in ["Ann", "Ben"]: cmd("tutorial skip " + q)
	cmd("tp Ben Ann")
	await rest(0.3)
	cmd("bring Ben")
	await say("place")
	await rest(0.6)
	cmd("gamemode survival")
	cmd("give Ann iron_sword")
	cmd("give Ben iron_sword")
	await hold("iron_sword")
	await heal()
	if learned: await wait(func(): return Time.get_ticks_msec() - since > 10500, 11) # nobody may touch those who have just joined

## Asks why Ben can't be hurt.
func why() -> String:
	got.erase("tip")
	Net.act("combat_why", [peers.Ben.peer])
	await wait(func(): return got.has("tip"), 0.6)
	return str(got.get("tip", ""))

func build() -> void: # Ann, first part: the rules
	await _place(false)
	var t := await why()
	ok("nobody fights during the tutorial", await strike() == [] and "tutorial" in t, t)
	cmd("tutorial skip Ann")
	await rest(0.3)
	t = await why()
	ok("nor against somebody who still learns", await strike() == [] and "Ben is still learning" in t, t)
	cmd("tutorial skip Ben")
	await rest(0.3)
	t = await why()
	ok("nor against somebody who has just joined", t == "" or "just arrived" in t, t)
	for i in 12: if await why() != "": await rest(0.6)
	ok("the game hears whom it may fight", await wait(func(): return got.get("foes", []) == [peers.Ben.peer], 3), str(got.get("foes")))
	Net.act("friend", [peers.Ben.id, true])
	await say("friend")
	await wait(func(): return friends.size() == 1 and friends[0][2] == "friend", 2)
	ok("a friend is spared by a blow that was not meant for them", await strike(1.0, false) == [])
	Net.act("nation", ["plot"])
	await rest(0.4)
	t = await why()
	ok("nobody fights on somebody's own plot", await strike() == [] and "own plot" in t, t)
	Net.act("nation", ["unplot"])
	await rest(0.4)
	await nation()
	var a := await strike()
	ok("a sword hurts, nothing had to be switched on", a.size() > 4 and a[4] and is_equal_approx(a[1], 4.2) and a[2] > 15.0, str(a))
	await say("back 3.1")
	ok("a sword reaches somebody three steps away", (await strike()).size() > 0)
	await say("back 4.3")
	ok("and nobody further off", await strike() == [])
	await say("back 2.5")
	await heal()
	await strike()
	var b := await strike(0.68)
	var d := await strike(0.68)
	ok("the third blow in a row is the strongest", b and d and d[1] > b[1] * 1.3, "%s %s" % [b, d])
	await heal()
	await strike()
	a = await strike(0.05)
	ok("hitting too early is weak", a and not a[4] and a[1] < 3.0, str(a))
	await heal()
	await strike(2.0)
	await rest(0.7)
	hits.clear()
	Net.act("combat_draw", [true])
	await rest(0.5)
	Net.act("combat_hit", [2, peers.Ben.peer, yaw, pitch, Arms.HEAVY])
	await wait(func(): return hits.size() > 0, 0.7)
	ok("a heavy blow, drawn back first", hits and is_equal_approx(hits[0][1], 6.0 * 1.6 * 0.7), str(hits))
	await rest(1.0)
	hits.clear()
	Net.act("combat_hit", [2, peers.Ben.peer, yaw, pitch, Arms.HEAVY])
	await wait(func(): return hits.size() > 0, 0.7)
	ok("not drawn back it is a light one", hits and is_equal_approx(hits[0][1], 4.2), str(hits))
	yaw = PI
	ok("nobody is hit behind the back", await strike() == [])
	yaw = 0.0
	await say("hold iron_sword")
	await say("guard 1")
	await heal()
	a = await strike()
	ok("a raised sword takes part of a blow", a and a[5] == "blocked" and a[2] > 16.0, str(a))
	await say("turn 0")
	a = await strike()
	ok("but not from behind", a and a[5] == "hit", str(a))
	await say("turn %f" % PI)
	await say("guard 0")
	await heal()
	var dodged := false
	for i in 4:
		await rest(0.9)
		hits.clear()
		Net.act("chat", ["!dodge"])
		await rest(0.05)
		Net.act("combat_hit", [2, peers.Ben.peer, yaw, pitch, Arms.ONE])
		await rest(0.4)
		if hits and hits[0][5] == "dodged": dodged = true
	ok("a dodge at the right moment", dodged, str(hits))
	await heal()
	# --- things that fly
	a = await shoot("arrow")
	ok("an arrow hits", a[0] and a[0][5] == "hit" and a[1] == 2, str(a))
	a = await shoot("bolt")
	ok("a bolt hits", a[0] and a[1] == 2, str(a))
	cmd("setblock 0 %d %d stone" % [Y + 2, Z - 1])
	await rest(0.3)
	a = await shoot("bolt")
	ok("a wall stops it", a[0] == [] and a[1] == 1, str(a))
	ok("and a sword", await strike() == [])
	cmd("setblock 0 %d %d air" % [Y + 2, Z - 1])
	await heal()
	a = await shoot("fire_arrow")
	ok("fire burns on", await wait(func(): return hits.size() >= 4, 4), str(hits.size()))
	await heal()
	await shoot("fire_arrow")
	var n := hits.size()
	cmd("setblock 0 %d %d water" % [Y + 1, Z - 3])
	await rest(0.6)
	n = hits.size()
	await rest(1.3)
	ok("water puts it out", hits.size() == n, "%d %d" % [n, hits.size()])
	cmd("fill -8 %d %d 8 %d %d air" % [Y + 1, Z - 14, Y + 3, Z + 8])
	await rest(0.8)
	await heal()
	pitch = -0.3
	turns = 0
	await shoot("grenade", 4.0)
	ok("a grenade jumps and bursts", turns > 0 and booms.size() == 1 and booms[0][3] == "fire", "%d turns, %s" % [turns, booms])
	pitch = 0.0
	booms.clear()
	cmd("shoot smoke_bomb")
	ok("smoke spreads", await wait(func(): return booms.size() == 1 and booms[0][4] > 5, 4))
	# --- losing
	chat.clear()
	for i in 14:
		await strike(0.7)
		if hits and hits[0][2] <= 0: break
	ok("everybody hears who won", await wait(func(): return chat.any(func(t): return "Ben was beaten by Ann" in t), 2), str(chat))
	await say("quit")

## Puts on what has a place of its own on the body.
func wear(id: String) -> void:
	for i in 36: if got.inv[i] and got.inv[i][0] == id: return Net.act("quick", [i])

## Pulls the trigger, or draws the bow for so long first.
func trigger(draw := 0.0) -> Array:
	hits.clear()
	flown.clear()
	if draw > 0:
		Net.act("combat_draw", [true])
		await rest(draw)
	shots_ += 1
	Net.act("combat_shoot", [yaw, pitch, shots_])
	await wait(func(): return flown.size() > 0, 0.8)
	await rest(0.1)
	return hits[0] if hits else []
func bag(id: String) -> int: return Game.count_of(got.inv, id)

## The land of a nation is no shelter, not for strangers and not for its own people. Its turrets answer whoever starts.
func nation() -> void:
	cmd("credits Ann 1000")
	Net.act("nation", ["create", "Auria", "AUR", "Republic", 2, 10, 0])
	await wait(func(): return nations.size() > 0, 3)
	Net.act("nation", ["claim"])
	ok("Auria holds the land", nations.size() == 1 and await wait(func(): return str(got.get("land")).contains("n:" + str(nations.keys()[0])), 3), str(got.get("land")))
	for g in ["auto_turret 1", "fuel_cell 2"]: cmd("give Ann " + g)
	await hold("auto_turret")
	Net.act("home_place", [4, Y + 1, Z + 1, 0, 0])
	await wait(func(): return turret.size() > 0, 3)
	await hold("fuel_cell")
	Net.act("use", [4, Y + 1, Z + 1])
	await rest(0.4)
	await hold("iron_sword")
	Net.act("friend", [peers.Ben.id, false])
	await say("friend 0")
	await rest(0.3)
	var t := await why()
	ok("players fight on the land of a nation", (await strike()).size() > 0 and t == "", t)
	await heal()
	await rest(10.2) # so Ben is the one who starts
	ok("the turret leaves a guest alone who does nothing", turret.size() == 1 and turret.values()[0][3] > 0 and turret.values()[0][1] == 0, str(turret))
	Net.act("nation", ["envoy", peers.Ben.id]) # neither a diplomat nor a friend may start a fight here
	Net.act("friend", [peers.Ben.id, true])
	await say("friend")
	await rest(0.4)
	await say("strike")
	ok("and turns on an outsider who strikes first, diplomat and friend or not", await wait(func(): return turret.values()[0][1] == peers.Ben.peer, 5), str(turret))
	Net.act("nation", ["set", "join", "open"])
	await rest(0.3)
	await say("join " + str(nations.keys()[0]))
	ok("Ben joins", await wait(func(): return nations.values()[0].members.size() == 2, 3), str(nations.values()[0].members))
	ok("which ends it", await wait(func(): return turret.values()[0][1] == 0, 5), str(turret))
	Net.act("friend", [peers.Ben.id, false])
	await say("friend 0")
	cmd("heal Ben")
	await rest(10.2) # until the last fight is forgotten
	got.erase("hurt")
	await say("strike")
	var struck := await wait(func(): return got.has("hurt"), 1.0)
	await rest(2.0)
	ok("people of one nation strike each other and no turret minds", struck and turret.values()[0][1] == 0, "%s %s" % [got.get("hurt"), turret])
	await rest(8.4)
	ok("people of one nation are spared by a blow that was not meant for them", await strike(1.0, false) == [])
	t = await why()
	ok("but can fight each other on their land", (await strike()).size() > 0 and t == "", t)
	await say("leave")
	Net.act("nation", ["unclaim"])
	await rest(0.4)
	cmd("heal Ann")
	await heal()

func arms() -> void: # Ann, second part: weapons from the bag, and a shield
	await _place()
	for g in ["bow", "arrow 9", "fire_arrow 5", "blaster", "energy_cell 2", "pulse_cell 1", "throwing_axe 4", "grenade 2"]: cmd("give Ann " + g)
	cmd("give Ben iron_shield")
	await hold("bow")
	await heal()
	var a := await trigger(1.0)
	ok("a drawn bow hits hard", a and a[1] > 4.5 and bag("arrow") == 8, "%s %d" % [a, bag("arrow")])
	await rest(0.2)
	a = await trigger(0.3)
	ok("half drawn is weak", a == [] or a[1] < 3.0, str(a))
	Net.act("combat_reload", [""])
	await wait(func(): return got.combat.arrow == "fire_arrow", 1)
	await trigger(1.0)
	ok("another arrow is chosen", got.combat.arrow == "fire_arrow" and bag("fire_arrow") == 4 and bag("arrow") == 7, "%s" % got.combat.arrow)
	await hold("blaster")
	await rest(2.2)
	await heal()
	loads = 0
	a = await trigger()
	ok("an empty blaster is filled first", loads == 1 and await wait(func(): return got.combat.mag.get("blaster", {}).get("n", 0) == 12, 3), str(got.combat.mag))
	a = await trigger()
	await rest(0.1)
	ok("then it shoots", a and a[5] == "hit" and bag("energy_cell") == 1, str(a))
	Net.act("combat_aim", [true])
	await rest(0.3)
	var n := 0
	for i in 4:
		await rest(0.2)
		a = await trigger()
		if a: n += 1
	ok("aimed shots all hit", n == 4, str(n))
	Net.act("combat_reload", ["pulse_cell"])
	ok("other ammunition", await wait(func(): return got.combat.mag.blaster.ammo == "pulse_cell", 3) and int(got.combat.over.get("energy_cell", 0)) >= 6, str(got.combat))
	a = await trigger()
	Net.act("combat_aim", [false])
	await heal()
	await hold("throwing_axe")
	await rest(1.0)
	hits.clear()
	shots_ += 1
	Net.act("combat_throw", [yaw, pitch, shots_, 1.0])
	await wait(func(): return hits.size() > 0, 1.5)
	ok("a thrown axe hits and leaves the hand", hits and bag("throwing_axe") == 3, str(hits))
	await hold("grenade")
	await rest(1.0)
	booms.clear()
	shots_ += 1
	Net.act("combat_throw", [yaw, 0.2, shots_, 0.6])
	ok("a grenade from the hand", await wait(func(): return booms.size() == 1, 4) and bag("grenade") == 1)
	# a shield
	await say("wear iron_shield")
	await rest(0.4)
	ok("everybody sees the shield", peers.Ben.get("off", "") == "iron_shield", str(peers.Ben.get("off")))
	await hold("iron_sword")
	await heal()
	await say("guard 1")
	await rest(0.6)
	a = await strike()
	ok("a shield stops nearly all", a and a[5] == "blocked" and a[2] > 19.5, str(a))
	for i in 9:
		a = await strike(0.68)
		if a and a[5] == "broken": break
	ok("but it gives way in the end", a and a[5] == "broken", str(a))
	await say("guard 0")
	await rest(3.0)
	await heal()
	var parried := false
	for i in 5:
		await rest(1.6)
		hits.clear()
		Net.act("combat_hit", [2, peers.Ben.peer, yaw, pitch, Arms.ONE])
		Net.act("chat", ["!guard 1"])
		await rest(0.4)
		if hits and hits[0][5] == "parried": parried = true
		await say("guard 0")
	ok("raised at the right moment it throws the blow back", parried, str(hits))
	await say("quit alive")

func late() -> void: # Ben
	got.ready = true
	yaw = PI
	await wait(func(): return got.has("quit"), 120)
	ok("Ben came along", got.has("quit") and got.has("died") == got.quit)

func _news(k: String, d: Variant) -> void:
	super(k, d)
	if k == "tp" and who == "Ben" and not got.has("moved") and absf(d.pos[0] - 0.5) < 0.1:
		got.moved = true
		cmd("tp 0.5 %d %f" % [Y + 1, Z - 2.0])
