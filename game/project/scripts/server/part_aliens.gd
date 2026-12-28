extends ServerPart
## The people of the station and of the towns. They follow a plan everybody can work out alone (AlienRound), so the server
## only passes on who is being talked to, remembers whom each player has met, and opens the shops of those who have one.
## Other parts ask who(id) and near(p, id); ids are those of data/aliens.json and data/towns.json.

const NEAR := 9.0 ## blocks
const LONG := 120.0 ## seconds before somebody goes on although the talk was never ended
var busy := {} ## where -> {person -> {player id: until when}}
var _crowds := {} ## where -> [AlienRound]: read when the first player there talks to somebody

## known: person -> {"p": how well they know the player, "day": when they last did something together, "n": how often that day,
## "last": what, "thing": which item, "gift": the day of the last present}
func fresh() -> Dictionary: return {"met": [], "known": {}}
func acts() -> Dictionary: return {"aliens_talk": 3, "aliens_trade": 2}

func joined(p: Dictionary) -> void:
	s.send(p, "aliens_met", mine(p).met)
	if mine(p).get("known", {}).size(): s.send(p, "aliens_known", mine(p).known)
func left(p: Dictionary) -> void:
	for w in busy.keys(): for i in busy[w].keys(): _end(w, i, p.id)

func crowd(where: String) -> Array[AlienRound]:
	if not _crowds.has(where): _crowds[where] = AlienRound.everybody(where)
	return _crowds[where]

static func home(id: String) -> String: return id.get_slice("/", 0) if id.contains("/") else AlienRound.STATION
static func body(where: String) -> int: return Station.body() if where == AlienRound.STATION else int(Data.planet_index[Towns.of(where).world])
static func spot(a: AlienRound) -> Array: ## [body, x, y, z]
	var t := Towns.of(a.where)
	return [body(a.where), a.pos.x + float(t.get("x", 0.0)), a.pos.y, a.pos.z + float(t.get("z", 0.0))]

func _named(id: String) -> AlienRound:
	var w := Towns.crowd(home(id))
	if w != AlienRound.STATION and Towns.of(w).is_empty(): return null
	for a in crowd(w): if a.id == id: return a
	return null

## Somebody with a name: {"id", "name", "title", "job", "where", "b", "pos"} and "awake", or nothing.
func who(id: String) -> Dictionary:
	var a := _named(id)
	if a == null: return {}
	a.go(s.time)
	var at := spot(a)
	return {"id": id, "name": a.card.name, "title": a.card.title, "job": a.job, "where": a.where, "b": at[0], "pos": at.slice(1), "awake": a.doing() != "home"}
func near(p: Dictionary, id: String) -> bool:
	var a := _named(id)
	return a != null and p.b == body(a.where) and _near(p, a)

func act(p: Dictionary, kind: String, a: Array) -> void:
	var w = a[-1]
	if not w is String or (w != AlienRound.STATION and Towns.of(w).is_empty()) or p.b != body(w): return
	if w != AlienRound.STATION and Towns.folk(p.b, p.pos[0], p.pos[2], 60.0) != w: return
	var people := crowd(w)
	if not (a[0] is int) or a[0] < 0 or a[0] >= people.size(): return
	var i: int = a[0]
	var q := people[i]
	match kind:
		"aliens_talk":
			if a[1] is bool and not a[1]: return _end(w, i, p.id)
			if not _near(p, q): return
			if not busy.has(w): busy[w] = {}
			if not busy[w].has(i): busy[w][i] = {}
			busy[w][i][p.id] = Time.get_ticks_msec() / 1000.0 + LONG
			_news(w, i)
			_meet(p, q)
			if q.id != "":
				_present(p, q)
				remember(p, q.id, "", "", 1)
		"aliens_trade":
			if not _near(p, q): return
			p.keeper = q.id
			if q.card.get("shop", "") == "barber": return _chair(p, q)
			if q.card.get("does", "") == "shop": s.part("trade").open(p, q.card.shop, spot(q) if w == AlienRound.STATION else [p.b] + Array(p.pos), q.card.name, "" if w == AlienRound.STATION else w)
			elif q.card.get("does", "") == "trade": s.send(p, "exchange", {"sold": p.sold if p.day == s.today() else 0})

func _meet(p: Dictionary, q: AlienRound) -> void:
	if q.id == "" or q.id in mine(p).met: return
	mine(p).met.append(q.id)
	p.dirty = true
	s.send(p, "aliens_met", mine(p).met)
	s.did(p, "met", q.id)

# ---------------------------------------------------------------- barbers
const CHAIR := 7 ## blocks between a barber and their chairs

## A barber takes the player straight to the closest free chair. Sitting in it is what starts the haircut, see _seated().
func _chair(p: Dictionary, q: AlienRound) -> void:
	var at := spot(q)
	if q.where == AlienRound.STATION: # the two chairs beside them are part of the station, see salon() in tools/station/decor.py
		for x in [2.3, -2.3]: if s.part("home").seat_at(p, Vector3(at[1], at[2] + 0.7, at[3]) + Basis(Vector3.UP, q.yaw) * Vector3(x, 0, 0.15), q.yaw + PI, "barber_chair"): return
		return s.tell(p, "Both chairs are taken. You are next.", "#ffd27a")
	var w: GlobeWorld = s.world(p.b)
	var best := Vector3i.MAX
	var far := INF
	var all := 0
	for dy in [0, -1, 1]: for dx in range(-CHAIR, CHAIR + 1): for dz in range(-CHAIR, CHAIR + 1):
		var c := Vector3i(posmod(floori(at[1]) + dx, Data.planets[p.b].width), floori(at[2] + 0.1) + dy, floori(at[3]) + dz)
		if Pieces.of(maxi(0, w.get_block(c.x, c.y, c.z))).get("of", "") != "barber_chair": continue
		all += 1
		var d := Vector2(dx, dz).length() + absi(dy) * 3.0
		if d >= far or s.part("home").taken(p.b, c): continue
		far = d
		best = c
	if far < INF: s.part("home").seat(p, best)
	elif all: s.tell(p, "%s has somebody in the chair. You are next." % q.card.name, "#ffd27a")
	else: s.tell(p, "%s is on a break. The chair is free again when they are back at work." % q.card.name, "#ffd27a")

## Somebody sat down in a barber's chair, by themselves or led there.
func _seated(p: Dictionary) -> void:
	var w := AlienRound.STATION if p.b == Station.body() else Towns.folk(p.b, p.pos[0], p.pos[2], 60.0)
	if w == "": return
	var best: AlienRound = null
	var far := CHAIR * 1.5
	for q in crowd(w):
		if q.card.get("shop", "") != "barber": continue
		q.go(s.time)
		if q.doing() == "home": continue
		var at := spot(q)
		var d := Vector3(Space.wrap_dx(Data.planets[p.b], p.pos[0] - at[1]), p.pos[1] - at[2], p.pos[2] - at[3]).length()
		if d < far:
			far = d
			best = q
	if best: _cut(p, best)

func _cut(p: Dictionary, q: AlienRound) -> void:
	p.keeper = q.id
	_meet(p, q)
	remember(p, q.id, "", "", 1)
	s.part("trade").open(p, "barber", [p.b] + Array(p.pos), q.card.name, "" if q.where == AlienRound.STATION else q.where)

## A person who was stopped by a talk is a little behind the plan: walkers are given more room than those who stay.
func _near(p: Dictionary, a: AlienRound) -> bool:
	a.go(s.time)
	var at := spot(a)
	return Vector3(Space.wrap_dx(Data.planets[p.b], p.pos[0] - at[1]), p.pos[1] - at[2], p.pos[2] - at[3]).length() < NEAR + (0.0 if a.acts[0][9].is_empty() else 40.0)

func _end(w: String, i: int, id: String) -> void:
	if not busy.has(w) or not busy[w].has(i) or not busy[w][i].has(id): return
	busy[w][i].erase(id)
	if busy[w][i].is_empty(): busy[w].erase(i)
	if busy[w].is_empty(): busy.erase(w)
	_news(w, i)

func _news(w: String, i: int) -> void:
	var b := body(w)
	for q in s.players.values(): if q.b == b: s.send(q, "aliens_busy", [i, busy.get(w, {}).has(i), w])

# ---------------------------------------------------------------- memory
## Somebody will think of this. what: "buy", "sell", "salon", ... or "" for a talk. At most four points a day from each person.
func remember(p: Dictionary, id: String, what: String, thing: String, points: int) -> void:
	var m := mine(p)
	if not m.has("known"): m.known = {}
	var k: Dictionary = m.known.get_or_add(id, {"p": 0, "day": 0, "n": 0})
	if k.day != s.today():
		k.day = s.today()
		k.n = 0
		k.erase("talk")
	if what == "" and k.get("talk", false): return
	if what == "": k.talk = true
	points = mini(points, 4 - int(k.n))
	k.n += points
	k.p += points
	if what != "":
		k.last = what
		k.thing = thing
	p.dirty = true
	s.send(p, "aliens_known", {id: k})

func did(p: Dictionary, what: String, id: String, _n: int) -> void:
	match what:
		"sit": if id == "barber_chair": _seated(p)
		"buy", "sell", "salon", "meal", "room", "repair":
			var d: Trade.Stand = s.part("trade").stand(p)
			if d == null or p.get("keeper", "") == "" or not s.part("trade").near(p): return
			var it: Dictionary = AlienRound.cast(Towns.crowd(home(p.keeper))).get(p.keeper, {})
			if it.get("name", "") != d.name: return
			remember(p, p.keeper, "clothes" if id == "clothes" else what, id if what in ["buy", "sell"] else "", 1)
		"round": for q in Towns.of(id).get("people", []): remember(p, q.id, "round", "", 3)
		"quest":
			var desk := Quests.desk(Quests.get_quest(id)) if not id.begins_with("job:") and Quests.get_quest(id).size() else ""
			if desk.begins_with("person:"): remember(p, desk.substr(7), "", "", 4)

## A friend has something small put aside, once a day in each town.
func _present(p: Dictionary, q: AlienRound) -> void:
	var known: Dictionary = mine(p).get("known", {})
	if Gossip.level(known.get(q.id, {})) < 3 or q.card.get("does", "") != "shop": return
	for id in known: if home(id) == q.where and known[id].get("gift", 0) == s.today(): return
	var d := Trade.Stand.from({"id": q.card.shop, "place": "" if q.where == AlienRound.STATION else q.where, "world": Data.planets[p.b].id, "day": s.today()})
	var list := d.goods().filter(func(g): return Trade.worth(g[0]) > 0.0 and Trade.worth(g[0]) <= 9.0)
	var item: String = list[hash("%s %d" % [q.id, s.today()]) % list.size()][0] if list.size() else "bread"
	if Game.add_to(p.inv, item, 1) > 0: return # no room
	known[q.id].gift = s.today()
	p.inv_dirty = true
	p.dirty = true
	s.send(p, "aliens_gift", [q.i, item])

# ---------------------------------------------------------------- the watch
const WATCH := 48.0 ## blocks from which a guard sees danger and shoots
const SCARE := 20.0 ## seconds people stay down because of something that neither hunts nor gets hit
var _loaded := {} ## guard -> when they can shoot again
var _danger := {} ## creature -> [when it last hunted, was hit or came, its health then, when it was last seen]
var _watch := 0.0

## Guards of a town shoot at what hunts people there. Nothing is looked at where no player is.
func _guard(dt: float) -> void:
	_watch -= dt
	if _watch > 0.0: return
	_watch = 1.0
	var now := Time.get_ticks_msec() / 1000.0
	var seen := {}
	for p in s.players.values():
		if not p.ready or p.b < 0 or not s.beasts.has(p.b): continue
		var w := Towns.at(p.b, p.pos[0], p.pos[2], 24.0)
		if w == "": continue
		for q in s.part("creatures").near(p.b, p.pos, 36.0):
			if seen.has(q[0]) or not Creatures.enemy(Data.animals[q[1].kind]): continue
			seen[q[0]] = true
			var a: Dictionary = q[1]
			var aim := [a.x, a.y + Creatures.tall(Data.animals[a.kind]) * 0.6, a.z]
			var best: AlienRound = null
			var far := WATCH
			for o in crowd(w):
				if o.job != "patrol": continue
				o.go(s.time)
				if o.doing() == "home": continue
				var at := spot(o)
				var d := Vector3(Space.wrap_dx(Data.planets[p.b], a.x - at[1]), a.y - at[2], a.z - at[3]).length()
				if _loaded.get(w + str(o.i), 0.0) > now: d += WATCH * 0.5 # somebody who is ready goes first
				if d < far or (best == null and d < WATCH * 1.5):
					far = d
					best = o
			var shot := false
			if best and _loaded.get(w + str(best.i), 0.0) <= now: shot = _fire(p.b, spot(best), aim)
			if shot: _loaded[w + str(best.i)] = now + 1.4
			# people only stay down as long as something is going on
			var h: Array = _danger.get(q[0], [])
			if h.is_empty() or a.hp < h[1] or a.mood not in ["roam", "leave"]: h = [now, a.hp, now]
			h[2] = now
			_danger[q[0]] = h
			if now - h[0] > SCARE: continue
			for r in s.players.values(): if r.ready and r.b == p.b: s.send(r, "aliens_alarm", [w, best.i if best else -1, a.x, a.y, a.z])
	for id in _danger.keys(): if now - _danger[id][2] > 60.0: _danger.erase(id)

## A guard shoots. Behind a wall or on a roof: over the top instead. False when there is no way at all.
func _fire(b: int, at: Array, aim: Array) -> bool:
	var from := [at[1], at[2] + 1.45, at[3]]
	if not _open_line(b, from, aim):
		var side := Vector3(Space.wrap_dx(Data.planets[b], from[0] - aim[0]), 0, from[2] - aim[2]).limit_length(4.0)
		from = [aim[0] + side.x, aim[1] + 8.0, aim[2] + side.z]
		if not _open_line(b, from, aim): return false
	var to := Vector3(Space.wrap_dx(Data.planets[b], aim[0] - from[0]), aim[1] - from[1], aim[2] - from[2]).normalized()
	s.part("combat").shoot(b, from, to * 95.0, "bolt", {"foe": func(_q): return false, "name": "the town guard"})
	return true

## Nothing solid between two places?
func _open_line(b: int, from: Array, to: Array) -> bool:
	var way := Vector3(Space.wrap_dx(Data.planets[b], to[0] - from[0]), to[1] - from[1], to[2] - from[2])
	var at := Vector3(from[0] - floorf(from[0]), from[1], from[2] - floorf(from[2]))
	return s.world(b).raycast(floori(from[0]), floori(from[2]), at, way, maxf(0.0, way.length() - 0.3), false).is_empty()

func slow(dt: float) -> void:
	_guard(dt)
	if busy.is_empty(): return
	var now := Time.get_ticks_msec() / 1000.0
	for w in busy.keys(): for i in busy.get(w, {}).keys(): for id in busy.get(w, {}).get(i, {}).keys(): if busy[w][i][id] < now: _end(w, i, id); break
