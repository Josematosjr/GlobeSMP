extends ServerPart
## The people of the station and of the towns. They follow a plan everybody can work out alone (AlienRound), so the server
## only passes on who is being talked to, remembers whom each player has met, and opens the shops of those who have one.
## Other parts ask who(id) and near(p, id); ids are those of data/aliens.json and data/towns.json.

const NEAR := 9.0 ## blocks
const LONG := 120.0 ## seconds before somebody goes on although the talk was never ended
var busy := {} ## where -> {person -> {player id: until when}}
var _crowds := {} ## where -> [AlienRound]: read when the first player there talks to somebody

func fresh() -> Dictionary: return {"met": []}
func acts() -> Dictionary: return {"aliens_talk": 3, "aliens_trade": 2}

func joined(p: Dictionary) -> void: s.send(p, "aliens_met", mine(p).met)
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
	var w := home(id)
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
	if w != AlienRound.STATION and Towns.at(p.b, p.pos[0], p.pos[2], 60.0) != w: return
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
			if q.id != "" and q.id not in mine(p).met:
				mine(p).met.append(q.id)
				p.dirty = true
				s.send(p, "aliens_met", mine(p).met)
		"aliens_trade":
			if not _near(p, q): return
			if q.card.get("does", "") == "shop": s.part("trade").open(p, q.card.shop, spot(q) if w == AlienRound.STATION else [p.b] + Array(p.pos), q.card.name, "" if w == AlienRound.STATION else w)
			elif q.card.get("does", "") == "trade": s.send(p, "exchange", {"sold": p.sold if p.day == s.today() else 0})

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

func slow(_dt: float) -> void:
	if busy.is_empty(): return
	var now := Time.get_ticks_msec() / 1000.0
	for w in busy.keys(): for i in busy.get(w, {}).keys(): for id in busy.get(w, {}).get(i, {}).keys(): if busy[w][i][id] < now: _end(w, i, id); break
