class_name SkyMoves
## How the bodies of SkyShapes move, see MonsterMoves.

## Shard wyrms: the legs run in waves from back to front, the front sways over them like a snake, and it strikes down from above.
static func wyrm(n: Beast, dt: float, see: Variant) -> void:
	var S := SkyShapes
	var on := clampf(n.go / 0.5, 0.0, 1.0)
	var fast := smoothstep(2.4, 4.0, n.go)
	n._look_at(dt, see, 1.0)
	n.phase = fposmod(n.phase + dt * n.go / (n.sh.info.leg * 2.4), 1.0)
	var p := n.phase * TAU
	var w := smoothstep(0.0, 1.0, n.wind)
	var hit := n.blow
	var breath := sin(n.time * 1.5 + n.id)
	var bend := clampf(n.turn * 0.2, -0.35, 0.35)
	var lean := 0.5 * on + 0.25 * fast + 1.0 * n.rush # on its way the front comes down
	n.skel.set_bone_pose_position(0, n.sh.rest[0] + Vector3(0, sin(p * 2.0) * 0.02 * on + breath * 0.012 - 0.05 * lean, 0))
	n._rot(S.Y_MID, 0, sin(p) * 0.07 * on, 0)
	n._flop = Beast.spring(n._flop, -n.turn * 0.3 + sin(n.time * 0.9) * 0.12, 6.0, 0.45, dt)
	n._rot(S.Y_N1, 0.16 * lean + 0.05 * breath - 0.14 * w + 0.35 * hit, sin(p - 0.7) * 0.1 * on + bend + sin(n.time * 0.8 + n.id) * 0.1 * (1.0 - on))
	n._rot(S.Y_N2, 0.2 * lean - 0.05 * breath - 0.3 * w + 0.5 * hit, sin(n.time * 0.8 + n.id - 0.7) * 0.14 * (1.0 - on) + bend * 0.6 + n._gaze.x * 0.2)
	n._rot(S.Y_N3, 0.05 * lean + 0.03 * breath - 0.25 * w + 0.3 * hit, sin(n.time * 0.8 + n.id - 1.4) * 0.16 * (1.0 - on) + n._gaze.x * 0.25)
	n._rot(S.Y_HEAD, -0.34 * lean + 0.6 * w - 0.9 * hit - n._gaze.y * 0.5, n._gaze.x * 0.35, sin(n.time * 0.7 + n.id) * 0.08)
	n._rot(S.Y_JAW, 0.55 * n.jaw + 0.05 + 0.05 * maxf(0.0, sin(n.time * 5.0)) * (1.0 - on))
	for i in 4: n._rot(S.Y_B1 + i, sin(n.time * 1.1 - i * 0.8) * 0.03 + (0.2 * breath * 0.3 - 0.35 * w if i == 3 else 0.0), sin(p - 0.8 * (i + 1)) * (0.12 + 0.03 * i) * on - bend * 0.7 + n._flop.x * 0.3 * i / 3.0)
	for l in 2: n._rot(S.Y_MAND + l, 0, (1.0 - 2.0 * l) * (0.12 * maxf(0.0, sin(n.time * 4.3 + n.id)) + 0.55 * w - 0.35 * hit))
	for i in SkyShapes.WYRM_LEGS: for l in 2:
		var q := p * 2.0 + i * 1.05 + l * PI
		var sg := 1.0 - 2.0 * l
		var lift := 0.35 * w if i == 0 else 0.0
		n._rot(S.Y_LEG + i * 2 + l, 0, sin(q) * 0.34 * on, sg * (maxf(0.0, cos(q)) * 0.34 * on + lift + 0.02 * sin(n.time * 1.7 + i)))
	n._blink_side(S.Y_EYES)

## Storm serpents: slow heavy beats of the wings, and a wave that runs from the neck to the end of the tail.
static func drake(n: Beast, dt: float, see: Variant, climb: float) -> void:
	var S := SkyShapes
	n._look_at(dt, see, 1.0)
	var glide := smoothstep(0.1, 0.7, n._drift(0.45, 3.0)) * clampf(n.go / 2.0, 0.0, 1.0)
	n._flap = lerpf(n._flap, (1.0 - 0.8 * glide) * (1.0 - 0.7 * n.rush), 1.0 - exp(-3.0 * dt))
	n.phase = fposmod(n.phase + dt * (3.6 + 1.6 * clampf(n.go / 4.0, 0.0, 1.0)) * (0.5 + 0.5 * n._flap), TAU)
	var p := n.phase + 0.35 * sin(n.phase) # down quicker than up
	var amp := n._flap
	var w := smoothstep(0.0, 1.0, n.wind)
	var hit := n.blow
	var bend := clampf(n.turn * 0.22, -0.35, 0.35)
	n.skel.set_bone_pose_position(0, n.sh.rest[0] + Vector3(0, -sin(p) * 0.03 * float(n.sh.info.fast) * amp, 0))
	n._rot(S.D_MID, -climb * 0.6 + 0.05 * sin(p - 0.4) * amp - 0.35 * w + 0.35 * n.rush, 0, -clampf(n.turn * 0.35, -0.6, 0.6))
	n._rot(S.D_N1, 0.1 * sin(p + 0.6) * amp - 0.25 * w + 0.3 * hit, bend + n._gaze.x * 0.2)
	n._rot(S.D_N2, 0.1 * sin(p + 1.2) * amp - 0.2 * w + 0.35 * hit, bend + n._gaze.x * 0.25)
	n._rot(S.D_HEAD, -0.12 * sin(p + 0.9) * amp + 0.6 * w - 0.5 * hit - 0.25 * n.rush - n._gaze.y * 0.4, bend + n._gaze.x * 0.3, sin(n.time * 0.6 + n.id) * 0.07)
	n._rot(S.D_JAW, 0.7 * n.jaw + 0.05 + 0.04 * sin(n.time * 2.1))
	for i in 4: n._rot(S.D_B1 + i, sin(p * 1.0 - 0.75 * (i + 1)) * (0.13 + 0.05 * i) + 0.12 * w, sin(n.time * 1.3 - 0.8 * i + n.id) * (0.1 + 0.05 * i) - bend * 0.8)
	n._flop = Beast.spring(n._flop, sin(p - 0.9) * 0.55 * amp, 9.0, 0.45, dt)
	for i in 2:
		var sg := 1.0 - 2.0 * i
		n._rot(S.D_WING + i, 0.12 * cos(p) * amp, sg * (0.55 * n.rush - 0.1 * w), sg * (sin(p) * 0.62 * amp + 0.12 + 0.12 * glide + 0.45 * w))
		n._rot(S.D_TIP + i, 0, sg * 0.5 * n.rush, sg * (n._flop.x - 0.1 - 0.3 * maxf(0.0, -cos(p)) * amp))
	n._blink_side(S.D_EYES)
