extends Node
## The shared places features plug into, with a real server and its save but nobody connected: tools/test_core.sh runs it
## twice on the same folder. First money, alerts and what players did, then what is left after a sudden stop.

class Probe extends ServerPart: ## a feature that writes down what it hears
	var heard := []
	func did(_p, what: String, id: String, n: int) -> void: heard.append([what, id, n])
	func answered(p, id: String, n: int) -> void: heard.append([p.id, id, n])
	func card(_p, d: Dictionary) -> void: d.title = "Tester"

var fails := 0
var s

func ok(name_: String, v: bool, note: Variant = "") -> void:
	print(("ok    " if v else "FAIL  ") + name_ + ("" if v else "  %s" % [note]))
	if not v: fails += 1

func player(id: String, peer: int) -> Dictionary:
	var p: Dictionary = s.fresh_player()
	p.merge({"id": id, "name": id, "peer": peer, "ready": true, "started": true, "credits": 500, "tut": -1}, true)
	s.players[peer] = p
	s.by_id[id] = p
	return p

func _ready() -> void:
	s = load("res://scripts/server/server.gd").new()
	add_child(s)
	s.set_process(false)
	var bank: ServerPart = s.part("bank")
	if preload("res://scripts/main.gd").arg("--coretest") == "two":
		ok("a pot is still there after a sudden stop", s.purse("pot:bounty:1") == 150, s.purse("pot:bounty:1"))
		ok("so is what an absent player is owed", s.purse("pot:owed:Ben") == 70, s.purse("pot:owed:Ben"))
		var ben := player("Ben", 3)
		bank.joined(ben)
		ok("they get it once when they come back", ben.credits == 570 and s.purse("pot:owed:Ben") == 0, ben.credits)
		bank.joined(ben)
		ok("and not twice", ben.credits == 570, ben.credits)
	else:
		var ann := player("Ann", 2)
		var ben := player("Ben", 3)
		var probe := Probe.new()
		probe.s = s
		probe.name = "probe"
		s.parts.append(probe)
		ok("money can be set aside", s.pay("Ann", "pot:bounty:1", 200, "bounty") and ann.credits == 300 and s.purse("pot:bounty:1") == 200)
		ok("not more than one has", not s.pay("Ann", "pot:bounty:1", 301, "bounty") and ann.credits == 300 and s.purse("pot:bounty:1") == 200)
		ok("a pot pays out what is in it, no more", s.pay("pot:bounty:1", "Ben", 50, "paid") and not s.pay("pot:bounty:1", "Ben", 151, "paid") and ben.credits == 550)
		ok("an empty pot pays nothing", not s.pay("pot:nothing", "Ben", 1, "x") and s.purse("pot:nothing") == 0)
		ok("nobody pays below nothing or to nobody", not s.pay("Ann", "Ben", 0, "x") and not s.pay("Ann", "Ben", -5, "x") and not s.pay("Ann", "Nobody", 5, "x") and not s.pay("Ann", "nation:none", 5, "x") and ann.credits == 300)
		s.did(ann, "break", "stone")
		s.tut(ann, "craft", "torch", 4)
		ok("every part hears what a player does, once", probe.heard == [["break", "stone", 1], ["craft", "torch", 4]], probe.heard)
		ok("a part adds to a player's card", s.card(ann).get("title") == "Tester" and s.card(ann).name == "Ann")
		probe.heard.clear()
		var news: ServerPart = s.part("news")
		var ask := {"id": "q1", "title": "Hunt?", "answers": ["Yes", "No"], "from": "probe"}
		news.alert(ann, ask)
		news.act(ben, "news_answer", ["q1", 0])
		news.act(ann, "news_answer", ["q1", 2])
		ok("only the one who was asked answers, with an answer there is", probe.heard.is_empty(), probe.heard)
		news.alert(ann, ask)
		news.act(ann, "news_answer", ["q1", 1])
		news.act(ann, "news_answer", ["q1", 0])
		ok("the first answer counts, once", probe.heard == [["Ann", "q1", 1]], probe.heard)
		news.alert(ann, ask)
		news.drop(ann, "q1")
		news.act(ann, "news_answer", ["q1", 0])
		ok("a question that is over can't be answered", probe.heard.size() == 1, probe.heard)
		ok("it saves", s.save_all(true))
		s.players.erase(3)
		s.by_id.erase("Ben")
		ok("somebody who is away can be paid", s.pay("Ann", "Ben", 70, "rent") and ann.credits == 230 and s.purse("pot:owed:Ben") == 70)
		ok("it saves again", s.save_all(true))
	print("RESULT %s (%d failed)" % ["PASSED" if fails == 0 else "FAILED", fails])
	if preload("res://scripts/main.gd").arg("--coretest") == "one": OS.kill(OS.get_process_id())
	get_tree().quit(1 if fails else 0)
