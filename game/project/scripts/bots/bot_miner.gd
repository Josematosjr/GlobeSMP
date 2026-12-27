## Listens into the rock and opens geodes at a bench beside the player.
static func begin(_b: BotCrowd.Bot) -> void: pass

static func busy(b: BotCrowd.Bot, n: int) -> void:
	var at := [int(floor(b.P.pos[0])) + 1, int(floor(b.P.pos[1])), int(floor(b.P.pos[2]))]
	if n % 30 == 7: b.cmd("give @s geode 2")
	if n % 30 == 8: b.cmd("setblock %d %d %d miners_bench" % at)
	if n % 30 in [9, 20]: b.act("miner_bench", at)
	if n % 30 == 12: b.act("miner_ping", [])
