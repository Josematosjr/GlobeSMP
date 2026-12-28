class_name ChatTest
extends RefCounted
## What Tab offers in the chat and the console: `-- --selftest chat`. With real keys: tools/test_chat.sh.

const WHO := ["Ann", "Ben", "Jose"]

static func _l(text: String, admin := true, free := false) -> Array: return CommandWords.next(text, free, admin, WHO).list

static func run(ok: Callable) -> void:
	Fishes.start()
	ok.call("nothing is offered while talking", _l("hello") == [] and _l("") == [] and _l("go to /tp") == [])
	ok.call("a slash offers every command to an admin", _l("/").size() == Commands.HELP.size())
	ok.call("and the open ones to a player", _l("/", false) == Commands.OPEN, str(_l("/", false)))
	ok.call("a player is offered nothing for commands of admins", _l("/give ", false) == [] and _l("/ti", false) == [])
	ok.call("commands by their beginning", _l("/ti") == ["time"] and _l("/TI") == ["time"], str(_l("/ti")))
	ok.call("the console needs no slash, but takes one", _l("ti", true, true) == ["time"] and _l("/ti", true, true) == ["time"])
	ok.call("words to choose from", _l("/time ") == ["day", "noon", "night"] and _l("/weather s") == ["storm", "snow"] and _l("/idle ") == ["off", "usual"], str(_l("/idle ")))
	ok.call("words in brackets", _l("/flyby c") == ["convoy", "chase"], str(_l("/flyby c")))
	ok.call("players", _l("/give ") == WHO and _l("/give b") == ["Ben"] and _l("/bring j") == ["Jose"])
	ok.call("nobody pays themselves", _l("/pay ", false) == ["Ann", "Ben"])
	ok.call("things", _l("/give Ben iron_ing") == ["iron_ingot"] and "iron_pickaxe" in _l("/give Ben pickaxe"))
	ok.call("a place in the word comes after its beginning", _l("/give Ben stone")[0].begins_with("stone"))
	ok.call("numbers offer nothing", _l("/give Ben stone ") == [] and _l("/pay Ben ") == [])
	ok.call("either a player or a world", "Ann" in _l("/tp ") and "luna" in _l("/tp ") and _l("/tp luna ") == [], str(_l("/tp ")))
	ok.call("blocks after all their numbers", _l("/setblock ~ ~ ~ torc").has("torch") and _l("/setblock ~ ~ ") == [] and _l("/fill 1 2 3 4 5 6 ston").has("stone"))
	ok.call("words one after the other", _l("/gamemode creative B") == ["Ben"] and _l("/loot r") == ["reset"] and _l("/loot reset A") == ["Ann"] and _l("/job e") == ["event"])
	ok.call("names from the data", ["shop ", "shoot ", "fish ", "event ", "call ", "drift ", "summon "].all(func(q): return _l("/" + q).size() > 1), str(["shop ", "shoot ", "fish ", "event ", "call ", "drift ", "summon "].map(func(q): return _l("/" + q).size())))
	ok.call("towns after a shop", _l("/shop %s " % _l("/shop ")[0]).size() > 1)
	ok.call("no word of a command has a gap", Commands.HELP.keys().all(func(k): return _l("/%s " % k).all(func(w): return w != "" and not " " in w and not "<" in w)))
	ok.call("where the word begins", CommandWords.next("/give Be", false, true, WHO).from == 6)
	ok.call("as far as all agree", CommandWords.shared(["iron_ingot", "iron_ore"]) == "iron_" and CommandWords.shared(["Ann", "ben"]) == "" and CommandWords.shared([]) == "")
