class_name DeadFigure
## Zombies: people of long ago in what is left of their clothes. Everything a player can wear works for them (the Look); this
## adds what happened since. Worn like a helmet, a suit and something on the back (Avatar.set_gear, "wear" in the data):
## a face with sunken burning eyes and a hanging jaw, with or without something on the head ("dead_face", "dead_lamp" of a
## miner, "dead_cap" of a guard, "dead_straw" of a farmer, "dead_glasses" of a scholar, "dead_bloom", "dead_frost" and
## "dead_visor", a broken space helmet), a body with holes ("dead_body", "dead_ice", "dead_moss") and what they carried
## ("dead_tools", "dead_books", "dead_shield"). Skin and eyes: "dead" in the look, one of Look.DEAD.

const HATS := ["hair_top", "hat", "face"]
const COVERS := {"dead_face": [], "dead_lamp": HATS, "dead_cap": HATS, "dead_straw": HATS, "dead_glasses": ["face"], "dead_bloom": ["hat"], "dead_frost": ["hat"],
	"dead_visor": ["hair_top", "hair_hang", "hat", "ears", "ear_gear"], "dead_body": [], "dead_ice": [], "dead_moss": [], "dead_tools": ["back"], "dead_books": [], "dead_shield": []}

static func draw(f: Figure, kind: String) -> void:
	if not COVERS.has(kind): return
	f.zone = ""
	if kind in ["dead_body", "dead_ice", "dead_moss"]: return _body(f, kind)
	if kind in ["dead_tools", "dead_books", "dead_shield"]: return _back(f, kind)
	_face(f, kind == "dead_glasses")
	match kind:
		"dead_lamp": # a helmet with a lamp that still burns
			f.hb(Vector3(0, 8.4, 0.2), Vector3(9.3, 2.6, 9.4), "hat", Vector3.ZERO, Figure.HEAD, 1.04, 0.9)
			f.hb(Vector3(0, 9.8, 0.3), Vector3(6.6, 1.0, 7.0), "hat", Vector3.ZERO, Figure.HEAD, 1.2, 0.5)
			f.hb(Vector3(0, 9.6, 0.3), Vector3(1.6, 1.8, 8.6), "hat2", Vector3.ZERO, Figure.HEAD, 1.0, 0.4)
			f.hb(Vector3(0, 7.2, -0.4), Vector3(10.6, 0.8, 11.4), "hat2", Vector3(0.05, 0, 0), Figure.HEAD, 1.0, 0.3)
			f.hb(Vector3(0, 8.8, -5.0), Vector3(3.4, 3.0, 1.4), "metal", Vector3.ZERO, Figure.HEAD, 1.0, 0.5)
			RaiderFigure._glow(f, f._hp(Vector3(0, 8.8, -5.9)), Vector3(2.2, 1.9, 0.5) * (f.d.head / 8.0), Figure.HEAD, Vector3.ZERO, "white")
			if not f.far: f.hb(Vector3(4.6, 7.9, 1.0), Vector3(0.6, 0.6, 8.0), "dark")
		"dead_cap": # the cap of a uniform, wide on top, with a peak
			f.hb(Vector3(0, 7.7, 0.2), Vector3(9.0, 1.4, 9.0), "dark", Vector3.ZERO, Figure.HEAD, 1.0, 0.3)
			f.hb(Vector3(0.2, 9.4, 0.3), Vector3(10.8, 2.2, 10.6), "hat", Vector3(0.1, 0, -0.1), Figure.HEAD, 0.84, 0.7)
			f.hb(Vector3(0, 7.0, -5.4), Vector3(7.6, 0.6, 3.0), "dark", Vector3(-0.3, 0, 0), Figure.HEAD, 1.0, 0.2)
			f.hb(Vector3(0, 8.9, -5.0), Vector3(1.8, 1.8, 0.7), "gold", Vector3(0.1, 0, 0.785), Figure.HEAD, 1.0, 0.2)
			if not f.far: f.hb(Vector3(0, 7.7, -4.5), Vector3(7.4, 0.5, 0.4), "gold")
		"dead_straw": # frayed, a piece of the brim is gone
			f.hb(Vector3(-0.8, 7.9, 0.2), Vector3(12.6, 0.8, 15.4), "straw", Vector3(0.05, 0, 0.07), Figure.HEAD, 1.0, 0.3)
			f.hb(Vector3(6.6, 8.3, 2.6), Vector3(3.2, 0.7, 9.6), "straw", Vector3(0.05, 0, 0.16), Figure.HEAD, 1.0, 0.2)
			f.hb(Vector3(0, 9.8, 0.2), Vector3(8.6, 3.2, 8.6), "straw", Vector3.ZERO, Figure.HEAD, 1.12, 0.6)
			f.hb(Vector3(0, 8.8, 0.2), Vector3(9.9, 1.0, 9.9), "c2")
			if not f.far: for q in [[-6.8, -5.6, 0.4], [5.0, -7.0, -0.3], [-2.4, 7.8, 0.1]]: f.hb(Vector3(q[0], 7.6, q[1]), Vector3(1.4, 0.5, 2.4), "straw", Vector3(-0.3, q[2] * 2.0, q[2]))
		"dead_glasses":
			for k in [-1, 1]:
				for q in [[0, 1.45, 3.7, 0.6], [0, -1.35, 3.7, 0.6], [-1.6, 0, 0.6, 2.5], [1.6, 0, 0.6, 2.5]]: f.hb(Vector3(2.1 * k + q[0], 3.8 + q[1], -5.1), Vector3(q[2], q[3], 0.6), "metal", Vector3.ZERO, Figure.HEAD, 1.0, 0.0)
				f.hb(Vector3(4.3 * k, 4.6, -2.2), Vector3(0.4, 0.6, 5.6), "metal")
			f.hb(Vector3(0, 4.2, -5.1), Vector3(1.0, 0.5, 0.5), "metal")
		"dead_bloom": # overgrown: a flower where an ear was, buds between the hair
			for q in [[2.9, 9.0, -2.2, 1.0], [-2.4, 9.3, 1.6, 0.85], [-1.6, 8.9, -3.4, 0.6], [-5.0, 5.6, 0.6, 1.1]]:
				if f.far and q[3] < 0.9: continue
				for i in 5: f.hb(Vector3(q[0] + cos(i * TAU / 5) * 1.5 * q[3], q[1] + 0.4, q[2] + sin(i * TAU / 5) * 1.5 * q[3]), Vector3(1.7, 0.7, 1.7) * q[3], "hat" if i % 2 else "hat2", Vector3(0, i * TAU / 5, 0.25), Figure.HEAD, 0.8, 0.2)
				RaiderFigure._glow(f, f._hp(Vector3(q[0], q[1] + 0.8, q[2])), Vector3(1.2, 1.0, 1.2) * q[3], Figure.HEAD, Vector3.ZERO, "glow")
		"dead_frost":
			f.hb(Vector3(0, 8.4, 0.3), Vector3(8.8, 1.2, 8.8), "white", Vector3.ZERO, Figure.HEAD, 1.06, 0.5)
			for q in [[2.4, 9.8, 0.4, 3.4, -0.3], [-0.4, 10.4, 1.4, 4.4, 0.05], [-2.8, 9.6, -0.6, 2.8, 0.35]]: RaiderFigure._glow(f, f._hp(Vector3(q[0], q[1], q[2])), Vector3(1.4, q[3], 1.4), Figure.HEAD, Vector3(0, 0, q[4]), "glow")
			if not f.far: for q in [[-2.6, 1.8], [0.4, 2.6], [2.4, 1.4]]: f.hb(Vector3(q[0], -0.9 - q[1] * 0.4, -3.6), Vector3(0.8, q[1], 0.8), "white", Vector3.ZERO, Figure.HEAD, 0.3, 0.1)
		"dead_visor": # what is left of a space helmet, the glass broken out
			f.hb(Vector3(0, 9.0, 0.6), Vector3(10.4, 1.7, 9.6), "white", Vector3.ZERO, Figure.HEAD, 1.0, 1.2)
			f.hb(Vector3(0, 4.2, 5.1), Vector3(10.4, 9.6, 1.5), "white", Vector3.ZERO, Figure.HEAD, 1.0, 1.2)
			f.hb(Vector3(0, -0.8, 0.4), Vector3(10.4, 1.6, 9.8), "white", Vector3.ZERO, Figure.HEAD, 1.0, 1.0)
			for k in [-1, 1]:
				f.hb(Vector3(5.1 * k, 4.2, 2.0), Vector3(1.3, 9.4, 6.4), "white", Vector3.ZERO, Figure.HEAD, 1.0, 0.5)
				f.hb(Vector3(5.9 * k, 4.4, 1.8), Vector3(0.8, 3.4, 3.4), "orange")
			for q in [[-4.2, 7.4, 0.5], [4.4, 1.0, -0.6], [2.4, 8.0, -0.9], [-3.6, 0.6, 0.8], [4.6, 5.6, 0.2]]: f.hb(Vector3(q[0], q[1], -4.7), Vector3(1.9, 2.6, 0.4), "glass", Vector3(0, 0, q[2]), Figure.HEAD, 0.2, 0.0)

static func _face(f: Figure, big: bool) -> void:
	# sunken eyes under a heavy brow, one side lower than the other
	f.hb(Vector3(0, 3.9, -3.75), Vector3(6.8, 2.7, 0.8), "dark", Vector3.ZERO, Figure.HEAD, 0.92, 0.2)
	f.hb(Vector3(0, 5.75, -4.1), Vector3(7.9, 1.2, 1.4), "skin", Vector3(-0.15, 0, 0.05), Figure.HEAD, 1.0, 0.3)
	f.hb(Vector3(0, 3.6, -4.2), Vector3(1.5, 2.8, 1.3), "skin", Vector3(-0.1, 0, 0), Figure.HEAD, 1.3, 0.3)
	for k in [-1, 1]:
		RaiderFigure._glow(f, f._hp(Vector3(2.15 * k, 3.95 - 0.12 * k, -4.15 if not big else -4.75)), Vector3(1.9 if not big else 2.8, 1.35 if not big else 2.2, 0.5) * (f.d.head / 8.0), Figure.HEAD, Vector3.ZERO, "glow")
		f.hb(Vector3(3.3 * k, 2.1, -3.7), Vector3(1.9, 1.5, 1.5), "skin", Vector3(0, 0, 0.25 * k), Figure.HEAD, 0.7, 0.4)
	# the mouth stands open, the jaw hangs to one side
	f.hb(Vector3(0.1, 1.0, -3.9), Vector3(4.8, 1.8, 0.6), "dark", Vector3.ZERO, Figure.HEAD, 0.9, 0.1)
	if not f.far: for x in [-1.6, -0.5, 1.5]: f.hb(Vector3(x, 1.6, -4.2), Vector3(0.8, 0.9, 0.4), "white", Vector3.ZERO, Figure.HEAD, 0.8, 0.1)
	f.hb(Vector3(0.35, -0.55, -3.3), Vector3(5.8, 1.6, 2.6), "skin", Vector3(0.2, 0, -0.09), Figure.HEAD, 0.85, 0.4)
	if not f.far: for x in [-0.6, 1.3]: f.hb(Vector3(x, 0.4, -4.3), Vector3(0.7, 0.8, 0.4), "white", Vector3.ZERO, Figure.HEAD, 1.1, 0.1)
	if f.far: return
	# a cheek is gone
	f.hb(Vector3(4.0, 1.7, -1.6), Vector3(0.5, 2.4, 2.8), "dark", Vector3(0.2, 0, 0))
	for z in [-2.4, -1.5, -0.6]: f.hb(Vector3(4.15, 1.6, z), Vector3(0.5, 1.4, 0.6), "white", Vector3.ZERO, Figure.HEAD, 0.9, 0.1)

static func _body(f: Figure, kind: String) -> void:
	var d: Dictionary = f.d
	var z: float = -d.td * 0.5 - 0.5 - d.bust
	# ribs show through a hole in the side
	var at := Vector3(-d.sh * 0.24, f.ty(0.44), z)
	f.box(at, Vector3(3.4, 4.0, 0.7), "dark", Figure.TORSO, Vector3(0, 0, 0.2), 0.8, 0.2)
	for i in 3: f.box(at + Vector3(-0.1, 1.2 - i * 1.25, -0.4), Vector3(3.2 - i * 0.3, 0.7, 0.5), "white", Figure.TORSO, Vector3(0, 0, 0.16), 1.0, 0.15)
	# one forearm down to the bone, the other wrapped
	var x: float = f.rest[Figure.ARM_L].x
	var y: float = d.shoulder - d.al * 0.68
	f.box(Vector3(x, y, -d.ad * 0.5 - 0.1), Vector3(d.aw * 0.7, 3.0, 0.6), "dark", Figure.ARM_L + 1, Vector3.ZERO, 0.8, 0.1)
	f.box(Vector3(x, y, -d.ad * 0.5 - 0.4), Vector3(0.9, 3.0, 0.6), "white", Figure.ARM_L + 1, Vector3.ZERO, 0.9, 0.2)
	if f.far: return
	for t in [0.6, 0.72]: f.sleeve(Figure.ARM_R, t, t + 0.09, 0.4, "shirt", 0.0, 0.1)
	# trousers torn at the knee, cloth that hangs in strips
	var lx: float = f.rest[Figure.LEG_R].x
	f.box(Vector3(lx, d.ll * 0.5, -d.ld * 0.5 - 0.45), Vector3(2.4, 2.2, 0.8), "skin", Figure.LEG_R + 1, Vector3(0, 0, 0.1), 0.7, 0.3)
	for q in [[-0.36, 2.8, 0.1], [0.1, 1.9, -0.12], [0.38, 3.2, 0.06]]: f.box(Vector3(d.hp * q[0], d.ll + 0.7 - q[1] * 0.5, -d.td * 0.5 - 0.55), Vector3(1.7, q[1], 0.5), "c1", Figure.COAT_R if q[0] > 0 else Figure.COAT_L, Vector3(0, 0, q[2]), 0.6, 0.1)
	for q in [[-0.3, 3.0], [0.2, 2.2]]: f.box(Vector3(d.hp * q[0], d.ll + 0.7 - q[1] * 0.5, d.td * 0.5 + 0.55), Vector3(2.0, q[1], 0.5), "c1", Figure.COAT_B, Vector3.ZERO, 0.6, 0.1)
	match kind:
		"dead_ice":
			for k in [-1, 1]: for q in [[0.2, 3.0, 0.4], [1.2, 2.0, 0.9]]: RaiderFigure._glow(f, Vector3((f.rest[Figure.ARM_R].x + q[0]) * k, d.shoulder + 0.6, 0.6 - q[0]), Vector3(1.3, q[1], 1.3), Figure.ARM_R if k > 0 else Figure.ARM_L, Vector3(0.1, 0, -q[2] * k), "glow")
			for i in 3: f.box(Vector3(-2.0 + i * 1.9, d.shoulder - 1.6 - (i % 2) * 0.5, z - 0.3), Vector3(1.6, 2.2 + (i % 2) * 1.4, 0.7), "white", Figure.TORSO, Vector3.ZERO, 0.4, 0.2)
		"dead_moss":
			for q in [[1, 0.8, 3.0], [-1, 0.2, 2.2]]:
				var arm := Figure.ARM_R if q[0] > 0 else Figure.ARM_L
				f.box(Vector3(f.rest[arm].x, d.shoulder + 0.2, 0), Vector3(d.aw + 1.4, 1.2, d.ad + 1.2), "c3", arm, Vector3(0, 0, -0.1 * q[0]), 1.1, 0.4)
				f.box(Vector3(f.rest[arm].x + 0.3 * q[0], d.shoulder + 1.6, q[1]), Vector3(0.9, 2.2, 0.9), "white", arm, Vector3(0, 0, -0.15 * q[0]), 1.2, 0.2)
				RaiderFigure._glow(f, Vector3(f.rest[arm].x + 0.5 * q[0], d.shoulder + 2.9, q[1]), Vector3(q[2], 1.1, q[2]), arm, Vector3(0, 0, -0.15 * q[0]), "glow")

static func _back(f: Figure, kind: String) -> void:
	var d: Dictionary = f.d
	var b: float = d.td * 0.5 + 1.0
	match kind:
		"dead_tools": # rope over the shoulder, an ore sack
			f.box(Vector3(0, d.shoulder - 4.4, b + 1.2), Vector3(5.6, 6.6, 3.0), "leather", Figure.TORSO, Vector3(0, 0, 0.08), 1.2, 1.0)
			f.box(Vector3(0, d.shoulder - 0.8, b + 1.0), Vector3(3.6, 1.2, 2.2), "straw", Figure.TORSO, Vector3.ZERO, 1.0, 0.4)
			for q in [[-1.2, 0.6, "metal"], [0.9, 0.9, "gold"]]: f.box(Vector3(q[0], d.shoulder - 0.4, b + 1.0 + q[1] * 0.3), Vector3(1.5, 1.5, 1.5), q[2], Figure.TORSO, Vector3(0.4, 0.6, 0.3), 0.8, 0.3)
			f.box(Vector3(0, d.shoulder - 4.6, -b + 0.0), Vector3(1.4, 11.0, 0.7), "straw", Figure.TORSO, Vector3(0, 0, -0.72), 1.0, 0.2)
		"dead_books": # a bag at the side, books sticking out
			f.box(Vector3(0, d.shoulder - 4.6, -b), Vector3(1.2, 11.6, 0.5), "leather", Figure.TORSO, Vector3(0, 0, 0.72), 1.0, 0.1)
			f.box(Vector3(0, d.shoulder - 4.6, b), Vector3(1.2, 11.6, 0.5), "leather", Figure.TORSO, Vector3(0, 0, -0.72), 1.0, 0.1)
			var h := Vector3(-d.hp * 0.5 - 1.6, d.ll + 0.2, 0.4)
			f.box(h, Vector3(2.6, 5.0, 5.4), "leather", Figure.HIPS, Vector3(0, 0, -0.06), 1.0, 0.5)
			for q in [[-1.5, "c2"], [0.1, "orange"], [1.5, "blue"]]: f.box(h + Vector3(0, 2.6, q[0]), Vector3(1.9, 2.6, 1.1), q[1], Figure.HIPS, Vector3(q[0] * 0.08, 0, 0), 1.0, 0.1)
		"dead_shield": # broken in two, still on the back
			f.box(Vector3(-0.8, d.shoulder - 4.6, b + 0.4), Vector3(6.0, 8.6, 1.0), "c1", Figure.TORSO, Vector3(0, 0, 0.3), 0.6, 0.3)
			f.box(Vector3(-0.8, d.shoulder - 4.6, b + 1.0), Vector3(1.4, 8.0, 0.6), "gold", Figure.TORSO, Vector3(0, 0, 0.3), 1.0, 0.2)
			f.box(Vector3(2.0, d.shoulder - 1.6, b + 0.6), Vector3(3.0, 2.2, 1.0), "metal", Figure.TORSO, Vector3(0, 0, -0.5), 0.5, 0.2)
