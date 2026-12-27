## Every player shoots once a second and every fourth throws something every five seconds: about 45 things start to fly each second.
const SHOTS := ["arrow", "bolt", "fire_arrow", "heavy_bolt", "ember_bolt"]
const THROWN := ["grenade", "smoke_bomb", "pulse_grenade", "throwing_axe"]

## Between the shots they strike in rows of three, draw back heavy blows, hold up a guard and dodge.
static func begin(b: BotCrowd.Bot) -> void: b.act("combat_pvp", [true])

static func busy(b: BotCrowd.Bot, n: int) -> void:
	if not b.fights: return
	match (n + b.i) % 8:
		0, 2, 4: b.act("combat_hit", [0, 0, b.ang, 0.0, Arms.ONE])
		5: b.act("combat_draw", [true])
		6: b.act("combat_guard", [true])
		7: b.act("combat_guard" if b.i % 2 else "combat_dodge", [false] if b.i % 2 else [])
	if (n + b.i) % 2 == 0: b.cmd("shoot " + SHOTS[b.i % SHOTS.size()])
	if b.i % 4 == 0 and (n + b.i) % 10 == 0: b.cmd("shoot " + THROWN[(b.i / 4 + n / 10) % THROWN.size()])
