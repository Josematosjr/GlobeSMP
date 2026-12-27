extends "res://scripts/client/game_arena.gd"
## The Pit on the player's side: the Colosseum's match in another place. The board over the middle says how it stands.

func setup() -> void:
	ground = Pit
	super()

func _props() -> ArenaProps: return PitProps.new()
func _sky() -> Dictionary: return {"planet": Data.planets[Data.planet_index.earth], "up": -0.3, "sun": Vector3(0.25, 0.93, 0.28).normalized()}

func step(dt: float) -> void:
	super(dt)
	if world == null or w.is_empty(): return
	var up_ := range(round_.seats.size()).filter(func(i): return i < w.team.size() and seat(i).state != "out")
	if cup(): up_ = duel()
	var head := "WAVE %d" % maxi(1, w.bout) if w.mode == "waves" else "ROUND %d" % maxi(1, w.bout)
	var mid := "%d LEFT" % w.left if w.mode == "waves" else "  :  ".join(([0, 1].map(func(t): return _best(up_, t)) if w.mode == "teams" else up_.map(func(i): return w.wins[i])).slice(0, 4).map(func(n): return str(n)))
	var foot := "AGAINST THE HOUSE" if w.mode == "waves" else ("RED AND BLUE" if w.mode == "teams" else ("  ".join(up_.map(func(i): return str(seat(i).name).left(9).to_upper())) if up_.size() < 3 else "%d FIGHTERS" % up_.size()))
	(world as PitProps).write(head, mid, foot)

func _best(list: Array, t: int) -> int:
	var of := list.filter(func(i): return w.team[i] == t).map(func(i): return w.wins[i])
	return of.max() if of else 0
