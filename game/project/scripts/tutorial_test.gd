class_name TutorialTest
## The steps of the tutorial in the words of both planets, and what the card asks for: `-- --selftest tutorial`

class Fake: ## as much of a server as the card needs
	var players := {}
	var boxes := {}
	var time := 0.0
	var ground := {} ## [x, y, z] -> block
	func world(_b: int): return self
	func get_block(x: int, y: int, z: int) -> int: return ground.get([x, y, z], 0)

static func run(ok: Callable) -> void:
	var part = load("res://scripts/server/part_tutorial.gd").new()
	var s := Fake.new()
	part.s = s
	part.name = "tutorial"
	part.start()
	var gaps := []
	var none := []
	for pid in ["earth", "oruna"]:
		for i in Data.tutorial.size():
			var p := _player(pid, i)
			var d: Dictionary = part.card_of(p)
			if (d.title + d.text).contains("{"): gaps.append(d.title)
			for q in d.rows: if not Data.items.has(q.icon) or q.name == "" or q.name.begins_with("#"): none.append([pid, d.title, q])
			for id in d.make: if Craft.made(id).is_empty(): none.append([pid, d.title, id])
	ok.call("every gap in the texts is filled on both planets", gaps.is_empty(), str(gaps))
	ok.call("every line has a picture and a name", none.is_empty(), str(none))
	var at := func(id: String) -> int: return Data.tutorial.find_custom(func(q): return q.id == id)
	var e: Dictionary = part.card_of(_player("earth", at.call("coal")))
	var o: Dictionary = part.card_of(_player("oruna", at.call("coal")))
	ok.call("Earth asks for coal, Oruna for emberstone", e.title.contains("coal") and o.title.contains("emberstone") and o.rows[0].icon == "emberstone" and not (o.title + o.text).contains(" coal"), "%s, %s" % [e.title, o.title])
	var there := _player("oruna", at.call("space"))
	part.words(there)
	there.b = -1
	ok.call("in space the card still knows where the player came from", part.card_of(there).title == "Leave Oruna", part.card_of(there).title)

	# the bench: planks of the wood one carries
	var p := _player("oruna", at.call("bench"), {"goldleaf_log": 5})
	ok.call("the bench step offers the right planks and the bench", part.card_of(p).make == ["goldleaf_planks", "crafting_table"], str(part.card_of(p).make))

	# the ship: everything there, then a part made, then iron wasted
	var ship: int = at.call("ship")
	p = _player("earth", ship, {"iron_ingot": 6, "copper_ingot": 3, "coal": 2, "pod_core": 1})
	var d: Dictionary = part.card_of(p)
	ok.call("the ship step lists its parts and the Wren", d.make == ["hull_plate", "wiring", "fuel_cell", "ship_wren"] and d.rows.size() == 5 and d.rows[0].how == "Takes 2 iron ingots", str(d.rows))
	p = _player("earth", ship, {"hull_plate": 3, "copper_ingot": 3, "coal": 2, "pod_core": 1})
	d = part.card_of(p)
	ok.call("a part that is made is ticked off and nothing is missing", d.rows.size() == 5 and d.rows[0].have == 3 and "hull_plate" not in d.make, str(d.rows))
	p = _player("earth", ship, {"iron_ingot": 3, "copper_ingot": 3, "coal": 2, "pod_core": 1})
	d = part.card_of(p)
	ok.call("wasted iron is asked for again", d.rows[0].icon == "iron_ingot" and d.rows[0].have == 3 and d.rows[0].n == 6, str(d.rows[0]))

	# a furnace with things in it counts, and the coal in it is not lost
	var iron: int = at.call("iron")
	p = _player("earth", iron, {"stone_pickaxe": 1, "raw_iron": 1})
	part.mine(p).own = {"furnace": [0, 5, 100, 5]}
	s.ground[[5, 100, 5]] = Data.bid("furnace")
	s.boxes["0:5:100:5"] = {"type": "furnace", "slots": [["raw_iron", 3, 0], ["coal", 2, 0], ["iron_ingot", 2, 0]], "burn": 1.0}
	d = part.card_of(p)
	ok.call("ore in the furnace counts as mined, and the marker leads to the furnace", d.rows[0].have == 6 and d.at == [0, 5, 100, 5, "Your furnace"], str(d))
	p.tut = ship
	p.inv = _bag({"hull_plate": 3, "copper_ingot": 3, "pod_core": 1})
	d = part.card_of(p)
	ok.call("coal left in the furnace is found again", d.rows[0].how == "Look in your furnace" and d.at[4] == "Your furnace", str(d.rows[0]))
	s.boxes["0:5:100:5"] = {"type": "furnace", "slots": [null, null, null], "burn": 0.0}
	p.tut = iron
	p.inv = _bag({"stone_pickaxe": 1, "raw_iron": 6})
	d = part.card_of(p)
	ok.call("without fuel the card asks for fuel", d.rows[0].name == "Coal" and d.rows[0].have == 0, str(d.rows))
	p.inv = _bag({"raw_iron": 6, "coal": 2})
	ok.call("without the stone pickaxe it asks for that", "stone_pickaxe" in part.card_of(p).make, str(part.card_of(p).rows))

	# what was done too early counts later
	p = _player("earth", at.call("wood"))
	part.did(p, "craft", "crafting_table", 1)
	ok.call("a workbench made too early counts", part.already(p, Data.tutorial[at.call("bench")].goal) and not part.already(p, Data.tutorial[at.call("pick")].goal))
	p.tut = 0
	part.did(p, "move", "", 1)
	ok.call("starting over forgets it", not part.already(p, Data.tutorial[at.call("bench")].goal))
	var old := _player("earth", iron)
	old.more = {"tutorial": {"broke": PackedInt32Array(), "put": []}} # as 0.12.1 saved it
	part.did(old, "craft", "stick", 1)
	part.placed(old, 100000, 100, 100, Data.bid("furnace"))
	ok.call("a save from before goes on", part.card_of(old).rows.size() > 0 and part.mine(old).own.has("furnace"))

static func _bag(what: Dictionary) -> Array:
	var inv := []
	inv.resize(Game.EQUIP + 8)
	var i := 0
	for id in what:
		inv[i] = [id, what[id], 0]
		i += 1
	return inv

static func _player(pid: String, step: int, what := {}) -> Dictionary:
	return {"id": pid + str(step), "b": Data.planet_index[pid], "pos": [0.0, 100.0, 0.0], "tut": step, "tut_n": 0, "started": true, "ready": true, "veh": "", "more": {}, "dirty": false, "inv": _bag(what)}
