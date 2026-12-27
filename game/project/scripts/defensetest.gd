extends "res://scripts/landtest.gd"
## Territorial defense with real players, run by tools/test_defense.sh: Ann holds land and builds turrets, barriers and
## a sensor, Ben walks in without leave and does what Ann writes in the chat after a "!".
## Part "after" comes when the server died without warning.

var yaw := 0.0
var pitch := 0.0
var hurts := 0
var cards := {} ## id of an alert -> its text
var turret := {} ## place -> [state, target, health, shots]

func _process(_dt: float) -> void: # like the game does, so the server knows where they look
	if P.has("pos") and got.has("looks"): Net.send_state([P.seq, P.b, P.pos[0], P.pos[1], P.pos[2], yaw, pitch, 0, 0])

func _news(k: String, d: Variant) -> void:
	super(k, d)
	match k:
		"hurt": if d == "shot": hurts += 1
		"alert": cards[d.id] = d.text
		"turret":
			if d[2] < 0: turret.erase(d[1])
			else: turret[d[1]] = d.slice(2)
		"chat": if who == "Ben" and str(d[0]).ends_with("Ann") and str(d[1]).begins_with("!"): _obey(str(d[1]).substr(1).split(" "))

func _obey(a: PackedStringArray) -> void:
	match a[0]:
		"go": await go(C.x + float(a[1]), 200.0, C.z + float(a[2]))
		"look":
			yaw = float(a[1])
			pitch = float(a[2])
		"shoot": cmd("shoot " + a[1])
		"use":
			got.erase("defense")
			Net.act("use", [C.x + int(a[1]), 200 + int(a[2]), C.z + int(a[3])])
		"quit": got.quit = true
	if a[0] != "shoot": say("ok " + " ".join(a))

func ben(t: String) -> void:
	chat.erase("ok " + t)
	say("!" + t)
	ok("Ben: " + t, await wait(func(): return chat.has("ok " + t), 8))
func piece(item: String, p: Vector3i) -> void:
	await hold(item)
	Net.act("home_place", [p.x, p.y, p.z, 0, 0])
	await rest(0.15)
func lit(p: Vector3i) -> bool: return Data.blocks[maxi(0, W.get_block(p.x, p.y, p.z))].get("lit", 0) == 1
func lights(p: Vector3i, on: bool, sec := 3.0) -> bool: return await wait(func(): return lit(p) == on, sec)
func page() -> Dictionary:
	got.erase("defense")
	Net.act("defense", ["n"])
	await wait(func(): return got.has("defense"), 3)
	return got.get("defense", {})
func book(t: String) -> bool: return (await page()).get("book", []).any(func(e): return str(e[2]).contains(t))

const T := Vector3i(10, 0, 10) ## the turret
const S := Vector3i(20, 0, 10) ## the sensor
const B := Vector3i(30, 0, 30) ## the first barrier, more follow to the east

func one_ann() -> void:
	W.ensure((C.x >> 5) + 1, C.z >> 5)
	cmd("credits Ann 5000")
	cmd("enemies off")
	await here()
	cmd("fill %d 199 %d %d 199 %d stone" % [C.x - 12, C.z - 12, C.x + 45, C.z + 45])
	cmd("fill %d 200 %d %d 206 %d air" % [C.x - 12, C.z - 12, C.x + 45, C.z + 45])
	ok("the floor is there", await becomes(C + Vector3i(0, -1, 0), "stone", 5))
	for q in ["auto_turret 6", "sensor_beacon 2", "energy_barrier 16", "fuel_cell 6"]: cmd("give Ann " + q)
	got.looks = true
	await rest(0.5)
	await piece("auto_turret", C + Vector3i(2, 0, 2))
	ok("no defenses on free land", await becomes(C + Vector3i(2, 0, 2), "air", 1.0) and count("auto_turret") == 6 and got.get("tip", "").contains("only work on land"), str(got.get("tip")))
	await nat(["create", "Auria", "AUR", "Republic", 2, 10, 0])
	await wait(func(): return nations.values().any(func(n): return n.name == "Auria"))
	for n in nations.values(): if n.name == "Auria": nid = n.id
	var r := await nat(["claim", px, pz])
	ok("Auria holds the land", own(1, 1) == "n:" + nid, r)

	await go(C.x + 10.5, 200.0, C.z + 13.5)
	await piece("auto_turret", C + T)
	ok("a turret stands", await wait(func(): return turret.has(C + T), 3) and turret[C + T][0] == Defense.EMPTY, str(turret))
	await hold("fuel_cell")
	for i in 2:
		Net.act("use", [C.x + T.x, 200 + i, C.z + T.z]) # the foot, then the head
		await rest(0.3)
	ok("two fuel cells are 60 shots", turret[C + T][0] == Defense.READY and turret[C + T][3] == 60 and count("fuel_cell") == 4, str(turret))
	for i in 3: await piece("auto_turret", C + Vector3i(4 + i * 2, 0, 15))
	await piece("auto_turret", C + Vector3i(10, 0, 15))
	ok("four turrets on a plot, not five", turret.size() == 4 and count("auto_turret") == 2 and got.get("tip", "").contains("more than 4"), "%d %s" % [turret.size(), got.get("tip")])
	await go(C.x + 20.5, 200.0, C.z + 12.5)
	await piece("sensor_beacon", C + S)
	await go(C.x + 32.5, 200.0, C.z + 27.0)
	for i in 5: for y in 2: await piece("energy_barrier", C + B + Vector3i(i, y, 0))
	ok("barriers stand", block(C + B).begins_with("energy_barrier") and block(C + B + Vector3i(4, 1, 0)).begins_with("energy_barrier"), block(C + B))
	await go(C.x + 32.5, 200.0, C.z + 28.5)
	ok("a barrier opens for its own people", await lights(C + B + Vector3i(2, 0, 0), true) and lit(C + B + Vector3i(2, 1, 0)), "%s %s" % [block(C + B + Vector3i(2, 0, 0)), block(C + B + Vector3i(2, 1, 0))])
	await go(C.x + 25.5, 200.0, C.z + 12.5)
	ok("and closes behind them", await lights(C + B + Vector3i(2, 0, 0), false))

	await wait(func(): return peers.has("Ben"), 60)
	say("ready")
	await heard("ben here")
	await ben("go 14.5 20.5")
	await rest(3.0)
	ok("a visitor on open land is left alone", not cards.has("watch:local_ben") and turret[C + T][1] == 0 and not lit(C + S), str(cards))
	await ben("go 32.5 28.5")
	await rest(0.8)
	ok("barriers stay shut for strangers", not lit(C + B + Vector3i(2, 0, 0)))
	await ben("use 10 0 10")
	await nat(["set", "border", 1])
	await ben("go 14.5 21.5")
	ok("on watched land the sensor tells who passes", await wait(func(): return cards.has("watch:local_ben"), 4) and cards["watch:local_ben"].contains("may walk") and not lit(C + S), str(cards))
	ok("and writes it down", await book("Ben passed through"))
	await nat(["set", "border", 3])
	ok("on restricted land the beacon turns red", await lights(C + S, true, 4))
	await rest(1.5)
	ok("turrets rest without active defense", turret[C + T][1] == 0 and turret[C + T][3] == 60)
	var t0 := Time.get_ticks_msec()
	await nat(["set", "armed", 1])
	ok("the turret means Ben", await wait(func(): return turret[C + T][1] == peers.Ben.peer, 14), str(turret[C + T]))
	ok("but only after a warning of 8 seconds", Time.get_ticks_msec() - t0 > 7000, "%d ms" % (Time.get_ticks_msec() - t0))
	ok("it shoots", await wait(func(): return turret[C + T][3] < 58, 6), str(turret[C + T]))
	await ben("go -8.5 -8.5")
	ok("and stops when Ben is gone", await wait(func(): return turret[C + T][1] == 0, 3))
	ok("the book tells of it", await book("shot at Ben") and await book("warned Ben"))
	say("hurt?")
	await heard("ben was hurt")
	await nat(["set", "armed", 0])
	await nat(["set", "border", 0])
	await ben("go 10.5 5.5") # north of the turret, looking south
	await rest(1.2)
	ok("open land again, all is calm", turret[C + T][1] == 0)
	await ben("look %f -0.12" % PI)
	cmd("heal Ben")
	say("!shoot bolt")
	ok("a shot harms a turret", await wait(func(): return turret[C + T][2] < 1.0, 4), str(turret[C + T]))
	ok("and makes an enemy of the one who shot", await wait(func(): return turret[C + T][1] == peers.Ben.peer, 5), str(turret[C + T]))
	for i in 8:
		say("!shoot beam_bolt")
		cmd("heal Ben")
		await rest(0.3)
	ok("enough of them put it out of order", await wait(func(): return turret[C + T][0] == Defense.BROKEN, 5), str(turret[C + T]))
	ok("its people hear of it", cards.has("down") and await book("Ben shot down a turret"), str(cards))
	await ben("go 32.5 26.5")
	await ben("look %f 0" % PI)
	for i in 6:
		say("!shoot beam_bolt")
		await rest(0.3)
	ok("shots open a hole in a barrier", await lights(C + B + Vector3i(2, 1, 0), true, 3))
	await ben("go -40.5 -40.5")
	say("!quit")

	await go(C.x + 20.5, 200.0, C.z + 14.5)
	cmd("time noon")
	await go(C.x + 6.5, 200.0, C.z + 13.5)
	Net.act("break", [C.x + 6, 200, C.z + 15, 0])
	ok("a turret can be taken away again", await wait(func(): return turret.size() == 3 and block(C + Vector3i(6, 1, 15)) == "air", 5), str(turret.keys()))
	await hold("fuel_cell")
	await go(C.x + 10.5, 200.0, C.z + 13.5)
	Net.act("use", [C.x + 8, 200, C.z + 15])
	await rest(0.4)
	var P2 := C + Vector3i(8, 0, 15)
	ok("another one is loaded", turret[P2][3] == 30, str(turret[P2]))
	cmd("enemies normal")
	yaw = 0.0
	cmd("summon zombie 4") # at noon each of them lasts one to nine seconds
	await rest(0.5)
	note("zombie", chat.slice(-3))
	ok("it shoots at monsters by itself", await wait(func(): return turret[P2][3] < 30, 10), str(turret[P2]))
	cmd("calm")
	await rest(12.0) # shots are saved every ten seconds
	note("shots", turret[P2][3])
	await go(C.x + 32.5, 200.0, C.z + 28.5) # a barrier stands open when the server dies
	await rest(2.5)

func one_ben() -> void:
	await here()
	got.looks = true
	await heard("ready", 90)
	say("ben here")
	await heard("hurt?", 90)
	ok("Ben was warned", cards.has("defense") and cards.defense.contains("Leave within 8"), str(cards))
	ok("Ben was hit", hurts > 0, "%d times" % hurts)
	ok("Ben can't read the page of Auria", not got.has("defense"))
	say("ben was hurt")
	await wait(func(): return got.has("quit"), 90)

func after_ann() -> void:
	W.ensure((C.x >> 5) + 1, C.z >> 5)
	got.looks = true
	await go(C.x + 20.5, 200.0, C.z + 14.5)
	var P2 := C + Vector3i(8, 0, 15)
	ok("turrets are still there after the server died", await wait(func(): return turret.size() == 3, 5), str(turret))
	ok("with their shots", turret.has(P2) and turret[P2][3] < 30 and turret[P2][3] > 0, str(turret.get(P2)))
	ok("a barrier that stood open closes", await lights(C + B + Vector3i(2, 0, 0), false, 4))
	ok("the book is kept", await book("Ben shot down a turret"))
	var d := await page()
	ok("the page counts all of it", d.list.size() == 4 and d.walls == 10, "%d %d" % [d.list.size(), d.walls])
	await nat(["unclaim", px, pz])
	await rest(1.0)
	Net.act("use", [C.x + 20, 200, C.z + 10])
	ok("on land that was given up they sleep", await wait(func(): return got.get("tip", "").contains("sleeps"), 3), str(got.get("tip")))
