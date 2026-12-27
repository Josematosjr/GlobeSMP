## Up to four enemies around every player outside the station: a bad night on the whole server.
static var KINDS := {"earth": [], "oruna": []}

static func begin(b: BotCrowd.Bot) -> void:
	if KINDS.earth.is_empty() and KINDS.oruna.is_empty():
		for k in Data.animals:
			if k.group in ["night", "raid"] and k.habitat == "land":
				for id in k.get("planets", [k.planet]): if KINDS.has(id): KINDS[id].append(k.id)
	_call(b)

static func busy(b: BotCrowd.Bot, n: int) -> void:
	if n % 10 == b.i % 10: _call(b)

static func _call(b: BotCrowd.Bot) -> void:
	var k: Array = KINDS.get(b.world, [])
	if k.is_empty() or not b.fights: return
	var here: int = b.near(40.0).filter(func(e): return Data.animals[e[1]].group in ["night", "raid"]).size()
	if here < 4: b.cmd("summon %s %d" % [k[b.i % k.size()], 4 - here])
