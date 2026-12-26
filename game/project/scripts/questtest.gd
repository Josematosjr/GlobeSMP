extends "res://scripts/crowdtest.gd"
## Quests with a real player: a notice board, handing in, a random job, reputation, and all of it after the server
## was killed. Run by tools/test_quests.sh.

const PLACE := "earth_kiti"
var state := {}
var rep := {}
var ends := []
var spots := {}

func on_msg(k: String, d: Variant) -> void:
	super(k, d)
	match k:
		"quests": state = d
		"quest":
			if d[1] == null: state.open.erase(d[0])
			else: state.open[d[0]] = d[1]
		"quest_done": ends.append(d)
		"rep": rep = d
		"spot": spots[d.id] = d
		"spot_gone": spots.erase(d)
func give(item: String, n := 1) -> void:
	var had := count(item)
	cmd("give %s %s %d" % [who, item, n])
	await wait(func(): return count(item) >= had + n, 3)
func ended(id: String) -> bool: return ends.any(func(e): return e.id == id)
func credits() -> int: return int(stats.get("credits", 0))

func build() -> void:
	ok("the server tells what is open", await wait(func(): return state.has("open"), 5))
	var p := Quests.place(PLACE)
	Net.act("quests_take", ["kiti_fire"])
	await rest(0.4)
	ok("a note can't be read from far away", not state.open.has("kiti_fire"))
	await go(p.x + 0.5, 140, p.z + 0.5)
	ok("a notice board stands in the village", await wait(func(): return spots.has("board:" + PLACE), 8))
	if spots.has("board:" + PLACE):
		var b: Dictionary = spots["board:" + PLACE]
		await go(b.x, b.y, b.z)
		Net.act("spots_use", [b.id])
		ok("it can be read", await wait(func(): return got.has("quests_board") and got.quests_board == PLACE, 3))
	Net.act("quests_take", ["kiti_fire"])
	ok("a quest from the board is taken", await wait(func(): return state.open.has("kiti_fire"), 3))
	await give("oak_log", 5)
	Net.act("quests_give", ["kiti_fire"])
	ok("a part can be handed in", await wait(func(): return state.open.has("kiti_fire") and state.open.kiti_fire.n[0] == 5, 3), str(state.open.get("kiti_fire")))
	ok("it leaves the bag", await wait(func(): return count("oak_log") == 0, 3))
	await give("birch_log", 9)
	var had := credits()
	Net.act("quests_give", ["kiti_fire"])
	ok("the rest ends the quest", await wait(func(): return ended("kiti_fire"), 3))
	ok("only what was asked for is taken", await wait(func(): return count("birch_log") == 2, 3), str(count("birch_log")))
	ok("it pays", await wait(func(): return credits() == had + 25, 3), "%d, then %d" % [had, credits()])
	ok("and is good for the name", await wait(func(): return float(rep.get("pts", {}).get("guardian", 0)) == 3.0, 3), str(rep))
	Net.act("quests_take", ["kiti_fire"])
	await rest(0.4)
	ok("once is once", not state.open.has("kiti_fire"))
	# a random job from the same board
	var slot := Quests.slot(got.welcome.time)
	var ids := Quests.job_ids(PLACE, "earth", slot, Quests.JOBS_BOARD)
	Net.act("quests_take", [ids[0]])
	ok("a random job can be taken", await wait(func(): return state.open.has(ids[0]), 3), Quests.job(ids[0]).title)
	Net.act("quests_drop", [ids[0]])
	ok("and dropped", await wait(func(): return not state.open.has(ids[0]), 3))
	Net.act("quests_take", [ids[0]])
	await rest(0.4)
	ok("but not taken twice", not state.open.has(ids[0]))
	Net.act("quests_take", ["job:%d:@someone:earth:0" % slot])
	await rest(0.3)
	ok("nobody takes the jobs of others", state.open.is_empty(), str(state.open.keys()))
	# reputation
	Net.act("quests_take", [ids[1]])
	ok("another job is open when the server stops", await wait(func(): return state.open.has(ids[1]), 3))
	await rest(3.0)

func after() -> void:
	ok("open quests are still there", await wait(func(): return state.has("open") and state.open.size() == 1, 5), str(state))
	ok("and what was finished", state.get("done", "").length() == 6, str(state.get("done")))
	ok("and the reputation", await wait(func(): return float(rep.get("pts", {}).get("guardian", 0)) >= 3.0, 3), str(rep))
