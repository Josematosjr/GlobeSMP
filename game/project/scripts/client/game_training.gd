extends GameView
## The training yard on the player's side: what the drill is about, points that jump up, the medals, and the screens of all
## courts. The rules: server/round_training.gd, drills and places: training.gd, screens and racks: training_props.gd.

const GOLD := Color("#FFC861")
const RED := Color("#E5534B")

var world: TrainingProps
var bar: Control
var w := {} ## how the round stands: Round's _card()
var pops: Array = [] ## [text, colour, when, in which of three rows]
var lineup := 0
var shown := -1
var counted := 9
var until := 0.0 ## of the group on this court
var third := -1
var stands := 0.0
var had := 0 ## medal so far
var medal_at := -9.0

func setup() -> void:
	if world == null:
		world = TrainingProps.new()
		c.view.add_child(world)
		c.view.scene = {"planet": Data.planets[Data.planet_index.earth], "up": 0.55, "sun": Vector3(0.5, 0.78, 0.42).normalized()}
		bar = Control.new()
		c.ui.full(bar)
		add_child(bar)
		bar.draw.connect(_paint)
	_state(d.s)
func done() -> void:
	c.view.scene = {}
	_aim(true)
	_own_eyes()
	if world: world.queue_free()
	world = null

func pos(p: Vector3) -> Vector3: return c.view.loc(Stage.at(d.slot, p))
func info() -> Dictionary: return Training.drill(w.drill)
func lane() -> Dictionary: return w.lanes[my_seat()] if my_seat() >= 0 and my_seat() < w.lanes.size() else {}
func flight() -> float: return clampf(1.0 - left(w.ends) / Training.INTRO_TIME, 0.0, 1.0) if w.get("state", -1) == Training.INTRO else 1.0
func alone() -> bool: return round_.seats.filter(func(q): return q.state == "in").size() == 1 and int(round_.stake) == 0

# ------------------------------------------------------------------ news
func news(k: String, x: Dictionary) -> void:
	if world == null: return
	match k:
		"state": _state(x)
		"group":
			w.lanes[x.i].group = x.g
			if x.i == my_seat():
				until = x.until
				c.sfx.play("pop", -12, 0.8)
		"points":
			w.lanes[x.i].points = x.all
			if x.i != my_seat(): return
			pops.append([("+%d" if x.n >= 0 else "%d") % x.n + {"parried": "  Parry", "returned": "  Sent back", "friend": "  A friend!"}.get(x.why, ""), GOLD if x.n >= 0 else RED, c.now, lineup % 3])
			lineup += 1
			if pops.size() > 6: pops.pop_front()
			if x.n > 0: c.sfx.play("chime", -16, 0.9 + 0.5 * x.all / Training.FULL)
			else: c.sfx.play("thud", -8)
			var m := Training.medal(w.drill, x.all)
			if m > had:
				medal_at = c.now
				world.cheer(0.8)
				c.sfx.play("cheer", -16)
			had = m

func _state(x: Dictionary) -> void:
	w = x
	if shown == int(w.state): return
	shown = int(w.state)
	match shown:
		Training.READY:
			counted = 4
			had = 0
			pops.clear()
		Training.FIGHT:
			c.player.slot = 0
			c.sfx.play("gong", -8, 1.2)
		Training.BETWEEN, Training.END:
			world.cheer(1.0)
			c.sfx.play("cheer", -12)

# ------------------------------------------------------------------ every frame
func step(dt: float) -> void:
	if world == null or w.is_empty(): return
	world.position = pos(Vector3.ZERO)
	world.step(dt)
	if stands < 1.0:
		var mid := Stage.at(d.slot, Training.BASE + Vector3(-13, -1, 0))
		if c.view.core(Data.planets[Station.body()].id).get_block(floori(mid[0]), floori(mid[1]), floori(mid[2])) > 0: stands += dt
	for i in Training.COURTS:
		var l: Dictionary = w.lanes[i] if i < w.lanes.size() else {}
		if l.is_empty() or not l.on: world.write(i, ["TRAINING", "THE YARD", "SIX DRILLS", "THREE MEDALS"][i], ["YARD", "IS OPEN", "", ""][i], "")
		else: world.write(i, str(seat(i).get("name", "")).to_upper(), "%d" % l.points, info().name if w.state != Training.END else ["No medal yet", "Bronze", "Silver", "Gold"][Training.medal(w.drill, l.points)])
	if w.state == Training.READY:
		var n := ceili(left(w.ends))
		if n < counted and n > 0:
			counted = n
			c.sfx.play("thud", -6, 0.8 + 0.1 * (3 - n))
	bar.queue_redraw()

func camera(_dt: float) -> void:
	if world == null or w.is_empty(): return
	var on: bool = w.state == Training.INTRO
	_aim(not on)
	if not on: return _own_eyes()
	if third < 0:
		third = c.player.third
		c.player.third = 1
	var k := smoothstep(0.0, 1.0, flight())
	var to := Training.start(maxi(0, my_seat()), w.drill)
	var cam: Camera3D = c.view.cam
	cam.transform = Transform3D(Basis(), pos(Vector3(30, 18, -2).lerp(to + Vector3(0, 2.6, 5.0), k) + Vector3(0, 7.0 * sin(k * PI), 0))).looking_at(pos(Vector3(-10, 3, -24).lerp(to + Vector3(0, 2.0, -20), k)))
	cam.fov = lerpf(74.0, 66.0, k)
func _aim(on: bool) -> void: for n in [c.ui.cross, c.part("combat").mark]: n.modulate.a = float(on)
func _own_eyes() -> void:
	if third < 0: return
	c.player.third = third
	third = -1

# ------------------------------------------------------------------ keys and hints
func bag() -> bool: return my_seat() >= 0 and w.state in [Training.READY, Training.FIGHT]
func place() -> Array: return ["Training yard", info().name if w else "", "Drill %d of %d" % [int(w.step) + 1, w.steps] if w and w.steps > 1 else "", ""]
func key(k: Key) -> bool:
	if k != KEY_F or my_seat() < 0: return false
	if alone() and w.state in [Training.FIGHT, Training.BETWEEN, Training.END]: do("again")
	return true
func says(_t: Dictionary, _i: Dictionary) -> String: return " "

# ------------------------------------------------------------------ over the picture
func _text(t: String, x: float, y: float, px: int, col: Color, font: Font = Kit.bold()) -> void:
	var wide := font.get_string_size(Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	bar.draw_string_outline(font, Vector2(x - wide / 2, y), Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(5, px / 7), Color(0.02, 0.01, 0.02, 0.8 * col.a))
	bar.draw_string(font, Vector2(x - wide / 2, y), Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

func _medal(at: Vector2, r: float, n: int, a := 1.0) -> void: ## a round of metal on a ribbon
	var col := Color(Color(Training.METAL[n]), a)
	for x in [-1, 1]: bar.draw_colored_polygon(PackedVector2Array([at + Vector2(x * r * 0.1, -r * 0.6), at + Vector2(x * r * 0.8, -r * 0.6), at + Vector2(x * r * 1.0, -r * 2.0), at + Vector2(x * r * 0.3, -r * 2.0)]), Color(Color("#B4322C") if x < 0 else Color("#8C2F39"), a))
	bar.draw_circle(at, r, col.darkened(0.35))
	bar.draw_circle(at, r * 0.88, col)
	bar.draw_circle(at, r * 0.68, col.darkened(0.16))
	var star := PackedVector2Array()
	for i in 10: star.append(at + Vector2.UP.rotated(i * TAU / 10) * r * (0.55 if i % 2 == 0 else 0.24))
	bar.draw_colored_polygon(star, col.lightened(0.35))

func _paint() -> void:
	if w.is_empty(): return
	var s := bar.size
	var di := info()
	if w.state == Training.INTRO:
		var k := smoothstep(0.0, 0.1, flight()) * smoothstep(0.4, 1.0, stands)
		bar.draw_rect(Rect2(Vector2.ZERO, s), Color(0.01, 0.01, 0.015, 1.0 - k))
		var a := 1.0 - smoothstep(0.85, 1.0, flight())
		_text("TRAINING YARD", s.x / 2, s.y * 0.44, 54, Color(GOLD, a), Kit.wide())
		_text("Six drills" if w.steps > 1 else "%s, for the %s" % [di.name, di.style], s.x / 2, s.y * 0.44 + 38, 21, Color(1, 1, 1, a))
		return
	var l := lane()
	if w.state == Training.READY:
		var wide := maxf(560.0, Kit.bold().get_string_size(Words.say(di.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 60.0)
		bar.draw_rect(Rect2(s.x / 2 - wide / 2, s.y * 0.24 - 54, wide, 168), Color(Kit.BG, 0.8))
		_text(di.style, s.x / 2, s.y * 0.24 - 24, 17, Kit.DIM)
		_text(di.name.to_upper(), s.x / 2, s.y * 0.24 + 18, 40, GOLD, Kit.wide())
		_text(di.text, s.x / 2, s.y * 0.24 + 52, 16, Kit.TEXT)
		for i in 3:
			var x := s.x / 2 + (i - 1) * 130.0
			_medal(Vector2(x - 26, s.y * 0.24 + 92), 9, i + 1)
			_text(str(di.medals[i]), x + 12, s.y * 0.24 + 95, 16, Color(Training.METAL[i + 1]))
		var n := ceili(left(w.ends))
		if n <= 3: _text(str(n), s.x / 2, s.y * 0.62, 90, Color(1, 1, 1, clampf(left(w.ends) - n + 1.0, 0.0, 1.0)), Kit.wide())
	elif w.state == Training.FIGHT and l:
		_score(s, l, di)
		for q in pops:
			var t: float = c.now - q[2]
			if t < 1.1: _text(q[0], s.x / 2, s.y * 0.42 - 28.0 * q[3] - 24.0 * (1.0 - pow(1.0 - t / 1.1, 3.0)), 24, Color(q[1], clampf((1.1 - t) * 3.0, 0.0, 1.0)))
		var t: float = c.now - medal_at
		if t < 1.8 and had: _medal(Vector2(s.x / 2, s.y * 0.24 + 40.0 * pow(1.0 - clampf(t * 4.0, 0.0, 1.0), 2.0)), 26, had, clampf((1.8 - t) * 3.0, 0.0, 1.0))
		if l.done: _text("Done! The others are still at it.", s.x / 2, s.y * 0.3, 20, Kit.TEXT)
	elif w.state in [Training.BETWEEN, Training.END]: _end(s, di)
	if w.lanes.size() > 1: _others()

## Points, how far to the next medal, and how long this group still stands.
func _score(s: Vector2, l: Dictionary, di: Dictionary) -> void:
	_text(str(int(l.points)), s.x / 2, 66, 40, Color.WHITE, Kit.wide())
	var r := Rect2(s.x / 2 - 170, 80, 340, 9)
	bar.draw_rect(r.grow(2), Color(0.03, 0.02, 0.05, 0.75))
	bar.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(l.points / float(Training.FULL), 0.0, 1.0), r.size.y)), Color(Training.METAL[had]) if had else Kit.WARM)
	for i in 3:
		var x: float = r.position.x + r.size.x * di.medals[i] / Training.FULL
		bar.draw_line(Vector2(x, r.position.y - 3), Vector2(x, r.end.y + 3), Color(Training.METAL[i + 1]), 2.0)
		bar.draw_circle(Vector2(x, r.end.y + 11), 6.0 if had > i else 4.5, Color(Color(Training.METAL[i + 1]), 1.0 if had > i else 0.45))
	if di.has("bolts"): return
	var n: int = w.groups
	for i in n: bar.draw_rect(Rect2(s.x / 2 + (i - n / 2.0) * 16 + 2, 116, 12, 4), GOLD if i < l.group else (Color.WHITE if i == l.group else Color(1, 1, 1, 0.25)))
	if left(until) < 3.0 and l.group < n: _text("%.0f" % ceilf(left(until)), s.x / 2, 146, 20, Kit.WARM)

func _others() -> void: ## with several, how everybody stands
	var list := range(w.lanes.size())
	var sum := func(i: int) -> int: return w.lanes[i].total.reduce(func(a, b): return a + b, 0) + (w.lanes[i].points if w.state == Training.FIGHT else 0)
	list.sort_custom(func(a, b): return sum.call(a) > sum.call(b))
	var y := 170.0
	for i in list:
		bar.draw_rect(Rect2(16, y, 210, 34), Color(Kit.BG, 0.72))
		bar.draw_texture_rect(GameView.face(c, seat(i)), Rect2(20, y + 3, 28, 28), false)
		bar.draw_string(Kit.bold(), Vector2(56, y + 22), Words.say(str(seat(i).get("name", ""))), HORIZONTAL_ALIGNMENT_LEFT, 100, 15, GOLD if i == my_seat() else Kit.TEXT)
		bar.draw_string(Kit.bold(), Vector2(150, y + 22), str(sum.call(i)), HORIZONTAL_ALIGNMENT_RIGHT, 66, 16, Color.WHITE)
		y += 38

func _end(s: Vector2, di: Dictionary) -> void:
	var i := my_seat()
	if i < 0 or i >= w.note.size(): return
	var e: Dictionary = w.note[i]
	var y := s.y * 0.30
	bar.draw_rect(Rect2(s.x / 2 - 240, y - 92, 480, 226), Color(Kit.BG, 0.78))
	if e.medal: _medal(Vector2(s.x / 2, y - 22), 34, e.medal)
	else: _text("No medal yet", s.x / 2, y - 22, 26, Kit.DIM)
	_text("%d points" % e.points, s.x / 2, y + 52, 34, Color.WHITE, Kit.wide())
	_text("A new record!" if e.new else "Your best is %d" % e.best, s.x / 2, y + 80, 16, GOLD if e.new else Kit.DIM)
	var next: int = e.medal + 1
	_text(("%d more for %s" % [di.medals[next - 1] - e.points, Training.MEDALS[next].to_lower()] if next < 4 else "There is nothing left to win here"), s.x / 2, y + 102, 15, Kit.TEXT)
	if alone(): _text(Controls.plain("[key:F] Once more"), s.x / 2, y + 126, 15, Kit.WARM)
