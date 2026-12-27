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
