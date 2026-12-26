class_name Pieces
## Furniture, doors, stairs and everything else with "shape": "model". Every way such a piece can stand is a block of its
## own (see Data._variants), so pieces are saved, sent and protected like any other block. This file knows how the ways
## belong together. In the data, next to "turns":
##   "cells"  parts of a piece larger than one block: [{"at": [0, 0, 0]}, {"at": [0, 1, 0], "model": "door_top"}]
##   "on"     what is different when it is open or lit
##   "flip"   what is different when it is mirrored (doors) or upside down (stairs)
##   "both"   what is different when it is on and flipped
##   "boxes"  what one bumps into, in sixteenths: [x0, y0, z0, x1, y1, z1, joined on, not joined on, solid]
##   "join"   pieces with the same word connect to their neighbours, "join_solid" also to full blocks
##   "hold"   it needs a wall or the floor beside it and comes down with it (torches); "flip" is how it hangs on a wall
##   "eighths" on the floor it can also stand halfway between two turns (signs): "on" is that way, bit 2 of "flip" asks for it
##   "lid"    the part that opens on top of the "on" model, which is the box without it, around "pivot". Only players see it move.
##   "seat"   where one sits: [x, y, z, turned by so many quarters] for each place, and "pose" how (Avatar.REST)
##   "live"   something about it moves for a while (part_cozy.gd): "on" is what stands still, "moves" the shape that moves around "pivot"
##   "look"   its front turns to an open side by itself, for what the land is made with
##   "model"  its shape in client/models_*.gd, "tints" its two colours, or "cut" to draw the boxes with the pictures of a full block

## Lists the ways of a piece as states that Data._variants turns into blocks. Names of the ways are in saves: never change them.
static func states(b: Dictionary) -> void:
	if b.shape != "model" or not (b.has("cells") or b.has("on") or b.has("flip")): return
	var cells: Array = b.get("cells", [{}])
	b.at = cells.map(func(q): return Vector3i(int(q.at[0]), int(q.at[1]), int(q.at[2])) if q.has("at") else Vector3i.ZERO)
	var list := []
	for i in cells.size():
		for on in 2 if b.has("on") else 1:
			for flip in 2 if b.has("flip") else 1:
				var w := {}
				for q in [cells[i], b.on if on else {}, b.flip if flip else {}, b.get("both", {}) if on and flip else {}]:
					for k in q:
						if k == "cells": w.merge(q.cells[i], true) # different in this cell only
						elif k != "at": w[k] = q[k]
				w.merge({"name": state(i, on, flip), "cell": i, "lit": on, "flipped": flip}, true)
				if w.name == "": b.merge(w.merged({"name": b.name}, true), true)
				else: list.append(w)
	b.states = list

static func state(cell: int, on: int, flip: int) -> String:
	return "-".join((["part%d" % cell] if cell else []) + (["on"] if on else []) + (["flip"] if flip else []))

## The block for a piece standing in this way.
static func num(id: String, turn := 0, cell := 0, on := 0, flip := 0) -> int:
	var b: Dictionary = Data.blocks[Data.bid(id)]
	return Data.turned(b.num, turn, state(cell, on if b.has("on") else 0, flip if b.has("flip") else 0))

static func of(id: int) -> Dictionary: ## what this block is, or {} if it is no piece
	if id <= 0: return {}
	var b: Dictionary = Data.blocks[id]
	return b if b.shape == "model" else {}

static func around(v: Vector3i, t: int) -> Vector3i:
	match t & 3:
		1: return Vector3i(v.z, v.y, -v.x)
		2: return Vector3i(-v.x, v.y, -v.z)
		3: return Vector3i(-v.z, v.y, v.x)
	return v

## Where the first cell of the piece is that the block at this spot belongs to.
static func root(at: Vector3i, id: int) -> Vector3i:
	var b: Dictionary = Data.blocks[id]
	return at - around(b.at[b.cell], b.get("turn", 0)) if b.has("at") else at

## All cells of the piece at this spot that are really there: [[place, block number]].
static func cells(w: GlobeWorld, at: Vector3i, id: int) -> Array:
	var b: Dictionary = Data.blocks[id]
	if not b.has("at"): return [[at, id]]
	var o := root(at, id)
	var out := []
	for i in b.at.size():
		var p := o + around(b.at[i], b.turn)
		var n := w.get_block(p.x, p.y, p.z)
		if n <= 0: continue
		var m: Dictionary = Data.blocks[n]
		if m.get("of") == b.of and m.get("cell") == i and m.turn == b.turn: out.append([p, n])
	return out

## The same block, open or closed, lit or dark.
static func with(id: int, on: int) -> int:
	var b: Dictionary = Data.blocks[id]
	return num(b.of, b.turn, b.cell, on, b.flipped)

## How a piece stands when somebody looking this way puts it on this face of a block: [turn, flip].
## spot is where on the block they point, from 0 to 1.
static func stance(b: Dictionary, yaw: float, n: Vector3, spot: Vector3) -> Array:
	var t := posmod(roundi(yaw / (PI / 2)), 4) # its front looks at them
	if b.get("wall", false) and absf(n.y) < 0.5: t = posmod(roundi(atan2(n.x, n.z) / (PI / 2)), 4)
	var flip := 0
	if b.get("eighths", false) and absf(n.y) > 0.5:
		var e := posmod(roundi(yaw / (PI / 4)), 8)
		return [e >> 1, (e & 1) * 2]
	if b.get("hold", false): flip = 1 if absf(n.y) < 0.5 else 0
	elif b.get("hinge", false): flip = 1 if (Basis(Vector3.UP, -t * PI / 2) * (spot - Vector3(0.5, 0, 0.5))).x > 0 else 0
	elif b.get("halves", false): flip = 1 if n.y < -0.5 or (absf(n.y) < 0.5 and spot.y > 0.5) else 0
	return [t, flip]

## Is this side of a block firm enough to hang something on? n points out of the block.
static func firm(id: int, n: Vector3i) -> bool:
	if id <= 0: return false
	var b: Dictionary = Data.blocks[id]
	if not b.solid: return false
	if b.shape != "model": return b.shape == "cube"
	var a := 0 if n.x else (1 if n.y else 2)
	for x in b.get("boxes", [[0, 0, 0, 16, 16, 16]]):
		if (x.size() > 6 and x[6]) or (x.size() > 8 and not x[8]): continue
		var e := _turned(x, b.get("turn", 0))
		if absf((e.end[a] if n[a] > 0 else 1.0 - e.position[a]) - 1.0) > 0.01: continue
		if [0, 1, 2].all(func(k): return k == a or (e.position[k] < 0.45 and e.end[k] > 0.55)): return true
	return false

## Does the thing that a torch stands on or hangs on still exist?
static func held_up(w: GlobeWorld, at: Vector3i, id: int) -> bool:
	var b: Dictionary = Data.blocks[id]
	var to := around(Vector3i(0, 0, -1), b.turn) if b.flipped else Vector3i.DOWN
	return firm(w.get_block(at.x + to.x, at.y + to.y, at.z + to.z), -to)

## How a torch can stand here: the way that was asked for, or else the floor, or else a wall. [] if there is nothing to hold it.
static func hold(w: GlobeWorld, id: String, at: Vector3i, turn: int, flip: int) -> Array:
	var floor_ := [turn, 0] if Data.blocks[Data.bid(id)].get("eighths", false) else [0, 0]
	for q in [[turn, 1] if flip & 1 else [floor_[0], flip], floor_, [turn, 1], [turn + 1, 1], [turn + 3, 1], [turn + 2, 1]]:
		if held_up(w, at, num(id, q[0], 0, q[1] >> 1, q[1] & 1)): return [q[0] & 3, q[1]]
	return []

## Where the front of a block is that turns to an open side by itself. The core draws it the same way, see mesh_section.
static func facing(w: GlobeWorld, at: Vector3i, id: int) -> int:
	var b: Dictionary = Data.blocks[id]
	var t: int = b.get("turn", 0)
	if b.get("look", false):
		var wall := func(k: int) -> bool:
			var f := around(Vector3i(0, 0, 1), t + k)
			var n := w.get_block(at.x + f.x, at.y + f.y, at.z + f.z)
			return n > 0 and Data.blocks[n].shape == "cube" and not Data.blocks[n].get("transparent", false)
		for k in [0, 2, 1, 3]: if not wall.call(k) and wall.call(k + 2): return (t + k) & 3
		for k in [0, 2, 1, 3]: if not wall.call(k): return (t + k) & 3
	return t

## What a name in the plan of a town means here: its furnaces find their own front.
static func town(n) -> int:
	var id: int = Data.bid(n)
	return Data.turned(id, 0, "flip") if Data.blocks[id].get("flip", {}).get("look", false) and Data.blocks[id].id == n else id

## Does a full block lie on top, so that a lid can't open?
static func covered(w: GlobeWorld, at: Vector3i) -> bool:
	var n := w.get_block(at.x, at.y + 1, at.z)
	return n > 0 and Data.blocks[n].shape == "cube" and Data.blocks[n].solid

## The cells a piece would take: [[place, block number]].
static func plan(id: String, at: Vector3i, turn: int, flip: int) -> Array:
	var b: Dictionary = Data.blocks[Data.bid(id)]
	if not b.has("at"): return [[at, num(id, turn, 0, flip >> 1, flip & 1)]]
	var out := []
	for i in b.at.size(): out.append([at + around(b.at[i], turn if b.get("turns", 1) > 1 else 0), num(id, turn, i, flip >> 1, flip & 1)])
	return out

## The space to draw a frame around when this is aimed at: the whole piece, but only the part one points at where it joins others.
static func bounds(w: GlobeWorld, t: Dictionary) -> AABB:
	var b := of(t.id)
	if b.is_empty(): return AABB(t.lo, t.hi - t.lo) if t.has("lo") else AABB(Vector3.ZERO, Vector3.ONE)
	if b.has("join") or b.has("cut") or b.get("join_solid", false): return AABB(t.lo, t.hi - t.lo)
	var here := Vector3i(t.x, t.y, t.z)
	var out := AABB()
	for q in cells(w, here, t.id):
		var m: Dictionary = Data.blocks[q[1]]
		for x in m.get("boxes", [[0, 0, 0, 16, 16, 16]]):
			var e := _turned(x, m.get("turn", 0))
			e.position += Vector3(q[0] - here)
			out = e if out.size == Vector3.ZERO else out.merge(e)
	return out

## May this be replaced by something that is put down? Plants, water and rugs may, blocks and furniture may not.
static func gives_way(id: int) -> bool: return id >= 0 and (not Data.fills(id) or Data.blocks[id].get("thin", false))

static func _turned(x: Array, t: int) -> AABB: ## a box of the data in blocks, from the corner of its cell
	var r := Basis(Vector3.UP, t * PI / 2)
	var m := Vector3(0.5, 0, 0.5)
	var a := r * (Vector3(x[0], x[1], x[2]) / 16.0 - m)
	var e := AABB(a, r * (Vector3(x[3], x[4], x[5]) / 16.0 - m) - a).abs()
	e.position += m
	return e

## Would a person whose feet are at this place (from the corner of the cell) be inside this block?
static func touches(id: int, feet: Vector3) -> bool:
	var b: Dictionary = Data.blocks[id]
	if not b.solid: return false
	var body := AABB(feet - Vector3(0.29, -0.02, 0.29), Vector3(0.58, 1.74, 0.58))
	if b.shape != "model": return body.intersects(AABB(Vector3.ZERO, Vector3.ONE))
	return b.get("boxes", [[0, 0, 0, 16, 16, 16]]).any(func(x): return (x.size() < 7 or x[6] == 0) and (x.size() < 9 or x[8]) and body.intersects(_turned(x, b.get("turn", 0))))

## A place to sit, in blocks from the corner of the first cell, for the way this piece stands.
static func seat(b: Dictionary, i: int) -> Vector3:
	var q: Array = b.seat[i]
	return Basis(Vector3.UP, b.get("turn", 0) * PI / 2) * Vector3(q[0] / 16.0 - 0.5, 0, q[2] / 16.0 - 0.5) + Vector3(0.5, q[1] / 16.0, 0.5)

## How high one stands on this block, from 0 to 1.5.
static func top(id: int) -> float:
	var b := of(id)
	if b.is_empty(): return 1.0
	return b.get("boxes", [[0, 0, 0, 16, 16, 16]]).reduce(func(h, x): return maxf(h, x[4]), 0.0) / 16.0

## What the C++ core needs to know, see set_blocks() in world.cpp.
static func core(b: Dictionary, block_id: Dictionary, defs: Array, models: Array) -> Dictionary:
	var d := {"dim": b.get("dim", false), "pass": b.get("pass", false), "step": b.get("step", false), "join_solid": b.get("join_solid", false), "join_turn": b.get("join_turn", false),
		"turn": b.get("turn", 0), "join": (hash(b.join) & 0x7fff) | 1 if b.has("join") else 0, "model": 0, "cut": b.has("cut"), "clear": false, "thin": b.get("thin", false), "look": b.get("look", false), "weak": b.get("weak", false)}
	if b.has("model"):
		if b.model not in models: models.append(b.model)
		d.model = models.find(b.model)
	var t: Array = b.get("tints", [])
	for i in mini(2, t.size()): d["tint" if i == 0 else "tint2"] = Color(t[i]).to_rgba32() >> 8
	var q := PackedFloat32Array()
	for x in b.get("boxes", [[0, 0, 0, 16, 16, 16]]):
		for i in 6: q.append(x[i] / 16.0)
		q.append_array([x[6] if x.size() > 6 else 0, x[7] if x.size() > 7 else 0, x[8] if x.size() > 8 else 1])
	d.boxes = q
	if b.has("cut"):
		var s: Dictionary = defs[block_id[b.cut]]
		d.clear = not s.opaque
		for k in ["top", "side", "bottom", "color"]: d[k] = s[k]
	return d
