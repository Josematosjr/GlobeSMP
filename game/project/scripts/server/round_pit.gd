extends "res://scripts/server/round_arena.gd"
## The Pit: the same bouts as in the Colosseum, but everybody comes with bare hands. People throw weapons in, always about
## as far from one fighter as from the other, and each breaks after a few blows. Numbers and places: scripts/pit.gd.

const HOUSE := [
	[["zombie", 2, 1]],
	[["skeleton_brawler", 1, 1]],
	[["zombie", 2, 1], ["skeleton_brawler", 1, 0.5]],
	[["frozen_walker", 2, 1]],
	[["prism_skeleton", 2, 0.7]],
	[["horned_brute", 1, 0.4]],
	[["char_brawler", 1, 0.7], ["zombie", 1, 0.5]],
	[["zombie", 3, 1], ["skeleton_brawler", 1, 0.5]],
	[["frozen_walker", 2, 1], ["prism_skeleton", 1, 0.5]],
	[["horned_brute", 1, 0.4], ["zombie", 1, 1]],
	[["char_brawler", 1, 1], ["skeleton_brawler", 1, 0.5]],
	[["horned_brute", 2, 0.5]]]

var next_thing := 0.0
var had := "" ## the last one: never the same twice

func _init() -> void:
	ground = Pit
	waves = HOUSE
	book = "pit"

func _fight() -> void:
	super()
	next_thing = s.time + Pit.FIRST

func tick(dt: float) -> void:
	super(dt)
	if state != Arena.FIGHT or options.kits == "none" or s.time < next_thing: return
	next_thing = s.time + Pit.EVERY
	if gifts.size() >= Pit.LYING: return
	var list := Pit.THINGS.keys().filter(func(id): return id != had)
	had = list[rng.randi() % list.size()]
	_throw(had, _fair())

## A place that is about equally far for everybody who fights.
func _fair() -> Vector3:
	var who_ := []
	for i in seats.size(): if alive[i] and who(seats[i]): who_.append(Stage.local(stage.slot, who(seats[i]).pos))
	var best := Vector3(0.5, 1, 0.5)
	var least := 1e9
	for k in 12:
		var at := Pit.toward(rng.randf() * TAU, rng.randf_range(0.0, minf(7.5, Pit.ring(s.time - began) - 1.5)))
		var far := who_.map(func(p): return p.distance_to(at))
		var worth: float = (far.max() - far.min() if far.size() > 1 else 0.0) + maxf(0.0, 4.0 - (far.min() if far else 9.0)) * 2.0 # nobody stands on it already
		if worth < least:
			least = worth
			best = at
	return best

func _throw(what: String, at: Vector3) -> void:
	gifts[next_gift] = [at, what, s.time + 14.0]
	tell("gift", {"n": next_gift, "g": gifts[next_gift], "by": -1})
	next_gift += 1

func _treat() -> String:
	var g := super()
	return "health" if options.kits == "none" and Pit.THINGS.has(g) else g

func soften(p: Dictionary, n: float, why: String, by: Dictionary) -> float:
	return super(p, n, why, by) * (Pit.PUNCH if by.get("way", "") == "melee" and by.get("what", "-") == "" else 1.0)

## One weapon at a time: it comes straight into the hand, and what was there is gone.
func _got(p: Dictionary, what: String) -> void:
	if not Pit.THINGS.has(what): return super(p, what)
	var n: int = Pit.THINGS[what]
	var it := Data.item(what)
	if it.arm == "shield": p.inv[Game.SLOT_OF.off] = [what, 1, n]
	elif int(it.get("stack", 1)) > 1: s.give(p, what, n)
	else:
		for i in Game.INV: if p.inv[i] != null and int(Data.item(p.inv[i][0]).get("stack", 1)) == 1: p.inv[i] = null
		var at: int = clampi(p.slot, 0, 8)
		if p.inv[at] != null: at = range(9).filter(func(i): return p.inv[i] == null)[0]
		p.inv[at] = [what, 1, n]
	p.inv_dirty = true
	s.recard(p)
