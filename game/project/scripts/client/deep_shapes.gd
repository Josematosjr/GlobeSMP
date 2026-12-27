class_name DeepShapes
extends RefCounted
## The giants of the sea, built in layers with the words of BeastShapes, like SeaShapes: a plain body that bends, and on it plates
## like roof tiles with light in the gaps, brows, gums, teeth and folds that are only drawn from near. MonsterMoves moves them.
## a.p[0] main colour, a.p[1] belly, a.p[2] what glows, a.p[3] teeth.

const TW := BeastShapes.TW
const PAIR := {"twin": 1, "wing": 1}
const UP := {"caps": "end", "up": Vector3.BACK}

## Plates over a back from the front to the tail, each a little under the one before, and light where one ends.
static func _armour(a: MonsterShapes, rows: Array, side: String, zs: Array, from: float, to: float, styles: Array, thick: float) -> void:
	for i in zs.size() - 1:
		a.plate(styles[i % styles.size()], rows, side, zs[i], zs[i + 1] - 1.0, from, to, thick, thick * 0.35)
		if i: a.plate(a.gem(0.75), rows, side, zs[i] + 0.9, zs[i] - 0.4, from * 0.94, to * 0.94, thick * 0.5, thick * 0.5)

## A body with rounded edges from near and plain ones from far away.
static func _round(a: MonsterShapes, st: Dictionary, rows: Array, bev: float, o := {}) -> void:
	if Creatures.huge(a.k):
		a.detail(func() -> void: a.taper(st, rows, o.merged({"bev": bev})))
		a.afar(func() -> void: a.taper(st, rows, o))
	else: a.taper(st, rows, o)

## A spine of three pieces that leans back, lit at the tip.
static func _spine(a: MonsterShapes, st: Dictionary, x: float, y: float, z: float, h: float, bone: int) -> void:
	var o := UP if x == 0.0 else UP.merged({"twin": 1})
	a.taper(st, [[x, y - 2.0, z, h * 0.22, h * 0.62, bone], [x * 1.1, y + h * 0.42, z - h * 0.34, h * 0.16, h * 0.4, bone]], o.merged({"caps": "none"}, true))
	a.taper(a.gem(0.7), [[x * 1.1, y + h * 0.4, z - h * 0.32, h * 0.15, h * 0.36, bone], [x * 1.24, y + h, z - h * 0.98, h * 0.05, h * 0.08, bone]], o)

static func leviathan(a: MonsterShapes) -> void:
	a.plan = "leviathan"
	a.s.first_twin = MonsterShapes.L_FIN
	a._scale(150.0, 2)
	var c: Color = a.p[0]
	var pale: Color = a.p[1]
	var y := 15.0
	a.bones([[Vector3(0, y, 0), -1], [Vector3(0, y, 22), MonsterShapes.L_MID], [Vector3(0, y + 3, 45), MonsterShapes.L_HEAD], [Vector3(0, y - 3, 30), MonsterShapes.L_HEAD], [Vector3(0, y, -14), MonsterShapes.L_MID], [Vector3(0, y, -34), MonsterShapes.L_B1], [Vector3(0, y, -52), MonsterShapes.L_B2]])
	a.pair(Vector3(12.0, y - 6, 15), MonsterShapes.L_MID)
	a.pair(Vector3(8.0, y - 5, -20), MonsterShapes.L_B1)
	a.pair(Vector3(24.0, y - 10, 6), MonsterShapes.L_FIN, 1)
	a.info = {"leg": 0.5, "size": a.k.size[1], "fast": a.k.size[2], "long": 150.0 * a.px}
	var skin := a.coat(c, {"tone": 0.05})
	var top := a.coat(c.darkened(0.3), {"tone": 0.05})
	var step := a.coat(c.darkened(0.14), {"tone": 0.05})
	var lite := a.coat(c.lerp(pale, 0.22), {"tone": 0.05})
	var fold := a.flat(pale)
	var dim := a.flat(pale.darkened(0.3).lerp(c, 0.3))
	var gum := a.flat(Color("#5a2036"))
	var tooth := a.glow(a.p[3], 0.35, {"tone": 0.0})
	# the body, tail first, and the skull: broad behind, long and flat in front
	var body := [[0, y + 1.4, -66, 3.6, 6.4, MonsterShapes.L_B3], [0, y + 1.0, -50, 8.6, 10.6, MonsterShapes.L_B2, MonsterShapes.L_B3, 0.4], [0, y + 0.8, -32, 16.0, 16.0, MonsterShapes.L_B1, MonsterShapes.L_B2, 0.4], [0, y + 0.8, -12, 24.0, 21.0, MonsterShapes.L_MID, MonsterShapes.L_B1, 0.4], [0, y + 1.4, 6, 28.0, 24.0, MonsterShapes.L_MID], [0, y + 1.8, 22, 26.0, 21.6, MonsterShapes.L_HEAD, MonsterShapes.L_MID, 0.45]]
	var skull := [[0, y + 1.8, 22, 26.0, 21.6, MonsterShapes.L_HEAD, MonsterShapes.L_MID, 0.45], [0, y + 4.4, 34, 27.0, 16.0, MonsterShapes.L_HEAD], [0, y + 5.0, 46, 22.0, 13.0, MonsterShapes.L_HEAD], [0, y + 3.8, 60, 15.4, 9.0, MonsterShapes.L_HEAD], [0, y + 2.8, 72, 10.4, 5.6, MonsterShapes.L_HEAD]]
	_round(a, skin, body + skull.slice(1), 0.45)
	var belly := [[0, y - 5.6, -36, 9.4, 5.6, MonsterShapes.L_B1, MonsterShapes.L_B2, 0.5], [0, y - 7.6, -12, 18.0, 7.6, MonsterShapes.L_MID, MonsterShapes.L_B1, 0.4], [0, y - 8.0, 8, 23.0, 9.0, MonsterShapes.L_MID], [0, y - 7.4, 24, 22.6, 9.0, MonsterShapes.L_HEAD, MonsterShapes.L_MID, 0.4]]
	a.taper(dim, belly, {"skip": [Shaper.TOP]})
	# the mouth: light deep in the throat, gums, a jaw of its own with a chin
	a.b(gum, 0, y - 3.4, 47, 18.0, 1.6, 28.0, MonsterShapes.L_HEAD)
	a.b(a.gem(0.9), 0, y - 7.0, 32.0, 15.0, 6.6, 3.0, MonsterShapes.L_HEAD)
	var jaw := [[0, y - 8.4, 27, 23.4, 8.4, MonsterShapes.L_JAW], [0, y - 8.6, 42, 22.4, 7.0, MonsterShapes.L_JAW], [0, y - 7.6, 58, 15.4, 5.6, MonsterShapes.L_JAW], [0, y - 6.4, 69, 10.6, 4.6, MonsterShapes.L_JAW]]
	a.taper(a.coat(c.lerp(pale, 0.3), {"tone": 0.04}), jaw, {})
	a.taper(gum, [[0, y - 5.2, 32, 17.0, 1.6, MonsterShapes.L_JAW], [0, y - 5.2, 48, 15.4, 1.6, MonsterShapes.L_JAW], [0, y - 4.6, 66, 8.0, 1.6, MonsterShapes.L_JAW]])
	for i in 6: # long and short ones take turns, the outer ones lean out
		var z := 37.0 + i * 5.6
		var up := a.along(skull, z)
		var low := a.along(jaw, z + 2.6)
		var l: float = [3.6, 5.6, 4.2, 6.4, 4.6, 5.0][i]
		a.taper(tooth, [[up[1] * 0.5 - 1.6, up[0] - up[2] * 0.5 + 0.8, z, 2.3, 2.8, MonsterShapes.L_HEAD], [up[1] * 0.5 - 1.0, up[0] - up[2] * 0.5 - l, z - 0.8, 0.6, 0.7, MonsterShapes.L_HEAD]], UP.merged({"twin": 1}))
		if i < 5: a.taper(tooth, [[low[1] * 0.5 - 1.6, low[0] + low[2] * 0.5 - 0.6, z + 2.6, 2.1, 2.6, MonsterShapes.L_JAW], [low[1] * 0.5 - 1.2, low[0] + low[2] * 0.5 + l * 0.8, z + 2.0, 0.6, 0.7, MonsterShapes.L_JAW]], UP.merged({"twin": 1}))
	a.detail(func() -> void: for x in [1.6]: a.taper(tooth, [[x, y + 0.8, 71.4, 1.9, 2.0, MonsterShapes.L_HEAD], [x, y - 4.4, 71.0, 0.6, 0.7, MonsterShapes.L_HEAD]], UP.merged({"twin": 1})))
	# eyes far back under a brow that ends in a horn
	a.b(a.flat(c.darkened(0.55)), 12.0, y + 4.2, 38.4, 2.6, 5.4, 9.0, MonsterShapes.L_HEAD, {"twin": 1, "turn": Vector3(0, -0.16, 0)})
	a.s.plate({"c": a.p[2], "fine": 1.0, "eye": a.p[2], "pupil": BeastShapes.DARK, "white": 0.72, "shine": [0, 0, 1.0]}, a.v(13.44, y + 6.8, 38.6), Vector3(1, 0, 0.16), Vector3(0, 1, 0.12), 6.4 * a.px, 3.4 * a.px, MonsterShapes.L_EYES, 0)
	a.s.plate({"c": a.p[2], "fine": 1.0, "eye": a.p[2], "pupil": BeastShapes.DARK, "white": 0.72, "shine": [0, 0, 1.0]}, a.v(-13.44, y + 6.8, 38.6), Vector3(-1, 0, 0.16), Vector3(0, 1, 0.12), 6.4 * a.px, 3.4 * a.px, MonsterShapes.L_EYES, 0)
	a.taper(top, [[10.4, y + 9.8, 47, 4.4, 3.2, MonsterShapes.L_HEAD], [12.2, y + 10.8, 38, 6.4, 4.4, MonsterShapes.L_HEAD], [13.6, y + 13.0, 29, 4.0, 3.6, MonsterShapes.L_HEAD], [15.4, y + 17.0, 19, 1.0, 1.0, MonsterShapes.L_HEAD]], {"twin": 1})
	a.taper(top, [[11.6, y - 5.0, 34, 4.0, 6.0, MonsterShapes.L_JAW], [13.8, y - 5.4, 25, 3.4, 4.4, MonsterShapes.L_JAW], [16.0, y - 4.4, 16, 0.9, 1.0, MonsterShapes.L_JAW]], {"twin": 1})
	# spines, tall over the shoulders
	for q in [[25, 10, MonsterShapes.L_HEAD], [14, 14, MonsterShapes.L_MID], [2, 16, MonsterShapes.L_MID], [-10, 14, MonsterShapes.L_MID], [-22, 11.6, MonsterShapes.L_B1], [-33, 9.6, MonsterShapes.L_B1], [-43, 7.6, MonsterShapes.L_B2], [-53, 6.0, MonsterShapes.L_B2]]:
		var r := a.along(body if q[0] <= 22 else skull, q[0])
		_spine(a, top, 0.0, r[0] + r[2] * 0.5, q[0], q[1], q[2])
	a.detail(func() -> void:
		_armour(a, body, "t", [20.0, 9.0, -2.5, -14.0, -25.5, -36.0, -46.0, -55.0, -64.0], -0.62, 0.62, [top, step], 1.9)
		_armour(a, body, "r", [19.0, 7.0, -5.0, -17.0, -28.0, -39.0, -50.0], 0.0, 0.62, [step, skin], 1.7)
		_armour(a, body, "r", [13.0, 1.0, -11.0, -23.0, -34.0], -0.6, -0.06, [lite, skin], 1.2)
		# skull: a shield behind, a ridge down the snout, lips
		a.plate(top, skull, "t", 34.0, 23.0, -0.7, 0.7, 2.2, 1.2)
		a.plate(step, skull, "t", 58.0, 35.0, -0.42, 0.42, 1.0, 1.6, 2)
		a.plate(top, skull, "t", 71.0, 56.0, -0.5, 0.5, 0.8, 1.4)
		a.plate(a.gem(0.7), skull, "t", 35.4, 33.6, -0.6, 0.6, 1.0, 1.0)
		a.plate(step, skull, "r", 71.0, 45.0, -0.9, -0.3, 0.7, 1.0, 2)
		a.b(a.flat(BeastShapes.DARK), 2.6, y + 5.0, 70.0, 1.4, 1.2, 2.6, MonsterShapes.L_HEAD, TW)
		for i in 3: a.b(a.gem(0.8), 13.1 - i * 0.1, y - 2.6 + i * 0.4, 29.0 - i * 3.4, 1.2, 8.0 - i * 1.2, 1.2, MonsterShapes.L_HEAD, {"twin": 1, "turn": Vector3(-0.35, 0, 0)}) # gills
		# throat and belly in folds
		a.plate(fold, belly, "b", 22.0, -30.0, -0.2, 0.2, 1.0, 0.7, 4)
		a.plate(fold, belly, "b", 20.0, -24.0, 0.32, 0.66, 1.0, 0.7, 4)
		a.plate(fold, jaw, "b", 64.0, 28.0, 0.14, 0.44, 0.9, 1.0, 3)
		a.plate(fold, jaw, "b", 58.0, 28.0, 0.6, 0.9, 0.9, 1.0, 3)
		a.plate(step, jaw, "r", 67.0, 30.0, -0.1, 0.7, 0.6, 0.9, 3)
		_spine(a, step, 8.0, y + 11.6, 17.0, 7.4, MonsterShapes.L_HEAD)
		_spine(a, step, 8.6, y + 12.0, 4.0, 8.4, MonsterShapes.L_MID)
		_spine(a, step, 7.6, y + 10.6, -8.0, 7.4, MonsterShapes.L_MID)
		_spine(a, step, 5.8, y + 8.4, -20.0, 6.0, MonsterShapes.L_B1)
	)
	# arms with an elbow, pale edges; small ones behind; a tail that stands upright like a scythe
	var fin := a.coat(c.darkened(0.2), {"tone": 0.04})
	a.taper(fin, [[10.0, y - 5.4, 16, 14.0, 5.0, MonsterShapes.L_FIN], [25.0, y - 10.4, 7, 12.0, 3.4, MonsterShapes.L_FIN]], PAIR.merged({"caps": "none"}))
	a.taper(fin, [[23.0, y - 9.8, 8, 12.0, 3.2, MonsterShapes.L_TIP], [34.0, y - 13.4, -5, 8.6, 2.2, MonsterShapes.L_TIP], [40.0, y - 15.4, -17, 2.4, 1.0, MonsterShapes.L_TIP]], PAIR.merged({"caps": "end"}))
	a.taper(fin, [[6.0, y - 4.0, -19, 8.6, 3.0, MonsterShapes.L_FIN2], [14.0, y - 7.4, -26, 5.0, 2.0, MonsterShapes.L_FIN2], [18.6, y - 9.4, -34, 1.4, 0.8, MonsterShapes.L_FIN2]], PAIR)
	a.taper(top, [[0, y + 2.0, -62, 2.6, 9.0, MonsterShapes.L_B3], [0, y + 14.0, -73, 1.9, 7.0, MonsterShapes.L_B3], [0, y + 25.0, -86, 1.0, 2.0, MonsterShapes.L_B3]], UP)
	a.taper(top, [[0, y + 0.6, -62, 2.4, 7.4, MonsterShapes.L_B3], [0, y - 8.0, -71, 1.7, 5.0, MonsterShapes.L_B3], [0, y - 14.0, -79, 0.9, 1.4, MonsterShapes.L_B3]], UP)
	a.detail(func() -> void:
		for q in [[0.2, 2.6], [0.5, 2.2], [0.8, 1.8]]: # the bones in the arm
			a.taper(step, [[lerpf(11.0, 24.0, 0.0), y - 3.6, 21.0 - q[0] * 9.0, q[1], 1.8, MonsterShapes.L_FIN], [25.0, y - 8.8, 11.6 - q[0] * 8.0, q[1] * 0.8, 1.4, MonsterShapes.L_FIN]], PAIR)
			a.taper(step, [[24.0, y - 8.6, 12.4 - q[0] * 8.0, q[1] * 0.8, 1.4, MonsterShapes.L_TIP], [36.0, y - 13.0, -5.4 - q[0] * 5.0, 0.9, 0.9, MonsterShapes.L_TIP]], PAIR)
		a.taper(a.gem(0.6), [[0, y + 3.0, -57.6, 1.0, 1.4, MonsterShapes.L_B3], [0, y + 14.4, -68.8, 0.9, 1.2, MonsterShapes.L_B3], [0, y + 24.6, -84.4, 0.7, 0.8, MonsterShapes.L_B3]], UP)
	)

## Teeth in a row on both sides of a mouth, long and short taking turns. rows: the skull or the jaw; down -1 for the lower ones.
static func _teeth(a: MonsterShapes, st: Dictionary, rows: Array, z0: float, z1: float, n: int, l: float, down: float, bone: int) -> void:
	for i in n:
		var z := lerpf(z0, z1, i / maxf(1.0, n - 1.0))
		var q := a.along(rows, z)
		var h: float = l * [0.7, 1.1, 0.85, 1.25][i % 4]
		var x: float = q[1] * 0.5 - l * 0.22
		var y: float = q[0] - q[2] * 0.5 * down
		a.taper(st, [[x, y + 0.2 * l * down, z, l * 0.38, l * 0.46, bone], [x + 0.12 * l, y - h * down, z - 0.18 * l, l * 0.1, l * 0.12, bone]], UP.merged({"twin": 1}))

## A sea serpent: one long body in rings of plates, a sail along the back, a head like a dragon's with a fan that opens in anger.
static func serpent(a: MonsterShapes) -> void:
	a.plan = "serpent"
	a.s.first_twin = MonsterShapes.V_FAN
	a._scale(160.0, 2)
	var c: Color = a.p[0]
	var pale: Color = a.p[1]
	var y := 10.0
	var rich := Creatures.huge(a.k)
	a.bones([[Vector3(0, y, 8), -1], [Vector3(0, y, 20), MonsterShapes.V_MID], [Vector3(0, y, 33), MonsterShapes.V_N1], [Vector3(0, y, 46), MonsterShapes.V_N2], [Vector3(0, y, 57), MonsterShapes.V_N3], [Vector3(0, y + 4, 66), MonsterShapes.V_HEAD], [Vector3(0, y - 2, 58), MonsterShapes.V_HEAD],
		[Vector3(0, y, -6), MonsterShapes.V_MID], [Vector3(0, y, -21), MonsterShapes.V_B1], [Vector3(0, y, -36), MonsterShapes.V_B2], [Vector3(0, y, -50), MonsterShapes.V_B3], [Vector3(0, y, -63), MonsterShapes.V_B4]])
	a.pair(Vector3(6.0, y + 1.0, 58), MonsterShapes.V_HEAD)
	a.info = {"leg": 0.5, "size": a.k.size[1], "fast": a.k.size[2]}
	var skin := a.coat(c, {"tone": 0.05, "under": pale, "low": 0.24, "back": c.darkened(0.22), "high": 0.86})
	var top := a.coat(c.darkened(0.3), {"tone": 0.05})
	var step := a.coat(c.darkened(0.14), {"tone": 0.05})
	var lite := a.coat(c.lerp(pale, 0.26), {"tone": 0.05})
	var fold := a.flat(pale)
	var dim := a.flat(pale.darkened(0.22))
	var gum := a.flat(Color("#5a2036"))
	var bone := a.glow(a.p[3], 0.2, {"tone": 0.0})
	var web := a.flat(pale.darkened(0.12), {"tip": a.p[2], "tip0": 0.55, "shine": [0, 0.1, 0.3]})
	var V := [MonsterShapes.V_B5, MonsterShapes.V_B4, MonsterShapes.V_B3, MonsterShapes.V_B2, MonsterShapes.V_B1, MonsterShapes.V_MID, MonsterShapes.V_N1, MonsterShapes.V_N2, MonsterShapes.V_N3, MonsterShapes.V_HEAD]
	var body := [[0, y + 0.6, -79, 1.6, 3.0, V[0]], [0, y + 0.3, -63, 5.4, 7.0, V[1], V[0], 0.5], [0, y, -50, 8.6, 10.2, V[2], V[1], 0.5], [0, y, -36, 11.4, 12.8, V[3], V[2], 0.5], [0, y, -21, 13.6, 14.6, V[4], V[3], 0.5], [0, y, -6, 15.2, 16.0, V[5], V[4], 0.5],
		[0, y, 8, 15.4, 16.2, V[5]], [0, y, 20, 14.4, 15.4, V[6], V[5], 0.5], [0, y, 33, 12.6, 13.6, V[7], V[6], 0.5], [0, y, 46, 11.0, 12.0, V[8], V[7], 0.5], [0, y + 0.6, 57, 11.6, 11.6, V[9], V[8], 0.5]]
	_round(a, skin, body, 0.4, {"caps": "start"})
	# skull: broad cheeks, a long snout that turns up at the end
	var skull := [[0, y + 1.6, 55, 12.6, 11.4, V[9]], [0, y + 3.0, 63, 16.4, 11.6, V[9]], [0, y + 3.2, 70, 13.0, 8.4, V[9]], [0, y + 2.6, 79, 8.6, 5.6, V[9]], [0, y + 3.4, 86, 6.6, 4.8, V[9]]]
	_round(a, a.coat(c, {"tone": 0.05}), skull, 0.35)
	a.b(gum, 0, y - 3.0, 71, 8.0, 1.6, 24.0, V[9])
	a.b(a.gem(0.9), 0, y - 4.6, 60.4, 7.6, 4.2, 2.0, V[9])
	var jaw := [[0, y - 4.8, 56, 12.4, 5.4, MonsterShapes.V_JAW], [0, y - 5.0, 66, 11.4, 4.6, MonsterShapes.V_JAW], [0, y - 4.0, 77, 7.4, 3.4, MonsterShapes.V_JAW], [0, y - 3.0, 84, 5.0, 3.0, MonsterShapes.V_JAW]]
	a.taper(lite, jaw)
	a.taper(gum, [[0, y - 2.6, 60, 8.6, 1.2, MonsterShapes.V_JAW], [0, y - 2.2, 80, 4.6, 1.2, MonsterShapes.V_JAW]])
	_teeth(a, bone, skull, 84.0, 68.0, 4 if rich else 3, 4.4, 1.0, V[9])
	a.s.only = 1 if rich else 0
	_teeth(a, bone, jaw, 82.0, 68.0, 4 if rich else 2, 3.4, -1.0, MonsterShapes.V_JAW)
	a.s.only = 0
	# eyes under a brow that runs out into long horns, swept back and up
	for sg in [1.0, -1.0]: a.s.plate({"c": a.p[2], "fine": 1.0, "eye": a.p[2], "pupil": BeastShapes.DARK, "white": 0.7, "shine": [0, 0, 1.0]}, a.v(sg * 7.75, y + 4.4, 67.4), Vector3(sg, 0, 0.44), Vector3(0, 1, 0.1), 5.0 * a.px, 3.4 * a.px, MonsterShapes.V_EYES, 0)
	a.taper(top, [[4.4, y + 7.8, 74, 2.4, 1.6, V[9]], [6.8, y + 8.6, 66, 4.4, 2.8, V[9]], [7.0, y + 9.4, 58, 3.6, 3.0, V[9]]], TW)
	a.taper(bone, [[7.0, y + 9.4, 60, 3.2, 3.0, V[9]], [9.4, y + 12.6, 50, 2.6, 2.4, V[9]], [11.0, y + 18.6, 41, 1.6, 1.6, V[9]], [10.6, y + 25.0, 36, 0.4, 0.4, V[9]]], {"twin": 1, "caps": "end"})
	# the fan: rays with skin between them, on a joint of its own
	for q in [[14.0, 9.0, 8.0], [17.0, 1.0, 9.0], [13.0, -6.6, 7.0]] if rich else [[14.0, 5.0, 9.0], [13.0, -4.0, 8.0]]:
		a.taper(web, [[5.6, y + 1.0 + q[1] * 0.2, 57, 4.0, 0.9, MonsterShapes.V_FAN], [5.6 + q[0] * 0.55, y + 1.0 + q[1] * 0.7, 53, q[2], 0.7, MonsterShapes.V_FAN], [5.6 + q[0], y + 1.0 + q[1], 47, 1.6, 0.5, MonsterShapes.V_FAN]], PAIR.merged({"caps": "none"}))
	# sail: tall behind the head and over the middle
	var sail := [[50, 6.0, 7], [41, 9.0, 8], [31, 11.0, 9], [20, 13.0, 10], [8, 14.0, 11], [-5, 13.0, 11], [-18, 11.0, 10], [-30, 9.0, 9], [-41, 7.4, 8], [-51, 6.0, 7], [-60, 4.6, 6]]
	for i in sail.size():
		var q: Array = sail[i]
		if not rich and i % 2: continue
		var r := a.along(body, q[0])
		var t: float = r[0] + r[2] * 0.5
		var l: float = q[2] * (1.0 if rich else 1.7)
		a.s.loft(web, [Shaper.at(0, (t - 1.0) * a.px, q[0] * a.px, a.px * 0.5, l * 0.62 * a.px, r[3], r[4], r[5]), Shaper.at(0, (t + q[1] * 0.62) * a.px, (q[0] - l * 0.5) * a.px, a.px * 0.4, l * 0.5 * a.px, r[3], r[4], r[5]), Shaper.at(0, (t + q[1]) * a.px, (q[0] - l * 0.95) * a.px, a.px * 0.2, l * 0.12 * a.px, r[3], r[4], r[5])], {"caps": "none", "up": Vector3.BACK})
		if rich: a.detail(func() -> void: a.s.loft(top, [Shaper.at(0, (t - 1.0) * a.px, (q[0] + l * 0.5) * a.px, a.px * 1.2, a.px * 1.3, r[3], r[4], r[5]), Shaper.at(0, (t + q[1] * 1.12) * a.px, (q[0] - l * 0.8) * a.px, a.px * 0.3, a.px * 0.4, r[3], r[4], r[5])], UP))
	# a tail like a leaf, upright
	for sg in [1.0, -1.0]:
		a.taper(web, [[0, y + 0.6 + sg * 0.5, -70, 1.2, 7.0, V[0]], [0, y + 0.6 + sg * 8.0, -81, 0.9, 8.0, V[0]], [0, y + 0.6 + sg * 13.0, -92, 0.5, 1.6, V[0]]], UP)
	for z in [46, 20, 2, -14, -29, -43] if rich else [44, 14, -10, -32]: # lamps along the side
		var r := a.along(body, z)
		a.s.only = 1 if rich and z in [20, -14, -43] else 0
		a.taper(a.gem(0.8), [[r[1] * 0.5, r[0] - 0.4, z - 2.2, 1.0, 1.4, r[3], r[4], r[5]], [r[1] * 0.5 + 0.1, r[0] - 0.4, z + 2.2, 1.0, 3.0, r[3], r[4], r[5]]], TW)
	a.s.only = 0
	if not rich: return
	a.detail(func() -> void:
		_armour(a, body, "t", [55.0, 47.0, 39.0, 30.0, 21.0, 12.0, 3.0, -6.0, -15.0, -24.0, -33.0, -42.0, -51.0, -60.0], -0.66, 0.66, [top, step], 1.5)
		for i in 12: # plates on the flanks, open over the lamps, and rings under the belly
			var z := 51.0 - i * 9.0
			a.plate([step, lite][i % 2], body, "r", z, z - 8.4, 0.1, 0.72, 1.3, 0.5)
			a.plate([fold, dim][i % 2], body, "b", z + 3.0, z - 5.6, -0.72, 0.72, 1.4, 0.6)
		a.plate(top, skull, "t", 66.0, 56.0, -0.62, 0.62, 1.8, 1.0)
		a.plate(step, skull, "t", 84.0, 65.0, -0.44, 0.44, 0.7, 1.3, 2)
		a.plate(a.gem(0.8), skull, "t", 66.8, 65.6, -0.5, 0.5, 1.2, 1.2)
		a.plate(step, skull, "r", 85.0, 71.0, -0.8, -0.2, 0.5, 0.8, 2)
		a.b(a.flat(BeastShapes.DARK), 1.9, y + 5.0, 84.2, 1.2, 1.0, 2.0, V[9], TW)
		a.taper(top, [[6.6, y - 4.6, 62, 3.0, 4.0, MonsterShapes.V_JAW], [8.8, y - 5.6, 55, 2.0, 2.6, MonsterShapes.V_JAW], [10.4, y - 5.0, 47, 0.5, 0.6, MonsterShapes.V_JAW]], TW)
		a.taper(bone, [[5.2, y + 9.0, 58, 2.0, 2.0, V[9]], [6.0, y + 11.4, 49, 1.4, 1.4, V[9]], [6.2, y + 15.6, 43, 0.4, 0.4, V[9]]], {"twin": 1, "caps": "end"})
		a.taper(top, [[0, y - 5.0, 80, 2.6, 2.4, MonsterShapes.V_JAW], [0, y - 9.4, 76, 0.6, 0.6, MonsterShapes.V_JAW]], UP)
		a.taper(web, [[3.2, y + 2.0, 85, 1.0, 1.0, V[9]], [8.6, y - 1.0, 82, 0.9, 0.9, V[9]], [12.0, y - 5.0, 73, 0.7, 0.7, V[9]], [12.6, y - 6.4, 61, 0.3, 0.3, V[9]]], {"twin": 1, "caps": "end"}) # feelers
		for q in [[14.0, 9.0], [17.0, 1.0], [13.0, -6.6]]: a.taper(top, [[5.6, y + 1.2 + q[1] * 0.2, 58.4, 1.5, 1.5, MonsterShapes.V_FAN], [6.4 + q[0], y + 1.2 + q[1] * 1.08, 48.6, 0.4, 0.5, MonsterShapes.V_FAN]], TW)
		a.taper(top, [[0, y + 0.6, -72, 1.8, 2.6, V[0]], [0, y + 0.6, -90, 0.5, 0.8, V[0]]], {})
	)
	a.taper(web, [[6.4, y - 4.0, 14, 9.0, 1.4, V[5]], [14.0, y - 9.0, 8, 7.0, 1.0, V[5]], [19.0, y - 12.0, 0, 1.6, 0.5, V[5]]], PAIR)

## A giant octopus: the bag of its body leans far back, eyes stand out of the head under brows, eight arms of four pieces curl at the
## end and carry suckers in two rows. Everything is turned out from the middle, so an arm is one chain of rectangles.
const KNEES := 4
static func kraken(a: MonsterShapes) -> void:
	a.plan = "kraken"
	a.s.first_twin = 99
	a._scale(100.0)
	var c: Color = a.p[0]
	var pale: Color = a.p[1]
	var rich := Creatures.huge(a.k)
	a.bones([[Vector3(0, 48, 0), -1], [Vector3(0, 55, 14), MonsterShapes.U_BODY], [Vector3(0, 60, -4), MonsterShapes.U_BODY]])
	a.info = {"leg": 0.5, "size": a.k.size[1], "fast": a.k.size[2], "knees": KNEES}
	var way := [[8.0, 40.0, 13.0], [23.0, 34.0, 10.6], [36.0, 21.0, 8.0], [46.0, 8.0, 5.6], [58.0, 5.0, 3.4], [65.0, 12.0, 1.0]] # how far out, how high, how thick
	for i in MonsterShapes.ARMS:
		var out := Vector3(sin(TAU * (i + 0.5) / MonsterShapes.ARMS), 0, cos(TAU * (i + 0.5) / MonsterShapes.ARMS))
		for j in KNEES: a.bones([[out * way[j][0] + Vector3(0, way[j][1], 0), MonsterShapes.U_BODY if j == 0 else MonsterShapes.U_FIRST + i * KNEES + j - 1]])
	var skin := a.coat(c, {"tone": 0.07})
	var top := a.coat(c.darkened(0.26), {"tone": 0.05})
	var step := a.coat(c.darkened(0.12), {"tone": 0.05})
	var spot := a.coat(c.lerp(pale, 0.35), {"grain": "plain"})
	var HEAD := MonsterShapes.U_BODY
	var BAG := MonsterShapes.U_TOP
	_round(a, skin, [[0, 36, 1, 20, 20, HEAD], [0, 44, 2, 29, 28, HEAD], [0, 54, 2, 30, 29, HEAD], [0, 61, 0, 25, 24, HEAD]], 0.4, {"up": Vector3.BACK})
	var bag := [[0, 55, 11, 20, 10, HEAD, BAG, 0.5], [0, 63, 5, 29, 22, HEAD, BAG, 0.7], [0, 71, -5, 36, 32, BAG], [0, 79, -18, 37, 35, BAG], [0, 87, -31, 29, 28, BAG], [0, 94, -42, 17, 16, BAG], [0, 99, -50, 6, 6, BAG]]
	_round(a, a.coat(c, {"tone": 0.07, "tip": c.darkened(0.16), "tip0": 0.6}), bag, 0.45)
	a.taper(step, [[14, 82, -26, 26, 4.0, BAG], [26, 84, -30, 23, 2.6, BAG], [36, 87, -38, 9, 1.2, BAG]], PAIR)
	# eyes in rings that stand out to the sides, a heavy brow over them
	for sg in [1.0, -1.0]:
		a.b(top, sg * 10.6, 45.6, 12.6, 11.4, 12.6, 9.0, HEAD, {"turn": Vector3(0, sg * 0.42, 0)})
		var n := Vector3(sg * sin(0.42), 0, cos(0.42))
		a.s.plate({"c": a.p[2], "eye": a.p[2], "pupil": BeastShapes.DARK, "white": 0.7, "shine": [0, 0, 1.0]}, (Vector3(sg * 10.6, 51.4, 12.6) + n * 4.62) * a.px, n, Vector3.UP, 9.0 * a.px, 7.4 * a.px, MonsterShapes.U_EYES, 0)
		a.b(step, sg * 10.8, 55.8, 13.6, 13.6, 3.6, 10.0, HEAD, {"turn": Vector3(0.12, sg * 0.42, -sg * 0.24)})
	a.taper(a.flat(a.p[3]), [[0, 41, 12, 9, 8, HEAD], [0, 37.4, 18.4, 6, 5.6, HEAD], [0, 33.6, 20.4, 1.6, 1.6, HEAD]], {"caps": "end"})
	var tip := a.coat(c, {"tone": 0.06, "tip": pale, "tip0": 0.72})
	for i in MonsterShapes.ARMS:
		var o := {"xf": Transform3D(Basis(Vector3.UP, TAU * (i + 0.5) / MonsterShapes.ARMS), Vector3.ZERO)}
		var first := MonsterShapes.U_FIRST + i * KNEES
		var rows := [[0, 45, 3, 11, 11, HEAD]]
		for j in way.size(): rows.append([0, way[j][1], way[j][0], way[j][2] * 1.12, way[j][2], first + mini(j, KNEES - 1)] + ([HEAD if j == 0 else first + j - 1, 0.5] if j < KNEES else []))
		_round(a, tip, rows if rich else rows.slice(1), 0.3, o.merged({"caps": "end"}))
		if not rich: continue
		a.detail(func() -> void:
			a.taper(top, rows.slice(1, 5).map(func(r): return [0, r[1] + r[4] * 0.42, r[2] + r[4] * 0.2, r[3] * 0.62, r[4] * 0.36] + r.slice(5)), o) # a ridge along the arm
			for j in range(1, way.size() - 1):
				var q0: Array = way[j]; var q1: Array = way[j + 1]
				var d := Vector3(0, q1[1] - q0[1], q1[0] - q0[0]).normalized()
				var n := Vector3(0, -d.z, d.y) # away from the outside of the arm
				if n.y > 0.0 and j < 3: n = -n
				for e in 2:
					var t := 0.25 + e * 0.5
					var w: float = lerpf(q0[2], q1[2], t)
					var p := Vector3(0, lerpf(q0[1], q1[1], t), lerpf(q0[0], q1[0], t))
					for sg in [1.0, -1.0]:
						var p0 := p + n * w * 0.36 + Vector3(sg * w * 0.27, 0, 0)
						var p1 := p + n * (w * 0.5 + 0.9) + Vector3(sg * w * 0.27, 0, 0)
						a.taper(a.flat(pale), [[p0.x, p0.y, p0.z, w * 0.3, w * 0.34, first + mini(j, KNEES - 1)], [p1.x, p1.y, p1.z, w * 0.4, w * 0.44, first + mini(j, KNEES - 1)]], o.merged({"caps": "end"}))
		)
	if not rich:
		for q in [[8.0, 77, -13, 6.0], [-6.0, 84, -23, 5.0]]: a.b(spot, q[0], q[1] + 8.0, q[2], q[3], 2.4, q[3], BAG, {"turn": Vector3(0.55, 0, 0)})
		return
	a.detail(func() -> void:
		_armour(a, bag, "t", [2.0, -8.0, -18.0, -27.0, -36.0, -45.0], -0.5, 0.5, [top, step], 2.0)
		_armour(a, bag, "r", [-2.0, -13.0, -24.0, -35.0], 0.2, 0.74, [step, skin], 1.6)
		for q in [[-4.0, 9.0], [-14.0, 12.0], [-24.0, 11.0], [-33.0, 9.0]]:
			var r := a.along(bag, q[0])
			_spine(a, top, 0.0, r[0] + r[2] * 0.5, q[0], q[1], BAG)
		for q in [[8.0, 0.36, 4.4], [-6.0, 0.5, 5.4], [-19.0, 0.3, 4.2], [-29.0, 0.55, 3.8]]:
			var r := a.along(bag, q[0])
			a.b(spot, r[1] * 0.5, r[0] - r[2] * q[1] * 0.5, q[0], 1.8, q[2], q[2], BAG, TW)
		a.taper(top, [[10, 40, -8, 9, 9, HEAD], [15, 36, -12, 7, 7, HEAD], [19, 34, -15, 8, 8, HEAD]], {"twin": 0}) # the tube it swims with
		for x in [0.0, 5.6]: a.taper(step, [[x, 60, 14.4 - x * 0.2, 3.4, 2.4, HEAD], [x, 54, 16.8 - x * 0.2, 2.6, 2.0, HEAD]], {"twin": 0} if x else {}) # folds over the beak
	)
