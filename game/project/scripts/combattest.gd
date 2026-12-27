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
var yaw := 0.0
var pitch := 0.0

func on_msg(k: String, d: Variant) -> void:
	super(k, d)
	match k:
		"struck": hits.append(d)
		"shot_end": flown[d[0]] = d[2]
		"shot_turn": turns += 1
		"boom": booms.append(d)
		"loading": if d: loads += 1
		"chat": if who == "Ben" and "!" in str(d[1]) and d[0] == "Ann": obey(str(d[1]).trim_prefix("!").split(" "))

func _process(_dt: float) -> void: # like the game does, so the server knows where they look
	if P.has("pos") and got.has("ready"): Net.send_state([P.seq, P.b, P.pos[0], P.pos[1], P.pos[2], yaw, pitch, 0, 0])

func obey(a: PackedStringArray) -> void:
	match a[0]:
		"guard": Net.act("combat_guard", [a[1] == "1"])
		"dodge": Net.act("combat_dodge")
		"pvp": Net.act("combat_pvp", [a[1] == "1"])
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
func strike(gap := 1.0) -> Array:
	await rest(gap)
	hits.clear()
	Net.act("combat_hit", [2, peers.Ben.peer, yaw, pitch, Arms.ONE])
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

func _place() -> void: # Ann makes a floor and takes Ben there
	cmd("gamemode creative")
	await go(0.5, Y + 1, Z + 0.5)
	await rest(0.8)
	cmd("fill -8 %d %d 8 %d %d stone" % [Y, Z - 14, Y, Z + 8])
	cmd("fill -8 %d %d 8 %d %d air" % [Y + 1, Z - 14, Y + 8, Z + 8])
	got.ready = true
	ok("Ben is there", await wait(func(): return peers.has("Ben"), 20))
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

func build() -> void: # Ann, first part: the rules
	await _place()
	ok("nobody is hurt who didn't agree to it", await strike() == [])
	await say("pvp 1")
	ok("one alone is not enough", await strike() == [])
	Net.act("combat_pvp", [true])
	ok("the game hears whom it may fight", await wait(func(): return got.get("foes", []) == [peers.Ben.peer], 3), str(got.get("foes")))
	var a := await strike()
	ok("a sword hurts", a.size() > 4 and a[4] and is_equal_approx(a[1], 4.2) and a[2] > 15.0, str(a))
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
	Net.act("combat_pvp", [false])
	await rest(0.3)
	ok("nobody leaves in the middle of a fight", got.combat.pvp)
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

func arms() -> void: # Ann, second part: weapons from the bag, and a shield
	await _place()
	await say("pvp 1")
	Net.act("combat_pvp", [true])
	await rest(0.5)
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
	await wait(func(): return got.has("quit"), 90)
	ok("Ben came along", got.has("quit") and got.has("died") == got.quit)

func _news(k: String, d: Variant) -> void:
	super(k, d)
	if k == "tp" and who == "Ben" and not got.has("moved") and absf(d.pos[0] - 0.5) < 0.1:
		got.moved = true
		cmd("tp 0.5 %d %f" % [Y + 1, Z - 2.0])
