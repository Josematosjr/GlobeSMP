class_name GameRace
extends GameView
## A race as the player sees it: the gates in the world, the rivals, the place, the lap and the clock.
## Everything the server doesn't say is worked out here from its clock: see race.gd.

var track: Race
var gates: RaceGates
var bar: Control
var rivals := {} ## seat -> Vehicle
var shown := {} ## seat -> where it was drawn last
var was = null ## where the own craft was one frame ago
var mine := 0 ## gates passed, as seen here; the server has the last word
var split := ["", 0.0, Color.WHITE] ## what stands in the middle for a moment: text, until when, colour
var held := 0.0 ## after going back to a gate one waits a moment
var counted := 99
var result := {}
var order: Array = []
var order_t := 0.0

func bag() -> bool: return false
func place() -> Array:
	if track == null: return ["Race", "", "", ""]
	return [track.course.name, "Gate %d of %d" % [clampi(posmod(mine - 1, track.gates.size()) + 1, 1, track.gates.size()), track.gates.size()] if mine > 0 else Data.planets[track.body].name, "", ""]

func setup() -> void:
	if d.course == null: return
	if track == null or track.course.id != d.course:
		_clear()
		track = Race.new(d.course, c.player.world() if c.view.body == Data.planet_index[Race.of(d.course).world] else null)
		gates = RaceGates.new()
		c.view.add_child(gates)
		gates.setup(track)
		for i in d.plans:
			var v := Vehicle.new().build(track.kind.craft)
			c.view.add_child(v)
			v.set_gear(0.0)
			rivals[int(i)] = v
			var name_ := Label3D.new()
			name_.text = seat(int(i)).get("name", "")
			name_.font = Kit.bold()
			name_.font_size = 40
			name_.pixel_size = 0.012
			name_.outline_size = 12
			name_.modulate = Color("#EAF0FF")
			name_.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			name_.fixed_size = false
			name_.position.y = 4.2 if track.course.kind == "air" else 3.0
			name_.visibility_range_end = 140.0
			v.add_child(name_)
	if d.me >= 0:
		mine = int(d.got[d.me])
		if float(d.time[d.me]) > 0.0: result = {"t": d.time[d.me], "record": false}
	if bar == null:
		bar = Control.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.ui.full(bar)
		add_child(bar)
		bar.draw.connect(_paint)

func done() -> void: _clear()
func _clear() -> void:
	if gates: gates.queue_free()
	gates = null
	for i in rivals: rivals[i].queue_free()
	rivals = {}
	shown = {}
	track = null
	result = {}
	was = null
	mine = 0

func clock() -> float: return c.view.time - float(d.go) if float(d.get("go", 0.0)) > 0.0 else -99.0 ## seconds since the start
func racing() -> bool: return d.get("me", -1) >= 0 and seat(d.me).get("state", "") == "in" and c.player.veh != ""
func put(p: Vector3) -> Vector3: return c.view.loc(track.world(p))

func news(k: String, x: Dictionary) -> void:
	match k:
		"pass":
			if x.i < d.got.size(): d.got[x.i] = x.n
			if x.i == d.me: mine = maxi(mine, x.n)
		"through":
			d.time[x.i] = x.t
			d.got[x.i] = track.need(d.laps)
			if x.i == d.me:
				result = x
				mine = track.need(d.laps)
				c.sfx.play("chime", 0, 1.5)
			elif d.me >= 0 and result.is_empty(): _say("%s is through: %s" % [seat(x.i).name, Race.clock(x.t)], Kit.TEXT, 3.0)

func _say(text: String, col: Color, long := 1.6) -> void: split = [text, c.now + long, col]

func driving(keys: Array) -> Array: return keys.filter(func(k): return k[0] not in ["LMB", "R", "F", "Q E"]) + [["F", "Back to the last gate"]]

func key(k: Key) -> bool:
	if k == KEY_R and racing(): return true # the autopilot stays out of it
	if k != KEY_F or not racing(): return false
	if clock() > 0.0 and mine > 0 and result.is_empty() and held <= 0.0: _back()
	return true

## Back to the last gate, for whoever is stuck or has missed one. It costs two seconds.
func _back() -> void:
	held = 2.0
	c.sfx.play("place", 0, 0.6)
	_say("Back at gate %d" % (posmod(mine - 1, track.gates.size()) + 1), Kit.TEXT)

## Holds the own craft still: before the start, and after going back.
func _hold(p: Vector3, dir: Vector3) -> void:
	var y = c.player
	y.l = put(p)
	if track.course.kind != "air": y.l.y = maxf(y.surface(y.l + Vector3(0, 6, 0)), y.l.y - 3.0) + (PlayerDrive.FLOAT if track.course.kind == "sea" else 0.0)
	y.vel = Vector3.ZERO
	y.speed = 0.0
	y.yaw = Race.turn_of(dir)
	y.drive_yaw = y.yaw
	y.pitch = 0.0
	y.roll = 0.0
	y.flight.slide = Vector2.ZERO
	y.flight.acc = 0.0
	was = null

func step(dt: float) -> void:
	if track == null or c.view.body != track.body: return
	var t := clock()
	bar.queue_redraw()
	if racing():
		if t < 0.0:
			var g := track.grid(int(d.slots[d.me]))
			_hold(g[0], g[1])
		elif held > 0.0:
			held -= dt
			var g: Dictionary = track.gates[posmod(mine - 1, track.gates.size())]
			_hold(g.p + Vector3(g.n) * 2.0, g.n)
		elif result.is_empty(): _look(t)
	var n := ceili(-t)
	if n != counted and t > -4.0 and t < 1.0:
		counted = n
		c.sfx.play("chime", -4 if n > 0 else 0, 0.8 if n > 0 else 1.6)
	gates.next = mine % track.gates.size()
	gates.last = mine == track.need(d.laps) - 1
	gates.step(dt, put)
	for i in rivals: _rival(i, rivals[i], maxf(t, 0.0), dt)
	order_t -= dt
	if order_t <= 0.0:
		order_t = 0.25
		_order(t)

## Was the next gate passed since the last frame? The server looks for itself; this is only so that one hears it at once.
func _look(t: float) -> void:
	var here: Vector3 = track.local(c.player.pos())
	if was != null and here.distance_to(was) < 60.0 and track.passes(mine, was, here) >= 0.0 and mine < track.need(d.laps):
		var n: int = track.gates.size()
		gates.passed(mine)
		mine += 1
		c.sfx.play("chime", -6, 1.0 + 0.04 * (mine % 8))
		if mine > 1 and mine % n == 1 and mine < track.need(d.laps): _say("Last lap" if (mine - 1) / n == int(d.laps) - 1 else "Lap %d" % ((mine - 1) / n + 1), Kit.WARM, 2.2)
	was = here

func _rival(i: int, v: Vehicle, t: float, dt: float) -> void:
	var b: Dictionary = d.plans[i]
	var go := track.gone(b, t)
	var a := track.at(go)
	var next := track.at(go + 14.0 + b.v * 0.25)
	var wide := lerpf(1.0, 0.75 + 0.25 * sin(t * 0.31 + b.f), smoothstep(0.0, 5.0, t))
	var p: Vector3 = a[0] + Race.side(a[1]) * b.side * wide
	var at := put(p)
	var far: float = at.distance_to(c.player.l)
	v.visible = far < 900.0
	if not v.visible: return
	var kind: String = track.course.kind
	var tilt := 0.0
	if kind == "air": at.y += sin(t * 1.3 + b.f) * 1.2
	elif far < 260.0:
		var w: GlobeWorld = c.player.world()
		var q: Array = track.world(p)
		if w.is_loaded(int(q[0]), int(q[2])): at.y = c.player.surface(at + Vector3(0, 5, 0))
	if kind == "sea": at.y += PlayerDrive.FLOAT + sin(t * 1.7 + b.f) * 0.12
	var old: Vector3 = shown.get(i, [at, at])[0]
	if old.distance_to(at) < 30.0: at.y = lerpf(old.y, at.y, 1.0 - exp(-9.0 * dt))
	var fast := track.gone(b, t + 0.1) - track.gone(b, t)
	var bend: float = clampf(wrapf(Race.turn_of(next[1]) - Race.turn_of(a[1]), -PI, PI), -1.0, 1.0)
	tilt = clampf((at.y - old.y) / maxf(old.distance_to(at), 0.05), -0.7, 0.7) if old != at else 0.0
	var turn := Basis(Vector3.UP, Race.turn_of(a[1])) * Basis(Vector3.RIGHT, clampf(tilt * 0.8, -0.5, 0.5)) * Basis(Vector3.BACK, bend * (1.1 if kind == "air" else 0.25))
	v.quaternion = v.quaternion.slerp(Quaternion(turn.orthonormalized()), 1.0 - exp(-7.0 * dt)) if shown.has(i) else Quaternion(turn.orthonormalized())
	v.position = at
	shown[i] = [at, t]
	var on := clampf(fast * 10.0 / track.kind.speed, 0.0, 1.0)
	if t > 0.0 and c.view.time < float(d.go) + 1.0: on = 1.0
	v.thrust(on, on * 0.4, 0.3 if kind == "sea" else 1.0 - on)
	v.roll(dt, fast * 10.0 * dt, bend)

func _far(i: int, t: float) -> float:
	if float(d.time[i]) > 0.0: return 10000000.0 - float(d.time[i])
	if d.plans.has(i): return track.gone(d.plans[i], maxf(t, 0.0))
	if i == d.me: return track.done(mine, track.local(c.player.pos()))
	var p: Dictionary = c.ents.people.get(int(seat(i).get("peer", 0)), {})
	return track.done(int(d.got[i]), track.local(p.pos)) if p.has("pos") else 0.0

func _order(t: float) -> void:
	order = range(mini(round_.seats.size(), d.got.size())).filter(func(i): return seat(i).state != "out").map(func(i): return [_far(i, t), i])
	order.sort_custom(func(a, b): return a[0] > b[0])

func marks() -> Array:
	if track == null or not racing() or not result.is_empty(): return []
	var g: Dictionary = track.gates[mine % track.gates.size()]
	var p := put(g.p) + Vector3(0, 0.0 if track.course.kind == "air" else 5.0, 0)
	return [{"name": "Start" if mine == 0 else ("Finish" if gates and gates.last else "Gate %d" % (mine % track.gates.size() + 1)), "at": p, "dist": p.distance_to(c.player.l), "color": RaceGates.NEXT, "main": true, "sign": "race"}]

# ------------------------------------------------------------------ on the screen
## Where the next gate is when it can't be seen: an arrow around the middle.
func _arrow() -> void:
	var cam: Camera3D = c.view.cam
	var at := put(track.gates[mine % track.gates.size()].p)
	var p := cam.to_local(at)
	var on := cam.unproject_position(at) if p.z < 0.0 else Vector2(-1, -1)
	if p.z < 0.0 and Rect2(Vector2.ZERO, bar.size).grow(-20).has_point(on): return
	var way := Vector2(p.x, -p.y).normalized()
	if p.z > 0.0 and absf(way.y) > absf(way.x): way = Vector2(signf(p.x) if p.x != 0.0 else 1.0, 0.0) # behind: turn, don't loop
	var o := bar.size / 2 + way * Vector2(bar.size.x * 0.3, bar.size.y * 0.32)
	var s := way.orthogonal()
	for k in 2: bar.draw_colored_polygon([o + way * (26 - k * 20), o + s * 17 - way * (4 + k * 20), o - way * (-6 + k * 20), o - s * 17 - way * (4 + k * 20)], Color(RaceGates.NEXT, 0.95 - k * 0.45))
func _write(p: Vector2, s: String, px: int, col: Color) -> void: bar.draw_string(Kit.bold(), p, Words.say(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
func _wide(s: String, px: int) -> float: return Kit.bold().get_string_size(Words.say(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
func _middle(s: String, y: float, px: int, col: Color) -> void:
	var p := Vector2((bar.size.x - _wide(s, px)) / 2, y)
	bar.draw_string_outline(Kit.bold(), p, Words.say(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px, 8, Color(0.01, 0.02, 0.06, 0.8 * col.a))
	bar.draw_string(Kit.bold(), p, Words.say(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
static func nth(n: int) -> String: return "%d%s" % [n, "th" if n % 100 in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")]

static var _panel: StyleBoxFlat
func _paint() -> void:
	if track == null or order.is_empty() or c.ui.name_ != "": return
	if _panel == null: _panel = Kit.box(Color(0.039, 0.063, 0.141, 0.84), 8, 0, Kit.LINE)
	var s := bar.size
	var t := clock()
	var r := Rect2(16, 16, 250, 92 + order.size() * 24)
	bar.draw_style_box(_panel, r)
	var me := -1
	for k in order.size(): if order[k][1] == d.me: me = k
	var x := r.position.x + 14
	if me >= 0:
		var a := nth(me + 1)
		_write(Vector2(x, 54), a, 34, Kit.GLOW if me else Kit.WARM)
		_write(Vector2(x + _wide(a, 34) + 8, 54), "of %d" % order.size(), 15, Kit.DIM)
	else: _write(Vector2(x, 50), "Watching", 24, Kit.GLOW)
	var now := Race.clock(clampf(float(result.t) if result else t, 0.0, 5999.0))
	_write(Vector2(r.end.x - 14 - _wide(now, 20), 44), now, 20, Kit.TEXT)
	var lap := "Lap %d of %d" % [clampi((mine - 1) / track.gates.size() + 1, 1, d.laps), d.laps]
	if me >= 0: _write(Vector2(r.end.x - 14 - _wide(lap, 13), 64), lap, 13, Kit.DIM)
	var y := 92.0
	for k in order.size():
		var i: int = order[k][1]
		var own: bool = i == d.me
		if own: bar.draw_rect(Rect2(r.position.x + 6, y - 15, r.size.x - 12, 22), Color(Kit.ACCENT, 0.22))
		bar.draw_texture_rect(GameView.face(c, seat(i)), Rect2(x + 22, y - 13, 18, 18), false)
		_write(Vector2(x, y + 2), str(k + 1), 14, Kit.WARM if k == 0 else Kit.DIM)
		_write(Vector2(x + 48, y + 2), "You" if own else str(seat(i).name), 14, Kit.TEXT)
		var gap := ""
		if float(d.time[i]) > 0.0: gap = Race.clock(d.time[i])
		elif me >= 0 and not own and t > 0.0 and result.is_empty(): gap = "%+.1f s" % ((order[me][0] - order[k][0]) / track.kind.speed * 1.25)
		if gap != "": _write(Vector2(r.end.x - 14 - _wide(gap, 13), y + 2), gap, 13, Kit.GOOD if float(d.time[i]) > 0.0 else Kit.DIM)
		y += 24
	if t < 0.0:
		var n := ceili(-t)
		if t > -20.0:
			_middle(str(n), s.y * 0.36, int(92 + 40 * (n + t) * -1 + 40), Kit.WARM)
		_middle(track.course.name, s.y * 0.36 + 44, 24, Kit.TEXT)
		_middle(str(track.course.text), s.y * 0.36 + 70, 15, Kit.DIM.lerp(Kit.TEXT, 0.5))
	elif t < 1.0: _middle("Go!", s.y * 0.36, 96, Color(Kit.GOOD, 1.0 - t * t))
	elif result:
		var m := track.medal(d.laps, result.t)
		_middle("%s place" % nth(me + 1), s.y * 0.3, 54, Kit.WARM if me == 0 else Kit.TEXT)
		_middle(Race.clock(result.t) + ("   " + Race.MEDALS[m] if m >= 0 else ""), s.y * 0.3 + 38, 26, [Color("#D9905A"), Color("#D6DEEA"), Color("#FFD166")][m] if m >= 0 else Kit.TEXT)
		if result.get("record", false): _middle("Your best time on this course", s.y * 0.3 + 66, 17, Kit.GOOD)
	if racing() and result.is_empty() and t > 0.0: _arrow()
	if t < 1.0 or result: return
	if split[1] > c.now: _middle(split[0], s.y * 0.3, 28, Color(split[2], clampf((split[1] - c.now) * 3.0, 0, 1)))
	elif mine > 0 and was != null: # going the wrong way
		var g: Dictionary = track.gates[mine % track.gates.size()]
		var to: Vector3 = g.p - was
		if (was - Vector3(g.p)).dot(g.n) > 25.0 and to.length() < 260.0: _middle("You missed a gate. Turn round, or [F] back to the last one".replace("[F]", "press %s:" % Controls.plain("[key:F]")), s.y * 0.3, 20, Kit.WARM)
