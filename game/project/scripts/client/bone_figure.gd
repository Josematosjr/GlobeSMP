class_name BoneFigure
## Skeletons with the bones of a player's body, so they walk, strike, shoot and hold up shields like one. Worn like a helmet, a
## suit and something on the back (Avatar.set_gear, "wear" in the data): a skull ("bone_skull", "bone_helm", "bone_crystal",
## "bone_char"), a body ("bone_body", "bone_plate" with armour of long ago, "bone_strap" of an archer) and "bone_quiver".
## Colours of the look: c1 bone, c2 cloth or armour, c3 what glows in the eyes.

const ALL := ["hair_top", "hair_hang", "hat", "face", "ears", "ear_gear", "collar", "beard", "neck", "chest", "arms", "shoulder", "waist", "coat", "legs", "chain", "back", "body"]
const COVERS := {"bone_skull": ALL, "bone_helm": ALL, "bone_crystal": ALL, "bone_char": ALL, "bone_body": ALL, "bone_plate": ALL, "bone_strap": ALL, "bone_quiver": []}

static func draw(f: Figure, kind: String) -> void:
	f.zone = ""
	match kind:
		"bone_skull", "bone_helm", "bone_crystal", "bone_char": _skull(f, kind)
		"bone_body", "bone_plate", "bone_strap": _bones(f, kind)
		"bone_quiver": _quiver(f)

static func _skull(f: Figure, kind: String) -> void:
	var g := 0.6
	f.hb(Vector3(0, 5.4, 0.3), Vector3(8.0, 5.6, 8.2), "c1", Vector3.ZERO, Figure.HEAD, 0.96, g)
	f.hb(Vector3(0, 8.0, 0.6), Vector3(6.6, 1.0, 6.8), "c1", Vector3.ZERO, Figure.HEAD, 1.15, 0.4)
	# brow, cheekbones and the hollow between them, so the eyes lie deep
	f.hb(Vector3(0, 4.5, -3.3), Vector3(7.2, 2.9, 1.0), "dark")
	f.hb(Vector3(0, 6.5, -4.0), Vector3(7.8, 1.3, 1.5), "c1", Vector3(-0.15, 0, 0), Figure.HEAD, 1.0, 0.3)
	f.hb(Vector3(0, 4.5, -4.1), Vector3(1.3, 2.9, 1.0), "c1", Vector3.ZERO, Figure.HEAD, 1.5, 0.2)
	f.hb(Vector3(0, 2.6, -3.7), Vector3(5.6, 1.5, 1.7), "c1", Vector3.ZERO, Figure.HEAD, 0.9, 0.3)
	for k in [-1, 1]:
		f.hb(Vector3(3.5 * k, 3.7, -3.4), Vector3(1.5, 1.9, 2.2), "c1", Vector3(0, 0, 0.2 * k), Figure.HEAD, 0.7, 0.3)
		RaiderFigure._glow(f, f._hp(Vector3(1.95 * k, 4.6, -4.0)), Vector3(1.35, 1.35, 0.4) * (f.d.head / 8.0), Figure.HEAD)
	if not f.far:
		f.hb(Vector3(0, 3.2, -4.6), Vector3(0.9, 1.0, 0.3), "dark")
		for x in [-1.8, -0.6, 0.6, 1.8]: f.hb(Vector3(x, 1.6, -4.2), Vector3(0.9, 1.0, 0.6), "white", Vector3.ZERO, Figure.HEAD, 0.8, 0.15)
	# the jaw hangs a little open
	f.hb(Vector3(0, -0.1, -3.2), Vector3(5.0, 1.3, 2.4), "c1", Vector3(0.12, 0, 0), Figure.HEAD, 0.85, 0.3)
	for k in [-1, 1]: f.hb(Vector3(2.7 * k, 0.9, -0.9), Vector3(0.9, 2.4, 3.4), "c1", Vector3(0.3, 0, 0), Figure.HEAD, 0.8, 0.2)
	match kind:
		"bone_helm":
			f.hb(Vector3(0, 7.8, 0.3), Vector3(9.2, 2.8, 9.4), "c2", Vector3.ZERO, Figure.HEAD, 1.04, 0.7)
			f.hb(Vector3(0, 9.3, 0.4), Vector3(1.4, 1.6, 8.4), "metal", Vector3.ZERO, Figure.HEAD, 1.0, 0.3)
			f.hb(Vector3(0, 6.3, -4.7), Vector3(9.4, 0.8, 0.8), "metal")
			f.hb(Vector3(4.6, 4.4, 1.4), Vector3(0.8, 4.6, 4.4), "c2", Vector3.ZERO, Figure.HEAD, 0.8, 0.3) # the other cheek guard is gone
		"bone_crystal": for q in [[2.0, 9.4, 0.6, 1.6, 4.0, -0.3], [-0.6, 10.0, -0.8, 1.8, 5.2, 0.08], [-2.8, 8.8, 1.6, 1.4, 3.2, 0.45]]: RaiderFigure._glow(f, f._hp(Vector3(q[0], q[1], q[2])), Vector3(q[3], q[4], q[3]), Figure.HEAD, Vector3(-0.1, 0, q[5]))
		"bone_char": for q in [[1.8, 9.0, 0.4, 1.4, 2.4, -0.2], [-0.4, 9.6, 1.0, 1.7, 3.6, 0.1], [-2.3, 8.8, 0.0, 1.2, 1.9, 0.3]]: RaiderFigure._glow(f, f._hp(Vector3(q[0], q[1], q[2])), Vector3(q[3], q[4], q[3]), Figure.HEAD, Vector3(0, 0, q[5]))

static func _bones(f: Figure, kind: String) -> void:
	var d: Dictionary = f.d
	# spine in single bones, open between ribs and hips
	for i in (3 if f.far else 6): f.box(Vector3(0, d.ll + 1.6 + i * (3.6 if f.far else 1.8), 0.9), Vector3(1.7, 3.0 if f.far else 1.3, 1.7), "c1", Figure.TORSO if i > 0 else Figure.HIPS, Vector3.ZERO, 0.9, 0.2)
	f.box(Vector3(0, d.shoulder + 0.3, 0.4), Vector3(1.7, 1.8, 1.7), "c1", Figure.TORSO)
	f.box(Vector3(0, d.ll + 0.6, 0.2), Vector3(5.6, 1.9, 3.2), "c1", Figure.HIPS, Vector3.ZERO, 0.75, 0.4)
	for k in [-1, 1]: f.box(Vector3(2.4 * k, d.ll + 1.7, 0.4), Vector3(1.8, 1.9, 3.0), "c1", Figure.HIPS, Vector3(0, 0, -0.35 * k), 0.7, 0.3)
	# ribs: each pair a bent bow of three pieces, wider at the top
	for i in 4:
		var y: float = d.shoulder - 1.7 - i * 1.75
		var w: float = [3.3, 3.5, 3.2, 2.6][i]
		if f.far and i == 3: continue
		for k in [-1, 1]:
			f.box(Vector3(w * k, y, 0.0), Vector3(0.9, 0.95, 3.6), "c1", Figure.TORSO, Vector3(0.12, 0, 0), 1.0, 0.2)
			f.box(Vector3((w * 0.5 + 0.35) * k, y + 0.25, -1.9), Vector3(w - 0.3, 0.95, 0.9), "c1", Figure.TORSO, Vector3(0, 0.22 * k, -0.12 * k), 1.0, 0.2)
			if not f.far: f.box(Vector3(w * 0.5 * k, y + 0.3, 1.8), Vector3(w, 0.9, 0.8), "c1", Figure.TORSO, Vector3(0, -0.2 * k, 0), 1.0, 0.2)
	f.box(Vector3(0, d.shoulder - 3.6, -2.2), Vector3(1.3, 5.0, 0.8), "c1", Figure.TORSO, Vector3.ZERO, 0.6, 0.2)
	for k in [-1, 1]:
		var arm := Figure.ARM_R if k > 0 else Figure.ARM_L
		var leg := Figure.LEG_R if k > 0 else Figure.LEG_L
		var x: float = f.rest[arm].x
		var lx: float = f.rest[leg].x
		f.box(Vector3(x * 0.55, d.shoulder - 0.3, -0.9), Vector3(absf(x) * 0.95, 0.9, 1.0), "c1", Figure.TORSO, Vector3(0, 0, 0.1 * k), 1.0, 0.2) # collar bone
		f.box(Vector3(x * 0.72, d.shoulder - 1.7, 1.9), Vector3(2.8, 3.2, 0.7), "c1", Figure.TORSO, Vector3(0, 0, 0.2 * k), 0.6, 0.2) # shoulder blade
		_limb(f, x, d.shoulder - 0.4, d.shoulder - d.al * Figure.ELBOW, d.shoulder - d.al + 1.6, arm, 1.35)
		f.box(Vector3(x, d.shoulder - d.al + 0.9, -0.1), Vector3(1.9, 1.9, 2.3), "c1", arm + 1, Vector3.ZERO, 1.1, 0.3)
		if not f.far: for i in 3: f.box(Vector3(x, d.shoulder - d.al - 0.5, -0.9 + i * 0.85), Vector3(1.7, 1.5, 0.65), "c1", arm + 1, Vector3.ZERO, 0.8, 0.12)
		_limb(f, lx, d.ll, d.ll * (1.0 - Figure.ELBOW), 1.2, leg, 1.6)
		f.box(Vector3(lx, 0.6, -0.9), Vector3(2.4, 1.2, 4.6), "c1", leg + 1, Vector3.ZERO, 1.1, 0.3)
	match kind:
		"bone_body": # rags around the hips
			f.box(Vector3(0.6, d.ll - 1.6, -1.8), Vector3(4.4, 4.4, 0.6), "c2", Figure.COAT_R, Vector3.ZERO, 0.7, 0.1)
			f.box(Vector3(-0.4, d.ll - 2.0, 2.0), Vector3(5.0, 5.2, 0.6), "c2", Figure.COAT_B, Vector3.ZERO, 0.8, 0.1)
		"bone_plate": # a breastplate with a hole, one shoulder still covered twice
			f.shell(0.6, 0.97, 0.9, "c2", 0.3, 0.0)
			f.box(Vector3(1.3, d.shoulder - 3.4, -d.td * 0.5 - 1.05), Vector3(2.0, 2.2, 0.3), "dark", Figure.TORSO, Vector3(0, 0, 0.5), 1.0, 0.1)
			f.shell(0.56, 0.62, 1.1, "metal")
			for k in [-1, 1]:
				var arm := Figure.ARM_R if k > 0 else Figure.ARM_L
				f.box(Vector3(f.rest[arm].x + 0.4 * k, d.shoulder - 0.3, 0), Vector3(4.4, 2.0, 5.0), "c2", arm, Vector3(0, 0, -0.25 * k), 1.12, 0.5)
				if k > 0: f.box(Vector3(f.rest[arm].x + 0.8 * k, d.shoulder - 2.2, 0), Vector3(3.6, 1.5, 4.4), "metal", arm, Vector3(0, 0, -0.18 * k), 1.05, 0.4)
				f.box(Vector3(f.rest[Figure.LEG_R].x * k, d.ll * 0.5, -1.2), Vector3(2.6, 2.4, 1.2), "metal", (Figure.LEG_R if k > 0 else Figure.LEG_L) + 1, Vector3.ZERO, 0.7, 0.3)
			_belt(f)
			for i in [-1, 0, 1]: f.box(Vector3(2.0 * i, d.ll - 1.6, -2.1), Vector3(1.8, 3.6, 0.6), "c2" if i else "leather", Figure.COAT_R if i > 0 else Figure.COAT_L, Vector3.ZERO, 0.85, 0.15)
		"bone_strap":
			f.box(Vector3(0, d.shoulder - 4.0, -2.7), Vector3(1.5, 10.4, 0.6), "leather", Figure.TORSO, Vector3(0, 0, 0.72), 1.0, 0.1)
			f.box(Vector3(0, d.shoulder - 4.0, 2.5), Vector3(1.5, 10.4, 0.6), "leather", Figure.TORSO, Vector3(0, 0, -0.72), 1.0, 0.1)
			f.sleeve(Figure.ARM_L, 0.55, 0.85, -0.3, "leather")
			f.box(Vector3(f.rest[Figure.ARM_L].x, d.shoulder - 0.2, 0), Vector3(3.8, 1.8, 4.2), "leather", Figure.ARM_L, Vector3(0, 0, 0.2), 1.1, 0.5)
			_belt(f)
			f.box(Vector3(0.5, d.ll - 1.8, -1.9), Vector3(4.2, 4.4, 0.6), "c2", Figure.COAT_R, Vector3.ZERO, 0.7, 0.1)

static func _belt(f: Figure) -> void:
	f.box(Vector3(0, f.d.ll + 1.5, 0.1), Vector3(6.4, 1.3, 4.2), "leather", Figure.HIPS, Vector3.ZERO, 1.0, 0.3)
	f.box(Vector3(0, f.d.ll + 1.5, -2.2), Vector3(1.6, 1.6, 0.5), "gold", Figure.HIPS, Vector3.ZERO, 1.0, 0.2)

## Two long bones with thick ends, and a joint between them.
static func _limb(f: Figure, x: float, top: float, mid: float, low: float, bone: int, w: float) -> void:
	for q in [[top, mid, bone], [mid, low, bone + 1]]:
		var y: float = (q[0] + q[1]) * 0.5
		f.box(Vector3(x, y, 0), Vector3(w, q[0] - q[1], w), "c1", q[2], Vector3.ZERO, 1.0, 0.25)
		if not f.far: f.box(Vector3(x, q[0] - 0.7, 0), Vector3(w * 1.55, 1.5, w * 1.6), "c1", q[2], Vector3.ZERO, 0.8, 0.3)
	f.box(Vector3(x, mid + 0.2, 0), Vector3(w * 1.6, 1.7, w * 1.7), "c1", bone + 1, Vector3.ZERO, 0.9, 0.35)

static func _quiver(f: Figure) -> void:
	var turn := Vector3(0, 0, 0.4)
	var at := Vector3(1.0, f.d.shoulder - 3.6, 3.8)
	f.box(at, Vector3(2.9, 8.0, 2.6), "leather", Figure.TORSO, turn, 0.85, 0.4)
	f.box(at + Vector3(-1.4, 3.3, 0), Vector3(3.3, 1.0, 3.0), "gold", Figure.TORSO, turn, 1.0, 0.3)
	for i in 3: f.box(at + Vector3(-2.4 + i * 0.7, 5.2 + (i % 2) * 0.6, (i - 1) * 0.6), Vector3(0.8, 2.6, 0.8), "white", Figure.TORSO, turn, 0.6, 0.1)
