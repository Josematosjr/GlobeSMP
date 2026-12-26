## Every fourth player puts up a sign and writes something new on it every four seconds, for everybody around to read.
static func begin(_b: BotCrowd.Bot) -> void: pass

static func busy(b: BotCrowd.Bot, n: int) -> void:
	if b.i % 4 or b.world == "meridian": return
	var at := [int(floor(b.P.pos[0])), int(floor(b.P.pos[1])) + 1, int(floor(b.P.pos[2])) + 1]
	if n % 8 == 1:
		b.kept.board = at
		b.cmd("setblock %d %d %d stone" % [at[0], at[1] - 1, at[2]])
		b.cmd("setblock %d %d %d oak_sign" % at)
	elif n % 8 == 3 and b.kept.has("board"): b.act("use", b.kept.board)
	elif n % 8 == 4: b.act("sign_write", [["Bot %d" % b.i, "was here", str(n), ""]])
