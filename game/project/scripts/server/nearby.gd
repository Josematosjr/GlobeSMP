class_name Nearby
extends RefCounted
## Who is close to a place, without looking at everybody on the planet: `s.nearby.people(b, pos, r)`, `s.nearby.beasts(b, pos, r)`.
## Players and creatures are sorted into squares of 32 blocks once in each step of the server, and only when somebody asks.
## What comes back may be a few blocks too far away and up to a fifth of a second old: check the distance that matters yourself.

const SLACK := 3.0 ## how far somebody on foot gets until the squares are made again
var s ## the server
const WIDE := 1.5 ## half the width of what counts as big: big ones are few and are looked at from everywhere
var half: PackedFloat32Array = [] ## kind of creature -> half its width
var tall: PackedFloat32Array = [] ## and its height
var big := {} ## planet -> [numbers of the big ones]
var people_in := {} ## planet -> {square: [players]}
var people_at := -1
var people_n := 0
var beasts_in := {} ## planet -> {square: [numbers]}
var beasts_at := {} ## planet -> [step, the next number then]

func _init(server) -> void:
	s = server
	for k in Data.animals:
		half.append(Creatures.half(k))
		tall.append(Creatures.tall(k))

## Players in the game on this planet, on foot or in a craft.
func people(b: int, pos: Array, r: float) -> Array:
	if people_at != s.ticks or people_n != s.players.size():
		people_at = s.ticks
		people_n = s.players.size()
		people_in.clear()
		for p in s.players.values():
			if p.ready and p.b >= 0: _sort(people_in.get_or_add(p.b, {}), p.b, p.pos[0], p.pos[2], p)
	return _from(people_in.get(b, {}), b, pos, r + SLACK)

## Everybody on this planet within a square of r blocks to each side, for wide squares: people() would look into many small ones.
## Where they are is up to one step old.
var crowd := {} ## planet -> [[players], their x and z]
var crowd_at := -1
var crowd_n := 0
func far(b: int, x: float, z: float, r: float) -> Array:
	if crowd_at != s.ticks or crowd_n != s.players.size():
		crowd_at = s.ticks
		crowd_n = s.players.size()
		crowd.clear()
		for p in s.players.values():
			if not p.ready or p.b < 0: continue
			var c: Array = crowd.get_or_add(p.b, [[], PackedFloat64Array()])
			c[0].append(p)
			c[1].append(p.pos[0])
			c[1].append(p.pos[2])
	var l: Array = crowd.get(b, [])
	if l.is_empty(): return l
	var out := []
	for i in GlobeWorld.within(l[1], x, z, 0.0 if Space.flat(Data.planets[b]) else float(Data.planets[b].width), r): out.append(l[0][i])
	return out

## Somebody was put somewhere else at once: the next question sorts them again.
func moved() -> void:
	people_at = -1
	crowd_at = -1
	beasts_at.clear()
	groups_at.clear()

## The numbers of the creatures, for s.beasts[b]. All of them are still there.
func beasts(b: int, pos: Array, r: float) -> Array:
	var all: Dictionary = s.beasts.get(b, {})
	if all.is_empty(): return []
	var at: Array = beasts_at.get(b, [-1, 0])
	if at[0] == s.ticks and at[1] != s.next_id: # only those that came since then
		var to: Dictionary = beasts_in[b]
		for id in range(at[1] + 1, s.next_id + 1):
			if not all.has(id): continue
			if half[all[id].kind] > WIDE: big[b].append(id)
			else: _sort(to, b, all[id].x, all[id].z, id)
		at[1] = s.next_id
	elif at[0] != s.ticks:
		var to := {}
		big[b] = []
		for id in all:
			var a: Dictionary = all[id]
			if half[a.kind] > WIDE: big[b].append(id)
			else: _sort(to, b, a.x, a.z, id)
		beasts_in[b] = to
		beasts_at[b] = [s.ticks, s.next_id]
	var out := []
	for id in _from(beasts_in[b], b, pos, r + SLACK + WIDE): if all.has(id): out.append(id)
	for id in big[b]: if all.has(id): out.append(id)
	return out

## How many wild creatures of a group (data/animals) are within a square of r blocks to each side: for the question whether there is
## room for more. Those that came or went since the step began don't count yet.
var groups := {} ## planet -> {group: their x and z}
var groups_at := {} ## planet -> step
func count(b: int, x: float, z: float, r: float, group: String) -> int:
	if groups_at.get(b, -1) != s.ticks:
		groups_at[b] = s.ticks
		var g := {}
		for a in s.beasts.get(b, {}).values(): if not a.kept: g.get_or_add(Data.animals[a.kind].group, PackedFloat64Array()).append_array([a.x, a.z])
		groups[b] = g
	var l: PackedFloat64Array = groups[b].get(group, PackedFloat64Array())
	return 0 if l.is_empty() else GlobeWorld.within(l, x, z, 0.0 if Space.flat(Data.planets[b]) else float(Data.planets[b].width), r).size()

func _sort(to: Dictionary, b: int, x: float, z: float, what: Variant) -> void:
	var k := Vector2i(posmod(int(floorf(x)) >> 5, int(Data.planets[b].width) >> 5), int(floorf(z)) >> 5)
	if to.has(k): to[k].append(what)
	else: to[k] = [what]

func _from(from: Dictionary, b: int, pos: Array, r: float) -> Array:
	var out := []
	if from.is_empty(): return out
	var n := int(Data.planets[b].width) >> 5
	var x0 := int(floorf(pos[0] - r)) >> 5
	var x1 := mini(int(floorf(pos[0] + r)) >> 5, x0 + n - 1)
	for z in range(int(floorf(pos[2] - r)) >> 5, (int(floorf(pos[2] + r)) >> 5) + 1):
		for x in range(x0, x1 + 1):
			var l = from.get(Vector2i(posmod(x, n), z))
			if l != null: out.append_array(l)
	return out
