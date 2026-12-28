extends ServerPart
## World events, data/events.json: falling stars, supply drops, a ship coming down, a camp somebody left, an animal that
## shows itself in one kind of weather only, stones that wake at night. They happen near somebody who is there to see it,
## everybody around is told, and they don't wait: things run out, others are faster, a salvage crew takes the rest.
## happen(p, id) starts one, for admins and tests. A new event is an entry in the data; its fields are explained there.

const FIRST := 900.0
const REST := [1500.0, 2400.0]
const TOLD := 1200.0
const FALL := 4.0 ## seconds from the sky to the ground, client/part_events.gd draws them
const WARN := 60.0 ## so long before the salvage crew comes they are announced
const RUNES := 8.0 ## blocks from the gate to its stones
var data: Array = []
var stories := {}
var next := {} ## player id -> server time
var now := {} ## event id -> {"e", "b", "at", "until", "left", "coming": [[time, part, from, wide]], "falling": [[time, spot]], "parts": {spot id: part}, "who": {player id: true}, "took": {player id: name}, ...}
var wait := 35.0
var count := 0
var dice := RandomNumberGenerator.new()

func start() -> void:
	data = Data.read_json("events").events
	for t in Data.read_json("stories").stories: stories[t.id] = t
	dice.randomize()
func fresh() -> Dictionary: return {"read": {}, "later": []} ## story id -> [pages read]; letters that are still to come
func joined(p: Dictionary) -> void:
	next[p.id] = s.time + FIRST
	s.send(p, "stories", mine(p).read)
	for id in now: if now[id].who.has(p.id): _track(p, id)
func left(p: Dictionary) -> void: next.erase(p.id)
func facts(p: Dictionary) -> Array: return [["quest", "Local stories read to the end", "%d of %d" % [mine(p).read.values().filter(func(l): return l.size() >= 3).size(), stories.size()]]]

func slow(dt: float) -> void:
	for id in now.keys(): _run(id)
	wait -= dt
	if wait > 0.0: return
	wait = 35.0
	for p in s.players.values(): if p.ready and p.started: _letters(p, 35.0)
	var l: Array = s.players.values().filter(func(p): return s.time > float(next.get(p.id, INF)) and _may(p))
	if not l.is_empty(): happen(l[dice.randi() % l.size()])

func _may(p: Dictionary) -> bool:
	return p.ready and p.started and p.b >= 0 and p.mode != "creative" and not Space.flat(Data.planets[p.b]) and p.pos[1] < 300 and not s.part("tutorial").learning(p)

# ------------------------------------------------------------------ what can happen here and now
## when: {"night": true or false, "weather": [any of these], "calm": true, "biomes": [...]}
func fits(q: Dictionary, b: int, at: Array) -> bool:
	if q.is_empty(): return true
	var pl: Dictionary = Data.planets[b]
	if q.has("night") and Creatures.dark(pl, at[0], s.time) != q.night: return false
	var land: String = _land(b, at)
	if q.has("biomes") and land not in q.biomes: return false
	if q.has("weather") or q.has("calm"):
		var w := Weather.at(pl, land, at[0], at[1], at[2], s.time, s.sky)
		if q.has("weather") and not q.weather.any(func(k): return w[k] > 0.4): return false
		if q.has("calm") and maxf(maxf(w.rain, w.snow), maxf(w.dust, w.fog)) > 0.3: return false
	return true
func _land(b: int, at: Array) -> String: return Data.biome_info(Data.planets[b].id, s.world(b).biome(int(at[0]), int(at[2]))).get("id", "")

func _can(e: Dictionary, p: Dictionary) -> bool:
	var world: String = Data.planets[p.b].id
	if world not in e.get("worlds", [world]) or not fits(e.get("when", {}), p.b, p.pos): return false
	return not e.has("kinds") or not _shows(e, p.b, p.pos).is_empty()
func _shows(e: Dictionary, b: int, at: Array) -> Array: return e.kinds.filter(func(k): return k.world == Data.planets[b].id and fits(k.when, b, at))

func happen(p: Dictionary, which := "", way := -1) -> String:
	if p.b < 0 or Space.flat(Data.planets[p.b]): return ""
	var l := data.filter(func(e): return e.id == which if which else e.get("weight", 0) > 0 and _can(e, p))
	if l.is_empty(): return ""
	var e: Dictionary = l[_weighted(l.map(func(x): return maxi(1, int(x.get("weight", 1)))))]
	var at := _place(p)
	if at.is_empty(): return ""
	count += 1
	var id := "event:%d" % count
	var o := {"e": e, "b": p.b, "at": at, "until": s.time + float(e.seconds), "left": 0, "coming": [], "falling": [], "parts": {}, "who": {}, "took": {}, "beasts": [], "n": 0, "text": e.text, "title": e.title}
	match e.what:
		"things":
			for i in int(e.n): _bring(o, e, 6.0 + i * float(e.get("every", 0.0)), 0.0, float(e.wide))
			if e.has("core"): _bring(o, e.core, 8.0 + e.n * float(e.get("every", 0.0)), 0.0, 6.0)
		"beast":
			var a: Dictionary
			if e.has("kinds"):
				var k := _shows(e, p.b, at)
				if k.is_empty(): k = e.kinds.filter(func(x): return x.world == Data.planets[p.b].id) # an admin asked for it
				if k.is_empty(): return ""
				if way >= 0: k = [e.kinds[way % e.kinds.size()]]
				var one: Dictionary = k[dice.randi() % k.size()]
				a = Data.animal_by_id[one.id]
				o.text = one.text
			else:
				a = _stranger(p.b, at)
				o.text = e.text.format({"A": ("An " if a.name[0] in "AEIOU" else "A ") + a.name.to_lower()})
			o.kind = a.id
			o.left = 1
			_bring(o, {"beast": true, "free": true}, 6.0, 0.0, 0.0)
		"site":
			var w: Dictionary = e.ways[way if way >= 0 and way < e.ways.size() else _weighted(e.ways.map(func(x): return int(x.weight)))]
			for q in w.parts: for i in int(q.get("n", 1)): _bring(o, q, 6.0 + (0.0 if q.get("middle", false) else 5.0), float(q.get("from", 0.0)), float(q.get("wide", 0.0)))
		"camp":
			var t := _story(p, at)
			if t.is_empty(): return ""
			o.story = t.id
			o.title = t.title
			o.text = e.text.format({"camp": t.camp})
			o.left = 1
			_bring(o, {"look": t.look, "name": t.camp, "free": true}, 1.0, 0.0, 0.0)
			for i in 3: _bring(o, {"look": "page", "name": "A page", "hint": "Read", "page": i, "free": true}.merged(e.get("page", {})), 1.0, 5.0, float(e.wide))
		"ring":
			o.left = 1
			o.lit = 0
			_bring(o, e.gate.merged({"gate": true, "free": true, "each": true}), 1.0, 0.0, 0.0)
			var order := range(1, int(e.runes) + 1)
			for i in range(order.size() - 1, 0, -1):
				var j := dice.randi() % (i + 1)
				var was = order[i]
				order[i] = order[j]
				order[j] = was
			for i in order.size(): _bring(o, {"look": "rune:%d:0" % order[i], "name": "A stone with %d marks" % order[i] if order[i] > 1 else "A stone with one mark", "hint": "Touch it", "rune": order[i], "free": true, "turn": TAU * i / order.size()}, 1.0, RUNES, RUNES)
	if e.has("rival"): o.rival = s.time + float(e.rival.after)
	now[id] = o
	for q in s.players.values():
		if not q.ready or not q.started or q.b != p.b or _far(q, at) > TOLD: continue
		o.who[q.id] = true
		next[q.id] = s.time + dice.randf_range(REST[0], REST[1])
		_say(q, id, o.title, o.text, 12)
		_track(q, id)
	return id

func _bring(o: Dictionary, part: Dictionary, sec: float, from: float, wide: float) -> void:
	o.coming.append([s.time + sec, part, from, wide])
	o.coming.sort_custom(func(x, y): return x[0] < y[0])
	if not part.get("free", false): o.left += 1

func _say(p: Dictionary, id: String, title: String, text: String, sec := 9, icon := "", good := false) -> void:
	s.part("news").alert(p, {"id": id, "title": title, "text": text, "icon": icon if icon else _icon(now.get(id, {})), "color": "#8be36b" if good else "#ffd36b", "seconds": sec})
func _icon(o: Dictionary) -> String: return "camera" if o.get("e", {}).get("what", "") == "beast" else ("quest" if o.has("story") else "pin")
func _around(o: Dictionary) -> Array: return s.players.values().filter(func(q): return q.ready and o.who.has(q.id) and q.b == o.b and _far(q, o.at) < TOLD)

func _weighted(w: Array) -> int:
	var k := dice.randi() % maxi(1, int(w.reduce(func(a, b): return a + b, 0)))
	for i in w.size():
		k -= w[i]
		if k < 0: return i
	return 0
func _far(p: Dictionary, at: Array) -> float: return Vector2(Space.wrap_dx(Data.planets[p.b], at[0] - p.pos[0]), at[2] - p.pos[2]).length()

## Somewhere near by, best where no trees and slopes are in the way.
func _place(p: Dictionary) -> Array:
	var pl: Dictionary = Data.planets[p.b]
	var w: GlobeWorld = s.world(p.b)
	var best := []
	var tried := 0
	for i in 24:
		var a := dice.randf() * TAU
		var r := dice.randf_range(90, 190)
		var x := fposmod(p.pos[0] + cos(a) * r, pl.width)
		var z := clampf(p.pos[2] + sin(a) * r, 90, pl.depth - 90)
		var y: int = w.height(int(x), int(z))
		if (pl.get("liquid") and y < Space.SEA + 1) or Places.no_claim(p.b, int(x), int(z)) or s.nations.claimed(p.b, int(x), int(z)): continue
		var rough := 0
		for q in [[0, 0], [7, 0], [-7, 0], [0, 7], [0, -7], [4, 4], [-4, -4]]:
			w.ensure((int(x) + q[0]) >> 5, (int(z) + q[1]) >> 5)
			rough += absi(w.top_y(int(x) + q[0], int(z) + q[1]) - y)
		if best.is_empty() or rough < best[0]: best = [rough, x, y + 1.0, z]
		tried += 1
		if rough < 5 or tried >= 6: break
	return best.slice(1)

## An animal that lives on this world, but not here.
func _stranger(b: int, at: Array) -> Dictionary:
	var here := _land(b, at)
	var home := {}
	for bi in Data.planets[b].biomes: for a in bi.get("animals", []): home.get_or_add(a, []).append(bi.id)
	var l := Data.animals.filter(func(a): return home.has(a.id) and a.get("habitat", "land") == "land" and a.get("temper", "shy") in ["shy", "calm"] and here not in home[a.id])
	return l[dice.randi() % l.size()]

## A story of this landscape, best one that the player has not read to the end.
func _story(p: Dictionary, at: Array) -> Dictionary:
	var here := _land(p.b, at)
	var l := stories.values().filter(func(t): return t.world == Data.planets[p.b].id and (t.where.is_empty() or here in t.where))
	var fresh_ := l.filter(func(t): return mine(p).read.get(t.id, []).size() < 3)
	if not fresh_.is_empty(): l = fresh_
	return l[dice.randi() % l.size()] if not l.is_empty() else {}

# ------------------------------------------------------------------ while it goes on
func _track(q: Dictionary, id: String) -> void:
	var o: Dictionary = now[id]
	var at := [o.at[0], o.at[1] + 6.0, o.at[2]]
	var near := 1e9
	for i in o.n: # the nearest one that is still there and wants something
		var k: Dictionary = s.part("spots").things.get("%s:%d" % [id, i], {})
		if not k.has("hint") or q.id in k.get("had", []): continue
		var far := Vector2(Space.wrap_dx(Data.planets[o.b], k.x - q.pos[0]), k.z - q.pos[2]).length()
		if o.parts[k.id].get("lead", false): far = 0.0 # somebody waits there
		if far < near:
			near = far
			at = [k.x, k.y + 3.0, k.z]
	var text := "%d left" % o.left
	match o.e.what:
		"beast": text = "Take a photo of it"
		"camp": text = "%d of 3 pages read" % mine(q).read.get(o.story, []).size()
		"ring": text = "The gate is open" if o.lit >= o.e.runes else "%d of %d stones awake" % [o.lit, o.e.runes]
		"site": if o.has("task"): text = o.task
	var sec: float = o.until - s.time
	if o.has("rival"):
		text += "\nSalvagers arrive in" if s.time < o.rival else "\nSalvagers are loading"
		if s.time < o.rival: sec = o.rival - s.time
	s.part("news").track(q, "event", {"title": o.title, "text": text, "icon": _icon(o), "color": "#ffd36b", "seconds": maxi(0, int(sec)), "at": [o.b] + at, "mark": o.title})
func _track_all(id: String) -> void: for q in s.players.values(): if now[id].who.has(q.id): _track(q, id)

func _run(id: String) -> void:
	var o: Dictionary = now[id]
	while not o.coming.is_empty() and s.time >= o.coming[0][0]: _lands(id, o, o.coming.pop_front())
	var fell := false
	while not o.falling.is_empty() and s.time >= o.falling[0][0]:
		s.part("spots").add(o.falling.pop_front()[1])
		fell = true
	if fell: _track_all(id)
	if o.has("rival") and o.coming.is_empty() and o.falling.is_empty(): _rival(id, o)
	if now.has(id) and (s.time > o.until or o.left <= 0 and o.coming.is_empty() and o.falling.is_empty() and not o.has("then")): end(id)

func _lands(id: String, o: Dictionary, c: Array) -> void:
	var part: Dictionary = c[1]
	if part.has("beast"):
		s.world(o.b).ensure(int(o.at[0]) >> 5, int(o.at[2]) >> 5)
		o.beast = s.part("creatures").spawn(o.kind, o.b, [o.at[0], s.world(o.b).top_y(int(o.at[0]), int(o.at[2])) + 1.0, o.at[2]], {"home": [o.at, 26.0], "loot": false, "gone": func(_i, by): if now.has(id): end(id, "" if by.is_empty() else "shot")})
		return
	var a: float = part.get("turn", dice.randf() * TAU)
	var r: float = lerpf(c[2], c[3], sqrt(dice.randf()))
	var k := "%s:%d" % [id, o.n]
	o.n += 1
	var d := {"id": k, "kind": part.look, "from": name, "b": o.b, "x": o.at[0] + cos(a) * r, "z": o.at[2] + sin(a) * r, "spread": 0.5 if r > 0 and not part.has("turn") else 0.0, "name": part.name, "yaw": dice.randf() * TAU if not part.has("turn") else -a + PI / 2, "event": id, "see": 200, "had": []}
	for f in ["hint", "solid", "reach"]: if part.has(f): d[f] = part[f]
	if part.has("smoke"): d.look = {"smoke": true}
	if part.has("hot"): d.hot = s.time + float(part.hot)
	s.part("spots")._settle(d)
	if part.get("middle", false): o.at = [d.x, d.y, d.z]
	o.parts[k] = part
	var sky: String = part.get("sky", o.e.get("sky", ""))
	o.falling.append([s.time + (FALL if sky else 0.0), d])
	if sky: _show(o, "event_falls", [sky, [d.x, d.y, d.z], a])

func _show(o: Dictionary, kind: String, d: Variant) -> void: for q in s.players.values(): if q.ready and q.b == o.b and _far(q, o.at) < TOLD: s.send(q, kind, d)

func spot(p: Dictionary, k: Dictionary) -> void:
	if not now.has(k.get("event", "")) or not k.has("hint") or p.id in k.had: return
	var id: String = k.event
	var o: Dictionary = now[id]
	var part: Dictionary = o.parts[k.id]
	if k.has("hot") and s.time < k.hot: return _say(p, "hot", part.name, "Still glowing. Give it %d seconds." % ceili(k.hot - s.time), 4)
	o.who[p.id] = true # who only came by takes part as well
	o.took[p.id] = p.name
	if part.has("rune"): return _rune(p, id, o, k, part)
	if part.has("page"): return _page(p, id, o, k, part)
	if not part.get("each", false):
		o.left -= 1
		k.erase("hint")
		if part.get("stays", false): s.part("spots").again(k.id)
		else: s.part("spots").drop(k.id)
	else: k.had.append(p.id)
	_give(p, k.kind, part)
	if part.has("say"): for q in _around(o): if q == p or _far(q, [k.x, k.y, k.z]) < 40.0: _say(q, id + ":say", part.name, part.say, 11)
	if part.has("task"): o.task = part.task
	if part.get("rescue", false):
		s.did(p, "help", o.e.id)
		s.did(p, "rescue", o.e.id)
	if part.has("later"): mine(p).later.append([float(part.later.after), o.e.id, part.later.text, part.later.get("pay", 0), part.later.get("map", false)])
	s.did(p, "event", o.e.id)
	if part.has("then"):
		if part.has("guards"): o.then = part.then
		else: _then(o, part.then)
	if part.has("guards"): _guards(id, o, part.guards, [k.x, k.y, k.z])
	if part.get("each", false):
		s.part("news").track(p, "event", {}) # done here
		o.who.erase(p.id)
		if o.who.is_empty(): o.left = 0
	_track_all(id)
	if o.left <= 0 and o.coming.is_empty() and o.falling.is_empty() and not o.has("then"): end(id)

func _then(o: Dictionary, l: Array) -> void: for q in l: for i in int(q.get("n", 1)): _bring(o, q, 0.0, float(q.get("from", 6.0)), float(q.get("wide", 12.0)))

func _give(p: Dictionary, look: String, part: Dictionary) -> void:
	var got := []
	if part.has("loot"):
		var l: Array = part.loot[_weighted(part.loot.map(func(x): return int(x[3])))]
		var n := dice.randi_range(int(l[1]), int(l[2]))
		s.give(p, l[0], n)
		got.append("%d x %s" % [n, Data.item_name(l[0])])
	if part.has("pay"):
		var n := dice.randi_range(int(part.pay[0]), int(part.pay[1]))
		s.pay("globe", p.id, n, "event")
		got.append("%d credits" % n)
	if part.has("map") and dice.randf() < float(part.map) and s.part("treasure").draw(p): got.append("a treasure map")
	if got: s.send(p, "spot_took", [look, ", ".join(got)])

# ------------------------------------------------------------------ pages, stones, whoever is inside
func _page(p: Dictionary, id: String, o: Dictionary, k: Dictionary, part: Dictionary) -> void:
	var t: Dictionary = stories[o.story]
	var had: Array = mine(p).read.get_or_add(t.id, [])
	var before := had.size()
	k.had.append(p.id)
	if int(part.page) not in had: had.append(int(part.page))
	p.dirty = true
	s.send(p, "stories", mine(p).read)
	s.send(p, "story_page", [t.id, int(part.page)])
	var all: bool = s.part("spots").things.values().filter(func(q): return q.get("event", "") == id and o.parts[q.id].has("page")).all(func(q): return p.id in q.had)
	if part.page == 1 and o.beasts.is_empty() and o.e.has("guards") and dice.randf() < float(o.e.guards.get("chance", 1.0)) and Creatures.dark(Data.planets[o.b], o.at[0], s.time):
		_guards(id, o, o.e.guards, o.at)
		_say(p, id + ":say", t.camp, "You are not the only one who has come back here tonight.", 7)
	if had.size() >= 3 and before < 3:
		s.pay("globe", p.id, int(o.e.pay[0]), "story")
		s.give(p, t.gift[0], int(t.gift[1]))
		s.did(p, "story", t.id)
		s.did(p, "event", o.e.id)
		_say(p, id + ":all", "The whole story: " + t.title, "It is under Quests, Discoveries now. What they left behind is yours: %d x %s, %d credits." % [t.gift[1], Data.item_name(t.gift[0]), o.e.pay[0]], 11, "check", true)
	if not all: return _track(p, id)
	s.part("news").track(p, "event", {})
	o.who.erase(p.id)

## Touched in the wrong order they all go dark again.
func _rune(p: Dictionary, id: String, o: Dictionary, k: Dictionary, part: Dictionary) -> void:
	var spots: ServerPart = s.part("spots")
	if int(part.rune) == o.lit + 1:
		o.lit += 1
		k.kind = "rune:%d:1" % part.rune
		k.erase("hint")
		spots.again(k.id)
		_show(o, "event_sound", ["chime", [k.x, k.y, k.z], 0.7 + 0.12 * o.lit])
	else:
		o.lit = 0
		for q in o.parts: if o.parts[q].has("rune"):
			spots.things[q].kind = "rune:%d:0" % o.parts[q].rune
			spots.things[q].hint = "Touch it"
			spots.again(q)
		_show(o, "event_sound", ["stone", [k.x, k.y, k.z], 0.5])
		_say(p, id + ":say", "The stones go dark", "That was not the order they wanted. The one with a single mark comes first.", 6)
	if o.lit >= int(o.e.runes):
		for q in o.parts: if o.parts[q].has("gate"):
			spots.things[q].kind = o.e.gate.look.replace(":0", ":1")
			spots.things[q].hint = o.e.gate.reach_in
			spots.again(q)
		_show(o, "event_sound", ["boom", o.at, 0.6])
		for q in _around(o): _say(q, id + ":say", o.title, o.e.gate.opens, 8, "check", true)
	_track_all(id)

## g: {"n", "kinds": [an id, "raider*", or "*" for whatever hunts on this world], "chance"}. The first of the list that this version has.
func _guards(id: String, o: Dictionary, g: Dictionary, at: Array) -> void:
	var kind := hunter(o.b, g.kinds)
	for i in int(g.n):
		var a: float = TAU * i / g.n + dice.randf()
		var x: float = at[0] + cos(a) * 5.0
		var z: float = at[2] + sin(a) * 5.0
		s.world(o.b).ensure(int(floor(x)) >> 5, int(floor(z)) >> 5)
		o.beasts.append(s.part("creatures").spawn(kind, o.b, [x, s.world(o.b).top_y(int(floor(x)), int(floor(z))) + 1.0, z], {"home": [at, 30.0], "power": 0.85, "gone": func(i_, _by): _fell(id, i_)}))
func _fell(id: String, beast: int) -> void:
	if not now.has(id): return
	var o: Dictionary = now[id]
	o.beasts.erase(beast)
	if not o.beasts.is_empty() or not o.has("then"): return
	_then(o, o.then)
	o.erase("then")
	o.erase("task")
	for q in _around(o): _say(q, id + ":say", o.title, "That was all of them. The hold is open.", 7, "check", true)
	_track_all(id)

func hunter(b: int, wanted: Array, sea := false) -> String:
	var world: String = Data.planets[b].id
	var l := Data.animals.filter(func(a): return a.get("temper", "") == "hunter" and not a.get("huge", false) and (a.get("habitat", "land") == "water") == sea and world in a.get("planets", [a.get("planet", world)]))
	for w in wanted:
		var m := l.filter(func(a): return a.id.match(w))
		if not m.is_empty(): return m[dice.randi() % m.size()].id
	return "reef_shark" if sea else "wolf"

# ------------------------------------------------------------------ others who want it
## The salvage crew: announced a minute before, then one piece after the other until nothing is left. They harm nobody.
func _rival(id: String, o: Dictionary) -> void:
	var r: Dictionary = o.e.rival
	if not o.has("warned"):
		if s.time < o.rival - WARN: return
		o.warned = true
		for q in _around(o): _say(q, id + ":say", r.name, "They have seen it too. They land in a minute and take whatever is still there.", 8, "sos")
		return _track_all(id)
	if s.time < o.rival: return
	if not o.has("ship"):
		o.ship = id + ":ship"
		o.load = s.time + FALL + 2.0
		_show(o, "event_falls", ["salvager", [o.at[0], o.at[1] + 15.0, o.at[2]], 0.0])
		o.falling.append([s.time + FALL, {"id": o.ship, "kind": "salvager", "from": name, "b": o.b, "x": o.at[0], "y": o.at[1] + 15.0, "z": o.at[2], "yaw": 0.0, "see": 220, "name": r.name}])
		return _track_all(id)
	if s.time < o.load: return
	o.load = s.time + float(r.every)
	for k in o.parts:
		var t: Dictionary = s.part("spots").things.get(k, {})
		if not t.has("hint") or not o.parts[k].has("loot") or o.parts[k].get("each", false): continue
		s.part("spots").drop(k)
		o.left -= 1
		o.lost = o.get("lost", 0) + 1
		_show(o, "event_lift", [t.kind, [t.x, t.y, t.z], [o.at[0], o.at[1] + 15.0, o.at[2]]])
		_track_all(id)
		return
	o.until = 0.0 # nothing left for them

## The photo part asks: is this the animal everybody is looking for?
func lost(b: int, beast: int) -> String:
	for id in now: if now[id].b == b and now[id].get("beast", -1) == beast: return id
	return ""
func found(p: Dictionary, id: String) -> void:
	var o: Dictionary = now[id]
	if o.get("paid", {}).has(p.id): return
	o.get_or_add("paid", {})[p.id] = true
	o.took[p.id] = p.name
	s.pay("globe", p.id, int(o.e.pay[0]), "event")
	s.did(p, "event", o.e.id)
	_say(p, "event", o.title, "That is the one! %d credits. %s" % [o.e.pay[0], o.e.get("found", "It has decided to stay for a while.")], 8, "check", true)
	s.part("news").track(p, "event", {})
	o.who.erase(p.id)

## People remember who pulled them out: a letter some time later, counted in time played.
func _letters(p: Dictionary, sec: float) -> void:
	var l: Array = mine(p).later
	for q in l.duplicate():
		q[0] -= sec
		if q[0] > 0.0: continue
		l.erase(q)
		if int(q[3]) > 0: s.pay("globe", p.id, int(q[3]), "thanks")
		if q[4]: s.part("treasure").draw(p)
		_say(p, "letter", "A letter for you", q[2] + ("\n%d credits" % q[3] if int(q[3]) > 0 else ""), 14, "quest", true)

func end(id: String, why := "") -> void:
	var o: Dictionary = now[id]
	now.erase(id)
	var spots: ServerPart = s.part("spots")
	for i in o.n: # a wreck can be seen a little longer than there is something in it
		var k := "%s:%d" % [id, i]
		if o.parts.get(k, {}).get("stays", false) and spots.things.has(k) and why != "shot":
			spots.things[k].erase("hint")
			spots.things[k].until = s.time + 90.0
			spots.again(k)
		else: spots.drop(k)
	if o.has("ship"):
		spots.drop(o.ship)
		_show(o, "event_lift", ["salvager", [o.at[0], o.at[1] + 15.0, o.at[2]], [o.at[0], o.at[1] + 160.0, o.at[2]]])
	if o.has("beast"): s.part("creatures").remove(o.b, o.beast)
	for x in o.beasts: s.part("creatures").remove(o.b, x)
	var first := ", ".join(o.took.values().slice(0, 3))
	for q in s.players.values():
		if not o.who.has(q.id): continue
		s.part("news").track(q, "event", {})
		if q.b != o.b or _far(q, o.at) > TOLD: continue
		var text := ""
		if why == "shot": text = "Somebody has shot it. Nobody will get a picture of it now."
		elif o.get("lost", 0) > 0: text = "%s have cleared the place and taken %d with them." % [o.e.rival.name, o.lost]
		elif o.took.is_empty(): text = o.e.get("gone", "")
		elif not o.took.has(q.id) and o.e.what in ["things", "site"]: text = "%s got there first." % first
		if text: _say(q, id, o.title, text, 8, _icon(o))
	if o.e.has("next") and dice.randf() < float(o.e.next.chance):
		for q in s.players.values(): if o.who.has(q.id) or o.took.has(q.id):
			if _may(q) and q.b == o.b and _far(q, o.at) < TOLD and fits(Dictionary(o.e.next.get("when", {})), q.b, q.pos):
				happen(q, o.e.next.id)
				break
