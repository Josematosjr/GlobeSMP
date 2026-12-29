class_name GameSeats
extends RefCounted
## Games played at a table in the world ("where": "table"): where the table stands, who sits on which chair, and what
## everybody nearby sees of it. Whoever joins is taken to a chair and gets back to where they were at the end, by the
## lending of part_games.gd. The table is a Game Table somebody built, or one that folds out where a game is opened.

const CHAIRS := 6
const ORDER := [0, 3, 1, 4, 2, 5] ## opposite each other first
const FAR := 1.62 ## blocks from the middle of the table to a chair
const SEE := 26.0 ## how far away others see the game
const JOIN := 4.5 ## how close one has to stand to sit down with the key

var hub ## part_games.gd
var s ## the server
var wait := 0.0

func _init(h) -> void:
	hub = h
	s = h.s

# ------------------------------------------------------------------ places
## The middle of the table, on the floor, and which way a chair is.
static func chair(at: Dictionary, i: int) -> Vector3:
	var a := i * TAU / CHAIRS
	return Vector3(at.x + sin(a) * FAR, at.y, at.z + cos(a) * FAR)
static func yaw(i: int) -> float: return wrapf(i * TAU / CHAIRS, -PI, PI)

func _id(b: int, x: float, y: float, z: float) -> int: return s.world(b).get_block(int(floor(x)), int(floor(y)), int(floor(z)))
func _free(b: int, x: float, y: float, z: float) -> bool:
	var id := _id(b, x, y, z)
	return id == 0 or id > 0 and not Data.blocks[id].solid and Data.blocks[id].get("shape", "") != "liquid"
func _floor(b: int, x: float, y: float, z: float) -> bool:
	var id := _id(b, x, y, z)
	return id > 0 and Data.blocks[id].solid

## The chairs one can sit on: with a floor, and no wall in the way.
func chairs(at: Dictionary) -> Array:
	for i in [-1, 1]: for k in [-1, 1]: s.world(at.b).ensure(int(floor(at.x + i * 2.0)) >> 5, int(floor(at.z + k * 2.0)) >> 5)
	return ORDER.filter(func(i):
		var c := chair(at, i)
		return _floor(at.b, c.x, at.y - 0.5, c.z) and [-0.24, 0.24].all(func(x): return [-0.24, 0.24].all(func(z): return _free(at.b, c.x + x, at.y + 0.1, c.z + z) and _free(at.b, c.x + x, at.y + 1.1, c.z + z))))

## The table at this block.
func table_of(b: int, x: int, y: int, z: int, id: int) -> Dictionary:
	var r := Pieces.root(Vector3i(x, y, z), id)
	var all: Array = Data.blocks[id].get("at", [Vector3i.ZERO])
	var mid := Vector3.ZERO
	for q in all: mid += Vector3(Pieces.around(q, Data.blocks[id].get("turn", 0))) / all.size()
	return {"b": b, "x": r.x + mid.x + 0.5, "y": float(r.y), "z": r.z + mid.z + 0.5, "prop": false}

func round_at(at: Dictionary) -> Round:
	for r in hub.rounds.values(): if r.at.get("b", -9) == at.b and Vector3(Space.wrap_dx(Data.planets[at.b], r.at.x - at.x), r.at.y - at.y, r.at.z - at.z).length() < 3.0: return r
	return null

## A place for a game that was opened from the menu: a free Game Table nearby, or level ground for one that folds out.
func place(p: Dictionary) -> Dictionary:
	if p.b < 0: return {}
	var w: GlobeWorld = s.world(p.b)
	var x0 := int(floor(p.pos[0]))
	var z0 := int(floor(p.pos[2]))
	var y0 := int(floor(p.pos[1] + 0.2))
	for i in [-1, 1]: for k in [-1, 1]: w.ensure((x0 + i * 9) >> 5, (z0 + k * 9) >> 5)
	var best := {}
	var most := 0.0
	var look := Vector2(-sin(p.yaw), -cos(p.yaw))
	for y in [y0, y0 - 1, y0 + 1]: for x in range(x0 - 7, x0 + 8): for z in range(z0 - 7, z0 + 8):
		var id := w.get_block(x, y, z)
		if id > 0 and Data.blocks[id].get("use", "") == "games":
			var t := table_of(p.b, x, y, z, id)
			if round_at(t) == null and chairs(t).size() > 1: return t
	for y in [y0, y0 - 1, y0 + 1]: for x in range(x0 - 5, x0 + 7): for z in range(z0 - 5, z0 + 7):
		var off := Vector2(x - p.pos[0], z - p.pos[2])
		var score := 100.0 - off.length() * 1.5 + off.normalized().dot(look) * 4.0 - absf(y - y0) * 6.0
		if score + 60.0 <= most: continue
		if not _level(p.b, x, y, z): continue
		var t := {"b": p.b, "x": float(x), "y": float(y), "z": float(z), "prop": true}
		var n := chairs(t).size()
		if n < 2 or round_at(t): continue
		score += n * 10.0
		if score <= most: continue
		for i in range(-3, 3): for k in range(-3, 3): if absi(i * 2 + 1) + absi(k * 2 + 1) < 9: # open to all sides, and no flowers through the table
			for h in 2: if w.get_block(x + i, y + h, z + k) != 0: score -= 1.0 if _free(p.b, x + i, y + h, z + k) else 4.0
		if score > most:
			most = score
			best = t
	return best

func _level(b: int, x: int, y: int, z: int) -> bool:
	for i in 2: for k in 2:
		if not _floor(b, x - i, y - 1, z - k) or not _free(b, x - i, y, z - k) or not _free(b, x - i, y + 1, z - k): return false
	return true

# ------------------------------------------------------------------ sitting down
## Right click or the key at a table.
func use(p: Dictionary, at: Dictionary) -> void:
	var r := round_at(at)
	if r == null: hub.open(p, "orbit", at)
	elif r.phase == Games.LOBBY: hub.join(p, r)
	else: s.tell(p, "They are playing. You can watch from here and join the next game.")

func seat(r: Round, q: Dictionary) -> bool:
	for i in r.chairs: if not r.seats.any(func(x): return x != q and x.get("chair", -1) == i):
		q.chair = i
		return true
	return false

func sit(r: Round, p: Dictionary) -> void:
	var c := chair(r.at, r.seat(p.id).chair)
	hub.lend(p, r, {"b": r.at.b, "pos": [c.x, c.y, c.z], "yaw": yaw(r.seat(p.id).chair)})

# ------------------------------------------------------------------ who sees it
## Once a second: who came close, and who left. Everybody near gets the table, those who play too.
func step(dt: float) -> void:
	wait -= dt
	if wait > 0: return
	wait = 0.7
	for r in hub.rounds.values():
		if r.at.is_empty(): continue
		var now := {}
		var planet: Dictionary = Data.planets[r.at.b]
		for p in s.players.values(): if p.ready and p.started and p.b == r.at.b and absf(p.pos[2] - r.at.z) < SEE and absf(Space.wrap_dx(planet, p.pos[0] - r.at.x)) < SEE and absf(p.pos[1] - r.at.y) < SEE:
			now[p.id] = true
			if not r.near.has(p.id): _show(r, p)
		for id in r.near: if not now.has(id) and s.by_id.has(id): s.send(s.by_id[id], "board", {"k": "gone", "id": r.id})
		r.near = now

func _show(r: Round, p: Dictionary) -> void:
	s.send(p, "board", {"k": "set", "id": r.id, "game": r.game.id, "at": r.at, "phase": r.phase, "now": r.board(),
		"seats": r.seats.map(func(q): return {"id": q.id, "name": q.name, "bot": q.bot, "state": q.state, "ready": q.ready, "chair": q.get("chair", 0), "peer": s.by_id[q.id].peer if s.by_id.has(q.id) else 0})})

## The people around the table changed, or the game went on.
func changed(r: Round) -> void: if not r.at.is_empty(): for id in r.near: if s.by_id.has(id): _show(r, s.by_id[id])
func tell(r: Round, k: String, d: Dictionary) -> void:
	for id in r.near: if s.by_id.has(id): s.send(s.by_id[id], "board", d.merged({"k": k, "id": r.id}))
func close(r: Round) -> void: if not r.at.is_empty(): tell(r, "gone", {})

func emote(p: Dictionary, n: int) -> void:
	var r: Round = hub.round_of(p)
	if r == null or r.at.is_empty() or n < 0 or n >= Games.EMOTES.size() or r.seat(p.id).is_empty() or Time.get_ticks_msec() - int(p.get("emoted", -9999)) < 900: return
	p.emoted = Time.get_ticks_msec()
	tell(r, "emote", {"chair": r.seat(p.id).chair, "n": n})
