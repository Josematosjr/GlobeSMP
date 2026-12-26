extends ClientPart
## Fighting on the screen: the marker by the crosshair and the health of what was hit. The server decides the
## damage (act_hit in server.gd), both sides work out how ready a hit is with Game.charge.

var mark := FightMark.new()

func setup() -> void:
	mark.c = c
	c.ui.hud.add_child(c.ui.full(mark))
	c.ui.hud.move_child(mark, c.ui.cross.get_index() + 1)

func reset() -> void: mark.foe = {}
func step(dt: float) -> void: mark.step(dt)

func msg(kind: String, d: Variant) -> bool:
	if kind != "struck": return false
	mark.hit(d)
	c.sfx.play("hurt", -6.0 if d[4] else -15.0, 1.0 if d[4] else 1.45)
	return true
