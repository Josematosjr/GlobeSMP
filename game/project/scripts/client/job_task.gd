class_name JobTask
extends StowawayJob
## The small tasks of the professions: those of the freighter, and these. exam: ask where it hurts and look there. beat: press
## in the rhythm of a heart. wrap: a bandage goes round and round. probe: test a cable, the fault is where the power ends.
## level: two screws bring the bubble to the middle. Data: "do" in data/jobs/<id>.json.

const PLACES := ["Head", "Chest", "Arm", "Leg"]
const HURTS := {"fever": [0, "I'm hot and cold, and everything turns."], "breath": [1, "I can't... get any... air."], "heart": [1, "It races, and then it stops. Here, inside."], "cut": [2, "It won't stop bleeding, look at my sleeve."], "break": [3, "I fell. I can't put any weight on it."]}
const TURN := [KEY_W, KEY_D, KEY_S, KEY_A]
const POINTS := 6 ## places on the cable to test
const PERIOD := 0.78
const NEAR := 0.17 ## of a second beside the beat
const MIDDLE := 0.2
var next := {} ## the step after this one: what the examination will find
var looked := {}
var bubble := Vector2(0.7, -0.5)
var beaten := -1

func _mine() -> bool: return kind in ["exam", "beat", "wrap", "probe", "level"]
func start() -> void:
	match kind:
		"exam": goal = [HURTS.get(next.get("ail", "cut"), HURTS.cut)[0]]
		"beat": goal = range(8)
		"wrap": goal = range(12)
		"probe": goal = [randi_range(0, POINTS)] # so many points have power
		"level":
			goal = [0]
			bubble = Vector2.from_angle(randf() * TAU) * 0.85
		_: super()

func keys() -> String:
	if not _mine(): return super()
	return {"exam": "Where does it hurt? [key:1] [key:2] [key:3] [key:4]", "beat": "[key:Space] when the ring meets the heart", "wrap": "Round and round: [key:W] [key:D] [key:S] [key:A]", "probe": "Test the cable: [key:1] to [key:6]. The fault is where the power ends", "level": "Bring the bubble to the middle: [key:W] [key:A] [key:S] [key:D]"}[kind]

func key(k: Key) -> bool:
	if not _mine(): return super(k)
	if ready_t >= 0.0: return k != KEY_ESCAPE
	match kind:
		"exam": if k >= KEY_1 and k <= KEY_4 and not looked.has(k - KEY_1):
			looked[k - KEY_1] = true
			_step(k - KEY_1 == goal[0])
		"beat": if k in [KEY_SPACE, KEY_ENTER, KEY_F]:
			var n := roundi(pulse / PERIOD)
			if n != beaten: _step(absf(pulse - n * PERIOD) < NEAR)
			beaten = n
		"wrap": if ARROWS.has(k): _step(ARROWS[k] == at % 4)
		"probe": if k >= KEY_1 and k < KEY_1 + POINTS and not looked.has(k - KEY_1):
			var i: int = k - KEY_1
			looked[i] = i < goal[0]
			if looked.size() > 4: slips += 1 # three are enough for who thinks
			c.sfx.play("pop" if looked[i] else "stone", -10, 1.3 if looked[i] else 1.0)
			if (goal[0] == 0 or looked.has(goal[0] - 1)) and (goal[0] == POINTS or looked.has(goal[0])): ready_t = 0.0
		"level": if ARROWS.has(k): bubble += Vector2(STEP[ARROWS[k]]) * 0.1
	return k != KEY_ESCAPE

const STICK := {"code": [KEY_W, KEY_D, KEY_S, KEY_A], "route": [KEY_W, KEY_D, KEY_S, KEY_A], "wrap": [KEY_W, KEY_D, KEY_S, KEY_A], "leak": [0, KEY_D, 0, KEY_A], "sort": [0, KEY_D, KEY_S, KEY_A]}
var flicked := false
## The left stick of a controller does what W, A, S and D do: pushed for each step, or held for what drifts.
func pad_sticks(left: Vector2, _right: Vector2, dt: float) -> bool:
	if ready_t >= 0.0 or kind not in ["level", "course"] and not STICK.has(kind): return false
	if kind == "level": bubble += left * dt * 1.1
	elif kind == "course": drift += left.x * dt * 0.9
	elif left.length() < 0.35: flicked = false
	elif left.length() > 0.6 and not flicked:
		flicked = true
		var way := posmod(roundi((left.angle() + PI / 2) / (PI / 2)), 4)
		if STICK[kind][way] != 0: key(STICK[kind][way])
	return left != Vector2.ZERO

func _process(dt: float) -> void:
	if kind == "level" and ready_t < 0.0:
		var to := Vector2(Controls.down(KEY_D) + Controls.down(KEY_RIGHT) - Controls.down(KEY_A) - Controls.down(KEY_LEFT), Controls.down(KEY_S) + Controls.down(KEY_DOWN) - Controls.down(KEY_W) - Controls.down(KEY_UP))
		bubble += (to * 1.0 + Vector2(sin(pulse * 1.3), cos(pulse * 1.0 + 0.6)) * 0.24) * dt
		bubble = bubble.limit_length(1.0)
		steady = maxf(0.0, steady + (dt if bubble.length() < MIDDLE else -dt * 0.7))
		if steady > 1.6: ready_t = 0.0
	super(dt)

func paint(u: float) -> void:
	super(u)
	var r: Rect2 = view.screen_rect()
	if Controls.pad and ready_t < 0.0 and (kind in ["level", "course"] or STICK.has(kind)): line("Left stick", r.position + Vector2(74, 34) * u, 14, Kit.DIM)
	if not _mine(): return
	var o := r.get_center() + Vector2(0, 20) * u
	match kind:
		"exam": _exam(o, u)
		"beat": _beat(o, u)
		"wrap": _wrap(o, u)
		"probe": _probe(o, u)
		"level": _level(o, u)

func _key_box(k: Rect2, t: String, press: Key, col := Kit.LINE) -> void:
	box(k, Color("#17224A"), Kit.GLOW if hit(k, key.bind(press)) else col, 2, 6)
	if t: line(t, k.get_center(), 16, Kit.TEXT)

func _exam(o: Vector2, u: float) -> void:
	var body := o + Vector2(-170, -4) * u
	var skin := Color("#33508F")
	draw_circle(body + Vector2(0, -112) * u, 27 * u, skin, true, -1, true)
	box(Rect2(body + Vector2(-34, -80) * u, Vector2(68, 104) * u), skin, Color.TRANSPARENT, 0, 12)
	for x in [-1, 1]:
		box(Rect2(body + Vector2(x * 50 - 11, -78) * u, Vector2(22, 100) * u), skin, Color.TRANSPARENT, 0, 9)
		box(Rect2(body + Vector2(x * 18 - 13, 28) * u, Vector2(26, 112) * u), skin, Color.TRANSPARENT, 0, 9)
	line("\"%s\"" % HURTS.get(next.get("ail", "cut"), HURTS.cut)[1], o + Vector2(0, -160) * u, 16, Kit.WARM)
	for i in 4:
		var p: Vector2 = body + [Vector2(0, -112), Vector2(0, -42), Vector2(50, -26), Vector2(-18, 88)][i] * u
		var bad: bool = looked.has(i) and i == goal[0]
		var col := Kit.BAD if bad else (Kit.GOOD if looked.has(i) else Kit.GLOW)
		draw_arc(p, (15 + (3 * sin(pulse * 5.0 + i) if not looked.has(i) else 0.0)) * u, 0, TAU, 24, col, 3 * u, true)
		var k := Rect2(o + Vector2(-20, -118 + i * 64) * u, Vector2(300, 52) * u)
		draw_line(p + Vector2(16, 0) * u, Vector2(k.position.x, k.get_center().y), Color(col, 0.3), 2)
		_key_box(k, "", KEY_1 + i, col if looked.has(i) else Kit.LINE)
		line(("" if Controls.pad else str(i + 1) + "   ") + PLACES[i], k.position + Vector2(18, 26) * u, 17, Kit.TEXT, null, false)
		if looked.has(i): line("Here it is" if bad else "All fine", k.position + Vector2(210, 26) * u, 15, col)

func _beat(o: Vector2, u: float) -> void:
	var off := pulse - roundi(pulse / PERIOD) * PERIOD
	var big := 1.0 + 0.14 * maxf(0.0, 1.0 - absf(off) / 0.14)
	o.y -= 16 * u
	var pts := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		pts.append(o + Vector2(16 * pow(sin(a), 3), -(13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a))) * 4.4 * u * big)
	draw_colored_polygon(pts, Color("#FF5E6E") if absf(off) < NEAR else Color("#9C3D55"))
	draw_arc(o, 84 * u, 0, TAU, 60, Color(Kit.GOOD, 0.6), 5 * u, true)
	draw_arc(o, (84 + 120 * (1.0 - fposmod(pulse, PERIOD) / PERIOD)) * u, 0, TAU, 60, Kit.WARM, 4 * u, true)
	for i in goal.size(): draw_circle(o + Vector2((i - 3.5) * 32, 136) * u, 10 * u, Kit.GOOD if i < at else Color("#1D2A55"), true, -1, true)
	hit(Rect2(o - Vector2(120, 100) * u, Vector2(240, 200) * u), key.bind(KEY_SPACE))

func _wrap(o: Vector2, u: float) -> void:
	box(Rect2(o + Vector2(-290, -46) * u, Vector2(300, 92) * u), Color("#C98F6A"), Color.TRANSPARENT, 0, 40)
	box(Rect2(o + Vector2(-190, -46) * u, Vector2(100, 92) * u), Color("#B4544A") if at < 4 else Color("#C98F6A"), Color.TRANSPARENT, 0, 6)
	for i in at: # each quarter lays a piece of it over the wound
		var x := -200 + i * 10
		draw_line(o + Vector2(x, 50) * u, o + Vector2(x + 14, -50) * u, Color("#F4EFE2") if i % 2 else Color("#DDD6C4"), 13 * u, true)
	var m := o + Vector2(185, 0) * u
	draw_arc(m, 74 * u, 0, TAU, 50, Color("#1D2A55"), 12 * u, true)
	draw_arc(m, 74 * u, -PI / 2, -PI / 2 + TAU * at / goal.size(), 50, Kit.GOOD, 12 * u, true)
	for i in 4:
		var q := m + Vector2.UP.rotated(i * PI / 2) * 74 * u
		var on := i == at % 4 and ready_t < 0.0
		_key_box(Rect2(q - Vector2(26, 26) * u, Vector2(52, 52) * u), "", TURN[i], Kit.WARM if on else Kit.LINE)
		_arrow(q, (i + 1) % 4, 14 * u, Kit.WARM if on else Kit.DIM)

func _probe(o: Vector2, u: float) -> void:
	var x := func(i: float) -> Vector2: return o + Vector2(-264 + (i + 1) * 528.0 / (POINTS + 1), -36 + (18 if int(i) % 2 else -18)) * u
	var all := ready_t >= 0.0
	for i in range(-1, POINTS):
		var a: Vector2 = x.call(i)
		var b: Vector2 = x.call(i + 1)
		var live: bool = i < 0 or looked.get(i, false) or range(i, POINTS).any(func(k): return looked.get(k, false))
		if all and i + 1 == goal[0]: # the broken place
			draw_line(a, a.lerp(b, 0.36), Kit.GOOD, 9 * u, true)
			draw_line(a.lerp(b, 0.64), b, Color("#5A3140"), 9 * u, true)
			for k in 3: draw_line(a.lerp(b, 0.5), a.lerp(b, 0.5) + Vector2.from_angle(pulse * 9.0 + k * 2.1) * 20 * u, Kit.WARM, 3 * u, true)
		else: draw_line(a, b, Kit.GOOD if live and (i + 1 < goal[0]) and (looked.get(i + 1, false) or range(i + 1, POINTS).any(func(k): return looked.get(k, false))) else Color("#4A567A"), 9 * u, true)
	line("Power", x.call(-1) + Vector2(0, -40) * u, 14, Kit.GOOD)
	draw_circle(x.call(-1), 15 * u, Kit.GOOD, true, -1, true)
	line("Machine", x.call(POINTS) + Vector2(-6, -44) * u, 14, Kit.BAD)
	draw_circle(x.call(POINTS), 15 * u, Kit.BAD, true, -1, true)
	for i in POINTS:
		var p: Vector2 = x.call(i)
		var col: Color = Kit.LINE if not looked.has(i) else (Kit.GOOD if looked[i] else Kit.BAD)
		_key_box(Rect2(p - Vector2(24, 24) * u, Vector2(48, 48) * u), "" if Controls.pad else str(i + 1), KEY_1 + i, col)
		if looked.has(i): line("Power" if looked[i] else "Dead", p + Vector2(0, 44) * u, 13, col)
	line("Test between the last place with power and the first without.", o + Vector2(0, 96) * u, 15, Kit.DIM)

func _level(o: Vector2, u: float) -> void:
	var ok := bubble.length() < MIDDLE
	draw_circle(o, 128 * u, Color("#1C3F2E"), true, -1, true)
	draw_circle(o, 118 * u, Color("#7FBF5A"), true, -1, true)
	draw_arc(o, 118 * MIDDLE * 1.6 * u, 0, TAU, 40, Color("#14301F"), 4 * u, true)
	draw_line(o - Vector2(118, 0) * u, o + Vector2(118, 0) * u, Color(0.08, 0.2, 0.12, 0.5), 2)
	draw_line(o - Vector2(0, 118) * u, o + Vector2(0, 118) * u, Color(0.08, 0.2, 0.12, 0.5), 2)
	var b := o + bubble * 98 * u
	draw_circle(b, 21 * u, Color("#E9FFD8") if ok else Color("#CDEBB4"), true, -1, true)
	draw_circle(b + Vector2(-6, -7) * u, 6 * u, Color.WHITE, true, -1, true)
	draw_rect(Rect2(o + Vector2(-200, 144) * u, Vector2(400, 12) * u), Color("#101938"))
	draw_rect(Rect2(o + Vector2(-200, 144) * u, Vector2(400 * clampf(steady / 1.6, 0, 1), 12) * u), Kit.GOOD)
	for i in 4:
		var q := o + Vector2(232, 0) * u + Vector2.UP.rotated(i * PI / 2) * 46 * u
		_key_box(Rect2(q - Vector2(22, 22) * u, Vector2(44, 44) * u), "", TURN[i])
		_arrow(q, i, 13 * u, Kit.TEXT)
