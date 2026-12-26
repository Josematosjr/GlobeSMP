## Everybody swings in a hanging chair of their own, gets up again and squeezes a plush bear.
static func begin(_b: BotCrowd.Bot) -> void: pass

static func busy(b: BotCrowd.Bot, n: int) -> void:
	var at := [int(floor(b.P.pos[0])) + 1, int(floor(b.P.pos[1])), int(floor(b.P.pos[2]))]
	match n % 6:
		0: b.cmd("setblock %d %d %d hanging_chair" % at)
		1: b.act("home_sit", at)
		4: b.act("home_up", [])
		5: b.act("use", at)
