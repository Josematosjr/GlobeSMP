class_name MonsterShapes
extends BeastShapes
## The bodies of enemies and sea monsters, in the same words and the same style as the animals (BeastShapes): chunky boxes,
## flat colours, few marks. What glows is little and means something: eyes, claws, a stinger.
## "body" in the data picks the plan here; enemies that are built like an animal (variant_of) get their extras at the end.
## p[0] main colour, p[1] second, p[2] what glows, p[3] teeth, horns and claws. MonsterMoves moves them.

const PLANS := ["shade", "caster", "bug", "scorpion", "croc", "bat", "leviathan", "kraken", "serpent"]
const LIKE := ["panther", "brute", "golem", "hound"] ## four-legged ones with extras, see _extras()

static func of(k_: Dictionary) -> BeastShapes: return SkyShapes.new() if k_.body in SkyShapes.BODIES or k_.get("like", "") in SkyShapes.KIN else DummyShapes.new() if k_.body in DummyShapes.BODIES else UndeadShapes.new() if k_.body in UndeadShapes.BODIES else MonsterShapes.new() if k_.body in PLANS or k_.get("like", "") in LIKE else BeastShapes.new()

func build(kind: Dictionary, bald := false, coat_ := 0) -> BeastShapes:
	if kind.body not in PLANS: return super(kind, bald, coat_)
	k = kind
	for c in k.colors: p.append(Color(c))
	alien = k.get("planet", "") != "earth"
	match k.body:
		"shade", "caster": _shade(k.body == "caster")
		"bug", "scorpion": _bug(k.body == "scorpion")
		"croc": _croc()
		"bat": _bat()
		"leviathan": _leviathan()
		"kraken": _kraken()
		"serpent": _serpent()
	s.finish()
	return self

func lit(k_ := 0.95) -> Dictionary: return {"eye": p[2], "white": 1.0, "shine": [0.0, 0.0, k_]}
func gem(k_ := 0.8) -> Dictionary: return glow(p[2], k_, {"tone": 0.0, "tip": p[2].lightened(0.35), "tip0": 0.75})

# ------------------------------------------------------------------ on two legs, all shadow
enum {H_HIP, H_CHEST, H_HEAD, H_EYES, H_ARM, H_ARML, H_HAND, H_HANDL, H_LEG, H_LEGL, H_SHIN, H_SHINL}
func _shade(robe: bool) -> void:
	plan = "shade"
	s.first_twin = H_ARM
	_scale(38.0)
	bones([[Vector3(0, 15, 0), -1], [Vector3(0, 17.5, 0), H_HIP], [Vector3(0, 28, 1.6), H_CHEST], [Vector3(0, 32, 5.6), H_HEAD]])
	pair(Vector3(7.0, 26.4, 0.6), H_CHEST)
	pair(Vector3(8.4, 18.0, 0.0), H_ARM, 1)
	pair(Vector3(2.7, 14.4, 0), H_HIP)
	pair(Vector3(2.9, 7.6, 0.4), H_LEG, 1)
	info = {"leg": 14.4 * px, "size": k.size[1], "robe": robe}
	var skin := coat(p[0], {"tone": 0.09})
	var dark := coat(p[1], {"tone": 0.05})
	# chest and shoulders, leaning forward
	taper(skin, [[0, 16.0, 0, 7.2, 5.2, H_CHEST], [0, 20.0, 0.2, 9.0, 6.0, H_CHEST], [0, 27.6, 0.8, 12.6, 7.6, H_CHEST]], {"up": Vector3.BACK})
	b(dark, 6.8, 24.6, 0.4, 5.0, 5.0, 6.6, H_CHEST, TW)
	b(dark, 7.6, 29.0, -0.2, 2.2, 3.4, 2.6, H_CHEST, {"twin": 1, "turn": Vector3(-0.2, 0, -0.35)})
	for q in [[0.0, 22.8, 1.5, 4.2], [1.9, 21.0, 1.1, 2.6], [-1.7, 24.8, 1.1, 2.4]]: b(gem(0.55), q[0], q[1], 3.9, q[2], q[3], 0.9, H_CHEST, {"turn": Vector3(0.12, 0, 0.5)})
	# head: a hood of shadow with two slanted eyes
	b(skin, 0, 27.4, 2.2, 8.4, 8.6, 8.0, H_HEAD)
	b(dark, 0, 34.4, 1.2, 9.2, 2.4, 7.4, H_HEAD)
	b(dark, 4.2, 28.6, 1.0, 1.6, 7.0, 6.6, H_HEAD, TW)
	if robe:
		b(flat(p[3]), 3.6, 35.4, 0.8, 1.8, 3.4, 1.8, H_HEAD, {"twin": 1, "turn": Vector3(-0.3, 0, -0.45)})
		b(flat(p[3].lightened(0.15)), 5.2, 37.8, -0.4, 1.3, 3.2, 1.3, H_HEAD, {"twin": 1, "turn": Vector3(-0.3, 0, 0.1)})
	else: b(dark, 2.8, 36.0, 0.0, 1.6, 2.6, 2.4, H_HEAD, {"twin": 1, "turn": Vector3(-0.35, 0, -0.2)})
	s.plate({"c": p[2], "fine": 2.0}.merged(lit()), v(2.1, 31.6, 6.32), Vector3.BACK, Vector3(0.28, 1, 0), 2.7 * px, 1.7 * px, H_EYES, 1)
	# long arms and hands that glow
	b(skin, 8.0, 17.6, 0.4, 3.2, 8.6, 3.6, H_ARM, TW)
	taper(dark, [[8.4, 18.6, 0.2, 3.4, 3.8, H_HAND], [8.6, 10.6, 0.8, 4.4, 4.6, H_HAND]], {"twin": 1, "up": Vector3.BACK})
	b(flat(p[2].darkened(0.25), {"shine": [0, 0, 0.5]}), 8.6, 8.8, 0.9, 3.8, 2.4, 3.8, H_HAND, TW)
	for q in [[7.2, 1.9], [9.0, 2.4], [10.2, 0.6]]: b(gem(0.9), q[0], 5.4, q[1], 1.1, 4.0, 1.2, H_HAND, {"twin": 1, "turn": Vector3(-0.2, 0, 0)})
	if robe:
		taper(skin, [[0, 3.0, -1.0, 12.6, 11.0, H_HIP], [0, 9.0, -0.4, 10.4, 8.8, H_HIP], [0, 17.0, 0, 7.6, 5.8, H_HIP]], {"up": Vector3.BACK})
		for q in [[4.4, 3.4, 2.4], [1.4, 4.0, 4.0], [4.6, -4.4, 3.2], [1.6, -5.2, 4.6]]: b(dark, q[0], 3.4 - q[2], q[1], 2.6, q[2], 1.6, H_HIP, TW)
		b(gem(0.5), 0, 13.6, 2.9, 8.0, 1.2, 0.8, H_HIP)
		return
	b(dark, 0, 13.0, 0, 7.6, 4.0, 5.4, H_HIP)
	b(dark, 0, 8.6, 2.8, 3.6, 5.4, 1.0, H_HIP)
	b(dark, 0, 7.8, -2.8, 4.6, 6.2, 1.0, H_HIP)
	b(skin, 2.7, 7.0, 0, 3.8, 8.0, 4.2, H_LEG, TW)
	b(skin, 2.9, 1.8, 0.2, 3.2, 6.4, 3.6, H_SHIN, TW)
	b(dark, 2.9, 0, 0.9, 3.8, 2.0, 5.4, H_SHIN, TW)

# ------------------------------------------------------------------ six legs and a shell
enum {X_BODY, X_HEAD, X_EYES, X_T1, X_T2, X_T3, X_T4, X_CLAW, X_CLAWL, X_PINCH, X_PINCHL, X_L1, X_L1L, X_L2, X_L2L, X_L3, X_L3L, X_L4, X_L4L}
func _bug(stings: bool) -> void:
	plan = "bug"
	s.first_twin = X_CLAW
	_scale(30.0 if stings else 26.0, 0)
	var c := p[0] as Color
	var tail := [Vector3(0, 8.0, -11.0), Vector3(0, 13.0, -15.4), Vector3(0, 20.0, -15.6), Vector3(0, 25.6, -11.0)]
	bones([[Vector3(0, 7.0, 0), -1], [Vector3(0, 7.0, 8.0), X_BODY], [Vector3(0, 9.6, 11.0), X_HEAD], [tail[0], X_BODY], [tail[1], X_T1], [tail[2], X_T2], [tail[3], X_T3]])
	pair(Vector3(5.0, 6.0, 9.0) if stings else Vector3(2.4, 5.6, 12.4), X_BODY if stings else X_HEAD)
	pair(Vector3(10.4, 6.0, 14.6) if stings else Vector3(3.0, 5.6, 14.6), X_CLAW, 1)
	for i in 4: pair(Vector3(4.6, 6.4, 6.0 - i * 3.8), X_BODY)
	info = {"leg": 7.0 * px, "size": k.size[1], "stings": stings}
	var shell := coat(c, {"tone": 0.08, "under": p[1], "low": 0.25})
	var limb := flat(p[1], {"tone": 0.05})
	var hard := flat(p[3])
	if stings:
		b(shell, 0, 4.4, 6.4, 11.0, 5.6, 7.0, X_BODY)
		for i in 3: b(coat([c, c.lightened(0.07)][i % 2], {"tone": 0.05, "under": p[1], "low": 0.25}), 0, 4.6 + [0.6, 0.4, 0.0][i], 1.4 - i * 4.2, [11.8, 11.2, 9.4][i], [6.2, 5.8, 5.0][i], 4.8, X_BODY)
		b(coat(c.lightened(0.05)), 0, 9.6, 7.0, 7.0, 1.2, 4.0, X_BODY)
		s.plate({"c": p[2], "fine": 2.0}.merged(lit()), v(2.4, 8.4, 9.98), Vector3.BACK, Vector3.UP, 1.9 * px, 1.7 * px, X_BODY, 0)
		s.plate({"c": p[2], "fine": 2.0}.merged(lit()), v(-2.4, 8.4, 9.98), Vector3.BACK, Vector3.UP, 1.9 * px, 1.7 * px, X_BODY, 0)
		b(hard, 1.5, 4.6, 10.6, 1.5, 2.2, 1.8, X_BODY, TW)
		# claws
		b(limb, 7.4, 5.0, 10.4, 3.0, 3.0, 6.6, X_CLAW, {"twin": 1, "turn": Vector3(0, 0.75, 0)})
		b(shell, 10.8, 4.0, 15.6, 5.4, 5.4, 6.4, X_CLAW, TW)
		b(coat(c.lightened(0.08)), 9.2, 4.6, 20.4, 1.9, 4.2, 5.0, X_CLAW, {"twin": 1, "turn": Vector3(0, 0.12, 0)})
		b(coat(c.lightened(0.08)), 12.6, 4.6, 20.2, 1.9, 4.2, 5.0, X_PINCH, {"twin": 1, "turn": Vector3(0, -0.16, 0)})
		# the tail comes over the back
		var way := tail + [Vector3(0, 26.6, -3.8)]
		for i in 4:
			var w: float = [5.6, 5.0, 4.4, 4.6][i]
			var a: Vector3 = way[i]; var e: Vector3 = way[i + 1]
			var d := (e - a).normalized() * 0.7
			taper(coat([c, c.lightened(0.07)][i % 2], {"tone": 0.05}), [[0, a.y - d.y, a.z - d.z, w, w, X_T1 + i], [0, e.y + d.y, e.z + d.z, w - 0.6, w - 0.6, X_T1 + i]])
		taper(gem(0.85), [[0, 26.4, -3.2, 2.8, 2.8, X_T4], [0, 24.4, -0.4, 1.9, 1.9, X_T4], [0, 21.0, 0.6, 0.7, 0.7, X_T4]])
	else:
		taper(shell, [[0, 7.4, -11.0, 7.0, 5.0, X_BODY], [0, 8.6, -7.0, 12.6, 9.4, X_BODY], [0, 8.8, 2.0, 13.6, 10.0, X_BODY], [0, 7.8, 7.0, 10.4, 7.0, X_BODY]])
		for q in [[13.0, 1.6, 5.0], [12.8, -3.6, 6.2], [11.4, -8.4, 4.4]]: b(hard, 0, q[0] - 0.6, q[1], 2.0, q[2] * 0.7, 2.6, X_BODY, {"turn": Vector3(-0.5, 0, 0)})
		for q in [[1.6], [-4.0]]: b(hard, 5.4, 11.6, q[0], 1.6, 3.0, 2.0, X_BODY, {"twin": 1, "turn": Vector3(-0.4, 0, -0.6)})
		b(gem(0.45), 6.7, 7.4, -1.0, 0.8, 1.6, 5.0, X_BODY, TW)
		b(coat(p[1].lerp(c, 0.4)), 0, 4.2, 9.6, 8.6, 7.0, 6.4, X_HEAD)
		for q in [[2.5, 9.0, 2.3], [1.0, 7.0, 1.3], [3.4, 6.8, 1.1]]: s.plate({"c": p[2], "fine": 2.0}.merged(lit()), v(q[0], q[1], 12.92), Vector3.BACK, Vector3.UP, q[2] * px, q[2] * 0.9 * px, X_HEAD, 0)
		for q in [[2.5, 9.0, 2.3], [1.0, 7.0, 1.3], [3.4, 6.8, 1.1]]: s.plate({"c": p[2], "fine": 2.0}.merged(lit()), v(-q[0], q[1], 12.92), Vector3.BACK, Vector3.UP, q[2] * px, q[2] * 0.9 * px, X_HEAD, 0)
		b(hard, 3.4, 4.0, 14.2, 1.7, 2.0, 4.0, X_CLAW, {"twin": 1, "turn": Vector3(0, 0.3, 0)})
		b(hard, 2.6, 4.2, 17.2, 1.3, 1.5, 3.4, X_CLAW, {"twin": 1, "turn": Vector3(0, -0.6, 0)})
	for i in 4:
		var z := 6.0 - i * 3.8
		var bone := X_L1 + i * 2
		var a: float = [-0.55, -0.12, 0.3, 0.75][i]
		var way := Vector3(cos(a), 0, -sin(a))
		var from := Vector3(4.4, 6.8, z)
		var bend := from + way * 6.6 + Vector3(0, 3.6, 0)
		var foot := from + way * 10.4
		s.loft(limb, [Shaper.at(from.x * px, from.y * px, from.z * px, px * 1.1, px * 1.1, bone), Shaper.at(bend.x * px, bend.y * px, bend.z * px, px * 1.2, px * 1.2, bone)], TW)
		s.loft(flat(c), [Shaper.at(bend.x * px, (bend.y + 0.6) * px, bend.z * px, px * 1.35, px * 1.35, bone), Shaper.at(foot.x * px, 0, foot.z * px, px * 0.6, px * 0.6, bone)], TW)

# ------------------------------------------------------------------ crocodiles and lurkers
enum {O_BODY, O_CHEST, O_HEAD, O_EYES, O_JAW, O_T1, O_T2, O_T3, O_F, O_FL, O_B, O_BL}
func _croc() -> void:
	plan = "croc"
	s.first_twin = O_F
	_scale(74.0, 2)
	var c := p[0] as Color
	bones([[Vector3(0, 7, -2), -1], [Vector3(0, 7, 4), O_BODY], [Vector3(0, 7.6, 14), O_CHEST], [Vector3(0, 12.0, 18.0), O_HEAD], [Vector3(0, 6.4, 15.6), O_HEAD], [Vector3(0, 7, -11), O_BODY], [Vector3(0, 6.4, -20), O_T1], [Vector3(0, 5.8, -28), O_T2]])
	pair(Vector3(6.0, 6.0, 8.0), O_CHEST)
	pair(Vector3(6.0, 6.0, -8.0), O_BODY)
	info = {"leg": 6.0 * px, "size": k.size[1]}
	var hide := coat(c, {"tone": 0.09, "under": p[1], "low": 0.26})
	var top := coat(c.darkened(0.12), {"tone": 0.05})
	var tooth := flat(p[3])
	b(hide, 0, 2.6, -4.4, 13.6, 8.2, 14.4, O_BODY)
	b(hide, 0, 2.8, 7.4, 12.6, 8.0, 11.2, O_CHEST)
	taper(hide, [[0, 7.0, 11.6, 10.4, 7.2, O_CHEST], [0, 7.6, 16.0, 9.2, 6.8, O_HEAD]], {"caps": "none"})
	# tail
	taper(hide, [[0, 6.8, -11.0, 12.0, 7.6, O_BODY], [0, 6.4, -20.6, 7.6, 6.0, O_T1]], {"caps": "none"})
	taper(hide, [[0, 6.4, -20.0, 7.8, 6.2, O_T1], [0, 5.8, -28.6, 4.8, 4.8, O_T2]], {"caps": "end"})
	taper(hide, [[0, 5.8, -28.0, 5.0, 5.0, O_T2], [0, 5.4, -39.0, 1.6, 2.6, O_T3]], {"caps": "end"})
	# rows of scales
	for q in [[9.4, 2.8, O_CHEST], [4.6, 3.0, O_CHEST], [-0.6, 3.2, O_BODY], [-5.6, 3.2, O_BODY], [-10.4, 2.8, O_BODY]]: b(top, 2.9, 10.2, q[0], 2.8, q[1] - 0.8, 3.2, q[2], {"twin": 1, "turn": Vector3(-0.3, 0, 0)})
	if not alien: for q in [[-15.0, 9.6, 2.8, O_T1], [-20.4, 8.8, 2.8, O_T1], [-25.4, 8.0, 2.6, O_T2], [-30.6, 7.2, 2.4, O_T3], [-35.0, 6.2, 2.0, O_T3]]: b(top, 0, q[1] - 0.6, q[0], 1.6, q[2], 3.4, q[3], {"turn": Vector3(-0.35, 0, 0)})
	# head: long flat snout above, jaw below, both with teeth
	b(hide, 0, 6.0, 18.4, 10.0, 6.0, 7.4, O_HEAD)
	taper(coat(c, {"tone": 0.07}), [[0, 8.4, 21.6, 9.0, 4.4, O_HEAD], [0, 7.8, 29.0, 7.0, 3.2, O_HEAD], [0, 8.0, 34.4, 6.6, 3.4, O_HEAD]], {"caps": "end"})
	b(top, 2.0, 9.2, 32.8, 1.8, 1.4, 2.2, O_HEAD, TW)
	b(top, 3.0, 11.0, 17.8, 3.4, 3.2, 4.0, O_HEAD, TW)
	s.plate({"c": DARK, "fine": 2.0, "eye": p[2], "pupil": DARK, "white": 0.62, "shine": [0, 0, 0.75]}, v(4.76, 12.6, 18.2), Vector3.RIGHT, Vector3.UP, 2.6 * px, 2.0 * px, O_EYES, 0)
	s.plate({"c": DARK, "fine": 2.0, "eye": p[2], "pupil": DARK, "white": 0.62, "shine": [0, 0, 0.75]}, v(-4.76, 12.6, 18.2), Vector3.LEFT, Vector3.UP, 2.6 * px, 2.0 * px, O_EYES, 0)
	taper(coat(p[1], {"tone": 0.05}), [[0, 5.0, 14.6, 9.2, 3.0, O_JAW], [0, 4.8, 27.6, 7.4, 2.6, O_JAW], [0, 4.8, 33.6, 5.8, 2.2, O_JAW]])
	b(flat(Color("#a8434f")), 0, 5.6, 24.4, 5.6, 1.2, 15.0, O_JAW)
	for i in 4:
		var z := 22.4 + i * 3.4
		var w: float = [4.0, 3.6, 3.2, 3.0][i]
		b(tooth, w, 5.0, z, 0.9, 2.0, 1.3, O_HEAD, TW)
		if i < 3: b(tooth, w - 0.7, 5.8, z + 1.8, 0.9, 1.9, 1.3, O_JAW, TW)
	b(tooth, 1.4, 4.8, 34.0, 0.9, 2.2, 0.9, O_HEAD, TW)
	for q in [[7.8, O_F], [-8.2, O_B]]:
		b(hide, 7.6, 3.0, q[0], 5.0, 4.6, 5.0, q[1], TW)
		b(hide, 9.2, 0.6, q[0] + 0.6, 3.6, 4.0, 3.8, q[1], TW)
		b(top, 9.6, 0, q[0] + 2.0, 4.8, 1.3, 5.4, q[1], TW)
	if alien: # what grows on it hides it
		for q in [[1.2, 11.6, 3.0, 4.0, O_CHEST], [-2.6, 11.2, -6.0, 3.4, O_BODY]]:
			b(flat(p[3]), q[0], q[1] - 1.0, q[2], 1.3, q[3], 1.3, q[4])
			b(gem(0.5), q[0], q[1] + q[3] - 1.4, q[2], 3.6, 1.8, 3.6, q[4])

# ------------------------------------------------------------------ in the air
enum {A_BODY, A_HEAD, A_EYES, A_JAW, A_TAIL, A_WING, A_WINGL, A_TIP, A_TIPL, A_LEG, A_LEGL}
func _bat() -> void:
	plan = "bat"
	s.first_twin = A_WING
	_scale(46.0, 0)
	var c := p[0] as Color
	bones([[Vector3(0, 9, 0), -1], [Vector3(0, 11, 6), A_BODY], [Vector3(0, 13.0, 11.6), A_HEAD], [Vector3(0, 8.8, 7.8), A_HEAD], [Vector3(0, 8.6, -6.4), A_BODY]])
	pair(Vector3(3.6, 11.4, 1.0), A_BODY)
	pair(Vector3(12.6, 12.4, 0.0), A_WING, 1)
	pair(Vector3(2.2, 6.0, -4.0), A_BODY)
	info = {"leg": 0.4, "size": k.size[1]}
	var fur := coat(c, {"tone": 0.09, "under": p[1], "low": 0.3})
	var skin := flat(p[1], {"tone": 0.04})
	taper(fur, [[0, 8.6, -7.4, 4.6, 4.6, A_BODY], [0, 9.0, -2.0, 8.0, 8.0, A_BODY], [0, 10.4, 5.0, 8.4, 8.4, A_BODY]])
	b(fur, 0, 9.0, 8.4, 9.0, 7.6, 6.8, A_HEAD)
	b(flat(Color("#a8434f")), 0, 8.2, 9.0, 6.0, 1.2, 5.0, A_HEAD)
	b(skin, 0, 6.6, 9.4, 6.6, 1.9, 5.2, A_JAW)
	for q in [[2.4, 7.2, 11.9], [1.0, 7.6, 12.0]]: b(flat(p[3]), q[0], q[1], q[2], 0.9, 1.9, 0.8, A_HEAD, TW)
	s.plate({"c": p[2], "fine": 2.0}.merged(lit()), v(2.4, 13.6, 11.92), Vector3.BACK, Vector3(0.3, 1, 0), 2.6 * px, 2.0 * px, A_EYES, 0)
	s.plate({"c": p[2], "fine": 2.0}.merged(lit()), v(-2.4, 13.6, 11.92), Vector3.BACK, Vector3(-0.3, 1, 0), 2.6 * px, 2.0 * px, A_EYES, 0)
	taper(fur, [[3.6, 16.0, 7.6, 3.2, 1.8, A_HEAD], [5.4, 21.6, 6.4, 1.0, 1.0, A_HEAD]], {"twin": 1, "caps": "end", "up": Vector3.BACK})
	taper(skin, [[3.0, 11.0, -0.4, 9.4, 1.2, A_WING], [12.8, 12.2, -1.0, 11.4, 0.9, A_WING]], {"twin": 1, "caps": "end"})
	taper(skin, [[12.4, 12.2, -1.0, 11.4, 0.9, A_TIP], [19.0, 11.8, -2.4, 7.4, 0.8, A_TIP], [23.4, 11.0, -3.6, 1.8, 0.6, A_TIP]], {"twin": 1, "caps": "end"})
	taper(coat(c), [[3.0, 11.4, 4.2, 1.9, 1.9, A_WING], [13.2, 12.8, 4.8, 1.6, 1.6, A_WING]], {"twin": 1})
	taper(coat(c), [[12.6, 12.8, 4.8, 1.6, 1.6, A_TIP], [22.6, 11.2, -2.0, 0.9, 0.9, A_TIP]], {"twin": 1})
	b(flat(p[3]), 13.2, 12.4, 6.4, 1.0, 1.2, 2.4, A_WING, TW)
	taper(coat(c), [[0, 8.6, -6.4, 2.2, 2.2, A_TAIL], [0, 8.0, -16.0, 1.0, 1.0, A_TAIL]])
	b(gem(0.6), 0, 7.2, -17.2, 3.2, 1.8, 2.6, A_TAIL)
	b(skin, 2.2, 3.4, -4.2, 1.5, 3.2, 1.5, A_LEG, TW)
	b(flat(p[3]), 2.2, 2.6, -3.4, 1.9, 1.0, 2.8, A_LEG, TW)

# ------------------------------------------------------------------ in the sea
enum {L_MID, L_HEAD, L_EYES, L_JAW, L_B1, L_B2, L_B3, L_FIN, L_FINL, L_FIN2, L_FIN2L}
func _leviathan() -> void:
	plan = "leviathan"
	s.first_twin = L_FIN
	_scale(150.0, 2)
	var c := p[0] as Color
	var y := 15.0
	bones([[Vector3(0, y, 0), -1], [Vector3(0, y, 22), L_MID], [Vector3(0, y + 3, 50), L_HEAD], [Vector3(0, y - 5, 32), L_HEAD], [Vector3(0, y, -14), L_MID], [Vector3(0, y, -34), L_B1], [Vector3(0, y, -52), L_B2]])
	pair(Vector3(12.0, y - 6, 16), L_MID)
	pair(Vector3(8.0, y - 5, -20), L_B1)
	info = {"leg": 0.5, "size": k.size[1], "fast": k.size[2], "long": 150.0 * px}
	var skin := coat(c, {"tone": 0.07, "back": c.darkened(0.16), "high": 0.8})
	var belly := coat(p[1], {"tone": 0.03, "marks": [["rl", 0, 1.6, 0, 2.3, p[1].darkened(0.16)], ["rl", 0, 4.4, 0, 5.1, p[1].darkened(0.16)], ["rl", 0, 7.2, 0, 7.9, p[1].darkened(0.16)], ["b", 0, 4, 0, 5, p[1].darkened(0.16)], ["b", 0, 9, 0, 10, p[1].darkened(0.16)], ["b", 0, 14, 0, 15, p[1].darkened(0.16)]]})
	var tooth := glow(p[3], 0.35, {"tone": 0.0})
	var spine := flat(c.darkened(0.3), {"tip": p[2], "tip0": 0.66})
	# body, tail first
	taper(skin, [[0, y + 1.0, -64, 4.6, 4.6, L_B3], [0, y + 0.6, -50, 9.0, 8.6, L_B2, L_B3, 0.4]], {"caps": "start"})
	taper(skin, [[0, y + 0.6, -50.4, 9.2, 8.8, L_B2, L_B3, 0.4], [0, y + 0.6, -32, 16.4, 14.6, L_B1, L_B2, 0.4]], {"caps": "none"})
	taper(skin, [[0, y + 0.6, -32.4, 16.6, 14.8, L_B1, L_B2, 0.4], [0, y + 0.8, -12, 24.0, 20.0, L_MID, L_B1, 0.4]], {"caps": "none"})
	taper(skin, [[0, y + 0.8, -12.4, 24.2, 20.2, L_MID, L_B1, 0.4], [0, y + 1.2, 6, 27.4, 22.6, L_MID], [0, y + 1.2, 22, 27.0, 22.0, L_HEAD, L_MID, 0.45]], {"caps": "none"})
	taper(belly, [[0, y - 6.4, -34, 11.0, 5.0, L_B1, L_B2, 0.4], [0, y - 8.0, -12, 19.0, 8.0, L_MID, L_B1, 0.4]], {"caps": "start"})
	taper(belly, [[0, y - 8.0, -12.4, 19.2, 8.2, L_MID, L_B1, 0.4], [0, y - 8.2, 22, 23.0, 9.0, L_HEAD, L_MID, 0.45], [0, y - 7.4, 30, 22.0, 8.6, L_HEAD]], {"caps": "end"})
	# head: a heavy brow and a wide mouth
	taper(skin, [[0, y + 2.4, 21.6, 26.8, 19.6, L_HEAD], [0, y + 4.0, 40, 27.6, 16.4, L_HEAD], [0, y + 3.4, 56, 23.4, 12.0, L_HEAD], [0, y + 2.6, 66, 16.0, 8.4, L_HEAD]], {"caps": "end"})
	b(coat(c.darkened(0.2)), 11.2, y + 8.0, 47, 6.4, 4.2, 14.0, L_HEAD, {"twin": 1, "turn": Vector3(0.12, 0.08, 0)})
	s.plate({"c": p[2], "fine": 1.0, "eye": p[2], "pupil": DARK, "white": 0.72, "shine": [0, 0, 1.0]}, v(13.7, y + 6.2, 47), Vector3.RIGHT, Vector3.UP, 6.4 * px, 4.0 * px, L_EYES, 0)
	s.plate({"c": p[2], "fine": 1.0, "eye": p[2], "pupil": DARK, "white": 0.72, "shine": [0, 0, 1.0]}, v(-13.7, y + 6.2, 47), Vector3.LEFT, Vector3.UP, 6.4 * px, 4.0 * px, L_EYES, 0)
	b(flat(Color("#5a2036")), 0, y - 4.6, 45, 20.0, 2.0, 30.0, L_HEAD)
	taper(belly, [[0, y - 9.4, 30.0, 24.6, 7.6, L_JAW], [0, y - 9.0, 48, 24.0, 7.2, L_JAW], [0, y - 7.6, 63.0, 16.6, 5.4, L_JAW]])
	b(flat(Color("#8a2f45")), 0, y - 6.6, 46, 17.0, 2.0, 28.0, L_JAW)
	for i in 5:
		var z := 37.0 + i * 5.6
		b(tooth, [12.4, 12.2, 11.4, 10.2, 8.4][i], y - 6.4, z, 2.0, [3.0, 4.6, 3.6, 5.0, 4.0][i], 2.4, L_HEAD, TW)
		b(tooth, [10.6, 10.8, 10.4, 9.0, 7.0][i], y - 6.2, z + 2.8, 1.9, [3.4, 3.0, 4.4, 3.4, 3.4][i], 2.2, L_JAW, TW)
	b(tooth, 3.0, y - 5.4, 65.0, 2.0, 4.6, 2.0, L_HEAD, TW)
	b(tooth, 3.4, y - 5.2, 61.6, 1.9, 4.0, 2.0, L_JAW, TW)
	# spines along the back
	for q in [[36, 13.0, 9, L_HEAD], [25, 12.6, 12, L_HEAD], [13, 12.8, 14, L_MID], [1, 12.6, 14, L_MID], [-11, 11.0, 12, L_MID], [-23, 9.2, 10.4, L_B1], [-34, 7.6, 8.8, L_B1], [-44, 6.0, 7.0, L_B2], [-54, 4.6, 5.6, L_B3]]:
		taper(spine, [[0, y + q[1] - 3.0, q[0], 2.6, q[2] * 0.6, q[3]], [0, y + q[1] - 3.0 + q[2], q[0] - q[2] * 0.75, 1.0, 1.6, q[3]]], {"caps": "end", "up": Vector3.BACK})
	for q in [[19, 12.0, 6.6, L_HEAD], [6, 12.4, 7.4, L_MID], [-6, 11.0, 6.4, L_MID], [-18, 9.4, 5.4, L_B1]]:
		taper(spine, [[8.0, y + q[1] - 3.4, q[0], 2.2, q[2] * 0.6, q[3]], [10.6, y + q[1] - 3.4 + q[2], q[0] - q[2] * 0.6, 0.9, 1.2, q[3]]], {"twin": 1, "caps": "end", "up": Vector3.BACK})
	for q in [[24, 13.6, L_HEAD], [14, 13.9, L_MID], [4, 13.8, L_MID], [-6, 13.0, L_MID], [-20, 10.6, L_B1], [-29, 9.0, L_B1]]: b(gem(0.6), q[1] - 0.4, y - 1.6, q[0], 0.9, 2.2, 4.4, q[2], TW)
	# fins
	var fin := flat(c.darkened(0.2), {"tip": p[1].lerp(c, 0.4), "tip0": 0.8})
	_fin(fin, [[10.0, y - 5.0, 17, 13.0, 4.0], [22.0, y - 9.0, 10, 9.6, 2.6], [32.0, y - 12.0, 0, 4.0, 1.4]], L_FIN)
	_fin(fin, [[6.0, y - 4.0, -20, 7.4, 2.6], [15.0, y - 7.0, -26, 3.0, 1.2]], L_FIN2)
	_fin(fin, [[0.0, y + 1.0, -62, 9.0, 3.8], [12.0, y + 1.6, -69, 7.6, 2.4], [22.0, y + 2.2, -78, 2.6, 1.0]], L_B3)

enum {U_BODY, U_EYES, U_TOP, U_FIRST}
const ARMS := 8
func _kraken() -> void:
	plan = "kraken"
	s.first_twin = 99
	_scale(100.0)
	var c := p[0] as Color
	bones([[Vector3(0, 52, 0), -1], [Vector3(0, 55, 14), U_BODY], [Vector3(0, 66, -2), U_BODY]])
	info = {"leg": 0.5, "size": k.size[1], "fast": k.size[2]}
	var skin := coat(c, {"tone": 0.08})
	for i in ARMS:
		var a := TAU * (i + 0.5) / ARMS
		var out := Vector3(sin(a), 0, cos(a))
		bones([[out * 11.0 + Vector3(0, 46, 0), U_BODY], [out * 22.0 + Vector3(0, 34, 0), U_FIRST + i * 3], [out * 30.0 + Vector3(0, 18, 0), U_FIRST + i * 3 + 1]])
	var up_ := {"up": Vector3.BACK}
	# the mantle leans back
	taper(skin, [[0, 40, 0, 25, 25, U_BODY], [0, 50, 0, 30, 29, U_BODY], [0, 62, -1, 27, 27, U_BODY, U_TOP, 0.5]], up_)
	taper(coat(c, {"tone": 0.08, "tip": c.darkened(0.14), "tip0": 0.6}), [[0, 61.6, -1, 27.2, 27.2, U_TOP], [0, 74, -4, 32, 31, U_TOP], [0, 88, -8, 24, 24, U_TOP], [0, 98, -11, 11, 11, U_TOP]], up_)
	for q in [[9.0, 80, 8.4, 5.0], [-5.0, 86, 4.4, 4.0], [12.0, 70, 10.6, 4.0], [-11.0, 74, 10.0, 5.4]]: b(coat(c.lightened(0.12), {"grain": "plain"}), q[0], q[1], q[2], q[3], q[3], 2.4, U_TOP)
	_fin(flat(c.darkened(0.2)), [[13, 84, -6, 9.0, 2.6], [28, 91, -10, 3.4, 1.4]], U_TOP)
	b(coat(c.darkened(0.16)), 8.4, 58.6, 12.6, 12.0, 3.6, 6.0, U_BODY, {"twin": 0, "turn": Vector3(0.1, 0.25, -0.24)})
	for sg in [1.0, -1.0]:
		s.plate({"c": p[2], "eye": p[2], "pupil": DARK, "white": 0.66, "shine": [0, 0, 1.0]}, v(sg * 8.6, 54.4, 14.72), Vector3.BACK, Vector3.UP, 8.0 * px, 6.0 * px, U_EYES, 0)
	taper(flat(p[3]), [[0, 43, 12, 7, 6, U_BODY], [0, 39.4, 17.6, 2.6, 3.0, U_BODY]], {"caps": "end"})
	var sucker := flat(p[1])
	for i in ARMS:
		var a := TAU * (i + 0.5) / ARMS
		var out := Vector3(sin(a), 0, cos(a))
		var at := func(r: float, h: float) -> Vector3: return out * r + Vector3(0, h, 0)
		var row := [at.call(8.0, 48.0), at.call(22.0, 34.0), at.call(30.0, 18.0), at.call(40.0, 6.0)]
		for j in 3:
			var q0: Vector3 = row[j]; var q1: Vector3 = row[j + 1]
			var w0: float = [10.0, 7.6, 5.4][j]; var w1: float = [7.6, 5.4, 2.0][j]
			var bone := U_FIRST + i * 3 + j
			_limb(skin if j < 2 else coat(c, {"tone": 0.06, "tip": p[1], "tip0": 0.75}), q0, q1 + (q1 - q0).normalized() * (1.6 if j < 2 else 0.0), w0, w1, bone)
			var down := (q1 - q0).normalized()
			var under := down.cross(out.cross(Vector3.UP)).normalized()
			if under.y > 0.0: under = -under
			for e in 2 if Creatures.huge(k) else 0: _limb(sucker, q0.lerp(q1, 0.3 + e * 0.42) + under * lerpf(w0, w1, 0.3 + e * 0.42) * 0.36, q0.lerp(q1, 0.3 + e * 0.42) + under * (lerpf(w0, w1, 0.3 + e * 0.42) * 0.5 + 1.0), w1 * 0.55, w1 * 0.5, bone)

## A square stick from one point to another, in dots, whatever its direction.
func _limb(st: Dictionary, a: Vector3, e: Vector3, w0: float, w1: float, bone: int) -> void:
	var d := (e - a).normalized()
	var x := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.BACK).normalized()
	var l := a.distance_to(e) * px
	s.loft(st, [Shaper.at(0, 0, 0, w0 * px * 0.5, w0 * px * 0.5, bone), Shaper.at(0, 0, l, w1 * px * 0.5, w1 * px * 0.5, bone)], {"xf": Transform3D(Basis(x, d.cross(x), d), a * px)})

## A flat fin through some points [x, y, z, how deep, how thick], the same on the other side.
func _fin(st: Dictionary, rows: Array, bone: int) -> void:
	for i in rows.size() - 1:
		var a := Vector3(rows[i][0], rows[i][1], rows[i][2]); var e := Vector3(rows[i + 1][0], rows[i + 1][1], rows[i + 1][2])
		var d := (e - a).normalized()
		var x := (Vector3.BACK - d * d.z).normalized()
		s.loft(st if i == rows.size() - 2 else flat(st.c), [Shaper.at(0, 0, 0, rows[i][3] * px * 0.5, rows[i][4] * px * 0.5, bone), Shaper.at(0, 0, a.distance_to(e) * px, rows[i + 1][3] * px * 0.5, rows[i + 1][4] * px * 0.5, bone)], {"xf": Transform3D(Basis(x, d.cross(x), d), a * px), "twin": 1 if s.first_twin <= bone else 0})

enum {V_MID, V_N1, V_N2, V_N3, V_HEAD, V_EYES, V_JAW, V_B1, V_B2, V_B3, V_B4, V_B5}
func _serpent() -> void:
	plan = "serpent"
	s.first_twin = 99
	_scale(160.0, 2)
	var c := p[0] as Color
	var y := 10.0
	bones([[Vector3(0, y, 8), -1], [Vector3(0, y, 20), V_MID], [Vector3(0, y, 33), V_N1], [Vector3(0, y, 46), V_N2], [Vector3(0, y, 57), V_N3], [Vector3(0, y + 4, 66), V_HEAD], [Vector3(0, y - 2, 60), V_HEAD],
		[Vector3(0, y, -6), V_MID], [Vector3(0, y, -21), V_B1], [Vector3(0, y, -36), V_B2], [Vector3(0, y, -50), V_B3], [Vector3(0, y, -63), V_B4]])
	info = {"leg": 0.5, "size": k.size[1], "fast": k.size[2]}
	var row := [[-77, 2.0, V_B5, V_B5], [-63, 5.4, V_B4, V_B5], [-50, 8.4, V_B3, V_B4], [-36, 11.0, V_B2, V_B3], [-21, 13.0, V_B1, V_B2], [-6, 14.4, V_MID, V_B1], [8, 14.6, V_MID, V_MID], [20, 14.0, V_N1, V_MID], [33, 13.0, V_N2, V_N1], [46, 11.8, V_N3, V_N2], [58, 11.4, V_HEAD, V_N3]]
	for i in row.size() - 1:
		var a: Array = row[i]; var e: Array = row[i + 1]
		var st := coat([c, c.lerp(p[1], 0.16)][i % 2], {"tone": 0.05, "under": p[1], "low": 0.3, "back": c.darkened(0.2), "high": 0.86})
		var own: int = [V_B5, V_B4, V_B3, V_B2, V_B1, V_MID, V_MID, V_N1, V_N2, V_N3][i]
		taper(st, [[0, y, a[0] - (0.4 if i else 0.0), a[1], a[1] * 1.1, a[2] if i > 4 else own, a[3], 0.5 if a[2] != a[3] else 0.0], [0, y, e[0], e[1], e[1] * 1.1, e[2], e[3], 0.5 if e[2] != e[3] else 0.0]], {"caps": "start" if i == 0 else "none"})
		if i > 0:
			var z: float = (a[0] + e[0]) * 0.5
			var w: float = (a[1] + e[1]) * 0.5
			taper(flat(p[1].darkened(0.1), {"tip": p[2], "tip0": 0.7, "shine": [0, 0.1, 0.15]}), [[0, y + w * 0.48, z + 1.0, 1.8, 8.0, own], [0, y + w * 0.5 + 6.4, z - 4.0, 0.9, 3.4, own]], {"caps": "end", "up": Vector3.BACK})
			for sg in [1.0, -1.0]: b(gem(0.7), sg * (w * 0.5 + 0.1), y - 0.6, z, 0.8, 2.2, 3.4, own)
	var head := coat(c, {"tone": 0.06})
	taper(head, [[0, y + 1.6, 56, 14.0, 11.0, V_HEAD], [0, y + 2.4, 66, 15.0, 10.4, V_HEAD], [0, y + 1.8, 76, 10.4, 7.0, V_HEAD], [0, y + 1.6, 82, 8.0, 5.0, V_HEAD]])
	b(flat(Color("#5a2036")), 0, y - 3.4, 69, 9.0, 1.4, 20.0, V_HEAD)
	taper(coat(p[1], {"tone": 0.04}), [[0, y - 5.0, 57, 12.4, 4.4, V_JAW], [0, y - 4.6, 70, 10.4, 4.0, V_JAW], [0, y - 4.0, 80, 7.2, 3.0, V_JAW]])
	for sg in [1.0, -1.0]:
		s.plate({"c": p[2], "eye": p[2], "pupil": DARK, "white": 0.66, "shine": [0, 0, 1.0]}, v(sg * 7.62, y + 4.4, 66), Vector3.RIGHT * sg, Vector3.UP, 4.2 * px, 3.2 * px, V_EYES, 0)
		for q in [[4.6, 71.0, 3.0], [4.2, 75.6, 3.8], [3.2, 80.4, 3.4]]:
			b(flat(p[3]), sg * q[0], y - 1.0 - q[2], q[1], 1.3, q[2], 1.4, V_HEAD)
			b(flat(p[3]), sg * (q[0] - 0.7), y - 3.2, q[1] - 2.2, 1.2, q[2] * 0.8, 1.3, V_JAW)
		# horns, and a frill that opens when it is angry
		_limb(flat(p[3]), Vector3(sg * 4.6, y + 6.4, 62), Vector3(sg * 8.0, y + 13.0, 52), 3.0, 1.0, V_HEAD)
		_limb(flat(p[1].darkened(0.1), {"tip": p[2], "tip0": 0.7, "shine": [0, 0.1, 0.2]}), Vector3(sg * 6.6, y + 1.0, 58), Vector3(sg * 15.0, y + 5.0, 50), 5.0, 1.6, V_HEAD)
		_limb(flat(p[1].darkened(0.1), {"tip": p[2], "tip0": 0.7, "shine": [0, 0.1, 0.2]}), Vector3(sg * 6.4, y - 2.6, 58), Vector3(sg * 14.0, y - 5.0, 51), 4.4, 1.4, V_HEAD)
	for sg in [1.0, -1.0]: taper(flat(p[1].darkened(0.1), {"tip": p[2], "tip0": 0.7, "shine": [0, 0.1, 0.2]}), [[0, y, -74, 1.8, 5.0, V_B5], [0, y + sg * 9.0, -84, 1.0, 3.0, V_B5]], {"caps": "end", "up": Vector3.BACK})

# ------------------------------------------------------------------ enemies built like an animal
func _head_parts(like: String, id: String, c: Color, hw: float, hh: float, hl: float, hy: float, hz: float, hf: float, ear: Vector3) -> void:
	var x := hw * 0.5
	var top := hy + hh
	match k.get("like", ""):
		"brute": # a wide brow and horns that sweep out, forward and up
			var hair := coat(p[1].lerp(c, 0.35), {"grain": "wool", "tone": 0.09})
			b(hair, 0, top - 4.6, hz + 3.2, hw + 1.2, 6.4, 7.6, HEAD)
			b(flat(p[1]), x + 0.8, hy + 4.0, hz + 1.4, 2.6, 2.6, 1.6, EAR, TW)
			var horn := flat(p[2]); var end := flat(p[2].lightened(0.3))
			b(horn, x + 2.2, top - 5.4, hz + 4.4, 4.4, 3.4, 3.4, HEAD, TW)
			b(horn, x + 5.0, top - 4.2, hz + 5.6, 2.9, 5.2, 3.0, HEAD, {"twin": 1, "turn": Vector3(0.35, 0, -0.2)})
			b(end, x + 5.6, top + 0.2, hz + 8.2, 2.0, 4.6, 2.0, HEAD, {"twin": 1, "turn": Vector3(0.6, 0, 0.1)})
			detail(func() -> void: b(hair, 0, hy - 3.6, hz + 4.4, 5.6, 4.6, 4.4, HEAD))
			detail(func() -> void: b(flat(Color("#fbf3e4")), 2.6, hy - 1.0, hf + 0.9, 1.1, 2.0, 1.1, HEAD, TW))
		"golem": # a brow of stone over the eyes and a jaw below
			b(coat(p[1], {"grain": "rock", "tone": 0.07}), 0, top - 1.6, hz + hl * 0.5, hw + 1.4, 3.2, hl + 1.0, HEAD)
			b(coat(p[1], {"grain": "rock", "tone": 0.07}), 0, hy - 1.6, hz + hl * 0.56, hw - 1.4, 3.0, hl - 0.4, HEAD)
			b(gem(0.6), 0, hy + 1.3, hf - 0.3, hw - 3.0, 0.9, 1.0, HEAD)
			for q in [[1.4, 5.0, 0.2], [4.0, 3.6, 0.45]]:
				s.only = 1 if q[0] > 3.0 else 0
				b(gem(0.6), q[0], top + 0.8, hz + 1.6, 1.8, q[1], 1.8, HEAD, {"twin": 1, "turn": Vector3(-0.35, 0, -q[2])})
			s.only = 0
		"panther": # smooth ears, fangs
			taper(flat(c, {"tip": p[1], "tip0": 0.8}), [[x - 1.7, top - 0.6, hz + 2.2, 3.4, 1.8, EAR], [x - 1.0, top + 2.8, hz + 1.8, 1.4, 1.2, EAR]], {"twin": 1, "caps": "end", "up": Vector3.BACK})
			b(flat(Color("#f6efe6")), 1.7, hy - 1.3, hf + 2.2, 0.9, 1.7, 0.9, HEAD, TW)
		"hound": # what it is made of shows in the neck
			super(like, id, c, hw, hh, hl, hy, hz, hf, ear)
			detail(func() -> void: b(flat(p[3]), 1.6, hy - 1.2, hf + 3.4, 0.9, 1.6, 0.9, HEAD, TW))
			for q in [[0.0, 3.4], [2.6, 2.4]]: b(gem(0.65), q[0], top - 1.4, hz + 0.6, 1.8, q[1] + 1.4, 2.0, HEAD, {"twin": 1, "turn": Vector3(-0.7, 0, -q[0] * 0.12)})

func _body_parts(like: String, id: String, c: Color, leg: float, W: float, H: float, L: float, fw: float, fh: float) -> void:
	var back := leg + H
	match k.get("like", ""):
		"brute":
			var hair := coat(p[1].lerp(c, 0.45), {"grain": "wool", "tone": 0.08})
			b(flat(c), 0, back - 8.0, -L * 0.5 - 0.6, 1.3, 7.4, 1.2, TAIL)
			b(flat(p[1]), 0, back - 11.0, -L * 0.5 - 0.6, 2.0, 3.6, 1.8, TAIL2)
			# the hump rises behind the head and runs out over the back
			var hy := leg + fh
			taper(hair, [[0, back - 3.0, -L * 0.26, W - 0.8, 7.6, HIPS], [0, back - 1.6, -L * 0.1, W + 0.8, 10.0, CHEST, HIPS, 0.5], [0, hy - 2.0, L * 0.12, fw - 0.6, 12.0, CHEST], [0, hy - 2.4, L * 0.32, fw - 1.6, 10.6, CHEST], [0, hy - 4.4, L * 0.52, fw - 3.0, 6.0, CHEST]])
			b(hair, fw * 0.5 + 0.2, leg + 1.0, L * 0.26, 1.8, fh - 3.0, 8.0, CHEST, TW)
			for q in [[-L * 0.02, 5.4], [L * 0.16, 7.0], [L * 0.34, 5.4]]:
				s.only = 0 if q[1] > 6.0 else 1
				b(coat(p[1], {"tone": 0.08}), 0, hy + 2.0 if q[0] > 0.0 else back + 2.0, q[0], 3.0, q[1] * 0.5, 3.4, CHEST, {"turn": Vector3(-0.45, 0, 0)})
			s.only = 0
		"golem":
			var rock := coat(p[1], {"grain": "rock", "tone": 0.08})
			b(rock, 0, back - 1.0, -L * 0.26, W - 3.0, 3.0, L * 0.3, HIPS)
			b(rock, 0, leg + fh - 1.2, L * 0.22, fw - 2.0, 4.0, L * 0.36, CHEST)
			b(rock, fw * 0.5 + 0.4, leg + fh * 0.42, L * 0.3, 3.4, fh * 0.6, 8.4, CHEST, TW)
			b(rock, W * 0.5 + 0.2, leg + H * 0.4, -L * 0.3, 2.4, H * 0.56, 7.0, HIPS, TW)
			for q in [[3.2, back + 2.0, L * 0.3, 6.6, -0.2, 0.35, CHEST], [0.0, back + 2.6, L * 0.16, 8.0, -0.4, 0.0, CHEST], [2.6, back + 0.6, -L * 0.2, 5.6, -0.5, 0.3, HIPS], [0.0, back + 0.4, -L * 0.36, 4.4, -0.7, 0.0, HIPS]]:
				b(gem(0.6), q[0], q[1] - 1.0, q[2], 2.4, q[3], 2.4, q[6], {"twin": 1, "turn": Vector3(q[4], 0, -q[5])} if q[0] > 0.0 else {"turn": Vector3(q[4], 0, 0)})
			detail(func() -> void: for q in [[0.44, 0.1], [0.24, -0.16]]: b(gem(0.5), W * 0.5 + 0.1, leg + H * q[0], L * q[1], 0.9, 1.4, 5.0, HIPS, {"twin": 1, "turn": Vector3(0.35, 0, 0)}))
		"panther":
			var z := -L * 0.5
			_limb(coat(c), Vector3(0, back - 2.0, z + 1.0), Vector3(0, back - 3.4, z - 6.0), 2.0, 1.9, TAIL)
			_limb(coat(c), Vector3(0, back - 3.6, z - 5.4), Vector3(0, back - 1.0, z - 11.0), 1.9, 1.8, TAIL)
			_limb(coat(c, {"tip": p[1], "tip0": 0.4}), Vector3(0, back - 1.6, z - 10.4), Vector3(0, back + 3.4, z - 13.0), 1.9, 1.7, TAIL)
			b(coat(c.lightened(0.04)), 0, back - 0.4, 5.0, W - 2.6, 1.6, 6.4, CHEST)
			if alien: for q in [[-5.0, 3.2, HIPS], [-1.0, 4.4, HIPS], [3.4, 5.0, CHEST], [7.0, 3.6, CHEST]]: b(flat(p[1], {"tip": p[2], "tip0": 0.6, "shine": [0, 0, 0.3]}), 0, back - 0.6, q[0], 1.5, q[1], 2.0, q[2], {"turn": Vector3(-0.6, 0, 0)})
		"hound":
			super(like, id, c, leg, W, H, L, fw, fh)
			for q in [[-6.0, 3.0, HIPS], [-2.0, 4.0, HIPS], [2.4, 5.0, CHEST], [6.4, 4.4, CHEST]]: b(gem(0.65), 0, leg + (H if q[2] == HIPS else fh) - 0.8, q[0], 2.2, q[1], 2.4, q[2], {"turn": Vector3(-0.55, 0, 0)})
			for q in [[0.0, HIPS], [-0.3, HIPS]]:
				s.only = 1
				b(gem(0.45), W * 0.5 + 0.05, leg + H * 0.4, L * q[0], 0.7, 1.5, 3.6, q[1], {"twin": 1, "turn": Vector3(0.4, 0, 0)})
			s.only = 0
