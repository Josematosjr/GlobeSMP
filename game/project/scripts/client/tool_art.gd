class_name ToolArt
extends RefCounted
## Tools and weapons as real shapes in the style of the people and animals (Shaper and Coat), for the hand and the menus.
## A tool stands upright: the handle runs along y with the fist at the origin, the working side looks to -z.
## The menu pictures are drawn once with tools/bake_tools.sh into data/tools.art.map (run it
## after adding or changing a tool); a tool missing there is drawn when needed, about 0.04 seconds each.

const KINDS := ["pickaxe", "axe", "shovel", "sword", "hoe", "shears", "bucket", "hammer", "spade", "saw", "drill", "hook", "rod", "camera", "guitar", "flute", "hand_drum"]
const PACKS := ["chute", "glider", "jet"] ## worn on the back, see gear.gd; here is what the hand and the menus show
const MOTOR := ["saw", "drill"] ## these run instead of swinging
const PIC := 64
const BAKED := "res://data/tools.art.map"
const DOT := 0.031 ## blocks; all shapes below are written in dots
## What a tool is made of, by the first part of its id: head, its lighter edge, handle, wrap around it, collar and pommel,
## and how strongly head and handle glow. Clean and flat, after Jose's sheet: titanium shines cyan, tungsten violet.
const MADE := {
	"wood": ["#a8917f", "#cdb7a4", "#c4772f", "#96531f", "#dba05c", 0.0, 0.0], "stone": ["#8f8d9c", "#bbbac8", "#b06f3c", "#7d4a26", "#a9a8b8", 0.0, 0.0],
	"iron": ["#dcdee9", "#ffffff", "#c06f2c", "#8a4a1e", "#c3c7d6", 0.0, 0.0], "titanium": ["#25c8f4", "#a4f6ff", "#3fb4de", "#8d6b5c", "#6fe8ff", 0.45, 0.25],
	"steel": ["#93a4ba", "#d5e0ee", "#7c4a2c", "#53301e", "#f08a2c", 0.0, 0.0],
	"tungsten": ["#9b57f2", "#d9b6ff", "#96507e", "#6b3259", "#b98aff", 0.42, 0.0]}

static var _made := {} ## id -> [mesh, material]
static var _baked: Variant ## id -> png

static func kind_of(id: String) -> String:
	var it: Dictionary = Data.item(id) if id != "" else {}
	var arm := ArmArt.kind_of(it)
	if arm: return arm
	for k in ["art", "tool", "icon"]: if it.get(k, "") in KINDS: return it[k]
	if it.get("gear", "") in PACKS: return it.gear
	return "shears" if id == "shears" else ""

## Before the graphics are shut down.
static func clear() -> void: _made.clear()

static func has(id: String) -> bool: return kind_of(id) != ""

## [mesh, material], shared by everybody who holds one.
static func get_tool(id: String) -> Array:
	if not _made.has(id):
		var s := shape(id)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/beast.gdshader")
		mat.set_shader_parameter("coat", ImageTexture.create_from_image(Coat.new().paint(s)))
		_made[id] = [Shaper.mesh(s.arrays(false)), mat]
	return _made[id]

## The colour of the streak behind it.
static func streak(id: String) -> Color:
	var made := id.get_slice("_", 0)
	return Color((MADE.get(made, MADE.iron) as Array)[1])

static func _flat(c: Color, glow := 0.0, more := {}) -> Dictionary: return {"c": c, "tone": 0.045, "shine": [0.0, 0.35, glow]}.merged(more, true)
## Rows of [x, y, z, width, height] in dots, as in BeastShapes.
static func _taper(s: Shaper, st: Dictionary, rows: Array, o := {}) -> void:
	s.loft(st, rows.map(func(r): return Shaper.at(r[0] * DOT, r[1] * DOT, r[2] * DOT, r[3] * DOT * 0.5, r[4] * DOT * 0.5)), o)
static func _b(s: Shaper, st: Dictionary, x: float, y: float, z: float, w: float, h: float, l: float, turn := Vector3.ZERO) -> void:
	s.box(st, Vector3(x, y + h * 0.5, z) * DOT, Vector3(w, h, l) * DOT, 0, turn)

## Every new kind of tool gets a branch here and its name in KINDS.
static func shape(id: String, picture := false) -> Shaper:
	var made := id.get_slice("_", 0)
	if made == "wooden": made = "wood"
	var m: Array = MADE.get(made, MADE.iron)
	var kind := kind_of(id)
	if kind == "glider": return GearView.shape(kind)
	var s := Shaper.new()
	s.px = DOT
	s.unit = DOT * 0.42
	var tier := MADE.keys().find(made)
	var c := Color(m[0])
	var head := _flat(c, m[5])
	var light := _flat(Color(m[1]), m[5])
	var trim := _flat(Color(m[4]), m[5])
	var brown: bool = kind in ["shovel", "sword"] and made == "titanium"
	var rod_c := Color(m[2]) if not brown else Color("#b0694a")
	var wrap := Color(m[3]) if not brown else Color("#7c4433")
	var marks := []
	for i in 7: marks.append(["rlse", 0, 1.6 + i * 2.6, 0, 2.6 + i * 2.6, wrap])
	var rod := _flat(rod_c, m[6] if not brown else 0.0, {"marks": marks})
	var up_ := {"up": Vector3.BACK}
	match kind:
		"pickaxe", "axe", "hoe":
			_b(s, rod, 0, -4.4, 0, 2.6, 22.6, 2.8)
			_b(s, trim, 0, -5.6, 0, 3.3, 2.0, 3.5)
	match kind:
		"pickaxe": # one thick bow with blunt ends
			for w in [-1.0, 1.0]:
				_taper(s, head, [[0, 16.2, 0, 3.0, 4.2], [0, 15.8, w * 4.6, 2.9, 3.9], [0, 13.6, w * 8.6, 2.6, 3.3], [0, 10.4, w * 11.2, 2.2, 2.6]], {"caps": "end"})
				_taper(s, light, [[0, 17.4, w * 0.4, 1.7, 2.6], [0, 17.0, w * 4.9, 1.7, 2.4], [0, 14.5, w * 9.4, 1.6, 2.2], [0, 10.2, w * 12.3, 1.3, 1.7]], {"caps": "end"})
			_b(s, trim, 0, 13.4, 0, 3.8, 5.4, 3.6)
			_b(s, rod, 0, 18.0, 0, 2.6, 2.0, 2.8)
		"axe": # a big block that flares at both ends, the working side is wider
			_taper(s, head, [[0, 14.6, -8.6, 2.4, 10.4], [0, 14.8, -4.6, 4.2, 7.8], [0, 14.8, 3.4, 4.2, 7.8], [0, 14.6, 6.4, 3.4, 9.4]])
			_taper(s, light, [[0, 14.6, -9.8, 1.0, 11.0], [0, 14.6, -8.4, 2.7, 10.8]])
			_taper(s, light, [[0, 14.6, 6.2, 3.7, 9.8], [0, 14.6, 7.2, 3.0, 9.8]])
			_b(s, trim, 0, 10.2, -0.4, 4.9, 9.2, 2.8)
			_b(s, rod, 0, 18.4, -0.2, 2.6, 2.0, 2.8)
		"shovel": # a house-shaped blade on a short thick handle
			_b(s, rod, 0, -4.6, 0, 2.7, 14.4, 2.7)
			_b(s, trim, 0, -6.0, 0, 3.5, 2.0, 3.5)
			_b(s, trim, 0, 9.0, 0, 3.5, 2.6, 3.3)
			_taper(s, light, [[0, 10.4, 0.1, 7.6, 1.7], [0, 11.4, 0.1, 9.6, 1.7], [0, 18.0, 0.1, 10.2, 1.6], [0, 24.6, 0.1, 0.8, 1.2]], up_)
			_taper(s, head, [[0, 12.0, 0.0, 6.6, 2.7], [0, 17.8, 0.0, 7.2, 2.5], [0, 22.4, 0.0, 0.8, 2.0]], up_)
		"sword": # broad and straight, a light edge around a darker middle
			_taper(s, light if made != "wood" else _flat(Color("#f7c68e")), [[0, 4.0, 0, 1.5, 5.4], [0, 21.0, 0, 1.4, 5.0], [0, 26.0, 0, 0.9, 0.8]], up_)
			_taper(s, head if made != "wood" else _flat(Color("#e79a4e")), [[0, 4.0, 0, 2.3, 2.6], [0, 20.4, 0, 2.1, 2.4], [0, 23.4, 0, 1.0, 0.7]], up_)
			_b(s, trim, 0, 2.6, 0, 3.6, 2.6, 7.2)
			for w in [-1.0, 1.0]: _b(s, trim, 0, 3.0, w * 4.8, 2.9, 3.2, 2.8, Vector3(w * -0.2, 0, 0))
			_b(s, rod, 0, -4.0, 0, 2.3, 7.0, 2.7)
			_b(s, trim, 0, -6.4, 0, 3.4, 2.8, 3.6)
		"hoe":
			_b(s, head, 0, 14.4, -2.6, 3.0, 3.4, 9.6)
			_taper(s, head, [[0, 16.0, -7.0, 3.4, 3.4], [0, 14.0, -9.4, 6.6, 2.4], [0, 9.8, -10.8, 7.6, 1.8]])
			_taper(s, light, [[0, 10.4, -10.6, 8.2, 2.1], [0, 8.4, -11.2, 7.8, 1.0]])
			_b(s, trim, 0, 13.6, 0.4, 3.8, 4.8, 3.6)
			_b(s, rod, 0, 18.0, 0, 2.6, 1.2, 2.8)
		"hammer": # a block of metal as big as a head, held by two straps
			_b(s, rod, 0, -7.4, 0, 2.9, 23.0, 3.1)
			_b(s, trim, 0, -8.8, 0, 3.9, 2.4, 4.1)
			_b(s, trim, 0, 8.6, 0, 4.2, 2.2, 4.4)
			for w in [-1.0, 1.0]:
				_taper(s, head, [[0, 16.4, w * 1.6, 6.6, 7.4], [0, 16.4, w * 6.4, 7.0, 7.8], [0, 16.4, w * 8.2, 8.6, 9.6]], {"caps": "end"})
				_taper(s, light, [[0, 16.4, w * 7.8, 9.0, 10.0], [0, 16.4, w * 10.0, 9.0, 10.0], [0, 16.4, w * 11.2, 7.2, 8.0]])
				_b(s, trim, 0, 12.1, w * 4.0, 7.8, 8.6, 1.9)
			_b(s, light, 0, 11.8, 0, 7.2, 9.2, 3.8)
			_b(s, trim, 0, 21.0, 0, 3.8, 1.8, 3.4)
		"spade": # twice as wide as a shovel, square, with a thick edge
			_b(s, rod, 0, -8.0, 0, 2.9, 17.4, 2.9)
			_b(s, trim, 0, -10.6, 0, 2.6, 2.4, 8.6)
			for w in [-1.0, 1.0]: _b(s, trim, 0, -9.0, w * 3.4, 2.4, 3.4, 1.8)
			_b(s, trim, 0, 8.6, 0, 4.0, 3.4, 4.0)
			_taper(s, head, [[0, 11.0, 0.0, 9.0, 2.7], [0, 12.6, 0.0, 14.0, 2.7], [0, 23.4, 0.0, 14.6, 2.3], [0, 26.0, 0.0, 12.6, 1.8]], up_)
			_taper(s, light, [[0, 23.2, 0.0, 15.4, 2.9], [0, 25.6, 0.0, 14.6, 2.4], [0, 27.8, 0.0, 10.4, 1.0]], up_)
			_b(s, light, 0, 11.6, 0, 2.4, 10.0, 3.8)
			for w in [-1.0, 1.0]: _b(s, light, w * 7.0, 13.0, 0, 1.5, 10.4, 3.3)
		"saw", "drill": # motor tools: the same orange body with a dark grip
			var body := _flat(Color("#f0862b"), 0.0, {"marks": [["rl", 1.0, 1.0, 3.0, 2.0, Color("#ffc07a")]]})
			var dark := _flat(Color("#3c4350"))
			var grey := _flat(Color("#aab4c4"))
			var pale := _flat(Color("#e6ecf5"))
			var glow := _flat(Color("#6fe3ff"), 0.9)
			_b(s, dark, 0, -3.4, 0, 3.0, 6.8, 3.4)
			_b(s, dark, 0, -5.0, 1.4, 3.6, 2.2, 7.2)
			_b(s, dark, 0, -4.4, 5.2, 3.2, 8.4, 2.4)
			if kind == "saw":
				_b(s, body, 0, 3.0, 0.8, 7.4, 8.4, 11.6)
				_b(s, pale, 0, 9.6, 0.4, 6.4, 2.8, 9.6)
				_b(s, dark, 4.0, 4.8, 1.4, 1.2, 4.6, 6.0)
				_b(s, glow, -4.0, 5.6, 1.4, 0.9, 3.0, 3.0)
				_b(s, dark, 0, 9.4, 6.2, 9.4, 1.8, 1.8)
				for w in [-1.0, 1.0]: _b(s, dark, w * 4.2, 5.4, 6.2, 1.6, 5.0, 1.8)
				_taper(s, grey, [[0, 12.0, -0.6, 1.3, 5.4], [0, 28.0, -0.6, 1.3, 5.2], [0, 30.0, -0.6, 1.2, 3.0]], up_)
				_taper(s, dark, [[0, 12.0, -0.6, 0.9, 7.4], [0, 28.4, -0.6, 0.9, 7.2], [0, 31.4, -0.6, 0.9, 3.4]], up_)
				for i in 7: for w in [-1.0, 1.0]: _b(s, pale, 0, 12.6 + i * 2.5, -0.6 + w * 4.2, 1.6, 1.4, 1.3, Vector3(w * 0.5, 0, 0))
				_b(s, pale, 0, 30.6, -0.6, 1.6, 1.4, 1.4)
			else:
				_b(s, body, 0, 2.8, 0.4, 8.2, 9.0, 9.6)
				_b(s, pale, 0, 4.6, -4.8, 5.4, 5.2, 1.6)
				_b(s, glow, 4.2, 5.4, 0.4, 0.9, 3.6, 3.6)
				_b(s, glow, -4.2, 5.4, 0.4, 0.9, 3.6, 3.6)
				_b(s, dark, 0, 11.4, 0.4, 9.2, 2.4, 9.2)
				_b(s, body, 0, 7.0, 6.2, 2.4, 2.4, 3.6)
				for i in 5: # the bit: rings that get smaller, each turned a little
					var wide := 9.4 - i * 1.75
					var turned := Transform3D(Basis(Vector3.UP, i * 0.42), Vector3(0, 0, 0.4) * DOT)
					_taper(s, pale if i % 2 else grey, [[0, 13.6 + i * 3.2, 0, wide * 0.72, wide * 0.72], [0, 14.6 + i * 3.2, 0, wide, wide], [0, 16.9 + i * 3.2, 0, wide * 0.7, wide * 0.7]], {"up": Vector3.BACK, "xf": turned})
				_taper(s, pale, [[0, 29.4, 0.4, 2.0, 2.0], [0, 32.6, 0.4, 0.3, 0.3]], up_)
		"hook": # a launcher with a drum of rope and three claws at its mouth
			var body := _flat(Color("#5b6679"))
			var dark := _flat(Color("#343b48"))
			var cord := _flat(Color("#e8c07a"), 0.0, {"marks": [["rl", 0.6, 0.0, 1.2, 9.0, Color("#c79a55")]]})
			var claw := _flat(Color("#dbe2ee"))
			_b(s, dark, 0, -4.6, 1.2, 3.0, 8.6, 3.6, Vector3(-0.2, 0, 0))
			_b(s, body, 0, 3.4, 0, 6.4, 9.6, 6.4)
			_b(s, _flat(Color("#f28a2e")), 0, 11.0, 0, 7.0, 2.0, 7.0)
			_b(s, dark, 0, 13.0, 0, 4.4, 4.6, 4.4)
			for w in [-1.0, 1.0]: _b(s, cord, w * 4.6, 4.4, 0, 2.8, 6.6, 6.8)
			for w in [-1.0, 1.0]: _b(s, dark, w * 6.4, 3.8, 0, 1.0, 7.8, 8.0)
			_b(s, claw, 0, 17.0, 0, 2.2, 3.4, 2.2)
			for i in 3: _taper(s, claw, [[0, 19.4, 0.4, 1.8, 2.2], [0, 21.0, 4.0, 1.7, 2.1], [0, 17.6, 6.6, 1.4, 1.8], [0, 14.4, 6.2, 0.5, 0.7]], {"xf": Transform3D(Basis(Vector3.UP, i * TAU / 3.0 + PI), Vector3.ZERO)})
		"rod":
			var cork := _flat(Color("#d9a066"))
			var red_ := _flat(Color("#e9533c"))
			var cane := _flat(Color("#b06f3c"), 0.0, {"marks": [["rlse", 0, 16, 0, 17.4, Color("#7d4a26")], ["rlse", 0, 26, 0, 27.4, Color("#7d4a26")]]})
			_taper(s, cork, [[0, -9.0, 0, 2.0, 2.0], [0, 4.0, 0, 1.8, 1.8]], up_)
			_b(s, _flat(Color("#53301e")), 0, -10.0, 0, 2.4, 1.4, 2.4)
			_b(s, red_, 0, 4.0, 0, 2.2, 1.2, 2.2)
			_taper(s, cane, [[0, 5.0, 0, 1.3, 1.3], [0, 24.0, -0.6, 1.0, 1.0], [0, 44.0, -3.0, 0.6, 0.6]], up_)
			_b(s, _flat(Color("#aab4c4")), 1.8, 5.0, -1.2, 2.2, 4.4, 4.4)
			_b(s, _flat(Color("#3c4350")), 3.4, 6.2, -1.2, 1.4, 1.8, 1.8)
			for y in [16.0, 29.0, 42.0]: _b(s, _flat(Color("#dcdee9")), 0, y, -1.3 - (y - 14.0) * 0.08, 0.6, 1.1, 1.1)
			_b(s, red_, 0, 40.0, -3.4, 1.0, 1.6, 1.0)
		"camera":
			var shell := _flat(Color("#e6ecf5"))
			var skin := _flat(Color("#c4772f"))
			var black := _flat(Color("#2c3140"))
			s.box(shell, Vector3(0, 0, 0) * DOT, Vector3(17, 11, 6) * DOT, 0, Vector3.ZERO, {"bev": 0.4})
			_b(s, skin, 0, -4.4, 0, 17.4, 6.6, 6.4)
			_b(s, shell, 0, 5.0, 0, 7, 3.0, 5.4)
			_b(s, _flat(Color("#e9533c")), 5.6, 5.2, 0, 2.8, 1.6, 2.8)
			_b(s, _flat(Color("#aab4c4")), -5.8, 5.2, 0, 3.6, 1.2, 3.6)
			_b(s, black, 0, -5.0, -4.4, 9.4, 9.4, 3.4)
			_b(s, _flat(Color("#aab4c4")), 0, -4.4, -6.4, 8.2, 8.2, 1.2)
			_b(s, _flat(Color("#3fa8e8"), 0.35), 0, -3.0, -7.0, 5.4, 5.4, 0.8)
			_b(s, _flat(Color("#ffffff"), 0.6), -1.2, -0.4, -7.5, 1.4, 1.4, 0.4)
			_b(s, _flat(Color("#fff3c4"), 0.5), -5.8, 1.6, -3.2, 3.2, 2.2, 0.8)
		"chute":
			var bag := _flat(Color("#f28a2e"))
			var strap := _flat(Color("#3a4252"))
			s.box(bag, Vector3(0, 0, 0) * DOT, Vector3(14, 16, 6.6) * DOT, 0, Vector3.ZERO, {"bev": 0.4})
			_b(s, _flat(Color("#f3f5fa")), 0, -1.0, 3.3, 9.6, 6.4, 1.0)
			for y in [4.4, -6.6]: _b(s, strap, 0, y, 0, 14.6, 1.7, 7.2)
			_b(s, _flat(Color("#ffd05a")), 0, -4.4, 3.6, 3.2, 1.8, 1.2)
			for w in [-1.0, 1.0]: _b(s, strap, w * 4.2, -7.4, -4.0, 2.2, 15.4, 1.4)
		"jet":
			var hull := _flat(Color("#f3f5fa"))
			var steel_ := _flat(Color("#aab4c4"))
			var band := _flat(Color("#f28a2e"))
			var glow_ := _flat(Color("#63d4ff"), 0.9)
			_b(s, _flat(Color("#3a4252")), 0, -5.6, -1.6, 9.0, 12.4, 3.4)
			for w in [-1.0, 1.0]:
				s.box(hull, Vector3(w * 5.0, 0.4, 1.0) * DOT, Vector3(7.8, 13.6, 7.8) * DOT, 0, Vector3.ZERO, {"bev": 0.5})
				_taper(s, steel_, [[w * 5.0, 7.0, 1.0, 5.6, 5.6], [w * 5.0, 9.6, 1.0, 3.4, 3.4]], up_)
				_b(s, band, w * 5.0, 2.8, 1.0, 8.4, 1.9, 8.4)
				_b(s, glow_, w * 5.0, -4.2, 4.9, 3.2, 5.4, 0.8)
				_taper(s, steel_, [[w * 5.0, -6.2, 1.0, 4.0, 4.0], [w * 5.0, -9.4, 1.0, 5.8, 5.8]], up_)
				_b(s, glow_, w * 5.0, -9.9, 1.0, 4.4, 0.7, 4.4)
			_b(s, glow_, 0, 2.4, 0.8, 3.0, 2.6, 2.6)
		"shears":
			var red := _flat(Color("#e9533c"))
			for w in [-1.0, 1.0]:
				var x: float = w * 0.5
				_taper(s, light, [[x, 4.0, w * 0.4, 1.0, 2.6], [x, 9.0, -w * 1.2, 1.0, 2.6], [x, 14.4, -w * 0.5, 0.8, 0.8]], up_)
				_b(s, red, x, 0.6, w * 1.4, 1.3, 3.8, 1.6, Vector3(w * 0.35, 0, 0))
				_b(s, red, x, -4.0, w * 1.4, 1.3, 1.5, 3.4)
				_b(s, red, x, -4.0, w * 3.6, 1.3, 5.6, 1.5)
				_b(s, red, x, 0.2, w * 2.6, 1.3, 1.5, 3.2)
			_b(s, _flat(Color("#ffd05a")), 0, 3.4, 0, 2.6, 1.6, 1.6)
		"bucket": # held by its handle
			var steel := _flat(Color("#c9cedb"), 0.0, {"tone": 0.05})
			var rim := _flat(Color("#f4f6fc"))
			_taper(s, steel, [[0, -12.4, 0, 7.4, 7.4], [0, -4.6, 0, 9.6, 9.6]], up_)
			for w in [-1.0, 1.0]:
				_b(s, rim, w * 4.6, -5.4, 0, 1.4, 1.9, 10.8)
				_b(s, rim, 0, -5.4, w * 4.6, 10.6, 1.9, 1.4)
				_b(s, _flat(Color("#8f94a6")), 0, -4.6, w * 5.2, 1.1, 4.4, 1.1)
			_b(s, _flat(Color("#8f94a6")), 0, -0.9, 0, 1.1, 1.1, 11.4)
			_b(s, _flat(Color(MADE.iron[2])), 0, -1.2, 0, 1.9, 1.8, 4.6)
			var inside := _flat(Color("#3fa4f2"), 0.12, {"marks": [["e", 1.4, 5.6, 4.0, 6.6, Color("#8fd4ff")], ["e", 4.6, 2.0, 7.0, 3.0, Color("#8fd4ff")]]}) if id.begins_with("water") else _flat(Color("#7f8498"))
			_b(s, inside, 0, -5.0 if id.begins_with("water") else -5.3, 0, 8.4, 0.9 if id.begins_with("water") else 0.8, 8.4)
		"guitar": # carried by its neck, the strings look to -z
			var amber := _flat(Color("#d98a3c"))
			var rim_ := _flat(Color("#8a4a24"))
			var dark := _flat(Color("#4a2a1c"))
			for q in [[11.0, 8.6, 9.6], [18.6, 12.6, 9.6]]:
				_b(s, rim_, 0, q[0], 0, q[1], q[2], 3.6)
				_b(s, rim_, 0, q[0] + 1.6, 0, q[1] + 2.4, q[2] - 3.2, 3.6)
				_b(s, amber, 0, q[0] + 0.7, -1.7, q[1] - 0.8, q[2] - 1.4, 0.8)
				_b(s, amber, 0, q[0] + 2.1, -1.7, q[1] + 1.4, q[2] - 4.2, 0.8)
			_b(s, amber, 0, 17.4, -1.7, 7.6, 4.0, 0.8)
			_b(s, dark, 0, 16.4, -2.0, 3.6, 3.6, 0.5)
			_b(s, dark, 0, 23.2, -2.1, 5.4, 1.2, 0.9)
			_b(s, dark, 0, -5.0, -1.4, 2.4, 21.0, 1.6)
			_b(s, rim_, 0, -10.6, -1.0, 3.8, 6.0, 1.6)
			for w in [-1.0, 1.0]: for y in [-9.6, -7.2]: _b(s, _flat(Color("#f0d9a0")), w * 2.5, y, -1.0, 1.2, 1.2, 1.2)
			for w in [-0.7, 0.0, 0.7]: _b(s, _flat(Color("#fff4da")), w, -5.0, -2.5, 0.26, 28.6, 0.3)
		"flute":
			var gold := _flat(Color("#f0c766"))
			_b(s, _flat(Color("#c98d4a")), 0, -7.0, 0, 2.2, 28.0, 2.2)
			for y in [-7.6, 1.0, 15.4, 20.2]: _b(s, gold, 0, y, 0, 2.7, 1.4, 2.7)
			for i in 6: _b(s, _flat(Color("#4a2a1c")), 0, 2.9 + i * 2.0, -1.1, 0.9, 1.0, 0.3)
			_b(s, _flat(Color("#4a2a1c")), 0, 17.6, -1.2, 1.1, 1.6, 0.3)
		"hand_drum": # a frame with a skin on it, held at its lower edge
			for q in [[0.0, 0.0], [PI / 4, 0.0]]:
				_b(s, _flat(Color("#b8553a")), 0, 1.0, 0, 7.4, 17.0, 4.6, Vector3(0, 0, q[0]))
				_b(s, _flat(Color("#b8553a")), 0, 5.8, 0, 17.0, 7.4, 4.6, Vector3(0, 0, q[0]))
				_b(s, _flat(Color("#f4e6c8")), 0, 1.8, -2.2, 6.4, 15.4, 0.9, Vector3(0, 0, q[0]))
				_b(s, _flat(Color("#f4e6c8")), 0, 6.3, -2.2, 15.4, 6.4, 0.9, Vector3(0, 0, q[0]))
			_b(s, _flat(Color("#e0a03c")), 0, 6.6, -2.8, 5.8, 5.8, 0.4, Vector3(0, 0, PI / 4))
			for a in 4: _b(s, _flat(Color("#ffd98a")), cos(a * PI / 2 + PI / 4) * 8.4, 9.5 + sin(a * PI / 2 + PI / 4) * 8.4 - 0.8, 0, 1.8, 1.8, 2.4)
		_: if kind in ArmArt.KINDS: ArmArt.shape(s, id, kind, picture)
	s.finish()
	return s

# ------------------------------------------------------------------ pictures for the menus
static func icon(id: String) -> Image:
	if _baked == null:
		var f := FileAccess.open(BAKED, FileAccess.READ)
		_baked = f.get_var() if f else {}
	if not _baked.has(id): return draw(id)
	var im := Image.new()
	im.load_png_from_buffer(_baked[id])
	return im

## Draws every tool there is into the file above.
static func bake() -> int:
	var all := {}
	for id in Data.items: if has(id): all[id] = draw(id).save_png_to_buffer()
	FileAccess.open(BAKED, FileAccess.WRITE).store_var(all)
	return all.size()

## Draws a tool without a graphics card: seen from the side, turned a little, with a dark line around it.
static func draw(id: String) -> Image:
	var s := shape(id, true)
	var paint := Coat.new().paint(s)
	const K := 3 ## drawn larger, then made smaller
	var w := PIC * K
	var kind := kind_of(id)
	var view := Basis(Vector3.BACK, -PI / 4) * Basis(Vector3.RIGHT, 0.2) * Basis(Vector3.UP, -PI * 0.5 + (0.42 if kind not in ["shovel", "spade"] else 1.2))
	if kind in PACKS: view = Basis(Vector3.RIGHT, 0.35) * Basis(Vector3.UP, 0.55) if kind != "glider" else Basis(Vector3.BACK, 0.3) * Basis(Vector3.RIGHT, 0.95) * Basis(Vector3.UP, PI + 0.35)
	if kind == "bucket": view = Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.UP, PI * 0.25)
	if kind == "gun": view = Basis(Vector3.BACK, 0.3) * Basis(Vector3.RIGHT, 0.3) * Basis(Vector3.UP, -PI * 0.5 + 0.35)
	elif kind in ["guitar", "hand_drum"]: view = Basis(Vector3.BACK, PI * 0.75 if kind == "guitar" else 0.2) * Basis(Vector3.UP, PI - 0.4)
	elif kind == "shield": view = Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.UP, PI - 0.45)
	elif kind in ["bomb", "cell"]: view = Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.UP, 0.7)
	elif kind == "bow": view = Basis(Vector3.BACK, -PI / 4) * Basis(Vector3.RIGHT, 0.1) * Basis(Vector3.UP, -PI * 0.5 + 0.3)
	var pts := PackedVector3Array()
	var lo := Vector2(9, 9)
	var hi := -lo
	for v in s._v:
		var p := view * v
		pts.append(p)
		lo = lo.min(Vector2(p.x, p.y))
		hi = hi.max(Vector2(p.x, p.y))
	var k := (w - 14.0) / maxf(hi.x - lo.x, hi.y - lo.y)
	var mid := (lo + hi) * 0.5
	var light := Vector3(-0.45, 0.75, 0.6).normalized()
	var far := PackedFloat32Array()
	far.resize(w * w)
	far.fill(-9.0)
	var col := PackedColorArray()
	col.resize(w * w)
	col.fill(Color.TRANSPARENT)
	for t in range(0, s._i.size(), 3):
		var q := []
		for j in 3:
			var p := pts[s._i[t + j]]
			q.append(Vector3((p.x - mid.x) * k + w * 0.5, w * 0.5 - (p.y - mid.y) * k, p.z))
		var area: float = (q[1].x - q[0].x) * (q[2].y - q[0].y) - (q[2].x - q[0].x) * (q[1].y - q[0].y)
		if absf(area) < 0.01: continue
		var n: Vector3 = view * (s._n[s._i[t]] + s._n[s._i[t + 1]] + s._n[s._i[t + 2]]).normalized()
		if n.z < 0.0: continue
		var c0: Color = s._c[s._i[t]]
		var bright := 0.72 + 0.36 * maxf(0.0, n.dot(light)) # few steps, no gloss
		bright = lerpf(bright, 1.08, minf(1.0, c0.b * 1.4))
		for y in range(maxi(0, int(minf(q[0].y, minf(q[1].y, q[2].y)))), mini(w, int(maxf(q[0].y, maxf(q[1].y, q[2].y))) + 2)):
			for x in range(maxi(0, int(minf(q[0].x, minf(q[1].x, q[2].x)))), mini(w, int(maxf(q[0].x, maxf(q[1].x, q[2].x))) + 2)):
				var a: float = ((q[1].x - x) * (q[2].y - y) - (q[2].x - x) * (q[1].y - y)) / area
				var b: float = ((q[2].x - x) * (q[0].y - y) - (q[0].x - x) * (q[2].y - y)) / area
				var c := 1.0 - a - b
				if a < -0.001 or b < -0.001 or c < -0.001: continue
				var z: float = q[0].z * a + q[1].z * b + q[2].z * c
				if z <= far[y * w + x]: continue
				far[y * w + x] = z
				var uv: Vector2 = s._u[s._i[t]] * a + s._u[s._i[t + 1]] * b + s._u[s._i[t + 2]] * c
				var o := paint.get_pixel(clampi(int(uv.x * s.width), 0, s.width - 1), clampi(int(uv.y * s.width), 0, s.width - 1))
				col[y * w + x] = Color(minf(1, o.r * bright), minf(1, o.g * bright), minf(1, o.b * bright), 1.0)
	var im := Image.create(w, w, false, Image.FORMAT_RGBA8)
	var line := Color(0.06, 0.06, 0.11, 0.88)
	for y in w: for x in w:
		if col[y * w + x].a > 0.0: im.set_pixel(x, y, col[y * w + x])
		else:
			for d in [[2, 0], [-2, 0], [0, 2], [0, -2], [1, 1], [-1, 1], [1, -1], [-1, -1], [3, 1], [-3, 1], [1, 3], [1, -3]]:
				var u: int = x + d[0]
				var v: int = y + d[1]
				if u >= 0 and v >= 0 and u < w and v < w and col[v * w + u].a > 0.0:
					im.set_pixel(x, y, line)
					break
	im.resize(PIC, PIC, Image.INTERPOLATE_LANCZOS)
	return im
