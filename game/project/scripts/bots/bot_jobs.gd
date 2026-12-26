## Two of the players at the station drive a taxi: they sign on, take every request, and give the ride up after a while.
static func drives(b: BotCrowd.Bot) -> bool: return b.i % 20 == 15

static func begin(b: BotCrowd.Bot) -> void: if drives(b): b.cmd("tp 222 67 246")

static func busy(b: BotCrowd.Bot, n: int) -> void:
	if not drives(b): return
	if n == 2: b.act("jobs_start", ["headquarters", "taxi", "taxi_cab"])
	elif n % 4 == 0: b.act("news_answer", ["jobs:offer", 0])
	elif n % 24 == 22: b.act("jobs_drop")
