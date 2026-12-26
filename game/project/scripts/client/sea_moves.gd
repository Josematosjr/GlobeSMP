class_name SeaMoves
extends RefCounted
## How the animals of SeaShapes swim. The wave runs through the body from head to tail and grows on its way; fins and tail tips
## are springs, so they come a little late and go a little too far.

static func whale(b: Beast, dt: float, climb: float) -> void:
	var S := SeaShapes
	# a few slow strokes, then it glides
	var drive := smoothstep(-0.5, 0.35, sin(b.time * 0.33 + b.id * 1.9)) * 0.75 + 0.25
	if b.flash > 0.0: drive = 1.6
	b._flap = lerpf(b._flap, drive, 1.0 - exp(-1.2 * dt))
	var amp := b._flap
	b.phase = fposmod(b.phase + dt * (0.9 + b.go * 0.32) * (0.55 + 0.45 * amp), TAU)
	var p := b.phase + 0.25 * sin(b.phase) # down quicker than up
	var bend := clampf(b.turn * 0.35, -0.5, 0.5)
	var roll := -clampf(b.turn * 0.5, -0.6, 0.6) + b._drift(0.11, 4.0) * 0.12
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
	# arms: they steer (the inner one goes down), scull slowly, and sweep back in every strong stroke
	for i in 2:
		var sg := 1.0 - 2.0 * i
		var steer := clampf(b.turn * sg * 0.6, -0.45, 0.45)
		var beat := sin(p * 1.0 + 0.4 * i) * 0.16 + sin(b.time * 0.5 + i) * 0.05
		b._rot(S.FIN + i, 0.12 * cos(p) + climb * 0.3, sg * (0.12 * amp * sin(p - 0.5) + 0.08), sg * (beat + steer - 0.04))
		b._rot(S.FIN2 + i, 0.0, sg * 0.10 * sin(p - 1.0), sg * (sin(p - 1.1 + 0.4 * i) * 0.24 + steer * 0.5))
	b._blink_side(S.EYES)
