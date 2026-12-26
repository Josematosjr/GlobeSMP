class_name Stage
extends RefCounted
## A place in space that is built for one group game and taken away afterwards: a ship, an arena, building plots.
## It stands in the station's world, far beyond the station, so there is air, weight and a view. Every round has a slot
## of its own, 512 blocks from the next. Nothing of it is ever saved: the blocks are put in without the mark that they
## changed, and players get them like any land somebody built on.
##
## Places are given in the stage's own blocks: (0, 0, 0) is the middle of its floor. Keep within 120 blocks of it.

const MID := Vector3i(256, 120, 1024)
const APART := 512
var slot := 0
var cols := {} ## column -> {place in the column: block}

func _init(slot_ := 0) -> void: slot = slot_

## A place of a stage as everybody else counts: [x, y, z] in the station's world.
static func at(slot_: int, p: Vector3) -> Array: return [MID.x + p.x, MID.y + p.y, float(MID.z + slot_ * APART) + p.z]
static func local(slot_: int, pos: Array) -> Vector3: return Vector3(pos[0] - MID.x, pos[1] - MID.y, pos[2] - MID.z - slot_ * APART)

func put(x: int, y: int, z: int, id: int) -> void:
	x += MID.x
	y += MID.y
	z += MID.z + slot * APART
	var k := Vector2i(x >> 5, z >> 5)
	if not cols.has(k): cols[k] = {}
	cols[k][(x & 31) + (z & 31) * 32 + y * 1024] = id

## Furniture with all its parts. turn: its front looks to 0 south, 1 east, 2 north, 3 west. Returns the cells it fills.
func piece(x: int, y: int, z: int, id: String, turn := 0) -> Array:
	var b: Dictionary = Data.blocks[Data.bid(id)]
	var out := []
	for i in b.at.size() if b.has("at") else 1:
		var p := Vector3i(x, y, z) + (Pieces.around(b.at[i], turn) if b.has("at") else Vector3i.ZERO)
		put(p.x, p.y, p.z, Pieces.num(id, turn if b.has("turns") else 0, i) if b.shape == "model" else Data.bid(id))
		out.append(p)
	return out

func block(x: int, y: int, z: int) -> int:
	x += MID.x
	y += MID.y
	z += MID.z + slot * APART
	return cols.get(Vector2i(x >> 5, z >> 5), {}).get((x & 31) + (z & 31) * 32 + y * 1024, 0)

func fill(a: Vector3i, b: Vector3i, id: int) -> void:
	for x in range(a.x, b.x + 1): for z in range(a.z, b.z + 1): for y in range(a.y, b.y + 1): put(x, y, z, id)

## Puts it into the server's world. Players near get it with the land around them.
func show(s) -> void:
	for k in cols:
		var d := PackedInt32Array()
		d.resize(cols[k].size() * 2)
		var i := 0
		for ix in cols[k]:
			d[i] = ix
			d[i + 1] = cols[k][ix]
			i += 2
		_hand(s, k, d)
	s.changes += 1

func clear(s) -> void:
	for k in cols: _hand(s, k, PackedInt32Array())
	s.changes += 1
	cols = {}

func _hand(s, k: Vector2i, d: PackedInt32Array) -> void:
	var b := Station.body()
	s.world(b).set_edits(k.x, k.y, d)
	s.versions[b][k] = s.versions[b].get(k, 0) + 1

## Changes blocks of a stage that stands: [[x, y, z, id]]. They are told in one message.
func change(s, list: Array) -> void:
	var b := Station.body()
	var out := PackedInt32Array()
	for e in list:
		put(e[0], e[1], e[2], e[3])
		out.append_array([e[0] + MID.x, e[1] + MID.y, e[2] + MID.z + slot * APART, e[3]])
		s.world(b).remote_block(out[-4], out[-3], out[-2], e[3])
	s.send_blocks(b, out)
