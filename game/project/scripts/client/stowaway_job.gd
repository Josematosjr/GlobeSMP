class_name StowawayJob
extends GameTable
## The small jobs on the freighter. Each takes a few seconds and one to four keys. While somebody works they can't look
## round: that is the danger. It is drawn exactly over the screen of the console they stand at, so the console itself
## seems to show it. kinds: route, code, gauge, cables, sort, and for repairs lights, leak, course and comms.

const COLS := [Color("#FF6B5A"), Color("#FFC46B"), Color("#5CE1FF"), Color("#7BE07B")]
const ARROWS := {KEY_W: 0, KEY_UP: 0, KEY_D: 1, KEY_RIGHT: 1, KEY_S: 2, KEY_DOWN: 2, KEY_A: 3, KEY_LEFT: 3}
var what := "job"
var kind := ""
var number := 0
var title := ""
var goal: Array = []
var at := 0
var wrong := 0.0
var slips := 0 ## how often it went wrong
var ready_t := -1.0
var drift := 0.6 ## of the ship, for the helm: 0 is on course
var pull := 1.0
var steady := 0.0
const STEP := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

func start() -> void:
	match kind:
		"code": for i in 6: goal.append(randi() % 4)
		"route": # a way over the map of stars that never crosses itself
			var p := Vector2i(0, 1)
			var seen := [p]
			while goal.size() < 9 and p.x < 6:
				var way := [1, 1, 0, 2].filter(func(k): return not seen.has(p + STEP[k]) and (p + STEP[k]).y in [0, 1, 2, 3])
				goal.append(way[randi() % way.size()])
				p += STEP[goal[-1]]
				seen.append(p)
		"course": goal = [0]
		"gauge": for i in 3: goal.append(randf_range(0.2, 0.8))
		"cables", "sort", "comms":
			if kind == "comms": kind = "cables"
			goal = [0, 1, 2, 3] if kind == "cables" else []
			while goal == [0, 1, 2, 3]: goal.shuffle()
			if kind == "sort": for i in 7: goal.append(randi() % 3)
		"lights": for i in 5: goal.append(0)
		"leak": goal = range(12)

func keys() -> String: return {"route": "Follow the course: [key:W] [key:A] [key:S] [key:D]", "course": "Hold the marker in the middle: [key:A] [key:D]", "code": "Press the arrows: [key:W] [key:A] [key:S] [key:D]", "gauge": "[key:Space] when the needle is in the green", "cables": "Which socket? [key:1] [key:2] [key:3] [key:4]", "sort": "[key:A] left   [key:S] middle   [key:D] right", "lights": "Switch all on: [key:1] [key:2] [key:3] [key:4] [key:5]", "leak": "Turn: [key:A] [key:D] [key:A] [key:D]"}[kind]

func _needle() -> float: return 0.5 + 0.48 * sin(pulse * (2.2 + at * 0.7))
func key(k: Key) -> bool:
	if ready_t >= 0 or at >= goal.size() and kind not in ["lights", "course"]: return k != KEY_ESCAPE
	match kind:
		"code": if ARROWS.has(k): _step(ARROWS[k] == goal[at], true)
		"route": if ARROWS.has(k): _step(ARROWS[k] == goal[at])
		"course": if k in [KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT]: drift += -0.17 if k in [KEY_A, KEY_LEFT] else 0.17
		"gauge": if k in [KEY_SPACE, KEY_ENTER, KEY_F]: _step(absf(_needle() - goal[at]) < 0.085)
		"cables": if k >= KEY_1 and k <= KEY_4: _step(goal[k - KEY_1] == at)
		"sort": if k in [KEY_A, KEY_S, KEY_D, KEY_LEFT, KEY_DOWN, KEY_RIGHT]: _step({KEY_A: 0, KEY_LEFT: 0, KEY_S: 1, KEY_DOWN: 1, KEY_D: 2, KEY_RIGHT: 2}[k] == goal[at])
		"lights": if k >= KEY_1 and k <= KEY_5:
			goal[k - KEY_1] = 1
			c.sfx.play("pop", -8, 1.1)
			if goal.min() == 1: ready_t = 0.0
		"leak": if k in [KEY_A, KEY_D, KEY_LEFT, KEY_RIGHT]: _step((k in [KEY_A, KEY_LEFT]) == (at % 2 == 0))
	return k != KEY_ESCAPE

func _step(right: bool, again := false) -> void:
	if right:
		at += 1
		c.sfx.play("pop", -10, 1.0 + at * 0.08)
		if at >= goal.size(): ready_t = 0.0
	else:
		wrong = 0.4
		slips += 1
		if again: at = 0
		c.sfx.play("stone", -12, 1.2)

func _process(dt: float) -> void:
	super._process(dt)
	wrong -= dt
	if kind == "course" and ready_t < 0:
		if Controls.down(KEY_A) or Controls.down(KEY_LEFT): drift -= dt * 0.9
		if Controls.down(KEY_D) or Controls.down(KEY_RIGHT): drift += dt * 0.9
		pull = lerpf(pull, sin(pulse * 1.7) + 0.6 * sin(pulse * 3.1 + 1.0), dt * 4.0)
		drift = clampf(drift + pull * dt * 0.55, -1.0, 1.0)
		steady += dt if absf(drift) < 0.22 else -dt * 0.7
		steady = maxf(0.0, steady)
		if steady > 2.0: ready_t = 0.0
	if ready_t >= 0:
		ready_t += dt
		if ready_t > maxf(0.35, 1.7 - pulse + ready_t):
			ready_t = -99.0
			set_process(false)
			view.finished(what, number)

func _arrow(p: Vector2, dir: int, r: float, col: Color) -> void:
	var f := Vector2.UP.rotated(dir * PI / 2)
	var s := f.orthogonal()
	draw_colored_polygon(PackedVector2Array([p + f * r, p + s * r * 0.8, p + s * r * 0.3, p + s * r * 0.3 - f * r, p - s * r * 0.3 - f * r, p - s * r * 0.3, p - s * r * 0.8]), col)

func _mark(p: Vector2, i: int, r: float) -> void: # every colour has a shape too
	match i:
		0: draw_circle(p, r, COLS[0], true, -1, true)
		1: draw_rect(Rect2(p - Vector2(r, r) * 0.85, Vector2(r, r) * 1.7), COLS[1])
		2: draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 1.1), p + Vector2(r, r * 0.8), p + Vector2(-r, r * 0.8)]), COLS[2])
		3: draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r * 1.2), p + Vector2(r, 0), p + Vector2(0, r * 1.2), p + Vector2(-r, 0)]), COLS[3])

## A little sign for each kind of job.
static func sign_(on: Control, p: Vector2, k: String, col: Color) -> void:
	match k:
		"route": on.draw_polyline(PackedVector2Array([p + Vector2(-6, 4), p + Vector2(-1, -2), p + Vector2(2, 2), p + Vector2(6, -5)]), col, 2, true)
		"code": for i in 3: on.draw_line(p + Vector2(-5, -4 + i * 4), p + Vector2([5, 1, 4][i], -4 + i * 4), col, 2)
		"gauge":
			on.draw_arc(p + Vector2(0, 3), 6, PI, TAU, 12, col, 2, true)
			on.draw_line(p + Vector2(0, 3), p + Vector2(3, -2), col, 2, true)
		"cables": on.draw_polyline(PackedVector2Array([p + Vector2(1, -6), p + Vector2(-3, 1), p + Vector2(3, -1), p + Vector2(-1, 6)]), col, 2, true)
		"sort": for q in [Vector2(-3, 2), Vector2(3, 2), Vector2(0, -4)]: on.draw_rect(Rect2(p + q - Vector2(2, 2), Vector2(4, 4)), col)
		"carry":
			on.draw_rect(Rect2(p + Vector2(-5, -2), Vector2(10, 7)), col, false, 2)
			on.draw_arc(p + Vector2(0, -2), 3, PI, TAU, 8, col, 2, true)

func unit() -> float: return maxf(view.screen_rect().size.x / 680.0, 0.4) if view else 1.0

func paint(u: float) -> void: # over the screen of the console. The world stays to be seen around it.
	var at_: Rect2 = view.screen_rect()
	var m := at_.get_center() + Vector2(sin(wrong * 60.0) * 6.0 * maxf(0.0, wrong) / 0.4, 0) * u
	var r := Rect2(m - Vector2(330, 212) * u, Vector2(660, 424) * u)
	box(r.grow(8 * u), Color("#070C1C"), Color.TRANSPARENT, 0, 4)
	box(r, Color("#0A1530"), Kit.BAD if wrong > 0 else (Kit.GOOD if ready_t >= 0 else Color(StowawayProps.KIND.get(kind, "#FFA63D"))), 2, 5)
	for i in 14: draw_line(r.position + Vector2(0, i * 30.3) * u, r.position + Vector2(660, i * 30.3) * u, Color(0.4, 0.7, 1.0, 0.035), 2)
	line(title.trim_suffix("  (only for show)"), r.position + Vector2(330, 34) * u, 22, Kit.TEXT)
	var o := m + Vector2(0, 20) * u
	match kind:
		"route":
			var g := func(p: Vector2i) -> Vector2: return o + Vector2(-270 + p.x * 90, -118 + p.y * 82) * u
			for x in 7: for y in 4: draw_circle(g.call(Vector2i(x, y)), 4 * u, Color(0.5, 0.65, 1.0, 0.35), true, -1, true)
			draw_arc(o + Vector2(290, 0) * u, 90 * u, PI * 0.6, PI * 1.4, 30, Color(0.36, 0.7, 1.0, 0.35), 3, true)
			var p := Vector2i(0, 1)
			for i in goal.size():
				var q: Vector2i = p + STEP[goal[i]]
				var a: Vector2 = g.call(p)
				var b: Vector2 = g.call(q)
				if i < at: draw_line(a, b, Kit.GOOD, 7 * u, true)
				else: draw_dashed_line(a, b, Kit.WARM if i == at else Color(Kit.GLOW, 0.75), (5 if i == at else 3) * u, 12 * u)
				if i == at:
					var ship := a.lerp(b, 0.06 + 0.05 * sin(pulse * 5.0))
					_arrow(ship, goal[i], 17 * u, Color.WHITE)
				draw_circle(b, 8 * u, Kit.GOOD if i < at else Color("#5C7CC8"), true, -1, true)
				p = q
			if at >= goal.size(): draw_circle(g.call(p), 18 * u, Kit.GOOD, true, -1, true)
			for i in 4: # the four directions to click
				var q := r.end - Vector2(80, 74) * u + Vector2.UP.rotated(i * PI / 2) * Vector2(40, 34) * u
				var k := Rect2(q - Vector2(17, 17) * u, Vector2(34, 34) * u)
				box(k, Color("#17224A"), Kit.GLOW if hit(k, key.bind([KEY_W, KEY_D, KEY_S, KEY_A][i])) else Kit.LINE, 1, 4)
				_arrow(q, i, 9 * u, Kit.DIM)
		"course":
			var w := 260 * u
			draw_rect(Rect2(o - Vector2(w, 34 * u), Vector2(w * 2, 68 * u)), Color("#101938"))
			draw_rect(Rect2(o - Vector2(w * 0.22, 34 * u), Vector2(w * 0.44, 68 * u)), Color("#1F6B46"))
			for i in 21: draw_line(o + Vector2((i - 10) * w / 10, 34 * u), o + Vector2((i - 10) * w / 10, (22 if i % 5 else 12) * u), Kit.LINE, 2)
			var x := o + Vector2(drift * w, 0)
			draw_colored_polygon(PackedVector2Array([x + Vector2(0, -44) * u, x + Vector2(17, 0) * u, x + Vector2(0, 44) * u, x + Vector2(-17, 0) * u]), Kit.GOOD if absf(drift) < 0.22 else Kit.WARM)
			draw_rect(Rect2(o + Vector2(-200, 92) * u, Vector2(400, 14) * u), Color("#101938"))
			draw_rect(Rect2(o + Vector2(-200, 92) * u, Vector2(400 * clampf(steady / 2.0, 0, 1), 14) * u), Kit.GOOD)
			for i in 2:
				var k := Rect2(o + Vector2(-290 if i == 0 else 220, 76) * u, Vector2(70, 50) * u)
				box(k, Color("#17224A"), Kit.GLOW if hit(k, key.bind(KEY_A if i == 0 else KEY_D)) else Kit.LINE, 1, 5)
				_arrow(k.get_center(), 3 if i == 0 else 1, 13 * u, Kit.TEXT)
		"code": for i in goal.size():
			var p := o + Vector2((i - 2.5) * 92, -50) * u
			box(Rect2(p - Vector2(40, 40) * u, Vector2(80, 80) * u), Color("#143A2C") if i < at else Color("#101938"), Kit.GOOD if i < at else (Kit.GLOW if i == at else Kit.LINE), 3 if i == at else 1)
			_arrow(p, goal[i], 24 * u, Kit.GOOD if i < at else Kit.TEXT)
			if i < 4: # the same four to click
				var q := o + Vector2(0, 118) * u + Vector2.UP.rotated(i * PI / 2) * Vector2(62, 32) * u
				box(Rect2(q - Vector2(28, 28) * u, Vector2(56, 56) * u), Color("#17224A"), Kit.GLOW if hit(Rect2(q - Vector2(28, 28) * u, Vector2(56, 56) * u), key.bind([KEY_W, KEY_D, KEY_S, KEY_A][i])) else Kit.LINE, 1)
				_arrow(q, i, 14 * u, Kit.DIM)
		"gauge":
			var g: float = goal[mini(at, 2)]
			var a := func(x: float) -> float: return PI + PI * x
			draw_arc(o + Vector2(0, 90) * u, 170 * u, PI, TAU, 60, Color("#1D2A55"), 34 * u, true)
			draw_arc(o + Vector2(0, 90) * u, 170 * u, a.call(g - 0.085), a.call(g + 0.085), 16, Color("#3FCB7A"), 34 * u, true)
			draw_line(o + Vector2(0, 90) * u, o + Vector2(0, 90) * u + Vector2.from_angle(a.call(_needle())) * 188 * u, Kit.WARM, 7 * u, true)
			draw_circle(o + Vector2(0, 90) * u, 16 * u, Kit.TEXT, true, -1, true)
			for i in 3: draw_circle(o + Vector2(-36 + i * 36, 136) * u, 11 * u, Kit.GOOD if i < at else Color("#1D2A55"), true, -1, true)
		"cables":
			for i in 4:
				var y := (i - 1.5) * 72 * u
				var to: int = goal.find(i)
				_mark(o + Vector2(-240 * u, y), i, 17 * u)
				if i < at: draw_polyline(PackedVector2Array([o + Vector2(-215 * u, y), o + Vector2(-90 * u, y), o + Vector2(90 * u, (to - 1.5) * 72 * u), o + Vector2(195 * u, (to - 1.5) * 72 * u)]), COLS[i], 10 * u, true)
				elif i == at: draw_line(o + Vector2(-215 * u, y), o + Vector2(-150 * u + sin(pulse * 5) * 8 * u, y), COLS[i], 10 * u, true)
				_mark(o + Vector2(222 * u, y), goal[i], 17 * u)
				line(str(i + 1), o + Vector2(270 * u, y), 18, Kit.TEXT)
				hit(Rect2(o + Vector2(190 * u, y - 32 * u), Vector2(110, 64) * u), key.bind(KEY_1 + i))
		"sort":
			for i in 3:
				var p := o + Vector2((i - 1) * 190, 96) * u
				box(Rect2(p - Vector2(70, 40) * u, Vector2(140, 80) * u), Color("#101938"), COLS[i], 3)
				_mark(p, i, 18 * u)
				hit(Rect2(p - Vector2(70, 40) * u, Vector2(140, 80) * u), key.bind([KEY_A, KEY_S, KEY_D][i]))
			for i in range(mini(goal.size(), at + 4) - 1, at - 1, -1):
				var p := o + Vector2(0, -112 + 4) * u + Vector2((i - at) * 118 - 170, 40) * u
				box(Rect2(p - Vector2(44, 40) * u, Vector2(88, 80) * u), Color("#8A5A2E") if i == at else Color("#4E3A2A"), Color("#D9A066"), 3)
				_mark(p, goal[i], 18 * u)
			line("%d left" % (goal.size() - at), r.position + Vector2(70, 34) * u, 14, Kit.DIM)
		"lights": for i in 5:
			var p := o + Vector2((i - 2) * 110, 0) * u
			box(Rect2(p - Vector2(34, 74) * u, Vector2(68, 148) * u), Color("#101938"), Kit.WARM if goal[i] else Kit.LINE, 2)
			box(Rect2(p + Vector2(-24, -64 if goal[i] else 4) * u, Vector2(48, 60) * u), Color("#FFC46B") if goal[i] else Color("#4A567A"))
			if not Controls.pad: line(str(i + 1), p + Vector2(0, 100) * u, 18, Kit.TEXT)
			hit(Rect2(p - Vector2(34, 74) * u, Vector2(68, 148) * u), key.bind(KEY_1 + i))
		"leak":
			var turn := at * PI / 6
			draw_arc(o, 118 * u, -PI / 2, -PI / 2 + TAU * at / 12.0, 50, Kit.GOOD, 14 * u, true)
			draw_arc(o, 88 * u, 0, TAU, 50, Color("#5CE1FF"), 20 * u, true)
			for i in 3: draw_line(o + Vector2.from_angle(turn + i * PI / 3) * 84 * u, o - Vector2.from_angle(turn + i * PI / 3) * 84 * u, Color("#5CE1FF"), 14 * u, true)
			draw_circle(o, 22 * u, Kit.TEXT, true, -1, true)
			if not Controls.pad: line("A" if at % 2 == 0 else "D", o + Vector2(-190 if at % 2 == 0 else 190, 0) * u, 40, Kit.GLOW)
			hit(Rect2(o - Vector2(125, 125) * u, Vector2(250, 250) * u), func(): if ready_t < 0: _step(true))
	if ready_t >= 0: line("Done", r.position + Vector2(330, 388) * u, 24, Kit.GOOD)
	if kind == "gauge": hit(r, key.bind(KEY_SPACE))
