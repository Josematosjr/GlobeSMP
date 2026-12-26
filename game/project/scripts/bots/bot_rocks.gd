## Two of the four players on the station leave for an asteroid belt each and dig there: belts, their rocks and what was mined.
const BELTS := ["quarry", "cinder"]

static func begin(b: BotCrowd.Bot) -> void: if _mine(b): b.cmd("tp " + BELTS[(b.i / 10) % 2])

static func _mine(b: BotCrowd.Bot) -> bool: return b.world == "meridian" and b.i >= 20

static func busy(b: BotCrowd.Bot, n: int) -> void:
	if not _mine(b) or b.P.is_empty() or n % 3 > 0: return
	var p: Array = b.P.pos
	b.act("break", [int(floor(p[0])) + (n / 3) % 5 - 2, int(floor(p[1])) - 1, int(floor(p[2])) + (n / 15) % 5 - 2])
