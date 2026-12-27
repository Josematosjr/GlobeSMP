extends ServerPart
## Eating. The game asks once a meal is over, after the button was held for Game.MEAL seconds. See client/meal.gd.

var last := {} ## player -> when they last finished something, in milliseconds

func acts() -> Dictionary: return {"eat": 0}
func left(p: Dictionary) -> void: last.erase(p.peer)

func act(p: Dictionary, _kind: String, _a: Array) -> void:
	var held = p.inv[p.slot]
	if held == null: return
	var f := float(Data.item(held[0]).get("food", 0))
	if f <= 0 or p.food >= 19.9: return
	var t := Time.get_ticks_msec()
	if t - int(last.get(p.peer, -99999)) < Game.MEAL * 700: return # messages can bunch up, but nobody eats much faster than the button allows
	last[p.peer] = t
	p.food = minf(20.0, p.food + f)
	Game.take_slot(p.inv, p.slot, 1)
	p.inv_dirty = true
	p.stat_dirty = true
	s.send(p, "ate", held[0])
	s.did(p, "eat", held[0])
