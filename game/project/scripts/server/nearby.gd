class_name Nearby
extends RefCounted
## Who is close to a place, without looking at everybody on the planet: `s.nearby.people(b, pos, r)`, `s.nearby.beasts(b, pos, r)`.
## Players and creatures are sorted into squares of 32 blocks once in each step of the server, and only when somebody asks.
## What comes back may be a few blocks too far away and up to a fifth of a second old: check the distance that matters yourself.

const SLACK := 3.0 ## how far somebody on foot gets until the squares are made again
var s ## the server
var widest := 0.0 ## half the width of the biggest creature
var people_in := {} ## planet -> {square: [players]}
var people_at := -1
var people_n := 0
var beasts_in := {} ## planet -> {square: [numbers]}
var beasts_at := {} ## planet -> [step, the next number then]

func _init(server) -> void:
	s = server
	for k in Data.animals: widest = maxf(widest, Creatures.half(k))

## Players in the game on this planet, on foot or in a craft.
func people(b: int, pos: Array, r: float) -> Array:
	if people_at != s.ticks or people_n != s.players.size():
		people_at = s.ticks
		people_n = s.players.size()
		people_in.clear()
		for p in s.players.values():
			if p.ready and p.b >= 0: _sort(people_in.get_or_add(p.b, {}), p.b, p.pos[0], p.pos[2], p)
	return _from(people_in.get(b, {}), b, pos, r + SLACK)

## Somebody was put somewhere else at once: the next question sorts them again.
func moved() -> void:
	people_at = -1
	beasts_at.clear()

## The numbers of the creatures, for s.beasts[b]. All of them are still there.
func beasts(b: int, pos: Array, r: float) -> Array:
	var all: Dictionary = s.beasts.get(b, {})
	if all.is_empty(): return []
	var at: Array = beasts_at.get(b, [-1, 0])
	if at[0] != s.ticks or at[1] != s.next_id:
		var to := {}
		for id in all: _sort(to, b, all[id].x, all[id].z, id)
		beasts_in[b] = to
		beasts_at[b] = [s.ticks, s.next_id]
	return _from(beasts_in[b], b, pos, r + SLACK + widest).filter(func(id): return all.has(id))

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
