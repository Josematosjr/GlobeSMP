## Every second player sets a cake down and everybody eats from it: far more meals at once than a real evening has.
static func begin(_b: BotCrowd.Bot) -> void: pass

static func busy(b: BotCrowd.Bot, n: int) -> void:
	if n % 12 == 0:
		b.kept.cake = [int(floor(b.P.pos[0])) + 1, int(floor(b.P.pos[1])) + 1, int(floor(b.P.pos[2]))]
		b.cmd("setblock %d %d %d berry_cake" % b.kept.cake)
	elif b.kept.has("cake"): b.act("meals_take" if n % 2 else "meals_eat", b.kept.cake)
