## Every eighth player holds a plot with four loaded turrets, two sensors and a short wall of light, among the enemies of bot_creatures.gd.

static func begin(b: BotCrowd.Bot) -> void:
	if b.i % 8 or b.world == "meridian": return
	b.act("nation", ["plot"])
	b.act("nation", ["pset", "border", 1])
	b.cmd("give %s fuel_cell 60" % b.name)

static func busy(b: BotCrowd.Bot, n: int) -> void:
	if b.i % 8 or b.world == "meridian": return
	if n == 1:
		b.kept.guard = [int(floor(b.P.pos[0])), int(floor(b.P.pos[1])) + 2, int(floor(b.P.pos[2]))]
		var g: Array = b.kept.guard
		for q in [[2, 0], [-2, 0], [0, 2], [0, -2]]: b.cmd("setblock %d %d %d auto_turret" % [g[0] + q[0], g[1], g[2] + q[1]])
		for q in [[3, 3], [-3, -3]]: b.cmd("setblock %d %d %d sensor_beacon" % [g[0] + q[0], g[1], g[2] + q[1]])
		for i in 8: b.cmd("setblock %d %d %d energy_barrier" % [g[0] - 4 + i, g[1] - 1, g[2] + 5])
	elif n % 8 == 2 and b.kept.has("guard"): # shots, while in reach
		for i in mini(9, b.inv.size()):
			if b.inv[i] == null or b.inv[i][0] != "fuel_cell": continue
			b.act("slot", [i])
			for q in [[2, 0], [-2, 0], [0, 2], [0, -2]]: b.act("use", [b.kept.guard[0] + q[0], b.kept.guard[1], b.kept.guard[2] + q[1]])
			break
	if n % 10 == 5: b.act("defense", ["p"])
