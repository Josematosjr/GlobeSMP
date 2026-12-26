class_name SkyShapes
extends MonsterShapes
## The animals of Aeris, in the words of BeastShapes. Above the clouds they are white and gold and what glows is soft; below, black
## plates with violet light in the cracks. "body" in the data picks one of BODIES; the four-legged ones ("like" in KIN) are drawn by
## BeastShapes and get their extras here. SkyMoves moves the bodies; sky whales and cloud rays are in SeaShapes.

const BODIES := ["wyrm", "drake"]
const KIN := ["stag", "hare", "ibex", "stalker", "hog", "lurker"]

func build(kind: Dictionary, bald := false, coat_ := 0) -> BeastShapes:
	if kind.body not in BODIES: return super(kind, bald, coat_)
	k = kind
	for c in k.colors: p.append(Color(c))
	alien = true
	if k.body == "wyrm": _wyrm()
	else: _drake()
	s.finish()
	return self

## A crystal that grows from one point to another, thickest a third of the way up.
func _crystal(from: Vector3, to: Vector3, w: float, bone: int, twin := false, k_ := 0.75) -> void:
	var m := from.lerp(to, 0.35)
	taper(gem(k_), [[from.x, from.y, from.z, w * 0.75, w * 0.75, bone], [m.x, m.y, m.z, w, w, bone], [to.x, to.y, to.z, w * 0.16, w * 0.16, bone]], {"caps": "none", "up": Vector3.BACK, "twin": 1 if twin else -1})

## A limb or horn through some points [x, y, z, thickness] on both sides.
func _curve(st: Dictionary, rows: Array, bone: int, o := {}) -> void:
	taper(st, rows.map(func(q): return [q[0], q[1], q[2], q[3], q[3], bone]), {"twin": 1, "up": Vector3.BACK, "caps": "end"}.merged(o, true))

# ------------------------------------------------------------------ four legs
func _head_parts(like: String, id: String, c: Color, hw: float, hh: float, hl: float, hy: float, hz: float, hf: float, ear: Vector3) -> void:
	var top := hy + hh
	var x := hw * 0.5
	match k.get("like", ""):
		"stag": # a crown of light: a beam that sweeps back, out and forward, with points in front of it
			b(flat(c, {"marks": [["e", 0.8, 0.6, -0.4, -0.5, p[1].lerp(p[2], 0.25)]]}), x + 1.4, top - 2.6, hz + 1.4, 3.6, 2.0, 1.3, EAR, {"twin": 1, "turn": Vector3(0, 0, 0.25)})
			var horn := glow(p[2].lerp(p[1], 0.35), 0.75, {"tone": 0.0, "tip": p[1], "tip0": 0.7})
			_curve(horn, [[1.5, top - 0.6, hz + 2.6, 1.5], [3.0, top + 3.0, hz + 0.8, 1.4], [6.4, top + 6.4, hz - 0.6, 1.25], [8.6, top + 11.0, hz + 0.6, 1.0], [7.6, top + 15.6, hz + 3.0, 0.5]], HEAD)
			_curve(horn, [[1.9, top + 0.8, hz + 2.0, 1.1], [3.4, top + 4.4, hz + 6.6, 0.4]], HEAD)
			_curve(horn, [[4.6, top + 4.6, hz + 0.2, 1.0], [5.2, top + 10.6, hz + 4.0, 0.4]], HEAD)
			detail(func() -> void:
				_curve(horn, [[8.0, top + 9.4, hz + 0.2, 0.9], [11.6, top + 13.4, hz + 2.2, 0.35]], HEAD)
				b(glow(p[2], 0.8, {"tone": 0.0}), 0, top - 0.5, hf - 1.6, 1.5, 0.9, 1.5, HEAD, {"turn": Vector3(0, PI / 4, 0)}))
		"hare":
			b(flat(c, {"fine": 2.0, "marks": [["e", 0.6, 0.8, -0.6, -1.0, p[1]]]}), 1.8, top - 0.5, hz + 2.0, 2.3, 6.4, 1.3, EAR, {"twin": 1, "turn": Vector3(-0.16, 0, -0.1)})
			taper(flat(c, {"tip": p[2], "tip0": 0.3}), [[2.4, top + 5.4, hz + 1.1, 2.1, 1.2, EAR], [3.3, top + 8.6, hz - 0.8, 0.8, 0.8, EAR]], {"twin": 1, "caps": "end", "up": Vector3.BACK})
			detail(func() -> void: b(coat(p[1].lerp(c, 0.65)), 0, hy - 1.0, hz + 1.0, 5.4, 4.4, 3.4, HEAD)) # a ruff
		"ibex": # big ringed horns in a half circle
			b(flat(c, {"marks": [["e", 0.6, 0.5, -0.3, -0.5, p[3]]]}), x + 1.2, top - 3.4, hz + 1.2, 3.0, 1.8, 1.4, EAR, {"twin": 1, "turn": Vector3(0, 0, -0.3)})
			var way := [[1.7, top - 0.6, hz + 4.0], [2.3, top + 5.0, hz + 4.2], [3.0, top + 9.4, hz + 1.6], [3.8, top + 11.2, hz - 2.6], [4.6, top + 10.0, hz - 6.8], [5.2, top + 6.4, hz - 9.4]]
			var wide := [2.8, 2.6, 2.3, 1.9, 1.4, 0.5]
			var horn := flat(p[1], {"tip": p[1].darkened(0.2), "tip0": 0.8})
			_curve(horn, range(6).map(func(i): return way[i] + [wide[i]]), HEAD)
			detail(func() -> void:
				for i in [0, 1, 3]: # rings
					var t := 0.45
					var a: Array = way[i]; var e: Array = way[i + 1]
					var from := Vector3(a[0], a[1], a[2]); var to := Vector3(e[0], e[1], e[2])
					var m := from.lerp(to, t)
					var d := (to - from).normalized() * 0.45
					var w: float = lerpf(wide[i], wide[i + 1], t) + 0.7
					_curve(flat(p[1].lightened(0.16)), [[m.x - d.x, m.y - d.y, m.z - d.z, w], [m.x + d.x, m.y + d.y, m.z + d.z, w]], HEAD, {"caps": "both"}))
			taper(flat(c.darkened(0.08)), [[0, hy + 0.6, hf + 0.8, 3.2, 2.6, JAW], [0, hy - 6.0, hf - 0.4, 0.7, 0.7, JAW]], {"caps": "end"})
		"stalker": # a long skull of plates, open in front, hooked jaws at the sides
			var plate_ := coat(p[1], {"tone": 0.05})
			taper(plate_, [[0, top - 0.6, hz - 2.6, 5.0, 2.4, HEAD], [0, top + 0.5, hz + 3.0, hw + 0.8, 2.4, HEAD], [0, top - 1.2, hf + 2.6, 3.8, 1.6, HEAD]])
			_curve(flat(p[3]), [[x - 0.2, top - 0.8, hz + 1.2, 2.2], [x + 2.6, top + 3.2, hz - 2.4, 1.6], [x + 3.4, top + 7.6, hz - 3.4, 0.4]], HEAD)
			_curve(gem(0.6), [[1.2, top + 0.6, hz, 1.6], [1.8, top + 4.6, hz - 3.6, 0.35]], HEAD)
			detail(func() -> void:
				_curve(flat(p[3].lightened(0.1)), [[x - 0.2, hy + 1.2, hf - 1.0, 1.4], [x + 1.0, hy - 0.8, hf + 2.6, 1.1], [x - 1.2, hy - 1.8, hf + 5.0, 0.35]], JAW)
				b(gem(0.7), x + 0.05, hy + 1.2, hz + 3.4, 0.6, 0.9, 4.4, HEAD, {"twin": 1, "turn": Vector3(0.2, 0, 0)}))
		"hog": # a saw of crystals between the ears
			super(like, id, c, hw, hh, hl, hy, hz, hf, ear)
			_crystal(Vector3(0, top, hz + 4.6), Vector3(0, top + 6.4, hz + 7.4), 2.4, HEAD)
			_crystal(Vector3(2.4, top, hz + 3.4), Vector3(4.4, top + 4.6, hz + 5.0), 1.9, HEAD, true)
		_: super(like, id, c, hw, hh, hl, hy, hz, hf, ear)

func _frog() -> void: # stones of light on its back, and eyes that give it away
	super()
	detail(func() -> void:
		_crystal(Vector3(0, 10.0, -1.6), Vector3(0, 17.0, -5.0), 2.8, G_BODY)
		_crystal(Vector3(2.4, 9.0, -3.0), Vector3(5.4, 13.8, -6.8), 2.2, G_BODY, true)
		for q in [[4.7, 4.6]]: b(gem(0.7), 5.2, q[0], q[1] - 2.0, 0.6, 1.2, 1.2, G_BODY, TW))

func _body_parts(like: String, id: String, c: Color, leg: float, W: float, H: float, L: float, fw: float, fh: float) -> void:
	var back := leg + H
	var z := -L * 0.5
	match k.get("like", ""):
		"stag":
			super(like, id, c, leg, W, H, L, fw, fh)
			var mane := coat(p[1], {"tone": 0.03})
			detail(func() -> void:
				taper(mane, [[0, leg + fh + 4.4, L * 0.5 + 1.0, 4.6, 4.2, NECK, CHEST, 0.4], [0, leg + 4.6, L * 0.5 + 1.6, 5.0, 4.0, CHEST], [0, leg - 1.0, L * 0.5 + 0.4, 1.8, 1.8, CHEST]], {"up": Vector3.BACK})
				for q in [[L * 0.2, 0.68, CHEST]]: b(glow(p[2], 0.7, {"tone": 0.0}), (W if q[2] == HIPS else fw) * 0.5 + 0.42, leg + H * q[1], q[0], 0.5, 1.1, 1.1, q[2], {"twin": 1, "turn": Vector3(PI / 4, 0, 0)}))
			taper(mane, [[0, back - 1.4, z - 0.8, 2.6, 2.4, TAIL], [0, back - 9.0, z - 2.0, 0.7, 0.7, TAIL2]], {"caps": "end", "up": Vector3.BACK})
		"hare": # wings in three rows of feathers
			b(coat(p[1].lerp(c, 0.7), {"grain": "wool"}), 0, back - 4.4, z - 1.4, 3.8, 3.8, 3.4, TAIL)
			pair(Vector3(2.6, leg + fh - 0.6, L * 0.2), CHEST)
			var y := leg + fh - 0.4
			var zz := L * 0.2
			var o := {"twin": 1, "wing": 1, "caps": "end"}
			taper(flat(c), [[2.2, y, zz + 0.6, 4.2, 1.1, TRUNK], [7.0, y + 1.0, zz - 0.2, 3.4, 0.9, TRUNK], [10.4, y + 1.6, zz - 1.8, 1.6, 0.6, TRUNK]], o)
			detail(func() -> void:
				for i in 4: taper(flat(p[2].lerp(c, 0.15 * i)), [[3.4 + i * 1.9, y + 0.1 + i * 0.2, zz - 1.0 - i * 0.3, 2.0, 0.6, TRUNK], [5.0 + i * 2.5, y + 0.5 + i * 0.3, zz - 5.4 + i * 0.3, 1.1, 0.35, TRUNK]], {"twin": 1, "caps": "end"}))
			afar(func() -> void: taper(flat(p[2]), [[3.4, y, zz - 2.6, 3.6, 0.5, TRUNK], [10.6, y + 1.2, zz - 3.8, 2.2, 0.4, TRUNK]], o))
		"ibex":
			super(like, id, c, leg, W, H, L, fw, fh)
			detail(func() -> void:
				b(coat(p[1].lerp(c, 0.7), {"grain": "wool"}), 0, leg - 1.0, L * 0.3, fw - 2.0, 4.0, 5.6, CHEST)
				for i in 2: b(coat((p[1] as Color).lerp(c, 0.45), {"tone": 0.03}), 0, leg + fh - 0.4 - i * 0.12, L * 0.34 - i * 6.0, 2.4, 1.3, 5.0, CHEST if i < 1 else HIPS, {"turn": Vector3(-0.18, 0, 0)}))
		"hog":
			super(like, id, c, leg, W, H, L, fw, fh)
			for q in [[L * 0.2, 6.4, 2.6, CHEST], [-L * 0.12, 5.4, 2.4, HIPS], [-L * 0.36, 3.8, 1.9, HIPS]]: _crystal(Vector3(2.0, back + 1.0, q[0]), Vector3(4.0, back + 1.0 + q[1], q[0] - q[1] * 0.6), q[2], q[3], true)
		"stalker": # shoulders higher than the head, a spine of crystals, cracks full of light, a whip of a tail
			var plate_ := coat(p[1], {"tone": 0.05})
			taper(plate_, [[0, leg + fh - 0.6, -1.0, W, 4.2, CHEST, HIPS, 0.5], [0, leg + fh + 1.2, L * 0.24, fw + 0.8, 5.6, CHEST], [0, leg + fh - 0.6, L * 0.5, fw - 2.4, 4.0, CHEST]])
			taper(plate_, [[0, back - 1.0, z + 1.0, W - 1.6, 3.0, HIPS], [0, back - 0.2, z + 5.0, W, 3.4, HIPS]])
			for q in [[L * 0.3, 7.0, 2.0, CHEST], [L * 0.06, 8.6, 2.3, CHEST], [-L * 0.16, 6.2, 2.0, HIPS], [-L * 0.36, 4.4, 1.6, HIPS]]:
				var y: float = (leg + fh + 2.6) if q[3] == CHEST else back + 0.4
				s.only = 1 if q[2] < 1.9 else 0
				_crystal(Vector3(1.4, y - 1.0, q[0]), Vector3(2.8, y + q[1], q[0] - q[1] * 0.7), q[2], q[3], true)
			s.only = 0
			detail(func() -> void:
				for q in [[L * 0.36, 0.7, 5.0, 0.5, CHEST], [L * 0.2, 0.42, 4.4, -0.4, CHEST], [-L * 0.3, 0.55, 4.0, 0.5, HIPS]]: b(gem(0.65), (fw if q[4] == CHEST else W) * 0.5 + 0.15, leg + H * q[1] - 0.4, q[0], 0.6, 0.8, q[2], q[4], {"twin": 1, "turn": Vector3(q[3], 0, 0)})
				for q in [[fw * 0.5 + 1.1, L * 0.5 - 1.8, F1], [W * 0.5 + 0.9, z + 2.2, B1]]: b(plate_, q[0], leg - 0.4, q[1], 1.8, 5.4, 3.8, q[2], {"twin": 1, "turn": Vector3(0, 0, 0.12)})
				for q in [[F2, L * 0.5 - 1.6], [B3, z + 1.6]]: _crystal(Vector3(W * 0.5 - 0.3, leg * 0.46, q[1] - 1.0), Vector3(W * 0.5 + 0.6, leg * 0.62, q[1] - 3.8), 1.1, q[0], true, 0.6))
			taper(coat(c), [[0, back - 1.6, z + 0.6, 3.0, 3.0, TAIL], [0, back - 2.6, z - 5.0, 2.2, 2.2, TAIL]])
			taper(coat(p[1]), [[0, back - 2.6, z - 4.6, 2.2, 2.2, TAIL2], [0, back - 1.0, z - 12.0, 1.4, 1.4, TAIL2]])
			_crystal(Vector3(0, back - 1.2, z - 11.0), Vector3(0, back + 2.0, z - 17.0), 2.0, TAIL2)
		_: super(like, id, c, leg, W, H, L, fw, fh)

# ------------------------------------------------------------------ shard wyrms: many legs, the front held up like a snake about to strike
enum {Y_MID, Y_N1, Y_N2, Y_N3, Y_HEAD, Y_EYES, Y_JAW, Y_B1, Y_B2, Y_B3, Y_B4, Y_MAND, Y_MANDL, Y_LEG}
const WYRM_LEGS := 7
func _wyrm() -> void:
	plan = "wyrm"
	s.first_twin = Y_MAND
	_scale(74.0, 2)
	var at := [Vector3(0, 8, 0), Vector3(0, 9.4, 9), Vector3(0, 14, 16), Vector3(0, 21.6, 20), Vector3(0, 28.6, 22)] # the middle, up the neck, the head
	var tail := [Vector3(0, 8.4, -8), Vector3(0, 8.0, -16), Vector3(0, 7.2, -24), Vector3(0, 8.4, -32), Vector3(0, 14.4, -39)]
	bones([[at[0], -1], [at[1], Y_MID], [at[2], Y_N1], [at[3], Y_N2], [at[4], Y_N3], [Vector3(0, 31, 30), Y_HEAD], [Vector3(0, 27, 25), Y_HEAD], [tail[0], Y_MID], [tail[1], Y_B1], [tail[2], Y_B2], [tail[3], Y_B3]])
	pair(Vector3(3.4, 27, 30), Y_HEAD)
	var hold := [Y_N1, Y_MID, Y_MID, Y_B1, Y_B1, Y_B2, Y_B3]
	var spots_ := [11.0, 5.0, -2.0, -9.6, -14.0, -20.4, -26.6]
	for i in WYRM_LEGS: pair(Vector3(4.4, 7.0, spots_[i]), hold[i])
	info = {"leg": 7.0 * px, "size": k.size[1]}
	var c := p[0] as Color
	var core := coat(c, {"tone": 0.05})
	var shell := [coat(p[1], {"tone": 0.05}), coat(p[1].lightened(0.05), {"tone": 0.05})]
	# the body: a dark core, light in the gaps, plates like the tiles of a roof
	taper(core, [[0, 8.4, -33.0, 4.0, 4.0, Y_B4, Y_B3, 0.5], [0, 7.2, -24.0, 7.0, 6.0, Y_B3, Y_B2, 0.5], [0, 8.0, -16.0, 8.6, 7.4, Y_B2, Y_B1, 0.5], [0, 8.4, -8.0, 9.6, 8.2, Y_B1, Y_MID, 0.5], [0, 8.2, 0.0, 10.0, 8.6, Y_MID], [0, 9.4, 9.0, 9.4, 8.2, Y_N1, Y_MID, 0.5], [0, 14.0, 16.0, 8.4, 7.4, Y_N2, Y_N1, 0.5], [0, 21.6, 20.0, 7.4, 6.6, Y_N3, Y_N2, 0.5], [0, 29.0, 22.4, 6.4, 6.0, Y_HEAD, Y_N3, 0.5]])
	var line := [[at[3], at[4], 9.0, Y_N3, 5.0], [at[2], at[3], 10.0, Y_N2, 7.4], [at[1], at[2], 11.0, Y_N1, 9.0], [at[0], at[1], 12.0, Y_MID, 10.0], [tail[0], at[0], 12.0, Y_MID, 9.4], [tail[1], tail[0], 11.0, Y_B1, 8.4], [tail[2], tail[1], 9.6, Y_B2, 7.0], [tail[3], tail[2], 7.6, Y_B3, 5.6]]
	for i in line.size():
		var q: Array = line[i]
		var from: Vector3 = q[0]; var to: Vector3 = q[1]
		var d := (to - from).normalized()
		var up_ := Vector3(0, d.z, -d.y)
		var w: float = q[2]
		var a := from + up_ * w * 0.2 - d * 1.6
		var e := to + up_ * w * 0.12 - d * 0.6
		s.only = 1
		taper(shell[i % 2], [[0, a.y, a.z, w + 1.2, w * 0.62, q[3]], [0, e.y, e.z, w - 1.4, w * 0.6, q[3]]], {"up": up_})
		var foot := from.lerp(to, 0.35) + up_ * w * 0.42
		var tip := foot + up_ * float(q[4]) - d * float(q[4]) * 0.55
		s.only = i % 2
		_crystal(foot, tip, w * 0.24, q[3])
		var side := Vector3(w * 0.36, 0, 0)
		s.only = 1
		_crystal(foot + side - up_ * 0.8, tip * 0.45 + foot * 0.55 + side * 2.0, w * 0.17, q[3], true)
		s.only = 0
		detail(func() -> void:
			var gap := from + up_ * w * 0.16 - d * 1.9
			b(gem(0.65), 0, gap.y - w * 0.26, gap.z, w + 0.5, w * 0.52, 0.9, q[3], {"turn": Vector3(-atan2(d.y, d.z), 0, 0)}))
	# the head: a wedge of plates, four eyes, two hooks beside the mouth
	afar(func() -> void: taper(core, [[0, 29.6, 20.4, 8.0, 7.0, Y_HEAD], [0, 28.6, 34.0, 5.0, 4.0, Y_HEAD]]))
	s.only = 1
	taper(core, [[0, 28.6, 20.4, 7.4, 6.4, Y_HEAD], [0, 29.6, 26.0, 9.0, 6.8, Y_HEAD], [0, 28.6, 33.0, 6.0, 4.0, Y_HEAD]])
	taper(shell[0], [[0, 32.4, 19.0, 8.0, 3.4, Y_HEAD], [0, 33.4, 26.0, 9.8, 3.2, Y_HEAD], [0, 30.8, 34.4, 4.6, 2.2, Y_HEAD]])
	taper(shell[1], [[0, 26.0, 23.4, 6.4, 2.4, Y_JAW], [0, 25.6, 29.0, 5.6, 2.2, Y_JAW], [0, 26.0, 32.6, 3.0, 1.4, Y_JAW]])
	_curve(flat(p[3]), [[3.6, 27.0, 28.6, 1.9], [6.6, 25.4, 33.0, 1.5], [3.2, 24.4, 37.6, 0.4]], Y_MAND)
	_curve(gem(0.7), [[3.0, 33.8, 23.0, 2.2], [5.6, 38.0, 17.6, 1.6], [6.6, 41.6, 11.6, 0.4]], Y_HEAD)
	s.only = 0
	_crystal(Vector3(0, 34.0, 24.0), Vector3(0, 41.0, 16.0), 2.2, Y_HEAD)
	eyes("s", 4.55, 30.4, 28.0, 3.4, 1.7, Y_EYES, lit())
	detail(func() -> void:
		eyes("s", 4.75, 30.6, 24.6, 1.8, 1.2, Y_EYES, lit())
		for i in 2: b(flat(p[3]), 2.6 - i * 0.6, 26.4, 28.0 + i * 2.2, 0.6, 1.4, 0.7, Y_HEAD, TW))
	# the end of the tail stands up like a hook of crystal
	taper(shell[1], [[0, 8.4, -31.0, 4.6, 4.2, Y_B4], [0, 13.4, -37.6, 3.0, 3.0, Y_B4]], {"up": Vector3.BACK})
	_crystal(Vector3(0, 12.6, -37.0), Vector3(0, 23.0, -36.0), 3.2, Y_B4)
	detail(func() -> void: _crystal(Vector3(1.0, 11.0, -35.6), Vector3(4.4, 16.6, -38.6), 1.7, Y_B4, true))
	for i in WYRM_LEGS: # two parts: up and out, then down to a point
		var bone := Y_LEG + i * 2
		var z: float = spots_[i]
		var big := 1.0 - 0.05 * i
		var y0 := 7.0 if i else 9.0
		s.only = 1
		_curve(core, [[4.0, y0, z, 1.7], [9.4 * big, y0 + 3.2, z + 0.6 - i * 0.5, 1.8]], bone)
		_curve(flat(p[3]), [[9.0 * big, y0 + 3.6, z + 0.6 - i * 0.5, 2.0], [11.6 * big, 3.6, z + 0.9 - i * 0.7, 1.2], [12.6 * big, 0.0, z + 1.2 - i * 0.8, 0.35]], bone)
		s.only = 2 # far away every second leg, in one piece
		if i % 2 == 0: taper(flat(p[3]), [[7.0 * big, y0 + 1.0, z, 3.4, 1.8, bone], [12.4 * big, 0.0, z + 1.2 - i * 0.8, 0.6, 0.6, bone]], {"twin": 1, "up": Vector3.BACK, "caps": "none"})
	s.only = 0

# ------------------------------------------------------------------ storm serpents: a long body that flies on two wings
enum {D_MID, D_N1, D_N2, D_HEAD, D_EYES, D_JAW, D_B1, D_B2, D_B3, D_B4, D_WING, D_WINGL, D_TIP, D_TIPL}
func _drake() -> void:
	plan = "drake"
	s.first_twin = D_WING
	_scale(84.0, 2)
	var y := 12.0
	bones([[Vector3(0, y, 0), -1], [Vector3(0, y + 1.0, 9), D_MID], [Vector3(0, y + 5.0, 17), D_N1], [Vector3(0, y + 9.0, 24), D_N2], [Vector3(0, y + 11.4, 30), D_HEAD], [Vector3(0, y + 7.6, 26), D_HEAD],
		[Vector3(0, y, -9), D_MID], [Vector3(0, y, -20), D_B1], [Vector3(0, y, -31), D_B2], [Vector3(0, y, -42), D_B3]])
	pair(Vector3(3.6, y + 3.0, 4.0), D_MID)
	pair(Vector3(17.0, y + 7.0, 1.0), D_WING, 1)
	info = {"leg": 0.5, "size": k.size[1], "fast": k.size[2]}
	var c := p[0] as Color
	var skin := coat(c, {"tone": 0.05, "under": p[3], "low": 0.24})
	var top := [coat(p[1], {"tone": 0.05}), coat(p[1].lightened(0.06), {"tone": 0.05})]
	var rows := [[0, y, -49.0, 1.0, 1.4, D_B4], [0, y, -42.0, 2.8, 3.2, D_B4, D_B3, 0.5], [0, y, -31.0, 4.8, 5.0, D_B3, D_B2, 0.5], [0, y, -20.0, 6.4, 6.4, D_B2, D_B1, 0.5], [0, y, -9.0, 7.8, 7.8, D_B1, D_MID, 0.5], [0, y + 0.4, 1.0, 8.8, 8.8, D_MID], [0, y + 1.6, 9.0, 7.8, 8.0, D_N1, D_MID, 0.5], [0, y + 5.0, 17.0, 6.2, 6.4, D_N2, D_N1, 0.5], [0, y + 9.0, 24.4, 5.6, 5.6, D_HEAD, D_N2, 0.5]]
	taper(skin, rows)
	detail(func() -> void: # scales over scales, light on the flanks
		for i in 9: plate(top[i % 2], rows, "t", 15.0 - i * 6.4, 8.0 - i * 6.4, -0.62, 0.62, 0.75, 0.25)
		for i in 7: plate(gem(0.7), rows, "r", 5.6 - i * 6.4, 3.2 - i * 6.4, -0.12, 0.1, 0.5, 0.35))
	for i in 8: # a comb of crystals, the biggest between the wings
		var z := 12.0 - i * 7.0
		var q := along(rows, z)
		var h: float = [4.4, 6.4, 7.6, 6.8, 5.8, 4.8, 3.8, 3.0][i]
		s.only = i % 2
		var y0: float = q[0] + q[2] * 0.5 - 0.4
		_crystal(Vector3(0, y0, z), Vector3(0, y0 + h, z - h * 0.9), 1.9 - i * 0.13, q[3])
	s.only = 0
	# the head: a long snout, brows that run out into horns
	var hy := y + 10.4
	taper(coat(c, {"tone": 0.05}), [[0, hy, 22.6, 6.6, 6.0, D_HEAD], [0, hy + 0.6, 28.0, 7.4, 5.8, D_HEAD], [0, hy - 0.4, 34.0, 5.0, 3.6, D_HEAD], [0, hy - 0.8, 39.0, 3.2, 2.4, D_HEAD]])
	taper(top[0], [[0, hy + 3.6, 23.0, 5.4, 1.8, D_HEAD], [0, hy + 3.4, 29.0, 6.2, 1.6, D_HEAD], [0, hy + 1.0, 37.4, 2.6, 1.0, D_HEAD]])
	taper(coat(p[3], {"tone": 0.04}), [[0, hy - 3.4, 24.6, 5.4, 2.0, D_JAW], [0, hy - 3.0, 32.0, 4.4, 1.8, D_JAW], [0, hy - 2.8, 37.6, 2.6, 1.2, D_JAW]])
	_curve(flat(p[1].lightened(0.2), {"tip": p[2], "tip0": 0.55, "shine": [0, 0.1, 0.2]}), [[2.4, hy + 3.2, 25.0, 2.2], [4.6, hy + 6.8, 18.6, 1.7], [5.4, hy + 10.4, 11.6, 0.4]], D_HEAD)
	eyes("s", 3.72, hy + 1.4, 28.6, 3.0, 1.7, D_EYES, lit())
	detail(func() -> void:
		for i in 3: _curve(top[1], [[3.0, hy - 0.4 - i * 1.3, 24.4, 1.6], [6.4 - i * 0.5, hy + 0.4 - i * 2.6, 18.6 + i, 0.4]], D_HEAD) # a frill
		for i in 4: b(flat(Color("#efe6ff")), 2.1 - i * 0.22, hy - 3.0 + i * 0.1, 31.6 + i * 1.9, 0.6, 1.6, 0.7, D_HEAD, TW)
		_curve(gem(0.6), [[1.4, hy - 3.6, 35.0, 0.6], [2.8, hy - 6.6, 30.0, 0.25]], D_JAW))
	# wings: an arm, a hand of three fingers, skin in between that lets some light through
	var arm := coat(p[1], {"tone": 0.04})
	var web := glow(c.lerp(p[2], 0.42), 0.32, {"tone": 0.03, "tip": p[2].lerp(c, 0.25), "tip0": 0.55})
	taper(arm, [[3.0, y + 3.0, 4.4, 3.0, 2.6, D_WING], [17.4, y + 7.2, 6.4, 2.2, 2.0, D_WING]], {"twin": 1, "wing": 1})
	taper(web, [[3.4, y + 2.6, -1.0, 11.0, 0.7, D_WING], [10.0, y + 4.8, -1.6, 14.0, 0.6, D_WING], [17.2, y + 7.0, -1.8, 16.0, 0.5, D_WING]], {"twin": 1, "wing": 2, "caps": "none"})
	taper(web, [[17.0, y + 7.0, -1.8, 16.0, 0.5, D_TIP], [25.0, y + 7.6, -3.2, 13.0, 0.45, D_TIP], [33.0, y + 7.4, -6.0, 7.0, 0.4, D_TIP], [38.0, y + 6.8, -9.4, 1.4, 0.3, D_TIP]], {"twin": 1, "wing": 2, "caps": "none"})
	taper(arm, [[17.0, y + 7.2, 6.4, 2.2, 1.9, D_TIP], [28.0, y + 8.0, 3.0, 1.6, 1.4, D_TIP], [38.4, y + 6.8, -8.4, 0.6, 0.6, D_TIP]], {"twin": 1, "wing": 1})
	detail(func() -> void:
		_crystal(Vector3(17.2, y + 7.6, 6.4), Vector3(18.6, y + 12.0, 9.6), 1.7, D_WING, true)
		taper(arm, [[17.2, y + 7.4, 5.6, 1.3, 1.2, D_TIP], [22.0, y + 7.6, -9.6, 0.5, 0.5, D_TIP]], {"twin": 1})
		taper(arm, [[17.6, y + 7.5, 5.8, 1.3, 1.2, D_TIP], [30.4, y + 7.7, -9.0, 0.5, 0.5, D_TIP]], {"twin": 1})
		taper(arm, [[15.4, y + 6.8, 5.4, 1.2, 1.1, D_WING], [11.4, y + 5.2, -8.6, 0.5, 0.5, D_WING]], {"twin": 1}))
	# a rudder at the end of the tail
	s.only = 1
	for sg in [1.0, -1.0]: taper(web, [[0, y + sg * 0.6, -43.0, 0.7, 4.6, D_B4], [0, y + sg * 5.6, -50.0, 0.5, 3.0, D_B4]], {"caps": "end", "up": Vector3.BACK})
	_crystal(Vector3(0, y, -47.0), Vector3(0, y + 0.6, -56.0), 1.6, D_B4)
	s.only = 0
