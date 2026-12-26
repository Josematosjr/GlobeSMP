extends ClientPart
## The ranking of the Colosseum on the Games screen, and looking for somebody of the same strength. The server decides:
## server/part_arena.gd. The match itself: game_arena.gd.

var d := {} ## as the server told it: top, rate, games, place, waits, others
var asked := -9.0

func reset() -> void:
	d = {}
	asked = -9.0
func looks() -> bool: return d.get("waits", false)
func find() -> void: Net.act("arena_find", [not looks()])

func msg(kind: String, x: Variant) -> bool:
	if kind != "ranks": return false
	d = x
	c.part("games")._fresh()
	c.part("news").track("arena", {"title": "Looking for an opponent", "text": "%d others are looking too." % (int(d.others) - 1) if int(d.others) > 1 else "Go on playing. You are told when it begins.", "color": "#C8352F", "icon": "arena"} if looks() else {})
	return true

## The best ten and where one stands oneself.
func table() -> Control:
	if c.now > asked + 5.0:
		asked = c.now
		Net.act("arena_ranks")
	var v := Kit.col([Kit.head("Ranking", 14, Kit.DIM)], 5)
	v.custom_minimum_size.x = 212
	var now: Array = Ranks.name_of(float(d.get("rate", Ranks.START)))
	v.add_child(Kit.head(now[0] if d.get("games", 0) > 0 else "Not ranked yet", 18, Color(now[1])))
	v.add_child(Kit.label("%d points, place %d" % [d.rate, d.place] if d.get("games", 0) > 0 else "Win a match that counts to enter the list.", 13, Kit.DIM, true))
	var n := 0
	for e in d.get("top", []):
		n += 1
		var col: Color = Kit.WARM if e[3] else Kit.TEXT
		v.add_child(Kit.row([Kit.sized(Kit.label(str(n), 13, Kit.DIM), 18), Kit.grow(_short(Kit.label(e[0], 14, col))), Kit.label(str(e[1]), 14, Color(Ranks.name_of(e[1])[1]))], 6))
	v.add_child(Kit.space())
	v.add_child(Kit.label("Everybody fights with lent weapons. The points say how well you fight, not what you own.", 12, Kit.DIM, true))
	return v

func _short(l: Label) -> Label:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l
