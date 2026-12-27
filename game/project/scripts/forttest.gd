extends "res://scripts/landtest.gd"
## Fortresses with real players, run by tools/test_fort.sh. Part "war": Ann's nation raises a banner, Ben's nation challenges
## it, Ann comes to defend. Part "cut": the server dies in the middle of a drill. Part "after": nothing of it is left behind.

var rnd := {}
var card := {} ## how the siege stands
var facts := {}
var told := {} ## the last news of each kind
var tips := []
var near_banners := []
var pose := 0
var yaw := 0.0

func _process(_dt: float) -> void: if P.has("pos") and got.has("welcome") and P.b >= 0: Net.send_state([P.seq, P.b, P.pos[0], P.pos[1], P.pos[2], yaw, 0.0, pose, 0])

func _news(k: String, d: Variant) -> void:
	super(k, d)
	match k:
		"forts": near_banners = d
		"tip": tips.append(str(d))
		"games": if d.k in ["round", "out"]: rnd = d.get("round", {})
		"game":
			told[d[0]] = d[1]
			if d[0] == "facts":
				facts = d[1]
				card = d[1].s
			if d[0] == "state": card = d[1]

func g(what: String, a := []) -> void: Net.act("game", [what] + a)
func phase() -> int: return int(rnd.get("phase", -1))
func state() -> int: return int(card.get("state", -1)) if phase() in [Games.COUNT, Games.PLAY] else -1
func bag() -> Array: return inv.filter(func(e): return e != null).map(func(e): return [e[0], int(e[1])])
func on_stage() -> bool: return P.b == Station.body() and P.pos[2] > 900.0
func stand_at(p: Vector3) -> void: # as quick as one runs, or the server takes them back
	while on_stage() and local().distance_to(p) > 0.05:
		P.pos = Stage.at(facts.slot, local().move_toward(p, 6.5 * get_process_delta_time()))
		await get_tree().process_frame
func local() -> Vector3: return Stage.local(facts.slot, P.pos)
## The land around the banner, as it really is: to see that nothing of a siege ever gets there.
func ground() -> int:
	var l := []
	for x in range(-12, 13): for y in range(-3, 9): for z in range(-12, 13): l.append(W.get_block(C.x + 8 + x, C.y + y, C.z + 8 + z))
	return hash(l)
const B := Vector3i(8, 0, 8) ## where the banner goes
func banner() -> String: return block(C + B).get_slice("~", 0) # whichever way it faces

func settle(name_: String, tag: String, shape: int) -> void:
	cmd("credits %s 3000" % who)
	await wait(func(): return int(stats.get("credits", 0)) >= 3000)
	await nat(["create", name_, tag, "Republic", shape, 10, 9])
	ok("%s founds %s" % [who, name_], await wait(func(): return nations.values().any(func(n): return n.name == name_)))
	for n in nations.values(): if n.name == name_: nid = n.id

func war_ann() -> void:
	await here()
	cmd("fill %d 199 %d %d 199 %d stone" % [C.x - 8, C.z - 8, C.x + 24, C.z + 24])
	cmd("fill %d 200 %d %d 203 %d stone_bricks" % [C.x + 1, C.z + 1, C.x + 15, C.z + 15])
	cmd("fill %d 200 %d %d 203 %d air" % [C.x + 2, C.z + 2, C.x + 14, C.z + 14])
	ok("four walls without a door stand there", await becomes(C + Vector3i(1, 2, 5), "stone_bricks", 5))
	cmd("give Ann war_banner 1")
	await settle("Auria", "AUR", 2)
	await go(C.x + 6.5, 200.0, C.z + 6.5)
	await hold("war_banner")
	Net.act("home_place", [C.x + 8, C.y, C.z + 8, 0, 0])
	ok("a banner only stands on land of the nation", await wait(func(): return tips.any(func(t): return "land of your nation" in t), 3) and not nations[nid].has("fort"), str(tips))
	await nat(["claim", px, pz])
	ok("the land is the nation's", own(1, 1) == "n:" + nid, own(1, 1))
	await go(C.x + 6.5, 200.0, C.z + 6.5)
	await hold("war_banner")
	Net.act("home_place", [C.x + 8, C.y, C.z + 8, 1, 0])
	ok("now it is raised", await wait(func(): return banner() == "war_banner", 4), banner())
	ok("everybody hears that there is a fortress, and nobody where", await wait(func(): return nations[nid].has("fort"), 3) and nations[nid].fort.keys() == ["open"], str(nations[nid].get("fort")))
	ok("whoever is near sees its colours", await wait(func(): return near_banners.size() == 1 and near_banners[0][4] == nid, 3), str(near_banners))
	cmd("give Ann war_banner 1")
	cmd("give Ann apple 5")
	await wait(func(): return count("apple") == 5)
	await hold("war_banner")
	Net.act("home_place", [C.x + 4, C.y, C.z + 4, 0, 0])
	ok("one is enough", await wait(func(): return tips.any(func(t): return "already" in t), 3), str(tips.slice(-1)))
	var land := ground()
	var mine := bag()
	var home: Array = P.pos.duplicate()
	say("the banner stands")
	ok("Ann is called when somebody challenges it", await wait(func(): return alerts.any(func(a): return str(a).begins_with("fort:")), 60), str(alerts))
	Net.act("news_answer", [alerts.filter(func(a): return str(a).begins_with("fort:"))[0], 0])
	ok("she comes to defend", await wait(func(): return rnd.get("seats", []).size() == 2 and rnd.seats[1].side == "Defends" and rnd.seats[0].side == "Attacks", 8), str(rnd.get("seats")))
	ok("the siege has a name", rnd.get("title", "") == "Siege of Auria", str(rnd.get("title")))
	g("ready")
	ok("both are taken to the copy", await wait(on_stage, 40), str(P.pos))
	ok("she begins inside, near her banner", local().length() < 26.0, str(local()))
	ok("everybody has lent things only", not bag().any(func(e): return e[0] == "apple"), str(bag()))
	ok("it begins", await wait(func(): return state() == Fort.FIGHT, 30), str(card))
	ok("one against one, so nobody sends guards", card.left == [0, 0], str(card.left))
	await stand_at(Vector3(1.5, 1, 2.5))
	ok("Ben is at the banner too, and nobody gets anything", await wait(func(): return told.get("at", {}).get("in", []) == [1, 1], 25), str(told.get("at")))
	var h: float = told.at.h
	await rest(0.8)
	ok("while both stand there", told.at.h == h, str(told.at))
	await stand_at(Vector3(20.5, 1, 20.5)) # and away
	ok("without her he takes it", await wait(func(): return state() == Fort.OVER, 40) and int(card.won) == 0, str(card))
	ok("the results come", await wait(func(): return phase() == Games.RESULTS, 20), str(phase()))
	ok("Ann is home with everything", await wait(func(): return not on_stage() and bag() == mine, 30) and Vector2(P.pos[0] - home[0], P.pos[2] - home[2]).length() < 2.0, "%s %s" % [P.pos, bag()])
	ok("the war is remembered by both", int(nations[nid].get("war", {}).get("lost", 0)) == 1 and nations.values().any(func(n): return n.name == "Bern" and int(n.get("war", {}).get("taken", 0)) == 1 and n.war.prizes[0].name == "Auria"), str(nations.values().map(func(n): return n.get("war"))))
	ok("not one block of the real land has changed", ground() == land)
	ok("and the land is still hers", own(1, 1) == "n:" + nid and banner() == "war_banner")
	g("leave")
	await rest(0.5)
	say("ann done")
	await rest(1.0)

func war_ben() -> void:
	await settle("Bern", "BRN", 4)
	await heard("the banner stands")
	var to := ""
	for n in nations.values(): if n.has("fort"): to = n.id
	var from: Array = P.pos.duplicate()
	Net.act("fort", ["challenge", to])
	ok("Ben can challenge it", await wait(func(): return phase() == Games.LOBBY, 5) and rnd.options.fort == to, str(rnd))
	ok("he can't change sides or whose it is", rnd.fixed == ["mode"], str(rnd.get("fixed")))
	g("option", ["fort", ""])
	g("start")
	ok("the defenders get a moment", await wait(func(): return rnd.seats.size() == 2 and rnd.seats[1].ready, 30) and rnd.options.fort == to, str(rnd.get("seats")))
	for i in 40:
		if phase() != Games.LOBBY: break
		g("start")
		await rest(0.5)
	ok("it can start when the copy is ready", phase() in [Games.COUNT, Games.PLAY], str(phase()))
	ok("he begins on the ship", await wait(on_stage, 10) and local().length() > Fort.R, str(local()))
	ok("a way in was made, because there was none", int(facts.land.made) > 0, str(facts.land))
	ok("it begins for him", await wait(func(): return state() == Fort.FIGHT, 30), str(card))
	Net.act("break", [Stage.MID.x, Stage.MID.y, Stage.MID.z + int(facts.slot) * Stage.APART])
	await stand_at(Vector3(-0.5, 1, 1.5))
	ok("he wins it", await wait(func(): return state() == Fort.OVER, 60) and int(card.won) == 0, str(card))
	ok("and is home again", await wait(func(): return phase() == Games.RESULTS, 20) and await wait(func(): return not on_stage(), 30) and Space.dist(P.pos, from) < 3.0, str(P.pos))
	g("leave")
	await rest(0.4)
	chat.clear()
	Net.act("fort", ["challenge", to])
	ok("a fortress rests after a siege", await wait(func(): return chat.any(func(t): return "besieged a moment ago" in str(t)), 4) and phase() < 0, str(chat))
	await heard("ann done")

# ------------------------------------------------------------------ the server dies in the middle
func cut_ann() -> void:
	await here()
	await wait(func(): return banner() == "war_banner", 8) # what was built here comes a moment after oneself
	await rest(0.5)
	cmd("give Ann apple 2")
	await wait(func(): return count("apple") == 7)
	print("NOTE Ann bag ", JSON.stringify(bag()))
	print("NOTE Ann land ", ground())
	Net.act("fort", ["drill"])
	await wait(func(): return phase() == Games.LOBBY, 5)
	for i in 60:
		if phase() != Games.LOBBY: break
		g("start")
		await rest(0.5)
	ok("a drill begins", await wait(func(): return state() == Fort.FIGHT, 40) and rnd.title == "Drill at Auria", str(rnd))
	ok("raiders come", int(card.left[0]) > 2 and int(card.left[1]) == 0, str(card.left))
	await stand_at(Vector3(20.5, 1, 20.5))
	ok("by themselves to the banner, through the way that was made", await wait(func(): return told.get("at", {}).get("in", [0, 0])[0] > 0, 60), str(told.get("at")))
	print("NOTE Ann is in the middle of it")
	await wait(func(): return false, 6)

func after_ann() -> void:
	await wait(func(): return inv.size() > 0 and P.has("pos"))
	ok("Ann is on Earth, not on a stage", P.b == 0 and not on_stage(), str(P))
	await here()
	await wait(func(): return banner() == "war_banner", 8) # what was built here comes a moment after oneself
	await rest(0.5)
	print("NOTE Ann bag ", JSON.stringify(bag()))
	print("NOTE Ann land ", ground())
	for n in nations.values(): if n.name == "Auria": nid = n.id
	ok("the fortress still stands", banner() == "war_banner" and nations[nid].has("fort") and await wait(func(): return near_banners.size() == 1, 3), str(near_banners))
	ok("and what it lost", int(nations[nid].war.lost) == 1, str(nations[nid].get("war")))
	Net.act("fort", ["open", false])
	ok("its people may close it", await wait(func(): return not nations[nid].fort.open, 3))
	cmd("gamemode creative")
	await rest(0.3)
	await go(C.x + 6.5, 200.0, C.z + 6.5)
	Net.act("break", [C.x + 8, C.y, C.z + 8])
	ok("without its banner it is no fortress", await wait(func(): return not nations[nid].has("fort"), 4), str(nations[nid].get("fort")))
	ok("an old nation without any of this is fine", nations.has("77") and Fort.title(nations["77"].get("war", {})) == "Untested", str(nations.keys()))
	Net.act("fort", ["drill"])
	ok("and can't hold a drill", await wait(func(): return tips.size() + chat.size() > 0, 3) and phase() < 0)
