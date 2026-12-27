class_name Games
extends RefCounted
## Which group games there are, and the rules that server and client share. CONTRACTS.md section 8.
##
## A new game is one entry in data/games.json (or data/games.<part>.json) and two files found by its id:
## scripts/server/round_<id>.gd, "extends Round", and scripts/client/game_<id>.gd, "extends GameView".

enum {LOBBY, COUNT, PLAY, RESULTS}
const PHASES := ["Waiting for players", "Starting", "Playing", "Results"]
const COUNTDOWN := 5.0 ## seconds
const SHOW_RESULTS := 14.0
const AWAY := 90.0 ## a place is kept this long for somebody who lost the connection
static var haste := 6.0 if "--quick" in OS.get_cmdline_user_args() else 1.0 ## only for tests: waiting and thinking take a sixth of the time
const CREW := ["Tamsin", "Orrel", "Vesk", "Ilo", "Marrow", "Pim", "Sable", "Quill", "Hodge", "Nerys", "Bram", "Zuri"] ## names of players run by the server

const EMOTES := [["wave", "Hello!"], ["laugh", "Ha ha!"], ["think", "Hmm..."], ["clap", "Well played!"]] ## at a table: a movement and what stands over the head

static var _data := {}
static func data() -> Dictionary:
	if _data.is_empty():
		_data = Data.read_json("games")
		_data.by_id = {}
		for g in _data.games: _data.by_id[g.id] = g
	return _data
static func all() -> Array: return data().games
static func info(id: String) -> Dictionary: return data().by_id.get(id, {})

## The options of a game with the usual choice for each.
static func usual(g: Dictionary) -> Dictionary:
	var out := {}
	for o in g.get("options", []): out[o.id] = o.list[int(o.use)][0] if o.list[int(o.use)] in choices(o) else choices(o)[0][0]
	return out

## The choices of an option here: courses that are left out on this server are not offered.
static func choices(o: Dictionary) -> Array:
	var out: Array = o.list if o.id != "course" or Race.off.is_empty() else o.list.filter(func(q): return not Race.off.has(q[0]))
	return out if out else o.list # racing changes no block, so this is only not nice

## Is this one of the choices that an option has?
static func may(g: Dictionary, id: String, value: Variant) -> bool:
	for o in g.get("options", []): if o.id == id: return choices(o).any(func(c): return typeof(c[0]) in [TYPE_FLOAT, TYPE_INT] and (value is float or value is int) and is_equal_approx(float(c[0]), float(value)) or c[0] is String and value is String and c[0] == value)
	return false

static func label(g: Dictionary, id: String, value: Variant) -> String:
	for o in g.get("options", []): if o.id == id: for c in o.list: if str(c[0]) == str(value): return c[1]
	return str(value)

## Who gets how much of the pot. ranks: [{id, place}], place 1 is best; several can share a place.
static func shares(pot: int, split: Array, ranks: Array) -> Dictionary:
	var out := {}
	if pot <= 0 or ranks.is_empty(): return out
	var by := {}
	for r in ranks:
		if not by.has(int(r.place)): by[int(r.place)] = []
		by[int(r.place)].append(r.id)
	var places := by.keys()
	places.sort()
	var given := 0
	var at := 0 # how many are placed before this group
	for pl in places:
		var part := 0.0
		for i in by[pl].size(): if at + i < split.size(): part += float(split[at + i])
		at += by[pl].size()
		var each := int(floor(pot * part / by[pl].size()))
		if each <= 0: continue
		for id in by[pl]:
			out[id] = each
			given += each
	out[by[places[0]][0]] = out.get(by[places[0]][0], 0) + pot - given # what doesn't divide evenly
	return out

# ------------------------------------------------------------------ where they are played
static var anywhere := "--games-anywhere" in OS.get_cmdline_user_args() ## only for tests: no need to go there
static var _doors := []
## The stands in the world where games are opened and joined: [{id, game, b, at: [x, y, z], yaw, name, where}]. y is -1
## where the ground decides. A race has one at the first gate of each course, with "options" that are settled there.
static func doors() -> Array:
	if _doors.is_empty():
		for d in data().get("doors", []): _doors.append(d.merged({"id": d.game, "b": Station.body() if d.world == "station" else Data.planet_index[d.world]}))
		for q in Race.all():
			var a := Vector2(q.gates[0][0], q.gates[0][1])
			var on := (Vector2(q.gates[1][0], q.gates[1][1]) - a).normalized()
			var at := a - on * 22.0 + on.orthogonal() * 9.0 # beside the grid, where nobody drives
			_doors.append({"id": "race:" + q.id, "game": "race", "world": q.world, "b": Data.planet_index[q.world], "at": [at.x, -1, at.y], "yaw": atan2(-on.x, -on.y), "name": q.name, "where": "%s, %s" % [{"air": "By ship", "sea": "By hovercraft", "land": "By rover"}[q.kind], Data.planets[Data.planet_index[q.world]].name], "text": q.text, "sea": q.kind == "sea", "options": {"course": q.id}})
	return _doors.filter(func(d): return not Race.off.has(d.get("options", {}).get("course", "")))
static func door(id: String) -> Dictionary:
	for d in doors(): if d.id == id: return d
	return {}

## The Game Table closest to somebody at pos on world b, as a door. On a world without one: the one in the Commons.
static func table(b: int, pos: Array) -> Dictionary:
	var best := {}
	var least := INF
	var all := []
	if b == Station.body(): for q in data().tables: all.append([q, "Meridian Station"])
	elif b >= 0: for t in Towns.all().values(): if Data.planet_index[t.world] == b: for q in t.get("tables", []): all.append([q, t.name])
	for q in all:
		var far := Vector2(Space.wrap_dx(Data.planets[b], q[0][0] - pos[0]), q[0][2] - pos[2]).length()
		if far < least:
			least = far
			best = {"b": b, "at": q[0], "where": q[1]}
	if best.is_empty(): best = {"b": Station.body(), "at": data().tables[4], "where": "The Commons, Meridian Station"}
	return best.merged({"id": "orbit", "game": "orbit", "name": "Game Table"})
