class_name Cup
extends RefCounted
## A tournament: duels, and the winners meet again until one is left. It only knows seats, the fight itself is
## round_arena.gd. The client draws it from card().

var rounds: Array = [] ## each a list of duels [seat, seat, winner or -1]. A second seat of -1 is a free pass.
var at := [0, 0] ## round and duel that is fought now
var places := {} ## seat -> place, for those who are out, and the winner
var many := 0

## order: the seats, the strongest first. The strongest meets the weakest, so the two best can only meet at the end.
func _init(order: Array) -> void:
	many = order.size()
	rounds = [_meet(order)]

static func _meet(order: Array) -> Array:
	var out := []
	var l := order.duplicate()
	if l.size() % 2: out.append([l.pop_front(), -1, -1])
	while l.size() > 1: out.append([l.pop_front(), l.pop_back(), -1])
	return out

func card() -> Dictionary: return {"rounds": rounds, "at": at, "places": places}
func over() -> bool: return at[0] >= rounds.size()
func pair() -> Array: return [] if over() else rounds[at[0]][at[1]].slice(0, 2)

## The duel of now is won by this seat.
func win(seat: int) -> void: if seat in pair(): rounds[at[0]][at[1]][2] = seat

## Goes on to the duel that comes now: whoever has nobody to fight goes through. here: Callable(seat), are they still
## in the game? True when another duel begins.
func go_on(here: Callable) -> bool:
	var moved := false
	while not over():
		var list: Array = rounds[at[0]]
		if at[1] >= list.size():
			var up := list.map(func(e): return e[2])
			if up.size() == 1:
				places[up[0]] = 1
				at = [rounds.size(), 0]
				return true
			if up.size() % 2: up.append(up.pop_front()) # whoever has rested doesn't rest again
			rounds.append(_meet(up))
			at = [at[0] + 1, 0]
			continue
		var d: Array = list[at[1]]
		if d[2] < 0:
			var other: bool = d[1] >= 0 and here.call(d[1])
			if other and here.call(d[0]): return moved
			d[2] = d[1] if other else d[0]
		if d[1] >= 0: places[d[0] if d[2] == d[1] else d[1]] = many - places.size()
		at = [at[0], at[1] + 1]
		moved = true
	return moved

## What the duel of now is called. x: card()
static func title(x: Dictionary) -> String:
	if x.at[0] >= x.rounds.size(): return "The final"
	var list: Array = x.rounds[x.at[0]]
	if list.size() == 1: return "The final"
	var real := list.filter(func(d): return d[1] >= 0)
	return ("Semi-final" if list.size() == 2 else "Round %d" % (x.at[0] + 1)) + (", duel %d of %d" % [real.find(list[x.at[1]]) + 1, real.size()] if real.size() > 1 else "")
