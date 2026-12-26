extends ServerPart
## World events: meteors, supply drops, crystals that grow for a few minutes, an animal far from home. data/events.json.
## They happen near somebody who is there to see it, everybody around is told, and the first to come gets what lies there.
## happen(p, id) starts one, for admins and tests. New ones that put things on the ground need no code.

const FIRST := 900.0
const REST := [1500.0, 2400.0]
const TOLD := 1200.0
const FALL := 4.0 ## seconds from the sky to the ground, client/part_events.gd draws them
var data: Array = []
var next := {} ## player id -> server time
var now := {} ## event id -> {"e", "b", "at", "until", "left", "coming": [server times], "who": {player id: true}}
var wait := 35.0
var count := 0
var dice := RandomNumberGenerator.new()

func start() -> void:
	data = Data.read_json("events").events
	dice.randomize()
func joined(p: Dictionary) -> void:
	next[p.id] = s.time + FIRST
	for id in now: if now[id].who.has(p.id): _track(p, id)
func left(p: Dictionary) -> void: next.erase(p.id)

func slow(dt: float) -> void:
	for id in now.keys(): _run(id)
	wait -= dt
	if wait > 0.0: return
	wait = 35.0
	var l: Array = s.players.values().filter(func(p): return s.time > float(next.get(p.id, INF)) and _may(p))
	if not l.is_empty(): happen(l[dice.randi() % l.size()])

func _may(p: Dictionary) -> bool:
	return p.ready and p.started and p.b >= 0 and p.mode != "creative" and Data.planets[p.b].kind != "station" and p.pos[1] < 300 and not s.part("tutorial").learning(p)

func happen(p: Dictionary, which := "") -> String:
	if p.b < 0 or Data.planets[p.b].kind == "station": return ""
	var world: String = Data.planets[p.b].id
	var l := data.filter(func(e): return e.id == which if which else world in e.get("worlds", [world]))
	if l.is_empty(): return ""
	var e: Dictionary = l[_weighted(l.map(func(x): return int(x.weight)))]
	var at := _place(p)
	if at.is_empty(): return ""
	count += 1
	var id := "event:%d" % count
	var o := {"e": e, "b": p.b, "at": at, "until": s.time + float(e.seconds), "left": int(e.n), "coming": [], "falling": [], "who": {}, "n": 0, "text": e.text}
	for i in int(e.n): o.coming.append(s.time + 6.0 + i * float(e.get("every", 0.0)))
	if e.what == "lost":
		var a := _stranger(p.b, at)
		o.kind = a.id
		o.text = e.text.format({"A": ("An " if a.name[0] in "AEIOU" else "A ") + a.name.to_lower()})
	now[id] = o
	for q in s.players.values():
		if not q.ready or not q.started or q.b != p.b or _far(q, at) > TOLD: continue
		o.who[q.id] = true
		next[q.id] = s.time + dice.randf_range(REST[0], REST[1])
		s.part("news").alert(q, {"id": id, "title": e.title, "text": o.text, "icon": "camera" if e.what == "lost" else "pin", "color": "#ffd36b", "seconds": 12})
		_track(q, id)
	return id

func _weighted(w: Array) -> int:
	var k := dice.randi() % int(w.reduce(func(a, b): return a + b, 0))
	for i in w.size():
		k -= w[i]
		if k < 0: return i
	return 0
func _far(p: Dictionary, at: Array) -> float: return Vector2(Space.wrap_dx(Data.planets[p.b], at[0] - p.pos[0]), at[2] - p.pos[2]).length()

func _place(p: Dictionary) -> Array:
	var pl: Dictionary = Data.planets[p.b]
	for i in 24:
		var a := dice.randf() * TAU
		var r := dice.randf_range(90, 190)
		var x := fposmod(p.pos[0] + cos(a) * r, pl.width)
		var z := clampf(p.pos[2] + sin(a) * r, 90, pl.depth - 90)
		var y: int = s.world(p.b).height(int(x), int(z))
		if (pl.get("liquid") and y < Space.SEA + 1) or Places.no_claim(p.b, int(x), int(z)) or s.nations.claimed(p.b, int(x), int(z)): continue
		return [x, y + 1.0, z]
	return []

## An animal that lives on this world, but not here.
func _stranger(b: int, at: Array) -> Dictionary:
	var here: String = Data.biome_info(Data.planets[b].id, s.world(b).biome(int(at[0]), int(at[2]))).id
	var home := {}
	for bi in Data.planets[b].biomes: for a in bi.get("animals", []): home.get_or_add(a, []).append(bi.id)
	var l := Data.animals.filter(func(a): return home.has(a.id) and a.get("habitat", "land") == "land" and a.get("temper", "shy") in ["shy", "calm"] and here not in home[a.id])
	return l[dice.randi() % l.size()]

func _track(q: Dictionary, id: String) -> void:
	var o: Dictionary = now[id]
	var at := [o.at[0], o.at[1] + 6.0, o.at[2]]
	var near := 1e9
	for i in o.n: # the nearest one that is still there
		var k: Dictionary = s.part("spots").things.get("%s:%d" % [id, i], {})
		if k.is_empty(): continue
		var far := Vector2(Space.wrap_dx(Data.planets[o.b], k.x - q.pos[0]), k.z - q.pos[2]).length()
		if far < near:
			near = far
			at = [k.x, k.y + 3.0, k.z]
	s.part("news").track(q, "event", {"title": o.e.title, "text": "Take a photo of it" if o.e.what == "lost" else "%d left" % o.left, "icon": "camera" if o.e.what == "lost" else "pin", "color": "#ffd36b", "seconds": maxi(0, int(o.until - s.time)), "at": [o.b] + at, "mark": o.e.title})

func _run(id: String) -> void:
	var o: Dictionary = now[id]
	while not o.coming.is_empty() and s.time >= o.coming[0]:
		o.coming.pop_front()
		_lands(id, o)
	while not o.falling.is_empty() and s.time >= o.falling[0][0]:
		s.part("spots").add(o.falling.pop_front()[1])
		for q in s.players.values(): if o.who.has(q.id): _track(q, id)
	if s.time > o.until or o.left <= 0: end(id)

func _lands(id: String, o: Dictionary) -> void:
	if o.e.what == "lost":
		s.world(o.b).ensure(int(o.at[0]) >> 5, int(o.at[2]) >> 5)
		o.beast = s.part("creatures").spawn(o.kind, o.b, [o.at[0], s.world(o.b).top_y(int(o.at[0]), int(o.at[2])) + 1.0, o.at[2]], {"home": [o.at, 26.0], "gone": func(_i, _by): if now.has(id): end(id)})
		return
	var a := dice.randf() * TAU
	var r: float = sqrt(dice.randf()) * float(o.e.wide)
	var k := "%s:%d" % [id, o.n]
	o.n += 1
	var d := {"id": k, "kind": o.e.look, "from": name, "b": o.b, "x": o.at[0] + cos(a) * r, "z": o.at[2] + sin(a) * r, "spread": 0.5, "name": o.e.name, "hint": o.e.hint, "yaw": dice.randf() * TAU, "event": id, "see": 200}
	s.part("spots")._settle(d)
	o.falling.append([s.time + (FALL if o.e.sky else 0.0), d])
	if o.e.sky: for q in s.players.values(): if q.ready and q.b == o.b and _far(q, o.at) < TOLD: s.send(q, "event_falls", [o.e.sky, [d.x, d.y, d.z], a])

func spot(p: Dictionary, k: Dictionary) -> void:
	if not now.has(k.event): return
	var o: Dictionary = now[k.event]
	s.part("spots").drop(k.id)
	var l: Array = o.e.loot[_weighted(o.e.loot.map(func(x): return int(x[3])))]
	var n := dice.randi_range(int(l[1]), int(l[2]))
	s.give(p, l[0], n)
	if o.e.has("pay"): s.pay("globe", p.id, dice.randi_range(int(o.e.pay[0]), int(o.e.pay[1])), "event")
	s.did(p, "event", o.e.id)
	s.send(p, "spot_took", [k.kind, "%d x %s" % [n, Data.item_name(l[0])]])
	o.left -= 1
	for q in s.players.values(): if o.who.has(q.id): _track(q, k.event)
	if o.left <= 0: end(k.event)

## The photo part asks: is this the animal everybody is looking for?
func lost(b: int, beast: int) -> String:
	for id in now: if now[id].b == b and now[id].get("beast", -1) == beast: return id
	return ""
func found(p: Dictionary, id: String) -> void:
	var o: Dictionary = now[id]
	if o.get("paid", {}).has(p.id): return
	o.get_or_add("paid", {})[p.id] = true
	s.pay("globe", p.id, int(o.e.pay[0]), "event")
	s.did(p, "event", o.e.id)
	s.part("news").alert(p, {"id": "event", "title": o.e.title, "text": "That is the one! %d credits. It has decided to stay for a while." % o.e.pay[0], "icon": "check", "color": "#8be36b"})
	s.part("news").track(p, "event", {})
	o.who.erase(p.id)

func end(id: String) -> void:
	var o: Dictionary = now[id]
	now.erase(id)
	for i in o.n: s.part("spots").drop("%s:%d" % [id, i])
	if o.has("beast"): s.part("creatures").remove(o.b, o.beast)
	for q in s.players.values(): if o.who.has(q.id): s.part("news").track(q, "event", {})
