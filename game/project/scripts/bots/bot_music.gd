## Everybody plays the guitar, and every other one has a radio beside them.
static func begin(_b: BotCrowd.Bot) -> void: pass

static func busy(b: BotCrowd.Bot, n: int) -> void:
	if n % 24 == 3: b.cmd("give @s guitar 1")
	b.act("music_jam", [n * 3 % 8])
	if n % 24 == 5:
		var at := [int(floor(b.P.pos[0])) - 1, int(floor(b.P.pos[1])), int(floor(b.P.pos[2]))]
		b.cmd("setblock %d %d %d radio" % at)
		b.act("music_set", at + [n / 24 % 4])
