class_name StowawayMuster
extends GameTable
## The meeting at the table on the bridge. The world stays to be seen: everybody stands around the ship of light, and
## what they say hangs over their heads. On the left the evidence, on the right all that was said with what doesn't fit,
## below everybody who can be accused with what is known of them. What one can say is chosen, so nobody has to type.

const SAY := ["where", "saw", "act", "suspect", "clear"]
var pick := 0
var from := 0 ## the first line of what was said that is shown, counted from the end

func start() -> void:
	pick = 0
	if pick == view.d.me or pick in view.d.known: _move(1)
func d() -> Dictionary: return view.d
func can() -> bool: return d().mode == Stowaway.MUSTER and not d().ghost and d().me >= 0
func many() -> int: return view.round_.seats.size()
func mem() -> Dictionary: return d().get("mem", {})

## Where this player saw the one who is chosen, when it happened. -2: not at all.
func seen(i: int) -> int:
	for x in mem().get("saw", []): if x[0] == i: return x[1]
	return -2

## [text, may it be said, what is sent]
func says(k: int) -> Array:
	var name_: String = view.seat(pick).get("name", "")
	match SAY[k]:
		"where":
			var r: int = mem().get("room", -1)
			return ["I was %s" % view.in_(r), true, ["where", r, -1]]
		"saw":
			var r := seen(pick)
			if r == -2 and d().bad: r = _deed() # nobody can check what a Stowaway saw
			return ["I saw %s %s" % [name_, view.in_(r)], true, ["saw", pick, r]] if r >= -1 else ["I did not see %s" % name_, false, []]
		"act": return ["I saw %s do it!" % name_, d().case_of >= 0, ["act", pick, -1]]
		"suspect": return ["I don't trust %s" % name_, true, ["suspect", pick, -1]]
	return ["%s was with me" % name_, true, ["clear", pick, -1]]
func _deed() -> int:
	for x in d().case: if x.k == "ice": return x.x[1]
	for x in d().case: if x.k in ["last", "log"]: return x.x[0]
	return 3

func keys() -> String:
	if not can(): return ""
	return "[key:A] [key:D] Choose somebody   [key:1] to [kb:5] Say something   " + ("You have voted" if view.voted.has(d().me) else "[key:Enter] Vote   [key:X] Vote for nobody")

func key(k: Key) -> bool:
	match k:
		KEY_A, KEY_LEFT, KEY_W, KEY_UP: _move(-1)
		KEY_D, KEY_RIGHT, KEY_S, KEY_DOWN: _move(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: if can(): view.do("vote", [pick])
		KEY_X: if can(): view.do("vote", [-1])
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5: _say(k - KEY_1)
		_: return false
	return true

func _say(k: int) -> void:
	if not can(): return
	var x := says(k)
	if x[1]: view.do("say", x[2])

func _move(by: int) -> void:
	for i in many():
		pick = posmod(pick + by, many())
		if pick != d().me and pick not in d().known: return

func _text(t: String, at: Vector2, px: int, col: Color) -> void: line(t, at, px, col, null, false)
func _fit(t: String, w: float, px: int) -> PackedStringArray: ## broken into lines
	var out := PackedStringArray()
	var l := ""
	for x in t.split(" "):
		var n := (l + " " + x).strip_edges()
		if Kit.bold().get_string_size(Words.say(n), HORIZONTAL_ALIGNMENT_LEFT, -1, int(px * unit())).x > w and l != "":
			out.append(l)
			l = x
		else: l = n
	out.append(l)
	return out

func paint(u: float) -> void:
	if view.cut: return # the camera is on its way
	var out: Dictionary = view.verdict
	# what it is about
	var by: Dictionary = view.called
	var head := "Everybody to the table"
	var under := ""
	if by:
		var who: String = view.seat(by.by).get("name", "")
		if by.body < 0: under = "%s rang the bell." % who
		elif d().case and d().case[0].k == "last":
			head = "%s is missing" % view.seat(by.body).name
			under = "Called by %s." % who
		else:
			head = "Who froze %s?" % view.seat(by.body).name
			under = "Found by %s." % who
	var top := Rect2(Vector2(size.x / 2 - 270 * u, 14 * u), Vector2(540, 66) * u)
	box(top, Color(0.03, 0.05, 0.13, 0.88), Kit.LINE, 2, 10)
	_text(head, top.position + Vector2(20, 24) * u, 24, Color("#BFEFFF"))
	_text(under + ("   Vote before the time is over." if can() and not view.voted.has(d().me) else ""), top.position + Vector2(20, 50) * u, 14, Kit.DIM)
	var t: float = view.left(d().ends)
	line("%d" % ceili(t), top.position + Vector2(500, 33) * u, 30, Kit.GLOW if t > 10 else Kit.WARM)
	_case(u)
	_said(u)
	# over the heads
	for e in view.said: if c.now - e.t < 6.0 and not view.said.any(func(x): return x.i == e.i and x.t > e.t): view.bubble(self, e.i, view.text_of(e), minf(1.0, (6.0 - (c.now - e.t)) * 2.0), Kit.WARM if e.what in ["suspect", "act"] else Kit.TEXT)
	_people(u, out)

## The evidence.
func _case(u: float) -> void:
	var l: Array = d().case.filter(func(x): return x.found)
	var r := Rect2(Vector2(16, 96) * u, Vector2(300, 48 + (l.size() * 84 if l else 40)) * u)
	box(r, Color(0.03, 0.05, 0.13, 0.86), Kit.LINE, 2, 10)
	_text("Evidence", r.position + Vector2(16, 24) * u, 18, Kit.GLOW)
	if l.is_empty(): return _text("Nothing was found.", r.position + Vector2(16, 60) * u, 14, Kit.DIM)
	for k in l.size():
		var q := Rect2(r.position + Vector2(10, 44 + k * 84) * u, Vector2(280, 76) * u)
		box(q, Color("#14213F"), Color("#6FB8D8"), 1, 6)
		var x: Array = view.clue(l[k])
		_text(x[0], q.position + Vector2(12, 18) * u, 14, Color("#BFEFFF"))
		var lines := _fit(x[1], 256 * u, 13)
		for i in mini(2, lines.size()): _text(lines[i], q.position + Vector2(12, 40 + i * 19) * u, 13, Kit.TEXT)

## All that was said, the newest below, and why some of it can't be true.
func _said(u: float) -> void:
	var w := 330.0
	var r := Rect2(Vector2(size.x - (w + 16) * u, 96 * u), Vector2(w, 420) * u)
	box(r, Color(0.03, 0.05, 0.13, 0.86), Kit.LINE, 2, 10)
	_text("What was said", r.position + Vector2(16, 24) * u, 18, Kit.GLOW)
	var y := r.end.y - 14 * u
	for k in range(view.said.size() - 1, -1, -1):
		var e: Dictionary = view.said[k]
		var why: String = view.odd(e)
		var h := (56.0 if why else 38.0) * u
		if y - h < r.position.y + 40 * u: break
		y -= h
		draw_texture_rect(GameView.face(c, view.seat(e.i)), Rect2(Vector2(r.position.x + 12 * u, y + 4 * u), Vector2(26, 26) * u), false)
		_text(view.seat(e.i).name, Vector2(r.position.x + 48 * u, y + 9 * u), 12, Kit.DIM)
		_text(view.text_of(e), Vector2(r.position.x + 48 * u, y + 25 * u), 14, Kit.WARM if e.what in ["suspect", "act"] else Kit.TEXT)
		if why: _text("Doesn't fit. " + why, Vector2(r.position.x + 48 * u, y + 43 * u), 12, Kit.BAD)
	if view.said.is_empty(): _text("Nobody has said anything yet.", r.position + Vector2(16, 60) * u, 14, Kit.DIM)

## Everybody on board, what is known of them, and the votes.
func _people(u: float, out: Dictionary) -> void:
	var n := many()
	var w := minf(168.0, (size.x / u - 40.0) / n - 8.0)
	var h := 164.0
	var x0 := size.x / 2 - (n * (w + 8) - 8) * u / 2
	var acts := can() or out
	var y0 := size.y - (h + (104 if acts else 92)) * u
	for i in n:
		var q: Dictionary = view.seat(i)
		var r := Rect2(Vector2(x0 + i * (w + 8) * u, y0), Vector2(w, h) * u)
		var gone: bool = i in d().known
		var on: bool = i == pick and can() and not gone
		var over: bool = hit(r, func(): if i != d().me and not gone: pick = i) and can() and not gone and i != d().me
		var fits: Array = view.fits(i)
		box(r, Color("#1B2A5A") if on else Color(0.05, 0.08, 0.18, 0.92), Kit.WARM if on else (Kit.ACCENT if over else Color(Kit.LINE, 0.7)), 3 if on else 1, 8)
		var dim := Color(0.3, 0.36, 0.5) if gone else Color.WHITE
		draw_texture_rect(GameView.face(c, q), Rect2(r.position + Vector2(8, 8) * u, Vector2(42, 42) * u), false, dim)
		_text(q.name, r.position + Vector2(58, 20) * u, 16, Kit.DIM if gone else (Kit.BAD if i in d().mates else Kit.TEXT))
		_text("You" if i == d().me else Stowaway.ROLES[d().posts[i] % 10][0], r.position + Vector2(58, 40) * u, 12, Kit.DIM)
		if gone:
			_text("Lost" if not out or out.get("out", -9) != i else "Off the ship", r.position + Vector2(10, 74) * u, 13, Kit.DIM)
			continue
		for k in 3: # what is known of them. What fits the evidence shines.
			var hot: bool = k in fits[0]
			if hot: draw_circle(r.position + Vector2(15, 68 + k * 18) * u, 3.5 * u, Kit.WARM, true, -1, true)
			_text(Stowaway.TRAITS[k][(d().marks[i] >> k) & 1], r.position + Vector2(24, 68 + k * 18) * u, 12, Kit.WARM if hot else Kit.DIM)
		_text("Went through the door" if fits[1] else "Duty: %s" % Stowaway.duty(d().posts[i], _watch()), r.position + Vector2(24, 124) * u, 12, Kit.WARM if fits[1] else Kit.DIM)
		if fits[1]: draw_circle(r.position + Vector2(15, 124) * u, 3.5 * u, Kit.WARM, true, -1, true)
		if out: # who voted for them
			var m := 0
			for k in out.votes: if out.votes[k] == i:
				draw_texture_rect(GameView.face(c, view.seat(int(k))), Rect2(r.position + Vector2(8 + m * 20, h - 26) * u, Vector2(18, 18) * u), false)
				m += 1
		elif view.voted.has(i): _text("Voted", r.position + Vector2(10, h - 14) * u, 13, Kit.GOOD)
	var foot := size.y - 74 * u
	if out: return line("Nobody has the most votes. Everybody goes back to work." if out.out < 0 and out.brig < 0 else "", Vector2(size.x / 2, foot), 24, Kit.TEXT)
	if not can(): return line("You can listen, but not vote." if d().me >= 0 else "You are watching.", Vector2(size.x / 2, size.y - 60 * u), 17, Kit.DIM)
	var list := range(5).map(func(k): return says(k))
	var voted: bool = view.voted.has(d().me)
	var bw := minf(196.0, (size.x / u - 40.0) / 7.0 - 8.0)
	x0 = size.x / 2 - (7 * (bw + 8) - 8) * u / 2
	for k in 7:
		var r := Rect2(Vector2(x0 + k * (bw + 8) * u, foot - 22 * u), Vector2(bw, 46) * u)
		var may: bool = list[k][1] if k < 5 else not voted
		var over: bool = hit(r, _say.bind(k) if k < 5 else (key.bind(KEY_X if k == 5 else KEY_ENTER))) and may
		box(r, (Color("#1F5CC7") if k == 6 else Color("#17224A")) if may else Color("#0E1530"), Kit.GLOW if over else Kit.LINE, 2 if over else 1, 7)
		var s: String = list[k][0] if k < 5 else ("Vote for nobody" if k == 5 else "Vote for %s" % view.seat(pick).name)
		var lines := _fit(s, (bw - 16) * u, 13)
		for i in lines.size(): line(lines[i], r.get_center() + Vector2(0, (i - (lines.size() - 1) / 2.0) * 16) * u, 13, Kit.TEXT if may else Color(Kit.DIM, 0.6))

func _watch() -> int: return int((c.view.time - d().clock) / Stowaway.WATCH) if d().mode == Stowaway.WORK else view.watch_then
