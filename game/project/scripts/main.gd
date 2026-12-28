extends Node
## Starts as a dedicated server with `-- --server`, otherwise as the game.

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if "--server" in a:
		var s: Node = load("res://scripts/server/server.gd").new()
		s.name = "Server"
		add_child(s)
	elif "--check" in a: add_child(load("res://scripts/server/check.gd").new())
	elif "--savetest" in a: add_child(load("res://scripts/savetest.gd").new())
	elif "--lint" in a: add_child(load("res://scripts/lint.gd").new())
	elif "--bake-tools" in a:
		print("tools drawn: ", ToolArt.bake())
		get_tree().quit()
	elif "--crowdtest" in a: add_child(load("res://scripts/crowdtest.gd").new())
	elif "--waytest" in a: add_child(load("res://scripts/waytest.gd").new())
	elif "--combattest" in a: add_child(load("res://scripts/combattest.gd").new())
	elif "--bountytest" in a: add_child(load("res://scripts/bountytest.gd").new())
	elif "--bots" in a: add_child(load("res://scripts/botcrowd.gd").new())
	elif "--farmtest" in a: add_child(load("res://scripts/farmtest.gd").new())
	elif "--reel" in a: add_child(load("res://scripts/client/intro/render.gd").new())
	elif "--questtest" in a: add_child(load("res://scripts/questtest.gd").new())
	elif "--hometest" in a: add_child(load("res://scripts/hometest.gd").new())
	elif "--wardrobetest" in a: add_child(load("res://scripts/wardrobetest.gd").new())
	elif "--tradetest" in a: add_child(load("res://scripts/tradetest.gd").new())
	elif "--dinetest" in a: add_child(load("res://scripts/dinetest.gd").new())
	elif "--stalltest" in a: add_child(load("res://scripts/stalltest.gd").new())
	elif "--loottest" in a: add_child(load("res://scripts/loottest.gd").new())
	elif "--camptest" in a: add_child(load("res://scripts/camptest.gd").new())
	elif "--buildtest" in a: add_child(load("res://scripts/buildtest.gd").new())
	elif "--landtest" in a: add_child(load("res://scripts/landtest.gd").new())
	elif "--defensetest" in a: add_child(load("res://scripts/defensetest.gd").new())
	elif "--forttest" in a: add_child(load("res://scripts/forttest.gd").new())
	elif "--seattest" in a: add_child(load("res://scripts/seattest.gd").new())
	elif "--decktest" in a: add_child(load("res://scripts/decktest.gd").new())
	elif "--boattest" in a: add_child(load("res://scripts/boattest.gd").new())
	elif "--gamestest" in a: add_child(load("res://scripts/gamestest.gd").new())
	elif "--coretest" in a: add_child(load("res://scripts/coretest.gd").new())
	elif "--garagetest" in a: add_child(load("res://scripts/garagetest.gd").new())
	elif "--selftest" in a:
		var s: Node = load("res://scripts/selftest.gd").new()
		add_child(s)
	elif "--bench-stream" in a:
		await load("res://scripts/client/bench.gd").stream_report(self)
		get_tree().quit()
	elif "--bench-server" in a:
		await load("res://scripts/client/bench.gd").server_report(self, int(arg("--bench-server", "20")))
		get_tree().quit()
	elif "--bench-core" in a:
		load("res://scripts/client/bench.gd").core_report()
		get_tree().quit()
	elif not "--join" in a and own_test(a) != "": add_child(load(own_test(a)).new()) # --gamestest is gamestest.gd: a new one needs no line here. With --join it runs inside the real game, see client.gd
	else:
		var c: Node = load("res://scripts/client/client.gd").new()
		c.name = "Client"
		add_child(c)

static func own_test(a: PackedStringArray) -> String:
	for x in a:
		var path := "res://scripts/%s.gd" % x.trim_prefix("--")
		if x.begins_with("--") and x.ends_with("test") and ResourceLoader.exists(path): return path
	return ""

static func arg(key: String, def := "") -> String:
	var a := OS.get_cmdline_user_args()
	var i := a.find(key)
	return a[i + 1] if i >= 0 and i + 1 < a.size() else def
