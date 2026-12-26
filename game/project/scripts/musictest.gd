extends "res://scripts/hometest.gd"
## Two players and a server with a radio, records and instruments, run by tools/test_music.sh. Part two comes after the
## server died without warning.

var lists := [[]] ## what one can hear, as the server says
var jams := []
var found := []
var clock := 0.0

func _ready() -> void:
	Net.states.connect(func(d): clock = d[0])
	super()

func _news(k: String, d: Variant) -> void:
	super(k, d)
	match k:
		"music": lists.append(d)
		"music_found": found = d
		"jam": jams.append(d)

func box(x: int, y: int, z: int, v: Variant) -> void: Net.act("music_set", [at.x + x, at.y + y, at.z + z, v])
func hears(v: Variant) -> bool: return lists[-1].any(func(q): return str(q[4] if q[0] == "at" else q[2]) == str(v))
func plays(sec: float, lively := true) -> void: ## as the game does it
	var t := Time.get_ticks_msec() + int(sec * 1000)
	var i := 0
	while Time.get_ticks_msec() < t:
		Net.act("music_jam", [(i * 3) % 8 if lively else 4])
		i += 1
		await rest(0.4)

func one_ann() -> void:
	cmd("fill %d %d %d %d %d %d stone" % [at.x - 12, at.y - 1, at.z - 12, at.x + 12, at.y - 1, at.z + 12])
	await go(0, 0, 3)
	await put("radio", 0, 0, 0)
	box(0, 0, 0, 2)
	ok("a radio plays a station and lights up", await now(0, 0, 0, "radio~playing") and await wait(func(): return hears(2), 3), str(lists[-1]))
	await put("record_player", 3, 0, 0)
	await take("record_night_ferry")
	ok("the collection remembers a record", await wait(func(): return "night_ferry" in found, 3), str(found))
	box(3, 0, 0, "record_night_ferry")
	ok("a record is put on and leaves the bag", await now(3, 0, 0, "record_player~playing") and count("record_night_ferry") == 0 and await wait(func(): return hears("night_ferry"), 3), see(3, 0, 0))
	box(3, 0, 0, "stop")
	ok("it stops and stays there", await now(3, 0, 0, "record_player~loaded") and await wait(func(): return not hears("night_ferry"), 3), see(3, 0, 0))
	box(3, 0, 0, "record_kelp_forest")
	await rest(0.3)
	ok("nobody plays what they don't have", see(3, 0, 0) == "record_player~loaded", see(3, 0, 0))
	await take("record_lantern_hill")
	box(3, 0, 0, "record_lantern_hill")
	ok("another record brings the first one back", await wait(func(): return count("record_night_ferry") == 1 and count("record_lantern_hill") == 0, 3))
	box(0, 0, 0, "record_night_ferry")
	box(0, 0, 0, 99)
	await rest(0.3)
	box(0, 0, 0, 2)
	ok("a radio takes no records", see(0, 0, 0) == "radio~playing" and count("record_night_ferry") == 1, see(0, 0, 0))
	await put("record_player", -3, 0, 0)
	await take("record_night_ferry")
	box(-3, 0, 0, "record_night_ferry")
	await now(-3, 0, 0, "record_player~playing")
	await smash(-3, 0, 0)
	ok("a broken player gives its record back", await wait(func(): return count("record_night_ferry") == 1 and count("record_player") == 1, 3))
	print("SCENE radio on")
	ok("Ben has come", await wait(func(): return chat.any(func(t): return "nice music" in t), 40))
	await take("guitar")
	await plays(4.0)
	Net.act("music_jam", [-1])
	await take("radio")
	Net.act("music_carry", [1])
	await rest(1.0)
	print("SCENE radio carried")
	ok("Ben heard it all", await wait(func(): return chat.any(func(t): return "heard" in t), 30))
	await put("radio", 5, 0, 5)
	ok("no radio in the bag, no music from it", await wait(func(): return not hears(1), 5), str(lists[-1]))

## Playing for the people of a town, in a world of its own because it takes a while.
func town_ann() -> void:
	var town := ""
	for w in Towns.all(): if Towns.of(w).world == "earth": town = w; break
	var who_: Array = AlienRound.everybody(town)
	var t := Towns.of(town)
	var rich := 0
	await take("flute")
	for a in who_:
		a.go(clock)
		if a.doing() == "home": continue
		cmd("tp %f %f %f" % [t.x + a.pos.x + 1.0, a.pos.y + 1.0, t.z + a.pos.z + 1.0])
		break
	await rest(1.0)
	rich = int(stats.get("credits", -1))
	await plays(21.5)
	ok("people in a town pay whoever plays for them", await wait(func(): return int(stats.get("credits", 0)) > rich, 3), "%s: %d, then %d" % [town, rich, int(stats.get("credits", 0))])
	rich = int(stats.get("credits", 0))
	Net.act("music_jam", [-1])
	await plays(21.0, false)
	ok("but not for one note all the time", int(stats.get("credits", 0)) == rich, str(int(stats.get("credits", 0)) - rich))

func one_ben() -> void:
	await wait(func(): return see(0, 0, 0) == "radio~playing", 30)
	await wait(func(): return see(3, 0, 0) == "record_player~playing" and see(-3, 0, 0) == "air", 30)
	await go(2, 0, 4)
	ok("who comes by later hears both", await wait(func(): return hears(2) and hears("lantern_hill"), 5), str(lists[-1]))
	Net.act("chat", ["nice music"])
	ok("Ben hears Ann play", await wait(func(): return jams.size() >= 5 and jams[0][1] == "guitar", 20), str(jams.slice(0, 3)))
	ok("and that she stops", await wait(func(): return jams[-1][2] == -1, 10), str(jams[-1]))
	ok("the radio she carries is heard too", await wait(func(): return lists[-1].any(func(q): return q[0] == "with" and q[2] == 1), 10), str(lists[-1]))
	Net.act("chat", ["heard"])

func two_ben() -> void:
	await go(2, 0, 4)
	ok("after a start the radio still plays", await wait(func(): return hears(2), 5) and see(0, 0, 0) == "radio~playing", str(lists[-1]))
	ok("and so does the record", hears("lantern_hill") and see(3, 0, 0) == "record_player~playing", see(3, 0, 0))
	box(3, 0, 0, "out")
	ok("it can be taken off", await wait(func(): return count("record_lantern_hill") == 1, 3) and await now(3, 0, 0, "record_player"), see(3, 0, 0))
	box(0, 0, 0, -1)
	ok("and the radio switched off", await now(0, 0, 0, "radio") and await wait(func(): return lists[-1].is_empty(), 4), str(lists[-1]))
