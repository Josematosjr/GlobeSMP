class_name SeaShapes
extends RefCounted
## The big animals of the sea, built in layers with the words of BeastShapes: a plain body that bends (what is left of it far away)
## and on it plates, brows, grooves and ridges that are only drawn from near. SeaMoves moves them.

enum {MID, HEAD, EYES, JAW, B1, B2, STEM, FLUKE, FIN, FINL, FIN2, FIN2L, TIP, TIPL}

static func whale(a: BeastShapes) -> void:
	a.plan = "whale"
	a.s.first_twin = FIN
	a.info = {"leg": 0.5, "side": false, "fast": a.k.size[2], "size": a.k.size[1]}
	if a.k.has("sky"): a.info.merge({"sky": true, "reach": 1.42}) # slow, with long wings, and a back one can stand on
	a._scale(74.0, 2)
	a.bones([[Vector3(0, 9.6, 2), -1], [Vector3(0, 9.6, 12), MID], [Vector3(0, 10.5, 18.6), HEAD], [Vector3(0, 7.0, 13.0), HEAD],
		[Vector3(0, 9.6, -7), MID], [Vector3(0, 9.8, -16), B1], [Vector3(0, 10.2, -24), B2], [Vector3(0, 10.4, -31), STEM]])
	a.pair(Vector3(7.0, 5.6, 9.0), MID)
	a.pair(Vector3(14.4, 3.6, 4.6), FIN, 1)
	a.pair(Vector3(7.4, 10.8, -34.4), FLUKE)
	var c: Color = a.p[0]
	var pale: Color = a.p[1]
	var dark: Color = a.p[2]
	var light: Color = a.p[3]
	var skin := a.coat(c, {"tone": 0.05})
	var top := a.coat(dark, {"tone": 0.05})
	var step := a.coat(dark.lerp(c, 0.45), {"tone": 0.04})
	var side := a.coat(c.lerp(light, 0.3), {"tone": 0.05})
	var groove := a.flat(pale.darkened(0.25).lerp(c, 0.42))
	var fold := a.flat(pale)
	# the body: widest behind the head, a flat snout, a long thin stem
	var back := [[0, 10.4, -32.0, 2.4, 2.8, STEM, FLUKE, 0.4], [0, 10.2, -24.0, 4.4, 4.8, STEM, B2, 0.5], [0, 9.8, -16.0, 8.0, 7.4, B2, B1, 0.5], [0, 9.6, -7.0, 12.0, 9.6, B1, MID, 0.5], [0, 9.6, 3.0, 14.8, 11.2, MID], [0, 9.8, 12.0, 15.2, 10.8, HEAD, MID, 0.5]]
	var skull := [[0, 9.8, 12.0, 15.2, 10.8, HEAD, MID, 0.5], [0, 10.4, 19.0, 14.2, 8.4, HEAD], [0, 10.6, 27.0, 10.6, 5.4, HEAD], [0, 10.0, 34.0, 6.0, 2.8, HEAD]]
	a.taper(skin, back + skull.slice(1), {"bev": 0.5})
	# belly and throat: a dark core, long pale folds on it
	var belly := [[0, 6.8, -15.0, 5.4, 3.0, B1], [0, 5.6, -5.0, 9.4, 4.6, MID, B1, 0.4], [0, 4.6, 5.0, 12.4, 6.0, MID], [0, 4.4, 13.0, 13.2, 6.8, JAW, MID, 0.5]]
	var pouch := [[0, 4.4, 13.0, 13.2, 6.8, JAW, MID, 0.5], [0, 4.8, 20.0, 12.8, 6.4, JAW], [0, 6.2, 28.0, 10.6, 4.4, JAW], [0, 7.8, 34.6, 6.8, 2.0, JAW]]
	a.taper(groove, belly, {"caps": "start", "skip": [Shaper.TOP]})
	a.taper(groove, pouch, {"caps": "end"})
	var whole := belly + pouch.slice(1)
	a.taper(a.flat(pale.darkened(0.04)), [[6.8, 7.4, 12.0, 1.6, 2.0, JAW, MID, 0.4], [6.5, 7.8, 20.0, 1.6, 2.0, JAW], [5.2, 8.4, 28.0, 1.6, 1.6, JAW], [3.0, 8.8, 35.2, 2.0, 1.2, JAW]], {"twin": 1}) # the lip
	a.detail(func() -> void: a.taper(a.flat(pale.darkened(0.04)), [[0, 8.8, 34.0, 6.0, 1.2, JAW], [0, 8.8, 35.4, 5.6, 1.2, JAW]]))
	a.detail(func() -> void:
		a.plate(fold, whole, "b", 33.0, -13.0, -0.16, 0.16, 0.6, 0.5, 5)
		a.plate(fold, whole, "b", 32.0, -10.0, 0.28, 0.58, 0.6, 0.5, 5)
		a.plate(fold, whole, "b", 30.0, -4.0, 0.7, 1.0, 0.6, 0.5, 4)
		a.plate(fold, whole, "r", 31.0, -7.0, -0.95, -0.35, 0.6, 0.5, 4)
		a.plate(fold, whole, "r", 27.0, 1.0, -0.15, 0.4, 0.7, 0.5, 3)
		# the back: plates like roof tiles, each a little under the one before
		a.plate(top, skull, "t", 24.6, 11.6, -0.6, 0.6, 0.8, 0.4, 2)
		a.plate(step, back, "t", 12.4, 3.6, -0.62, 0.62, 0.9, 0.5)
		a.plate(top, back, "t", 4.2, -5.6, -0.6, 0.6, 0.85, 0.45)
		a.plate(step, back, "t", -5.0, -13.6, -0.6, 0.6, 0.85, 0.4)
		a.plate(top, back, "t", -13.0, -21.0, -0.64, 0.6, 0.8, 0.35)
		a.plate(step, back, "t", -20.4, -28.6, -0.7, 0.6, 0.7, 0.3)
		a.plate(step, back, "t", 9.6, -10.0, -0.22, 0.22, 1.5, 1.1, 2)
		# flanks
		a.plate(side, back, "r", 10.6, 0.6, 0.02, 0.62, 0.8, 0.4)
		a.plate(side, back, "r", -0.6, -10.6, -0.1, 0.55, 0.8, 0.3)
		a.plate(side, back, "r", -11.6, -20.6, -0.2, 0.5, 0.7, 0.3)
		a.plate(skin, back, "r", 8.0, -8.0, -0.55, -0.12, 0.5, 0.3, 2)
		# snout: a ridge down the middle, edges, two blowholes
		a.plate(top, skull, "t", 33.4, 24.0, -0.3, 0.3, 0.7, 0.9)
		a.plate(step, skull, "t", 33.0, 23.0, 0.5, 0.94, 0.35, 0.7)
		a.b(step, 0, 14.6, 17.4, 4.0, 1.0, 4.0, HEAD)
		a.b(a.flat(BeastShapes.DARK.lerp(dark, 0.4)), 0.9, 15.2, 17.4, 0.8, 0.6, 2.4, HEAD, BeastShapes.TW)
		# brow and the ring around the eye
		a.b(top, 6.9, 11.7, 18.9, 2.3, 1.4, 5.8, HEAD, {"twin": 1, "turn": Vector3(-0.05, 0.08, 0)})
		a.b(side, 6.9, 8.4, 18.5, 1.5, 0.9, 4.8, HEAD, {"twin": 1, "turn": Vector3(-0.08, 0.08, 0)})
	)
	a.b(a.flat(dark.darkened(0.2)), 6.95, 9.1, 18.7, 0.9, 2.8, 3.8, HEAD, BeastShapes.TW)
	a.eyes("s", 7.46, 10.5, 18.9, 3.0, 2.3, EYES, {"eye": Color(a.k.sky), "shine": [0.0, 0.0, 0.9], "white": 0.6} if a.k.has("sky") else {})
	if a.k.has("sky"): _lights(a, back, skull)
	# back fin in two steps
	a.taper(top, [[0, 13.0, -14.6, 1.8, 5.0, B1, B2, 0.5], [0, 16.6, -18.4, 1.2, 2.4, B1, B2, 0.5]], {"caps": "end", "up": Vector3.BACK})
	# long arms with two joints, pale below
	var arm := a.flat(c.lerp(light, 0.15))
	var web := a.flat(light.lerp(c, 0.55) if a.k.has("sky") else light)
	a.taper(arm, [[5.8, 6.0, 9.0, 8.4, 2.4, FIN], [15.0, 3.5, 3.8, 7.4, 1.8, FIN]], {"twin": 1, "wing": 1, "caps": "none"})
	a.taper(arm, [[13.8, 3.8, 4.4, 7.4, 1.7, FIN2], [21.0, 1.9, -1.8, 6.0, 1.3, FIN2], [25.0, 1.0, -6.4, 2.8, 0.8, FIN2]], {"twin": 1, "wing": 1, "caps": "end"})
	a.detail(func() -> void:
		a.taper(top, [[7.0, 6.2, 12.2, 1.9, 2.9, FIN], [15.2, 4.0, 7.0, 1.7, 2.3, FIN]], {"twin": 1, "wing": 1})
		a.taper(top, [[14.8, 4.0, 7.2, 1.7, 2.3, FIN2], [22.4, 2.2, 0.2, 1.5, 1.7, FIN2]], {"twin": 1, "wing": 1})
		a.taper(web, [[8.6, 6.6, 7.6, 3.8, 1.0, FIN], [13.4, 5.2, 4.8, 3.6, 0.8, FIN]], {"twin": 1, "wing": 1, "skip": [Shaper.BOTTOM]})
		a.taper(web, [[15.4, 4.3, 2.8, 3.6, 0.8, FIN2], [20.4, 2.8, -2.0, 2.8, 0.6, FIN2]], {"twin": 1, "wing": 1, "skip": [Shaper.BOTTOM]})
		a.taper(fold, [[7.6, 4.5, 7.8, 6.2, 0.9, FIN], [13.6, 3.0, 4.2, 5.8, 0.7, FIN]], {"twin": 1, "wing": 1, "skip": [Shaper.TOP]})
		a.taper(fold, [[15.4, 2.7, 2.8, 5.6, 0.7, FIN2], [21.4, 1.1, -2.6, 4.2, 0.6, FIN2]], {"twin": 1, "wing": 1, "skip": [Shaper.TOP]})
	)
	# flukes
	a.taper(top, [[0.2, 10.4, -31.6, 7.0, 2.0, FLUKE], [7.8, 10.8, -34.8, 6.0, 1.6, FLUKE]], {"twin": 1, "wing": 1, "caps": "end"})
	a.taper(top, [[6.0, 10.7, -34.0, 5.9, 1.5, TIP], [12.6, 11.3, -37.8, 4.4, 1.2, TIP], [16.0, 11.7, -42.0, 1.6, 0.8, TIP]], {"twin": 1, "wing": 1})
	a.detail(func() -> void:
		a.taper(side, [[1.4, 11.5, -30.6, 2.8, 0.9, FLUKE], [7.0, 11.7, -32.9, 2.4, 0.8, FLUKE]], {"twin": 1, "wing": 1, "skip": [Shaper.BOTTOM]})
		a.taper(side, [[8.4, 11.7, -33.6, 2.4, 0.8, TIP], [12.6, 12.0, -36.6, 1.6, 0.7, TIP]], {"twin": 1, "wing": 1, "skip": [Shaper.BOTTOM]})
		a.taper(fold, [[1.6, 9.3, -32.4, 4.0, 0.7, FLUKE], [6.4, 9.8, -34.4, 3.6, 0.6, FLUKE]], {"twin": 1, "wing": 1, "skip": [Shaper.TOP]})
	)

## What a whale of the sky has on top: lines of light along its sides, a comb of plates on the tail, whiskers under the chin.
static func _lights(a: BeastShapes, back: Array, skull: Array) -> void:
	var light := a.glow(Color(a.k.sky), 0.95, {"tone": 0.0})
	var dark := a.coat((a.p[2] as Color).darkened(0.12), {"tone": 0.04})
	for i in 7: a.plate(light, back, "r", 9.4 - i * 3.5, 7.8 - i * 3.5 + i * 0.1, -0.34 + (i % 2) * 0.1, -0.2 + (i % 2) * 0.1, 1.1, 0.95)
	a.detail(func() -> void:
		for i in 4: a.plate(light, skull, "r", 31.6 - i * 2.6, 30.4 - i * 2.6, 0.28, 0.46, 0.55, 0.5)
		for i in 5: a.b(dark, 0, 14.0 - i * 0.55, -11.6 - i * 3.6, 1.5 - i * 0.12, 3.0 - i * 0.3, 2.8, B1 if i < 2 else B2, {"turn": Vector3(-0.55, 0, 0)}))
	for i in 3: a.taper(a.flat(a.p[1]), [[3.4 - i * 0.9, 2.6, 24.0 + i * 3.0, 0.7, 0.7, JAW], [3.9 - i, -2.4 + i * 0.7, 21.8 + i * 3.0, 0.35, 0.35, JAW]], {"twin": 1, "up": Vector3.BACK})

const PAIR := {"twin": 1, "wing": 1}
const BROAD := {"twin": 1, "wing": 2}
const ON_TOP := {"twin": 1, "wing": 1, "skip": [Shaper.BOTTOM]}

## Dolphins and sharks. The tail fin of a dolphin lies flat and has two tips (TIP, TIPL), that of a shark stands and has an upper and a lower one.
static func swimmer(a: BeastShapes) -> void:
	var dolphin: bool = a.k.id == "dolphin"
	a.plan = "swim"
	a.s.first_twin = FIN
	a.info = {"leg": 0.5, "side": not dolphin, "fast": a.k.size[2], "size": a.k.size[1]}
	a._scale(44.0, 2)
	a.bones([[Vector3(0, 7.2, 2), -1], [Vector3(0, 7.2, 7), MID], [Vector3(0, 9.0, 12.6), HEAD], [Vector3(0, 5.6, 11.0) if dolphin else Vector3(0, 5.0, 9.4), HEAD],
		[Vector3(0, 7.2, -3), MID], [Vector3(0, 7.2, -8), B1], [Vector3(0, 7.4, -13), B2], [Vector3(0, 7.5, -17.6), STEM]])
	a.pair(Vector3(3.2, 4.6, 6.0), MID)
	a.pair(Vector3(7.2, 3.0, 2.6), FIN, 1)
	if dolphin: a.pair(Vector3(4.0, 7.7, -19.4), FLUKE)
	else: a.bones([[Vector3(0, 11.0, -20.0), FLUKE], [Vector3(0, 5.0, -19.4), FLUKE]])
	if dolphin: _dolphin(a)
	else: _shark(a)

static func _dolphin(a: BeastShapes) -> void:
	var c: Color = a.p[0]
	var pale := a.flat(a.p[1])
	var skin := a.coat(c, {"tone": 0.04})
	var cape := a.coat(a.p[2], {"tone": 0.04})
	var cape2 := a.coat(a.p[2].lerp(c, 0.4), {"tone": 0.03})
	var stripe := a.flat(c.lerp(a.p[1], 0.3))
	var rows := [[0, 7.5, -18.4, 1.6, 2.0, STEM, FLUKE, 0.4], [0, 7.4, -13.0, 2.8, 3.8, STEM, B2, 0.5], [0, 7.2, -8.0, 4.8, 6.2, B2, B1, 0.5], [0, 7.1, -3.0, 6.6, 8.0, B1, MID, 0.5], [0, 7.2, 3.0, 7.6, 8.8, MID], [0, 7.4, 8.0, 7.4, 8.4, HEAD, MID, 0.5], [0, 7.9, 12.6, 6.8, 7.2, HEAD], [0, 8.1, 15.2, 5.8, 6.0, HEAD], [0, 8.0, 16.8, 4.0, 3.8, HEAD]]
	a.taper(skin, rows, {"bev": 0.5})
	a.taper(pale, [[0, 5.0, -9.0, 3.0, 2.6, B2, B1, 0.5], [0, 4.2, -3.0, 5.2, 3.6, B1, MID, 0.5], [0, 3.9, 4.0, 6.4, 4.0, MID], [0, 4.4, 9.4, 6.2, 3.8, HEAD, MID, 0.3], [0, 5.4, 14.0, 4.8, 2.4, HEAD]], {"caps": "end", "skip": [Shaper.TOP]})
	# the beak in two halves, the lower one opens
	a.taper(skin, [[0, 6.8, 14.6, 4.4, 2.4, HEAD], [0, 6.5, 18.0, 3.2, 1.6, HEAD], [0, 6.4, 21.4, 2.2, 1.2, HEAD]])
	a.taper(pale, [[0, 5.2, 12.0, 4.2, 1.4, JAW], [0, 5.1, 18.0, 3.0, 1.2, JAW], [0, 5.3, 21.0, 2.0, 0.9, JAW]])
	a.detail(func() -> void:
		a.plate(cape, rows, "t", 14.0, 6.0, -0.56, 0.56, 0.5, 0.35)
		a.plate(cape2, rows, "t", 6.6, -1.6, -0.6, 0.6, 0.65, 0.35)
		a.plate(cape, rows, "t", -1.0, -7.6, -0.6, 0.6, 0.6, 0.3)
		a.plate(cape2, rows, "t", -7.0, -14.6, -0.6, 0.6, 0.55, 0.2)
		a.plate(cape, rows, "r", 8.6, -5.0, 0.24, 0.66, 0.4, 0.2, 2)
		a.plate(stripe, rows, "r", 9.4, -10.0, -0.3, 0.14, 0.4, 0.15, 3)
		a.b(a.flat(a.p[2]), 0, 11.4, 9.6, 1.6, 0.9, 1.8, HEAD) # blowhole
		a.b(cape, 3.0, 10.0, 13.0, 1.1, 0.7, 3.0, HEAD, {"twin": 1, "turn": Vector3(-0.1, -0.12, 0)}) # brow
		a.b(a.flat(a.p[2]), 2.1, 6.6, 15.6, 0.7, 0.5, 4.6, HEAD, {"twin": 1, "turn": Vector3(0.05, -0.2, 0)}) # the line of the smile
	)
	a.detail(func() -> void: a.b(a.flat(a.p[2].darkened(0.15)), 3.05, 7.9, 12.7, 0.8, 2.4, 3.0, HEAD, {"twin": 1, "turn": Vector3(0, -0.12, 0)}))
	a.eyes("s", 3.62, 9.1, 12.7, 2.2, 1.9, EYES)
	# back fin: two steps, bent back
	a.taper(cape, [[0, 10.8, 1.6, 1.6, 6.0, MID, B1, 0.3], [0, 13.6, -1.4, 1.3, 4.2, MID, B1, 0.3], [0, 16.0, -4.4, 0.9, 1.8, MID, B1, 0.3]], {"up": Vector3.BACK})
	a.taper(skin, [[2.6, 4.8, 6.2, 4.2, 1.5, FIN], [7.4, 3.0, 2.8, 3.6, 1.1, FIN]], PAIR.merged({"caps": "none"}))
	a.taper(cape, [[6.8, 3.2, 3.2, 3.6, 1.1, FIN2], [9.8, 2.2, 0.0, 2.4, 0.9, FIN2], [11.0, 1.8, -2.0, 1.0, 0.6, FIN2]], PAIR)
	a.taper(cape, [[0.2, 7.5, -17.8, 3.8, 1.4, FLUKE], [4.4, 7.7, -19.8, 3.2, 1.1, FLUKE]], PAIR)
	a.taper(cape, [[3.6, 7.7, -19.4, 3.2, 1.0, TIP], [6.6, 7.9, -21.6, 2.4, 0.9, TIP], [8.2, 8.0, -24.0, 1.0, 0.6, TIP]], PAIR)
	a.detail(func() -> void:
		a.taper(cape, [[3.2, 5.2, 7.9, 1.2, 1.9, FIN], [7.6, 3.4, 4.4, 1.0, 1.5, FIN]], PAIR)
		a.taper(stripe, [[0.9, 8.3, -17.2, 1.5, 0.6, FLUKE], [4.0, 8.4, -18.7, 1.2, 0.5, FLUKE]], ON_TOP)
	)

static func _shark(a: BeastShapes) -> void:
	var hunter: bool = a.k.has("glare")
	var c: Color = a.p[0]
	var pale := a.flat(a.p[1])
	var dark: Color = a.p[2]
	var skin := a.coat(c, {"tone": 0.04})
	var top := a.coat(dark, {"tone": 0.04})
	var step := a.coat(dark.lerp(c, 0.45), {"tone": 0.03})
	var gum := a.flat(Color("#7c3440"))
	var tooth := a.flat(BeastShapes.WHITE)
	var rows := [[0, 7.6, -18.6, 1.6, 2.4, STEM, FLUKE, 0.4], [0, 7.4, -13.0, 3.0, 4.0, STEM, B2, 0.5], [0, 7.2, -8.0, 5.0, 6.2, B2, B1, 0.5], [0, 7.2, -3.0, 6.8, 7.8, B1, MID, 0.5], [0, 7.4, 3.0, 8.0, 8.8, MID], [0, 7.6, 8.0, 7.8, 8.0, HEAD, MID, 0.5], [0, 8.2, 13.6, 6.8, 5.6, HEAD], [0, 8.6, 18.4, 4.6, 3.4, HEAD], [0, 8.6, 21.6, 2.4, 1.8, HEAD]]
	a.taper(skin, rows, {"bev": 0.45})
	a.taper(pale, [[0, 5.2, -10.0, 3.0, 2.2, B2, B1, 0.5], [0, 4.4, -3.0, 5.4, 3.4, B1, MID, 0.5], [0, 4.2, 4.0, 6.8, 4.0, MID], [0, 4.6, 9.4, 6.6, 3.6, HEAD, MID, 0.3]], {"skip": [Shaper.TOP]})
	a.taper(pale, [[0, 6.6, 9.0, 6.4, 2.2, HEAD], [0, 6.9, 14.0, 6.0, 1.8, HEAD], [0, 7.5, 20.4, 2.6, 1.2, HEAD]]) # under the snout
	a.detail(func() -> void: a.taper(gum, [[0, 5.0, 8.6, 5.6, 1.8, HEAD], [0, 5.7, 14.6, 3.8, 1.2, HEAD]]))
	a.taper(pale, [[0, 3.6, 8.0, 6.2, 1.9, JAW], [0, 4.0, 12.0, 5.4, 1.6, JAW], [0, 4.7, 15.4, 3.2, 1.2, JAW]])
	a.detail(func() -> void:
		a.plate(top, rows, "t", 20.0, 12.4, -0.5, 0.5, 0.45, 0.5)
		a.plate(step, rows, "t", 13.0, 4.6, -0.6, 0.6, 0.75, 0.4)
		a.plate(top, rows, "t", 5.2, -2.0, -0.62, 0.62, 0.7, 0.35)
		a.plate(step, rows, "t", -1.4, -8.0, -0.62, 0.62, 0.65, 0.3)
		a.plate(top, rows, "t", -7.4, -14.6, -0.62, 0.62, 0.6, 0.2)
		a.plate(step, rows, "r", 2.6, -11.0, 0.16, 0.6, 0.5, 0.2, 2)
		for i in 4: # gills: slats that overlap
			a.plate(a.flat(dark.darkened(0.12)), rows, "r", 7.6 - i * 1.25, 6.9 - i * 1.25, -0.5 + i * 0.04, 0.42, 0.55, 0.1)
		a.b(top, 3.1, 9.6, 14.0, 1.4, 0.8, 3.6, HEAD, {"twin": 1, "turn": Vector3(0.22, -0.2, 0)}) # a heavy brow
		for i in 3 + int(hunter):
			var big := 1.35 if hunter else 1.0
			a.b(tooth, 2.95 - i * 0.27, 5.7 - 0.9 * big + i * 0.16, 9.9 + i * 1.6, 0.5, 1.2 * big, 0.9, HEAD, BeastShapes.TW)
			a.b(tooth, 2.75 - i * 0.3, 4.3 + i * 0.2, 9.2 + i * 1.6, 0.45, 1.0 * big, 0.8, JAW, BeastShapes.TW)
		a.b(a.flat(dark.darkened(0.3)), 1.3, 8.0, 20.3, 0.7, 0.6, 0.9, HEAD, BeastShapes.TW) # nostrils
	)
	a.b(a.flat(dark.darkened(0.25)), 3.2, 7.4, 13.8, 0.8, 2.2, 2.8, HEAD, {"twin": 1, "turn": Vector3(0, -0.14, 0)})
	a.eyes("s", 3.7, 8.5, 13.9, 2.0, 1.8, EYES, {"eye": Color(a.k.glare), "shine": [0, 0, 0.6], "white": 0.55} if hunter else {"white": 0.3})
	a.taper(top, [[0, 10.8, 2.8, 1.8, 6.8, MID], [0, 14.4, -0.4, 1.4, 4.6, MID], [0, 17.6, -3.8, 1.0, 2.0, MID]], {"up": Vector3.BACK})
	a.taper(skin, [[2.8, 4.8, 6.0, 5.2, 1.6, FIN], [7.6, 3.0, 2.8, 4.2, 1.2, FIN]], PAIR.merged({"caps": "none"}))
	a.taper(top, [[7.0, 3.2, 3.2, 4.2, 1.2, FIN2], [11.0, 1.8, -0.6, 2.8, 0.9, FIN2], [13.0, 1.1, -3.2, 1.2, 0.6, FIN2]], PAIR)
	a.taper(top, [[0, 7.6, -17.4, 1.5, 3.4, FLUKE], [0, 11.6, -20.4, 1.3, 3.0, FLUKE]], {"up": Vector3.BACK})
	a.taper(top, [[0, 11.0, -20.0, 1.2, 3.0, TIP], [0, 15.4, -23.4, 0.9, 1.6, TIP]], {"up": Vector3.BACK})
	a.taper(top, [[0, 7.2, -17.6, 1.3, 2.8, TIPL], [0, 3.2, -20.4, 0.9, 1.4, TIPL]], {"up": Vector3.BACK})
	a.detail(func() -> void:
		a.taper(top, [[3.6, 5.3, 8.0, 1.3, 2.1, FIN], [7.8, 3.5, 4.8, 1.1, 1.6, FIN]], PAIR)
		a.taper(pale, [[3.4, 3.8, 5.0, 3.8, 0.7, FIN], [7.2, 2.4, 2.4, 3.2, 0.6, FIN]], {"twin": 1, "wing": 1, "skip": [Shaper.TOP]})
		a.b(top, 0, 9.2, -10.6, 1.0, 1.8, 2.0, B2, {"turn": Vector3(-0.4, 0, 0)})
		a.taper(skin, [[1.4, 4.8, -5.4, 2.6, 0.9, B1], [3.8, 3.6, -7.6, 1.6, 0.7, B1]], PAIR)
		a.b(skin, 0, 4.2, -11.4, 0.9, 1.6, 1.8, B2, {"turn": Vector3(0.4, 0, 0)})
	)

enum {R_BODY, R_EYES, R_TAIL, R_TAIL2, R_WING, R_WINGL, R_MID, R_MIDL, R_TIP, R_TIPL, R_HORN, R_HORNL}
## Rays fly: wings in three joints, and in front of the mouth two paddles that roll up.
static func ray(a: BeastShapes) -> void:
	a.plan = "ray"
	a.s.first_twin = R_WING
	a._scale(46.0, 0)
	var y := 3.2
	a.bones([[Vector3(0, y, 0), -1], [Vector3(0, y + 1.3, 8.6), R_BODY], [Vector3(0, y, -8.0), R_BODY], [Vector3(0, y, -14.6), R_TAIL]])
	a.pair(Vector3(4.4, y, 0), R_BODY)
	a.pair(Vector3(10.4, y, -0.8), R_WING, 1)
	a.pair(Vector3(16.6, y, -3.0), R_MID, 1)
	a.pair(Vector3(3.4, y - 0.2, 9.4), R_BODY)
	a.info = {"leg": 0.5, "size": a.k.size[2]}
	var c: Color = a.p[0]
	var light := c.lerp(a.p[1], 0.3)
	var skin := a.coat(c, {"tone": 0.05, "under": a.p[1], "low": 0.4})
	var top := a.coat(a.p[2], {"tone": 0.05})
	var patch := a.flat(a.p[1].lerp(c, 0.35))
	var rows := [[0, y, -9.0, 3.4, 2.2, R_BODY], [0, y, -5.0, 8.4, 4.4, R_BODY], [0, y + 0.2, 2.0, 10.2, 5.4, R_BODY], [0, y + 0.1, 7.6, 9.2, 4.4, R_BODY], [0, y - 0.1, 10.6, 6.6, 2.8, R_BODY]]
	a.taper(skin, rows, {"bev": 0.4})
	a.taper(skin, [[3.6, y, 0.8, 16.4, 3.2, R_WING], [11.0, y, -0.8, 12.8, 2.4, R_WING]], BROAD.merged({"caps": "none"}))
	a.taper(skin, [[10.0, y, -0.6, 12.8, 2.3, R_MID], [17.0, y + 0.1, -3.2, 8.4, 1.8, R_MID]], BROAD.merged({"caps": "none"}))
	a.taper(skin, [[16.0, y + 0.1, -2.8, 8.4, 1.7, R_TIP], [20.0, y + 0.4, -5.4, 4.8, 1.3, R_TIP], [23.0, y + 1.0, -8.6, 1.4, 0.8, R_TIP]], BROAD)
	a.b(a.flat(BeastShapes.DARK.lerp(a.p[2], 0.3)), 0, y - 1.0, 10.3, 5.0, 1.0, 1.2, R_BODY)
	a.taper(top, [[3.2, y - 0.2, 9.0, 1.7, 2.6, R_HORN], [3.6, y - 0.5, 13.0, 1.4, 2.2, R_HORN], [3.0, y - 0.8, 15.4, 1.1, 1.3, R_HORN]], {"twin": 1})
	a.detail(func() -> void:
		a.plate(top, rows, "t", 9.6, 3.2, -0.5, 0.5, 0.5, 0.3)
		a.plate(a.coat(c.lerp(a.p[2], 0.4)), rows, "t", 3.8, -2.6, -0.56, 0.56, 0.7, 0.35)
		a.plate(top, rows, "t", -2.0, -8.6, -0.6, 0.6, 0.6, 0.15)
		# pale shoulders, dark edge in front, ribs along the wing
		a.taper(patch, [[5.0, y + 1.6, 4.6, 3.0, 0.6, R_WING], [8.4, y + 1.4, 3.4, 2.4, 0.5, R_WING], [10.4, y + 1.3, 1.4, 1.2, 0.4, R_WING]], BROAD.merged({"skip": [Shaper.BOTTOM]}))
		a.taper(top, [[4.2, y, 9.4, 1.2, 2.4, R_WING], [11.0, y, 6.0, 1.1, 1.9, R_WING]], BROAD)
		a.taper(top, [[10.6, y, 6.2, 1.1, 1.8, R_MID], [17.0, y + 0.1, 1.4, 0.9, 1.4, R_MID]], BROAD)
		a.taper(a.flat(light.lerp(c, 0.4)), [[5.0, y + 1.5, -3.4, 3.4, 0.5, R_WING], [10.4, y + 1.2, -3.8, 2.8, 0.4, R_WING]], BROAD.merged({"skip": [Shaper.BOTTOM]}))
		a.taper(a.flat(light.lerp(c, 0.4)), [[11.4, y + 1.1, -4.0, 2.6, 0.5, R_MID], [16.0, y + 1.0, -5.2, 1.8, 0.4, R_MID]], BROAD.merged({"skip": [Shaper.BOTTOM]}))
		for i in 4: a.b(a.flat(a.p[1].darkened(0.35)), 2.5 + i * 0.12, y - 2.75, 5.4 - i * 1.7, 2.2, 0.5, 0.7, R_BODY, {"twin": 1, "turn": Vector3(0, 0.25, 0)})
		a.b(top, 4.4, y + 1.75, 8.3, 1.0, 0.6, 3.0, R_BODY, {"twin": 1, "turn": Vector3(0.1, -0.12, 0)})
	)
	if a.k.has("sky"): _sky_ray(a, rows, y)
	elif a.alien: # a sail in two steps
		a.taper(a.flat(a.p[2]), [[0, y + 2.4, -0.4, 1.4, 6.4, R_BODY], [0, y + 5.4, -3.0, 1.1, 4.4, R_BODY], [0, y + 7.6, -5.6, 0.8, 1.8, R_BODY]], {"up": Vector3.BACK})
	a.eyes("s", 4.78, y + 1.1, 8.2, 2.2, 1.7, R_EYES, {"eye": Color(a.k.sky), "shine": [0.0, 0.0, 0.8]} if a.k.has("sky") else {})
	a.taper(top, [[0, y, -8.0, 2.0, 1.6, R_TAIL], [0, y + 0.1, -15.0, 1.2, 1.1, R_TAIL]], {"up": Vector3.UP})
	a.taper(top, [[0, y + 0.1, -14.4, 1.2, 1.1, R_TAIL2], [0, y + 0.3, -23.6, 0.6, 0.6, R_TAIL2]], {"up": Vector3.UP})
	a.b(top, 0, y + 0.6, -8.6, 0.9, 1.7, 2.0, R_TAIL, {"turn": Vector3(-0.4, 0, 0)})

## Rays of the clouds: lights on the wings, feathers of skysilk at their ends, and a long tail with a fan.
static func _sky_ray(a: BeastShapes, rows: Array, y: float) -> void:
	var light := a.glow(Color(a.k.sky), 0.9, {"tone": 0.0})
	var silk := a.flat(a.p[1])
	for q in [[6.0, 0.4, 1.62, R_WING], [8.6, -0.8, 1.42, R_WING], [12.4, -1.8, 1.2, R_MID], [15.2, -3.0, 1.0, R_MID]]: a.b(light, q[0], y + q[2] - 0.25, q[1], 1.3, 0.5, 1.9, q[3], {"twin": 1, "turn": Vector3(0, 0.5, 0)})
	a.plate(light, rows, "t", 1.6, -1.8, -0.12, 0.12, 0.95, 0.9)
	a.taper(silk, [[17.0, y, -6.6, 3.2, 0.5, R_TIP], [22.6, y + 0.5, -11.4, 1.4, 0.35, R_TIP]], BROAD)
	a.taper(silk, [[11.2, y - 0.1, -6.6, 3.0, 0.5, R_MID], [14.4, y, -11.6, 1.2, 0.35, R_MID]], BROAD)
	a.taper(a.flat(a.p[2]), [[0, y + 0.3, -23.0, 0.7, 0.7, R_TAIL2], [0, y + 0.6, -33.0, 0.5, 0.5, R_TAIL2]], {"up": Vector3.UP})
	a.b(light, 0, y + 0.3, -34.0, 0.9, 0.9, 2.6, R_TAIL2)
	a.taper(silk, [[0.2, y + 0.5, -31.0, 2.6, 0.4, R_TAIL2], [3.4, y + 0.7, -35.0, 1.0, 0.3, R_TAIL2]], {"twin": 0, "wing": 1})
