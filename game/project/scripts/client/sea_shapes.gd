class_name SeaShapes
extends RefCounted
## The big animals of the sea, built in layers with the words of BeastShapes: a plain body that bends (what is left of it far away)
## and on it plates, brows, grooves and ridges that are only drawn from near. SeaMoves moves them.

enum {MID, HEAD, EYES, JAW, B1, B2, STEM, FLUKE, FIN, FINL, FIN2, FIN2L, TIP, TIPL}

static func whale(a: BeastShapes) -> void:
	a.plan = "whale"
	a.s.first_twin = FIN
	a.info = {"leg": 0.5, "side": false, "fast": a.k.size[2], "size": a.k.size[1]}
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
	a.taper(a.flat(pale.darkened(0.04)), [[0, 8.8, 34.0, 6.0, 1.2, JAW], [0, 8.8, 35.4, 5.6, 1.2, JAW]])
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
	a.eyes("s", 7.46, 10.5, 18.9, 3.0, 2.3, EYES)
	# back fin in two steps
	a.taper(top, [[0, 13.0, -14.6, 1.8, 5.0, B1, B2, 0.5], [0, 16.6, -18.4, 1.2, 2.4, B1, B2, 0.5]], {"caps": "end", "up": Vector3.BACK})
	# long arms with two joints, pale below
	var arm := a.flat(c.lerp(light, 0.15))
	a.taper(arm, [[5.8, 6.0, 9.0, 8.4, 2.4, FIN], [15.0, 3.5, 3.8, 7.4, 1.8, FIN]], {"twin": 1, "wing": 1, "caps": "none"})
	a.taper(arm, [[13.8, 3.8, 4.4, 7.4, 1.7, FIN2], [21.0, 1.9, -1.8, 6.0, 1.3, FIN2], [25.0, 1.0, -6.4, 2.8, 0.8, FIN2]], {"twin": 1, "wing": 1, "caps": "end"})
	a.detail(func() -> void:
		a.taper(top, [[7.0, 6.2, 12.2, 1.9, 2.9, FIN], [15.2, 4.0, 7.0, 1.7, 2.3, FIN]], {"twin": 1, "wing": 1})
		a.taper(top, [[14.8, 4.0, 7.2, 1.7, 2.3, FIN2], [22.4, 2.2, 0.2, 1.5, 1.7, FIN2]], {"twin": 1, "wing": 1})
		a.taper(a.flat(light), [[8.6, 6.6, 7.6, 3.8, 1.0, FIN], [13.4, 5.2, 4.8, 3.6, 0.8, FIN]], {"twin": 1, "wing": 1, "skip": [Shaper.BOTTOM]})
		a.taper(a.flat(light), [[15.4, 4.3, 2.8, 3.6, 0.8, FIN2], [20.4, 2.8, -2.0, 2.8, 0.6, FIN2]], {"twin": 1, "wing": 1, "skip": [Shaper.BOTTOM]})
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
