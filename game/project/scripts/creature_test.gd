class_name CreatureTest
## The rules of server/part_creatures.gd on a real server without a network: `-- --selftest creatures --data <empty folder>`.
## A stone floor in the sky, players who are only numbers, and time that runs as fast as the computer can.

const Y := 150
class Quiet: ## the real server, but it writes down what it would send
	extends "res://scripts/server/server.gd"
	var sent := []
	func send(p: Dictionary, k: String, d: Variant = null) -> void: sent.append([p.peer, k, d])
	func send_to(peers: Variant, k: String, d: Variant = null) -> void: for q in peers: if players.has(q): send(players[q], k, d)
	func broadcast(k: String, d: Variant) -> void: sent.append([0, k, d])

var s: Quiet
var life: ServerPart
var w: GlobeWorld
var b := 0
var X := 0
var Z := 0
var ok: Callable
var slain := []

static func run(host: Node, check: Callable) -> void:
	var t := CreatureTest.new()
	t.ok = check
	t._make_kinds()
	t.s = Quiet.new()
	host.add_child(t.s)
	t.s.set_process(false)
	t.life = t.s.part("creatures")
	seed(7)
	t._roster()
	t._floor()
	t._all()
	t._raiders()
	t._below()
	t._sea()
	t.s.closing = true
	t.s.queue_free()

func _make_kinds() -> void: # made up here, so the test doesn't change when somebody tunes a real one
	for k in [
		{"id": "t_hunter", "temper": "hunter", "group": "night", "size": [0.8, 1.0, 1.6], "attacks": [{"do": "bite", "hit": 3}], "drops": [{"item": "stone", "count": 2}]},
		{"id": "t_jumper", "temper": "hunter", "group": "night", "size": [0.8, 1.0, 1.6], "attacks": [{"do": "lunge", "hit": 4}]},
		{"id": "t_ram", "temper": "hunter", "group": "night", "size": [1.2, 1.5, 2.0], "health": 40, "attacks": [{"do": "charge", "hit": 5}]},
		{"id": "t_giant", "temper": "hunter", "group": "deep", "size": [2.4, 3.0, 2.4], "health": 100, "huge": true, "attacks": [{"do": "slam", "hit": 6}], "drops": [{"item": "stone", "count": 1}]},
		{"id": "t_proud", "temper": "proud", "group": "herd", "size": [1.0, 1.2, 1.8]},
		{"id": "t_calm", "temper": "calm", "group": "herd", "size": [1.0, 1.2, 1.8]},
		{"id": "t_shy", "group": "herd", "size": [0.8, 1.2, 1.4]}]:
		var d := {"name": k.id, "planet": "earth", "biomes": [], "color": "#777777", "body": "quadruped", "speed": 3.0, "run": 4.6, "health": 12, "habitat": "land", "sight": 20}
		d.merge(k, true)
		Creatures.ready(d)
		Data.animals.append(d)
		Data.animal_by_id[d.id] = d

func _floor() -> void:
	b = Data.planet_index.earth
	w = s.world(b)
	X = 40000
	while true: # far from every crash site, place and claim
		Z = 60000
		var free := true
		for dx in range(-72, 73, 8): for dz in range(-72, 73, 8): free = free and Creatures.wild(b, X + dx, Z + dz)
		if free: break
		X += 200
	for x in range(-48, 49): for z in range(-48, 49):
		w.ensure((X + x) >> 5, (Z + z) >> 5)
		for y in 3: w.set_block(X + x, Y + 1 + y, Z + z, 0)
		w.set_block(X + x, Y, Z + z, Data.bid("stone"))

func man(i: int, dx := 0.0, dz := 0.0) -> Dictionary:
	var p: Dictionary = s.fresh_player()
	p.merge({"peer": i, "id": "p%d" % i, "name": "P%d" % i, "ready": true, "started": true, "tut": -1, "played": 9999.0, "b": b, "pos": [X + dx, Y + 1.0, Z + dz], "spawn": {"b": b, "pos": [X + dx, Y + 1.0, Z + dz]}}, true)
	s.players[i] = p
	return p
func put(kind: String, dx: float, dz: float, o := {}) -> int: return life.spawn(kind, b, [float(X + dx), Y + 1.0, float(Z + dz)], o)
func wild(kind: String, dx: float, dz: float) -> int: return life._add(b, Data.animals.find(Data.animal_by_id[kind]), X + dx, Y + 1.0, Z + dz)
func put_wild(i: int) -> int: return wild("t_hunter", 5.0 * cos(i * 1.2), 5.0 * sin(i * 1.2))
func beast(id: int) -> Dictionary: return s.beasts[b].get(id, {})
func far(id: int, p: Dictionary) -> float: return Vector2(beast(id).x - p.pos[0], beast(id).z - p.pos[2]).length()
func count(p: Dictionary, item: String) -> int: return p.inv.reduce(func(n, q): return n + (q[1] if q and q[0] == item else 0), 0)
func told(kind: String) -> Array: return s.sent.filter(func(e): return e[1] == kind)
## Runs seconds, or until something is true. Returns whether it became true.
func run_(sec: float, until := Callable(), each := Callable()) -> bool:
	for i in int(sec * 5):
		s.ticks += 1
		s.time += 0.2
		for k in 2: life.combat.frame(0.1)
		s.part("creatures").herd(b, 0.2)
		life.step(0.2)
		if each.is_valid(): each.call()
		if until.is_valid() and until.call(): return true
	return false
func clean() -> void:
	s.players.clear()
	s.beasts[b].clear()
	life.peace.clear()
	s.sent.clear()
	life.clock += 1000.0
func hurt_of(p: Dictionary) -> int: return s.sent.filter(func(e): return e[0] == p.peer and e[1] == "hurt").size()

func _all() -> void:
	var before := s.changes
	life.set_mode("off") # nothing comes by itself while single ones are looked at
	life.mode = "normal"
	life.table = {}
	# --- hunting
	var p := man(1)
	var id := wild("t_hunter", 12, 0)
	ok.call("a hunter comes for somebody it sees", run_(8, func(): return far(id, p) < 2.5) and beast(id).mood != "roam")
	ok.call("it warns before it bites", run_(6, func(): return hurt_of(p) > 0) and told("beast_does").size() >= 1 and p.hp < 20.0, "%d warnings, health %.1f" % [told("beast_does").size(), p.hp])
	var hp: float = p.hp
	p.mode = "creative"
	run_(6)
	ok.call("whoever is in creative mode is left alone", p.hp == hp and beast(id).mood != "hunt", str(beast(id).get("mood")))
	clean()
	for r in [["in the tutorial", {"tut": 2}], ["in a craft", {"veh": "x"}]]:
		p = man(1)
		p.merge(r[1], true)
		id = wild("t_hunter", 6, 0)
		run_(8)
		ok.call("nobody is hunted " + r[0], p.hp == 20.0)
		clean()
	p = man(1)
	life.joined(p)
	id = wild("t_hunter", 6, 0)
	run_(12)
	ok.call("nobody is hunted right after joining", p.hp == 20.0)
	ok.call("but later they are", run_(20, func(): return p.hp < 20.0))
	clean()
	# --- safe ground
	p = man(1)
	for x in 2: for z in 2: s.nations.plots.take(b, Plots.num(b, X + x * 8, Z + z * 8), "p:x")
	id = wild("t_hunter", 40, 40)
	run_(3)
	beast(id).merge({"x": X + 34.0, "z": Z + 34.0}, true)
	var inside := [0]
	run_(25, Callable(), func(): if beast(id) and s.nations.claimed(b, int(beast(id).x), int(beast(id).z)): inside[0] += 1)
	ok.call("claimed land is safe and hunters stay outside", p.hp == 20.0 and inside[0] == 0, "%d times inside" % inside[0])
	s.nations.plots.news(-1, {"land": {}, "odd": []})
	clean()
	# --- walls
	p = man(1)
	for x in range(-2, 3): for z in range(-2, 3): for y in range(1, 4): if maxi(absi(x), absi(z)) == 2 or y == 3: w.set_block(X + x, Y + y, Z + z, Data.bid("stone"))
	id = wild("t_hunter", 8, 0)
	beast(id).merge({"mood": "hunt", "who": 1, "since": life.clock, "seen": life.clock}, true)
	run_(25)
	p.pos[0] += 1.0 # right behind the wall
	run_(25)
	ok.call("a closed house keeps everything out", p.hp == 20.0 and beast(id).get("mood", "roam") != "hunt", str(beast(id).get("mood")))
	var gone := 0
	for x in range(-2, 3): for z in range(-2, 3): for y in range(1, 4): if maxi(absi(x), absi(z)) == 2 or y == 3: gone += 1 if w.get_block(X + x, Y + y, Z + z) == 0 else 0
	ok.call("and it still stands", gone == 0 and s.changes == before)
	for x in range(-2, 3): for z in range(-2, 3): for y in range(1, 4): w.set_block(X + x, Y + y, Z + z, 0)
	clean()
	# --- attacks
	p = man(1)
	id = put("t_jumper", 6, 0, {"target": 1})
	run_(6, func(): return told("beast_goes").size() > 0)
	p.pos[2] += 5.0
	run_(0.8)
	ok.call("a jump misses whoever steps aside", told("beast_goes").size() == 1 and p.hp == 20.0)
	ok.call("and hits whoever stands still", run_(12, func(): return p.hp < 20.0))
	clean()
	p = man(1)
	for z in range(-6, 7): for y in 3: w.set_block(X - 3, Y + 1 + y, Z + z, Data.bid("stone"))
	id = put("t_ram", 9, 0, {"target": 1})
	run_(6, func(): return told("beast_goes").size() > 0)
	p.pos[2] += 5.0
	ok.call("a charge into a wall leaves it dazed", run_(3, func(): return beast(id).mood == "daze") and p.hp == 20.0, str(beast(id).mood))
	hp = beast(id).hp
	life.harm(b, id, 4.0, p)
	ok.call("and it takes more damage then", is_equal_approx(hp - beast(id).hp, 6.0))
	for z in range(-6, 7): for y in 3: w.set_block(X - 3, Y + 1 + y, Z + z, 0)
	clean()
	p = man(1)
	id = put("t_giant", 3, 0, {"target": 1})
	run_(6, func(): return beast(id).mood == "wind")
	p.pos[1] += 1.1
	run_(1.2)
	p.pos[1] -= 1.1
	ok.call("a jump clears a slam", p.hp == 20.0 and beast(id).mood == "rest", "%s %.1f" % [beast(id).mood, p.hp])
	ok.call("a huge one has a bar on the screen", told("boss").size() > 0)
	clean()
	p = man(1)
	for i in 6: put("t_hunter", 5 + i % 3, i - 3, {"target": 1})
	var most := [0]
	run_(6, Callable(), func():
		p.hp = 20.0
		most[0] = maxi(most[0], s.beasts[b].values().filter(func(a): return a.mood == "wind").size()))
	ok.call("no more than two strike at the same time", most[0] == Creatures.TOGETHER, str(most[0]))
	clean()
	# --- tempers
	p = man(1)
	id = wild("t_shy", 4, 0)
	run_(5)
	ok.call("a shy one runs away", far(id, p) > 6.0 and p.hp == 20.0, "%.1f" % far(id, p))
	clean()
	p = man(1)
	id = wild("t_calm", 2.4, 0)
	run_(6)
	ok.call("a calm one does nothing", p.hp == 20.0)
	life.harm(b, id, 1.0, p)
	ok.call("until it is struck", run_(12, func(): return p.hp < 20.0))
	clean()
	p = man(1)
	id = wild("t_proud", 4, 0)
	ok.call("a proud one warns first", run_(5, func(): return beast(id).mood == "warn") and p.hp == 20.0)
	p.pos[0] -= 14.0
	run_(6)
	ok.call("and lets go of whoever leaves", p.hp == 20.0 and beast(id).mood == "roam", str(beast(id).mood))
	clean()
	# --- death and loot
	p = man(1)
	var q := man(2, 2)
	var r_ := man(3, 4)
	id = put("t_giant", 8, 0)
	life.harm(b, id, 60.0, p)
	life.harm(b, id, 30.0, q)
	var end := [false]
	beast(id).gone = func(i, by): end[0] = i == id and by == p
	ok.call("harm says what is left", is_equal_approx(life.harm(b, id, 0.0, p), 10.0))
	ok.call("and 0 at the end", life.harm(b, id, 50.0, p) == 0.0 and beast(id).is_empty() and end[0])
	ok.call("everybody who helped with a huge one gets loot, nobody else", count(p, "stone") == 1 and count(q, "stone") == 1 and count(r_, "stone") == 0)
	id = put("t_hunter", 8, 0, {"loot": false})
	life.harm(b, id, 50.0, p)
	ok.call("a creature of an arena can leave nothing", count(p, "stone") == 1)
	clean()
	# --- for other parts
	p = man(1)
	id = put("t_calm", 6, 0)
	beast(id).merge({"x": X + 6.0, "z": float(Z), "t": 99.0, "go": false}, true)
	var hit: Dictionary = life.ray(b, [X, Y + 1.6, Z], Vector3(1, 0, 0), 20.0)
	ok.call("a shot finds what is in its way", hit.get("id") == id and absf(hit.dist - 5.0) < 0.3, str(hit))
	ok.call("and nothing beside it", life.ray(b, [X, Y + 1.6, Z], Vector3(0, 0, 1), 20.0).is_empty() and life.ray(b, [X, Y + 1.6, Z], Vector3(1, 0, 0), 4.0).is_empty())
	ok.call("a blast finds who is close", life.near(b, [X + 6.0, Y + 1.0, Z], 2.0).size() == 1 and life.near(b, [X - 6.0, Y + 1.0, Z], 2.0).is_empty())
	id = put("t_hunter", 0, 5, {"home": [[X, Y, Z + 8], 6.0], "only": [77]})
	var out := [0.0]
	run_(20, Callable(), func(): out[0] = maxf(out[0], Vector2(beast(id).x - X, beast(id).z - Z - 8).length()))
	ok.call("it stays around its home and only hunts who it may", out[0] <= 6.8 and p.hp == 20.0, "%.1f" % out[0])
	life.harm(b, id, 1.0, {}, {"stun": 2.0})
	var at := [beast(id).x, beast(id).z]
	run_(1.5)
	ok.call("a stunned one stands still", beast(id).x == at[0] and beast(id).z == at[1])
	life.remove(b, id)
	ok.call("and it can be taken away", beast(id).is_empty())
	clean()
	p = man(1)
	for i in 5: put_wild(i)
	var took := [0.0]
	var last := [20.0]
	run_(10, Callable(), func():
		took[0] += maxf(0.0, last[0] - p.hp)
		p.hp = 20.0
		last[0] = 20.0)
	ok.call("a group leaves room to breathe", took[0] > 5.0 and took[0] < 36.0, "%.0f health in 10 seconds from 5 of them" % took[0])
	clean()
	# --- how many
	Data.animal_by_id.t_hunter.biomes = ["*"]
	Data.animal_by_id.t_hunter.planet = "earth"
	life.start()
	s.time = _night()
	p = man(1)
	p.pos[1] = w.top_y(X, Z) + 1.0
	var nights := [0]
	for x in range(-2, 3): for z in range(-2, 3): w.ensure((X >> 5) + x, (Z >> 5) + z)
	run_(240, Callable(), func():
		p.hp = 20.0
		nights[0] = maxi(nights[0], s.beasts[b].values().filter(func(a): return Data.animals[a.kind].group == "night").size()))
	ok.call("at night some come, but never a crowd", nights[0] > 0 and nights[0] <= life.MOST.night + 2, str(nights[0]))
	clean()
	p = man(1)
	p.pos[1] = w.top_y(X, Z) + 1.0
	life.set_mode("off")
	run_(120)
	ok.call("/enemies off means none", s.beasts[b].values().all(func(a): return Data.animals[a.kind].group == "herd"))
	life.set_mode("normal")
	var site: PackedInt32Array = Data.sites.earth
	ok.call("a crash site is safe ground", not Creatures.wild(b, site[0] + 40, site[1]) and Creatures.wild(b, X, Z))

## The real ones: is every line in the data something the game can show, and is nobody too strong?
func _roster() -> void:
	var lands := {}
	for pl in Data.planets: lands[pl.id] = pl.get("biomes", []).map(func(o): return o.id)
	var wrong := []
	var heavy := []
	for k in Data.animals: # 700 triangles, 900 with a plain form for far away, big ones that come alone 1,300 (LIMITS.md)
		if k.id.begins_with("t_"): continue
		var sh: BeastShapes = MonsterShapes.of(k).build(k)
		var far: int = sh.s.far_tris()
		var giant: bool = k.id == "blue_whale" or (k.has("glare") or k.has("colors")) and k.size.max() >= 2.8
		var most: int = 4000 if Creatures.huge(k) else 700 if far == sh.s.tris else 1300 if giant else 900
		if sh.s.tris > most or (far < sh.s.tris and far > (800 if Creatures.huge(k) else 400 if giant else 350)): heavy.append("%s %d, far %d" % [k.id, sh.s.tris, far])
	_finds(ok)
	var quick := []
	var same := []
	for k in Data.animals:
		if k.id.begins_with("t_") or not k.has("attacks"): continue
		for l in k.biomes: if l != "*" and l not in lands[k.planet]: wrong.append("%s: %s" % [k.id, l])
		for q in k.drops: if not (Data.items.has(q.item) or not Data.item(q.item).is_empty()): wrong.append("%s: %s" % [k.id, q.item])
		if k.body == "person":
			for n in 12: # hair and clothes differ from one to the next
				var man_ := Figure.new().setup(PersonBeast.look_of(k, n), k.wear, true)
				var off := Figure.new()
				off.far = true
				off.setup(PersonBeast.look_of(k, n), k.wear, true)
				if man_._i.size() / 3 > 2000 or off._i.size() / 3 > 600: heavy.append("%s %d: %d, far %d" % [k.id, n, man_._i.size() / 3, off._i.size() / 3])
			for q in k.arms + k.get("offs", []) + k.get("bag", []): if q != "" and Data.item(q).is_empty(): wrong.append("%s: %s" % [k.id, q])
			continue
		if not k.has("glare") and not k.has("colors"): continue
		if k.temper != "shy" and k.group != "herd" and k.drops.is_empty(): wrong.append("%s leaves nothing" % k.id)
		var worst := 0.0 # health a second, for somebody who just stands there
		for a in k.attacks:
			worst = maxf(worst, float(a.hit) / (float(a.wind) + float(a.rest)))
			if float(a.hit) > (7.0 if Creatures.huge(k) else 6.0) or (float(a.wind) < 0.4 and a.do != "touch"): quick.append("%s %s" % [k.id, a.do])
		if worst > 2.4: quick.append("%s %.1f a second" % [k.id, worst])
	ok.call("enemies live in landscapes that exist and leave things that exist", wrong.is_empty(), ", ".join(wrong))
	ok.call("their shapes are light", heavy.is_empty(), ", ".join(heavy))
	ok.call("no enemy hits too hard or without a warning", quick.is_empty(), ", ".join(quick))
	for pl in ["earth", "oruna", "luna", "ashka", "mirel"]: if Data.animals.filter(func(k): return k.get("planet") == pl and Creatures.enemy(k)).size() < 2: same.append(pl)
	ok.call("every world has enemies of its own", same.is_empty(), ", ".join(same))

## Aeris is peaceful above its clouds, and raiders come in the land below them.
func _below() -> void:
	clean()
	var home := [b, w, X]
	b = Data.planet_index.aeris
	w = s.world(b)
	var pl: Dictionary = Data.planets[b]
	for i in range(-2, 3): for j in range(-2, 3): w.ensure((42016 >> 5) + i, (41860 >> 5) + j)
	var p := man(1)
	p.pos = [42016.5, w.height_at(42016, 41860, 40.0) + 1.0, 41860.5]
	ok.call("no raiders above the clouds of Aeris, many below", Creatures.danger(pl, 200.0)[0] == 0.0 and Creatures.danger(pl, p.pos[1])[0] > Creatures.DANGER.ashka[0], "%s below at %.0f" % [Creatures.danger(pl, p.pos[1]), p.pos[1]])
	var came := false
	for i in 80:
		var at := Vector2.from_angle(i * 2.4) * (20.0 + i * 0.3)
		came = life.put(b, "raid", p.pos[0] + at.x, p.pos[1], p.pos[2] + at.y, w, pl, p)
		if came: break
	var all: Array = s.beasts[b].values()
	ok.call("they stand on the lower land", came and all.all(func(a): return Data.animals[a.kind].get("kin") == "raider" and Space.sunk(pl, a.y)), "%s" % [all.map(func(a): return [Data.animals[a.kind].id, int(a.y)])])
	clean()
	b = home[0]
	w = home[1]
	X = home[2]

## The ones with a person's body: they fight with their heads.
func _raiders() -> void:
	clean()
	X = X - 10 # inside the stone floor
	var p := man(1)
	var id := put("raider_gunner", 0, 9, {"target": 1})
	var least := [99.0]
	var way := [0.0]
	var was := [beast(id).x, beast(id).z]
	run_(20, Callable(), func():
		p.hp = 20.0
		least[0] = minf(least[0], far(id, p))
		way[0] += Vector2(beast(id).x - was[0], beast(id).z - was[1]).length()
		was = [beast(id).x, beast(id).z])
	ok.call("a gunner keeps away and doesn't stand still", least[0] > 3.5 and way[0] > 12.0, "%.1f, went %.0f" % [least[0], way[0]])
	ok.call("and shoots", not told("shot").is_empty() or not told("shots").is_empty(), str(s.sent.map(func(e): return e[1]).reduce(func(d, q): d[q] = 1; return d, {})))
	ok.call("the screen hears what it holds", range(3).any(func(_i):
		s.ticks += 1
		var h: Array = s._animals_for(PackedFloat64Array([1, b, beast(id).x, beast(id).z, Data.planets[b].width, 0]))
		return not h.is_empty() and Report.beasts(GlobeWorld.share_near(h[0][1], h[0][2], h[0][3], Report.BEAST, h[0][4], 90.0, s.ticks)[0]).any(func(e): return e[0] == id and e.size() == 12 and e[8] == beast(id).held)))
	for z in range(4, 6): for x in range(-1, 2): for y in 3: w.set_block(X + x + 3, Y + 1 + y, Z + z, Data.bid("stone"))
	beast(id).x = X + 5.5; beast(id).z = Z + 3.0
	life.harm(b, id, 13.0, p)
	var hid := run_(4, func():
		var a := beast(id)
		return not life._clear(b, a, life._kind(a), p, life._to(Data.planets[b], a, p.pos)))
	ok.call("wounded it goes behind something", hid, "%s at %.1f %.1f %s, player %.0f %.0f" % [beast(id).get("plan"), beast(id).x - X, beast(id).z - Z, beast(id).mood, X, Z])
	for z in range(4, 6): for x in range(-1, 2): for y in 3: w.set_block(X + x + 3, Y + 1 + y, Z + z, 0)
	for kind in ["raider_scout", "raider_guard"]:
		clean()
		p = man(1)
		id = put(kind, 0, 9, {"target": 1})
		ok.call("%s comes and strikes" % kind, run_(12, func(): return p.hp < 20.0), "%.1f away, %s" % [far(id, p), beast(id).get("mood")])
	clean()
	p = man(1)
	run_(30) # over the first moments in which nobody is hunted
	for i in 3: wild(["raider_scout", "raider_gunner", "raider_guard"][i], 3.0 * i - 3.0, 9)
	var lost := [0.0]
	var moves := {}
	run_(20, Callable(), func():
		lost[0] += 20.0 - p.hp
		p.hp = 20.0)
	for e in told("beast_move"): moves[Arms.MOVES.has(e[2][1]) as int if e[2][1] < Arms.LUNGE else e[2][1]] = true
	ok.call("a squad is dangerous but leaves time to answer", lost[0] > 6.0 and lost[0] < 40.0, "%.0f health in 20 s for somebody who stands still, moves %s" % [lost[0], moves.keys()])
	clean()
	p = man(1)
	for z in range(4, 6): for x in range(-6, 7): for y in 3: w.set_block(X + x, Y + 1 + y, Z + z, Data.bid("stone"))
	id = put("raider_gunner", 0, 13, {"target": 1})
	ok.call("somebody who hides behind a wall gets a grenade", run_(12, func(): return beast(id).get("bag", ["-"]).is_empty()), str(beast(id).get("bag")))
	for z in range(4, 6): for x in range(-6, 7): for y in 3: w.set_block(X + x, Y + 1 + y, Z + z, 0)
	clean()
	p = man(1)
	var q := man(2, 3.0)
	id = put("raider_scout", 0, 9, {"only": [1]})
	ok.call("a fighter may only hurt whom it was sent for", life.may(beast(id), p) and not life.may(beast(id), q))
	var st: int = Data.planets.find_custom(func(o): return o.kind == "station")
	clean()
	id = life.spawn("raider_guard", st, [100.5, 100.0, 100.5], {"home": [[100.5, 100.0, 100.5], 20.0]})
	ok.call("they can also stand on a stage in space", id > 0 and s.beasts[st].has(id) and life.near(st, [100.5, 100.0, 100.5], 2.0).size() == 1)
	life.remove(st, id)
	X = X + 10

## The sea monsters in the real sea.
func _sea() -> void:
	clean()
	life.mode = "normal"
	X = 165021
	Z = 112268
	for x in range(-3, 4): for z in range(-3, 4): w.ensure((X >> 5) + x, (Z >> 5) + z)
	var deep := w.top_y(X, Z)
	for id_ in ["needlefin", "great_shark", "leviathan", "kraken"]:
		var p := man(1)
		p.pos = [float(X), Space.SEA - 20.0, float(Z)]
		var k: Dictionary = Data.animal_by_id[id_]
		var id: int = life._add(b, Data.animals.find(k), X + (24.0 if Creatures.huge(k) else 9.0), Space.SEA - (26.0 if Creatures.huge(k) else 21.0), float(Z), 1)
		beast(id).yaw = -PI / 2
		var dry := [0]
		var hit := run_(40, func(): return hurt_of(p) > 0, func():
			var a := beast(id)
			if not a.is_empty() and not Data.watery(w.get_block(int(floor(a.x)), int(floor(a.y)), int(floor(a.z)))): dry[0] += 1)
		ok.call("%s comes through the water and strikes" % k.name, hit, "ground %d, %s %.0f away, health %.0f" % [deep, beast(id).get("mood"), far(id, p), p.hp])
		ok.call("and stays in it", dry[0] == 0, str(dry[0]))
		if Creatures.huge(k):
			ok.call("with its bar on the screen", not told("boss").is_empty())
			p.pos[1] = Space.SEA + 9.0 # out of the water
			p.hp = 20.0
			run_(25)
			ok.call("who leaves the water is safe", p.hp == 20.0 and beast(id).get("mood") not in ["hunt", "wind", "go"], "%s %.0f" % [beast(id).get("mood"), p.hp])
		clean()
	life.start()
	var seen := {}
	var most := [0]
	var p2 := man(1)
	run_(400, Callable(), func():
		p2.pos = [float(X), Space.SEA - 8.0, float(Z)]
		p2.hp = 20.0
		var n := 0
		for a in s.beasts[b].values():
			var g: String = Data.animals[a.kind].group
			seen[g] = true
			if g == "deep": n += 1
		most[0] = maxi(most[0], n))
	ok.call("the open sea has its own dangers, and one giant at most", seen.has("sea") and most[0] <= 1, "%s, %d giants" % [seen.keys(), most[0]])
	clean()

func _night() -> float:
	for i in 200: if Space.local_time(Data.planets[b], X, i * 20.0) < 0.05: return i * 20.0
	return 0.0

## What creatures leave: each something that fits it, never a heap of kinds, and nothing that is good for nothing.
static func _finds(ok: Callable) -> void:
	var bad := []
	var kinds := {}
	for k in Data.animals:
		if k.id.begins_with("t_") or k.get("post", false): continue
		if k.drops.is_empty() and not k.biomes.is_empty(): bad.append(k.id + " leaves nothing") # rare guests of an event live nowhere: they are there to be seen, not hunted
		if k.drops.size() > (5 if k.body == "person" else 3): bad.append("%s leaves %d kinds" % [k.id, k.drops.size()])
		for q in k.drops: kinds[q.item] = true
	ok.call("every creature leaves something, and never a heap", bad.is_empty(), str(bad))
	bad.clear()
	var asked := {}
	var cooked := {}
	for r in Data.recipes:
		for q in r["in"]:
			asked[q.item] = true
			if r.station == "furnace": cooked[q.item] = r.out.item
	for id in kinds:
		var groups: Array = Data.item(id).get("groups", [])
		if "meats" in groups or "fishes" in groups:
			if not cooked.has(id): bad.append(id + " can't be cooked")
			elif Data.item(cooked[id]).food <= Data.item(id).food: bad.append(id + " is no better cooked")
			elif not ("cooked_meats" if "meats" in groups else "cooked_fishes") in Data.item(cooked[id]).get("groups", []): bad.append(cooked[id] + " is in no group")
		elif Data.items.has(id) and not Data.block_id.has(id) and not asked.has(id) and not groups.any(func(g): return asked.has("#" + g)) and Trade.worth(id) <= 0.0: bad.append(id + " is good for nothing")
	ok.call("meat and fish can be cooked, the rest is good for something", bad.is_empty(), "%d kinds %s" % [kinds.size(), bad])
	bad.clear()
	for q in [["raw_meat", "cook"], ["venison", "cook"], ["crab_meat", "fisher"], ["steak", "tavern"], ["frost_pelt", "tailor"], ["antler", "grocer"]]:
		if not Data.item(q[0]).has("food") and Trade.worth(q[0]) <= 0.0: bad.append(q[0])
		if not Trade.data().shops.any(func(s): return s.id == q[1] and s.get("buys", []).any(func(b): return b == q[0] or (b.begins_with("#") and Data.matches(b, q[0])))): bad.append("%s: %s" % [q[1], q[0]])
	ok.call("shops buy what fits them", bad.is_empty(), str(bad))
