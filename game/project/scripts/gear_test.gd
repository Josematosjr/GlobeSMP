class_name GearTest
extends RefCounted
## Rules of travel gear and big tools: `-- --selftest gear`.

static func run(ok: Callable) -> void:
	_tools(ok)
	_air(ok)
	_cost(ok)

static func _tools(ok: Callable) -> void:
	var bad := []
	for it in Data.items.values():
		if it.has("area") and (Game.is_weapon(it) or not it.has("durability")): bad.append(it.id)
		if it.has("tank"): for cell in it.tank: if not Data.items.has(cell) or int(it.tank[cell]) > int(it.durability): bad.append("%s %s" % [it.id, cell])
		if it.has("gear") and (it.get("slot") != "back" or Figure.gear_kind(it.id) != it.gear): bad.append(it.id)
	ok.call("big tools and gear are complete", bad.is_empty(), str(bad))
	var stone: Dictionary = Data.blocks[Data.bid("stone")]
	var dirt: Dictionary = Data.blocks[Data.bid("dirt")]
	var drill := Data.item("excavator_drill")
	ok.call("the drill is made for stone and for soil", Gear.fits(drill, stone.tool) and Gear.fits(drill, dirt.tool) and not Gear.fits(drill, "axe") and not Gear.fits({}, null))
	ok.call("an empty tank is a bare hand", Gear.working(["excavator_drill", 1, 0]).is_empty() and Gear.working(["steel_hammer", 1, 5]).id == "steel_hammer")
	var inv := []
	inv.resize(Game.EQUIP)
	inv[0] = ["excavator_drill", 1, 0]
	ok.call("no cell, no filling", not Gear.refill(inv, 0))
	inv[5] = ["fuel_cell", 2, 0]
	ok.call("a cell from the bag fills an empty tank", Gear.refill(inv, 0) and inv[0][2] == int(drill.tank.fuel_cell) and inv[5][1] == 1 and not Gear.refill(inv, 0))
	# breaking many at once is quicker than one by one, but never free
	var w := Data.make_world("earth")
	w.ensure(0, 1875)
	for x in range(8, 15): for y in range(200, 207): for z in range(60008, 60012): w.set_block(x, y, z, Data.bid("stone"))
	w.set_block(12, 203, 60011, Data.bid("chest"))
	w.set_block(10, 203, 60011, Data.bid("oak_planks"))
	var at := Vector3i(11, 203, 60011)
	for id in ["steel_hammer", "tungsten_hammer"]:
		var it := Data.item(id)
		var all := Gear.cells(w, at, 4, it)
		ok.call("%s: nine without the chest and the wood" % id, all.size() == 7 and all[0] == at, str(all.size()))
		var one := Game.break_time(stone, it)
		var t := Gear.cells_time(w, all, it)
		ok.call("%s: slower than one block, quicker than all of them" % id, t > one * 2 and t < one * 7, "%.2f s, one %.2f s" % [t, one])
	ok.call("no side, one block", Gear.cells(w, at, -1, Data.item("steel_hammer")).size() == 1)
	ok.call("a spade leaves stone alone", Gear.cells(w, at, 4, Data.item("steel_spade")).size() == 1)
	for side in 12: ok.call("side %d reaches nine different places" % side, Gear.reach(at, side, Data.item("steel_hammer")).reduce(func(d, q): return d.merged({q: 1}), {}).size() == 9) if side < 6 else null
	_trunk(ok)

## A thick tree of nature falls to one cut of the saw, logs that somebody stacked don't.
static func _trunk(ok: Callable) -> void:
	var w := Data.make_world("earth")
	var saw := Data.item("lumber_saw")
	w.ensure(0, 1875)
	for x in range(8, 11): for z in range(60008, 60011): w.set_block(x, 210, z, Data.bid("oak_log"))
	ok.call("a stack of logs goes one by one", Gear.cells(w, Vector3i(9, 210, 60009), 4, saw).size() == 1)
	var best := 0
	var log_ := Data.bid("redwood_log")
	var pl := Space.planet("earth")
	for i in range(0, Data.sites.earth.size(), 2): # some landing site has big trees around it
		if best >= 4: break
		var cx: int = Data.sites.earth[i] >> 5
		var cz: int = Data.sites.earth[i + 1] >> 5
		if not pl.biomes[w.biome(cx * 32, cz * 32)].get("trees", []).any(func(t): return t.log == "redwood_log" or t.kind in ["redwood", "jungle"]): continue
		for a in 4:
			w.ensure(cx + a, cz)
			for x in range((cx + a) * 32, (cx + a) * 32 + 32): for z in range(cz * 32, cz * 32 + 32):
				var y := int(w.height(x, z)) + 3
				var id := w.get_block(x, y, z)
				if id > 0 and Farm.is_log(Data.blocks[id]): best = maxi(best, Gear.cells(w, Vector3i(x, y, z), 4, saw).size())
	ok.call("a thick trunk of nature goes in one cut", best >= 4, "%d logs at once" % best)

static func _air(ok: Callable) -> void:
	var dt := 0.02
	var level := Vector3(0, 0, -10)
	var y := 0.0
	var x := 0.0
	for i in 1500:
		level = Gear.glide(level, 0.0, 0.0, 1.0, dt)
		y += (level.y - Gear.sink(level, 1.0)) * dt
		x += -level.z * dt
	ok.call("looking straight ahead it glides about six to one", -x / y > 5.0 and -x / y < 7.5, "%.1f to one at %.1f a second" % [-x / y, level.length()])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var worst := -99.0
	var fastest := 0.0
	for n in 40: # whatever the player does with the mouse, height and speed together only get less
		var v := Vector3(rng.randf_range(-15, 15), rng.randf_range(-20, 0), rng.randf_range(-15, 15))
		var g := 1.0 if n % 2 else 0.8
		var h := 0.0
		var yaw := 0.0
		var pitch := 0.0
		var all := h + v.length_squared() / (2.0 * Gear.PULL * g)
		var start := all
		for i in 2000:
			if i % 40 == 0:
				yaw += rng.randf_range(-2, 2)
				pitch = rng.randf_range(-1.5, 1.5)
			v = Gear.glide(v, yaw, pitch, g, dt)
			h += (v.y - Gear.sink(v, g)) * dt
			fastest = maxf(fastest, Vector2(v.x, v.z).length())
			if i % 50 == 49:
				var now := h + v.length_squared() / (2.0 * Gear.PULL * g)
				worst = maxf(worst, now - all)
				all = now
		if h > start: worst = 99.0
	ok.call("nobody gains height for nothing", worst < 0.0, "best second: %.2f blocks" % worst)
	ok.call("and it stays below what the server allows", fastest < Gear.AIR_SPEED - 1.0, "%.1f blocks a second at most" % fastest)
	_body_and_heat(ok)
	var earth := Space.planet("earth")
	var moon := Space.planet("luna")
	ok.call("wings need air, a jetpack doesn't", Gear.ready(["glider", 1, 900], earth) and not Gear.ready(["glider", 1, 900], moon) and not Gear.ready(["parachute", 1, 0], moon) and Gear.ready(["jetpack", 1, 10], moon) and not Gear.ready(["jetpack", 1, 0], earth) and not Gear.ready(["oxygen_tank", 1, 0], earth))

## Free fall, the heat of a jetpack, warm air and what a hook holds on to.
static func _body_and_heat(ok: Callable) -> void:
	var dt := 0.02
	var ends := {}
	for how in [["wide", 0.0, true], ["spread", 0.0, false], ["dive", 1.0, false]]:
		var v := Vector3(0, -14, 0)
		for i in 500: v = Gear.fall(v, Vector3(1, 0, 0), how[1], how[2], 1.0, 27.0, dt)
		ends[how[0]] = v
	ok.call("lying wide, spread out and head first fall at three speeds", absf(ends.wide.y + Gear.BRAKE) < 1.0 and absf(ends.spread.y + Gear.SPREAD) < 1.0 and absf(ends.dive.y + Gear.DIVE) < 1.5, str(ends))
	ok.call("and drift slower than the server allows", ends.spread.x > 8.0 and ends.spread.x < 11.0 and ends.dive.x < ends.spread.x)
	var from_dive := Vector3(0, -58, 0)
	for i in 100: from_dive = Gear.fall(from_dive, Vector3.ZERO, 0.0, false, 1.0, 27.0, dt)
	ok.call("spreading the arms brakes a dive", from_dive.y > -40.0 and from_dive.y < -Gear.SPREAD + 0.1, str(from_dive.y))
	var early := Vector3(0, -14, 0)
	var late := early
	for i in 25:
		early = Gear.fall(early, Vector3(1, 0, 0), 0.0, false, 0.0, 27.0, dt)
		late = Gear.fall(late, Vector3(1, 0, 0), 0.0, false, 1.0, 27.0, dt)
	ok.call("control comes with time", late.x > early.x * 2.0, "%.1f and %.1f" % [early.x, late.x])
	var h := [0.0, false]
	var up := 0.0
	var pushes := 0.0
	for i in 1500: # half a minute with the button held down
		h = Gear.heat(h[0], h[1], true, dt)
		up += (Gear.HOVER if h[1] else Gear.CLIMB) * dt
		pushes += 0.0 if h[1] else dt
	ok.call("a jetpack works in bursts", pushes > 12.0 and pushes < 24.0, "%.0f of 30 seconds, %.1f blocks a second on the way up" % [pushes, up / 30.0])
	ok.call("a kick and a push stay below what the server allows", Gear.CLIMB + 2.0 < 16.0 and Gear.PULL_UP < 16.0)
	ok.call("warm air carries a glider, but not for ever", Gear.rising(0.0, 20.0) > Gear.sink(Vector3(0, 0, -11), 1.0) + 1.0 and Gear.rising(Gear.WARM.x, 20.0) == 0.0 and Gear.rising(0.0, Gear.WARM.y) == 0.0)
	var a := Gear.warm_spot(0, 5, 9)
	ok.call("and rises at the same place for everybody", a == Gear.warm_spot(0, 5, 9) and a.x >= 5 * Gear.EVERY and a.x < 6 * Gear.EVERY and a != Gear.warm_spot(1, 5, 9))
	ok.call("a hook holds on to blocks, not to air, water and grass", Gear.holds(Data.bid("stone")) and Gear.holds(Data.bid("oak_log")) and not Gear.holds(0) and not Gear.holds(Data.bid("water")) and not Gear.holds(Data.bid("tall_grass")))

class Quiet: ## a server that only counts what it would send
	var players := {}
	var sent := 0
	func send(_p: Dictionary, _k: String, _d: Variant = null) -> void: sent += 1

## Forty people in the air at once: half with gliders, half with jetpacks.
static func _cost(ok: Callable) -> void:
	var part = load("res://scripts/server/part_gear.gd").new()
	part.s = Quiet.new()
	for i in 40:
		var id: String = ["glider", "jetpack"][i % 2]
		var inv := []
		inv.resize(Game.EQUIP)
		inv[38] = [id, 1, 600]
		part.s.players[i] = {"ready": true, "started": true, "gear": Gear.kind_of(inv[38]), "gear_at": 0, "gear_use": 0.0, "gear_told": 0.0, "gear_kept": 0.0, "anim": [Avatar.GLIDE, Avatar.JET][i % 2], "veh": "", "mode": "survival", "inv": inv, "slot": 0, "dirty": false, "inv_dirty": false}
	var took := []
	for i in 50: # the server asks five times a second
		var t := Time.get_ticks_usec()
		part.step(0.2)
		took.append(Time.get_ticks_usec() - t)
	took.sort()
	var ms: float = took[25] * 5 / 1000.0 # the middle one, so that other work on this computer doesn't count
	ok.call("forty flying players cost next to nothing", ms < 5.0 and part.s.players[1].inv[38][2] == 500 and part.s.players[0].inv[38][2] == 590, "%.2f ms a second, %.1f short messages a second each" % [ms, part.s.sent / 10.0 / 40.0])
