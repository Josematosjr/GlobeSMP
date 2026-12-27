class_name MonsterMoves
## How the plans of MonsterShapes move, and what every animal does when it threatens, winds up and strikes.
## A Beast keeps the state (n.wind 0..1 while it gets ready, n.blow 1..0 right after it struck, n.jaw, n.act); these are only formulas.

static func move(n: Beast, dt: float, see: Variant, climb: float) -> void:
	match n.plan:
		"shade": _shade(n, dt, see)
		"dummy": _dummy(n, dt)
		"bug": _bug(n, dt)
		"croc": _croc(n, dt, climb)
		"bat": _bat(n, dt, see, climb)
		"golem": _golem(n, dt, see)
		"leviathan": _leviathan(n, dt, climb)
		"kraken": _kraken(n, dt)
		"serpent": _serpent(n, dt, climb)
		"wyrm": SkyMoves.wyrm(n, dt, see)
		"drake": SkyMoves.drake(n, dt, see, climb)

## On top of any plan: it draws back and gets flat before an attack, and shoots forward after it.
static func pose(n: Beast) -> void:
	if n.wind < 0.01 and n.blow < 0.01 and n.daze <= 0.0:
		n.skel.position = Vector3.ZERO
		n.skel.rotation = Vector3.ZERO
		return
	var long: float = Beast.about(n.kind).size[2]
	var tall: float = Beast.about(n.kind).size[1]
	var w := smoothstep(0.0, 1.0, n.wind)
	var shiver := sin(n.time * 55.0) * 0.012 * w * tall
	var rear := 0.0 ## the front goes up
	var back := 0.0
	match n.act:
		"slam": rear = 0.5 * w - 0.25 * n.blow
		"charge": rear = -0.13 * w; back = 0.12 * w
		"lunge": rear = -0.1 * w; back = 0.16 * w
		"sweep": rear = 0.0
		_: rear = 0.1 * w - 0.16 * n.blow; back = 0.1 * w - 0.22 * n.blow
	var low: float = {"lunge": 0.2, "charge": 0.1, "slam": 0.0}.get(n.act, 0.06) * w
	n.skel.scale *= Vector3(1.0 + low * 0.3, 1.0 - low, 1.0 + low * 0.2)
	if n.plan == "golem" and n.act == "slam": rear = 0.0 # it lifts its fists instead
	if n.plan in ["leviathan", "serpent", "kraken", "drake", "wyrm"]:
		rear *= 0.35
		back *= 0.5
	n.skel.rotation = Vector3(-rear, sin(n.blow * TAU) * 1.2 if n.act == "sweep" and n.plan != "kraken" else 0.0, sin(n.time * 7.0) * 0.12 * clampf(n.daze, 0.0, 1.0))
	n.skel.position = Vector3(shiver, maxf(0.0, rear) * long * 0.36, -back * minf(long, 4.0))

static func _r(n: Beast, b: int, x: float, y := 0.0, z := 0.0) -> void: n.skel.set_bone_pose_rotation(b, Quaternion.from_euler(Vector3(x, y, z)))

static func _shade(n: Beast, dt: float, see: Variant) -> void:
	var leg: float = n.sh.info.leg
	var on := clampf(n.go / 0.5, 0.0, 1.0)
	var fast := smoothstep(2.4, 3.6, n.go)
	n._look_at(dt, see, 1.0 - on)
	var was := n.phase
	n.phase = fposmod(n.phase + dt * n.go / (leg * 2.6), 1.0)
	var p := n.phase * TAU
	var breath := sin(n.time * 1.7 + n.id)
	var w := smoothstep(0.0, 1.0, n.wind)
	var swipe := n.blow
	if n.sh.info.robe: # it hangs in the air
		n.skel.set_bone_pose_position(0, n.sh.rest[0] + Vector3(0, 0.12 + breath * 0.06, 0))
		_r(n, MonsterShapes.H_HIP, 0.12 * on, 0, sin(n.time * 0.9 + n.id) * 0.05)
		_r(n, MonsterShapes.H_CHEST, -0.05 + 0.1 * on - 0.2 * w + 0.3 * swipe, sin(n.time * 0.7) * 0.1)
	else:
		n.skel.set_bone_pose_position(0, n.sh.rest[0] + Vector3(sin(p) * 0.03 * on, absf(sin(p)) * 0.07 * on - 0.04 * on, 0))
		_r(n, MonsterShapes.H_HIP, 0.12 * on + 0.16 * fast, sin(p) * 0.12 * on, sin(p) * 0.04 * on)
		_r(n, MonsterShapes.H_CHEST, 0.1 + 0.1 * fast + breath * 0.02 - 0.3 * w + 0.45 * swipe, -sin(p) * 0.22 * on - 0.5 * w + 0.7 * swipe, 0)
		for i in 2:
			var q := p + i * PI
			var sw := sin(q)
			var lift := maxf(0.0, cos(q)) * on
			var hip := -sw * 0.7 * on - 0.12 * on - 0.25 * lift
			_r(n, MonsterShapes.H_LEG + i, hip)
			_r(n, MonsterShapes.H_SHIN + i, 0.8 * lift)
			_r(n, MonsterShapes.H_FOOT + i, -(hip + 0.8 * lift) * 0.8 + 0.5 * lift) # the foot stays level, the toes hang when it is up
			if on > 0.5 and n._beat(was, 0.25 + i * 0.5): n._step(n.sh.rest[MonsterShapes.H_LEG + i].x, 0.2, 0.5)
	_r(n, MonsterShapes.H_HEAD, -0.12 - n._gaze.y * 0.6 - 0.12 * fast + 0.15 * w, n._gaze.x * 0.8 + 0.35 * w - 0.3 * swipe, sin(n.time * 0.6 + n.id) * 0.08)
	n._flop = Beast.spring(n._flop, sin(p) * 0.4 * on, 12.0, 0.4, dt)
	var wave := sin(n.time * 1.9 + n.id) # the cloak: it lifts with speed and every part follows the one above it late
	_r(n, MonsterShapes.H_CLOAK, 0.12 + 0.5 * fast + 0.16 * on + 0.04 * wave - 0.3 * w + 0.5 * swipe, 0, 0.05 * sin(n.time * 1.3 + n.id) - sin(p) * 0.06 * on)
	_r(n, MonsterShapes.H_CLOAK2, 0.1 + 0.4 * fast + 0.12 * sin(n.time * 1.9 + n.id - 1.0) + n._flop.x * 0.3, 0, 0.08 * sin(n.time * 1.3 + n.id - 1.0))
	if n.sh.info.robe: _r(n, MonsterShapes.H_ORB, 0.1 * wave, n.time * 0.9, 0.1 * sin(n.time * 1.1))
	for i in 2:
		var sg := 1.0 - 2.0 * i
		var up := w * (2.3 if i == 0 else 1.0)
		var down := swipe * (1.2 if i == 0 else 0.5)
		if n.sh.info.robe:
			_r(n, MonsterShapes.H_ARM + i, -0.9 - 0.2 * breath - up * 0.7 - down, 0, sg * (0.35 + 0.25 * w))
			_r(n, MonsterShapes.H_HAND + i, -0.7 + 0.3 * w, 0, -sg * 0.3)
			continue
		_r(n, MonsterShapes.H_ARM + i, sin(p + i * PI) * 0.5 * on - 0.25 - 0.7 * fast - up - down, 0, sg * (0.16 + 0.03 * breath + 0.3 * w))
		_r(n, MonsterShapes.H_HAND + i, -0.45 - 0.35 * fast - 0.3 * w + n._flop.x * 0.2, 0, 0)
	n._eyes(MonsterShapes.H_EYES)

static func _bug(n: Beast, dt: float) -> void:
	var on := clampf(n.go / 0.3, 0.0, 1.0)
	n.phase = fposmod(n.phase + dt * n.go / (n.sh.info.leg * 3.2), 1.0)
	var p := n.phase * TAU
	var w := smoothstep(0.0, 1.0, n.wind)
	n.skel.set_bone_pose_position(0, n.sh.rest[0] + Vector3(0, sin(n.time * 2.2 + n.id) * 0.012 + absf(sin(p * 2.0)) * 0.03 * on, 0))
	_r(n, MonsterShapes.X_BODY, -0.05 * w, sin(p) * 0.05 * on, sin(p * 2.0) * 0.03 * on)
	for i in 4: for l in 2:
		var q := p + (i % 2) * PI + l * PI
		var sg := 1.0 - 2.0 * l
		var up := maxf(0.0, cos(q)) * on
		var tap := maxf(0.0, sin(n.time * 1.1 + i * 2.3 + l * 4.0 + n.id) - 0.93) * 3.0 * (1.0 - on) # now and then one leg feels its way
		_r(n, MonsterShapes.X_L1 + i * 2 + l, 0, sin(q) * 0.34 * on, sg * (0.4 * up + tap - 0.12 * w))
		_r(n, MonsterShapes.X_K1 + i * 2 + l, 0, 0, sg * (-0.3 * up - tap * 0.6 + 0.12 * w))
	var snap := maxf(0.0, sin(n.time * 5.0 + n.id)) * 0.15
	if n.sh.info.stings:
		var idle := sin(n.time * 1.3 + n.id) * 0.05
		for i in 4: _r(n, MonsterShapes.X_T1 + i, idle - 0.22 * w + n.blow * [0.35, 0.4, 0.4, 0.3][i], sin(n.time * 0.9 + i * 0.6) * 0.05)
		for l in 2:
			var sg := 1.0 - 2.0 * l
			_r(n, MonsterShapes.X_CLAW + l, -0.1 - 0.35 * w + idle, sg * (0.1 + 0.4 * w - 0.5 * n.blow))
			_r(n, MonsterShapes.X_PINCH + l, 0, sg * (snap + 0.45 * w))
	else:
		_r(n, MonsterShapes.X_HEAD, -0.35 * w + 0.4 * n.blow + sin(n.time * 1.6) * 0.04, sin(n.time * 0.8 + n.id) * 0.15 * (1.0 - on))
		for l in 2:
			_r(n, MonsterShapes.X_CLAW + l, 0, (1.0 - 2.0 * l) * (snap + 0.6 * w - 0.25 * n.blow))
			_r(n, MonsterShapes.X_PINCH + l, 0.16 * sin(n.time * 2.6 + l * 1.7 + n.id) - 0.7 * w, (1.0 - 2.0 * l) * 0.2 * sin(n.time * 1.9 + l * 2.4)) # feelers; laid back before it bites

static func _croc(n: Beast, dt: float, climb: float) -> void:
	var on := clampf(n.go / 0.4, 0.0, 1.0)
	n.phase = fposmod(n.phase + dt * n.go / (n.sh.info.leg * 3.6), 1.0)
	var p := n.phase * TAU
	var bend := clampf(n.turn * 0.18, -0.35, 0.35)
	var idle := sin(n.time * 0.9 + n.id)
	_r(n, MonsterShapes.O_BODY, -climb * 0.4, -sin(p) * 0.12 * on, 0)
	n.skel.set_bone_pose_position(0, n.sh.rest[0] + Vector3(0, absf(cos(p)) * 0.03 * on, 0))
	_r(n, MonsterShapes.O_CHEST, 0, sin(p) * 0.2 * on + bend, 0)
	_r(n, MonsterShapes.O_HEAD, -0.22 * n.jaw, sin(p) * -0.12 * on + bend + 0.1 * idle * (1.0 - on), 0)
	_r(n, MonsterShapes.O_JAW, 0.62 * n.jaw + 0.03 * maxf(0.0, idle), 0, 0)
	var lash := sin(n.blow * PI) * 0.5
	for i in 3: _r(n, MonsterShapes.O_T1 + i, 0, sin(p - i * 0.9 - 0.4) * (0.2 + 0.08 * i) * on + sin(n.time * 0.8 - i * 0.7) * 0.06 - bend * 0.6 + lash, 0)
	for i in 2:
		var sg := 1.0 - 2.0 * i
		var a := p + i * PI
		_r(n, MonsterShapes.O_F + i, 0, sg * -sin(a) * 0.5 * on, sg * maxf(0.0, cos(a)) * 0.4 * on)
		_r(n, MonsterShapes.O_B + i, 0, sg * sin(a) * 0.45 * on, sg * maxf(0.0, -cos(a)) * 0.4 * on)
		_r(n, MonsterShapes.O_F2 + i, -sin(a) * 0.25 * on, 0, -sg * maxf(0.0, cos(a)) * 0.5 * on)
		_r(n, MonsterShapes.O_B2 + i, sin(a) * 0.25 * on, 0, -sg * maxf(0.0, -cos(a)) * 0.5 * on)
	n._eyes(MonsterShapes.O_EYES)

## On its knuckles like an ape: a fist and the foot across from it move together, the weight falls with every fist.
static func _golem(n: Beast, dt: float, see: Variant) -> void:
	var on := clampf(n.go / 0.4, 0.0, 1.0)
	n._look_at(dt, see, 1.0 - on)
	var was := n.phase
	n.phase = fposmod(n.phase + dt * n.go / (n.sh.info.leg * 2.7), 1.0)
	var p := n.phase * TAU
	var w := smoothstep(0.0, 1.0, n.wind)
	var slam := w if n.act == "slam" else 0.0
	var down := n.blow if n.act == "slam" else 0.0
	var breath := sin(n.time * 1.1 + n.id)
	var drop := absf(sin(p)) * 0.06 * on
	n.skel.set_bone_pose_position(0, n.sh.rest[0] + Vector3(sin(p) * 0.05 * on, drop - 0.03 * on - 0.12 * down, 0))
	_r(n, MonsterShapes.RK_HIP, 0.04 * on - 0.12 * slam, sin(p) * 0.08 * on, sin(p) * 0.05 * on)
	_r(n, MonsterShapes.RK_CHEST, 0.02 * breath - 0.5 * slam + 0.55 * down + 0.08 * (w - slam), -sin(p) * 0.16 * on, -sin(p) * 0.05 * on)
	_r(n, MonsterShapes.RK_HEAD, -0.02 * breath - n._gaze.y * 0.5 + 0.25 * slam - 0.35 * down - 0.1 * w, n._gaze.x * 0.7 + sin(p) * 0.1 * on)
	_r(n, MonsterShapes.RK_JAW, 0.5 * maxf(n.jaw, maxf(slam, down)) + 0.03 * maxf(0.0, breath))
	n.skel.set_bone_pose_position(MonsterShapes.RK_SHARD, n.sh.rest[MonsterShapes.RK_SHARD] - n.sh.rest[MonsterShapes.RK_CHEST] + Vector3(0, 0.05 * sin(n.time * 1.4 + n.id) + 0.12 * w - 0.1 * down, 0))
	_r(n, MonsterShapes.RK_SHARD, 0.06 * sin(n.time * 0.9), 0.1 * sin(n.time * 0.6 + n.id) + sin(n.time * 40.0) * 0.03 * w)
	for i in 2:
		var sg := 1.0 - 2.0 * i
		var q := p + i * PI
		var up := maxf(0.0, cos(q)) * on
		_r(n, MonsterShapes.RK_ARM + i, (-sin(q) * 0.34 - 0.1 * up) * on - 2.3 * slam - 0.5 * down, 0, sg * (0.03 * breath + 0.12 * up + 0.25 * slam))
		_r(n, MonsterShapes.RK_FORE + i, -0.55 * up - 0.6 * slam + 0.2 * down)
		_r(n, MonsterShapes.RK_LEG + i, (sin(q) * 0.5 - 0.15 * maxf(0.0, -cos(q))) * on)
		_r(n, MonsterShapes.RK_SHIN + i, 0.6 * maxf(0.0, -cos(q)) * on)
		if on > 0.5 and n._beat(was, 0.25 + i * 0.5): n._step(n.sh.rest[MonsterShapes.RK_FORE + i].x, 0.4, 0.8)
	n._eyes(MonsterShapes.RK_EYES)

static func _bat(n: Beast, dt: float, see: Variant, climb: float) -> void:
	n._look_at(dt, see, 1.0)
	var dive := n.wind if n.act != "lunge" or n.blow < 0.01 else 0.0
	n.phase += dt * (9.0 + 4.0 * clampf(n.go / 4.0, 0.0, 1.0)) * (1.0 - 0.8 * n.rush)
	var a := sin(n.phase) * 0.8 * (1.0 - n.rush) + 0.2 - 0.5 * n.rush + 0.5 * dive
	var b := sin(n.phase - 1.0) * 0.8 * (1.0 - n.rush) - 0.4 * n.rush
	n.skel.set_bone_pose_position(0, n.sh.rest[0] + Vector3(0, -sin(n.phase) * 0.07, 0))
	_r(n, MonsterShapes.A_BODY, 0.1 + 0.6 * n.rush - 0.5 * dive - climb * 0.5, 0, -clampf(n.turn * 0.3, -0.6, 0.6))
	for i in 2:
		var sg := 1.0 - 2.0 * i
		_r(n, MonsterShapes.A_WING + i, 0, sg * 0.35 * n.rush, sg * a)
		_r(n, MonsterShapes.A_TIP + i, 0, sg * 0.5 * n.rush, sg * b)
		_r(n, MonsterShapes.A_LEG + i, 0.9 - 1.4 * n.rush + 0.1 * sin(n.phase))
	_r(n, MonsterShapes.A_HEAD, -0.1 - 0.5 * n.rush + 0.4 * dive, n._gaze.x * 0.5)
	_r(n, MonsterShapes.A_JAW, 0.7 * maxf(n.jaw, dive), 0)
	_r(n, MonsterShapes.A_TAIL, sin(n.phase - 1.6) * 0.2, sin(n.time * 1.3) * 0.2)
	n._eyes(MonsterShapes.A_EYES)

static func _leviathan(n: Beast, dt: float, climb: float) -> void:
	n.phase += dt * (0.9 + n.go * 0.42)
	var p := n.phase
	var amp := 0.6 + 0.4 * clampf(n.go / 4.0, 0.0, 1.0)
	var bend := clampf(n.turn * 0.45, -0.35, 0.35)
	_r(n, MonsterShapes.L_MID, -climb + sin(p) * 0.05 * amp, 0, -clampf(n.turn * 0.35, -0.3, 0.3))
	_r(n, MonsterShapes.L_HEAD, -sin(p + 0.7) * 0.07 * amp - 0.16 * n.jaw, bend)
	_r(n, MonsterShapes.L_JAW, 0.5 * n.jaw + 0.05 + 0.03 * sin(n.time * 0.7), 0)
	_r(n, MonsterShapes.L_B1, sin(p - 0.8) * 0.12 * amp, -bend * 0.8)
	_r(n, MonsterShapes.L_B2, sin(p - 1.5) * 0.2 * amp, -bend * 0.9)
	_r(n, MonsterShapes.L_B3, sin(p - 2.2) * 0.32 * amp, -bend)
	for i in 2:
		var sg := 1.0 - 2.0 * i
		_r(n, MonsterShapes.L_FIN + i, sin(p * 0.8) * 0.12, sg * 0.1 * sin(p * 0.8 - 0.6), sg * (sin(p * 0.8) * 0.3 - 0.05))
		_r(n, MonsterShapes.L_FIN2 + i, 0, 0, sg * (sin(p * 0.8 - 1.2) * 0.3))
		_r(n, MonsterShapes.L_TIP + i, 0, sg * 0.12 * sin(p * 0.8 - 1.0), sg * (sin(p * 0.8 - 0.9) * 0.42)) # the hand follows the arm late
	n._blink_side(MonsterShapes.L_EYES)

static func _kraken(n: Beast, dt: float) -> void:
	n.phase += dt * (1.0 + n.go * 0.35)
	var w := smoothstep(0.0, 1.0, n.wind)
	var c := pow(maxf(0.0, sin(n.phase)), 1.4) * (1.0 - w)
	_r(n, MonsterShapes.U_BODY, clampf(n.go * 0.09, 0.0, 0.4), 0, sin(n.time * 0.5) * 0.05)
	n.skel.set_bone_pose_position(0, n.sh.rest[0] + Vector3(0, sin(n.phase - 0.8) * 0.035 * float(n.sh.info.size), 0))
	n.skel.set_bone_pose_scale(MonsterShapes.U_TOP, Vector3(1.0 - 0.08 * c + 0.06 * w, 1.0 + 0.1 * c, 1.0 - 0.08 * c + 0.06 * w))
	_r(n, MonsterShapes.U_TOP, 0.06 * sin(n.time * 0.7 + n.id) - 0.15 * clampf(n.go * 0.3, 0.0, 1.0), 0)
	for i in MonsterShapes.ARMS:
		var a := TAU * (i + 0.5) / MonsterShapes.ARMS
		var axis := Vector3(cos(a), 0, -sin(a)) # turning around it lifts the arm outwards
		var wave := sin(n.time * 1.1 + i * 1.7 + n.id)
		var lift := -0.35 * c + 0.12 * wave + 0.75 * w * (1.0 if i % 2 else 0.6) - 0.9 * n.blow * (1.0 if n.blow > 0.5 else 0.5)
		var knees: int = n.sh.info.knees
		for j in knees:
			var q: float = lift * [0.6, 0.66, 0.7, 0.8][j] + 0.15 * sin(n.time * 1.1 + i * 1.7 - j * 0.9) * (1.0 + 0.4 * j)
			n.skel.set_bone_pose_rotation(MonsterShapes.U_FIRST + i * knees + j, Quaternion(axis, -q) * Quaternion(Vector3.UP, 0.1 * sin(n.time * 0.8 + i + j) + 0.5 * n.blow * sin(n.blow * PI)))
	n._blink_side(MonsterShapes.U_EYES)

static func _serpent(n: Beast, dt: float, climb: float) -> void:
	n.phase += dt * (1.1 + n.go * 0.55) / sqrt(maxf(0.25, float(n.sh.info.fast) / 14.0))
	var p := n.phase
	var bend := clampf(n.turn * 0.22, -0.3, 0.3)
	var w := smoothstep(0.0, 1.0, n.wind)
	var g := func(o: float) -> float: return sin(p - o)
	_r(n, MonsterShapes.V_MID, -climb * 0.7, g.call(0.0) * 0.1, -clampf(n.turn * 0.2, -0.3, 0.3))
	for i in 3: _r(n, MonsterShapes.V_N1 + i, sin(n.time * 0.6 - i) * 0.04 + 0.12 * w * (1.0 if i == 0 else -0.6), g.call(-0.7 * (i + 1)) * -0.2 * (1.0 - 0.5 * w) + bend + (0.45 if i < 2 else -0.8) * w * (1.0 if n.id % 2 else -1.0))
	_r(n, MonsterShapes.V_HEAD, -0.2 * n.jaw, g.call(-2.6) * -0.16 + bend)
	_r(n, MonsterShapes.V_JAW, 0.62 * n.jaw + 0.04, 0)
	for i in 5: _r(n, MonsterShapes.V_B1 + i, sin(p * 0.5 - i) * 0.05, g.call(0.75 * (i + 1)) * (0.24 + 0.04 * i) - bend)
	var fan := clampf(maxf(w, n.jaw), 0.0, 1.0) # folded along the neck, it opens before a strike and trembles
	for i in 2:
		var sg := 1.0 - 2.0 * i
		_r(n, MonsterShapes.V_FAN + i, 0, sg * (0.62 - 0.95 * fan + 0.05 * sin(n.time * 1.4) + 0.06 * fan * sin(n.time * 31.0)), 0)
	n._blink_side(MonsterShapes.V_EYES)

## Targets of a training ground: they jump up out of the floor and shake when they are hit. n.phase is their age here.
static func _dummy(n: Beast, dt: float) -> void:
	n.phase += dt
	var k := clampf(n.phase / 0.28, 0.0, 1.0)
	n.skel.scale.y *= maxf(0.03, 1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0)) # a little too high first
	if n.flash > 0.0 and absf(n._gaze.x) < 0.05: n._pull.x = -5.0
	var q := Beast.spring(Vector2(n._gaze.x, n._pull.x), 0.0, 17.0, 0.14, dt)
	n._gaze.x = q.x
	n._pull.x = q.y
	_r(n, DummyShapes.BODY, q.x + (0.12 * n.wind if n.sh.info.wear == "turret" else 0.0), 0.0, q.x * 0.35)
