## Every player shoots once a second and every fourth throws something every five seconds: about 45 things start to fly each second.
const SHOTS := ["arrow", "bolt", "fire_arrow", "heavy_bolt", "ember_bolt"]
const THROWN := ["grenade", "smoke_bomb", "pulse_grenade", "throwing_axe"]

static func begin(_b: BotCrowd.Bot) -> void: pass

static func busy(b: BotCrowd.Bot, n: int) -> void:
	if (n + b.i) % 2 == 0: b.cmd("shoot " + SHOTS[b.i % SHOTS.size()])
	if b.i % 4 == 0 and (n + b.i) % 10 == 0: b.cmd("shoot " + THROWN[(b.i / 4 + n / 10) % THROWN.size()])
