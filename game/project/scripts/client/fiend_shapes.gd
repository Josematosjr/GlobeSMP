class_name FiendShapes
extends RefCounted
## Enemies on land and in the air that are no animal and no person: shades, crawlers, scorpions, crocodiles and screechers, in the
## words of BeastShapes. Each has joints where a living thing has them, plates that lie over each other with light in the gaps, and
## something loose that moves late: a torn cloak, shards in the air, feelers. MonsterMoves moves them. At most 700 triangles.
## a.p[0] main colour, a.p[1] second, a.p[2] what glows, a.p[3] teeth, horns and claws.

const TW := BeastShapes.TW
const TALL := {"up": Vector3.BACK} ## for what stands: a row's width goes along x and its height along z
const TALL2 := {"up": Vector3.BACK, "twin": 1}
const OPEN := {"up": Vector3.BACK, "caps": "none"}
const END := {"caps": "end"}
const END2 := {"caps": "end", "twin": 1}

static func _eye(a: MonsterShapes, x: float, y: float, z: float, n: Vector3, up: Vector3, w: float, h: float, bone: int, st := {}) -> void:
	for sg in [1.0, -1.0]: a.s.plate({"c": a.p[2], "fine": 2.0}.merged(a.lit()).merged(st, true), a.v(sg * x, y, z), Vector3(sg * n.x, n.y, n.z), Vector3(sg * up.x, up.y, up.z), w * a.px, h * a.px, bone, 0)

# ------------------------------------------------------------------ all shadow: a stalker on bent legs, or a caster that hangs in the air
static func shade(a: MonsterShapes, robe: bool) -> void:
	var HIP := MonsterShapes.H_HIP; var CHEST := MonsterShapes.H_CHEST; var HEAD := MonsterShapes.H_HEAD
	var CLOAK := MonsterShapes.H_CLOAK; var CLOAK2 := MonsterShapes.H_CLOAK2
	var ARM := MonsterShapes.H_ARM; var HAND := MonsterShapes.H_HAND
	a.plan = "shade"
	a.s.first_twin = ARM
	a._scale(43.0)
	a.bones([[Vector3(0, 15.5, 0), -1], [Vector3(0, 18, 0), HIP], [Vector3(0, 30, 0.6), CHEST], [Vector3(0, 34, 5.6), HEAD], [Vector3(0, 29, -3.4), CHEST], [Vector3(0, 16, -6.0), CLOAK], [Vector3(0, 27, 0), CHEST]])
	a.pair(Vector3(6.4, 28.4, 0.0), CHEST)
	a.pair(Vector3(8.8, 20.6, -0.6), ARM, 1)
	a.pair(Vector3(2.7, 15.0, 0), HIP)
	a.pair(Vector3(3.2, 9.0, 2.2), MonsterShapes.H_LEG, 1)
	a.pair(Vector3(3.0, 3.2, -1.8), MonsterShapes.H_SHIN, 1)
	a.info = {"leg": 15.0 * a.px, "size": a.k.size[1], "robe": robe}
	var skin := a.coat(a.p[0], {"tone": 0.07})
	var dark := a.coat(a.p[1], {"tone": 0.05})
	var deep := a.flat(a.p[1].darkened(0.3))
	var rag := a.flat(a.p[1], {"tip": a.p[1].darkened(0.45), "tip0": 0.3})
	var horn := a.flat(a.p[3])
	# a thin waist, a broad chest that leans forward, a high back
	a.taper(skin, [[0, 13.4, 0, 5.2, 4.2, HIP], [0, 17.4, 0, 4.6, 3.6, HIP, CHEST, 0.3], [0, 21.0, 0.4, 5.6, 4.4, CHEST], [0, 25.4, 0.8, 10.4, 6.8, CHEST], [0, 29.0, -0.4, 11.6, 6.6, CHEST], [0, 31.4, -1.8, 6.4, 4.4, CHEST]], TALL)
	# a cloak in torn strips, the middle one with a joint
	a.taper(rag, [[0, 30.6, -3.6, 9.4, 1.2, CLOAK], [0, 23.0, -5.2, 10.0, 0.9, CLOAK], [0, 15.4, -6.2, 7.6, 0.8, CLOAK2, CLOAK, 0.5], [0, 5.0, -7.4, 1.6, 0.4, CLOAK2]], OPEN)
	a.detail(func() -> void: a.taper(rag, [[5.0, 29.6, -3.0, 4.0, 1.0, CLOAK], [6.8, 19.6, -5.0, 3.6, 0.8, CLOAK], [7.4, 9.0, -6.6, 0.8, 0.4, CLOAK2, CLOAK, 0.5]], OPEN.merged({"twin": 1})))
	if robe:
		_caster(a, skin, dark, deep, rag, horn)
		return
	# the light inside shows between the ribs
	a.b(a.gem(0.75), 0, 21.4, 3.0, 4.6, 7.0, 1.4, CHEST)
	a.detail(func() -> void: for q in [[21.8, 2.5, 3.4], [24.0, 3.1, 4.2], [26.2, 3.4, 4.4]]: a.b(dark, q[1], q[0], q[2] - 0.2, 4.4, 1.2, 1.6, CHEST, {"twin": 1, "turn": Vector3(0, 0.3, 0.32)}))
	# spikes that grow out of the shoulders
	a.taper(dark, [[4.6, 28.2, -0.4, 5.0, 5.0, CHEST], [8.6, 30.2, -0.8, 4.2, 3.8, CHEST], [11.8, 35.0, -2.6, 0.5, 0.5, CHEST]], END2)
	# a long narrow skull with a crest like a pair of blades
	a.taper(deep, [[0, 29.4, 0.2, 3.4, 3.4, CHEST], [0, 33.4, 2.2, 3.4, 3.4, HEAD]], {"caps": "none"})
	a.taper(skin, [[0, 36.0, -4.4, 2.6, 2.4, HEAD], [0, 35.8, -0.4, 6.4, 6.2, HEAD], [0, 34.4, 4.8, 6.0, 5.8, HEAD], [0, 32.4, 8.8, 3.0, 3.0, HEAD]])
	a.taper(dark, [[2.0, 37.4, 4.4, 1.6, 1.8, HEAD], [2.8, 39.8, -1.4, 1.6, 2.2, HEAD], [3.8, 42.6, -8.4, 0.3, 0.4, HEAD]], END2)
	a.detail(func() -> void: a.b(deep, 0, 30.4, 6.0, 3.6, 1.4, 4.4, HEAD, {"turn": Vector3(0.42, 0, 0)}))
	_eye(a, 2.56, 34.6, 6.4, Vector3(0.8, 0.2, 0.55), Vector3(-0.1, 1, -0.35), 4.2, 1.7, MonsterShapes.H_EYES)
	# long arms: thin above, heavy below, three claws
	a.taper(skin, [[7.0, 28.8, 0.0, 3.4, 3.6, ARM], [8.8, 20.2, -0.6, 2.4, 2.6, ARM]], TALL2)
	a.taper(dark, [[8.8, 21.4, -0.8, 2.4, 2.6, HAND], [9.6, 16.4, 0.6, 4.2, 4.4, HAND], [9.8, 11.4, 2.0, 3.0, 3.4, HAND]], TALL2)
	a.detail(func() -> void: a.b(a.gem(0.75), 9.7, 12.6, 1.8, 3.7, 1.0, 4.0, HAND, {"twin": 1, "turn": Vector3(-0.28, 0, 0)}))
	a.detail(func() -> void: for q in [[8.8, 3.2], [10.6, 3.0], [9.8, 0.6]]: a.taper(a.glow(a.p[2].darkened(0.1), 0.6), [[q[0], 12.0, q[1], 1.2, 1.2, HAND], [q[0] * 1.02, 4.6, q[1] + 2.4, 0.2, 0.2, HAND]], END2.merged(TALL)))
	# legs that bend twice, like a cat's
	a.taper(skin, [[2.7, 15.6, 0.0, 4.2, 4.6, MonsterShapes.H_LEG], [3.2, 8.4, 2.4, 2.8, 3.0, MonsterShapes.H_LEG]], TALL2)
	a.taper(dark, [[3.2, 10.0, 2.6, 3.0, 2.6, MonsterShapes.H_SHIN], [3.0, 2.8, -2.0, 1.9, 2.0, MonsterShapes.H_SHIN]], TALL2)
	a.taper(dark, [[3.0, 2.2, -2.8, 2.2, 3.0, MonsterShapes.H_FOOT], [3.1, 1.0, 2.2, 3.2, 1.8, MonsterShapes.H_FOOT], [3.2, 0.5, 5.8, 1.0, 0.8, MonsterShapes.H_FOOT]], TW)
	a.detail(func() -> void: a.taper(rag, [[0, 15.8, 2.4, 3.8, 0.8, HIP], [0, 6.6, 3.6, 1.2, 0.4, HIP]], OPEN))

static func _caster(a: MonsterShapes, skin: Dictionary, dark: Dictionary, deep: Dictionary, rag: Dictionary, horn: Dictionary) -> void:
	var HIP := MonsterShapes.H_HIP; var CHEST := MonsterShapes.H_CHEST; var HEAD := MonsterShapes.H_HEAD
	var ARM := MonsterShapes.H_ARM; var HAND := MonsterShapes.H_HAND; var ORB := MonsterShapes.H_ORB
	# the robe: an inner bell, and long panels over it that end in points
	a.taper(deep, [[0, 4.0, -1.4, 10.0, 9.4, HIP], [0, 10.0, -0.6, 8.4, 7.4, HIP], [0, 17.0, 0, 5.2, 4.2, HIP]], TALL)
	a.taper(dark, [[2.3, 17.8, 2.2, 4.6, 1.2, HIP], [3.0, 9.0, 4.2, 5.0, 1.0, HIP], [3.6, 0.8, 5.6, 0.8, 0.5, HIP]], OPEN.merged({"twin": 1}))
	a.detail(func() -> void: a.taper(skin, [[3.4, 17.8, 0.0, 1.4, 4.4, HIP], [5.4, 9.0, -0.4, 1.2, 6.4, HIP], [7.6, 1.6, -1.4, 0.6, 1.2, HIP]], OPEN.merged({"twin": 1})))
	a.detail(func() -> void: a.b(a.gem(0.7), 0, 16.4, 1.6, 5.4, 1.4, 3.0, HIP))
	a.detail(func() -> void: a.taper(a.gem(0.9), [[0, 23.0, 4.0, 0.5, 0.5, CHEST], [0, 25.6, 4.4, 2.8, 1.8, CHEST], [0, 28.6, 3.8, 0.5, 0.5, CHEST]], OPEN))
	# a collar like two wings
	a.taper(dark, [[3.4, 28.6, -2.4, 7.0, 1.6, CHEST], [6.8, 36.0, -4.6, 5.4, 1.2, CHEST], [9.6, 42.0, -4.2, 0.5, 0.4, CHEST]], END2.merged(TALL))
	a.detail(func() -> void: a.taper(dark, [[4.8, 28.4, 0.0, 5.6, 6.6, CHEST], [9.4, 28.6, -0.2, 4.6, 5.4, CHEST], [11.4, 27.0, -0.4, 1.6, 3.4, CHEST]], END2))
	# a hood with nothing in it but two eyes, and horns that fork
	a.taper(skin, [[0, 37.6, -4.4, 2.8, 3.0, HEAD], [0, 36.4, -0.6, 8.2, 8.4, HEAD], [0, 35.4, 4.6, 7.6, 8.6, HEAD]])
	a.b(a.flat(a.p[1].darkened(0.62)), 0, 31.8, 4.6, 6.0, 6.6, 0.6, HEAD)
	a.detail(func() -> void: a.taper(skin, [[0, 39.8, 1.0, 5.0, 1.4, HEAD], [0, 38.6, 6.6, 1.4, 0.8, HEAD]], END))
	_eye(a, 1.6, 35.6, 4.98, Vector3.BACK, Vector3(0.3, 1, 0), 2.4, 1.7, MonsterShapes.H_EYES)
	a.taper(horn, [[3.4, 38.0, -1.4, 2.0, 2.0, HEAD], [6.8, 41.0, -2.8, 1.6, 1.6, HEAD], [7.4, 46.0, -1.0, 0.3, 0.3, HEAD]], END2)
	a.detail(func() -> void: a.taper(horn, [[6.0, 40.2, -2.4, 1.2, 1.2, HEAD], [9.8, 42.6, -4.4, 0.3, 0.3, HEAD]], END2))
	# wide sleeves, thin fingers
	a.taper(skin, [[7.0, 28.4, 0.0, 3.4, 3.6, ARM], [8.8, 20.2, -0.6, 3.6, 3.8, ARM]], TALL2)
	a.taper(dark, [[8.8, 21.4, -0.6, 3.4, 3.8, HAND], [9.4, 12.6, 0.6, 6.0, 7.4, HAND]], TALL2)
	a.detail(func() -> void: a.b(a.flat(a.p[1].darkened(0.62)), 9.4, 12.2, 0.6, 5.0, 1.0, 6.2, HAND, TW))
	a.detail(func() -> void: for q in [[8.4, 2.2], [10.4, 2.0], [9.4, -0.6]]: a.taper(horn, [[q[0], 13.0, q[1], 1.2, 1.2, HAND], [q[0], 7.4, q[1] + 1.6, 0.3, 0.3, HAND]], END2.merged(TALL)))
	# shards circle around it
	for i in 4:
		var q := Vector3(sin(i * TAU / 4.0 + 0.4) * 13.5, 25.0 + (i % 2) * 5.0, cos(i * TAU / 4.0 + 0.4) * 13.5)
		var l: float = [4.0, 2.8, 3.4, 2.6][i]
		a.taper(a.gem(1.0), [[q.x, q.y - l, q.z, 0.2, 0.2, ORB], [q.x, q.y + l * 0.2, q.z, l * 0.62, l * 0.62, ORB], [q.x, q.y + l, q.z, 0.2, 0.2, ORB]], OPEN)

# ------------------------------------------------------------------ many legs and a shell of plates
static func bug(a: MonsterShapes, stings: bool) -> void:
	var BODY := MonsterShapes.X_BODY; var HEAD := MonsterShapes.X_HEAD; var CLAW := MonsterShapes.X_CLAW; var PINCH := MonsterShapes.X_PINCH
	a.plan = "bug"
	a.s.first_twin = CLAW
	a._scale(31.0 if stings else 28.0, 0)
	var c: Color = a.p[0]
	var tail := [Vector3(0, 8.4, -11.0), Vector3(0, 13.0, -16.2), Vector3(0, 20.0, -17.4), Vector3(0, 26.0, -13.4), Vector3(0, 28.4, -6.8)]
	a.bones([[Vector3(0, 7.0, 0), -1], [Vector3(0, 7.4, 7.0), BODY], [Vector3(0, 9.6, 11.0), HEAD], [tail[0], BODY], [tail[1], MonsterShapes.X_T1], [tail[2], MonsterShapes.X_T2], [tail[3], MonsterShapes.X_T3]])
	a.pair(Vector3(4.6, 6.4, 8.0) if stings else Vector3(2.8, 5.0, 12.0), BODY if stings else HEAD)
	a.pair(Vector3(13.0, 6.8, 16.6) if stings else Vector3(1.4, 9.4, 12.4), CLAW if stings else HEAD, 1 if stings else 0)
	var hips := []
	for i in 4:
		var t: float = [-0.62, -0.18, 0.28, 0.78][i]
		var way := Vector3(cos(t), 0, -sin(t))
		var from := Vector3(4.2, 6.4, 5.6 - i * 3.7)
		hips.append([from, from + way * 6.2 + Vector3(0, 5.2, 0), from + way * 11.4])
	for q in hips: a.pair(q[0], BODY)
	for i in 4: a.pair(hips[i][1], MonsterShapes.X_L1 + i * 2, 1)
	a.info = {"leg": 7.0 * a.px, "size": a.k.size[1], "stings": stings}
	var shell := a.coat(c, {"tone": 0.05, "under": a.p[1], "low": 0.3})
	var top := a.coat(c.darkened(0.2), {"tone": 0.05})
	var step := a.coat(c.lightened(0.07), {"tone": 0.05})
	var limb := a.flat(a.p[1])
	var hard := a.flat(a.p[3])
	if stings: _scorpion(a, tail, shell, top, step, limb, hard)
	else:
		# a high back in rings, light where they part, spikes that lean back
		var body := [[0, 7.8, -14.0, 3.4, 3.0, BODY], [0, 9.2, -9.6, 11.6, 8.0, BODY], [0, 9.8, -3.0, 13.6, 9.6, BODY], [0, 9.0, 3.4, 11.6, 8.0, BODY], [0, 7.8, 8.0, 7.0, 5.4, BODY]]
		a.taper(shell, body)
		a.detail(func() -> void: for i in 3: a.plate([top, step][i % 2], body, "t", 5.0 - i * 5.8, -0.2 - i * 5.8, -0.72, 0.72, 1.9, 0.6))
		a.detail(func() -> void: for i in 2: a.plate(a.gem(0.75), body, "t", 0.2 - i * 5.8, -1.0 - i * 5.8, -0.66, 0.66, 0.9, 0.9))
		a.detail(func() -> void: for i in 2: a.plate([step, top][i % 2], body, "r", 3.0 - i * 5.8, -2.4 - i * 5.8, -0.2, 0.66, 1.4, 0.4))
		for q in [[15.4, 2.0, 4.4], [15.8, -4.0, 5.6], [14.2, -9.6, 4.0]]: a.taper(hard, [[0, q[0] - 1.6, q[1], 2.2, 2.6, BODY], [0, q[0] + q[2] - 1.0, q[1] - q[2] * 0.7, 0.3, 0.3, BODY]], END.merged(TALL))
		a.detail(func() -> void: for q in [[1.0, 3.6], [-5.0, 3.6]]: a.taper(hard, [[4.8, 12.4, q[0], 1.8, 2.2, BODY], [7.4, 12.4 + q[1], q[0] - 2.6, 0.3, 0.3, BODY]], END2.merged(TALL)))
		# a broad head, a shield over the eyes, jaws like sickles, feelers
		a.taper(a.coat(a.p[1].lerp(c, 0.35), {"tone": 0.05}), [[0, 7.4, 6.6, 7.0, 5.4, HEAD], [0, 7.2, 10.8, 9.6, 6.2, HEAD], [0, 6.4, 14.6, 6.4, 4.2, HEAD]])
		a.detail(func() -> void: a.taper(top, [[0, 10.4, 7.0, 8.4, 2.0, HEAD], [0, 10.2, 11.8, 10.4, 1.8, HEAD], [0, 8.8, 14.6, 5.0, 1.0, HEAD]]))
		_eye(a, 3.0, 8.0, 14.0, Vector3(0.35, 0, 0.9), Vector3.UP, 2.4, 1.9, HEAD)
		a.detail(func() -> void: _eye(a, 1.0, 6.4, 14.72, Vector3.BACK, Vector3.UP, 1.4, 1.2, HEAD))
		a.taper(hard, [[2.8, 4.8, 12.6, 2.6, 2.4, CLAW], [5.0, 4.4, 17.0, 2.0, 2.0, CLAW], [1.6, 4.0, 21.6, 0.3, 0.4, CLAW]], END2)
		a.detail(func() -> void: a.taper(limb, [[1.4, 10.4, 12.6, 0.9, 0.9, PINCH], [4.2, 15.6, 16.0, 0.7, 0.7, PINCH], [7.0, 14.6, 22.0, 0.4, 0.4, PINCH]], TW.merged(END)))
	for i in 4:
		var q: Array = hips[i]
		var up_: Vector3 = q[1]; var foot: Vector3 = q[2]
		var bone := MonsterShapes.X_L1 + i * 2; var knee := MonsterShapes.X_K1 + i * 2
		a.detail(func() -> void:
			a.taper(limb, [[q[0].x, q[0].y, q[0].z, 2.0, 2.4, bone], [up_.x, up_.y, up_.z, 2.0, 2.2, bone]], TW.merged({"caps": "none"}))
			a.taper(shell, [[up_.x - 0.3, up_.y + 1.0, up_.z, 2.8, 2.8, knee], [lerpf(up_.x, foot.x, 0.5), lerpf(up_.y, 0.0, 0.46), lerpf(up_.z, foot.z, 0.5), 1.8, 1.8, knee], [foot.x, 0.0, foot.z, 0.4, 0.4, knee]], TALL2.merged({"caps": "start"})))
		a.afar(func() -> void: a.taper(shell, [[q[0].x, q[0].y, q[0].z, 2.4, 2.4, bone], [up_.x, up_.y + 0.8, up_.z, 2.6, 2.6, knee], [foot.x, 0.0, foot.z, 0.6, 0.6, knee]], TALL2.merged({"caps": "none", "skip": [Shaper.LEFT, Shaper.BOTTOM]})))

static func _scorpion(a: MonsterShapes, tail: Array, shell: Dictionary, top: Dictionary, step: Dictionary, limb: Dictionary, hard: Dictionary) -> void:
	var BODY := MonsterShapes.X_BODY; var CLAW := MonsterShapes.X_CLAW; var PINCH := MonsterShapes.X_PINCH
	var body := [[0, 7.8, -12.0, 5.6, 5.0, BODY], [0, 7.4, -6.0, 11.0, 6.6, BODY], [0, 7.4, 0.0, 13.0, 7.4, BODY], [0, 7.0, 6.6, 11.4, 6.4, BODY], [0, 6.4, 11.0, 6.6, 4.0, BODY]]
	a.taper(shell, body)
	a.detail(func() -> void: for i in 5: a.plate([top, step][i % 2], body, "t", 9.6 - i * 4.2, 6.0 - i * 4.2, -0.76, 0.76, 1.6, 0.5))
	a.detail(func() -> void: for i in 3: a.plate(a.gem(0.6), body, "t", 6.2 - i * 4.2, 5.2 - i * 4.2, -0.6, 0.6, 0.8, 0.8))
	a.detail(func() -> void: for i in 3: a.plate([step, top][i % 2], body, "r", 6.0 - i * 4.6, 1.8 - i * 4.6, -0.1, 0.7, 1.4, 0.4))
	_eye(a, 1.5, 9.2, 10.9, Vector3(0.1, 0.2, 1), Vector3.UP, 1.7, 1.4, BODY)
	a.detail(func() -> void: _eye(a, 3.4, 8.0, 10.5, Vector3(0.6, 0, 0.8), Vector3.UP, 1.2, 1.0, BODY))
	a.detail(func() -> void: a.taper(hard, [[1.4, 5.6, 10.0, 2.0, 2.2, BODY], [1.0, 4.4, 13.4, 0.6, 0.8, BODY]], END2))
	# arms with an elbow and heavy shears: one finger is fixed, the other one snaps
	a.taper(limb, [[4.6, 6.4, 8.4, 2.6, 2.8, CLAW], [10.2, 8.0, 10.2, 2.8, 3.0, CLAW], [11.0, 7.2, 14.0, 2.8, 3.0, CLAW]], TW.merged({"caps": "none"}))
	a.taper(shell, [[11.0, 7.0, 13.0, 3.2, 3.4, CLAW], [11.8, 6.8, 17.0, 7.0, 6.6, CLAW], [10.0, 6.6, 21.6, 3.8, 5.2, CLAW], [9.0, 6.4, 27.4, 0.6, 0.8, CLAW]], TW)
	a.detail(func() -> void: a.taper(top, [[11.6, 10.0, 14.2, 3.6, 1.6, CLAW], [11.6, 10.6, 18.0, 4.6, 1.4, CLAW], [10.2, 9.4, 21.4, 2.0, 0.8, CLAW]], TW))
	a.taper(step, [[13.6, 6.6, 17.4, 3.0, 4.6, PINCH], [15.0, 6.6, 22.0, 2.4, 3.6, PINCH], [11.8, 6.4, 27.8, 0.5, 0.7, PINCH]], END2)
	# the tail comes over the back in beads
	for i in 4:
		var w: float = [5.4, 4.8, 4.4, 4.0][i]
		var p0: Vector3 = tail[i]; var p1: Vector3 = tail[i + 1]
		var m := p0.lerp(p1, 0.6)
		a.taper([top, step][i % 2], [[0, p0.y, p0.z, w * 0.7, w * 0.7, MonsterShapes.X_T1 + i], [0, m.y, m.z, w * 1.12, w * 1.1, MonsterShapes.X_T1 + i], [0, p1.y, p1.z, w * 0.76, w * 0.76, MonsterShapes.X_T1 + i]], {"caps": "end"} if i == 3 else {"caps": "none"})
	var T4 := MonsterShapes.X_T4
	a.taper(a.gem(0.95), [[0, 28.6, -7.4, 3.0, 3.0, T4], [0, 27.8, -3.4, 4.6, 4.4, T4], [0, 24.4, 0.0, 2.2, 2.2, T4], [0, 19.6, 0.4, 0.3, 0.3, T4]], END)

# ------------------------------------------------------------------ crocodiles and lurkers
static func croc(a: MonsterShapes) -> void:
	var BODY := MonsterShapes.O_BODY; var CHEST := MonsterShapes.O_CHEST; var HEAD := MonsterShapes.O_HEAD; var JAW := MonsterShapes.O_JAW
	var T1 := MonsterShapes.O_T1; var T2 := MonsterShapes.O_T2; var T3 := MonsterShapes.O_T3
	a.plan = "croc"
	a.s.first_twin = MonsterShapes.O_F
	a._scale(80.0, 2)
	var c: Color = a.p[0]
	a.bones([[Vector3(0, 7, -2), -1], [Vector3(0, 7, 4), BODY], [Vector3(0, 7.6, 14), CHEST], [Vector3(0, 13.0, 19.0), HEAD], [Vector3(0, 6.4, 16.0), HEAD], [Vector3(0, 7, -11), BODY], [Vector3(0, 6.4, -20), T1], [Vector3(0, 5.8, -30), T2]])
	a.pair(Vector3(6.0, 6.4, 8.4), CHEST)
	a.pair(Vector3(6.0, 6.4, -8.0), BODY)
	a.pair(Vector3(11.0, 5.6, 7.0), MonsterShapes.O_F, 1)
	a.pair(Vector3(11.0, 5.8, -9.8), MonsterShapes.O_B, 1)
	a.info = {"leg": 6.0 * a.px, "size": a.k.size[1]}
	var hide := a.coat(c, {"tone": 0.07, "under": a.p[1], "low": 0.26})
	var top := a.coat(c.darkened(0.2), {"tone": 0.05})
	var step := a.coat(c.darkened(0.08), {"tone": 0.05})
	var tooth := a.flat(a.p[3])
	# one long body, widest behind the shoulders, that bends in five places
	var body := [[0, 5.0, -43.0, 0.8, 2.0, T3], [0, 5.8, -30.0, 4.4, 5.6, T3, T2, 0.5], [0, 6.6, -20.0, 7.8, 7.2, T2, T1, 0.5], [0, 7.2, -11.0, 12.0, 8.8, T1, BODY, 0.5], [0, 7.4, -3.0, 15.4, 9.6, BODY], [0, 7.4, 5.0, 14.6, 9.0, CHEST, BODY, 0.5], [0, 7.8, 11.4, 10.6, 7.8, CHEST], [0, 8.2, 17.0, 10.0, 6.8, HEAD, CHEST, 0.5]]
	a.taper(hide, body, {"caps": "none"})
	# back plates like tiles, two rows, and a crest that grows together on the tail
	a.detail(func() -> void: for i in 4: a.plate([top, step][i % 2], body, "t", 10.0 - i * 5.4, 5.0 - i * 5.4, 0.08, 0.66, 1.9, 0.4))
	if a.alien:
		for q in [[1.2, 11.0, 3.0, 4.6, CHEST], [-2.6, 10.8, -6.0, 3.8, BODY], [0.6, 9.4, -15.0, 3.0, T1]]: # what grows on it hides it
			a.taper(tooth, [[q[0], q[1], q[2], 1.6, 1.6, q[4]], [q[0] * 1.3, q[1] + q[3], q[2] - 0.8, 1.2, 1.2, q[4]]], OPEN)
			a.taper(a.gem(0.5), [[q[0] * 1.3, q[1] + q[3] - 1.0, q[2] - 0.8, 4.4, 4.4, q[4]], [q[0] * 1.3, q[1] + q[3] + 1.0, q[2] - 0.8, 1.8, 1.8, q[4]]], END.merged(TALL))
	else:
		for q in [[-13.0, 11.2, 4.0, T1], [-18.6, 10.0, 4.0, T1], [-24.0, 9.0, 3.8, T2], [-29.4, 8.2, 3.6, T2], [-35.0, 7.0, 3.2, T3]]: a.taper(top, [[0, q[1] - 1.4, q[0] + 1.6, 1.8, 4.4, q[3]], [0, q[1] + q[2] - 1.0, q[0] - 2.0, 0.4, 0.8, q[3]]], END.merged(TALL))
	# the skull: broad cheeks, a long snout with a knob at the end, teeth that show when it is shut
	var skull := [[0, 8.8, 16.0, 10.6, 6.6, HEAD], [0, 9.0, 21.0, 11.4, 5.4, HEAD], [0, 8.2, 27.0, 7.0, 3.6, HEAD], [0, 7.8, 33.0, 5.6, 3.0, HEAD], [0, 8.6, 37.6, 6.8, 4.0, HEAD], [0, 8.4, 39.6, 4.6, 3.0, HEAD]]
	a.taper(a.coat(c, {"tone": 0.06}), skull, END)
	var jaw := [[0, 5.0, 15.0, 9.8, 3.4, JAW], [0, 4.8, 22.0, 9.8, 3.2, JAW], [0, 5.0, 29.0, 6.4, 2.4, JAW], [0, 5.4, 38.0, 4.6, 2.2, JAW]]
	a.taper(a.coat(a.p[1], {"tone": 0.05}), jaw)
	a.detail(func() -> void: a.b(a.flat(Color("#a8434f")), 0, 5.4, 27.6, 5.0, 1.4, 17.0, JAW))
	a.detail(func() -> void: DeepShapes._teeth(a, tooth, skull, 37.4, 22.6, 4, 2.5, 1.0, HEAD))
	a.detail(func() -> void: DeepShapes._teeth(a, tooth, jaw, 35.0, 25.0, 3, 2.4, -1.0, JAW))
	a.taper(top, [[3.6, 11.0, 16.2, 3.0, 2.4, HEAD], [3.8, 13.0, 19.0, 3.8, 3.4, HEAD], [3.0, 11.0, 23.4, 1.6, 1.0, HEAD]], TW)
	a.detail(func() -> void: a.b(top, 1.7, 9.8, 37.6, 1.8, 1.8, 2.4, HEAD, TW))
	_eye(a, 5.74, 13.0, 19.2, Vector3(1, 0, 0), Vector3.UP, 2.6, 2.2, MonsterShapes.O_EYES, {"c": BeastShapes.DARK, "eye": a.p[2], "pupil": BeastShapes.DARK, "white": 0.62, "shine": [0, 0, 0.75]})
	# legs that reach out, then down, with toes
	for q in [[8.4, MonsterShapes.O_F, MonsterShapes.O_F2, 7.0], [-8.0, MonsterShapes.O_B, MonsterShapes.O_B2, -9.8]]:
		a.taper(hide, [[5.4, 6.6, q[0], 5.0, 5.0, q[1]], [11.6, 6.2, q[3], 3.8, 3.8, q[1]]], TW.merged(END))
		a.taper(step, [[11.0, 6.6, q[3], 3.6, 3.6, q[2]], [11.8, 0.8, q[3] + 1.0, 3.0, 3.0, q[2]]], TALL2.merged({"caps": "none"}))
		a.detail(func() -> void: a.taper(top, [[11.8, 0.8, q[3] - 0.8, 3.4, 1.6, q[2]], [12.6, 0.6, q[3] + 5.4, 5.6, 1.0, q[2]]], TW))

# ------------------------------------------------------------------ in the air
static func bat(a: MonsterShapes) -> void:
	var BODY := MonsterShapes.A_BODY; var HEAD := MonsterShapes.A_HEAD; var JAW := MonsterShapes.A_JAW; var TAIL := MonsterShapes.A_TAIL
	var WING := MonsterShapes.A_WING; var TIP := MonsterShapes.A_TIP; var LEG := MonsterShapes.A_LEG
	a.plan = "bat"
	a.s.first_twin = WING
	a._scale(50.0, 0)
	var c: Color = a.p[0]
	a.bones([[Vector3(0, 9, 0), -1], [Vector3(0, 11, 6), BODY], [Vector3(0, 13.0, 11.6), HEAD], [Vector3(0, 9.4, 8.0), HEAD], [Vector3(0, 8.6, -6.4), BODY]])
	a.pair(Vector3(3.2, 11.6, 1.6), BODY)
	a.pair(Vector3(13.0, 13.0, 3.0), WING, 1)
	a.pair(Vector3(2.2, 6.4, -4.0), BODY)
	a.info = {"leg": 0.4, "size": a.k.size[1]}
	var fur := a.coat(c, {"tone": 0.07, "under": a.p[1], "low": 0.3})
	var ruff := a.coat(c.lightened(0.09), {"tone": 0.06})
	var skin := a.flat(a.p[1], {"tip": a.p[1].darkened(0.25), "tip0": 0.5})
	var rod := a.flat(c.darkened(0.2))
	var hard := a.flat(a.p[3])
	var body := [[0, 8.0, -9.0, 3.0, 3.0, BODY], [0, 8.8, -3.0, 7.0, 7.0, BODY], [0, 10.6, 3.6, 9.4, 9.0, BODY], [0, 11.8, 7.0, 6.4, 6.0, BODY]]
	a.taper(fur, body)
	a.plate(ruff, body, "t", 6.6, 1.4, -0.8, 0.8, 2.0, 0.6)
	a.plate(ruff, body, "r", 6.0, 0.6, -0.7, 0.7, 1.6, 0.5)
	a.plate(ruff, body, "b", 6.4, 0.0, -0.7, 0.7, 1.8, 0.5)
	# a short face, a leaf on the nose, ears almost as big as the head
	var skull := [[0, 12.8, 5.6, 7.0, 6.4, HEAD], [0, 13.2, 9.4, 8.8, 7.4, HEAD], [0, 12.2, 13.4, 5.4, 4.0, HEAD]]
	a.taper(fur, skull)
	a.taper(skin, [[0, 13.4, 13.0, 2.8, 1.8, HEAD], [0, 17.6, 12.4, 0.5, 0.5, HEAD]], END.merged(TALL))
	a.taper(a.flat(a.p[1]), [[0, 8.8, 7.0, 6.8, 2.4, JAW], [0, 8.6, 12.8, 4.2, 1.8, JAW]])
	a.b(a.flat(Color("#a8434f")), 0, 9.6, 9.8, 4.6, 1.0, 6.0, JAW)
	a.detail(func() -> void: DeepShapes._teeth(a, hard, skull, 13.0, 10.8, 2, 2.6, 1.0, HEAD))
	_eye(a, 3.5, 14.2, 11.66, Vector3(0.65, 0.2, 0.75), Vector3(0.25, 1, 0), 3.0, 2.4, MonsterShapes.A_EYES)
	a.taper(fur, [[3.2, 15.6, 7.4, 3.8, 2.2, HEAD], [6.0, 20.4, 6.4, 4.4, 1.6, HEAD], [8.6, 26.0, 4.4, 0.4, 0.4, HEAD]], END2.merged(TALL))
	a.detail(func() -> void: a.taper(a.gem(0.35), [[3.6, 16.6, 8.5, 1.8, 0.6, HEAD], [7.0, 22.6, 6.6, 1.2, 0.5, HEAD]], END2.merged(TALL)))
	# wings: an arm, a hand with three long fingers, and skin between them
	a.taper(skin, [[2.4, 11.2, -1.0, 10.6, 0.8, WING], [8.0, 12.2, -1.6, 9.0, 0.7, WING], [13.2, 12.8, -2.4, 12.4, 0.6, WING]], {"twin": 1, "wing": 2, "caps": "none"})
	a.taper(skin, [[12.8, 12.8, -2.4, 12.4, 0.6, TIP], [18.4, 12.6, -3.0, 9.4, 0.5, TIP], [25.0, 11.4, -7.0, 1.6, 0.4, TIP]], {"twin": 1, "wing": 2, "caps": "end"})
	a.taper(fur, [[2.6, 11.8, 3.4, 2.8, 2.8, WING], [13.2, 13.2, 3.8, 1.8, 1.8, WING]], TW)
	a.detail(func() -> void: for q in [[13.6, 12.4, -9.4], [19.0, 12.2, -8.6], [25.6, 11.4, -7.4]]: a.taper(rod, [[13.0, 13.2, 3.6, 1.3, 1.3, TIP], [q[0], q[1], q[2], 0.4, 0.5, TIP]], TW.merged({"caps": "none"})))
	a.detail(func() -> void: a.taper(hard, [[13.2, 13.6, 4.0, 1.2, 1.2, WING], [14.0, 13.4, 7.6, 0.3, 0.3, WING]], END2))
	a.taper(fur, [[0, 8.4, -7.0, 2.4, 2.4, TAIL], [0, 7.6, -17.0, 0.9, 0.9, TAIL]], {"caps": "none"})
	a.taper(a.gem(0.75), [[0, 7.6, -16.4, 0.8, 0.8, TAIL], [0, 7.6, -19.0, 3.6, 1.6, TAIL], [0, 7.6, -22.4, 0.3, 0.3, TAIL]], {"caps": "none"})
	a.taper(fur, [[2.2, 7.0, -4.0, 2.2, 2.4, LEG], [2.6, 3.4, -5.0, 1.1, 1.1, LEG]], TALL2.merged({"caps": "none"}))
	a.detail(func() -> void: for x in [1.8, 3.4]: a.taper(hard, [[x, 3.6, -4.8, 0.9, 1.0, LEG], [x, 1.4, -2.6, 0.3, 0.3, LEG]], END2))

# ------------------------------------------------------------------ stone held together by light
## A golem: slabs around a core that never quite touch, small head low between the shoulders, fists on the ground, broken pieces
## that float over the back.
static func golem(a: MonsterShapes) -> void:
	var HIP := MonsterShapes.RK_HIP; var CHEST := MonsterShapes.RK_CHEST; var HEAD := MonsterShapes.RK_HEAD; var SHARD := MonsterShapes.RK_SHARD
	var ARM := MonsterShapes.RK_ARM; var FORE := MonsterShapes.RK_FORE; var LEG := MonsterShapes.RK_LEG; var SHIN := MonsterShapes.RK_SHIN
	a.plan = "golem"
	a.s.first_twin = ARM
	a._scale(42.0)
	a.bones([[Vector3(0, 13, -4), -1], [Vector3(0, 17, -2), HIP], [Vector3(0, 27, 6), CHEST], [Vector3(0, 27.4, 14), HEAD], [Vector3(0, 24.4, 7), HEAD], [Vector3(0, 34, -4), CHEST]])
	a.pair(Vector3(11.4, 28.0, 2.0), CHEST)
	a.pair(Vector3(14.4, 16.6, 3.0), ARM, 1)
	a.pair(Vector3(5.0, 13.0, -5.0), HIP)
	a.pair(Vector3(6.0, 7.2, -4.0), LEG, 1)
	a.info = {"leg": 13.0 * a.px, "size": a.k.size[1]}
	var rock := a.coat(a.p[0], {"grain": "rock", "tone": 0.07})
	var dark := a.coat(a.p[1], {"grain": "rock", "tone": 0.07})
	var pale := a.coat(a.p[0].lightened(0.08), {"grain": "rock", "tone": 0.06})
	var lamp := a.gem(0.85)
	# hips, and a waist of light under a chest like a keystone
	a.detail(func() -> void: a.taper(dark, [[0, 8.6, -4.4, 8.0, 7.0, HIP], [0, 13.4, -4.4, 12.0, 9.0, HIP]], TALL))
	a.taper(lamp, [[0, 13.0, -4.0, 6.0, 5.0, HIP], [0, 18.0, -1.6, 7.0, 6.0, CHEST]], OPEN)
	a.taper(rock, [[0, 16.6, -0.6, 11.0, 9.0, CHEST], [0, 22.0, 0.6, 18.6, 12.6, CHEST], [0, 29.0, -1.0, 20.0, 14.0, CHEST], [0, 33.6, -4.0, 11.0, 9.0, CHEST]], TALL)
	a.b(lamp, 0, 17.8, 6.0, 6.6, 7.6, 2.4, CHEST, {"turn": Vector3(-0.12, 0, 0)})
	a.detail(func() -> void: for q in [[5.8, 17.4, 6.2, 5.6, 9.4, 0.34, -0.16], [4.4, 26.4, 6.0, 7.4, 4.0, 0.2, 0.12]]: a.b(pale, q[0], q[1], q[2], q[3], q[4], 3.4, CHEST, {"twin": 1, "turn": Vector3(-0.1, q[5], q[6])}))
	# slabs on the back, one over the other, and crystals that broke through
	a.detail(func() -> void: a.b(dark, 0, 30.0, -4.6, 15.0, 4.4, 9.0, CHEST, {"turn": Vector3(-0.5, 0, 0)}))
	a.detail(func() -> void: a.b(pale, 0, 22.6, -8.4, 13.0, 9.0, 3.4, CHEST, {"turn": Vector3(0.2, 0, 0)}))
	for q in [[3.0, 33.0, -3.0, 8.0], [5.8, 30.0, -6.6, 6.4]]: a.taper(lamp, [[q[0], q[1] - 2.0, q[2], 2.8, 2.8, CHEST], [q[0] * 1.3, q[1] + q[3] * 0.5, q[2] - q[3] * 0.4, 2.2, 2.2, CHEST], [q[0] * 1.6, q[1] + q[3], q[2] - q[3] * 0.8, 0.3, 0.3, CHEST]], END2.merged(TALL))
	# pieces that hang in the air above it
	a.detail(func() -> void: for q in [[0.0, 38.4, -5.0, 3.4, 0.4], [-6.4, 37.0, -1.0, 2.2, -0.5], [6.8, 38.6, -4.4, 2.6, 0.9]]: a.b(pale, q[0], q[1], q[2], q[3] * 1.3, q[3], q[3] * 1.1, SHARD, {"turn": Vector3(q[4], q[4] * 0.8, 0.4)}))
	# a small face under a heavy brow, a jaw like a drawer
	a.taper(rock, [[0, 27.6, 4.0, 8.0, 7.0, HEAD], [0, 27.4, 9.0, 9.4, 7.4, HEAD], [0, 27.0, 13.4, 7.6, 6.0, HEAD]])
	a.taper(pale, [[0, 31.0, 5.0, 8.8, 2.4, HEAD], [0, 30.6, 12.0, 10.6, 3.0, HEAD], [0, 29.6, 15.2, 7.4, 1.8, HEAD]])
	a.b(dark, 0, 21.6, 10.2, 7.8, 3.2, 7.6, MonsterShapes.RK_JAW)
	a.detail(func() -> void: a.b(lamp, 0, 24.0, 10.0, 6.0, 1.0, 6.4, MonsterShapes.RK_JAW))
	_eye(a, 2.2, 27.6, 13.5, Vector3.BACK, Vector3(0.2, 1, 0), 2.6, 1.6, MonsterShapes.RK_EYES, {"eye": Color(a.k.get("glare", "#ffffff"))})
	# arms: a boulder for a shoulder, a thin lit joint, a forearm wider than the chest is deep
	a.b(rock, 13.4, 24.4, 1.6, 8.6, 9.0, 10.6, ARM, {"twin": 1, "turn": Vector3(0.1, 0.1, -0.22)})
	a.detail(func() -> void: a.b(dark, 14.4, 31.4, 1.4, 7.0, 2.6, 8.4, ARM, {"twin": 1, "turn": Vector3(0.1, 0.1, -0.34)}))
	a.taper(lamp, [[13.6, 25.6, 2.0, 4.0, 4.0, ARM], [14.4, 16.0, 3.0, 4.0, 4.0, ARM]], OPEN.merged({"twin": 1}))
	a.taper(rock, [[14.4, 18.4, 3.0, 6.4, 7.0, FORE], [15.0, 10.6, 4.0, 9.6, 10.4, FORE], [15.0, 3.6, 4.8, 8.6, 9.4, FORE]], TALL2)
	a.detail(func() -> void: a.b(pale, 19.2, 7.6, 4.0, 2.2, 9.0, 7.4, FORE, {"twin": 1, "turn": Vector3(0, 0, -0.06)}))
	for x in [12.8, 17.0]: a.b(dark, x, 0.0, 8.0, 3.8, 5.0, 5.4, FORE, TW)
	a.detail(func() -> void: a.b(dark, 11.0, 1.6, 4.0, 3.0, 4.0, 4.4, FORE, TW))
	a.detail(func() -> void: a.b(lamp, 15.0, 15.0, 7.6, 5.0, 1.2, 1.6, FORE, {"twin": 1, "turn": Vector3(-0.3, 0, 0.3)}))
	# short legs
	a.taper(rock, [[5.0, 13.8, -5.0, 6.0, 7.0, LEG], [6.2, 7.0, -4.0, 5.0, 5.6, LEG]], TALL2.merged({"caps": "none"}))
	a.taper(dark, [[6.2, 7.6, -4.2, 5.6, 6.0, SHIN], [6.4, 0.0, -3.6, 7.6, 8.4, SHIN]], TALL2.merged({"caps": "start"}))
	a.detail(func() -> void: a.b(pale, 6.4, 0.0, 1.0, 7.0, 2.4, 3.4, SHIN, TW))
