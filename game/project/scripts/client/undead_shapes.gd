class_name UndeadShapes
extends MonsterShapes
## Those who used to be people: "zombie" (built like a player, in what is left of their clothes) and "skeleton" (with a bow).
## "wear" in the data says what is special about them: rags, bloom (overgrown), suit (a space suit), frost, char, crystal.
## colors: skin or bone, shirt, what glows, trousers. Same bones as the shades, see MonsterMoves._undead.

const BODIES := ["zombie", "skeleton"]

func build(kind: Dictionary, _bald := false, _coat := 0) -> BeastShapes:
	k = kind
	for c in k.colors: p.append(Color(c))
	alien = k.get("planet", "") != "earth"
	plan = "undead"
	s.first_twin = H_ARM
	_scale(34.0)
	bones([[Vector3(0, 12, 0), -1], [Vector3(0, 13.0, 0), H_HIP], [Vector3(0, 24, 0.2), H_CHEST], [Vector3(0, 28.6, 4.4), H_HEAD]])
	pair(Vector3(5.6, 23.0, 0), H_CHEST)
	pair(Vector3(6.2, 17.4, 0), H_ARM, 1)
	pair(Vector3(2.3, 12, 0), H_HIP)
	pair(Vector3(2.4, 6.0, 0), H_LEG, 1)
	info = {"leg": 12.0 * px, "size": k.size[1], "bow": k.body == "skeleton", "stiff": k.get("wear", "") in ["suit", "frost"]}
	if k.body == "skeleton": _bones()
	else: _corpse()
	_wear(k.get("wear", ""))
	s.finish()
	return self

func _corpse() -> void:
	var suit: bool = k.get("wear", "") == "suit"
	var skin := coat(p[0], {"tone": 0.07})
	var sore := flat(p[0].darkened(0.28))
	var shirt := coat(p[1], {"tone": 0.05})
	var worn := flat(p[1].darkened(0.22))
	var legs := coat(p[3], {"tone": 0.05})
	# body: a shirt with holes, the skin shows through
	taper(shirt, [[0, 12.6, 0, 8.0, 5.0, H_CHEST], [0, 18.0, 0, 8.6, 5.2, H_CHEST], [0, 24.0, 0, 9.4, 5.4, H_CHEST]], {"up": Vector3.BACK})
	b(worn, 0, 23.2, 0, 6.4, 1.4, 6.0, H_CHEST)
	b(legs, 0, 11.2, 0, 8.4, 2.4, 5.2, H_HIP)
	if not suit:
		b(skin, -1.9, 17.2, 2.35, 3.4, 3.6, 0.8, H_CHEST, {"turn": Vector3(0, 0, 0.2)})
		for i in 2: b(sore, -1.9, 18.0 + i * 1.4, 2.7, 2.6, 0.5, 0.5, H_CHEST)
		for q in [[-3.2, 1.8], [-0.4, 2.8], [2.9, 1.6]]: b(shirt, q[0], 12.8 - q[1], 2.2, 2.2, q[1], 0.9, H_CHEST) # the torn hem
	# head: a player's head, tipped over, with a jaw that hangs
	b(skin, 0, 24.6, 0.2, 8.2, 8.0, 8.0, H_HEAD)
	if not suit:
		b(sore, 0, 25.2, 4.1, 4.8, 1.9, 0.5, H_HEAD)
		for x in [-1.5, 0.2, 1.7]: b(flat(Color("#e9dfc4")), x, 26.2, 4.35, 0.8, 0.9, 0.4, H_HEAD)
		b(sore, 2.6, 30.0, 4.05, 1.7, 2.0, 0.3, H_HEAD, {"turn": Vector3(0, 0, 0.3)})
		var hair := flat(p[3].darkened(0.35).lerp(Color("#3a3028"), 0.5))
		b(hair, -0.8, 31.6, -0.6, 7.4, 1.6, 7.4, H_HEAD)
		b(hair, 0.4, 26.2, -4.0, 7.6, 6.2, 1.0, H_HEAD)
		b(hair, -4.2, 28.0, -1.2, 0.9, 4.2, 4.6, H_HEAD)
		b(hair, -2.4, 31.2, 3.6, 2.6, 1.4, 1.2, H_HEAD, {"turn": Vector3(0.1, 0, 0.2)})
	s.plate({"c": p[2], "fine": 2.0}.merged(lit(0.7)), v(1.9, 28.7, 4.32), Vector3.BACK, Vector3.UP, 1.9 * px, 1.7 * px, H_EYES, 1)
	# arms: one sleeve is gone
	var glove := legs if suit else skin
	b(shirt, 6.3, 17.2, 0, 3.9, 6.6, 4.4, H_ARM, TW)
	b(shirt if suit else skin, 6.3, 13.8, 0, 3.4, 3.8, 3.8, H_HAND, TW)
	b(glove, 6.3, 11.2, 0.1, 3.7, 2.9, 4.1, H_HAND, TW)
	if not suit:
		b(worn, 6.3, 16.6, 0, 4.4, 1.2, 4.8, H_ARM)
		b(skin, -6.3, 17.4, 0, 4.3, 3.2, 4.8, H_ARML)
		b(shirt, -6.4, 20.0, 0, 4.4, 1.6, 4.9, H_ARML, {"turn": Vector3(0, 0, 0.14)})
	# legs: a torn knee, one shoe
	b(legs, 2.35, 5.8, 0, 4.1, 6.4, 4.7, H_LEG, TW)
	b(legs, 2.4, 1.6, 0, 3.8, 4.8, 4.4, H_SHIN, TW)
	var shoe := flat(Color("#3a3440"))
	b(shoe, 2.4, 0, 0.7, 4.0, 1.9, 5.8, H_SHIN)
	b(shoe if suit else skin, -2.4, 0, 0.6, 3.6, 1.8, 5.2, H_SHINL)
	if not suit: b(skin, -2.4, 5.4, 2.1, 2.8, 2.4, 0.9, H_SHINL)

func _bones() -> void:
	var bone := coat(p[0], {"tone": 0.06})
	var old := flat(p[0].darkened(0.2))
	var gap := flat(p[1].darkened(0.35))
	# spine, ribs, hips: open in between
	b(old, 0, 12.0, -0.6, 2.2, 12.6, 2.2, H_CHEST)
	b(bone, 0, 11.4, 0, 6.6, 2.4, 3.8, H_HIP)
	b(old, 0, 10.0, 0.4, 2.6, 1.8, 2.8, H_HIP)
	for i in 3:
		var y := 16.4 + i * 2.5
		var w: float = [6.6, 7.8, 8.6][i]
		b(bone, 0, y, 2.0, w, 1.4, 1.2, H_CHEST)
		b(bone, w * 0.5 - 0.6, y, 0.0, 1.2, 1.4, 4.4, H_CHEST, {"twin": 0})
		b(bone, -w * 0.5 + 0.6, y, 0.0, 1.2, 1.4, 4.4, H_CHEST, {"twin": 0})
	b(bone, 0, 23.2, 0, 10.4, 1.5, 2.6, H_CHEST)
	b(old, 0, 15.8, 2.5, 1.5, 7.6, 0.8, H_CHEST)
	# skull
	b(bone, 0, 26.4, 0, 8.2, 6.4, 8.0, H_HEAD)
	b(bone, 0, 24.4, 1.0, 5.8, 2.2, 5.6, H_HEAD)
	b(gap, 0, 27.3, 4.05, 1.2, 1.4, 0.3, H_HEAD)
	b(gap, 0, 25.4, 3.85, 4.6, 0.6, 0.3, H_HEAD)
	for x in [-1.6, 0.0, 1.6]: b(gap, x, 24.7, 3.85, 0.4, 1.8, 0.3, H_HEAD)
	for x in [2.1, -2.1]: b(gap, x, 28.4, 3.95, 2.7, 2.6, 0.3, H_HEAD)
	s.plate({"c": p[2], "fine": 2.0}.merged(lit()), v(2.1, 29.6, 4.18), Vector3.BACK, Vector3.UP, 1.3 * px, 1.3 * px, H_EYES, 1)
	# arms and legs: thin, with thick joints
	b(bone, 6.0, 17.4, 0, 1.9, 6.0, 1.9, H_ARM, TW)
	b(old, 6.0, 21.8, 0, 2.7, 2.4, 2.7, H_ARM, TW)
	b(bone, 6.1, 12.4, 0, 1.8, 5.0, 1.8, H_HAND, TW)
	b(old, 6.1, 10.6, 0.1, 2.6, 2.4, 3.0, H_HAND, TW)
	b(bone, 2.3, 6.4, 0, 2.1, 5.8, 2.1, H_LEG, TW)
	b(old, 2.35, 5.0, 0.2, 2.8, 2.2, 2.8, H_SHIN, TW)
	b(bone, 2.4, 1.0, 0, 2.0, 4.6, 2.0, H_SHIN, TW)
	b(old, 2.4, 0, 0.9, 2.8, 1.3, 5.0, H_SHIN, TW)
	# the bow in the left hand, and arrows on the back
	var wood := flat(p[3])
	b(wood, -6.2, 9.8, 2.2, 1.2, 1.3, 4.6, H_HANDL)
	taper(wood, [[-6.2, 10.4, 4.0, 1.3, 1.5, H_HANDL], [-6.2, 10.4 + 5.4, 3.0, 1.1, 1.2, H_HANDL], [-6.2, 10.4 + 9.0, 0.0, 0.8, 0.8, H_HANDL]], {"up": Vector3.BACK})
	taper(wood, [[-6.2, 10.4, 4.0, 1.3, 1.5, H_HANDL], [-6.2, 10.4 - 5.4, 3.0, 1.1, 1.2, H_HANDL], [-6.2, 10.4 - 9.0, 0.0, 0.8, 0.8, H_HANDL]], {"up": Vector3.BACK})
	b(flat(Color("#e8e2d4")), -6.2, 1.4, 0.1, 0.35, 18.0, 0.35, H_HANDL)
	b(wood, 1.6, 14.6, -3.0, 3.0, 8.0, 2.4, H_CHEST, {"turn": Vector3(0, 0, 0.35)})
	for x in [-0.4, 0.8]: b(flat(p[2].lerp(Color.WHITE, 0.4)), x, 22.2, -3.0, 0.9, 2.4, 0.9, H_CHEST, {"turn": Vector3(0, 0, 0.35)})

func _wear(what: String) -> void:
	match what:
		"rags": # what is left of a cloak
			var cloth := coat(p[1], {"tone": 0.05})
			b(cloth, 3.6, 21.8, 0, 4.4, 3.2, 5.2, H_CHEST, {"turn": Vector3(0, 0, -0.2)})
			b(cloth, 0, 9.0, 2.0, 5.4, 4.0, 0.8, H_HIP)
			b(cloth, 0, 8.0, -2.0, 6.0, 5.0, 0.8, H_HIP)
		"bloom": # mushrooms grow on it, and one covers half of the head
			var stalk := flat(Color("#e8dcc8"))
			for q in [[3.0, 32.0, -0.6, 1.4, 2.0, 5.4, H_HEAD], [-2.6, 32.2, 1.4, 1.0, 1.2, 3.4, H_HEAD], [5.0, 24.0, -1.0, 1.0, 1.6, 4.0, H_CHEST], [-4.4, 23.8, -1.6, 0.9, 1.0, 3.0, H_CHEST]]:
				b(stalk, q[0], q[1], q[2], q[3], q[4], q[3], q[6])
				b(gem(0.55), q[0], q[1] + q[4] - 0.2, q[2], q[5], 1.4, q[5], q[6])
				b(gem(0.55), q[0], q[1] + q[4] + 1.0, q[2], q[5] * 0.6, 1.0, q[5] * 0.6, q[6])
		"suit": # a helmet with a broken visor, a pack, a hose
			var shell := coat(p[1], {"tone": 0.04})
			var trim := flat(p[3])
			b(shell, 0, 24.0, -0.4, 10.0, 9.8, 9.6, H_HEAD)
			b(flat(Color("#1d2030")), 0, 25.8, 4.2, 7.8, 6.2, 0.7, H_HEAD)
			for q in [[-2.2, 29.4, 2.6, 0.6], [-0.8, 27.9, 0.4, -0.7], [0.9, 27.2, 2.6, 0.4]]: b(flat(Color("#aab6c8")), q[0], q[1], 4.6, 0.4, 1.9 + q[2] * 0.3, 0.3, H_HEAD, {"turn": Vector3(0, 0, q[3])})
			s.plate({"c": p[2], "fine": 2.0}.merged(lit()), v(1.9, 28.9, 4.62), Vector3.BACK, Vector3.UP, 1.9 * px, 1.2 * px, H_EYES, 1)
			b(trim, 0, 23.2, 0, 8.6, 1.4, 7.4, H_CHEST)
			b(shell, 0, 14.6, -4.0, 7.4, 9.0, 3.4, H_CHEST)
			b(trim, 0, 16.4, 2.6, 4.4, 2.8, 0.9, H_CHEST)
			b(gem(0.7), -1.0, 17.2, 3.1, 1.2, 1.2, 0.3, H_CHEST)
			b(trim, 6.3, 16.8, 0, 4.3, 1.1, 4.8, H_ARM, TW)
			b(trim, 2.4, 6.0, 0, 4.4, 1.1, 5.0, H_LEG, TW)
		"frost": # ice on the shoulders, the head and one arm
			var ice := gem(0.25)
			for q in [[2.0, 32.0, 0.0, 1.6, 4.0, -0.2, H_HEAD], [-0.8, 32.2, -1.4, 1.3, 2.8, 0.15, H_HEAD], [-2.8, 31.8, 0.6, 1.2, 2.2, 0.35, H_HEAD], [5.4, 23.6, 0, 1.8, 3.6, -0.4, H_CHEST], [-5.2, 23.6, -0.4, 1.6, 2.6, 0.4, H_CHEST], [0.6, 20.0, -3.4, 2.0, 4.4, 0.1, H_CHEST]]:
				b(ice, q[0], q[1], q[2], q[3], q[4], q[3], q[6], {"turn": Vector3(-0.1, 0, q[5])})
			b(ice, 6.3, 10.6, 0.2, 4.6, 5.0, 5.0, H_HAND)
		"char": # embers between the bones
			b(gem(0.9), 0, 16.0, 0.2, 4.4, 6.0, 2.6, H_CHEST)
			for q in [[1.8, 32.6, 0.6, 1.4, 2.2], [-0.4, 32.6, -1.0, 1.7, 3.2], [-2.2, 32.6, 0.8, 1.2, 1.7]]: b(gem(0.95), q[0], q[1], q[2], q[3], q[4], q[3], H_HEAD)
		"crystal":
			for q in [[2.2, 32.4, -0.4, 1.6, 3.4, -0.3, H_HEAD], [-1.0, 32.6, -1.0, 1.8, 4.6, 0.1, H_HEAD], [4.6, 24.2, 0, 1.7, 3.4, -0.4, H_CHEST], [-4.6, 24.2, 0, 1.7, 2.8, 0.4, H_CHEST]]:
				b(gem(0.6), q[0], q[1], q[2], q[3], q[4], q[3], q[6], {"turn": Vector3(0, 0, q[5])})
