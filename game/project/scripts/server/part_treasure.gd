extends ServerPart
## Treasure maps. A map shows a piece of land with a cross on it, and a player has to find out where that is. Close to the
## cross the ground looks turned over: a shovel in the hand and three goes with F. What lies there is for that player only.
## Maps come from quests ("map" in their reward), from places one discovers, from bottles that are fished up. draw() makes one.

const MOST := 5
const SEE := 44 ## blocks from which the turned ground can be seen
const LUCK := 0.14 ## for a place that somebody discovers
const HIDDEN_LUCK := 0.05 ## for a hidden place: there are thousands of them
const LOOT := [["gold_ingot", 2, 5, 5], ["ruby", 1, 2, 3], ["emerald", 1, 2, 3], ["sapphire", 1, 2, 3], ["diamond", 1, 1, 2], ["crystal_shard", 3, 8, 4], ["silver_ingot", 3, 7, 4], ["lumite", 2, 4, 2], ["paper", 4, 9, 2], ["cooked_meat", 4, 8, 2]] ## item, least, most, weight
var dice := RandomNumberGenerator.new()

func start() -> void: dice.randomize()
func fresh() -> Dictionary: return {"maps": [], "next": 1, "found": 0}
func joined(p: Dictionary) -> void: _tell(p)
func _tell(p: Dictionary) -> void: s.send(p, "treasure", [mine(p).maps, int(mine(p).found)])

## A new map for this player. far: [least, most] blocks from here. False: there was nowhere to put it, or five are enough.
func draw(p: Dictionary, _what = null, far := [320, 900]) -> bool:
	var m := mine(p)
	if m.maps.size() >= MOST: return false
	var b: int = p.b
	var from := [p.pos[0], p.pos[2]]
	if b < 0 or Space.flat(Data.planets[b]): # drawn far from here
		b = 0
		var l: Array = Data.places.get(Data.planets[0].id, [])
		if l.is_empty(): return false
		var q: Dictionary = l[dice.randi() % l.size()]
		from = [float(q.x), float(q.z)]
	var w: GlobeWorld = s.world(b)
	for i in 14:
		var a := dice.randf() * TAU
		var r := dice.randf_range(far[0], far[1])
		var x := fposmod(from[0] + cos(a) * r, Data.planets[b].width)
		var z := clampf(from[1] + sin(a) * r, 700.0, Data.planets[b].depth - 700.0)
		if w.height(int(x), int(z)) <= Space.SEA or Places.no_claim(b, int(x), int(z)): continue
		var at: Array = s.part("spots").level(w, b, x, z, dice.randi())
		if at.is_empty() or at[3] > 6: continue
		m.maps.append({"id": int(m.next), "b": b, "x": at[0], "z": at[2], "seed": dice.randi() % 100000, "dug": 0})
		m.next = int(m.next) + 1
		p.dirty = true
		_tell(p)
		s.part("news").alert(p, {"id": "map", "title": "A treasure map", "text": "Somebody drew a cross on it. Look at it under Quests, Discoveries.", "icon": "map", "color": "#ffd36b", "seconds": 8})
		return true
	return false

func did(p: Dictionary, what: String, id: String, _n: int) -> void:
	if what == "discover" and dice.randf() < (HIDDEN_LUCK if str(id).begins_with("hidden:") else LUCK): draw(p)

func facts(p: Dictionary) -> Array: return [["box", "Treasures dug up", str(int(mine(p).found))]]
func acts() -> Dictionary: return {"treasure_burn": 1}
func act(p: Dictionary, _kind: String, a: Array) -> void: ## somebody has no use for this map
	var m := mine(p)
	m.maps = m.maps.filter(func(t): return int(t.id) != int(a[0]))
	s.part("spots").drop(_name(p, a[0]))
	p.dirty = true
	_tell(p)

func _name(p: Dictionary, id) -> String: return "dig:%s:%d" % [p.id, int(id)]

var acc := 0.0
func slow(dt: float) -> void:
	acc += dt
	if acc < 1.0: return
	acc = 0.0
	var spots: ServerPart = s.part("spots")
	for p in s.players.values():
		if not p.ready or p.b < 0: continue
		for t in mine(p).maps:
			var far: float = Vector2(Space.wrap_dx(Data.planets[p.b], t.x - p.pos[0]), t.z - p.pos[2]).length() if int(t.b) == p.b else 1e9
			var id := _name(p, t.id)
			if far < SEE and not spots.things.has(id): spots.add({"id": id, "kind": "mound", "from": name, "to": p.id, "b": p.b, "x": t.x, "z": t.z, "name": "Turned earth", "hint": "Dig here", "see": SEE + 6, "map": int(t.id)})
			elif far > SEE + 20 and spots.things.has(id): spots.drop(id)

func spot(p: Dictionary, k: Dictionary) -> void:
	var m := mine(p)
	var l: Array = m.maps.filter(func(t): return int(t.id) == k.map)
	if l.is_empty() or s.time < float(k.get("busy", 0.0)): return
	if s.part("combat").held(p).get("tool", "") != "shovel": return s.send(p, "tip", "You need a shovel in your hand")
	var t: Dictionary = l[0]
	t.dug = int(t.dug) + 1
	k.busy = s.time + 0.6
	p.dirty = true
	s.part("combat").near(p.b, [k.x, k.y, k.z], 40.0, "treasure_dig", [[k.x, k.y, k.z], int(t.dug)])
	if t.dug < 3:
		k.hint = ["", "Dig deeper", "Something hard. Once more"][int(t.dug)]
		return s.part("spots").again(k.id)
	m.maps.erase(t)
	m.found = int(m.found) + 1
	var pay := dice.randi_range(60, 150)
	s.pay("globe", p.id, pay, "treasure")
	var got := ["%d credits" % pay]
	for i in dice.randi_range(1, 3):
		var x: Array = LOOT[_weighted()]
		var n := dice.randi_range(x[1], x[2])
		s.give(p, x[0], n)
		got.append("%d x %s" % [n, Data.item_name(x[0])])
	s.did(p, "treasure", Data.planets[p.b].id, 1)
	s.part("news").alert(p, {"id": "map", "title": "Treasure", "text": ", ".join(got), "icon": "check", "color": "#ffd36b", "seconds": 9})
	s.part("spots").drop(k.id)
	s.part("spots").add({"id": k.id + ":open", "kind": "hoard", "from": name, "to": p.id, "b": p.b, "x": k.x, "y": k.y, "z": k.z, "yaw": k.get("yaw", 0.0), "until": s.time + 40.0})
	_tell(p)

func _weighted() -> int:
	var n := 0
	for x in LOOT: n += x[3]
	n = dice.randi() % n
	for i in LOOT.size():
		n -= LOOT[i][3]
		if n < 0: return i
	return 0
