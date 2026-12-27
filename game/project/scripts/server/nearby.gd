class_name Nearby
extends RefCounted
## Who is close to a place, without looking at everybody on the planet: `s.nearby.people(b, pos, r)`, `s.nearby.beasts(b, pos, r)`,
## and `s.nearby.peers(b, pos, r)` for s.send_to(). Where everybody is gets written down once in each step of the server, and only
## when somebody asks; the native part goes through that list, a thousand in a few microseconds.
## All of them mean a square of r blocks to each side, however high. What comes back may be a few blocks too far away and up to a
## fifth of a second old: check the distance that matters yourself.

const SLACK := 3.0 ## how far somebody on foot gets until they are written down again
const WIDE := 1.5 ## half the width of what counts as big: big ones are few and are looked at from everywhere
var s ## the server
var half: PackedFloat32Array = [] ## kind of creature -> half its width
var tall: PackedFloat32Array = [] ## and its height
var big := {} ## planet -> [numbers of the big ones]

func _init(server) -> void:
	s = server
	for k in Data.animals:
		half.append(Creatures.half(k))
		tall.append(Creatures.tall(k))

static func _wide(b: int) -> float: return 0.0 if Space.flat(Data.planets[b]) else float(Data.planets[b].width)

class List: ## what is on one planet
	var who := []
	var names := PackedInt32Array()
	var at := PackedFloat64Array() ## x and z of each

# ------------------------------------------------------------------ people
var crowd := {} ## planet -> List
var crowd_at := -1
var crowd_n := 0
func _people(b: int) -> List:
	if crowd_at != s.ticks or crowd_n != s.players.size():
		crowd_at = s.ticks
		crowd_n = s.players.size()
		crowd.clear()
		for p in s.players.values():
			if not p.ready or p.b < 0: continue
			var c: List = crowd.get(p.b)
			if c == null:
				c = List.new()
				crowd[p.b] = c
			c.who.append(p)
			c.names.append(p.peer)
			c.at.append(p.pos[0])
			c.at.append(p.pos[2])
	return crowd.get(b)

## Players in the game on this planet, on foot or in a craft.
func people(b: int, pos: Array, r: float) -> Array: return far(b, pos[0], pos[2], r + SLACK)
func far(b: int, x: float, z: float, r: float) -> Array:
	var out := []
	var c := _people(b)
	if c: for i in GlobeWorld.within(c.at, x, z, _wide(b), r): out.append(c.who[i])
	return out
## The same as numbers, for send_to().
func peers(b: int, pos: Array, r: float) -> PackedInt32Array:
	var c := _people(b)
	return GlobeWorld.names_near(c.at, c.names, pos[0], pos[2], _wide(b), r) if c else PackedInt32Array()

## Somebody was put somewhere else at once: the next question writes them down again.
func moved() -> void:
	crowd_at = -1
	herds_at.clear()
	groups_at.clear()

# ------------------------------------------------------------------ creatures
var herds := {} ## planet -> List
var herds_at := {} ## planet -> [step, the next number then]
func _herd(b: int) -> List:
	var all: Dictionary = s.beasts.get(b, {})
	var at: Array = herds_at.get(b, [-1, 0])
	if at[0] == s.ticks and at[1] == s.next_id: return herds[b]
	if at[0] == s.ticks: # only those that came since then
		for id in range(at[1] + 1, s.next_id + 1): if all.has(id): _note(herds[b], b, id, all[id])
	else:
		herds[b] = List.new()
		big[b] = []
		for id in all: _note(herds[b], b, id, all[id])
	herds_at[b] = [s.ticks, s.next_id]
	return herds[b]
func _note(l: List, b: int, id: int, a: Dictionary) -> void:
	if half[a.kind] > WIDE: big[b].append(id)
	l.names.append(id)
	l.at.append(a.x)
	l.at.append(a.z)

## The numbers of the creatures, for s.beasts[b]. All of them are still there.
func beasts(b: int, pos: Array, r: float) -> Array:
	var out := []
	var all: Dictionary = s.beasts.get(b, {})
	if all.is_empty(): return out
	for id in beasts_in(b, pos[0], pos[2], r + SLACK + WIDE): if all.has(id): out.append(id)
	for id in big[b]: if all.has(id) and not out.has(id): out.append(id)
	return out
## Their numbers as they were when the step began, also of those that are gone since.
func beasts_in(b: int, x: float, z: float, r: float) -> PackedInt32Array:
	var l := _herd(b)
	return GlobeWorld.names_near(l.at, l.names, x, z, _wide(b), r)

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
	return 0 if l.is_empty() else GlobeWorld.within(l, x, z, _wide(b), r).size()
