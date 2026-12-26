extends "res://scripts/gamestest.gd"
## Doing nothing with real connections, run by tools/test_idle.sh on a server where it takes 8 seconds, 5 of them warning.
## Each part is one visit of one player.

var asked := []
var out := ""
var closed := false
var ship := {}

func _news(k: String, d: Variant) -> void:
	super(k, d)
	match k:
		"idle": asked.append(d)
		"idle_out": out = d
		"ship": ship = d

func leaves(name_: String, says := "") -> void:
	Net.failed.connect(func(_why): closed = true)
	ok(name_ + ": asked first", await wait(func(): return asked.size() > 0 and asked[-1].has("left"), 12) and out == "")
	ok(name_ + ": then let go", await wait(func(): return out != "", 9) and "Everything is saved" in out and (says == "" or says in out), out)
	ok(name_ + ": and the place on the server is free", await wait(func(): return closed, 4))

func sleeps() -> void: # Ann, on foot
	cmd("give Ann iron_ingot 7")
	await wait(func(): return count("iron_ingot") == 7)
	await leaves("on foot")
func wakes() -> void:
	ok("back with everything", count("iron_ingot") == 7, str(count("iron_ingot")))
	ok("and with all the time again", not await wait(func(): return asked.size() > 0, 1.5))

func works() -> void: # Ben is there all the time
	for i in 28:
		Net.act("idle_here")
		await rest(0.5)
	ok("whoever does something is never asked", asked.is_empty() and out == "")
	await wait(func(): return asked.size() > 0, 6)
	Net.act("idle_here")
	ok("an answer in the last seconds is enough", await wait(func(): return asked.size() == 2 and asked[1].is_empty(), 2), str(asked))

func flies() -> void: # Cat hangs in the air in her ship
	cmd("gamemode creative")
	cmd("tp %f %f %f" % [AT[0] + 200.0, AT[1], AT[2]])
	await rest(0.5)
	cmd("fill %d %d %d %d %d %d stone" % [AT[0] + 180, AT[1] - 1, AT[2] - 20, AT[0] + 220, AT[1] - 1, AT[2] + 20])
	cmd("give Cat ship_heron 1")
	await hold("ship_heron")
	Net.act("place", [int(AT[0]) + 202, int(AT[1]), int(AT[2])])
	ok("a ship", await wait(func(): return ship.has("id")))
	if fails: return
	Net.act("board", [ship.id])
	ok("gets in", await wait(func(): return got.has("aboard")))
	hang()
	await leaves("in the air", "back in your seat")
func hang() -> void:
	while out == "" and Net.online():
		Net.send_state([P.seq, 0, AT[0] + 200.0, 260.0, AT[2], 0.0, 0.0, 4, 0, [0.0, 0.0, 0.0, 1.0, 0.5, 0.0, 0.0, 0.0]])
		await rest(0.1)
func lands() -> void:
	var w: Dictionary = got.welcome
	ok("back in the seat, in the same place", w.back.has("id") and w.back.pilot and w.back.air and absf(w.pos[1] - 260.0) < 0.1, "%s %s" % [w.back, w.pos])

func bets() -> void: # Dan falls asleep over a game for money
	cmd("credits Dan 1000")
	await wait(func(): return credits() >= 1000)
	print("NOTE had %d" % credits())
	g("open", ["orbit"])
	await wait(func(): return phase() == Games.LOBBY)
	g("option", ["goal", 200])
	g("stake", [100])
	await rest(0.2)
	g("start")
	ok("in the middle of a game", await wait(func(): return now.has("hand"), 12))
	await leaves("in a game", "your bet stays in the pot")
func broke() -> void:
	ok("the bet is not paid back, the place is still there", await wait(func(): return phase() == Games.PLAY and now.has("hand"), 5) and int(rnd.pot) == 100, str(rnd))
