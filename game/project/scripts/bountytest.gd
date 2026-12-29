extends "res://scripts/combattest.gd"
## A whole bounty with three real players, run by tools/test_bounty.sh: Cat pays at the black market, Ann hunts, Ben is
## the target. None of them has switched fighting on. First they only join, so that the script can make them old hands.

var cards: Array = [] ## what "alert" said
var line := {} ## the hunt in the list on the screen
var ends: Array = []

func _news(k: String, d: Variant) -> void:
	super(k, d)
	match k:
		"alert": cards.append(d)
		"chat": if str(d[1]) == "go": got.go = true
		"track": if d[0] == "bounty": line = d[1]
		"bounty_end": ends.append(d)
func card(title: String) -> bool: return await wait(func(): return cards.any(func(d): return d.title == title), 40)

func late() -> void:
	cmd("tutorial skip")
	cmd("gamemode survival")
	if who == "Cat": # a friend of Ben
		await wait(func(): return peers.has("Ben"), 20)
		Net.act("friend", ["local_ben", true])
	if who == "Ben" and await wait(func(): return friends.size() == 1, 25): Net.act("friend", ["local_cat", true])
	if who != "Ann": ok("Ben and Cat are friends", await wait(func(): return friends.size() == 1 and friends[0][2] == "friend", 25), str(friends))
	await rest(1.0)

func after() -> void:
	cmd("gamemode survival")
	await call("part_" + who.to_lower())

func board() -> Dictionary:
	got.erase("bounty_board")
	Net.act("bounty_board")
	await wait(func(): return got.has("bounty_board"), 1.5)
	return got.get("bounty_board", {})

func part_cat() -> void:
	ok("the board does not answer from elsewhere", (await board()).is_empty())
	cmd("tp meridian")
	await rest(0.4)
	var b: Array = Station.data().black.boards[0]
	cmd("tp %f %f %f" % [b[0], b[1], b[2]])
	await rest(0.4)
	var d := {}
	for i in 30: # until Ann has built the place
		d = await board()
		if peers.has("Ben") and got.has("go"): break
		await rest(1.0)
	ok("the board lists who is here", d.get("who", []).size() == 2 and d.who.all(func(q): return q[2] == ""), str(d))
	ok("Cat knows where Ben is", mates.size() == 1 and mates[0].size() == 5, str(mates))
	var had: int = stats.credits
	Net.act("bounty_place", ["local_ben", 77, 10])
	Net.act("bounty_place", [3, "x", []])
	Net.act("bounty_place", ["local_ben", 1000, 15])
	ok("the bounty is placed and paid", await wait(func(): return stats.credits == had - 1150, 4), "%d %d" % [had, stats.credits])
	d = await board()
	ok("and open", d.open.size() == 1 and d.open[0].name == "Ben" and not str(d).contains("local_cat"), str(d))
	ok("but not while there is a bounty on them", await wait(func(): return mates.size() == 1 and mates[0].size() == 6, 3), str(mates))
	ok("everybody hears how it ended", await wait(func(): return chat.any(func(t): return "Ann collected the bounty on Ben" in t), 95), str(chat))
	ok("then Cat knows it again", await wait(func(): return mates.size() == 1 and mates[0].size() == 5, 3), str(mates))
	d = await board()
	ok("Ben has an hour of peace", d.open.is_empty() and d.who.any(func(q): return q[1] == "Ben" and "free again" in q[2]), str(d))

func part_ben() -> void:
	got.ready = true
	yaw = PI
	ok("Ben is told", await card("There is a bounty on you"), str(cards))
	ok("and sees the clock", await wait(func(): return line.get("title", "") == "You are hunted" and line.seconds > 0, 3), str(line))
	ok("Ben hears of the hunter", await wait(func(): return chat.any(func(t): return "Ann is hunting you" in t), 10))
	var had := count("iron_sword")
	ok("Ben goes down", await wait(func(): return ends.size() > 0, 90) and ends[0].how == "caught" and ends[0].won == 0, str(ends))
	await rest(0.5)
	ok("and keeps what they carry", had == 1 and count("iron_sword") == 1 and line.is_empty(), "%d %s" % [count("iron_sword"), line])
	await wait(func(): return got.has("quit"), 20)

func part_ann() -> void:
	cmd("gamemode creative")
	await go(0.5, Y + 1, Z + 0.5)
	await rest(0.8)
	cmd("fill -8 %d %d 8 %d %d stone" % [Y, Z - 14, Y, Z + 8])
	cmd("fill -8 %d %d 8 %d %d air" % [Y + 1, Z - 14, Y + 8, Z + 8])
	got.ready = true
	ok("the others are there", await wait(func(): return peers.has("Ben") and peers.has("Cat"), 20))
	cmd("bring Ben")
	cmd("gamemode survival")
	for n in ["Ann", "Ben"]: if n != "Ann" or count("iron_sword") == 0: cmd("give %s iron_sword" % n)
	await hold("iron_sword")
	ok("a stranger is not told where anybody is", mates.is_empty(), str(mates))
	Net.act("chat", ["go"])
	ok("Ann is asked", await card("Bounty on Ben") and cards[-1].answers == ["Hunt", "Guard", "Ignore"], str(cards))
	Net.act("news_answer", ["bounty:local_ben", 0])
	ok("and hunts", await wait(func(): return line.get("title", "") == "Hunt Ben", 3), str(line))
	ok("not before the head start is over", got.bounty_me.grace > 40 and await strike() == [], str(got.bounty_me))
	ok("then the game hears whom it may fight", await wait(func(): return got.bounty_me.grace <= 0 and got.get("foes", []) == [peers.Ben.peer], 70), str([got.bounty_me, got.get("foes")]))
	ok("Ann is shown where Ben is", await wait(func(): return line.has("at"), 5), str(line))
	ok("so is everybody, by the message about friends", mates.size() == 1 and mates[0].size() == 6 and mates[0].slice(1, 5) == line.at, str([mates, line]))
	cmd("heal Ben")
	var had: int = stats.credits
	var first := await strike()
	ok("a blow lands", first.size() > 0 and first[5] == "hit", str(first))
	for i in 14:
		if ends: break
		await strike(0.7)
	ok("Ann gets four fifths of it", await wait(func(): return stats.credits == had + 800, 3) and ends and ends[0].won == 800, "%d %d %s" % [had, stats.credits, ends])
	cmd("bring Ben")
	await rest(5.5)
	ok("then Ann is told nothing more", mates.is_empty(), str(mates))
	ok("then it is over, and they fight like everybody", line.is_empty() and (await strike()).size() > 0, str(line))
	await say("quit")
