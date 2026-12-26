extends ClientPart
## Eating: hold the right button with food in the hand. This starts a meal unless the button has something to do on
## the block or animal that is aimed at. Bites and crumbs: meal.gd, the meal itself: _eat() in player_hands.gd.

func use(t: Dictionary, it: Dictionary) -> bool:
	if float(it.get("food", 0)) <= 0 or it.has("places") or it.has("apply"): return false # what can be planted is up to part_farm.gd
	if t.has("id") and Data.blocks[t.id].has("use") and not c.player.crouching(): return false
	c.player.start_meal()
	return true
