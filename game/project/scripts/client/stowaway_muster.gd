class_name StowawayMuster
extends GameTable
## The Muster of Stowaway: everybody who is still there, what they say, and the vote. What one can say is chosen, so
## nobody has to type, and those who are run by the server take part in the same way.

var pick := 0

func start() -> void: pick = 0 if view.d.me != 0 else 1
func d() -> Dictionary: return view.d
func can() -> bool: return d().mode == Stowaway.MUSTER and not d().ghost and d().me >= 0
func many() -> int: return view.round_.seats.size()

func keys() -> String:
	if not can() or view.voted.has(d().me): return "[key:1] I was in the %s   [key:2] I don't trust...   [key:3] ... was with me" % view.where if can() else ""
	return "[key:W] [key:S] Choose   [key:Enter] Vote   [key:X] Nobody   [key:1] I was in the %s   [key:2] I don't trust...   [key:3] ... was with me" % view.where

func key(k: Key) -> bool:
	match k:
		KEY_W, KEY_UP: _move(-1)
		KEY_S, KEY_DOWN: _move(1)
		KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT: _move((many() + 1) / 2 if k in [KEY_D, KEY_RIGHT] else -(many() + 1) / 2)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: if can(): view.do("vote", [pick])
		KEY_X: if can(): view.do("vote", [-1])
		KEY_1: view.do("say", ["where", Freighter.named(view.where)])
		KEY_2: view.do("say", ["suspect", pick])
		KEY_3: view.do("say", ["clear", pick])
		_: return false
	return true

func _move(by: int) -> void:
	for i in many():
		pick = posmod(pick + (by if i == 0 else signi(by)), many())
		if pick != d().me and pick not in d().known: return

func paint(u: float) -> void:
	dark(0.8)
	var w := 1080.0 * u
	var rows := (many() + 1) / 2
	var h := (190.0 + rows * 92.0) * u
	var o := Vector2((size.x - w) / 2, (size.y - h) / 2 - 10 * u)
	box(Rect2(o, Vector2(w, h)), Color("#0A1024"), Kit.LINE, 2, 10)
	var by: Dictionary = view.called
	line("MUSTER", o + Vector2(26, 34) * u, 26, Kit.WARM, null, false)
	var why := ""
	if by: why = "%s found %s in the ice." % [view.seat(by.by).name, view.seat(by.body).name] if by.body >= 0 else "%s rang the bell." % view.seat(by.by).name
	line(why, o + Vector2(170, 35) * u, 17, Kit.TEXT, null, false)
	var out: Dictionary = view.verdict
	line("%d" % ceili(view.left(d().ends)), o + Vector2(w - 60 * u, 34 * u), 26, Kit.GLOW if view.left(d().ends) > 10 else Kit.WARM)
	for i in many():
		var q: Dictionary = view.seat(i)
		var r := Rect2(o + Vector2(24 + (i / rows) * 522, 66 + (i % rows) * 92) * u, Vector2(510, 82) * u)
		var gone: bool = i in d().known
		var on: bool = i == pick and can() and not gone
		var over := hit(r, func(): if i != d().me and not gone: pick = i) and can() and not gone
		box(r, Color("#17224A") if on else Color("#101938"), Kit.GLOW if on else (Kit.ACCENT if over else Color(Kit.LINE, 0.6)), 3 if on else 1)
		draw_texture_rect(GameView.face(c, q), Rect2(r.position + Vector2(10, 11) * u, Vector2(60, 60) * u), false, Color(0.3, 0.36, 0.5) if gone else Color.WHITE)
		line(q.name + ("  (you)" if i == d().me else ""), r.position + Vector2(84, 24) * u, 19, Kit.DIM if gone else (Kit.BAD if i in d().mates else Kit.TEXT), null, false)
		var text: String = "Not on board any more" if gone and i != out.get("out", -9) else ("Went ashore" if gone else (view.said[i][0] if view.said.has(i) else "..."))
		line(text, r.position + Vector2(84, 54) * u, 15, Kit.DIM if gone or not view.said.has(i) else Color("#CFE0FF"), null, false)
		if out: # who voted for whom
			var n := 0
			for k in out.votes: if out.votes[k] == i:
				draw_texture_rect(GameView.face(c, view.seat(int(k))), Rect2(r.end - Vector2(34 + n * 30, 34) * u, Vector2(26, 26) * u), false)
				n += 1
		elif view.voted.has(i): line("Voted", r.position + Vector2(r.size.x - 44 * u, 24 * u), 14, Kit.GOOD)
	var foot := o + Vector2(w / 2, h - 58 * u)
	if out:
		var t := "Nobody goes ashore."
		if out.out >= 0: t = "%s goes ashore. %s" % [view.seat(out.out).name, "That was the Stowaway!" if out.was else "That was not the Stowaway."]
		line(t, foot - Vector2(0, 10) * u, 28, Kit.GOOD if out.was else Kit.WARM)
	elif can():
		if view.voted.has(d().me): line("You have voted. Waiting for the others.", foot, 17, Kit.DIM)
		else:
			var acts := [["I was in the %s" % view.where, func(): key(KEY_1)], ["I don't trust %s" % view.seat(pick).name, func(): key(KEY_2)], ["%s was with me" % view.seat(pick).name, func(): key(KEY_3)], ["Vote for nobody", func(): key(KEY_X)], ["Vote for %s" % view.seat(pick).name, func(): key(KEY_ENTER)]]
			for i in acts.size():
				var r := Rect2(o + Vector2(24 + i * 207, 0) * u + Vector2(0, h - 84 * u), Vector2(199, 52) * u)
				var over := hit(r, acts[i][1])
				box(r, Color("#1F5CC7") if i == 4 else Color("#17224A"), Kit.GLOW if over else Kit.LINE, 2 if over else 1)
				line(acts[i][0], r.get_center(), 15, Kit.TEXT)
	else: line("You can listen, but not vote." if d().me >= 0 else "You are watching.", foot, 17, Kit.DIM)
