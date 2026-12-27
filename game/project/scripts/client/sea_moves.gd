class_name SeaMoves
extends RefCounted
## How the animals of SeaShapes swim. The wave runs through the body from head to tail and grows on its way; fins and tail tips
## are springs, so they come a little late and go a little too far.

static func whale(b: Beast, dt: float, climb: float) -> void:
	var S := SeaShapes
	# a few slow strokes, then it glides
	var sky: bool = b.sh.info.has("sky") # its back is ground for people, so only what is behind and in front of it moves
	if sky: dt *= 0.42
	var drive := smoothstep(-0.5, 0.35, sin(b.time * 0.33 + b.id * 1.9)) * 0.75 + 0.25
	if b.flash > 0.0: drive = 1.6
	b._flap = lerpf(b._flap, drive, 1.0 - exp(-1.2 * dt))
	var amp := b._flap
	b.phase = fposmod(b.phase + dt * (0.9 + b.go * 0.32) * (0.55 + 0.45 * amp), TAU)
	var p := b.phase + 0.25 * sin(b.phase) # down quicker than up
	var bend := clampf(b.turn * 0.35, -0.5, 0.5)
	var roll := -clampf(b.turn * 0.5, -0.6, 0.6) + b._drift(0.11, 4.0) * 0.12
	if not sky:
		b.skel.set_bone_pose_position(0, b.sh.rest[0] + Vector3(0, -sin(p + 0.6) * 0.22 * amp, 0))
		b._rot(S.MID, -climb + sin(p + 0.7) * 0.045 * amp, 0, roll)
	b._look_at(dt, null, 0.6)
	b._rot(S.HEAD, -sin(p + 0.9) * 0.05 * amp - b._gaze.y * 0.12, bend * 0.45 + b._gaze.x * 0.07)
	b._rot(S.B1, sin(p - 0.2) * 0.10 * amp, -bend * 0.4)
	b._rot(S.B2, sin(p - 0.9) * 0.17 * amp, -bend * 0.5)
	b._rot(S.STEM, sin(p - 1.6) * 0.26 * amp, -bend * 0.5)
	b._rot(S.FLUKE, sin(p - 2.5) * 0.46 * amp, -bend * 0.2)
	b._flop = Beast.spring(b._flop, -cos(p - 1.7) * 0.34 * amp, 5.0, 0.35, dt) # the tips are left behind
	b._rot(S.TIP, 0, 0, b._flop.x)
	b._rot(S.TIPL, 0, 0, -b._flop.x)
	# mouth: now and then it takes a big gulp and the throat fills
	var gulp := smoothstep(0.72, 0.95, b._drift(0.17, 8.0))
	b._eat = lerpf(b._eat, gulp, 1.0 - exp(-1.6 * dt))
	b._rot(S.JAW, b._eat * 0.3 + 0.012 * sin(b.time * 0.7))
	b.skel.set_bone_pose_scale(S.JAW, Vector3(1.0 + b._eat * 0.09, 1.0 + b._eat * 0.16, 1.0))
	var reach: float = b.sh.info.get("reach", 1.0)
	# arms: they steer (the inner one goes down), scull slowly, and sweep back in every strong stroke
	for i in 2:
		var sg := 1.0 - 2.0 * i
		var steer := clampf(b.turn * sg * 0.6, -0.45, 0.45)
		var beat := sin(p * 1.0 + 0.4 * i) * 0.16 + sin(b.time * 0.5 + i) * 0.05
		if sky:
			beat = beat * 1.5 + 0.12
			b.skel.set_bone_pose_scale(S.FIN + i, Vector3(reach, 1.1, reach * 0.94))
		b._rot(S.FIN + i, 0.12 * cos(p) + climb * 0.3, sg * (0.12 * amp * sin(p - 0.5) + 0.08), sg * (beat + steer - 0.04))
		b._rot(S.FIN2 + i, 0.0, sg * 0.10 * sin(p - 1.0), sg * (sin(p - 1.1 + 0.4 * i) * 0.24 + steer * 0.5))
	b._blink_side(S.EYES)

## Dolphins (up and down) and sharks (side to side): bursts of quick strokes, then they coast. In a turn they lean like a plane.
static func swim(b: Beast, dt: float, climb: float) -> void:
	var S := SeaShapes
	var side: bool = b.sh.info.side
	var long: float = b.sh.info.fast
	var drive := 0.35 + 0.65 * smoothstep(-0.55, 0.2, b._drift(0.5, 2.0))
	if b.flash > 0.0: drive = 1.8
	b._flap = lerpf(b._flap, drive * clampf(0.6 + b.go * 0.25, 0.6, 1.2), 1.0 - exp(-3.0 * dt))
	var amp := b._flap
	b.phase = fposmod(b.phase + dt * (2.6 + b.go * 2.4) / sqrt(maxf(long, 0.5)) * (0.5 + 0.5 * amp), TAU)
	var p := b.phase + 0.22 * sin(b.phase * (2.0 if side else 1.0))
	var bend := clampf(b.turn * 0.3, -0.55, 0.55)
	var roll := -clampf(b.turn * 0.45, -0.8, 0.8)
	# a dolphin likes to spin around itself now and then
	if not side:
		if b._rest_wait > -1.0: b._rest_wait -= dt
		else: b._rest_wait = 9.0 + Coat.h(int(b.time * 7.0), b.id, 8) * 16.0
		if b._rest_wait < 0.0 and b.go > 0.8: roll += smoothstep(0.0, 1.0, -b._rest_wait) * TAU
	var wave := func(late: float, much: float) -> float: return sin(p - late) * much * amp
	var j := [wave.call(-0.8, 0.05 if side else 0.07), wave.call(-0.9, -0.10 if side else -0.08), wave.call(0.1, 0.13), wave.call(0.8, 0.22), wave.call(1.5, 0.30), wave.call(2.3, 0.48)]
	b.skel.set_bone_pose_position(0, b.sh.rest[0] + (Vector3(sin(p) * 0.012, 0, 0) if side else Vector3(0, -sin(p + 0.5) * 0.045 * amp, 0)) * long)
	b._look_at(dt, null, 0.5)
	if side:
		b._rot(S.MID, -climb, j[0], roll)
		b._rot(S.HEAD, -b._gaze.y * 0.2, j[1] + bend * 0.7 + b._gaze.x * 0.12)
		b._rot(S.B1, 0, j[2] - bend * 0.5)
		b._rot(S.B2, 0, j[3] - bend * 0.6)
		b._rot(S.STEM, 0, j[4] - bend * 0.6)
		b._rot(S.FLUKE, 0, j[5] - bend * 0.4)
		b._flop = Beast.spring(b._flop, -cos(p - 1.6) * 0.42 * amp, 11.0, 0.4, dt)
		b._rot(S.TIP, 0, b._flop.x)
		b._rot(S.TIPL, 0, b._flop.x * 0.7)
	else:
		b._rot(S.MID, -climb + j[0], 0, roll)
		b._rot(S.HEAD, j[1] - b._gaze.y * 0.2, bend * 0.7 + b._gaze.x * 0.15)
		b._rot(S.B1, j[2], -bend * 0.5)
		b._rot(S.B2, j[3], -bend * 0.6)
		b._rot(S.STEM, j[4], -bend * 0.5)
		b._rot(S.FLUKE, j[5], -bend * 0.2)
		b._flop = Beast.spring(b._flop, -cos(p - 1.6) * 0.45 * amp, 11.0, 0.4, dt)
		b._rot(S.TIP, 0, 0, b._flop.x)
		b._rot(S.TIPL, 0, 0, -b._flop.x)
	# the mouth: a shark breathes with it open a little, a dolphin chatters
	var talk := maxf(0.0, b._drift(0.35, 5.0) - 0.45) * 1.8 if not side else 0.0
	b._rot(S.JAW, (0.07 + 0.05 * sin(b.time * 1.3)) if side else talk * (0.16 + 0.14 * sin(b.time * 17.0)))
	for i in 2:
		var sg := 1.0 - 2.0 * i
		var steer := clampf(b.turn * sg * 0.45, -0.5, 0.5)
		b._rot(S.FIN + i, climb * 0.5 + 0.08 * sin(b.time * 0.9 + i), 0.05 * sg * amp, sg * (steer + 0.10 * sin(p * 0.5 if side else p) * amp - 0.05))
		b._rot(S.FIN2 + i, 0, 0, sg * (steer * 0.5 + 0.14 * sin((p * 0.5 if side else p) - 0.9) * amp - 0.06))
	b._eyes(S.EYES)

## Rays: the beat starts at the shoulder and runs out to the tips; sometimes they hold the wings up and glide.
static func ray(b: Beast, dt: float, climb: float) -> void:
	var S := SeaShapes
	var drive := 0.25 + 0.75 * smoothstep(-0.6, 0.1, sin(b.time * 0.41 + b.id * 2.3))
	b._flap = lerpf(b._flap, 1.5 if b.flash > 0.0 else drive, 1.0 - exp(-1.8 * dt))
	var amp := b._flap
	b.phase = fposmod(b.phase + dt * (1.35 + b.go * 0.7) * (0.55 + 0.45 * amp), TAU)
	var p := b.phase + 0.3 * sin(b.phase)
	var lift := (1.0 - amp) * 0.16
	b._rot(S.R_BODY, -climb - cos(p) * 0.05 * amp, 0, -clampf(b.turn * 0.4, -0.75, 0.75))
	b.skel.set_bone_pose_position(0, b.sh.rest[0] + Vector3(0, -sin(p) * 0.09 * amp, 0))
	for i in 2:
		var sg := 1.0 - 2.0 * i
		b._rot(S.R_WING + i, 0.0, 0.0, sg * (sin(p) * 0.36 * amp + lift + 0.03))
		b._rot(S.R_MID + i, -cos(p - 0.7) * 0.10 * amp, 0.0, sg * (sin(p - 0.75) * 0.42 * amp + lift * 0.6))
		b._rot(S.R_TIP + i, -cos(p - 1.5) * 0.16 * amp, 0.0, sg * (sin(p - 1.5) * 0.55 * amp + lift + 0.08))
		b._rot(S.R_HORN + i, 0.12 * sin(b.time * 0.8 + i), sg * (0.1 + 0.16 * sin(b.time * 0.6 + b.id)), sg * 0.2 * sin(b.time * 0.6 + b.id))
	b._flop = Beast.spring(b._flop, -b.turn * 0.35 + sin(b.time * 0.9) * 0.1, 6.0, 0.4, dt)
	b._rot(S.R_TAIL, sin(p - 1.0) * 0.10 * amp, b._flop.x)
	b._rot(S.R_TAIL2, sin(p - 1.9) * 0.16 * amp, b._flop.x * 1.4 + sin(b.time * 0.9 - 1.0) * 0.12)
	b._eyes(S.R_EYES)
