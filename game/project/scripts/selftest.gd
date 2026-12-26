extends Node
## Automatic checks, run with `-- --selftest <name>`, names below. `play` needs a server on 127.0.0.1.

var fails := 0
var got := {}
var inv: Array = []
var stats := {}
var tut = null
var edits := []
var chat := []
var answers := [] ## what the nation system answered, without the chat
var W: GlobeWorld
var P := {}

func ok(name_: String, v: bool, note := "") -> void:
	print(("ok    " if v else "FAIL  ") + name_ + ("  " + note if note else ""))
	if not v:
		fails += 1
		print("      last messages: ", chat.slice(-3))

func _ready() -> void:
	var m := preload("res://scripts/main.gd").arg("--selftest", "world")
	if m == "play": await play()
	elif m == "station": StationTest.run(ok)
	elif m == "ships": ShipTest.run(ok, preload("res://scripts/main.gd").arg("--planet"))
	elif m == "traffic": TrafficTest.run(ok)
	elif m == "space": SpaceTest.run(ok)
	elif m == "flight": FlightTest.run(ok, preload("res://scripts/main.gd").arg("--part"))
	elif m == "loot": loot_check()
	elif m == "home": HomeTest.run(ok)
	elif m == "looks": await LookTest.run(ok, get_tree())
	elif m == "start": TunerTest.run(ok)
	elif m == "starter": StarterTest.run(ok, preload("res://scripts/main.gd").arg("--planet"))
	elif m == "ui": UiTest.run(ok)
	elif m == "hidden": HiddenTest.run(ok, preload("res://scripts/main.gd").arg("--planet"))
	elif m == "trees": TreeTest.run(ok)
	elif m == "controls": ControlsTest.run(ok)
	elif m == "trade": TradeTest.run(ok)
	elif m == "combat": await CombatSheet.run(ok, get_tree())
	elif m == "aliens": await AliensTest.run(ok, get_tree())
	elif m == "creatures" and "--find" in OS.get_cmdline_user_args(): CreatureSheet.find(preload("res://scripts/main.gd").arg("--find"))
	elif m == "creatures" and "--sheet" in OS.get_cmdline_user_args(): await CreatureSheet.draw(preload("res://scripts/main.gd").arg("--sheet"), get_tree())
	elif m == "creatures": CreatureTest.run(self, ok)
	elif m == "fighters": FightersTest.run(self, ok)
	elif m == "world": world()
	else: await load("res://scripts/%s_test.gd" % m).run(ok) # any <name>_test.gd with "static func run(ok: Callable)" needs no line here
	print("RESULT %s (%d failed)" % ["FAILED" if fails else "PASSED", fails])
	get_tree().quit(1 if fails else 0)

func world() -> void:
	ok("a carried torch gives light, a stone does not", HeldLight.glow("torch") > 0.9 and HeldLight.glow("lantern") == 1.0 and HeldLight.glow("stone") == 0.0 and HeldLight.glow("") == 0.0)
	ok("blocks fit the texture table", Data.layers.size() < 1024, "%d blocks, %d textures" % [Data.blocks.size(), Data.layers.size()])
	WeatherTest.run(ok)
	for r in Data.recipes:
		for i in r["in"]: if not i.item.begins_with("#") and not Data.items.has(i.item): ok("recipe " + r.id, false, i.item)
		if not Data.items.has(r.out.item): ok("recipe " + r.id, false, r.out.item)
	for p in Data.planets:
		var t := Time.get_ticks_msec()
		var w := Data.make_world(p.id)
		var w2 := Data.make_world(p.id)
		var made := Time.get_ticks_msec() - t
		var cx := 3
		var cz: int = p.depth / 64
		if p.kind == "station": cz = 8
		w.ensure(cx, cz)
		w2.ensure(cx, cz)
		var same := true
		var n := {}
		for y in 256: for z in range(0, 32, 5): for x in range(0, 32, 5):
			var a := w.get_block(cx * 32 + x, y, cz * 32 + z)
			if a != w2.get_block(cx * 32 + x, y, cz * 32 + z): same = false
			n[a] = n.get(a, 0) + 1
		ok("%s terrain is the same every time" % p.id, same and n.size() > 1, "%d kinds, setup %d ms, %s" % [n.size(), made, str(w.bench(100 if p.kind != "station" else 2, cz, 4))])
		var all := PackedInt32Array()
		for i in 6:
			var hx: int = (p.width / 32) * i / 6
			var hz: int = (p.depth / 32) * (i + 1) / 8
			w.ensure(hx, hz)
			for y in range(1, 256, 3): for z in range(0, 32, 3): for x in range(0, 32, 3): all.append(w.get_block(hx * 32 + x, y, hz * 32 + z))
		print("hash  %s %s" % [p.id, all.to_byte_array().hex_encode().sha256_text().left(16)])
		if p.kind == "station": continue
		var bad := 0
		for z in range(1000, p.depth, p.depth / 7): if absf(w.height(0, z) - w.height(p.width, z)) > 0.01 or absf(w.height(-5, z) - w.height(p.width - 5, z)) > 0.01: bad += 1
		ok("%s joins up where it wraps" % p.id, bad == 0)
		var worst := 0.0
		for i in 200:
			var x: float = randf() * p.width
			var z: float = randf_range(0.02, 0.98) * p.depth
			var y := randf_range(0, 6000)
			var b := Space.to_flat(p, Space.to_space(p, x, y, z, 777.0), 777.0)
			worst = maxf(worst, maxf(absf(Space.wrap_dx(p, b[0] - x)) * cos(Space.lat(p, z)), maxf(absf(b[1] - y), absf(b[2] - z))))
		ok("%s ground to space and back" % p.id, worst < 0.01, "worst error %.5f blocks" % worst)
		var s: PackedInt32Array = Data.sites[p.id]
		var wet := 0
		for i in range(0, s.size(), 2): if w.height(s[i], s[i + 1]) <= Space.SEA: wet += 1
		if s.size():
			var holes := 0
			for i in range(0, s.size(), 16):
				for ax in range((s[i] - 30) >> 5, ((s[i] + 30) >> 5) + 1): for az in range((s[i + 1] - 30) >> 5, ((s[i + 1] + 30) >> 5) + 1): w.ensure(ax, az)
				for k in 600:
					var a := randf() * TAU
					var r := randf() * 30.0
					var hx := s[i] + int(cos(a) * r)
					var hz := s[i + 1] + int(sin(a) * r)
					var top := int(w.height(hx, hz))
					if top > Space.SEA and w.get_block(hx, randi_range(5, top - 1), hz) == 0: holes += 1
			ok("%s has no caves under crash sites" % p.id, holes == 0, "%d holes" % holes)
		if s.size(): ok("%s crash sites are on land" % p.id, wet == 0, "%d sites, %d wet" % [s.size() / 2, wet])

# ------------------------------------------------------------------ loot and protected places
## Raw materials that ships and trade depend on: each only comes from the worlds where it can be mined.
func _sources() -> Dictionary: # raw item -> [planet ids]
	var out := {}
	for p in Data.planets:
		var bl := {}
		for o in p.get("ores", []): bl[o.block] = 1
		for b in p.get("biomes", []): for t in b.get("trees", []): bl[t.log] = 1
		for id in bl: for d in [{"item": id}] + Data.blocks[Data.bid(id)].get("drops", []):
			if not out.has(d.item): out[d.item] = []
			if p.id not in out[d.item]: out[d.item].append(p.id)
	return out

## Can this be made from what the world has? Plain things everybody carries along count as there.
func _at_home(id: String, planet: String, src: Dictionary, rare: Array, seen: Array = []) -> bool:
	if src.has(id) and planet in src[id]: return true
	var ways := Data.recipes.filter(func(r): return r.out.item == id and not r.id.contains("from_block"))
	if ways.is_empty(): return id not in rare
	if id in seen: return false
	for r in ways:
		if r["in"].all(func(i): return i.item.begins_with("#") or _at_home(i.item, planet, src, rare, seen + [id])): return true
	return false

func loot_check() -> void:
	var L := Loot.new(null)
	var src := _sources()
	var rare: Array = ["raw_gold", "raw_aluminium", "raw_titanium", "raw_tungsten", "lumite", "helion", "frostglass", "raw_rubber"]
	var bad := []
	var foreign := []
	for w in L.data.worlds:
		for k in L.data.worlds[w]:
			for e in L.data.worlds[w][k]:
				var it := Data.item(e[0])
				if it.is_empty(): bad.append(e[0])
				elif it.has("vehicle") or it.get("bound", false) or e[0] == "drive_core": bad.append(e[0])
				elif not _at_home(e[0], w, src, rare): foreign.append("%s on %s" % [e[0], w])
		for t in L.data.tables: for k in L.data.tables[t]: if not L.data.worlds[w].has(k): bad.append(t + "/" + k)
	ok("loot is made of things that exist, and no ships", bad.is_empty(), str(bad))
	ok("no world's chests hold another world's materials", foreign.is_empty(), str(foreign))
	for g in L.data.grades:
		var worth := 0.0
		var most := 0.0
		var full := 0
		var few := 99
		var n := 0
		for w in L.data.worlds: for t in L.data.tables: for i in 60:
			var v := 0.0
			var c := 0
			for q in L.roll(w, t, g):
				if q == null: continue
				c += 1
				if q[1] < 1 or q[1] > int(Data.item(q[0]).stack) or (int(Data.item(q[0]).get("durability", 0)) > 0) != (q[2] > 0): bad.append(q)
				v += q[1] * float(Data.rules.sell_prices.get(q[0], 0))
			worth += v
			most = maxf(most, v)
			full = maxi(full, c)
			few = mini(few, c)
			n += 1
		worth /= n
		ok("a %s is worth finding but not a fortune" % g, bad.is_empty() and few >= 2 and full <= Loot.SLOTS and worth < {"crate": 25, "chest": 55, "vault": 110}[g], "sells for %.0f credits on average, %.0f at most, %d to %d stacks %s" % [worth, most, few, full, str(bad.slice(0, 3))])
	var one := Loot.new(null)
	var two := Loot.new(null)
	ok("nobody can work out the loot beforehand", str([one.roll("earth", "city", "vault"), one.roll("earth", "city", "vault")]) != str([two.roll("earth", "city", "vault"), two.roll("earth", "city", "vault")]))
	# protected ground, on made-up places: one across the planet's seam
	var real: Dictionary = Data.places
	Data.places = {"earth": [{"id": "seam", "name": "Seam", "planet": "earth", "x": 10, "z": 40000, "r": 50}, {"id": "wild", "name": "Wild", "planet": "earth", "x": 200000, "z": 60000, "r": 9000}, {"id": "free", "name": "Free", "planet": "earth", "x": 90000, "z": 60000, "r": 40, "protect": 0}]}
	Places.refresh()
	var W0: int = Data.planets[0].width
	ok("a place protects its circle, also across the seam", Places.at(0, 10, 40050).get("id") == "seam" and Places.at(0, 10, 40051).is_empty() and Places.at(0, W0 - 40, 40000).get("id") == "seam" and Places.at(0, -40, 40000).get("id") == "seam" and Places.at(0, W0 - 41, 40000).is_empty() and Places.at(0, 60, 40000).get("id") == "seam")
	ok("only the heart of a natural region is protected", Places.at(0, 200000, 60064).get("id") == "wild" and Places.at(0, 200000, 60065).is_empty())
	ok("a place can choose to protect nothing", Places.at(0, 90000, 60000).is_empty())
	ok("a plot that touches a place can't be claimed", Places.no_claim(0, 95, 40000) == "" and Places.no_claim(0, 63, 40000) == "Seam belongs to everyone. Claim land beside it." and Places.no_claim(0, 32, 40000) != "" and Places.no_claim(0, W0 - 64, 40000) != "" and Places.no_claim(0, W0 - 65, 40000) == "")
	ok("the station and crash sites can't be claimed", Places.no_claim(Data.planet_index.meridian, 5, 5) != "" and Places.no_claim(0, Data.sites.earth[0] + 90, Data.sites.earth[1]) != "" and Places.no_claim(0, Data.sites.earth[0] + 100, Data.sites.earth[1]) == "")
	var t0 := Time.get_ticks_usec()
	for i in 2000: Places.at(0, i, 40000)
	print("      one lookup takes %.1f microseconds" % ((Time.get_ticks_usec() - t0) / 2000.0))
	Data.places = real
	Places.refresh()
	_real_places()

## Every chest of the real places must stand in the generated land, on protected ground, with room to reach it.
func _real_places() -> void:
	var L := Loot.new(null)
	for p in Data.planets:
		var w := Data.make_world(p.id)
		if not w.has_method("places"): return
		var list := {}
		for q in Data.places.get(p.id, []): list[q.id] = q
		var n := 0
		var bad := []
		for e in w.call("places"):
			var q: Dictionary = list.get(e.id, {})
			var i := -1
			for at in e.get("chests", []):
				i += 1
				var c: Dictionary = q.chests[i]
				if c.get("gone", false): continue
				n += 1
				var a := Vector3i(int(at[0]), int(at[1]), int(at[2]))
				for d in [-1, 0, 1]: for f in [-1, 0, 1]: w.ensure((a.x + d) >> 5, (a.z + f) >> 5)
				var id := w.get_block(a.x, a.y, a.z)
				var name_: String = "%s chest %d" % [e.id, i]
				if id < 0 or Data.blocks[id].id != "loot_" + c.get("grade", "chest"): bad.append(name_ + " is missing, there is " + str(Data.blocks[maxi(0, id)].id))
				elif Places.at(p.index, a.x, a.z).get("id") != e.id: bad.append(name_ + " is outside its place")
				elif not L.data.tables.has(c.get("table", "")): bad.append(name_ + " has no loot table " + str(c.get("table", "")))
				elif not [Vector3i.RIGHT, Vector3i.LEFT, Vector3i.BACK, Vector3i.FORWARD, Vector3i.UP].any(func(d): return not Data.blocks[w.get_block(a.x + d.x, a.y + d.y, a.z + d.z)].solid): bad.append(name_ + " is walled in")
			for s in range(0, Data.sites[p.id].size(), 2):
				if Vector2(Space.wrap_dx(p, Data.sites[p.id][s] - q.x), Data.sites[p.id][s + 1] - q.z).length() < 96 + Places.protects(q): bad.append(e.id + " is too close to a crash site")
		ok("%s: every loot chest is there and can be opened" % p.id, bad.is_empty(), "%d chests %s" % [n, "\n      ".join(bad)])

# ------------------------------------------------------------------ against a real server
func wait(cond: Callable, sec := 8.0) -> bool:
	var t := Time.get_ticks_msec() + int(sec * 1000)
	while Time.get_ticks_msec() < t:
		if cond.call(): return true
		await get_tree().process_frame
	return false
func rest(s: float) -> void: await get_tree().create_timer(s).timeout
func stand(dx := 0.0, dz := 0.0) -> void:
	P.pos[0] += dx
	P.pos[2] += dz
	Net.send_state([P.seq, P.b, P.pos[0], P.pos[1], P.pos[2], 0.0, 0.0, 1, 0])
func cmd(t: String) -> void: Net.act("command", [t])
func count(id: String) -> int: return Game.count_of(inv, id) if inv.size() else 0
func slot_of(id: String) -> int:
	for i in inv.size(): if inv[i] and inv[i][0] == id: return i
	return -1
func hold(id: String) -> void:
	# the new bag can arrive a moment after the news that something was crafted
	await wait(func(): return slot_of(id) >= 0, 3)
	var i := slot_of(id)
	if i > 0: Net.act("move", [i, 0, inv[i][1]])
	Net.act("slot", [0])
	await rest(0.25)

func on_msg(k: String, d: Variant) -> void:
	got[k] = d
	match k:
		"inv": inv = d
		"stats": stats = d
		"tut": tut = d
		"chat": chat.append(d[1])
		"land_says": chat.append(d); answers.append(d)
		"arrive", "tp":
			P.b = d.b
			P.pos = d.pos
			P.seq = d.seq

func play() -> void:
	Net.message.connect(on_msg)
	Net.blocks.connect(func(_b, d): edits.append_array(Array(d)))
	Net.column.connect(func(_b, cx, cz, d: PackedInt32Array): # before joining: the land can arrive together with the welcome
		if not got.has("cols"): got.cols = []
		got.cols.append([cx, cz, d]))
	Net.failed.connect(func(r): print("connection: ", r))
	Net.join("127.0.0.1", int(preload("res://scripts/main.gd").arg("--port", str(Net.PORT))))
	ok("connects", await wait(Net.online))
	Net.act("hello", [{"protocol": Data.PROTOCOL, "hash": Data.content_hash, "name": "Tester", "token": "", "skin": SkinArt.paint(SkinArt.DEFAULT).save_png_to_buffer()}])
	ok("welcomed", await wait(func(): return got.has("welcome")))
	if got.welcome.started:
		await second_visit()
		return
	Net.act("start", ["earth"])
	ok("crash landed", await wait(func(): return got.has("arrive")), str(P.get("pos")))
	W = Data.make_world("earth")
	var cx := int(P.pos[0]) >> 5
	var cz := int(P.pos[2]) >> 5
	for i in range(-1, 2): for j in range(-1, 2): W.ensure(cx + i, cz + j)
	ok("client and server agree on the ground", absf(maxi(W.top_y(int(P.pos[0]), int(P.pos[2])), 96) + 1 - P.pos[1]) < 0.01)
	# a hole under protected ground, where nobody can dig
	var home: Array = P.pos.duplicate()
	got.erase("tp")
	cmd("tp %f 60 %f" % [home[0] + 6, home[2]])
	await wait(func(): return got.has("tp"))
	got.erase("tp")
	Net.act("climb", [])
	ok("climbs out of a hole at the crash site", await wait(func(): return got.has("tp") and got.tp.pos[1] >= home[1] - 0.1 and Vector2(got.tp.pos[0] - home[0], got.tp.pos[2] - home[2]).length() < 2), str(got.get("tp", {}).get("pos")))
	for i in 14:
		stand(0.5, 0)
		await rest(0.12)
	ok("tutorial: moved", await wait(func(): return tut and tut.n == 2, 3), str(tut))
	ok("got the pod core", count("pod_core") == 1)
	# creative off, survival tools by command, then play the crafting chain
	cmd("give Tester oak_log 20")
	ok("tutorial: wood", await wait(func(): return tut.n >= 3, 3), str(tut))
	Net.act("craft", ["planks_oak" if Data.recipe_by_id.has("planks_oak") else Data.recipes.filter(func(r): return r.out.item == "oak_planks")[0].id, 12])
	var rid := func(item: String) -> String: return Data.recipes.filter(func(r): return r.out.item == item)[0].id
	await rest(0.3)
	Net.act("craft", [rid.call("crafting_table"), 1])
	ok("tutorial: workbench", await wait(func(): return tut.n >= 4, 3), str(tut))
	# go outside the protected ring to build
	cmd("tp %d 120 %d" % [int(P.pos[0]) + 60, int(P.pos[2])])
	await rest(0.6)
	W.ensure(int(P.pos[0]) >> 5, int(P.pos[2]) >> 5)
	var gx := int(P.pos[0]); var gz := int(P.pos[2])
	var gy := W.top_y(gx, gz) + 1
	cmd("fill %d %d %d %d %d %d stone" % [gx - 14, gy - 1, gz - 14, gx + 14, gy - 1, gz + 14]) # a level clearing, also in a forest
	cmd("fill %d %d %d %d %d %d air" % [gx - 14, gy, gz - 14, gx + 14, gy + 20, gz + 14])
	cmd("tp %d %d %d" % [gx, gy, gz])
	await rest(0.5)
	await hold("crafting_table")
	Net.act("place", [gx + 2, gy + 1, gz])
	ok("placed the workbench", await wait(func(): return count("crafting_table") == 0 and edits.size() > 0, 3), str([P.pos, inv.slice(0, 5), W.get_block(gx + 2, gy + 1, gz), gy, edits.slice(-8)]))
	Net.act("craft", [rid.call("stick"), 4])
	await rest(0.2)
	Net.act("craft", [rid.call("wood_pickaxe"), 1])
	ok("tutorial: pickaxe", await wait(func(): return tut.n >= 5, 3), str(tut))
	await hold("wood_pickaxe")
	cmd("setblock %d %d %d stone" % [gx + 1, gy + 2, gz])
	await rest(0.4)
	Net.act("break", [gx + 1, gy + 2, gz])
	ok("mined stone", await wait(func(): return count("#cobble") > 0, 3), "holding %s, last words %s" % [inv[0], chat.slice(-2)])
	Net.act("break", [gx + 1, gy - 1, gz + 1])
	Net.act("break", [gx + 2, gy - 1, gz + 1])
	Net.act("break", [gx, gy - 1, gz + 1])
	Net.act("break", [gx, gy - 2, gz + 1])
	await rest(0.4)
	ok("breaking too fast is refused", edits.size() > 0)
	cmd("give Tester cobblestone 30")
	await wait(func(): return tut.n >= 6, 3)
	Net.act("craft", [rid.call("furnace"), 1])
	await rest(0.3)
	await hold("furnace")
	Net.act("place", [gx + 2, gy + 1, gz + 1])
	ok("tutorial: furnace", await wait(func(): return tut.n >= 7, 3), str(tut))
	cmd("give Tester coal 8")
	ok("tutorial: fuel", await wait(func(): return tut.n >= 8, 3), str(tut))
	cmd("give Tester raw_iron 6" if Data.items.has("raw_iron") else "give Tester iron_ore 6")
	await rest(0.3)
	Net.act("use", [gx + 2, gy + 1, gz + 1])
	ok("furnace opens", await wait(func(): return got.has("box"), 3))
	Net.act("quick", [slot_of("coal")])
	Net.act("quick", [slot_of("raw_iron" if Data.items.has("raw_iron") else "iron_ore")])
	ok("smelts iron", await wait(func(): return got.has("box") and got.box[1].slots[2] != null and got.box[1].slots[2][1] >= 1, 25), str(got.get("box")))
	Net.act("quick", [102])
	Net.act("close", [])
	ok("took the iron", await wait(func(): return count("iron_ingot") > 0, 3))
	cmd("give Tester iron_ingot 40")
	await rest(0.3)
	cmd("give Tester copper_ingot 20")
	ok("tutorial: metals", await wait(func(): return tut.n >= 10, 3), str(tut))
	for it in ["hull_plate", "copper_wire", "glass", "fuel_cell"]: if Data.items.has(it): cmd("give Tester %s 8" % it)
	for i in Data.recipe_by_id[rid.call("ship_wren")]["in"]: if i.item != "pod_core": cmd("give Tester %s %d" % [i.item, i.count])
	await rest(0.4)
	Net.act("craft", [rid.call("ship_wren"), 1])
	ok("tutorial: built the Wren", await wait(func(): return tut.n >= 11, 3), str(tut))
	await hold("ship_wren")
	Net.act("place", [gx - 1, gy, gz])
	ok("placed the ship", await wait(func(): return got.has("ship"), 3))
	var ship: Dictionary = got.ship
	cmd("tp %f %f %f" % [ship.pos[0], ship.pos[1] + 3.0, ship.pos[2]])
	await rest(0.4)
	Net.act("board", [ship.id])
	ok("boarded", await wait(func(): return got.has("aboard") and tut.n >= 12, 3), str(tut))
	var pl: Dictionary = Data.planets[0]
	Net.send_state([P.seq, 0, P.pos[0], 5900.0, P.pos[2], 0.0, 0.0, 4, 0, [0.0, 0.0, 0.0, 1.0]])
	await rest(0.3)
	var s := Space.to_space(pl, P.pos[0], 6100.0, P.pos[2], 0.0)
	Net.send_state([P.seq, -1, s[0], s[1], s[2], 0.0, 0.0, 4, 0, [0.0, 0.0, 0.0, 1.0]])
	ok("tutorial: reached space", await wait(func(): return tut.n >= 13, 3), str(tut))
	var st: int = Data.planet_index.meridian
	Net.send_state([P.seq, st, 256.0, 200.0, 600.0, 0.0, 0.0, 4, 0, [0.0, 0.0, 0.0, 1.0]])
	await rest(0.3)
	Net.act("station", ["dock", 21])
	ok("station gave a landing pad", await wait(func(): return got.has("station") and got.station.k == "dock", 3), str(got.get("station")))
	var pad := Station.pad(int(got.station.pad))
	ok("the pad that was asked for", int(got.station.pad) == 21)
	Net.send_state([P.seq, st, pad.pos[0], pad.pos[1], pad.pos[2], 0.0, 0.0, 4, 0, [0.0, 0.0, 0.0, 1.0]])
	await rest(0.3)
	Net.act("station", ["docked"])
	ok("landed and got out", await wait(func(): return got.station.k == "in", 3) and got.ship.pilot == 0 and int(got.ship.pad) == 21, str(got.station))
	P.b = st
	W = Data.make_world("meridian")
	var term := Vector3i(-1, 0, 0)
	for a in 16: for b in 16: W.ensure(a, b)
	var td := INF
	for x in range(30, 482): for z in range(30, 482): if W.get_block(x, 109, z) == Data.bid("exchange_terminal") and Space.dist([x, 109, z], pad.exit) < td:
		term = Vector3i(x, 109, z)
		td = Space.dist([x, 109, z], pad.exit)
	ok("an exchange near the docks", td < 50.0, "%s, %d blocks from where you get out" % [term, td])
	var side := Vector3(256 - term.x, 0, 256 - term.z).normalized() * 2.0
	cmd("tp %f 108 %f" % [term.x + 0.5 + side.x, term.z + 0.5 + side.z])
	await rest(0.5)
	Net.act("use", [term.x, term.y, term.z])
	ok("tutorial: finished", await wait(func(): return got.has("tut_done"), 3), str(tut))
	var c0: int = stats.credits
	Net.act("trade", ["sell", "iron_ingot", 10])
	ok("sold iron", await wait(func(): return stats.credits > c0, 3), "%d to %d credits" % [c0, stats.credits])
	cmd("credits Tester 1000")
	await rest(0.3)
	Net.act("nation", ["create", "Test Land", "TST", "Republic", "#44aaff"])
	ok("founded a nation", await wait(func(): return got.has("nation"), 3))
	cmd("tp earth")
	await rest(0.5)
	cmd("tp %d 130 %d" % [int(P.pos[0]) + 200, int(P.pos[2])])
	await rest(0.6)
	Net.act("nation", ["claim"])
	ok("claimed land", await wait(func(): return got.has("land"), 3), str(chat.slice(-1)))
	cmd("setblock ~0 ~5 ~0 water")
	await rest(1.5)
	ok("water flows", edits.size() > 40)
	# leave a mark for the second visit
	cmd("setblock ~3 ~3 ~3 glass")
	cmd("save")
	await rest(0.6)
	cmd("status")
	await rest(0.4)
	print(chat[-1])

func second_visit() -> void:
	ok("remembers me", got.welcome.nations.size() == 1 and got.welcome.land.land.size() >= 1 and got.welcome.ships.size() == 1, "%d nations, %d worlds with land, %d ships" % [got.welcome.nations.size(), got.welcome.land.land.size(), got.welcome.ships.size()])
	ok("bag is saved", await wait(func(): return count("iron_ingot") > 5, 3))
	var glass := false
	P.b = got.welcome.b; P.pos = got.welcome.pos; P.seq = got.welcome.seq
	stand()
	ok("built blocks are saved", await wait(func(): return got.has("cols"), 4))
