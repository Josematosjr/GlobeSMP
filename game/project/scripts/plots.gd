class_name Plots
extends RefCounted
## Whose land is where, on the server and in every game. CONTRACTS.md section 10.
##
## Land is counted in plots of 64 x 64 blocks. A plot has the number of the discovery square it lies in,
## (x >> 6) * 65536 + (z >> 6), so "has this player seen it" is one lookup. An owner is "n:<nation id>" or
## "p:<player id>". Plots that two owners share since the days of 32 x 32 claims are kept as four quarters.

const SIZE := 64
const NOBODY: Array = ["", "", "", ""]

var by: Array = [] ## per world: {plot number: owner}
var odd: Array = [] ## per world: {plot number: [owner of each quarter, "" for nobody]}, quarter = (x >> 5 & 1) + (z >> 5 & 1) * 2
var own := {} ## owner -> {world id: PackedInt32Array of plot numbers}. This is what is saved.
var count := {} ## owner -> quarters held, four for a plot
var rev := 0 ## goes up with every change, for whoever draws the land

func _init() -> void:
	for p in Data.planets:
		by.append({})
		odd.append({})

static func num(b: int, x: int, z: int) -> int:
	return (posmod(x, int(Data.planets[b].width)) >> 6) * 65536 + (z >> 6)
static func px(k: int) -> int: return k >> 16
static func pz(k: int) -> int: return k & 65535
static func at(k: int) -> Vector2i: return Vector2i((k >> 16) * SIZE, (k & 65535) * SIZE) ## its north-west corner in blocks
static func is_nation(o: String) -> bool: return o.begins_with("n:")
static func id_of(o: String) -> String: return o.substr(2)
## The plot beside this one, or -1 past the poles. East and west go around the world.
static func beside(b: int, k: int, dx: int, dz: int) -> int:
	var pl: Dictionary = Data.planets[b]
	var z := (k & 65535) + dz
	if z < 0 or z >= int(pl.depth) / SIZE: return -1
	return posmod((k >> 16) + dx, int(pl.width) / SIZE) * 65536 + z

## The owner of the land under this block, "" for nobody. The one question everything else is built on.
func owner(b: int, x: int, z: int) -> String:
	if b < 0 or z < 0: return ""
	var k := (posmod(x, int(Data.planets[b].width)) >> 6) * 65536 + (z >> 6)
	var o: String = by[b].get(k, "")
	if o != "" or not odd[b].has(k): return o
	return odd[b][k][((x >> 5) & 1) + ((z >> 5) & 1) * 2]

func of_plot(b: int, k: int) -> String: return by[b].get(k, "") ## the owner of a whole plot, "" also for a shared one
func shared(b: int, k: int) -> Array: return odd[b].get(k, NOBODY)
func empty(b: int, k: int) -> bool: return not by[b].has(k) and not odd[b].has(k)
func held(o: String) -> int: return count.get(o, 0)

func take(b: int, k: int, o: String) -> void:
	give_up(b, k)
	rev += 1
	by[b][k] = o
	var list: Dictionary = own.get_or_add(o, {})
	var id: String = Data.planets[b].id
	var a: PackedInt32Array = list.get(id, PackedInt32Array())
	a.append(k)
	list[id] = a
	count[o] = count.get(o, 0) + 4

func give_up(b: int, k: int) -> void:
	var o: String = by[b].get(k, "")
	if o == "": return
	rev += 1
	by[b].erase(k)
	var id: String = Data.planets[b].id
	var a: PackedInt32Array = own[o][id]
	a.remove_at(a.find(k))
	if a.is_empty(): own[o].erase(id)
	else: own[o][id] = a
	if own[o].is_empty(): own.erase(o)
	count[o] -= 4
	if count[o] <= 0: count.erase(o)

## A shared plot: who holds which quarter. All four "" takes it away.
func set_shared(b: int, k: int, q: Array) -> void:
	rev += 1
	for o in odd[b].get(k, []): if o != "": count[o] -= 1
	if q == NOBODY: odd[b].erase(k)
	else:
		odd[b][k] = q
		for o in q: if o != "": count[o] = count.get(o, 0) + 1
	for o in count.keys(): if count[o] <= 0: count.erase(o)

## Everything of one owner on one world, as plot numbers.
func land(o: String, b: int) -> PackedInt32Array: return own.get(o, {}).get(Data.planets[b].id, PackedInt32Array())

## Reads what was saved or sent: {owner: {world id: plot numbers}}.
func read(saved: Dictionary) -> void:
	for o in saved:
		for id in saved[o]:
			if not Data.planet_index.has(id) or not saved[o][id] is PackedInt32Array: continue
			for k in saved[o][id]: if empty(Data.planet_index[id], k): take(Data.planet_index[id], k, o)

## What the server sends to a game. b -1: everything this player knows, {"land": {world: {owner: plots}}, "odd": [[world, plot, quarters]]}.
## Otherwise the plots of one world that changed hands, {owner, or "" for free: plots}.
func news(b: int, d: Dictionary) -> void:
	if b >= 0:
		for o in d: for k in d[o]:
			if o == "": give_up(b, k)
			else: take(b, k, o)
		return
	for i in by.size():
		by[i].clear()
		odd[i].clear()
	own.clear()
	count.clear()
	for w in d.land: for o in d.land[w]: for k in d.land[w][o]: take(int(w), k, o)
	for e in d.odd: set_shared(int(e[0]), int(e[1]), e[2])

## Does this plot touch land of this owner on one of its four sides?
func touches(b: int, k: int, o: String) -> bool:
	for d in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
		var n := beside(b, k, d[0], d[1])
		if n >= 0 and (by[b].get(n, "") == o or o in odd[b].get(n, [])): return true
	return false
