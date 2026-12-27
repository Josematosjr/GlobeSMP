class_name ArmArt
extends RefCounted
## Shapes of weapons, shields, blasters, ammunition and things to throw, in the style of ToolArt: chunky boxes in clean
## flat colours, after the third picture row of Jose's big update. All numbers are in dots (ToolArt.DOT).
## A weapon stands upright with the fist at the origin and strikes towards -z. A blaster's barrel points to -z, its grip
## is at the origin. A shield looks to -z, the arm is behind it.

const KINDS := ["dagger", "spear", "maul", "bow", "gun", "knife", "hatchet", "javelin", "bomb", "arrow", "cell", "shield"]
const HELD_LEVEL := ["gun", "shield"] ## these don't lean out of the fist like a tool

static func kind_of(it: Dictionary) -> String:
	match it.get("arm", ""):
		"dagger", "spear", "bow", "bomb", "shield": return it.arm
		"hammer": return "maul"
		"blaster", "rifle", "cannon": return "gun"
		"throw": return {"throwing_knife": "knife", "throwing_axe": "hatchet"}.get(it.id, "javelin")
		"ammo": return "arrow" if str(it.id).ends_with("arrow") else "cell"
	return ""

## Where the string of a bow is tied, and how far it can be pulled back, in blocks.
static func bow_ends(id: String) -> Array:
	var w := 1.0 if id == "bow" else 1.12
	return [Vector3(0, 17.4 * w, 5.6) * ToolArt.DOT, Vector3(0, -17.4 * w, 5.6) * ToolArt.DOT, 12.0 * ToolArt.DOT]

static func shape(s: Shaper, id: String, kind: String, picture: bool) -> void:
	var m: Array = ToolArt.MADE.get(id.get_slice("_", 0), ToolArt.MADE.iron)
	var f := ToolArt._flat
	var head := ToolArt._flat(Color(m[0]), m[5])
	var light := ToolArt._flat(Color(m[1]), m[5])
	var trim := ToolArt._flat(Color(m[4]), m[5])
	var marks := []
	for i in 14: marks.append(["rlse", 0, 1.6 + i * 2.6, 0, 2.6 + i * 2.6, Color(m[3])])
	var rod := ToolArt._flat(Color(m[2]), m[6], {"marks": marks})
	var plain := ToolArt._flat(Color(m[2]), m[6])
	var up := {"up": Vector3.BACK}
	var b := func(st: Dictionary, x: float, y: float, z: float, w: float, h: float, l: float, turn := Vector3.ZERO): ToolArt._b(s, st, x, y, z, w, h, l, turn)
	match kind:
		"dagger": # short, broad at the hilt, one step to the point
			ToolArt._taper(s, light, [[0, 3.6, 0, 1.4, 5.0], [0, 10.6, 0, 1.3, 4.4], [0, 15.4, 0, 0.8, 0.8]], up)
			ToolArt._taper(s, head, [[0, 3.6, 0, 2.1, 2.4], [0, 10.0, 0, 1.9, 2.0], [0, 12.8, 0, 0.9, 0.6]], up)
			b.call(trim, 0, 2.2, 0, 3.2, 2.0, 6.6)
			b.call(rod, 0, -3.6, 0, 2.2, 6.2, 2.5)
			b.call(trim, 0, -5.4, 0, 3.0, 2.0, 3.2)
		"spear", "javelin":
			var long := 1.0 if kind == "spear" else 0.76
			b.call(plain, 0, -17.0 * long, 0, 2.0, 43.0 * long, 2.0)
			b.call(rod, 0, -4.6, 0, 2.5, 9.6, 2.5)
			b.call(trim, 0, -18.4 * long, 0, 2.8, 2.4, 2.8)
			var y := 25.0 * long
			b.call(trim, 0, y - 0.4, 0, 3.2, 3.0, 3.6)
			if kind == "spear":
				for w in [-1.0, 1.0]: b.call(trim, 0, y + 1.0, w * 3.0, 1.8, 2.0, 2.8, Vector3(w * -0.5, 0, 0))
			else: b.call(ToolArt._flat(Color("#e9533c")), 0, y - 3.4, 0, 2.6, 2.6, 2.6)
			ToolArt._taper(s, light, [[0, y + 2.4, 0, 1.3, 3.6], [0, y + 5.4, 0, 1.5, 6.4], [0, y + 13.0, 0, 0.8, 0.8]], up)
			ToolArt._taper(s, head, [[0, y + 2.4, 0, 2.1, 1.8], [0, y + 5.4, 0, 2.3, 3.0], [0, y + 10.4, 0, 0.9, 0.6]], up)
		"maul": # a heavy block with lighter faces
			b.call(rod, 0, -5.4, 0, 2.7, 27.0, 2.9)
			b.call(trim, 0, -7.0, 0, 3.6, 2.4, 3.8)
			b.call(head, 0, 17.4, 0, 7.6, 8.6, 11.0)
			b.call(trim, 0, 18.6, 0, 8.5, 6.2, 4.0)
			for w in [-1.0, 1.0]: b.call(light, 0, 16.7, w * 6.8, 8.6, 10.0, 3.0)
			b.call(trim, 0, 26.0, 0, 3.4, 1.8, 3.4)
		"bow":
			var w := 1.0 if id == "bow" else 1.12
			var wood := ToolArt._flat(Color("#b5733a") if id == "bow" else Color("#e6ecf3"))
			var tip := ToolArt._flat(Color("#e2b067") if id == "bow" else Color("#25c8f4"), 0.0 if id == "bow" else 0.5)
			for q in [-1.0, 1.0]:
				ToolArt._taper(s, wood, [[0, q * 3.0, -1.2, 2.9, 3.4], [0, q * 8.0 * w, -2.4, 2.6, 3.2], [0, q * 13.0 * w, 0.4, 2.3, 2.7], [0, q * 17.0 * w, 5.0, 1.8, 2.0]])
				ToolArt._taper(s, tip, [[0, q * 15.6 * w, 3.0, 2.5, 2.7], [0, q * 18.4 * w, 6.8, 1.9, 2.0]])
				b.call(tip, 0, q * 5.4 - 0.8, -1.8, 3.4, 1.6, 3.9)
				if picture: b.call(ToolArt._flat(Color("#f4efe2")), 0, (0.0 if q > 0 else -17.4 * w), 5.6, 0.7, 17.4 * w, 0.7)
			b.call(ToolArt._flat(Color("#6b3a1c") if id == "bow" else Color("#2b3140")), 0, -3.4, -0.9, 3.4, 6.8, 3.6)
		"gun": _gun(s, id, b)
		"knife":
			ToolArt._taper(s, light, [[0, 1.6, 0, 1.2, 5.4], [0, 7.6, 0, 1.2, 5.0], [0, 14.6, 0, 0.7, 0.6]], up)
			ToolArt._taper(s, head, [[0, 1.6, 0, 1.9, 2.4], [0, 7.4, 0, 1.8, 2.2], [0, 11.6, 0, 0.8, 0.6]], up)
			b.call(plain, 0, -4.8, 0, 1.8, 6.6, 2.3)
			b.call(ToolArt._flat(Color("#e9533c")), 0, -1.0, 0, 2.2, 1.6, 2.8)
			b.call(trim, 0, -6.4, 0, 2.4, 2.0, 3.2)
		"hatchet": # two blades on a short handle
			b.call(rod, 0, -5.0, 0, 2.3, 19.0, 2.5)
			b.call(ToolArt._flat(Color("#e9533c")), 0, -6.2, 0, 2.9, 2.0, 3.1)
			for w in [-1.0, 1.0]:
				ToolArt._taper(s, head, [[0, 10.4, w * 0.8, 3.0, 4.6], [0, 10.4, w * 4.2, 2.6, 6.8], [0, 10.4, w * 6.6, 1.9, 10.4]])
				ToolArt._taper(s, light, [[0, 10.4, w * 6.2, 2.2, 10.6], [0, 10.4, w * 8.2, 0.9, 11.6]])
			b.call(trim, 0, 7.4, 0, 3.6, 6.2, 3.4)
		"bomb":
			var c: Array = {"grenade": ["#5f6b4a", "#7d8a60", "#ff8a2a"], "smoke_bomb": ["#8b8e9c", "#b9bcc8", "#e8eaf2"]}.get(id, ["#3b3f63", "#575c8c", "#8f7bff"])
			var glow := 0.0 if id == "smoke_bomb" else 0.9
			ToolArt._taper(s, ToolArt._flat(Color(c[0])), [[0, -4.6, 0, 6.4, 6.4], [0, -3.4, 0, 7.8, 7.8], [0, 3.4, 0, 7.8, 7.8], [0, 4.6, 0, 6.4, 6.4]], up)
			for y in [-3.4, 1.8]: b.call(ToolArt._flat(Color(c[1])), 0, y, 0, 8.6, 1.6, 8.6)
			for q in 4: b.call(ToolArt._flat(Color(c[2]), glow), [4.1, -4.1, 0, 0][q], -1.4, [0, 0, 4.1, -4.1][q], 0.9 if q < 2 else 3.4, 2.8, 3.4 if q < 2 else 0.9)
			var steel := ToolArt._flat(Color("#c9cedb"))
			b.call(steel, 0, 4.4, 0, 4.0, 2.4, 4.0)
			b.call(ToolArt._flat(Color("#9095a8")), 0, 6.6, -1.4, 2.4, 1.4, 6.8)
			b.call(ToolArt._flat(Color("#9095a8")), 0, 0.8, -5.0, 2.4, 6.4, 1.2, Vector3(0.12, 0, 0))
		"arrow":
			var c: Color = {"fire_arrow": Color("#ff8a2a"), "shock_arrow": Color("#6fd8ff"), "blast_arrow": Color("#e9533c")}.get(id, Color("#dcdee9"))
			var feather: Color = {"arrow": Color("#f4f6fc"), "fire_arrow": Color("#ffc04a"), "shock_arrow": Color("#a48bff"), "blast_arrow": Color("#3b3f52")}.get(id, Color.WHITE)
			b.call(ToolArt._flat(Color("#c98a4a")), 0, -12.0, 0, 1.3, 23.0, 1.3)
			for t in [0.0, PI * 0.5]:
				b.call(ToolArt._flat(feather), 0, -12.4, 0, 0.7, 6.2, 5.0, Vector3(0, t, 0))
			var glow := 0.0 if id == "arrow" else 0.8
			if id == "blast_arrow":
				b.call(ToolArt._flat(c), 0, 9.4, 0, 4.4, 5.4, 4.4)
				b.call(ToolArt._flat(Color("#ffd05a"), 0.9), 0, 11.2, 0, 4.9, 1.6, 4.9)
				b.call(ToolArt._flat(Color("#3b3f52")), 0, 14.8, 0, 2.4, 1.8, 2.4)
			else:
				ToolArt._taper(s, ToolArt._flat(c, glow), [[0, 9.6, 0, 1.6, 4.8], [0, 11.6, 0, 1.6, 4.4], [0, 16.6, 0, 0.7, 0.6]], up)
				if id != "arrow": b.call(ToolArt._flat(feather, 0.7), 0, 7.4, 0, 2.6, 2.4, 2.6)
		"cell": # a little crate of light
			var c: Color = {"ember_cell": Color("#ff7a2a"), "pulse_cell": Color("#b06bff"), "focus_cell": Color("#ff4a5e"), "power_cell": Color("#ffb52e")}.get(id, Color("#3fa4ff"))
			b.call(ToolArt._flat(c, 0.9), 0, -4.6, 0, 9.0, 9.2, 9.0)
			var frame := ToolArt._flat(c.darkened(0.62).lerp(Color("#3a4260"), 0.5))
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]: b.call(frame, x * 4.2, -5.4, z * 4.2, 2.6, 10.8, 2.6)
				for y in [-5.6, 3.4]:
					b.call(frame, 0, y, x * 4.2, 6.4, 2.2, 2.5)
					b.call(frame, x * 4.2, y, 0, 2.5, 2.2, 6.4)
			for w in [-1.0, 1.0]:
				b.call(ToolArt._flat(c.lightened(0.55), 1.0), 0, -1.4, w * 4.7, 3.0, 3.0, 0.8)
				b.call(ToolArt._flat(c.lightened(0.55), 1.0), w * 4.7, -1.4, 0, 0.8, 3.0, 3.0)
		"shield": _shield(s, id, b, m)

static func _gun(s: Shaper, id: String, b: Callable) -> void:
	var white := ToolArt._flat(Color("#eef1f7"))
	var grey := ToolArt._flat(Color("#b4bbca"))
	var dark := ToolArt._flat(Color("#4c5268"))
	var black := ToolArt._flat(Color("#2c3042"))
	var orange := ToolArt._flat(Color("#ff8a2a"), 0.9)
	var blue := ToolArt._flat(Color("#4fc4ff"), 1.0)
	match id:
		"long_blaster":
			var wood := ToolArt._flat(Color("#a9683a"))
			b.call(black, 0, -5.6, 1.4, 2.6, 7.0, 3.2, Vector3(-0.28, 0, 0))
			b.call(dark, 0, 0.6, -2.0, 3.8, 4.6, 14.0)
			b.call(wood, 0, -0.2, -13.0, 3.4, 3.2, 9.0)
			b.call(grey, 0, 1.8, -19.0, 2.0, 2.0, 20.0)
			b.call(black, 0, 1.2, -29.4, 3.0, 3.2, 3.4)
			b.call(orange, 0, 1.9, -31.2, 1.6, 1.8, 0.8)
			for w in [-1.0, 1.0]: b.call(orange, w * 1.95, 2.0, -5.4, 0.5, 1.5, 5.0)
			b.call(black, 0, 5.4, -2.6, 1.4, 1.8, 2.0)
			b.call(dark, 0, 6.8, -3.4, 3.2, 3.2, 9.4) # the sight
			b.call(ToolArt._flat(Color("#ff4a5e"), 1.0), 0, 7.4, -8.3, 2.0, 2.0, 0.6)
			b.call(blue, 0, 7.4, 1.5, 2.0, 2.0, 0.6)
			b.call(wood, 0, -1.4, 8.6, 3.0, 4.8, 8.0, Vector3(0.12, 0, 0))
			b.call(black, 0, -2.4, 12.8, 3.3, 6.4, 1.8, Vector3(0.12, 0, 0))
		"heavy_blaster":
			b.call(black, 0, -6.4, 3.4, 3.0, 7.6, 3.6, Vector3(-0.24, 0, 0))
			b.call(dark, 0, -0.6, -1.0, 7.4, 8.0, 15.0)
			b.call(black, 0, 0.0, -11.6, 6.2, 6.6, 7.0)
			b.call(grey, 0, -1.0, -17.0, 7.8, 8.4, 4.6)
			b.call(orange, 0, 1.0, -19.5, 4.4, 4.4, 0.8)
			for i in 3: b.call(orange, 0, 7.2, -5.6 + i * 4.0, 4.0, 0.8, 2.2)
			for w in [-1.0, 1.0]:
				b.call(orange, w * 3.8, 1.8, -3.0, 0.5, 2.4, 8.4)
				b.call(grey, w * 3.9, -0.9, 4.6, 1.0, 7.0, 3.2)
			b.call(black, 0, 8.4, 1.0, 1.8, 2.8, 1.8)
			b.call(grey, 0, 10.4, -1.0, 2.2, 1.6, 8.6) # carried by this
			b.call(dark, 0, 0.6, 8.8, 5.0, 5.4, 5.0)
			b.call(black, 0, -4.4, -9.6, 3.2, 4.6, 3.4)
		_:
			b.call(dark, 0, -5.8, 1.6, 2.8, 7.2, 3.4, Vector3(-0.26, 0, 0))
			b.call(white, 0, 0.0, -1.6, 4.6, 5.6, 12.0)
			b.call(grey, 0, 0.8, -10.2, 3.6, 3.8, 6.4)
			b.call(orange, 0, 1.3, -14.2, 3.0, 2.8, 2.0)
			b.call(black, 0, 0.9, -15.9, 3.7, 3.7, 1.8)
			for w in [-1.0, 1.0]:
				b.call(blue, w * 2.35, 1.7, -3.2, 0.5, 2.0, 6.0)
				b.call(grey, w * 2.3, 0.4, 3.0, 0.8, 4.4, 2.0)
			b.call(dark, 0, 5.4, -2.6, 1.8, 1.7, 7.6)
			b.call(grey, 0, 1.0, 5.2, 3.6, 3.8, 2.4)
			b.call(dark, 0, -2.0, -4.6, 2.2, 2.4, 4.6)

## A round one of planks, a square one of iron, a kite of titanium with a star.
static func _shield(s: Shaper, id: String, b: Callable, m: Array) -> void:
	var up := {"up": Vector3.UP}
	var strap := ToolArt._flat(Color("#6b3a1c"))
	b.call(strap, 0, -5.4, 2.0, 11.0, 2.4, 1.4)
	b.call(strap, 0, 3.4, 2.0, 11.0, 2.4, 1.4)
	match id:
		"wood_shield":
			var wood := [ToolArt._flat(Color("#c98a4a")), ToolArt._flat(Color("#b5733a")), ToolArt._flat(Color("#d79a58"))]
			for i in 5:
				var x := (i - 2) * 4.4
				var h: float = [15.0, 21.0, 23.0, 21.0, 15.0][i]
				b.call(wood[[0, 1, 2, 0, 1][i]], x, -h * 0.5, 0, 4.3, h, 2.2)
			var iron := ToolArt._flat(Color("#c3c7d6"))
			for y in [-6.6, 4.6]: b.call(iron, 0, y, -1.0, 21.0, 2.0, 1.4)
			b.call(iron, 0, -3.4, -1.6, 6.8, 6.8, 2.2)
			b.call(ToolArt._flat(Color("#f4f6fc")), 0, -2.0, -2.9, 4.0, 4.0, 1.4)
		"iron_shield":
			var steel := ToolArt._flat(Color(m[0]))
			var edge := ToolArt._flat(Color("#8f94a6"))
			var blue := ToolArt._flat(Color("#3f6fd8"))
			s.loft(edge, [Shaper.at(0, -15.0 * ToolArt.DOT, 0, 3.0 * ToolArt.DOT, 1.1 * ToolArt.DOT), Shaper.at(0, -7.0 * ToolArt.DOT, 0, 10.6 * ToolArt.DOT, 1.1 * ToolArt.DOT), Shaper.at(0, 14.0 * ToolArt.DOT, 0, 10.6 * ToolArt.DOT, 1.1 * ToolArt.DOT)], {"up": Vector3.BACK})
			s.loft(blue, [Shaper.at(0, -12.6 * ToolArt.DOT, -0.9 * ToolArt.DOT, 1.8 * ToolArt.DOT, 0.8 * ToolArt.DOT), Shaper.at(0, -6.4 * ToolArt.DOT, -0.9 * ToolArt.DOT, 8.6 * ToolArt.DOT, 0.8 * ToolArt.DOT), Shaper.at(0, 12.0 * ToolArt.DOT, -0.9 * ToolArt.DOT, 8.6 * ToolArt.DOT, 0.8 * ToolArt.DOT)], {"up": Vector3.BACK})
			b.call(steel, 0, -11.0, -2.0, 4.0, 22.6, 1.2)
			b.call(steel, 0, 0.4, -2.0, 17.0, 4.0, 1.2)
			b.call(ToolArt._flat(Color("#ffd05a")), 0, -0.4, -2.9, 5.6, 5.6, 1.2, Vector3(0, 0, PI * 0.25))
		_:
			var d := ToolArt.DOT
			var white := ToolArt._flat(Color("#eef3f9"))
			var cyan := ToolArt._flat(Color(m[0]), 0.12)
			s.loft(cyan, [Shaper.at(0, -18.0 * d, 0, 0.6 * d, 1.1 * d), Shaper.at(0, -6.0 * d, 0, 9.0 * d, 1.1 * d), Shaper.at(0, 9.0 * d, 0, 11.0 * d, 1.1 * d), Shaper.at(0, 15.0 * d, 0, 8.6 * d, 1.1 * d)], {"up": Vector3.BACK})
			s.loft(white, [Shaper.at(0, -15.0 * d, -0.9 * d, 0.6 * d, 0.9 * d), Shaper.at(0, -5.4 * d, -0.9 * d, 7.4 * d, 0.9 * d), Shaper.at(0, 8.6 * d, -0.9 * d, 9.2 * d, 0.9 * d), Shaper.at(0, 13.0 * d, -0.9 * d, 7.4 * d, 0.9 * d)], {"up": Vector3.BACK})
			s.loft(ToolArt._flat(Color("#6d7c93")), [Shaper.at(0, -14.4 * d, 0.9 * d, 0.6 * d, 0.9 * d), Shaper.at(0, -5.2 * d, 0.9 * d, 7.2 * d, 0.9 * d), Shaper.at(0, 8.4 * d, 0.9 * d, 9.0 * d, 0.9 * d), Shaper.at(0, 12.8 * d, 0.9 * d, 7.2 * d, 0.9 * d)], {"up": Vector3.BACK})
			var star := ToolArt._flat(Color("#ff9a3d"), 0.35)
			for t in 2: b.call(star, 0, -2.4, -2.2, 6.6, 6.6, 1.0, Vector3(0, 0, t * PI * 0.25))
			b.call(star, 0, -6.0, -2.1, 1.9, 13.8, 0.9)
			b.call(star, 0, 0.0, -2.1, 13.0, 1.9, 0.9)
	if up.is_empty(): pass
