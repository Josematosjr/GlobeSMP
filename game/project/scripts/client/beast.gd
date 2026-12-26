class_name Beast
extends Node3D
## One animal on screen: a skinned mesh in a single draw, moved by formulas like the people, so the feet match any speed.
## The mesh is shared by all of a kind, the picture by all with the same coat. Front is +z, the origin is between the feet.

const FLASH := 0.35
const SHORN := 1 ## bits of the "look" number the server sends
const EATS := 2
const YOUNG := 4

static var _kinds := {} ## "kind|shorn" -> {mesh, skin, shapes, coats: {n: material}} or {task: id}
static var _red: StandardMaterial3D

## Before the graphics are shut down.
static func clear() -> void:
	for k in _kinds: for t in _kinds[k].tasks.values(): WorkerThreadPool.wait_for_task_completion(t)
	_kinds.clear()
	_red = null

var kind := 0
var id := 0
var look := -1
var skel := Skeleton3D.new()
var body := MeshInstance3D.new()
var ready_ := false
var far := false
var since := 0.0 ## since it moved last, for those who draw it in bigger steps
var plan := ""
var sh: BeastShapes
var phase := 0.0 ## steps taken
var time := 0.0
var go := 0.0 ## smoothed speed
var turn := 0.0
var flash := 0.0
var _run := 0.0
var _eat := 0.0
var _gaze := Vector2.ZERO ## where the head points, sideways and up
var _blink := 0.0
var _mood := 0.0
var _flap := 0.0
var on_step := Callable() ## told where a foot comes down (seen from the animal) and how hard
var _size := 1.0
var _squash := Vector2.ZERO ## springs: value and its speed. The whole body: above 0 tall and thin, below flat and wide
var _flop := Vector2.ZERO ## ears and tail, always a little late
var _pull := Vector2.ZERO ## speed of the head
var _want := Vector2.ZERO
var _next := 0.0 ## until it looks somewhere else
var _shake := 0.0 ## seconds left of shaking itself
var _rest_wait := 6.0
var _q: Array[Quaternion] = []
# what enemies do, see MonsterMoves
var act := "" ## the attack: bite, lunge, charge, slam ...
var wind := 0.0 ## 0..1 while it gets ready
var blow := 0.0 ## 1..0 right after it struck
var jaw := 0.0 ## 0 closed, 1 wide open
var rush := 0.0 ## 0..1 in the middle of a jump, a dive or a charge
var daze := 0.0 ## seconds it still sees stars
var angry := false
var k_glare := false
var _ready_in := 0.0
var _rushing := 0.0

## The right body for a kind.
static func make(of: int, number: int) -> Beast: return PersonBeast.new(of, number) if about(of).get("body") == "person" else Beast.new(of, number)

func _init(of := 0, number := 0) -> void:
	kind = of
	id = number
	k_glare = Data.animals and about(of).has("glare")
	time = (number * 7.31) if number else 0.0
	add_child(skel)
	skel.add_child(body)
	body.skeleton = NodePath("..")
	visible = true

## What the data says about a kind. Below 0: the giants of the sky, which no server knows (client/sky_life.gd).
static func about(of: int) -> Dictionary: return Data.animals[of] if of >= 0 else SkyLife.GIANTS[-1 - of]

# ------------------------------------------------------------------ building, in the background
static func _make(kind_: int, bald: bool, out: Dictionary) -> void:
	var b := MonsterShapes.of(about(kind_)).build(about(kind_), bald)
	out.sh = b
	out.arrays = b.s.arrays()
	out.images = {0: Coat.new().paint(b.s)}

static func _coat(kind_: int, n: int, shapes: BeastShapes, out: Dictionary) -> void:
	out.images[n] = Coat.new().paint(MonsterShapes.of(about(kind_)).build(about(kind_), shapes.shorn, n).s)

## The shared parts of a kind, or {} while they are being made. wait: make them now.
static func parts(kind_: int, bald := false, wait := false) -> Dictionary:
	var key := kind_ * 2 + int(bald)
	var m: Dictionary = _kinds.get(key, {})
	if m.is_empty():
		m = {"coats": {}, "images": {}, "tasks": {}}
		_kinds[key] = m
		if wait: _make(kind_, bald, m)
		else: m.tasks[0] = WorkerThreadPool.add_task(Beast._make.bind(kind_, bald, m))
	for t in m.tasks.keys():
		if wait or WorkerThreadPool.is_task_completed(m.tasks[t]):
			WorkerThreadPool.wait_for_task_completion(m.tasks[t])
			m.tasks.erase(t)
	if m.tasks.has(0): return {}
	if not m.has("mesh"):
		m.mesh = Shaper.mesh(m.arrays, m.sh.s.plain())
		m.erase("arrays")
		var skin := Skin.new()
		for r in m.sh.rest: skin.add_bind(skin.get_bind_count(), Transform3D(Basis(), -r))
		m.skin = skin
		var size: Array = about(kind_).size
		var r: float = maxf(size[2], size[0]) * 0.9 + 0.3
		m.mesh.custom_aabb = AABB(Vector3(-r, -0.3, -r), Vector3(r * 2.0, float(size[1]) * 1.4 + 0.5, r * 2.0))
	for n in m.images.keys():
		if m.tasks.has(n): continue
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/beast.gdshader") if kind_ >= 0 else preload("res://shaders/giant.gdshader")
		mat.set_shader_parameter("coat", ImageTexture.create_from_image(m.images[n]))
		if about(kind_).has("glare") or about(kind_).get("fades", false): mat.set_shader_parameter("lift", 0.2)
		m.coats[n] = mat
		m.images.erase(n)
	return m

func coat() -> int:
	var n := BeastShapes.coats(about(kind).id)
	var h := Coat.h(id, 5, 1) # two of three wear the first one
	return 0 if n < 2 or h < 0.66 or id == 0 else 1 + int((h - 0.66) / 0.3401 * (n - 1))

## Puts mesh and coat on as soon as they are ready.
func dress(bits := 0, wait := false) -> bool:
	if bits == look and ready_: return true
	var m := parts(kind, bool(bits & SHORN), wait)
	if m.is_empty(): return false
	var n := coat()
	if not m.coats.has(n):
		if not m.tasks.has(n):
			if wait: _coat(kind, n, m.sh, m)
			else: m.tasks[n] = WorkerThreadPool.add_task(Beast._coat.bind(kind, n, m.sh, m))
		if not wait: return false
		parts(kind, bool(bits & SHORN), true)
	if sh == null:
		sh = m.sh
		plan = sh.plan
		for i in sh.rest.size():
			skel.add_bone("b%d" % i)
			if sh.up[i] >= 0: skel.set_bone_parent(i, sh.up[i])
			var p: Vector3 = sh.rest[i] - (sh.rest[sh.up[i]] if sh.up[i] >= 0 else Vector3.ZERO)
			skel.set_bone_rest(i, Transform3D(Basis(), p))
			skel.set_bone_pose_position(i, p)
	body.mesh = m.mesh
	body.skin = m.skin
	body.material_override = m.coats[n]
	_size = 0.55 if bits & YOUNG else 1.0
	skel.scale = Vector3.ONE * _size
	if plan == "quad": skel.set_bone_pose_scale(BeastShapes.HEAD, Vector3.ONE * (1.35 if bits & YOUNG else 1.0))
	look = bits
	ready_ = true
	return true

## Hit: a short red flash, and it is squeezed and springs back.
func hurt() -> void:
	flash = FLASH
	_squash.y -= 5.5
	_flop.y += 9.0
	if _red == null:
		_red = StandardMaterial3D.new()
		_red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_red.albedo_color = Color(1.0, 0.12, 0.08, 0.42)
	body.material_overlay = _red

func set_far(on: bool) -> void:
	far = on
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

# ------------------------------------------------------------------ moving
func _rot(b: int, x: float, y := 0.0, z := 0.0) -> void: skel.set_bone_pose_rotation(b, Quaternion.from_euler(Vector3(x, y, z)))

## A spring: starts quickly, goes a little too far and settles. hard: how fast, soft: 1 without overshoot, 0 never stops.
static func spring(v: Vector2, to: float, hard: float, soft: float, dt: float) -> Vector2:
	var n := ceili(dt / 0.02)
	for i in n:
		v.y += ((to - v.x) * hard * hard - v.y * 2.0 * soft * hard) * dt / n
		v.x += v.y * dt / n
	return v

## Whether the steps went past this part of the cycle in the last moment.
func _beat(was: float, at: float) -> bool: return fposmod(phase - at, 1.0) < fposmod(phase - was, 1.0)
func _step(x: float, z: float, k: float) -> void: if on_step.is_valid() and not far: on_step.call(Vector3(x, 0.0, z) * _size, k)

## speed in blocks per second, spin in radians per second, see: where somebody interesting is, seen from the animal
## (sideways and up, in radians) or null. Rotation: +x lowers what points forward and swings a hanging leg back.
func move(dt: float, speed: float, spin: float, see: Variant = null, climb := 0.0) -> void:
	time += dt
	go = lerpf(go, speed, 1.0 - exp(-8.0 * dt))
	turn = lerpf(turn, clampf(spin, -3.0, 3.0), 1.0 - exp(-6.0 * dt))
	if flash > 0.0:
		flash -= dt
		if flash <= 0.0: body.material_overlay = null
	_blink -= dt
	if _blink < -0.12: _blink = 2.0 + fposmod(time * 13.7 + id, 4.0)
	_squash = spring(_squash, 0.0, 19.0, 0.3, dt)
	skel.scale = Vector3(1.0 - _squash.x * 0.55, 1.0 + _squash.x, 1.0 - _squash.x * 0.55) * _size
	match plan:
		"quad": _quad(dt, see)
		"bird": _bird(dt, see)
		"penguin": _penguin(dt)
		"hopper": _hopper(dt)
		"frog": _frog(dt)
		"crab": _crab(dt)
		"turtle": _turtle(dt, climb)
		"fish": _fish(dt, climb)
		"ray": SeaMoves.ray(self, dt, climb)
		"swim": SeaMoves.swim(self, dt, climb)
		"jelly": _jelly(dt)
		"squid": _squid(dt, climb)
		"eel": _eel(dt, climb)
		"whale": SeaMoves.whale(self, dt, climb)
		_: MonsterMoves.move(self, dt, see, climb)
	_act(dt)

## It gets ready for an attack, seconds before it strikes.
func threaten(what: String, sec: float) -> void:
	act = what
	_ready_in = maxf(sec, 0.05)
	blow = 0.0
func dash(what: String, sec: float) -> void: ## on its way through the air or straight ahead
	act = what
	_ready_in = 0.0
	_rushing = sec
	_squash.y += 5.0
func strike(what: String) -> void:
	act = what
	_ready_in = 0.0
	_rushing = 0.0
	blow = 1.0
	_squash.y -= 4.0 if what in ["slam", "lunge"] else 0.0

func _act(dt: float) -> void:
	_ready_in -= dt
	_rushing -= dt
	daze -= dt
	wind = lerpf(wind, 1.0, 1.0 - exp(-7.0 * dt)) if _ready_in > 0.0 else lerpf(wind, 0.0, 1.0 - exp(-16.0 * dt))
	rush = lerpf(rush, 1.0 if _rushing > 0.0 else 0.0, 1.0 - exp(-12.0 * dt))
	blow = maxf(0.0, blow - dt * 2.6)
	jaw = lerpf(jaw, clampf(wind + rush, 0.0, 1.0) if act != "slam" and act != "sweep" else wind * 0.4, 1.0 - exp(-18.0 * dt)) if blow <= 0.0 or blow < 0.85 else lerpf(jaw, 0.0, 1.0 - exp(-40.0 * dt))
	MonsterMoves.pose(self)

func _eyes(b: int) -> void:
	skel.set_bone_pose_scale(b, Vector3(1, 0.12 if _blink < 0.0 or flash > 0.0 else 1.0, 1))

## A slow number between -1 and 1 that differs from animal to animal.
func _drift(k: float, o: float) -> float: return sin(time * k + id * 1.7 + o) * 0.6 + sin(time * k * 0.43 + id * 2.9 + o * 2.0) * 0.4

func _look_at(dt: float, see: Variant, still: float) -> void:
	_next -= dt
	if _next < 0.0: # looks at something, holds still, looks at something else
		var n := Coat.h(int(time * 10.0), id, 3)
		_next = 0.7 + n * 2.6
		_want = Vector2((Coat.h(int(time * 10.0), id, 4) - 0.5) * 1.7, (Coat.h(int(time * 10.0), id, 5) - 0.45) * 0.5) if n > 0.25 else Vector2.ZERO
	var to := _want * still
	if see is Vector2 and _drift(0.21, 9.0) > -0.35: to = Vector2(clampf(see.x, -1.1, 1.1), clampf(see.y, -0.5, 0.6))
	var x := spring(Vector2(_gaze.x, _pull.x), to.x, 11.0, 0.55, dt)
	var y := spring(Vector2(_gaze.y, _pull.y), to.y, 11.0, 0.6, dt)
	_gaze = Vector2(x.x, y.x)
	_pull = Vector2(x.y, y.y)

func _quad(dt: float, see: Variant) -> void:
	var S := BeastShapes
	var leg: float = sh.info.leg
	var hop: bool = sh.info.hop
	var gait: Dictionary = sh.info.gait
	var bounce: float = gait.get("bounce", 1.0)
	var roll: float = gait.get("roll", 1.0)
	var heavy := clampf((float(sh.info.size) - 1.3) * 1.2, 0.0, 1.0)
	# running starts at a speed that fits the length of the legs
	var want := smoothstep(2.6, 4.2, go / sqrt(leg)) if not hop else clampf(go * 2.0, 0.0, 1.0)
	_run = lerpf(_run, want, 1.0 - exp(-5.0 * dt))
	var stride := leg * lerpf(2.5, 5.0, _run) # blocks per full cycle of the four legs
	var was := phase
	phase = fposmod(phase + dt * go / stride, 1.0)
	var on := clampf(go / (0.35 + leg * 0.3), 0.0, 1.0)
	var still := 1.0 - on
	var eat: bool = sh.info.eats and still > 0.6 and see == null and _drift(0.16, 2.0) > 0.12 or look & EATS
	_eat = lerpf(_eat, 1.0 if eat else 0.0, 1.0 - exp(-4.5 * dt))
	_look_at(dt, see, still * (1.0 - _eat))
	var p := phase * TAU
	var breath := sin(time * 1.9 + id)
	var walk := on * (1.0 - _run)
	var run := on * _run
	# now and then it shakes itself from nose to tail, or a small one jumps
	_rest_wait -= dt
	if _rest_wait < 0.0:
		_rest_wait = 7.0 + Coat.h(int(time * 7.0), id, 8) * 14.0
		if still > 0.9 and _eat < 0.2:
			_shake = 0.7
			if look & YOUNG or hop: _squash.y += 4.5
	_shake = maxf(0.0, _shake - dt)
	var shake := sin(time * 42.0) * sin(clampf(_shake / 0.7, 0.0, 1.0) * PI) * (0.16 if not sh.info.trunk else 0.0)
	var rest_ := still * (1.0 - _eat) * smoothstep(0.1, 0.4, _drift(0.13, 5.0)) if not hop else 0.0
	# legs: back right, front right, back left, front left when walking; back pair then front pair when running
	var amp := lerpf(0.6, 0.92, _run) * on * (1.0 - 0.2 * heavy)
	for i in 4:
		var back := i > 1
		var left := i % 2 == 1
		var a: float = [0.25, 0.75, 0.5, 0.0][i]
		var b: float = [0.55, 0.45, 0.06, 0.0][i]
		if hop: b = 0.5 if not back else 0.0
		var o := lerpf(a, b, _run)
		var q := p + o * TAU
		var sw := sin(q + 0.35 * sin(q)) * amp # quicker forward than back
		var lift := maxf(0.0, -cos(q)) * on # the leg comes forward
		var up := (S.B1 if back else S.F1) + int(left)
		var high := lift * float(gait.get("lift", 1.0))
		var air_ := clampf(lift * 1.6, 0.0, 1.0) # on the ground the sole lies flat, in the air the toes hang
		if back: # knee and hock fold against each other
			var ease := rest_ * float(int(left) == id % 2) # standing, it takes the weight off one hind leg
			var hip := sw * 0.95 - high * 0.2 - ease * 0.16
			var knee := high * lerpf(0.8, 1.05, _run) + ease * 0.42
			var hock := -high * lerpf(0.55, 0.7, _run) - sw * 0.25 - ease * 0.1
			_rot(up, hip)
			_rot(up + 2, knee)
			_rot(up + 4, hock)
			_rot(up + 6, lerpf(-hip - knee - hock, high * 0.6, air_) + ease * 0.55)
		else:
			var arm := sw - high * 0.2
			var knee := high * lerpf(0.95, 1.3, _run)
			_rot(up, arm)
			_rot(up + 2, knee)
			_rot(up + 4, lerpf(-arm - knee, high * 0.7, air_))
		if on > 0.5 and (_run > 0.35 or heavy > 0.3) and _beat(was, 0.75 - o): _step(sh.rest[up].x, sh.rest[up].z + leg * 0.3, maxf(run, heavy * 0.6))
	# body: up and down twice for every walking cycle, a big bound for every running one, squeezed when it lands
	var air := sin(p + 0.9)
	var bob := absf(sin(p)) * 0.075 * walk + maxf(0.0, air + 0.35) * 0.2 * run * (1.7 if hop else 1.0) * (1.0 - 0.45 * heavy)
	var jolt := sin(clampf(flash / FLASH, 0.0, 1.0) * PI)
	var give := (absf(sin(p)) - 0.6) * 0.05 * walk + (air + 0.15) * 0.075 * run * (1.6 if hop else 1.0)
	bob *= bounce
	give *= bounce
	skel.scale *= Vector3(1.0 - give * 0.6, 1.0 + give, 1.0 - give * 0.6)
	skel.set_bone_pose_position(0, sh.rest[0] + Vector3(sin(p) * 0.045 * leg * walk * roll, bob * leg + jolt * 0.1, 0))
	var rock := sin(p + 0.35) * 0.17 * run * (1.8 if hop else 1.0) * (1.0 - 0.4 * heavy)
	_rot(S.HIPS, rock - jolt * 0.16, 0, sin(p) * 0.06 * walk * roll + shake + rest_ * (0.05 if id % 2 else -0.05))
	var bend := clampf(turn * 0.17, -0.36, 0.36)
	_rot(S.CHEST, -rock * 1.4 - 0.014 * breath, bend + sin(p) * 0.05 * walk * roll, -sin(p) * 0.075 * walk * roll - shake * 1.6)
	skel.set_bone_pose_scale(S.CHEST, Vector3(1.0 + 0.02 * breath * still, 1.0 + 0.026 * breath * still, 1.0))
	_flop = spring(_flop, (bob - 0.05) * 5.0 * on, 15.0, 0.28, dt)
	# neck and head: nods with the steps, reaches the grass, looks around
	var nape: Vector3 = sh.info.nape
	var from: Vector3 = sh.info.chest
	var reach := nape - from
	var down := clampf(atan2(reach.y, reach.z) + asin(clampf((from.y - 0.22) / maxf(reach.length() + 0.35, 0.3), 0.0, 0.96)), 0.0, 2.3 if reach.length() > 0.3 else 0.95) * (1.0 if not sh.info.trunk else 0.0)
	var share := 0.8 if reach.length() > 0.3 else 0.55
	var chew := sin(time * 9.0) * 0.09 * _eat
	var nod := sin(p * 2.0 + 0.6) * 0.09 * walk - rock * 0.55
	# prowlers carry the head low and still, the others call now and then: up goes the head and the mouth opens
	var low: float = float(gait.get("low", 0.0)) * on * (1.0 - 0.5 * _run)
	var call_ := smoothstep(0.86, 0.95, _drift(0.37, 11.0)) * float(gait.get("calls", 0.0) > 0.0) * (1.0 - _eat) if fposmod(id * 0.37 + floorf(time / 9.0) * 0.61, 1.0) < float(gait.get("calls", 0.0)) else 0.0
	nod += low * 0.35 - call_ * 0.28
	_rot(S.JAW, maxf(0.0, sin(time * 9.0)) * 0.16 * _eat + call_ * (0.34 + 0.08 * sin(time * 31.0)) + jolt * 0.35 + jaw * 0.5 + run * float(gait.has("toes")) * (0.16 + 0.05 * sin(time * 15.0)))
	_rot(S.NECK, nod + _eat * down * share + run * 0.18 - _gaze.y * 0.35 + jolt * -0.4, _gaze.x * 0.42 + bend * 1.3, shake * 1.5)
	if k_glare: # enemies hold the head low and forward, and throw it when they bite
		nod += 0.16 * float(angry) + 0.3 * wind - 0.5 * blow + 0.25 * rush
	_rot(S.HEAD, chew - _eat * down * (share - 0.55) - nod * 0.7 - low * 0.2 - run * 0.1 - _gaze.y * 0.6, _gaze.x * 0.5 + bend * 0.6, _gaze.x * 0.16 - shake * 2.6)
	_eyes(S.EYES)
	# ears and tail follow late; ears flick now and then and lie back when it runs or is hit
	var f := maxf(0.0, sin(time * 1.3 + id) - 0.93) * 14.0
	var lie := -(run * 0.35 + jolt * 0.7)
	var big := sin(time * 1.4 + id) * 0.2 if sh.info.trunk else 0.0
	var flap := clampf(_flop.x * 0.55, -0.6, 0.6) + shake * 3.0
	_rot(S.EAR, lie, big + (-0.3 if sh.info.trunk else 0.0) * _run, flap + sin(time * 26.0) * 0.4 * f)
	_rot(S.EAR_L, lie, -big, -flap - sin(time * 26.0) * 0.3 * maxf(0.0, f - 0.4))
	var wag := sin(time * (2.6 + 5.0 * on) + id) * (0.22 + 0.14 * on)
	var lift := run * 0.6 + jolt * 0.5
	_rot(S.TAIL, lift - 0.03 + _flop.x * 0.3, wag - bend, shake * 2.0)
	_rot(S.TAIL2, -lift * 0.4 + _flop.x * 0.35, sin(time * (2.6 + 5.0 * on) + id - 1.1) * 0.4)
	if sh.info.wings: # folded on the back, open and fluttering in a jump, stretched now and then
		_flap = lerpf(_flap, maxf(on, maxf(float(flash > 0.0), smoothstep(0.55, 0.8, _drift(0.31, 4.0)))), 1.0 - exp(-8.0 * dt))
		for i in 2: _rot(S.TRUNK + i, 0.0, (1.0 - 2.0 * i) * 0.75 * (1.0 - _flap), (1.0 - 2.0 * i) * (0.95 - 0.75 * _flap + sin(time * 27.0) * 0.5 * _flap))
	if sh.info.trunk:
		var up := maxf(0.0, _drift(0.23, 6.0) - 0.55) * 2.6 * still
		_rot(S.TRUNK, -sin(time * 0.9 + id) * 0.14 - sin(p) * 0.14 * on - up * 0.9, sin(time * 0.6 + id) * 0.18)
		_rot(S.TRUNK2, -sin(time * 0.9 + id - 0.9) * 0.26 - up * 1.3 - 0.1, sin(time * 0.6 + id - 0.8) * 0.25)

func _bird(dt: float, see: Variant) -> void:
	var S := BeastShapes
	var leg: float = sh.info.leg
	var on := clampf(go / 0.4, 0.0, 1.0)
	_look_at(dt, see, 1.0 - on)
	if sh.info.fly:
		# beats its wings, faster when it climbs, with short glides
		_flap = lerpf(_flap, 1.0 if _drift(0.7, 1.0) > -0.35 or go < 1.0 else 0.12, 1.0 - exp(-4.0 * dt))
		phase += dt * lerpf(7.0, 15.0, _flap)
		var a := sin(phase) * 0.85 * _flap + 0.12
		_rot(S.B_WING, 0.0, 0.1, a)
		_rot(S.B_WINGL, 0.0, -0.1, -a)
		var b := sin(phase - 0.9) * 0.75 * _flap
		_rot(S.B_TIP, 0, 0.25 * (1.0 - _flap), b)
		_rot(S.B_TIPL, 0, -0.25 * (1.0 - _flap), -b)
		skel.set_bone_pose_position(0, sh.rest[0] + Vector3(0, -sin(phase) * 0.05 * _flap, 0))
		_rot(S.B_BODY, -0.12, 0, -clampf(turn * 0.35, -0.7, 0.7))
		_rot(S.B_NECK, 0.12, _gaze.x * 0.3)
		_rot(S.B_HEAD, 0.0, _gaze.x * 0.4)
		_rot(S.B_TAIL, sin(phase - 1.2) * 0.12 * _flap, turn * 0.2)
		_rot(S.B_BEAK, maxf(0.0, _drift(0.8, 4.0) - 0.55) * (0.6 + 0.4 * sin(time * 23.0)))
		for i in 2:
			_rot(S.B_LEG + i, 1.2)
			_rot(S.B_FOOT + i, 0.4)
		_eyes(S.B_EYES)
		return
	var was := phase
	phase = fposmod(phase + dt * go / (leg * 3.0), 1.0)
	var p := phase * TAU
	var fast := smoothstep(1.4, 2.6, go)
	var peck := maxf(0.0, _drift(0.33, 3.0) - 0.05) * (1.0 - on) if see == null else 0.0
	_eat = lerpf(_eat, 1.0 if peck > 0.0 and not sh.info.duck else 0.0, 1.0 - exp(-7.0 * dt))
	var dip := _eat * (0.62 + 0.38 * smoothstep(-0.2, 0.5, sin(time * 11.0))) # quick pecks
	for i in 2:
		var q := p + i * PI
		_rot(S.B_LEG + i, sin(q) * 0.85 * on - dip * 0.55)
		if fast > 0.5 and _beat(was, 0.75 - i * 0.5): _step(sh.rest[S.B_LEG + i].x, 0.0, 0.4)
		_rot(S.B_FOOT + i, maxf(0.0, -cos(q)) * 0.9 * on)
	var waddle := 0.24 if sh.info.duck else 0.09
	var hopp := absf(cos(p)) * on
	skel.scale *= Vector3(1.0 - (hopp - 0.5) * 0.05 * on, 1.0 + (hopp - 0.5) * 0.09 * on, 1.0 - (hopp - 0.5) * 0.05 * on)
	skel.set_bone_pose_position(0, sh.rest[0] + Vector3(0, hopp * 0.045 + sin(flash / FLASH * PI) * 0.2, 0))
	_rot(S.B_BODY, dip * 0.55 + fast * 0.2, sin(p) * waddle * 0.6 * on, sin(p) * waddle * on)
	# the head stays put while the body walks on under it, then jumps ahead
	var jerk := (fposmod(phase * 2.0, 1.0) - 0.5) * 0.7 * on * (0.3 if sh.info.duck else 1.0)
	_rot(S.B_NECK, dip * 0.9 - jerk * 0.6, _gaze.x * 0.5)
	_rot(S.B_HEAD, dip * 0.35 + jerk * 0.6 - _gaze.y * 0.5, _gaze.x * 0.6, _gaze.x * 0.2)
	# it talks to itself, louder when something is wrong
	_rot(S.B_BEAK, maxf(maxf(0.0, _drift(0.9, 6.0) - 0.5) * absf(sin(time * 9.0)) * 0.9, 0.55 if flash > 0.0 else 0.0) + dip * 0.2)
	_rot(S.B_TAIL, sin(time * 2.0 + id) * 0.05 - dip * 0.2, sin(time * 11.0) * 0.35 * maxf(0.0, _drift(0.6, 7.0) - 0.6) * 2.0)
	_flap = lerpf(_flap, maxf(fast, 1.0 if flash > 0.0 else 0.0), 1.0 - exp(-9.0 * dt))
	_flop = spring(_flop, hopp * 0.16, 17.0, 0.3, dt)
	var a := (0.85 + sin(time * 38.0) * 0.7) * _flap + 0.03 * sin(time * 1.6 + id) + maxf(0.0, _flop.x)
	_rot(S.B_WING, 0, 0, a)
	_rot(S.B_WINGL, 0, 0, -a)
	_eyes(S.B_EYES)

func _penguin(dt: float) -> void:
	var S := BeastShapes
	var on := clampf(go / 0.3, 0.0, 1.0)
	_look_at(dt, null, 1.0)
	phase = fposmod(phase + dt * maxf(go, 0.0) / 0.52, 1.0)
	var p := phase * TAU
	_rot(S.P_BODY, 0.05 * on, sin(p) * 0.24 * on, sin(p) * 0.24 * on + _drift(0.5, 1.0) * 0.03)
	var give := (absf(sin(p)) - 0.5) * 0.08 * on + sin(time * 2.0 + id) * 0.012 * (1.0 - on)
	skel.scale *= Vector3(1.0 - give * 0.6, 1.0 + give, 1.0 - give * 0.6)
	skel.set_bone_pose_position(0, sh.rest[0] + Vector3(0, absf(sin(p)) * 0.045 * on, 0))
	_rot(S.P_HEAD, -_gaze.y * 0.8 - 0.05 * on, _gaze.x * 0.8 - sin(p) * 0.2 * on, -sin(p) * 0.15 * on)
	for i in 2: _rot(S.P_LEG + i, -maxf(0.0, sin(p + i * PI)) * 0.5 * on, 0, -sin(p) * 0.17 * on)
	var out := 0.12 + on * 0.38 + maxf(0.0, _drift(0.4, 5.0) - 0.6) * 1.6 * absf(sin(time * 8.0)) + (0.8 if flash > 0.0 else 0.0)
	_rot(S.P_WING, 0, 0, out)
	_rot(S.P_WINGL, 0, 0, -out)
	_rot(S.P_BEAK, maxf(0.0, _drift(0.5, 5.0) - 0.6) * (0.7 + 0.3 * sin(time * 19.0)) + (0.4 if flash > 0.0 else 0.0))
	_rot(S.P_TAIL, 0, sin(time * 6.0) * 0.2 * maxf(0.0, _drift(0.5, 2.0)))
	_eyes(S.P_EYES)

## Time in the air of one jump, 0 on the ground to 1 at the top, and where in the jump we are.
func _jump(dt: float, long: float) -> Vector2:
	var was := phase
	if go > 0.25 or phase > 0.02: phase = fposmod(phase + dt * maxf(go, 0.9) / long, 1.0)
	if go <= 0.25 and phase > 0.96: phase = 0.0
	var k := clampf((phase - 0.18) / 0.72, 0.0, 1.0)
	if was > 0.1 and was < 0.9 and (phase >= 0.9 or phase < 0.1): # lands
		_squash.y -= 3.2
		_step(0.0, 0.0, 0.8)
	var air := sin(k * PI)
	var give := air * 0.1 - sin(clampf(phase / 0.18, 0.0, 1.0) * PI) * (0.13 if phase < 0.18 else 0.0)
	skel.scale *= Vector3(1.0 - give * 0.6, 1.0 + give, 1.0 - give * 0.6)
	return Vector2(air, k)

func _hopper(dt: float) -> void:
	var S := BeastShapes
	_look_at(dt, null, 1.0 - clampf(go, 0.0, 1.0))
	var g: float = sh.info.leg
	var j := _jump(dt, g * lerpf(2.4, 5.5, clampf(go / 5.0, 0.0, 1.0)))
	var crouch := sin(clampf(phase / 0.18, 0.0, 1.0) * PI) if phase < 0.18 else 0.0
	var lean := 0.5 * clampf(go, 0.0, 1.0)
	skel.set_bone_pose_position(0, sh.rest[0] + Vector3(0, j.x * g * 0.75 - crouch * g * 0.14, 0))
	_rot(S.K_HIPS, lean + (0.25 - j.y * 0.5) * j.x)
	_rot(S.K_CHEST, -lean * 0.2 + sin(time * 1.6) * 0.015, clampf(turn * 0.15, -0.3, 0.3))
	_rot(S.K_HEAD, -lean * 0.7 - _gaze.y, _gaze.x * 0.8)
	var kick := j.x * (1.0 if j.y < 0.5 else 0.4)
	for i in 2:
		_rot(S.K_LEG + i, -lean + (0.9 if j.y < 0.5 else -0.5) * j.x - crouch * 0.3)
		_rot(S.K_SHIN + i, -0.9 * kick + crouch * 0.3)
		_rot(S.K_FOOT + i, 0.8 * j.x)
		var box := maxf(0.0, _drift(0.45, 8.0) - 0.62) * (1.0 - clampf(go, 0.0, 1.0)) # now and then it scratches its chest
		_rot(S.K_ARM + i, -0.2 * j.x + sin(time * 1.2 + id) * 0.06 - box * 0.8 + 0.25 * lean)
		_rot(S.K_HAND + i, -0.45 * j.x - box * (1.2 + 0.7 * sin(time * 14.0 + i * PI)) - 0.1)
		_rot(S.K_EAR + i, -0.3 * j.x, 0, sin(time * 17.0) * 0.2 * maxf(0.0, _drift(0.8, i * 3.0) - 0.7) * 3.0)
	_rot(S.K_JAW, maxf(0.0, sin(time * 7.0)) * 0.13 * clampf(_drift(0.3, 2.0) * 3.0, 0.0, 1.0) * (1.0 - j.x))
	_rot(S.K_TAIL, -lean * 0.9 + (j.y - 0.5) * 0.7 * j.x + crouch * 0.1)
	_rot(S.K_TAIL2, (j.y - 0.5) * 0.8 * j.x - lean * 0.2, sin(time * 0.8 + id) * 0.1)
	_eyes(S.K_EYES)

func _frog(dt: float) -> void:
	var S := BeastShapes
	var g: float = sh.info.leg / 0.2
	var j := _jump(dt, 0.9 * g)
	skel.set_bone_pose_position(0, sh.rest[0] + Vector3(0, j.x * 0.3 * g, 0))
	_rot(S.G_BODY, (0.35 - j.y) * 0.8 * j.x)
	var puff := 1.0 + 0.03 * sin(time * 5.0) * (1.0 - j.x)
	skel.set_bone_pose_scale(0, Vector3(puff, puff, 1.0))
	for i in 2:
		_rot(S.G_ARM + i, (0.9 if j.y < 0.6 else -0.7) * j.x)
		_rot(S.G_LEG + i, 1.3 * j.x * (1.0 - j.y * 0.7), (1 - 2 * i) * 0.5 * j.x)
		_rot(S.G_SHIN + i, 1.6 * j.x * (1.0 - j.y * 0.6))
	# the throat: quick small breaths, and a big bubble when it calls
	var croak := smoothstep(0.35, 0.75, _drift(0.5, 3.0)) * (1.0 - j.x) * (0.5 + 0.5 * sin(time * 6.5))
	var throat := 1.0 + 0.05 * sin(time * 13.0) * (1.0 - croak) + croak * 0.42
	skel.set_bone_pose_scale(S.G_SAC, Vector3(1.0 + (throat - 1.0) * 0.6, throat, 1.0 + (throat - 1.0) * 0.8))
	_eyes(S.G_EYES)

func _crab(_dt: float) -> void:
	var S := BeastShapes
	var on := clampf(go / 0.2, 0.0, 1.0)
	phase = fposmod(phase + _dt * go / 0.28, 1.0)
	var p := phase * TAU
	# crabs walk sideways: the body turns a quarter while it goes
	_rot(S.C_BODY, 0, on * PI * 0.42 * (1.0 if id % 2 else -1.0), sin(p * 2.0) * 0.07 * on)
	skel.set_bone_pose_position(0, sh.rest[0] + Vector3(0, sin(time * 1.8 + id) * 0.008 + absf(sin(p)) * 0.035 * on, 0))
	for i in 3: for l in 2:
		var q := p + i * 2.1 + l * PI
		var sg := 1.0 - 2.0 * l
		_rot(S.C_L1 + i * 2 + l, 0, sin(q) * 0.38 * on, sg * maxf(0.0, cos(q)) * 0.5 * on)
	var wave := maxf(0.0, _drift(0.6, 3.0) - 0.3) * (1.0 - on)
	for l in 2:
		var sg := 1.0 - 2.0 * l
		_rot(S.C_CLAW + l, -wave * 0.6 * absf(sin(time * 3.0 + l)) - (0.7 if flash > 0.0 else 0.0), sg * 0.1 * sin(time + l), 0)
		_rot(S.C_PINCH + l, 0, sg * maxf(0.0, sin(time * 5.0 + l * 1.3)) * 0.35, 0)
	skel.set_bone_pose_scale(S.C_EYES, Vector3(1, 0.4 if _blink < 0.0 else 1.0, 1))

func _turtle(dt: float, climb: float) -> void:
	var S := BeastShapes
	phase += dt * (1.1 + go * 1.6)
	var a := sin(phase)
	_rot(S.T_BODY, -climb * 0.6 + sin(phase - 0.6) * 0.06, 0, -clampf(turn * 0.3, -0.5, 0.5))
	for i in 2:
		var sg := 1.0 - 2.0 * i
		_rot(S.T_FIN + i, cos(phase) * 0.35, sg * (0.15 - a * 0.25), sg * a * 0.6)
		_rot(S.T_TIP + i, sin(phase - 0.4) * -0.2, sg * maxf(0.0, -cos(phase - 0.5)) * -0.35, sg * sin(phase - 0.9) * 0.55) # the tips follow late, like wings
		_rot(S.T_BACK + i, 0, sg * sin(phase * 0.5 + i * PI) * 0.35, sg * 0.1 * a)
	_look_at(dt, null, 1.0)
	_rot(S.T_HEAD, -_gaze.y, _gaze.x * 0.6)
	_eyes(S.T_EYES)

func _fish(dt: float, climb: float) -> void:
	var S := BeastShapes
	var l: float = sh.info.fast
	phase += dt * (1.4 + go * 2.4) / sqrt(maxf(l, 0.25)) * (1.0 + (1.5 if flash > 0.0 else 0.0))
	var p := phase * 2.0
	var amp := 0.5 + 0.5 * clampf(go / 1.5, 0.0, 1.0)
	var flat: bool = sh.info.side
	var bank := -clampf(turn * 0.25, -0.5, 0.5)
	var bend := clampf(turn * 0.2, -0.4, 0.4)
	var w := [sin(p + 1.2) * 0.09 * amp, sin(p) * 0.13 * amp, sin(p - 1.1) * 0.38 * amp, sin(p - 2.1) * 0.66 * amp]
	if flat:
		_rot(S.W_MID, -climb, w[1], bank)
		_rot(S.W_HEAD, 0, -w[0] * 1.5 + bend)
		_rot(S.W_BACK, 0, w[2] - bend)
		_rot(S.W_TAIL, 0, w[3] - bend)
	else:
		_rot(S.W_MID, -climb + w[1], 0, bank)
		_rot(S.W_HEAD, -w[0] * 1.5, bend)
		_rot(S.W_BACK, w[2] * 0.8, -bend)
		_rot(S.W_TAIL, w[3] * 0.9, -bend)
	var give := absf(cos(p)) * 0.03 * amp
	skel.scale *= Vector3(1.0 - give, 1.0 - give, 1.0 + give * 1.4)
	if plan == "fish": _blink_side(S.W_EYES)
	var f := sin(p * 0.6) * 0.3 + 0.1
	for i in 2: _rot(S.W_FIN + i, sin(p * 0.6 + 0.8) * 0.15, 0, (1.0 - 2.0 * i) * (f if flat else f * 0.7 - 0.15))

func _blink_side(b: int) -> void: skel.set_bone_pose_scale(b, Vector3(1, 0.12 if flash > 0.0 else 1.0, 1))

func _jelly(dt: float) -> void:
	var S := BeastShapes
	phase += dt * (1.7 + go)
	var c := pow(maxf(0.0, sin(phase)), 1.5) # quick squeeze, slow opening
	skel.set_bone_pose_scale(S.J_BELL, Vector3(1.0 - 0.14 * c, 1.0 + 0.22 * c, 1.0 - 0.14 * c))
	skel.set_bone_pose_scale(S.J_RIM, Vector3(1.0 - 0.3 * c, 1.0, 1.0 - 0.3 * c))
	skel.set_bone_pose_position(0, sh.rest[0] + Vector3(0, sin(phase - 0.8) * 0.1, 0))
	_rot(S.J_BELL, _drift(0.4, 1.0) * 0.18, 0, _drift(0.33, 2.0) * 0.18)
	_rot(S.J_ARMS, _drift(0.4, 0.2) * -0.25, sin(time * 0.5) * 0.2, _drift(0.33, 1.2) * -0.25)
	_rot(S.J_ARMS2, sin(phase - 1.6) * 0.2, 0, sin(phase * 0.7 - 1.0) * 0.2)
	for i in 4: # the threads trail: in with the squeeze, then they flare, the ends last
		var w := Vector2.from_angle(TAU * i / 4.0)
		var q := 0.16 - 0.34 * pow(maxf(0.0, sin(phase - 0.5)), 1.5) + 0.07 * sin(time * 1.1 + i * 1.9)
		var e := 0.3 * sin(phase - 1.5) + 0.12 * sin(time * 1.4 + i * 2.3)
		_rot(S.J_T + i, -w.y * q, 0, w.x * q)
		_rot(S.J_TT + i, -w.y * e, 0, w.x * e)

func _squid(dt: float, climb: float) -> void:
	var S := BeastShapes
	phase += dt * (1.6 + go * 0.9)
	var c := maxf(0.0, sin(phase)) # arms close and it shoots ahead
	_rot(S.Q_BODY, -climb, 0, sin(time * 0.7) * 0.08)
	skel.set_bone_pose_scale(S.Q_BODY, Vector3(1.0 - 0.13 * c, 1.0 - 0.13 * c, 1.0 + 0.14 * c))
	for i in 3: for l in 2:
		var sg := 1.0 - 2.0 * l
		var open := 0.45 * (1.0 - c)
		_rot(S.Q_A + i * 2 + l, [1.0, 0.0, -1.0][i] * open + sin(time * 2.0 + i + l) * 0.08, -sg * open * 0.7 + sin(time * 1.6 + i * 2.0) * 0.08)
		_rot(S.Q_A2 + i * 2 + l, [-1.0, 0.0, 1.0][i] * open * 0.9 + sin(time * 2.0 + i + l - 1.1) * 0.22, sg * open * 0.9 + sin(time * 1.6 + i * 2.0 - 1.1) * 0.24)
	for l in 2: _rot(S.Q_FIN + l, 0, 0, (1.0 - 2.0 * l) * sin(phase * 2.0) * 0.45)
	_eyes(S.Q_EYES)

func _eel(dt: float, climb: float) -> void:
	var S := BeastShapes
	phase += dt * (1.8 + go * 1.6)
	var a := func(o: float) -> float: return sin(phase * 1.6 - o)
	var b := clampf(turn * 0.2, -0.4, 0.4)
	_rot(S.E_MID, -climb, a.call(0.0) * 0.16)
	_rot(S.E_NECK, 0, a.call(-1.0) * -0.2 + b)
	_rot(S.E_HEAD, 0, a.call(-1.6) * -0.18 + b)
	_rot(S.E_B1, 0, a.call(1.0) * 0.34 - b)
	_rot(S.E_B2, 0, a.call(2.0) * 0.42 - b)
	_rot(S.E_B3, 0, a.call(3.0) * 0.5 - b)
	_rot(S.E_JAW, 0.1 + 0.07 * sin(time * 1.7) + 0.4 * maxf(0.0, _drift(0.5, 4.0) - 0.45) + (0.4 if flash > 0.0 else 0.0))
	for i in 2:
		var sg := 1.0 - 2.0 * i
		_rot(S.E_FIN + i, 0, sg * -0.25 * go, sg * (sin(phase * 1.6 + 0.6) * 0.35 - 0.1))
	_eyes(S.E_EYES)
