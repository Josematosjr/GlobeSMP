extends ServerPart
## Things that lie on the ground: dropped by hand (Q, or out of the inventory) or left over when a bag was full.
## Breaking things never makes any. They don't move and are only looked at when somebody is near, so many of them
## cost next to nothing. They are kept through a restart.

const LIVES := 600.0 ## seconds until one is gone
const GRACE := 300.0 ## and at least this long after a restart
const PER_COLUMN := 48
const MOST := 4000
const SEEN := 2 ## columns around a player whose things they are told about
const GRAB := 1.5
const MERGE := 1.6

var drops_ := {} ## id -> {"b", "pos", "slots": [[item, count, wear]], "until", "by"}
var cells := {} ## Vector3i(body, column x, column z) -> [id, ...]
var rev := {} ## id -> goes up with every change
var from := {} ## id -> where it was thrown from, until everybody near has heard of it
var taker := {} ## id -> peer who picked it up, likewise
var held_off := {} ## id -> [who threw it, when]: they don't get it straight back
var seen := {} ## player id -> {drop id: rev}
var next_id := 1
var news := false
var look := 0.0
var told := {} ## player id -> when they last heard that their bag is full

func start() -> void:
	drops_ = s.store.things("drop")
	var now := Time.get_unix_time_from_system()
	for id in drops_:
		next_id = maxi(next_id, int(id) + 1)
		drops_[id].until = maxf(float(drops_[id].until), now + GRACE)
		_file(id)

func kinds() -> Dictionary: return {"drop": drops_}
func joined(p: Dictionary) -> void: seen.erase(p.id)
func left(p: Dictionary) -> void:
	seen.erase(p.id)
	told.erase(p.id)

func _cell(d: Dictionary) -> Vector3i: return Vector3i(d.b, int(floor(d.pos[0])) >> 5, int(floor(d.pos[2])) >> 5)
func _file(id: String) -> void:
	var k := _cell(drops_[id])
	if not cells.has(k): cells[k] = []
	cells[k].append(id)
	rev[id] = 1
	news = true

func _touch(id: String) -> void:
	rev[id] += 1
	news = true
	s.mark("drop", id)

func _gone(id: String) -> void:
	var k := _cell(drops_[id])
	cells[k].erase(id)
	if cells[k].is_empty(): cells.erase(k)
	drops_.erase(id)
	rev.erase(id)
	held_off.erase(id)
	news = true
	s.mark("drop", id)

## Every thing in the columns that a circle of r blocks touches.
func _near(b: int, x: float, z: float, r: float) -> Array:
	var out := []
	var pl: Dictionary = Data.planets[b]
	var wide: int = pl.width >> 5
	for cz in range(int(floor(z - r)) >> 5, (int(floor(z + r)) >> 5) + 1): for cx in range(int(floor(x - r)) >> 5, (int(floor(x + r)) >> 5) + 1):
		var k := Vector3i(b, posmod(cx, wide) if pl.kind != "station" else cx, cz)
		if cells.has(k): out.append_array(cells[k])
	return out

# ------------------------------------------------------------------ putting things down
func let_go(p: Dictionary, item: String, n: int, wear: int) -> bool:
	var it: Dictionary = Data.item(item)
	if it.get("bound", false):
		s.tell(p, "The %s belongs to you alone. You can't give it away." % it.name, "#ffd27a")
		return false
	if p.b < 0 or p.pos[1] > 254 or not s.world(p.b).is_loaded(int(floor(p.pos[0])), int(floor(p.pos[2]))):
		s.tell(p, "Things can only be dropped on firm ground.", "#ffd27a")
		return false
	var eye := Vector3(0, p.pos[1] + 1.4, 0)
	var dir := Vector3(-sin(p.yaw) * cos(p.pitch), minf(sin(p.pitch), 0.3), -cos(p.yaw) * cos(p.pitch)).normalized()
	var far := 2.6
	var bx := int(floor(p.pos[0])); var bz := int(floor(p.pos[2]))
	eye += Vector3(p.pos[0] - bx, 0, p.pos[2] - bz)
	var hit: Dictionary = s.world(p.b).raycast(bx, bz, eye, dir, far, false)
	if hit.has("x") and Data.fills(hit.id): far = maxf(hit.dist - 0.25, 0.0) # not through walls
	var at := eye + dir * far + Vector3(randf_range(-0.15, 0.15), 0, randf_range(-0.15, 0.15))
	if _put(p.b, bx + at.x, at.y, bz + at.z, item, n, wear, p, [p.pos[0], eye.y - 0.2, p.pos[2]]): return true
	s.tell(p, "Too many things lie here already.", "#ffd27a")
	return false

func spill(p: Dictionary, item: String, n: int, wear: int) -> bool:
	var it: Dictionary = Data.item(item)
	if p.b < 0 or p.pos[1] > 254 or it.get("bound", false) or it.has("vehicle"): return false
	if not s.world(p.b).is_loaded(int(floor(p.pos[0])), int(floor(p.pos[2]))): return false
	if wear < 0: wear = int(it.get("durability", 0))
	while n > 0:
		var some := mini(n, int(it.get("stack", 99)))
		if not _put(p.b, p.pos[0] + randf_range(-0.6, 0.6), p.pos[1] + 0.8, p.pos[2] + randf_range(-0.6, 0.6), item, some, wear, p, [p.pos[0], p.pos[1] + 1.0, p.pos[2]]): return false
		n -= some
	return true

## Something that fell down by itself, such as a torch whose wall is gone.
func lay(b: int, at: Vector3i, item: String, n: int, wear := -1) -> bool: return _put(b, at.x + 0.5, at.y + 0.3, at.z + 0.5, item, n, wear if wear >= 0 else int(Data.item(item).get("durability", 0)), {"id": ""}, [at.x + 0.5, at.y + 0.5, at.z + 0.5])

func _put(b: int, x: float, y: float, z: float, item: String, n: int, wear: int, p: Dictionary, start_: Array) -> bool:
	var pl: Dictionary = Data.planets[b]
	if pl.kind != "station": x = fposmod(x, float(pl.width))
	y = _land(b, x, y, z)
	var now := Time.get_unix_time_from_system()
	var most := int(Data.item(item).get("stack", 99))
	if most > 1:
		for id in _near(b, x, z, MERGE):
			var d: Dictionary = drops_[id]
			var it: Array = d.slots[0]
			if it[0] != item or it[2] != wear or it[1] + n > most or Vector3(Space.wrap_dx(pl, d.pos[0] - x), d.pos[1] - y, d.pos[2] - z).length() > MERGE: continue
			it[1] += n
			d.until = now + LIVES
			held_off[id] = [p.id, now]
			_touch(id)
			return true
	if drops_.size() >= MOST or cells.get(Vector3i(b, int(floor(x)) >> 5, int(floor(z)) >> 5), []).size() >= PER_COLUMN: return false
	var id_ := str(next_id)
	next_id += 1
	drops_[id_] = {"b": b, "pos": [x, y, z], "slots": [[item, n, wear]], "until": now + LIVES, "by": p.id}
	from[id_] = start_
	held_off[id_] = [p.id, now]
	_file(id_)
	s.mark("drop", id_)
	return true

## The height at which something comes to rest: out of the block it is in, down to the first firm one, or onto water.
func _land(b: int, x: float, y: float, z: float) -> float:
	var w: GlobeWorld = s.world(b)
	var bx := int(floor(x)); var bz := int(floor(z))
	var h := clampi(int(floor(y)), 1, 254)
	for i in 4: if Data.fills(maxi(0, w.get_block(bx, h, bz))): h += 1
	while h > 0:
		var id := maxi(0, w.get_block(bx, h - 1, bz))
		if Data.fills(id): break
		if Data.watery(maxi(0, w.get_block(bx, h, bz))) and not Data.watery(maxi(0, w.get_block(bx, h + 1, bz))): return h + 0.85
		h -= 1
	return float(h)

func changed(b: int, x: int, y: int, z: int, _id: int) -> void:
	if cells.is_empty(): return
	var pl: Dictionary = Data.planets[b]
	if pl.kind != "station": x = posmod(x, pl.width)
	for id in cells.get(Vector3i(b, x >> 5, z >> 5), []):
		var d: Dictionary = drops_[id]
		if int(floor(d.pos[0])) != x or int(floor(d.pos[2])) != z or y > d.pos[1] + 1 or y < d.pos[1] - 2: continue
		var h := _land(b, d.pos[0], d.pos[1], d.pos[2])
		if h == d.pos[1]: continue
		d.pos[1] = h
		_touch(id)

# ------------------------------------------------------------------ picking them up, and telling who is near
func step(dt: float) -> void:
	look -= dt
	if cells.is_empty() and seen.is_empty(): return
	var now := Time.get_unix_time_from_system()
	for p in s.players.values(): if p.ready and p.b >= 0 and p.veh == "": _pick(p, now)
	if not news and look > 0: return
	look = 1.0
	news = false
	for p in s.players.values(): if p.ready: _tell(p)
	from.clear()
	taker.clear()

func slow(_dt: float) -> void:
	if drops_.is_empty(): return
	var now := Time.get_unix_time_from_system()
	for id in drops_.keys(): if drops_[id].until < now: _gone(id)

func _pick(p: Dictionary, now: float) -> void:
	var pl: Dictionary = Data.planets[p.b]
	for id in _near(p.b, p.pos[0], p.pos[2], GRAB):
		var d: Dictionary = drops_[id]
		var gap := Vector2(Space.wrap_dx(pl, d.pos[0] - p.pos[0]), d.pos[2] - p.pos[2]).length()
		var up: float = d.pos[1] - p.pos[1]
		if held_off.has(id) and held_off[id][0] == p.id:
			if now - held_off[id][1] < (1.2 if gap > 2.2 else 6.0): continue
			held_off.erase(id)
		if gap > GRAB or up < -1.3 or up > 2.3: continue
		var it: Array = d.slots[0]
		var left_ := Game.add_to(p.inv, it[0], it[1], 0, Game.INV, it[2])
		var got: int = it[1] - left_
		if got <= 0:
			if now - told.get(p.id, 0.0) > 20.0:
				told[p.id] = now
				s.tell(p, "Your bag is full.", "#ffd27a")
			continue
		p.inv_dirty = true
		s.send(p, "got", [it[0], got])
		if d.by != p.id: s.tut(p, "collect", it[0], got)
		if left_ > 0:
			it[1] = left_
			_touch(id)
			continue
		taker[id] = p.peer
		_gone(id)

func _tell(p: Dictionary) -> void:
	var had: Dictionary = seen.get(p.id, {})
	var has := {}
	var add := []
	if p.b >= 0 and p.pos[1] < 400:
		for id in _near(p.b, p.pos[0], p.pos[2], SEEN * 32.0 - 16.0):
			has[id] = rev[id]
			if had.get(id, 0) == rev[id]: continue
			var d: Dictionary = drops_[id]
			add.append([int(id), d.pos[0], d.pos[1], d.pos[2], d.slots[0][0], d.slots[0][1], from.get(id, [])])
	var gone := []
	for id in had: if not has.has(id): gone.append([int(id), taker.get(id, 0)])
	if has.is_empty(): seen.erase(p.id)
	else: seen[p.id] = has
	if add or gone: s.send(p, "drops", [add, gone])
