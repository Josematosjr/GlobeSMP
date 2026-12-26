class_name MonsterShapes
extends BeastShapes
## The bodies of enemies and sea monsters, in the same words and the same style as the animals (BeastShapes): chunky boxes,
## flat colours, few marks. What glows is little and means something: eyes, claws, a stinger.
## "body" in the data picks the plan here; enemies that are built like an animal (variant_of) get their extras at the end.
## p[0] main colour, p[1] second, p[2] what glows, p[3] teeth, horns and claws. MonsterMoves moves them.

const PLANS := ["shade", "caster", "bug", "scorpion", "croc", "bat", "leviathan", "kraken", "serpent"]
const LIKE := ["panther", "brute", "golem", "hound"] ## four-legged ones with extras, see _extras()

static func of(k_: Dictionary) -> BeastShapes: return SkyShapes.new() if k_.body in SkyShapes.BODIES or k_.get("like", "") in SkyShapes.KIN else DummyShapes.new() if k_.body in DummyShapes.BODIES else MonsterShapes.new() if k_.body in PLANS or k_.get("like", "") in LIKE else BeastShapes.new()

func build(kind: Dictionary, bald := false, coat_ := 0) -> BeastShapes:
	if kind.body not in PLANS and kind.get("like", "") != "golem": return super(kind, bald, coat_)
	k = kind
	for c in k.colors: p.append(Color(c))
	alien = k.get("planet", "") != "earth"
	if k.get("like", "") == "golem": FiendShapes.golem(self)
	match k.body:
		"shade", "caster": FiendShapes.shade(self, k.body == "caster")
		"bug", "scorpion": FiendShapes.bug(self, k.body == "scorpion")
		"croc": FiendShapes.croc(self)
		"bat": FiendShapes.bat(self)
		"leviathan": DeepShapes.leviathan(self)
		"kraken": DeepShapes.kraken(self)
		"serpent": DeepShapes.serpent(self)
	s.finish()
	return self

func lit(k_ := 0.95) -> Dictionary: return {"eye": p[2], "white": 1.0, "shine": [0.0, 0.0, k_]}
func gem(k_ := 0.8) -> Dictionary: return glow(p[2], k_, {"tone": 0.0, "tip": p[2].lightened(0.35), "tip0": 0.75})

# ------------------------------------------------------------------ the bones of every plan, in the order they are made
enum {H_HIP, H_CHEST, H_HEAD, H_EYES, H_CLOAK, H_CLOAK2, H_ORB, H_ARM, H_ARML, H_HAND, H_HANDL, H_LEG, H_LEGL, H_SHIN, H_SHINL, H_FOOT, H_FOOTL} ## shade
enum {X_BODY, X_HEAD, X_EYES, X_T1, X_T2, X_T3, X_T4, X_CLAW, X_CLAWL, X_PINCH, X_PINCHL, X_L1, X_L1L, X_L2, X_L2L, X_L3, X_L3L, X_L4, X_L4L, X_K1, X_K1L, X_K2, X_K2L, X_K3, X_K3L, X_K4, X_K4L} ## bug; without a sting PINCH are the feelers
enum {O_BODY, O_CHEST, O_HEAD, O_EYES, O_JAW, O_T1, O_T2, O_T3, O_F, O_FL, O_B, O_BL, O_F2, O_F2L, O_B2, O_B2L} ## croc
enum {RK_HIP, RK_CHEST, RK_HEAD, RK_EYES, RK_JAW, RK_SHARD, RK_ARM, RK_ARML, RK_FORE, RK_FOREL, RK_LEG, RK_LEGL, RK_SHIN, RK_SHINL} ## golem
enum {A_BODY, A_HEAD, A_EYES, A_JAW, A_TAIL, A_WING, A_WINGL, A_TIP, A_TIPL, A_LEG, A_LEGL} ## bat
enum {L_MID, L_HEAD, L_EYES, L_JAW, L_B1, L_B2, L_B3, L_FIN, L_FINL, L_FIN2, L_FIN2L, L_TIP, L_TIPL} ## leviathan
enum {V_MID, V_N1, V_N2, V_N3, V_HEAD, V_EYES, V_JAW, V_B1, V_B2, V_B3, V_B4, V_B5, V_FAN, V_FANL} ## serpent
enum {U_BODY, U_EYES, U_TOP, U_FIRST} ## kraken, then the arms
const ARMS := 8

## A square stick from one point to another, in dots, whatever its direction.
func _limb(st: Dictionary, a: Vector3, e: Vector3, w0: float, w1: float, bone: int) -> void:
	var d := (e - a).normalized()
	var x := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.BACK).normalized()
	var l := a.distance_to(e) * px
	s.loft(st, [Shaper.at(0, 0, 0, w0 * px * 0.5, w0 * px * 0.5, bone), Shaper.at(0, 0, l, w1 * px * 0.5, w1 * px * 0.5, bone)], {"xf": Transform3D(Basis(x, d.cross(x), d), a * px)})

# ------------------------------------------------------------------ enemies built like an animal
func _head_parts(like: String, id: String, c: Color, hw: float, hh: float, hl: float, hy: float, hz: float, hf: float, ear: Vector3) -> void:
	var x := hw * 0.5
	var top := hy + hh
	match k.get("like", ""):
		"brute": # a wide brow and horns that sweep out, forward and up
			var hair := coat(p[1].lerp(c, 0.35), {"grain": "wool", "tone": 0.09})
			b(hair, 0, top - 4.6, hz + 3.2, hw + 1.2, 6.4, 7.6, HEAD)
			detail(func() -> void: b(flat(p[1]), x + 0.8, hy + 4.0, hz + 1.4, 2.6, 2.6, 1.6, EAR, TW))
			var horn := flat(p[2]); var end := flat(p[2].lightened(0.3))
			b(coat(p[1], {"tone": 0.05}), x + 0.6, top - 6.4, hz + 4.2, 3.0, 5.0, 5.0, HEAD, TW)
			b(horn, x + 3.2, top - 6.2, hz + 4.6, 6.0, 4.0, 4.0, HEAD, {"twin": 1, "turn": Vector3(0, -0.2, -0.2)})
			taper(horn, [[x + 5.4, top - 5.0, hz + 3.8, 3.8, 3.8, HEAD], [x + 9.0, top - 2.4, hz + 8.6, 3.0, 3.0, HEAD]], TW.merged({"caps": "start"}))
			taper(end, [[x + 9.0, top - 2.4, hz + 8.6, 3.0, 3.0, HEAD], [x + 9.4, top + 3.0, hz + 12.0, 1.8, 1.8, HEAD], [x + 7.4, top + 7.0, hz + 13.6, 0.4, 0.4, HEAD]], TW.merged({"caps": "end"}))
			detail(func() -> void:
				b(hair, 0, hy - 3.6, hz + 4.4, 5.6, 4.6, 4.4, HEAD)
				b(flat(Color("#fbf3e4")), 2.6, hy - 1.0, hf + 0.9, 1.1, 2.0, 1.1, HEAD, TW))
		"panther": # smooth ears, fangs
			taper(flat(c, {"tip": p[1], "tip0": 0.8}), [[x - 1.7, top - 0.6, hz + 2.2, 3.4, 1.8, EAR], [x - 1.0, top + 2.8, hz + 1.8, 1.4, 1.2, EAR]], {"twin": 1, "caps": "end", "up": Vector3.BACK})
			b(flat(Color("#f6efe6")), 1.7, hy - 1.3, hf + 2.2, 0.9, 1.7, 0.9, HEAD, TW)
		"hound": # what it is made of shows in the neck
			super(like, id, c, hw, hh, hl, hy, hz, hf, ear)
			detail(func() -> void: b(flat(p[3]), 1.6, hy - 1.2, hf + 3.4, 0.9, 1.6, 0.9, HEAD, TW))
			for q in [[0.0, 5.6], [2.4, 4.2]]: taper(gem(0.65), [[q[0], top - 1.0, hz + 1.4, 2.0, 2.4, HEAD], [q[0] * 1.5, top + q[1] * 0.7, hz - q[1], 0.4, 0.4, HEAD]], {"twin": 1 if q[0] else -1, "caps": "end", "up": Vector3.BACK})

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
			for q in [[-L * 0.02, 5.4], [L * 0.14, 7.4], [L * 0.32, 6.0]]:
				s.only = 0 if q[1] > 7.0 else 1
				var at_: float = hy + 3.0 if q[0] > 0.0 else back + 2.0
				taper(coat(p[1], {"tone": 0.08}), [[0, at_, q[0] + 1.0, 4.0, 5.0, CHEST], [0, at_ + q[1], q[0] - q[1] * 0.8, 0.8, 0.8, CHEST]], {"caps": "end", "up": Vector3.BACK})
			s.only = 0
		"panther":
			var z := -L * 0.5
			_limb(coat(c), Vector3(0, back - 2.0, z + 1.0), Vector3(0, back - 3.4, z - 6.0), 2.0, 1.9, TAIL)
			_limb(coat(c), Vector3(0, back - 3.6, z - 5.4), Vector3(0, back - 1.0, z - 11.0), 1.9, 1.8, TAIL)
			_limb(coat(c, {"tip": p[1], "tip0": 0.4}), Vector3(0, back - 1.6, z - 10.4), Vector3(0, back + 3.4, z - 13.0), 1.9, 1.7, TAIL)
			b(coat(c.lightened(0.04)), 0, back - 0.4, 5.0, W - 2.6, 1.6, 6.4, CHEST)
			if alien: for q in [[-5.0, 3.2, HIPS], [-1.0, 4.4, HIPS], [3.4, 5.0, CHEST], [7.0, 3.6, CHEST]]: taper(flat(p[1], {"tip": p[2], "tip0": 0.6, "shine": [0, 0, 0.3]}), [[0, back - 0.6, q[0] + 1.0, 1.8, 3.0, q[2]], [0, back + q[1], q[0] - q[1] * 0.9, 0.4, 0.5, q[2]]], {"caps": "end", "up": Vector3.BACK})
		"hound":
			super(like, id, c, leg, W, H, L, fw, fh)
			for q in [[-6.0, 3.0, HIPS], [-2.0, 4.0, HIPS], [2.4, 5.0, CHEST], [6.4, 4.4, CHEST]]: taper(gem(0.65), [[0, leg + (H if q[2] == HIPS else fh) - 0.8, q[0] + 1.0, 2.2, 3.0, q[2]], [0, leg + (H if q[2] == HIPS else fh) + q[1] * 1.1, q[0] - q[1] * 0.9, 0.4, 0.4, q[2]]], {"caps": "end", "up": Vector3.BACK})
			for q in [[0.0, HIPS], [-0.3, HIPS]]: detail(func() -> void: b(gem(0.45), W * 0.5 + 0.05, leg + H * 0.4, L * q[0], 0.7, 1.5, 3.6, q[1], {"twin": 1, "turn": Vector3(0.4, 0, 0)}))
