class_name RaiderFigure
## Armour of the raiders, the hostile aliens: a long swept-back helmet with a burning slit instead of a face, plates with
## glowing seams, spines on the shoulders. Nobody on the station looks like this, so one knows at first sight who is a friend.
## Worn like a helmet and a suit (Avatar.set_gear): "raider_mask", "raider_plate" and the heavy "raider_bulk".
## Colours come from the look: c1 plates, c2 the suit under them, c3 what glows.

const COVERS := {
	"raider_mask": ["hair_top", "hair_hang", "hat", "face", "ears", "ear_gear", "collar", "beard"],
	"raider_plate": ["neck", "collar", "chest", "arms", "shoulder", "waist", "coat", "legs", "chain", "back"],
	"raider_bulk": ["neck", "collar", "chest", "arms", "shoulder", "waist", "coat", "legs", "chain", "back"]}

static func draw(f: Figure, kind: String) -> void:
	match kind:
		"raider_mask": _mask(f)
		"raider_plate": _suit(f, false)
		"raider_bulk": _suit(f, true)

## Something that burns in the colour of the raiders.
static func _glow(f: Figure, p: Vector3, size: Vector3, bone: int, turn := Vector3.ZERO, patch := "c3") -> void:
	var h := size * 0.5
	f.tube([[h.y, h.x, h.z, 0.0, 0.0, bone, bone, 0.0], [-h.y, h.x, h.z, 0.0, 0.0, bone, bone, 0.0]], f._spots(patch, size.x, size.y, size.z), Color(0.0, 0.5, 0.75, 0), Transform3D(Basis.from_euler(turn), p), 0.1)

static func _mask(f: Figure) -> void:
	# the skull: wide in front, long and narrow behind
	f.hb(Vector3(0, 4.0, -0.2), Vector3(9.6, 9.0, 9.6), "c2", Vector3.ZERO, Figure.HEAD, 0.92, 1.0)
	f.hb(Vector3(0, 8.0, 1.0), Vector3(8.0, 3.4, 10.8), "c1", Vector3(-0.12, 0, 0), Figure.HEAD, 1.2, 0.9)
	f.hb(Vector3(0, 8.9, 7.6), Vector3(5.4, 3.0, 7.4), "c1", Vector3(-0.2, 0, 0), Figure.HEAD, 1.2, 0.8)
	f.hb(Vector3(0, 10.1, 12.2), Vector3(3.0, 2.0, 5.0), "c2", Vector3(-0.36, 0, 0), Figure.HEAD, 1.1, 0.6)
	_glow(f, f._hp(Vector3(0, 10.0, 3.0)), Vector3(1.1, 0.7, 8.6) * (f.d.head / 8.0), Figure.HEAD, Vector3(-0.12, 0, 0))
	# brow, and under it two slits that burn, lower towards the middle
	f.hb(Vector3(0, 6.7, -5.0), Vector3(9.0, 1.6, 2.0), "c1", Vector3(-0.25, 0, 0), Figure.HEAD, 1.1, 0.4)
	for k in [-1, 1]:
		_glow(f, f._hp(Vector3(2.4 * k, 4.9, -5.3)), Vector3(3.9, 1.5, 0.8) * (f.d.head / 8.0), Figure.HEAD, Vector3(0, 0.12 * k, 0.26 * k))
		# cheeks that end in two fangs
		f.hb(Vector3(3.5 * k, 2.0, -4.3), Vector3(2.7, 4.6, 3.0), "c1", Vector3(0.12, 0.25 * k, 0.14 * k), Figure.HEAD, 0.55, 0.5)
		f.hb(Vector3(2.2 * k, -0.6, -5.3), Vector3(1.0, 2.8, 1.0), "metal", Vector3(0.3, 0, 0.2 * k), Figure.HEAD, 0.3, 0.2)
		if f.far: continue
		f.hb(Vector3(4.9 * k, 3.4, 1.8), Vector3(1.0, 3.4, 3.4), "metal", Vector3.ZERO, Figure.HEAD, 0.8, 0.4)
	f.hb(Vector3(0, 1.6, -4.8), Vector3(2.4, 3.6, 1.6), "c2", Vector3.ZERO, Figure.HEAD, 0.7, 0.3)

static func _suit(f: Figure, bulk: bool) -> void:
	var d: Dictionary = f.d
	var g := 0.4 if bulk else 0.0
	f.zone = ""
	f.shell(-0.02, 1.0, 0.45, "c2")
	f.box(Vector3(0, d.shoulder + 0.4, 0), Vector3(d.head * 0.95, 2.6, d.head * 0.9), "dark", Figure.TORSO, Vector3.ZERO, 1.1, 0.6)
	f.sleeves(-0.02, 1.02, 0.4, "c2")
	f.legs(-0.01, 0.9, 0.35, "c2")
	# plates over it, with a gap that glows
	f.shell(0.52, 1.03, 0.85 + g, "c1", 0.5 + g, 0.0)
	f.shell(0.24, 0.42, 0.75 + g, "c1")
	f.sleeves(0.56, 0.86, 0.75 + g, "c1", 0.0, 0.25)
	f.sleeves(0.86, 1.03, 0.45, "dark")
	f.legs(0.1, 0.4, 0.55 + g, "c1", 0.15, 0.0)
	f.legs(0.54, 0.86, 0.6 + g, "c1", 0.0, 0.2)
	f._boots("dark", 0.84, 0.6)
	f.zone = ""
	var z: float = -d.td * 0.5 - 0.95 - g - d.bust
	_glow(f, Vector3(0, f.ty(0.74), z), Vector3(1.5, 3.4, 0.6), Figure.TORSO, Vector3(0, 0, 0.785))
	for k in [-1, 1]:
		var arm := Figure.ARM_R if k > 0 else Figure.ARM_L
		var leg := Figure.LEG_R if k > 0 else Figure.LEG_L
		var x: float = (f.rest[Figure.ARM_R].x + 0.3) * k
		var w := 1.35 if bulk else 1.0
		# shoulders: two plates one over the other, and a spine that points up and out
		f.box(Vector3(x + 0.5 * k, d.shoulder - 0.1, 0), Vector3(5.0 * w, 2.0 * w, 6.0 * w), "c1", arm, Vector3(0, 0, -0.32 * k), 1.12, 0.6)
		f.box(Vector3(x + 1.0 * k, d.shoulder - 2.2, 0), Vector3(4.4 * w, 1.6, 5.2 * w), "c1", arm, Vector3(0, 0, -0.2 * k), 1.05, 0.5)
		f.box(Vector3(x + 2.0 * k, d.shoulder + 1.9 * w, 0.8), Vector3(1.0, 4.4 * w, 1.4), "metal", arm, Vector3(0.35, 0, -0.62 * k), 1.9, 0.2)
		if f.far: continue
		_glow(f, Vector3(x + 1.3 * k, d.shoulder - 1.2, 0), Vector3(3.9 * w, 0.5, 5.4 * w), arm, Vector3(0, 0, -0.26 * k))
		_glow(f, Vector3(d.sh * 0.3 * k, f.ty(0.47), z + 0.35), Vector3(2.2, 0.5, 0.5), Figure.TORSO, Vector3(0, 0, 0.3 * k))
		f.box(Vector3(f.rest[leg].x, d.ll * 0.52, -d.ld * 0.5 - 0.8 - g), Vector3(2.4, 2.6, 1.3), "c1", leg + 1, Vector3.ZERO, 0.7, 0.4)
		_glow(f, Vector3(f.rest[leg].x, d.ll * 0.28, -d.ld * 0.5 - 1.05 - g), Vector3(0.6, 2.6, 0.4), leg + 1, Vector3.ZERO)
	f.shell(0.04, 0.17, 0.95 + g, "dark")
	f.box(Vector3(0, f.ty(0.1), -d.td * 0.5 - 1.3 - g), Vector3(2.4, 1.6, 0.6), "metal", Figure.HIPS, Vector3.ZERO, 0.7, 0.3)
	# the thing on the back that keeps them breathing
	var b: float = d.td * 0.5 + 1.6 + g
	f.box(Vector3(0, d.shoulder - 4.2, b), Vector3(5.0, 7.0, 2.4), "c1", Figure.TORSO, Vector3.ZERO, 0.7, 0.6)
	for y in ([] if f.far else [2.2, 0.4, -1.4]): _glow(f, Vector3(0, d.shoulder - 4.2 + y, b + 1.3), Vector3(2.8 + y * 0.3, 0.6, 0.4), Figure.TORSO, Vector3.ZERO)
	if bulk: for k in [-1, 1]: f.box(Vector3(2.6 * k, d.shoulder - 0.6, b + 0.4), Vector3(1.8, 6.4, 1.8), "metal", Figure.TORSO, Vector3(-0.25, 0, -0.3 * k), 1.0, 0.7)
