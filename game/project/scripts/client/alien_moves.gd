class_name AlienMoves
extends RefCounted
## Everything the people of the station can do with their bodies, as short clips that all of them share.
## A move is a function that fills in the angles of a body for one moment (t runs from 0 to 1). It is worked out once
## for a dozen moments a second and kept as an animation, so the engine plays it for sixty people at little cost.
## Adding a move: a line in LIST and a branch in _pose(). `-- --selftest aliens --sheet <file.png>` draws them all.
##
## Angles as in Avatar: +x swings a hanging limb forward, -x leans a standing body forward, +z moves a hanging limb to the
## person's right, +y turns to the left. Bones by letter: H hips, T torso, D head, then right and left A arm, F lower arm, L leg, S shin.

## name: [seconds, does it repeat, what is held (see AlienProps), picks up speed with the feet: blocks for one full step cycle]
const LIST := {
	# on the way
	"walk": [1.0, true, "", 1.55], "stroll": [1.0, true, "", 1.35], "hurry": [1.0, true, "", 1.85], "trudge": [1.0, true, "", 1.15], "bounce": [1.0, true, "", 1.5], "march": [1.0, true, "", 1.6],
	"swagger": [1.0, true, "", 1.5], "walk_talk": [2.0, true, "", 2.9], "walk_listen": [2.0, true, "", 2.9], "walk_read": [2.0, true, "tablet", 2.5], "walk_carry": [1.0, true, "box", 1.3], "walk_serve": [1.0, true, "tray", 1.45], "walk_broom": [1.0, true, "broom", 1.4],
	"walk_bag": [1.0, true, "bag", 1.5], "run": [1.0, true, "", 2.7],
	# standing
	"idle": [4.0, true, ""], "shift": [5.0, true, ""], "hips": [4.0, true, ""], "crossed": [4.0, true, ""], "behind": [4.0, true, ""], "look_round": [5.0, true, ""], "think": [4.0, true, ""], "stretch": [3.6, true, ""], "yawn": [3.4, true, ""],
	"scratch": [2.4, true, ""], "tap_foot": [2.0, true, ""], "check_wrist": [3.0, true, ""], "tablet": [3.0, true, "tablet"], "look_up": [4.5, true, ""], "point_up": [3.6, true, ""], "awe": [3.6, true, ""], "photo": [3.6, true, "tablet"],
	# with others
	"talk": [3.2, true, ""], "explain": [3.6, true, ""], "tell_big": [3.2, true, ""], "whisper": [3.0, true, ""], "listen": [3.6, true, ""], "nod": [2.0, true, ""], "shake": [2.0, true, ""], "shrug": [2.4, true, ""], "laugh": [1.8, true, ""], "clap": [1.2, true, ""],
	"wave": [2.0, true, ""], "bow": [2.6, true, ""], "salute": [2.6, true, ""], "point": [2.6, true, ""], "cheer": [1.4, true, ""], "welcome": [2.6, true, ""],
	# sitting
	"sit": [4.0, true, ""], "sit_back": [5.0, true, ""], "sit_look": [5.0, true, ""], "sit_swing": [1.8, true, ""], "sit_read": [4.0, true, "tablet"], "sit_nap": [4.0, true, ""], "sit_talk": [3.2, true, ""], "sit_tell": [3.2, true, ""], "sit_nod": [2.4, true, ""],
	"sit_laugh": [1.8, true, ""], "sit_drink": [4.4, true, "cup"], "sit_eat": [3.0, true, "bread"], "lotus": [6.0, true, ""], "float": [6.0, true, ""],
	# work
	"sell_call": [2.8, true, ""], "sell_sort": [3.2, true, ""], "sell_offer": [3.2, true, "gem"], "sell_count": [3.0, true, "tablet"], "browse": [3.6, true, ""], "pick_up": [3.6, true, "gem"], "type": [2.4, true, ""], "press": [2.8, true, ""],
	"sweep": [1.8, true, "broom"], "lean_broom": [4.0, true, "broom"], "water": [3.6, true, "can"], "kneel_plants": [3.6, true, ""], "stack": [3.4, true, "box"], "deliver": [3.4, true, "box"], "weld": [2.4, true, "torch"], "inspect": [3.6, true, "torch"], "hammer": [1.2, true, "hammer"],
	"wipe": [2.8, true, ""], "attention": [4.0, true, ""], "signal_in": [1.8, true, "sticks"], "signal_side": [1.8, true, "sticks"], "signal_rest": [4.0, true, "sticks"], "lean": [5.0, true, ""], "lean_point": [3.6, true, ""], "scope": [5.0, true, ""],
	"wait_tray": [4.0, true, "tray"], "put_down": [1.6, true, "tray"], "stir": [1.6, true, "ladle"],
	# music, always 100 beats a minute, 2.4 seconds are four beats
	"dance_step": [2.4, true, ""], "dance_arms": [2.4, true, ""], "dance_twist": [2.4, true, ""], "dance_robot": [2.4, true, ""], "dance_spin": [4.8, true, ""], "sing": [4.8, true, "mic"], "sing_big": [2.4, true, "mic"], "strum": [2.4, true, "lute"], "drum": [2.4, true, "sticks_wood"], "keys": [2.4, true, "keys"],
	# children
	"aim": [1.4, true, "blaster"], "cower": [1.2, true, ""], # when something hunts near a town
	"jump": [1.0, true, ""], "tease": [1.4, true, ""], "puff": [1.6, true, ""],
}
const RATE := 12.0 ## moments a second
const LEG := 12.6 ## of a person of middle height, in units; Alien stretches it to the real one
enum {H, T, D, AR, FR, AL, FL, LR, SR, LL, SL}

static var _lib: AnimationLibrary
static var _todo := []
static var _lock := Mutex.new()
static var _task := -1

## All moves. The first call starts the work in another thread; null until it is done.
static func library() -> AnimationLibrary:
	if _lib: return _lib
	if _task < 0:
		_task = WorkerThreadPool.add_task(_all)
		return null
	if not WorkerThreadPool.is_task_completed(_task): return null
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_lib = AnimationLibrary.new()
	for q in _todo: _lib.add_animation(q[0], q[1])
	_todo.clear()
	return _lib

static func finish() -> AnimationLibrary: ## waits for it
	while library() == null: OS.delay_msec(5)
	return _lib

static func clear() -> void:
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_lib = null
	_todo.clear()

static func _all() -> void:
	for k in LIST: _todo.append([k, clip(k)])

static func prop(move: String) -> String: return LIST[move][2]

static func clip(move: String) -> Animation:
	var info: Array = LIST[move]
	var a := Animation.new()
	a.length = info[0]
	a.loop_mode = Animation.LOOP_LINEAR
	var n := ceili(info[0] * RATE) if info.size() < 4 else (12 if info[0] < 1.5 else 24)
	var bones := 16
	for b in bones:
		a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(b, NodePath("skel:" + Figure.NAMES[b]))
	a.add_track(Animation.TYPE_POSITION_3D)
	a.track_set_path(bones, NodePath("skel:hips"))
	var m := AlienMoves.new()
	for i in n + 1:
		var t := float(i % n) / n
		m.moment(move, t)
		for b in bones: a.rotation_track_insert_key(b, info[0] * i / n, Quaternion.from_euler(m.p[b]))
		a.position_track_insert_key(bones, info[0] * i / n, Vector3(m.side, LEG + m.lift, m.back) * Figure.S)
	return a

# ------------------------------------------------------------------ one moment
var p := PackedVector3Array()
var lift := 0.0 ## the hips up or down, in units
var back := 0.0 ## and backwards
var side := 0.0
var _seated := false
var _free := false ## the feet are off the ground on purpose

func moment(move: String, t: float) -> void:
	p.resize(Figure.BONES)
	p.fill(Vector3.ZERO)
	lift = 0.0
	back = 0.0
	side = 0.0
	_seated = false
	_free = false
	_pose(move, t)
	if not _seated and not _free: _stand_on_feet()
	# what hangs from the body follows it
	for i in 2: p[Figure.COAT_R + i].x = maxf(p[LR + i * 2].x, -0.1) * 0.85
	p[Figure.COAT_B].x = minf(minf(p[LR].x, p[LL].x), 0.0) * 0.6
	p[Figure.CAPE].x = -0.06 - minf(0.0, p[T].x) * -0.8 - 0.05 * sin(t * TAU)
	p[Figure.CAPE2].x = -0.05 - 0.05 * sin(t * TAU - 0.8)

## The hips ride on whichever leg reaches lower.
func _stand_on_feet() -> void:
	var l1 := LEG * Figure.ELBOW
	var l2 := LEG - l1
	var reach := -99.0
	for l in [LR, LL]: reach = maxf(reach, (l1 * cos(p[l].x) + l2 * cos(p[l].x + p[l + 1].x)) * cos(p[l].z))
	lift += reach - LEG

static func w(t: float, n := 1.0, off := 0.0) -> float: return sin((t * n + off) * TAU) ## a wave with n whole turns
static func up(t: float, a: float, b: float, soft := 0.12) -> float: ## 1 between a and b, easing in and out
	return smoothstep(a, a + soft, t) * (1.0 - smoothstep(b - soft, b, t))
static func hop(x: float) -> float: return absf(sin(x * PI))

func arms(r: Vector3, fr: Vector3, l: Vector3, fl: Vector3, k := 1.0) -> void:
	p[AR] = p[AR].lerp(r, k)
	p[FR] = p[FR].lerp(fr, k)
	p[AL] = p[AL].lerp(l, k)
	p[FL] = p[FL].lerp(fl, k)
func right(r: Vector3, f: Vector3, k := 1.0) -> void:
	p[AR] = p[AR].lerp(r, k)
	p[FR] = p[FR].lerp(f, k)
func left(r: Vector3, f: Vector3, k := 1.0) -> void:
	p[AL] = p[AL].lerp(r, k)
	p[FL] = p[FL].lerp(f, k)
func legs(r: float, sr: float, l: float, sl: float, wide := 0.03) -> void:
	p[LR] = Vector3(r, 0, wide); p[SR].x = sr
	p[LL] = Vector3(l, 0, -wide); p[SL].x = sl

func stand(t: float) -> void: ## breathing, a little weight on one leg
	p[T] = Vector3(0.012 * w(t), 0, 0)
	p[H] = Vector3(0, 0, 0.012)
	arms(Vector3(0.02 + 0.02 * w(t), 0, 0.1), Vector3(0.16, 0, 0), Vector3(-0.02 + 0.02 * w(t, 1, 0.3), 0, -0.1), Vector3(0.18, 0, 0))
	legs(0.03, -0.05, -0.02, -0.03, 0.045)

func sit(t: float, high := 11.6) -> void: ## on the edge of a bench: thighs slope down, feet on the floor
	_seated = true
	lift = high - LEG
	legs(1.02, -1.0, 0.94, -0.9, 0.07)
	p[T] = Vector3(-0.03 + 0.012 * w(t), 0, 0)
	arms(Vector3(0.52, 0, 0.06), Vector3(0.62, 0, -0.2), Vector3(0.52, 0, -0.06), Vector3(0.62, 0, 0.2))

func step(t: float, long: float, bend := 0.85, swing := 0.5, lean := 0.03, cycles := 1.0) -> float: ## one or more full step cycles
	var amp := asin(clampf(long / cycles / 2.84, 0.0, 0.95))
	var a := t * TAU * cycles
	for i in 2:
		var h := a + i * PI
		var out := 1.0 if i == 0 else -1.0
		p[LR + i * 2] = Vector3(sin(h) * amp, 0, out * 0.02)
		p[SR + i * 2].x = -0.08 - maxf(0.0, cos(h)) * bend
		p[AR + i * 2] = Vector3(-sin(h) * swing, 0, out * 0.09)
		p[FR + i * 2].x = 0.2 + 0.28 * maxf(0.0, -sin(h))
	p[H] = Vector3(0, sin(a) * 0.1, cos(a) * 0.035)
	p[T] = Vector3(-lean, -sin(a) * 0.2, -cos(a) * 0.03)
	p[D] = Vector3(lean * 0.6, sin(a) * 0.1, 0)
	return a

func groove(t: float, beats := 4.0, deep := 0.5) -> float: ## knees and hips on the beat
	var b := hop(t * beats)
	var k := (1.0 - b) * deep
	legs(k, -k * 1.7, k, -k * 1.7, 0.1)
	return b

func _pose(m: String, t: float) -> void:
	match m:
		"walk": step(t, 1.55)
		"stroll":
			step(t, 1.35, 0.7, 0.32, 0.0)
			p[H].z *= 1.6
		"hurry":
			var a := step(t, 1.85, 1.05, 0.7, 0.12)
			for f in [FR, FL]: p[f].x += 0.75
			p[D].x += 0.05 * sin(a * 2.0)
		"trudge":
			var a := step(t, 1.15, 0.45, 0.2, 0.2)
			p[D].x = -0.22 + 0.03 * sin(a * 2.0)
			p[AR].x += 0.16; p[AL].x += 0.16
		"bounce":
			var a := step(t, 1.5, 1.15, 0.75, -0.02)
			lift += 0.9 * absf(sin(a))
			p[D].z = 0.09 * sin(a)
			p[D].x += 0.08
			for i in 2: p[AR + i * 2].z *= 2.6
		"march":
			step(t, 1.6, 0.7, 0.42, -0.02)
			p[D] = Vector3.ZERO
			p[FR].x = 0.12; p[FL].x = 0.12
		"swagger":
			var a := step(t, 1.5, 0.75, 0.42, -0.06)
			p[H] = Vector3(0, sin(a) * 0.2, cos(a) * 0.1)
			p[T].z = -cos(a) * 0.12
			p[T].y = -sin(a) * 0.34
			for i in 2: p[AR + i * 2].z *= 3.2
		"walk_talk":
			step(t, 2.9, 0.75, 0.3, 0.0, 2.0)
			right(Vector3(0.75 + 0.22 * w(t, 2), 0, 0.12), Vector3(1.1 + 0.3 * w(t, 2, 0.2), 0, 0.35 * w(t, 1)), 0.85)
			p[D] = Vector3(0.05 * w(t, 2), 0.1 * w(t), 0.04 * w(t, 2))
		"walk_listen":
			step(t, 2.9, 0.75, 0.34, 0.0, 2.0)
			p[D] = Vector3(0.09 * up(t, 0.2, 0.75) * w(t, 4), 0, 0)
		"walk_read":
			step(t, 2.5, 0.65, 0.22, 0.05, 2.0)
			_tablet(t)
			p[D] = Vector3(-0.42 + 0.5 * up(t, 0.62, 0.9), 0.1 * w(t), 0)
		"walk_carry":
			step(t, 1.3, 0.65, 0.0, -0.07)
			_carry()
		"walk_serve": # the tray on one hand, high, the other arm swings
			step(t, 1.45, 0.65, 0.3)
			_tray()
		"wait_tray":
			stand(t)
			_tray()
			p[D] = Vector3(0, 0.35 * w(t), 0)
		"put_down":
			stand(t)
			_tray()
			var k := up(t, 0.1, 0.9, 0.3)
			p[T].x = -0.42 * k
			right(Vector3(0.75, 0, 0.0), Vector3(0.7, 0, 0), k)
			left(Vector3(0.9, 0, 0.1), Vector3(0.4, 0, 0), k)
			p[D].x = -0.15 * k
		"stir":
			stand(t)
			right(Vector3(0.75 + 0.08 * w(t), 0, 0.12 * w(t, 1, 0.25)), Vector3(0.75, 0, -0.2 + 0.2 * w(t)))
			left(Vector3(0.45, 0, 0.1), Vector3(0.9, 0, -0.2))
			p[T].x = -0.1
			p[D].x = -0.22
		"walk_broom":
			step(t, 1.4, 0.7, 0.34)
			right(Vector3(0.3 + 0.05 * w(t, 2), 0, 0.14), Vector3(0.5, 0, 0))
		"walk_bag":
			step(t, 1.5)
			right(Vector3(0.06 * w(t), 0, 0.17), Vector3(0.1, 0, 0))
			p[T].z -= 0.05
		"run":
			var a := step(t, 2.35, 1.65, 0.95, 0.2)
			for f in [FR, FL]: p[f].x += 1.2
			_stand_on_feet()
			lift = lerpf(lift, 0.0, 0.6) + 1.7 * absf(sin(a))
			_free = true
		# ---- standing
		"idle": stand(t)
		"shift":
			stand(t)
			var k := up(t, 0.1, 0.55, 0.15) - up(t, 0.55, 1.0, 0.15)
			side = k * 0.75
			p[H].z = k * 0.07
			p[T].z = -k * 0.09
			legs(0.05 + 0.16 * maxf(0, -k), -0.08 - 0.3 * maxf(0, -k), 0.05 + 0.16 * maxf(0, k), -0.08 - 0.3 * maxf(0, k), 0.06)
			for l in [LR, LL]: p[l].z -= k * 0.06
			p[D].y = 0.25 * w(t)
		"hips":
			stand(t)
			arms(Vector3(-0.32, 0, 0.62), Vector3(0.35, 0, -1.55), Vector3(-0.32, 0, -0.62), Vector3(0.35, 0, 1.55))
			p[D].y = 0.3 * w(t)
			legs(0, -0.04, 0, -0.04, 0.12)
		"crossed":
			stand(t)
			_crossed(t)
			p[D] = Vector3(0.04 * w(t, 2), 0.18 * w(t), 0)
		"behind":
			stand(t)
			arms(Vector3(-0.5, 0, 0.2), Vector3(0.3, 0, -0.9), Vector3(-0.5, 0, -0.2), Vector3(0.3, 0, 0.9))
			p[T].x += 0.05
			p[D].y = 0.35 * w(t)
			lift += 0.35 * up(t, 0.4, 0.7)
		"look_round":
			stand(t)
			var y := 0.95 * up(t, 0.08, 0.42, 0.1) - 0.95 * up(t, 0.5, 0.88, 0.1)
			p[D] = Vector3(0.08 * absf(y), y, 0)
			p[T].y = y * 0.3
			p[H].y = y * 0.12
		"think":
			stand(t)
			right(Vector3(0.75, 0, -0.18), Vector3(2.15 + 0.06 * w(t, 3), 0, -0.35))
			left(Vector3(0.38, 0, -0.02), Vector3(0.75, 0, 1.3))
			p[D] = Vector3(-0.08 + 0.2 * up(t, 0.55, 0.95), 0.22, 0.12)
		"stretch":
			stand(t)
			var k := up(t, 0.1, 0.8, 0.22)
			arms(Vector3(2.95, 0, 0.22), Vector3(0.35, 0, 0), Vector3(2.95, 0, -0.22), Vector3(0.35, 0, 0), k)
			p[T].x += 0.2 * k
			p[T].z = 0.14 * w(t, 2) * k
			p[D].x = 0.32 * k
			lift += 0.8 * k
		"yawn":
			stand(t)
			var k := up(t, 0.15, 0.8, 0.2)
			right(Vector3(1.25, 0, -0.25), Vector3(2.0, 0, -0.35), k)
			left(Vector3(1.4, 0, -1.0), Vector3(1.2, 0, 0), k * 0.75)
			p[D].x = 0.38 * k
			p[T].x += 0.12 * k
		"scratch":
			stand(t)
			right(Vector3(2.45, 0, 0.35), Vector3(1.95 + 0.12 * w(t, 7), 0, -0.5))
			p[D] = Vector3(-0.12, -0.2, 0.14)
		"tap_foot":
			stand(t)
			_crossed(t)
			legs(0.16 + 0.16 * maxf(0, w(t, 4)), -0.18, 0, -0.03, 0.07)
			p[H].z = -0.05
			p[D] = Vector3(0.06, -0.4 * up(t, 0.3, 0.9), -0.05)
		"check_wrist":
			stand(t)
			var k := up(t, 0.12, 0.72)
			left(Vector3(0.95, 0, -0.1), Vector3(0.95, 0, 1.05), k)
			p[D] = Vector3(-0.42 * k, 0.3 * k - 0.3 * up(t, 0.75, 1.0), 0)
		"tablet":
			stand(t)
			_tablet(t)
			p[D] = Vector3(-0.4 + 0.45 * up(t, 0.7, 0.98), 0, 0)
		"look_up":
			stand(t)
			p[D] = Vector3(0.52, 0.35 * w(t), 0)
			p[T].x += 0.08
			arms(Vector3(-0.35, 0, 0.18), Vector3(0.35, 0, -0.8), Vector3(-0.35, 0, -0.18), Vector3(0.35, 0, 0.8))
		"point_up":
			stand(t)
			var k := up(t, 0.12, 0.85)
			right(Vector3(2.25 + 0.06 * w(t, 3), 0, 0.12), Vector3(0.1, 0, 0), k)
			p[D] = Vector3(0.5, 0.45 * up(t, 0.5, 0.85), 0)
			p[T].y = 0.12 * k
		"awe":
			stand(t)
			var k := up(t, 0.1, 0.9, 0.2)
			arms(Vector3(0.75, 0, 0.75), Vector3(1.05, 0, 0.2), Vector3(0.75, 0, -0.75), Vector3(1.05, 0, -0.2), k)
			p[D].x = 0.45
			p[T].x = 0.1 * k
			lift += 0.4 * k
		"photo":
			stand(t)
			arms(Vector3(1.5, 0, -0.18), Vector3(0.5, 0, 0), Vector3(1.5, 0, 0.18), Vector3(0.5, 0, 0))
			p[D].x = 0.2
			var k := up(t, 0.45, 0.95)
			legs(0.05 + 0.35 * k, -0.08 - 0.6 * k, 0.05 + 0.35 * k, -0.08 - 0.6 * k, 0.09)
			p[T].x += 0.1 - 0.12 * k
		# ---- with others
		"talk":
			stand(t)
			_gesture(t)
		"explain":
			stand(t)
			var k := 0.5 + 0.5 * w(t, 2)
			arms(Vector3(0.62, 0, 0.12), Vector3(1.0 + 0.25 * k, 0, 0.5 * k - 0.2), Vector3(0.62, 0, -0.12), Vector3(1.25 - 0.25 * k, 0, 0.2 - 0.5 * (1.0 - k)))
			p[D] = Vector3(0.07 * w(t, 3), 0.18 * w(t), 0.05 * w(t, 2))
			p[T].y = 0.08 * w(t)
		"tell_big":
			stand(t)
			var k := up(t, 0.18, 0.62, 0.16)
			arms(Vector3(0.55, 0, 0.15), Vector3(1.35, 0, -0.45), Vector3(0.55, 0, -0.15), Vector3(1.35, 0, 0.45))
			arms(Vector3(1.0, 0, 1.25), Vector3(0.45, 0, 0), Vector3(1.0, 0, -1.25), Vector3(0.45, 0, 0), k)
			p[T].x += 0.13 * k - 0.1 * (1.0 - k)
			p[D] = Vector3(0.16 * k, 0.2 * w(t), 0)
			legs(0.08 * (1.0 - k), -0.15 * (1.0 - k), -0.05, -0.05, 0.1)
		"whisper":
			stand(t)
			right(Vector3(1.0, 0, 0.12), Vector3(2.15, 0, -0.3))
			p[T] = Vector3(-0.2, 0.1, 0.08)
			p[D] = Vector3(0.1 + 0.04 * w(t, 5), 0.35 - 0.7 * up(t, 0.6, 0.9), 0.1)
		"listen":
			stand(t)
			p[D] = Vector3(0.09 * up(t, 0.3, 0.75) * w(t, 4), 0.12 * w(t), 0.1)
			p[H].z = 0.03
			left(Vector3(0.1, 0, -0.14), Vector3(0.35, 0, 0))
		"nod":
			stand(t)
			p[D].x = -0.08 + 0.2 * w(t, 2) * up(t, 0.0, 0.95)
			p[T].x -= 0.03
		"shake":
			stand(t)
			p[D] = Vector3(-0.06, 0.38 * w(t, 2) * up(t, 0.0, 0.98), 0)
		"shrug":
			stand(t)
			var k := up(t, 0.15, 0.7)
			arms(Vector3(0.35, 0, 0.42), Vector3(1.25, 0, 0.75), Vector3(0.35, 0, -0.42), Vector3(1.25, 0, -0.75), k)
			p[D] = Vector3(-0.03, 0, 0.24 * k)
			lift += 0.35 * k
		"laugh":
			stand(t)
			var j := absf(w(t, 3))
			right(Vector3(0.62, 0, -0.15), Vector3(1.55, 0, -0.8))
			left(Vector3(0.1, 0, -0.3 - 0.1 * j), Vector3(0.6, 0, 0))
			p[T].x = 0.14 + 0.06 * j - 0.42 * up(t, 0.45, 1.0, 0.2)
			p[D].x = 0.26 - 0.2 * up(t, 0.45, 1.0, 0.2) + 0.05 * j
			var k := 0.14 * j
			legs(k, -k * 1.8, k, -k * 1.8, 0.08)
		"clap":
			stand(t)
			var k := hop(t * 4.0)
			arms(Vector3(1.0, 0, 0.18 * k), Vector3(1.0, 0, -0.5 + 0.35 * k), Vector3(1.0, 0, -0.18 * k), Vector3(1.0, 0, 0.5 - 0.35 * k))
			p[D].x = 0.08
			lift += 0.25 * k
		"wave":
			stand(t)
			right(Vector3(2.35, 0, 0.5), Vector3(0.75, 0, 0.45 * w(t, 4)))
			p[D] = Vector3(0.1, 0, 0.09)
			p[T].z = 0.05
			lift += 0.2 * hop(t * 4.0)
		"bow":
			stand(t)
			var k := up(t, 0.12, 0.75, 0.2)
			right(Vector3(0.7, 0, -0.12), Vector3(1.35, 0, -0.95), k)
			left(Vector3(-0.35, 0, -0.35), Vector3(0.3, 0, 0), k)
			p[T].x -= 0.72 * k
			p[D].x = -0.2 * k
			legs(0.1 * k, -0.05, -0.28 * k, -0.05, 0.03)
			back += 0.9 * k
		"salute":
			stand(t)
			p[D] = Vector3(0.04, 0, 0)
			right(Vector3(1.6, 0, 0.55), Vector3(2.0, 0, -0.62), up(t, 0.08, 0.7, 0.1))
			legs(0, 0, 0, 0, 0.02)
		"point":
			stand(t)
			var k := up(t, 0.1, 0.85, 0.12)
			right(Vector3(1.5 + 0.05 * w(t, 3), 0, 0.12), Vector3(0.05, 0, 0), k)
			p[T].y = 0.16 * k
			p[D].y = -0.1 * k + 0.5 * up(t, 0.45, 0.8)
		"cheer":
			stand(t)
			var k := hop(t * 2.0)
			arms(Vector3(2.75, 0, 0.35 + 0.15 * k), Vector3(0.3 + 0.5 * (1.0 - k), 0, 0), Vector3(2.75, 0, -0.35 - 0.15 * k), Vector3(0.3 + 0.5 * (1.0 - k), 0, 0))
			p[D].x = 0.25
			_jump(k, 2.4)
		"welcome":
			stand(t)
			var k := up(t, 0.08, 0.9, 0.2)
			arms(Vector3(0.6, 0, 0.85), Vector3(0.7, 0, 0.35), Vector3(0.6, 0, -0.85), Vector3(0.7, 0, -0.35), k)
			p[T].x = 0.05 - 0.18 * up(t, 0.4, 0.8, 0.18)
			p[D] = Vector3(0.05, 0, 0.1 * k)
		# ---- sitting
		"sit": sit(t)
		"sit_back":
			sit(t)
			p[T].x = 0.16
			back = 1.2
			arms(Vector3(-0.35, 0, 0.5), Vector3(0.1, 0, 0), Vector3(-0.35, 0, -0.5), Vector3(0.1, 0, 0))
			legs(1.0, -0.62, 1.12, -0.72, 0.1)
			p[D] = Vector3(0.05, 0.35 * w(t), 0)
		"sit_look":
			sit(t)
			p[D] = Vector3(0.05, 0.85 * up(t, 0.08, 0.42, 0.1) - 0.85 * up(t, 0.5, 0.9, 0.1), 0)
			p[T].y = p[D].y * 0.25
		"sit_swing":
			sit(t, 12.2)
			legs(1.35, -1.25 + 0.55 * w(t), 1.35, -1.25 - 0.55 * w(t), 0.06)
			arms(Vector3(0.05, 0, 0.24), Vector3(0.1, 0, 0), Vector3(0.05, 0, -0.24), Vector3(0.1, 0, 0))
			p[T].x = -0.06
			p[D] = Vector3(0.05 * w(t, 2), 0, 0.12 * w(t))
		"sit_read":
			sit(t)
			_tablet(t)
			p[T].x = -0.12
			p[D] = Vector3(-0.38, 0.1 * w(t), 0)
			legs(1.05, -1.05, 1.32, -0.9, 0.02)
		"sit_nap":
			sit(t)
			p[T].x = 0.08 + 0.03 * w(t)
			back = 0.8
			_crossed(t)
			p[D] = Vector3(-0.5 + 0.05 * w(t), 0.12, 0.16)
			legs(0.95, -0.55, 1.02, -0.62, 0.08)
		"sit_talk":
			sit(t)
			_gesture(t)
			p[D].y = 0.12 * w(t)
		"sit_tell":
			sit(t)
			var k := up(t, 0.18, 0.66, 0.16)
			arms(Vector3(0.95, 0, 0.95), Vector3(0.7, 0, 0.2), Vector3(0.95, 0, -0.95), Vector3(0.7, 0, -0.2), k)
			p[T].x = 0.1 * k - 0.12 * (1.0 - k)
			p[D] = Vector3(0.12 * k, 0.35 * w(t), 0)
		"sit_nod":
			sit(t)
			p[D] = Vector3(-0.04 + 0.16 * w(t, 2) * up(t, 0.1, 0.9), 0, 0.05)
			p[T].x = -0.12
		"sit_laugh":
			sit(t)
			var j := absf(w(t, 3))
			right(Vector3(0.75, 0, -0.1), Vector3(0.4 + 0.5 * j, 0, -0.2))
			p[T].x = 0.14 - 0.42 * up(t, 0.4, 1.0, 0.2) + 0.05 * j
			p[D].x = 0.26 - 0.2 * up(t, 0.4, 1.0, 0.2)
		"sit_drink":
			sit(t)
			var k := up(t, 0.35, 0.68, 0.14)
			right(Vector3(0.62, 0, 0.0), Vector3(0.98, 0, -0.12))
			right(Vector3(1.05, 0, -0.12), Vector3(1.85, 0, -0.3), k)
			p[D] = Vector3(0.2 * k, 0.3 * up(t, 0.75, 1.0), 0)
		"sit_eat":
			sit(t)
			var k := up(t, 0.0, 0.36, 0.14)
			right(Vector3(0.7, 0, 0.0), Vector3(1.0, 0, -0.12))
			right(Vector3(1.05, 0, -0.14), Vector3(2.0, 0, -0.32), k)
			p[D] = Vector3(-0.1 * k + 0.05 * w(t, 8) * (1.0 - k), 0.12 * w(t), 0)
			p[T].x = -0.1
		"lotus", "float":
			_seated = true
			lift = 2.6 - LEG
			p[LR] = Vector3(1.35, 0, 0.95); p[SR] = Vector3(-0.5, 0, -2.0)
			p[LL] = Vector3(1.35, 0, -0.95); p[SL] = Vector3(-0.5, 0, 2.0)
			p[T].x = 0.02 + 0.015 * w(t)
			p[D].x = -0.08
			arms(Vector3(0.42, 0, 0.42), Vector3(0.72, 0, 0.1), Vector3(0.42, 0, -0.42), Vector3(0.72, 0, -0.1))
			if m == "float": lift += 7.0 + 1.3 * w(t)
		# ---- work
		"sell_call":
			stand(t)
			var k := up(t, 0.08, 0.6, 0.12)
			right(Vector3(1.25, 0, 0.18), Vector3(1.95, 0, -0.25), k)
			left(Vector3(0.9, 0, -0.9), Vector3(0.75, 0, -0.2), up(t, 0.35, 0.95, 0.15))
			p[T].x = 0.1 * k
			p[D] = Vector3(0.18 * k, 0.55 * w(t), 0)
		"sell_sort":
			stand(t)
			var a := w(t, 2)
			arms(Vector3(0.92 + 0.22 * maxf(0, a), 0, 0.14 * w(t)), Vector3(0.42, 0, -0.15), Vector3(0.92 + 0.22 * maxf(0, -a), 0, 0.14 * w(t)), Vector3(0.42, 0, 0.15))
			p[T] = Vector3(-0.2, 0.14 * w(t), 0)
			p[D] = Vector3(-0.3, 0.12 * w(t), 0)
		"sell_offer":
			stand(t)
			var k := up(t, 0.12, 0.85, 0.18)
			right(Vector3(0.55, 0, 0), Vector3(1.4, 0, -0.4))
			right(Vector3(1.05, 0, 0.05), Vector3(0.55, 0, 0), k)
			left(Vector3(0.35, 0, -0.35), Vector3(1.1, 0, -0.6), k)
			p[T].x = -0.16 * k
			p[D] = Vector3(0.06, 0, 0.12 * w(t))
		"sell_count":
			stand(t)
			_tablet(t)
			p[D] = Vector3(-0.36 + 0.4 * up(t, 0.55, 0.9), 0.35 * up(t, 0.55, 0.9), 0)
		"browse":
			stand(t)
			p[T] = Vector3(-0.24, 0.12 * w(t), 0)
			p[D] = Vector3(-0.2, 0.42 * w(t), 0)
			right(Vector3(0.95, 0, 0.1), Vector3(0.3, 0, 0), up(t, 0.4, 0.8))
			left(Vector3(-0.3, 0, -0.18), Vector3(0.35, 0, 0.8))
		"pick_up":
			stand(t)
			var k := up(t, 0.25, 0.9, 0.2)
			right(Vector3(1.0, 0, 0.05), Vector3(0.35, 0, 0))
			right(Vector3(0.95, 0, -0.1), Vector3(1.45 + 0.1 * w(t, 2), 0, -0.2), k)
			p[T].x = -0.22 * (1.0 - k)
			p[D] = Vector3(-0.2 + 0.1 * k, 0.1 * w(t, 2) * k, 0.16 * w(t, 2) * k)
		"type":
			stand(t)
			var q := [w(t, 6), w(t, 7, 0.3)]
			arms(Vector3(0.72, 0, 0.0), Vector3(0.92 + 0.1 * q[0], 0, -0.14 + 0.12 * w(t)), Vector3(0.72, 0, 0.0), Vector3(0.92 + 0.1 * q[1], 0, 0.14 + 0.12 * w(t, 1, 0.4)))
			p[T].x = -0.08
			p[D] = Vector3(-0.2, 0.12 * w(t), 0)
		"press":
			stand(t)
			var k := up(t, 0.1, 0.35, 0.1) + up(t, 0.45, 0.7, 0.1)
			right(Vector3(0.85, 0, -0.1 + 0.3 * w(t)), Vector3(0.95 - 0.45 * k, 0, 0))
			left(Vector3(-0.32, 0, -0.62), Vector3(0.35, 0, 1.55))
			p[D] = Vector3(-0.14, 0.2 * w(t), 0.06)
		"sweep":
			stand(t)
			_broom(0.42 * w(t))
			p[T] = Vector3(-0.2, 0.34 * w(t), 0)
			p[D] = Vector3(-0.24, -0.1 * w(t), 0)
			legs(0.18, -0.16, -0.22, -0.12, 0.06)
			side = 0.6 * w(t)
		"lean_broom":
			stand(t)
			_broom(0.0)
			p[T] = Vector3(-0.1, 0, 0.05)
			p[D] = Vector3(0.04, 0.5 * w(t), 0)
			legs(0.05, -0.05, 0.22, -0.5, 0.05)
		"water":
			stand(t)
			right(Vector3(0.85 + 0.05 * w(t, 2), 0.3 * w(t), 0.04), Vector3(0.62, 0, 0))
			left(Vector3(-0.2, 0, -0.45), Vector3(0.35, 0, 1.4))
			p[T] = Vector3(-0.16, 0.2 * w(t), 0)
			p[D] = Vector3(-0.22, 0.1 * w(t), 0.05)
		"kneel_plants":
			_seated = true
			lift = 6.9 - LEG
			p[LR] = Vector3(1.45, 0, 0.12); p[SR].x = -1.5
			p[LL] = Vector3(-0.08, 0, -0.06); p[SL].x = -1.5
			p[T] = Vector3(-0.3, 0.1 * w(t), 0)
			arms(Vector3(1.05 + 0.12 * w(t, 3), 0, -0.05), Vector3(0.4, 0, -0.1), Vector3(1.05 + 0.12 * w(t, 3, 0.5), 0, 0.05), Vector3(0.4, 0, 0.1))
			p[D].x = -0.2
		"stack":
			stand(t)
			_carry()
			var k := up(t, 0.25, 0.75, 0.2)
			legs(0.05 + 1.05 * k, -0.05 - 1.75 * k, 0.05 + 1.05 * k, -0.05 - 1.75 * k, 0.12)
			back = 2.4 * k
			p[T].x = 0.05 - 0.5 * k
			p[AR].x -= 0.1 * k; p[AL].x -= 0.1 * k
			p[D].x = -0.1
		"deliver":
			stand(t)
			_carry()
			var k := up(t, 0.2, 0.8, 0.2)
			p[T].x = 0.05 - 0.22 * k
			for a in [AR, AL]: p[a].x += 0.4 * k
			for f in [FR, FL]: p[f].x -= 0.35 * k
			p[D] = Vector3(0.1, 0.3 * up(t, 0.4, 0.8), 0)
		"weld":
			stand(t)
			legs(0.62, -1.1, 0.42, -0.95, 0.14)
			back = 1.2
			right(Vector3(1.0 + 0.03 * w(t, 9), 0.12 * w(t), -0.05), Vector3(0.5, 0, -0.1))
			left(Vector3(1.05, 0, -0.1), Vector3(0.3, 0, 0.2))
			p[T] = Vector3(-0.36, 0.06 * w(t), 0)
			p[D] = Vector3(-0.05, 0, 0.12)
		"inspect":
			stand(t)
			right(Vector3(0.35, 0, 0.2), Vector3(0.9, 0, 0))
			left(Vector3(0.85, 0, -0.05), Vector3(2.05, 0, 0.35))
			p[T].x = -0.18
			p[D] = Vector3(-0.12, 0.3 * w(t), 0.2 * up(t, 0.3, 0.8))
			legs(0.12, -0.2, -0.05, -0.05, 0.08)
		"hammer":
			stand(t)
			var k := (1.0 - pow(1.0 - t / 0.5, 2.0)) if t < 0.5 else maxf(-0.15, 1.0 - pow((t - 0.5) / 0.16, 2.0) * 1.15) if t < 0.68 else -0.15 * (1.0 - (t - 0.68) / 0.32)
			right(Vector3(0.95 + 1.0 * k, 0, 0.08), Vector3(0.45 + 0.9 * k, 0, 0))
			left(Vector3(0.8, 0, 0.0), Vector3(0.65, 0, 0.3))
			p[T] = Vector3(-0.2 + 0.18 * k, 0.16 * k, 0)
			p[D].x = -0.22 - 0.08 * k
		"wipe":
			stand(t)
			right(Vector3(1.35, 0, -0.1), Vector3(2.0, 0, -0.65 + 0.25 * w(t, 2)), up(t, 0.1, 0.62))
			p[D].x = 0.12 * up(t, 0.1, 0.62)
			left(Vector3(-0.32, 0, -0.62), Vector3(0.35, 0, 1.55))
		"attention":
			stand(t)
			legs(0, 0, 0, 0, 0.1)
			arms(Vector3(-0.42, 0, 0.18), Vector3(0.3, 0, -0.85), Vector3(-0.42, 0, -0.18), Vector3(0.3, 0, 0.85))
			p[T].x = 0.05
			p[D].y = 0.5 * up(t, 0.1, 0.4) - 0.5 * up(t, 0.55, 0.9)
		"signal_in":
			stand(t)
			var k := 0.5 + 0.5 * w(t, 2)
			arms(Vector3(1.55, 0, 0.35), Vector3(0.3 + 1.45 * k, 0, 0), Vector3(1.55, 0, -0.35), Vector3(0.3 + 1.45 * k, 0, 0))
			p[D].x = 0.15
		"signal_side":
			stand(t)
			var k := 0.5 + 0.5 * w(t, 2)
			right(Vector3(0.1, 0, 1.55), Vector3(0, 0, 0))
			left(Vector3(1.6, 0, -0.5 - 0.8 * k), Vector3(0.3, 0, 0))
			p[D] = Vector3(0.12, -0.5, 0)
		"signal_rest":
			stand(t)
			arms(Vector3(0.35, 0, 0.12), Vector3(0.8, 0, -0.5), Vector3(0.35, 0, -0.12), Vector3(0.8, 0, 0.5))
			p[D] = Vector3(0.2, 0.5 * w(t), 0)
		"lean", "lean_point":
			stand(t)
			p[T].x = -0.42
			back = 1.6
			arms(Vector3(0.95, 0, 0.12), Vector3(0.95, 0, -0.75), Vector3(0.95, 0, -0.12), Vector3(0.95, 0, 0.75))
			p[D] = Vector3(0.38, 0.3 * w(t), 0)
			legs(-0.1, -0.05, 0.3, -0.75, 0.05)
			if m == "lean_point": right(Vector3(1.9, 0, 0.12), Vector3(0.05, 0, 0), up(t, 0.12, 0.8))
		"scope":
			stand(t)
			legs(0.38, -0.62, 0.22, -0.55, 0.1)
			back = 1.4
			p[T] = Vector3(-0.32, 0.12 * w(t), 0)
			arms(Vector3(1.15, 0, 0), Vector3(1.0, 0, -0.35), Vector3(1.15, 0, 0), Vector3(1.0, 0, 0.35))
			p[D] = Vector3(0.18, 0, 0.12)
		# ---- music
		"dance_step":
			stand(t)
			var b := groove(t, 4.0, 0.38)
			side = 1.8 * w(t)
			p[H] = Vector3(0, 0.2 * w(t), 0.14 * w(t, 2))
			p[T] = Vector3(-0.05, -0.25 * w(t), -0.1 * w(t, 2))
			for l in [LR, LL]: p[l].z -= 0.13 * w(t)
			arms(Vector3(0.65 + 0.35 * w(t, 2), 0, 0.25), Vector3(1.45, 0, 0), Vector3(0.65 - 0.35 * w(t, 2), 0, -0.25), Vector3(1.45, 0, 0))
			p[D] = Vector3(0.16 * b, 0.15 * w(t), 0.1 * w(t, 2))
		"dance_arms":
			stand(t)
			var b := groove(t, 4.0, 0.3)
			arms(Vector3(2.75, 0, 0.35 + 0.35 * w(t, 2)), Vector3(0.35, 0, 0.2 * w(t, 2)), Vector3(2.75, 0, -0.35 + 0.35 * w(t, 2)), Vector3(0.35, 0, 0.2 * w(t, 2)))
			p[H].z = 0.12 * w(t, 2)
			p[T].z = 0.12 * w(t, 2)
			p[D] = Vector3(0.22 + 0.1 * b, 0, -0.15 * w(t, 2))
		"dance_twist":
			stand(t)
			groove(t, 4.0, 0.5)
			var y := 0.55 * w(t, 2)
			p[H].y = y
			p[T] = Vector3(-0.12, -y * 1.7, 0)
			p[D].y = y * 0.7
			arms(Vector3(0.55, 0, 0.45), Vector3(1.35, 0, 0), Vector3(0.55, 0, -0.45), Vector3(1.35, 0, 0))
		"dance_robot": # holds each of four poses, then snaps to the next
			stand(t)
			var i := int(t * 4.0) % 4
			var k := smoothstep(0.0, 0.3, t * 4.0 - int(t * 4.0))
			var q := [[1.55, 0.0, 0.1, 1.55, 0.4], [0.1, 1.55, 1.55, 0.0, -0.4], [1.55, 1.55, 1.55, 1.55, 0.0], [0.6, 1.0, -0.4, 0.2, 0.6]]
			var o: Array = q[(i + 3) % 4]
			var n: Array = q[i]
			var g := range(5).map(func(j: int) -> float: return lerpf(o[j], n[j], k))
			arms(Vector3(g[0], 0, 0.18), Vector3(g[1], 0, 0), Vector3(g[2], 0, -0.18), Vector3(g[3], 0, 0))
			p[T].y = g[4] * 0.6
			p[D].y = -g[4]
			var e := 0.16 * (1.0 - k)
			legs(e, -e * 1.8, e, -e * 1.8, 0.1)
		"dance_spin":
			stand(t)
			groove(t, 8.0, 0.32)
			p[H].y = TAU * smoothstep(0.5, 0.72, t)
			var k := up(t, 0.46, 0.76, 0.08)
			arms(Vector3(0.7 + 0.3 * w(t, 4), 0, 0.3), Vector3(1.4, 0, 0), Vector3(0.7 - 0.3 * w(t, 4), 0, -0.3), Vector3(1.4, 0, 0))
			arms(Vector3(0.2, 0, 1.45), Vector3(0.1, 0, 0), Vector3(0.2, 0, -1.45), Vector3(0.1, 0, 0), k)
			p[D].x = 0.12 * hop(t * 8.0)
		"sing", "sing_big":
			stand(t)
			var big := m == "sing_big"
			groove(t, 8.0 if not big else 4.0, 0.16)
			right(Vector3(1.0, 0, -0.16), Vector3(1.85, 0, -0.3))
			left(Vector3(0.7, 0, -0.55 - 0.3 * w(t)), Vector3(0.8, 0, -0.3 * w(t)))
			if big: left(Vector3(2.5, 0, -0.55), Vector3(0.2, 0, 0), up(t, 0.1, 0.9))
			p[H].z = 0.06 * w(t, 2)
			p[T] = Vector3(0.05 + (0.16 if big else 0.0), 0.2 * w(t), 0)
			p[D] = Vector3(0.1 + (0.22 if big else 0.06 * w(t, 4)), 0, 0.12 * w(t, 2))
		"strum":
			stand(t)
			var b := groove(t, 4.0, 0.18)
			right(Vector3(0.42, 0, 0.18), Vector3(1.25 + 0.3 * w(t, 8), 0, -0.85))
			left(Vector3(0.62, 0, -0.62), Vector3(1.25, 0, -0.1 + 0.12 * w(t)))
			p[D] = Vector3(-0.16 + 0.16 * b, 0.35, 0.05 * w(t, 2))
			p[T].z = 0.05 * w(t)
		"drum":
			sit(t, 9.4)
			legs(1.25, -1.1 + 0.12 * w(t, 4), 1.2, -1.15, 0.3)
			var a := hop(t * 4.0)
			var c := hop(t * 4.0 + 0.5)
			arms(Vector3(0.65 + 0.4 * a, 0, 0.05), Vector3(0.65 + 0.45 * a, 0, -0.15), Vector3(0.65 + 0.4 * c, 0, -0.05), Vector3(0.65 + 0.45 * c, 0, 0.15))
			p[T] = Vector3(-0.08, 0.12 * w(t, 2), 0)
			p[D] = Vector3(0.16 * a, 0.2 * w(t), 0)
		"keys":
			stand(t)
			var b := groove(t, 4.0, 0.2)
			arms(Vector3(0.68, 0, 0.12 + 0.12 * w(t)), Vector3(0.9 + 0.16 * w(t, 8), 0, 0), Vector3(0.68, 0, -0.12 + 0.12 * w(t, 2)), Vector3(0.9 + 0.16 * w(t, 8, 0.5), 0, 0))
			p[T] = Vector3(-0.1, 0.08 * w(t), 0.06 * w(t, 2))
			p[D] = Vector3(-0.1 + 0.2 * b, 0.25 * w(t), 0)
		# ---- children
		"jump":
			stand(t)
			var k := hop(t * 2.0)
			arms(Vector3(1.2 + 1.2 * k, 0, 0.6), Vector3(0.4, 0, 0), Vector3(1.2 + 1.2 * k, 0, -0.6), Vector3(0.4, 0, 0))
			_jump(k, 4.0)
			p[D].x = 0.2
		"tease":
			stand(t)
			arms(Vector3(1.9, 0, 0.75), Vector3(1.9 + 0.2 * w(t, 4), 0, -0.4), Vector3(1.9, 0, -0.75), Vector3(1.9 + 0.2 * w(t, 4, 0.5), 0, 0.4))
			p[T] = Vector3(-0.25, 0, 0.1 * w(t, 2))
			p[D] = Vector3(0.25, 0, 0.18 * w(t, 2))
			groove(t, 4.0, 0.25)
		"aim":
			stand(t)
			legs(0.25, -0.3, -0.3, -0.25, 0.12)
			var k := up(t, 0.08, 0.2, 0.06) # a shot
			arms(Vector3(1.5 + 0.18 * k, 0, 0.05), Vector3(0.05, 0, 0), Vector3(1.38, 0, 0.42), Vector3(0.35, 0, 0.1))
			p[T].y = 0.22
			p[D].y = -0.2
		"cower":
			stand(t)
			legs(1.0, -1.7, 0.9, -1.6, 0.14)
			back = 2.0
			p[T].x = -0.55 + 0.03 * w(t, 4)
			arms(Vector3(2.5, 0, -0.35), Vector3(1.5, 0, 0), Vector3(2.5, 0, 0.35), Vector3(1.5, 0, 0))
			p[D].x = -0.35
		"puff": # out of breath, hands on the knees
			stand(t)
			legs(0.55, -0.85, 0.55, -0.85, 0.12)
			back = 1.6
			var k := 0.5 + 0.5 * w(t, 2)
			p[T].x = -0.62 + 0.09 * k
			arms(Vector3(0.95, 0, 0.1), Vector3(0.1, 0, 0), Vector3(0.95, 0, -0.1), Vector3(0.1, 0, 0))
			p[D].x = 0.3 + 0.1 * k

func _gesture(t: float) -> void: ## one hand talks along
	right(Vector3(0.62 + 0.12 * w(t, 2), 0, 0.14), Vector3(1.15 + 0.35 * w(t, 2, 0.15), 0, 0.4 * w(t, 1, 0.1)))
	left(Vector3(0.15, 0, -0.16), Vector3(0.55 + 0.4 * up(t, 0.5, 0.9), 0, -0.1))
	p[D] = Vector3(0.06 * w(t, 3), 0.16 * w(t), 0.06 * w(t, 2))
	p[T].y = 0.07 * w(t)
func _crossed(t: float) -> void:
	arms(Vector3(0.55 + 0.015 * w(t), 0, 0.12), Vector3(0.45, 0, -1.5), Vector3(0.72 + 0.015 * w(t), 0, -0.12), Vector3(0.45, 0, 1.5))
func _tablet(t: float) -> void: ## held in the right hand, the left one taps
	right(Vector3(0.55, 0, -0.02), Vector3(1.25, 0, -0.32))
	left(Vector3(0.6, 0, 0.02), Vector3(1.2 + 0.1 * w(t, 5) * up(t, 0.0, 0.6), 0, 0.42 + 0.1 * w(t, 2)))
func _carry() -> void: ## both arms under a box
	arms(Vector3(0.52, 0, 0.06), Vector3(1.05, 0, -0.06), Vector3(0.52, 0, -0.06), Vector3(1.05, 0, 0.06))
	p[D].x = 0.06
func _tray() -> void: ## one flat hand at the shoulder
	right(Vector3(0.62, 0, 0.12), Vector3(1.35, 0, 0.1))
func _broom(a: float) -> void:
	right(Vector3(0.75, a * 0.4, -0.12), Vector3(0.95, 0, -0.35))
	left(Vector3(0.62, a * 0.4, 0.12), Vector3(0.72, 0, 0.5))
func _jump(k: float, high: float) -> void: ## k: 0 on the ground with bent knees, 1 in the air
	var low := (1.0 - k) * 0.45
	legs(low, -low * 1.9, low, -low * 1.9, 0.08)
	_stand_on_feet()
	lift += high * smoothstep(0.25, 1.0, k)
	_free = true
