extends ServerPart
## Furniture, doors and beds: putting them down, opening, sitting, storage, dyeing, and the bed a player comes back to.
## What a piece is and how its ways belong together: pieces.gd. The pieces themselves are blocks, so they are saved,
## sent and protected like everything else people build.

const HEAR := 24.0 ## how far a piano carries, in blocks

var beds := {} ## "body:x:y:z" -> [player ids], of people who are here now
var seats := {} ## "body:x:y:z" -> {which of its places: player id}
var noise := {} ## player id -> when they last made a sound
var lids := {} ## box -> [body, place] of chests that somebody has open
var falling: Array = [] ## [body, place] of torches whose wall or floor went away

func acts() -> Dictionary: return {"home_place": 5, "home_sit": 3, "home_up": 0, "home_note": 4, "home_key": 0}

func act(p: Dictionary, kind: String, a: Array) -> void:
	if p.b < 0 or p.veh != "": return
	match kind:
		"home_place": _place(p, Vector3i(int(a[0]), int(a[1]), int(a[2])), posmod(int(a[3]), 4), int(a[4]))
		"home_sit": _sit(p, int(a[0]), int(a[1]), int(a[2]))
		"home_up": _up(p)
		"home_key": _cut_key(p)
		"home_note": _note(p, int(a[0]), int(a[1]), int(a[2]), int(a[3]))

func key(b: int, at: Vector3i) -> String: return "%d:%d:%d:%d" % [b, posmod(at.x, Data.planets[b].width), at.y, at.z]

# ---------------------------------------------------------------- building
func _place(p: Dictionary, at: Vector3i, turn: int, flip: int) -> void:
	var slot = p.inv[p.slot]
	var it: Dictionary = Data.item(slot[0]) if slot else {}
	var b: Dictionary = Data.blocks[Data.bid(it.places)] if it.has("places") else {}
	if not b.get("piece", false): return s.undo(p, at.x, at.y, at.z)
	flip = 2 if flip == 2 and b.get("eighths", false) else (1 if flip else 0)
	var w: GlobeWorld = s.near_world(p, at.x, at.y, at.z)
	if b.get("hold", false):
		var how := Pieces.hold(w, b.id, at, turn, flip)
		if how.is_empty(): return s.undo(p, at.x, at.y, at.z)
		turn = how[0]
		flip = how[1]
	if b.get("lock", "") == "nation" and p.nation == "":
		s.tell(p, "A nation chest needs a nation. Press [key:N] to join or found one.", "#ffd27a")
		return s.undo(p, at.x, at.y, at.z)
	var cells := Pieces.plan(b.id, at, turn, flip)
	var old := w.get_block(at.x, at.y, at.z)
	if b.has("slab") and old > 0 and Data.blocks[old].get("of") == b.id: cells = [[at, Data.bid(b.cut)]] # the other half
	var no := false
	var why := ""
	var back := []
	for q in cells:
		var c: Vector3i = q[0]
		var was := w.get_block(c.x, c.y, c.z)
		if was < 0 and s.reach_ok(p, at.x, at.y, at.z):
			w.ensure(c.x >> 5, c.z >> 5)
			was = w.get_block(c.x, c.y, c.z)
		if was < 0 or c.y < 1 or c.y > 254 or not s.reach_ok(p, at.x, at.y, at.z): no = true
		elif not Pieces.gives_way(was) and Data.blocks[q[1]].shape == "model": no = true
		elif not s.may_place(p, c.x, c.y, c.z, q[1]): no = true
		elif Data.blocks[q[1]].solid and s.yard.in_way(p.b, c.x, c.y, c.z):
			no = true
			why = "A ship is coming through here. Wait until it has landed."
		if no: break
		if Data.blocks[was].get("thin", false): back.append(Data.blocks[was].of if Data.blocks[was].has("of") else Data.blocks[was].id)
	if not no and _crowded(p.b, cells): no = true
	if no:
		if why: s.tell(p, why, "#ffd27a")
		for q in cells: s.undo(p, q[0].x, q[0].y, q[0].z)
		return
	for q in cells: s.set_block(p.b, q[0].x, q[0].y, q[0].z, q[1])
	if b.get("use", "") in ["chest", "furnace"]:
		var k := _box(p.b, at, b)
		if b.has("lock"): _lock(p, s.boxes[k], b.lock)
	if p.mode != "creative":
		Game.take_slot(p.inv, p.slot, 1)
		p.inv_dirty = true
		for id in back: s.give(p, id, 1)
	for q in s.parts: q.placed(p, at.x, at.y, at.z, cells[0][1])
	s.tut(p, "place", it.id, 1)

## Does somebody stand where these cells become solid?
func _crowded(b: int, cells: Array) -> bool:
	if cells.is_empty(): return false
	for q in s.nearby.people(b, [cells[0][0].x, cells[0][0].y, cells[0][0].z], 12.0):
		if not q.ready or q.b != b or q.veh != "": continue
		for c in cells:
			var o := Vector3(Space.wrap_dx(Data.planets[b], q.pos[0] - c[0].x), q.pos[1] - c[0].y, q.pos[2] - c[0].z)
			if absf(o.x) < 3 and absf(o.z) < 3 and absf(o.y) < 4 and Pieces.touches(c[1], o): return true
	return false

func _box(b: int, at: Vector3i, d: Dictionary) -> String:
	var k := key(b, at)
	if not s.boxes.has(k):
		var list := []
		list.resize(3 if d.use == "furnace" else int(d.get("slots", 27)))
		s.boxes[k] = {"type": d.use, "slots": list, "burn": 0.0, "prog": 0.0}
		s.mark("box", k)
	return k

## Whoever puts down a chest with a lock owns it. Who it opens for: access.gd.
func _lock(p: Dictionary, box: Dictionary, kind: String) -> void:
	box.merge({"lock": kind, "owner": p.id, "by": p.name}, true)
	match kind:
		"nation": box.merge({"nation": p.nation, "nation_name": s.nations.all[p.nation].name}, true)
		"key":
			s.next_id += 1
			box.number = s.next_id
			s.give(p, "chest_key", 1, box.number)

## Another key for the key chest somebody looks into, from a blank one.
func _cut_key(p: Dictionary) -> void:
	var box: Dictionary = s.boxes.get(p.box, {})
	if not box.has("number") or not s.access.opens(p, box): return
	if Game.count_of(p.inv, "blank_key") < 1: return s.tell(p, "You need a blank key. Two are made from an iron ingot.", "#ffd27a")
	Game.take_from(p.inv, "blank_key", 1)
	s.give(p, "chest_key", 1, box.number)

## One part of a larger piece was broken: the rest goes too, with whatever was inside.
func broken(p: Dictionary, x: int, y: int, z: int, id: int, _held: Dictionary) -> void:
	_fall(p)
	var d := Pieces.of(id)
	if not d.has("at") or d.at.size() < 2: return
	var at := Vector3i(x, y, z)
	var k := key(p.b, Pieces.root(at, id))
	if s.boxes.has(k):
		for q in s.boxes[k].slots: if q: s.give(p, q[0], q[1], q[2])
		s.boxes.erase(k)
		s.mark("box", k)
	for c in Pieces.cells(s.world(p.b), at, id): if c[0] != at: s.gone(p.b, c[0].x, c[0].y, c[0].z, c[1])
	_fall(p)

func apply(p: Dictionary, x: int, y: int, z: int, id: int, item: Dictionary) -> bool: # dye
	var d := Pieces.of(id)
	if not d.has("dye") or not item.id.ends_with("_dye"): return false
	var to: String = item.id.trim_suffix("_dye") + d.get("of", d.id).trim_prefix(d.dye)
	if not Data.block_id.has(to) or to == d.get("of", d.id): return true
	var at := Vector3i(x, y, z)
	var cells := Pieces.cells(s.world(p.b), at, id)
	for c in cells: if not s.may_break(p, c[0].x, c[0].y, c[0].z, c[1]): return true
	for c in cells:
		var m: Dictionary = Data.blocks[c[1]]
		s.set_block(p.b, c[0].x, c[0].y, c[0].z, Pieces.num(to, m.get("turn", 0), m.get("cell", 0), m.get("lit", 0), m.get("flipped", 0)))
	if p.mode != "creative":
		Game.take_slot(p.inv, p.slot, 1)
		p.inv_dirty = true
	return true

# ---------------------------------------------------------------- using
func use(p: Dictionary, x: int, y: int, z: int, id: int) -> bool:
	var d := Pieces.of(id)
	if d.is_empty() or not d.has("use"): return false
	var at := Vector3i(x, y, z)
	match d.use:
		"door", "lamp":
			if not _may(p, at, "use"): return true
			_toggle(p, at, id)
		"chest", "furnace":
			if not _may(p, at, "open"): return true
			if d.has("lid") and Pieces.covered(s.world(p.b), at):
				s.tell(p, "The lid can't open. There is a block on top of it.", "#ffd27a")
				return true
			var k := _box(p.b, Pieces.root(at, id), d)
			s.look_into(p, k)
			s.send(p, "box", [k, s.boxes[k], true])
		"bed":
			_bed(p, Pieces.root(at, id))
			_sit(p, x, y, z)
		_: return false # another part knows what it does
	return true

# ---------------------------------------------------------------- lids, fires and torches
## Everybody near sees the lid of a chest move. It is only a picture: the block in the world stays the same.
func _lid(l: Array, open: int) -> void:
	for q in s.players.values(): if q.ready and q.b == l[0] and Vector3(Space.wrap_dx(Data.planets[l[0]], q.pos[0] - l[1].x), q.pos[1] - l[1].y, q.pos[2] - l[1].z).length() < 64.0: s.send(q, "home_lid", [l[0], l[1].x, l[1].y, l[1].z, open])

func opened(p: Dictionary, k: String) -> void:
	if lids.has(k) or not s.boxes.has(k) or s.boxes[k].type != "chest": return
	var at := _place_of(k)
	if not Pieces.of(s.world(p.b).get_block(at.x, at.y, at.z)).has("lid"): return
	lids[k] = [p.b, at]
	_lid(lids[k], 1)

func closed(_p: Dictionary, k: String) -> void:
	if not lids.has(k) or s.players.values().any(func(q): return q.box == k): return
	_lid(lids[k], 0)
	lids.erase(k)

func _place_of(k: String) -> Vector3i:
	var q := k.split(":")
	return Vector3i(int(q[1]), int(q[2]), int(q[3]))

func step(_dt: float) -> void: if not falling.is_empty(): _fall({})

## A furnace is lit exactly as long as something smelts in it.
func burning(k: String, on: bool) -> void:
	var b := int(k.get_slice(":", 0))
	var at := _place_of(k)
	var w: GlobeWorld = s.world(b)
	if not w.is_loaded(at.x, at.z):
		if not on and s.boxes.has(k) and s.boxes[k].burn <= 0: return # after a start: it was dark when it was saved
		w.ensure(at.x >> 5, at.z >> 5)
	var id := w.get_block(at.x, at.y, at.z)
	var d := Pieces.of(id)
	if d.get("use", "") == "furnace" and d.has("on") and d.lit != int(on): s.set_block(b, at.x, at.y, at.z, Pieces.with(id, int(on)))

## Torches beside a block that went away.
func _torches(b: int, x: int, y: int, z: int, id: int) -> void:
	if id > 0 and Data.blocks[id].shape == "cube" and Data.blocks[id].solid: return
	var w: GlobeWorld = s.world(b)
	for v in [Vector3i.UP, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
		var n := w.get_block(x + v.x, y + v.y, z + v.z)
		if n > 0 and Data.blocks[n].has("hold"): falling.append([b, Vector3i(x, y, z) + v])

func _fall(p: Dictionary) -> void:
	var list := falling
	falling = []
	for q in list:
		var at: Vector3i = q[1]
		var id: int = s.world(q[0]).get_block(at.x, at.y, at.z)
		if id <= 0 or not Data.blocks[id].has("hold") or Pieces.held_up(s.world(q[0]), at, id): continue
		s.gone(q[0], at.x, at.y, at.z, id)
		if p.is_empty(): s.part("drops").lay(q[0], at, Data.base(id), 1)
		elif p.mode != "creative": for d in s.loot_of(p, id, {}): s.give(p, d[0], d[1])

func _may(p: Dictionary, at: Vector3i, what: String) -> bool:
	if p.role == "admin" or (s.access.may_open(p, p.b, at.x, at.y, at.z) if what == "open" else s.access.may(p, what, p.b, at.x, at.z)): return true
	var box: Dictionary = s.boxes.get(key(p.b, at), {}) if what == "open" else {}
	s.tell(p, "Locked. " + Access.lock_says(box) if box.has("lock") else "This belongs to %s." % s.nations.owner_name(p.b, at.x, at.z), "#ffd27a")
	return false

func _toggle(p: Dictionary, at: Vector3i, id: int) -> void:
	var d: Dictionary = Data.blocks[id]
	var w: GlobeWorld = s.world(p.b)
	var all := Pieces.cells(w, at, id)
	if d.get("hinge", false): # the other half of a double door
		var o := Pieces.root(at, id) + Pieces.around(Vector3i(-1 if d.flipped else 1, 0, 0), d.turn)
		var n := Pieces.of(w.get_block(o.x, o.y, o.z))
		if n.get("hinge", false) and n.turn == d.turn and n.flipped != d.flipped and n.lit == d.lit and n.cell == 0: all.append_array(Pieces.cells(w, o, n.num))
	elif d.get("join", "") == "curtain": all = _row(w, at, id)
	var to := []
	for c in all: to.append([c[0], Pieces.with(c[1], 1 - int(d.lit))])
	if d.use == "door" and _crowded(p.b, to): return s.tell(p, "Somebody is standing in the way.", "#ffd27a")
	var plain := PackedInt32Array()
	for c in to:
		plain.append_array([c[0].x, c[0].y, c[0].z, c[1]])
	if d.use == "door" and not d.get("hush", false): # everyone near sees it swing before the blocks change
		for q in s.players.values(): if q.ready and q.b == p.b and Space.dist(q.pos, p.pos) < 40.0: s.send(q, "home_swing", [p.b, plain])
	for c in to: s.set_block(p.b, c[0].x, c[0].y, c[0].z, c[1])

## Curtains that hang together open together.
func _row(w: GlobeWorld, at: Vector3i, id: int) -> Array:
	var d: Dictionary = Data.blocks[id]
	var out := [[at, id]]
	var seen := {at: true}
	var i := 0
	while i < out.size() and out.size() < 40:
		for v in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i.UP, Vector3i.DOWN]:
			var o: Vector3i = out[i][0] + Pieces.around(v, d.turn)
			if seen.has(o): continue
			seen[o] = true
			var n := w.get_block(o.x, o.y, o.z)
			var m := Pieces.of(n)
			if m.get("join", "") == "curtain" and m.turn == d.turn and m.lit == d.lit: out.append([o, n])
		i += 1
	return out

# ---------------------------------------------------------------- beds
func fresh() -> Dictionary: return {"bed": {}} # the bed: {"b", "x", "y", "z"}

func _bed(p: Dictionary, at: Vector3i) -> void:
	if Space.flat(Data.planets[p.b]): return
	var m := mine(p)
	_forget(p)
	if s.part("trade"): s.part("trade").leave_room(p)
	s.part("deck").forget(p)
	m.bed = {"b": p.b, "x": posmod(at.x, Data.planets[p.b].width), "y": at.y, "z": at.z}
	p.dirty = true
	_know(p)
	_home(p)
	s.tell(p, "You will come back here from now on, for as long as this bed stands.", "#9ff0b0")

## Tells the player's map where home is.
func _home(p: Dictionary) -> void:
	var d: Dictionary = mine(p).bed
	s.send(p, "home", {"b": d.b, "pos": [d.x + 0.5, float(d.y), d.z + 0.5]})

func _know(p: Dictionary) -> void:
	var d: Dictionary = mine(p).get("bed", {})
	if d.is_empty(): return
	var k := key(d.b, Vector3i(d.x, d.y, d.z))
	if not beds.has(k): beds[k] = []
	if p.id not in beds[k]: beds[k].append(p.id)
func _forget(p: Dictionary) -> void:
	var d: Dictionary = mine(p).get("bed", {})
	if d.is_empty(): return
	var k := key(d.b, Vector3i(d.x, d.y, d.z))
	if beds.has(k):
		beds[k].erase(p.id)
		if beds[k].is_empty(): beds.erase(k)

## Is the player's bed still there?
func _stands(d: Dictionary) -> bool:
	if d.is_empty() or d.b < 0 or d.b >= Data.planets.size(): return false
	var w: GlobeWorld = s.world(d.b)
	w.ensure(int(d.x) >> 5, int(d.z) >> 5)
	var b := Pieces.of(maxi(0, w.get_block(d.x, d.y, d.z)))
	return b.get("use") == "bed" and b.get("cell", 0) == 0

func _lost(p: Dictionary) -> void:
	_forget(p)
	mine(p).bed = {}
	p.dirty = true
	s.send(p, "home", p.spawn)
	s.tell(p, "Your bed is gone. You will come back to where you started from.", "#ffd27a")

func joined(p: Dictionary) -> void:
	var d: Dictionary = mine(p).get("bed", {})
	if d.is_empty(): return
	if _stands(d):
		_know(p)
		_home(p)
	else: _lost(p)

func changed(b: int, x: int, y: int, z: int, id: int) -> void: # keep it fast: it hears of every change in the world
	_torches(b, x, y, z, id)
	if seats.size():
		var k := key(b, Vector3i(x, y, z))
		if seats.has(k) and not Pieces.of(maxi(0, id)).has("seat"): seats.erase(k)
	if beds.is_empty(): return
	var k := key(b, Vector3i(x, y, z))
	if not beds.has(k) or Pieces.of(maxi(0, id)).get("use") == "bed": return
	for who in beds[k].duplicate():
		var p: Dictionary = s.find(who)
		if not p.is_empty(): _lost(p)
	beds.erase(k)

## Beside the bed, or on it when there is no room.
func wake(p: Dictionary) -> Dictionary:
	if s.part("trade") and s.part("trade").room(p).size(): return {} # they slept in a tavern since
	var d: Dictionary = mine(p).get("bed", {})
	if d.is_empty(): return {}
	if not _stands(d):
		_lost(p)
		return {}
	var w: GlobeWorld = s.world(d.b)
	var pl: Dictionary = Data.planets[d.b]
	for dx in [-1, 1]: for dz in [-1, 1]: w.ensure(posmod(int(d.x) + dx * 3, pl.width) >> 5, clampi(int(d.z) + dz * 3, 0, pl.depth - 1) >> 5)
	var at := Vector3i(d.x, d.y, d.z)
	var cells := Pieces.cells(w, at, w.get_block(at.x, at.y, at.z))
	for up in [0, -1, 1]:
		for c in cells:
			for v in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
				var o: Vector3i = c[0] + v + Vector3i(0, up, 0)
				var under := w.get_block(o.x, o.y - 1, o.z)
				if under <= 0 or not Data.blocks[under].solid or Data.blocks[under].get("use") == "bed" or Data.watery(maxi(0, w.get_block(o.x, o.y, o.z))): continue
				var top := Pieces.top(under)
				if not w.overlaps(o.x, o.z, Vector3(0.5, o.y - 1 + top + 0.01, 0.5), 0.29, 1.78): return {"b": d.b, "pos": [o.x + 0.5, o.y - 1 + top, o.z + 0.5]}
	return {"b": d.b, "pos": [d.x + 0.5, d.y + 0.65, d.z + 0.5]}

# ---------------------------------------------------------------- sitting and playing
func _sit(p: Dictionary, x: int, y: int, z: int, led := false) -> void:
	if not led and not s.reach_ok(p, x, y, z): return
	var id: int = s.near_world(p, x, y, z).get_block(x, y, z)
	var d := Pieces.of(maxi(0, id))
	if not d.has("seat"): return
	var at := Pieces.root(Vector3i(x, y, z), id)
	var k := key(p.b, at)
	var taken: Dictionary = seats.get(k, {})
	# the free place closest to where they point, and of two alike the one closer to them
	var best := -1
	var far := INF
	for i in d.seat.size():
		if taken.has(i) and taken[i] != p.id: continue
		var o := Vector3(at) + Pieces.seat(d, i)
		var me := Vector3(Space.wrap_dx(Data.planets[p.b], p.pos[0] - o.x), 0, p.pos[2] - o.z)
		var n := Vector2(o.x - x - 0.5, o.z - z - 0.5).length() + me.length() * 0.3
		if n < far:
			far = n
			best = i
	if best < 0: return s.tell(p, "Somebody already sits here." if d.seat.size() == 1 else "Every place here is taken.", "#ffd27a")
	_up(p)
	if not seats.has(k): seats[k] = {}
	seats[k][best] = p.id
	p.sat = k
	if led: _put(p, Vector3(at) + Pieces.seat(d, best))
	s.send(p, "home_sit", [p.b, at.x, at.y, at.z, Pieces.num(d.get("of", d.id), d.get("turn", 0)), best])
	if d.has("live"): s.part("cozy").rest(p.b, at, k)
	s.did(p, "sit", d.get("of", d.id))

## For the people who lead a player to a chair, such as a barber or a waiter. False: it is taken, or there is none.
func seat(p: Dictionary, at: Vector3i) -> bool:
	_sit(p, at.x, at.y, at.z, true)
	return p.get("sat", "") == key(p.b, at)
## A chair that is no block, such as those of the barber on the station. top: the middle of its seat, yaw: where it faces.
func seat_at(p: Dictionary, top: Vector3, yaw: float, of: String) -> bool:
	var at := Vector3i(top.floor())
	var k := key(p.b, at)
	if seats.has(k): return false
	_up(p)
	seats[k] = {0: p.id}
	p.sat = k
	_put(p, top)
	s.send(p, "home_sit", [p.b, at.x, at.y, at.z, Pieces.num(of, 0), 0, top.x, top.y, top.z, yaw])
	s.did(p, "sit", of)
	return true

func _put(p: Dictionary, to: Vector3) -> void: ## the player was led there
	p.pos = [to.x, to.y, to.z]
	p.seq += 1
	s.nearby.moved()
	s.send(p, "tp", {"b": p.b, "pos": p.pos, "seq": p.seq})
func taken(b: int, at: Vector3i) -> bool: return seats.has(key(b, at))

func _up(p: Dictionary) -> void:
	var k: String = p.get("sat", "")
	p.sat = ""
	if not seats.has(k): return
	for i in seats[k].keys(): if seats[k][i] == p.id: seats[k].erase(i)
	if seats[k].is_empty(): seats.erase(k)

func left(p: Dictionary) -> void:
	if p.get("sat", "") != "": p.pos[1] += 0.6 # never saved inside the chair
	_up(p)
	_forget(p)

func slow(_dt: float) -> void:
	for p in s.players.values():
		var k: String = p.get("sat", "")
		if k == "": continue
		var q := k.split(":")
		if p.b != int(q[0]) or p.veh != "" or Vector3(Space.wrap_dx(Data.planets[p.b], p.pos[0] - int(q[1]) - 0.5), p.pos[1] - int(q[2]), p.pos[2] - int(q[3]) - 0.5).length() > 4.5: _up(p) # a large piece has places two blocks from its corner

func _note(p: Dictionary, x: int, y: int, z: int, n: int) -> void:
	var now := Time.get_ticks_msec()
	if now - int(noise.get(p.id, 0)) < 90 or not s.reach_ok(p, x, y, z): return
	noise[p.id] = now
	if Pieces.of(maxi(0, s.near_world(p, x, y, z).get_block(x, y, z))).get("use") != "piano": return
	s.part("music").struck(p, clampi(n, 0, 24))
	for q in s.players.values():
		if q.ready and q.b == p.b and Space.dist(q.pos, p.pos) < HEAR: s.send(q, "home_note", [p.b, x, y, z, clampi(n, 0, 24)])
