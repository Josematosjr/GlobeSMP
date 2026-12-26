class_name ToolArt
extends RefCounted
## Tools and weapons as real shapes in the style of the people and animals (Shaper and Coat), for the hand and the menus.
## A tool stands upright: the handle runs along y with the fist at the origin, the working side looks to -z.
## The menu pictures are drawn once with tools/bake_tools.sh into data/tools.art.map (run it
## after adding or changing a tool); a tool missing there is drawn when needed, about 0.04 seconds each.

const KINDS := ["pickaxe", "axe", "shovel", "sword", "hoe", "shears"]
const PIC := 64
const BAKED := "res://data/tools.art.map"
const WOODEN := Color("#9a6b3d")
const LEATHER := Color("#5b3c28")
const DARK := Color("#3a3d4a")
## What a tool is made of, by the first part of its id: texture, shine, handle, grip, trim, glow of the trim
const MADE := {
	"wood": ["wood", [0.0, 0.12, 0.0], "#8a5f36", "#6b4526", "#c9a06a", 0.0], "stone": ["stone", [0.0, 0.12, 0.0], "#8a5f36", "#5b3c28", "#b89a6a", 0.0],
	"iron": ["metal", [0.7, 0.62, 0.0], "#7a5232", "#4a3226", "#c8963a", 0.0], "titanium": ["metal", [0.55, 0.75, 0.0], "#4a5064", "#2b2f3d", "#5ce1ff", 0.9], "tungsten": ["metal", [0.75, 0.6, 0.0], "#35363f", "#23242c", "#ff8a2c", 0.9]}

static var _made := {} ## id -> [mesh, material]
static var _baked: Variant ## id -> png

static func kind_of(id: String) -> String:
	var it: Dictionary = Data.item(id) if id != "" else {}
	for k in ["tool", "icon"]: if it.get(k, "") in KINDS: return it[k]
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

static func at(x: float, y: float, z: float, hw: float, hh: float) -> Array: return Shaper.at(x, y, z, hw, hh)

## Every new kind of tool gets a branch here and its name in KINDS.
static func shape(id: String) -> Shaper:
	var it: Dictionary = Data.item(id)
	var m: Array = MADE.get(id.get_slice("_", 0), MADE.iron)
	if id.begins_with("wooden"): m = MADE.wood
	var c := Color(it.get("color", "#d9dbe0"))
	var s := Shaper.new()
	s.unit = 0.011
	s.most = 72.0
	s.width = 64
	var tier: int = MADE.keys().find(id.get_slice("_", 0))
	var head := {"c": c, "tex": m[0], "shine": m[1], "k": 0.9}
	var edge := head.merged({"tip": c.lightened(0.4), "tip0": 0.72})
	var rod := {"c": Color(m[2]), "tex": "wood" if tier < 3 else "metal", "shine": [0.0, 0.2, 0.0] if tier < 3 else [0.4, 0.5, 0.0]}
	var grip := {"c": Color(m[3]), "tex": "fur", "mark": "rings", "c2": Color(m[3]).lightened(0.14), "size": 0.05, "much": 0.5, "shine": [0.0, 0.2, 0.0]}
	var trim := {"c": Color(m[4]), "tex": "smooth", "shine": [0.6 if m[5] == 0.0 and tier > 1 else 0.0, 0.6, m[5]]}
	var kind := kind_of(id)
	var top := 0.62 if kind != "shovel" else 0.5
	if kind not in ["sword", "shears"]:
		s.loft(rod, [at(0, -0.13, 0, 0.029, 0.033), at(0, 0.1, 0.004, 0.026, 0.03), at(0, top * 0.6, 0.008, 0.026, 0.03), at(0, top, 0, 0.028, 0.032)], {"bev": 0.35 if tier > 2 else 0.0})
		s.loft(grip, [at(0, -0.1, 0, 0.034, 0.038), at(0, 0.09, 0.003, 0.032, 0.036)])
		s.box(trim if tier > 1 else rod, Vector3(0, -0.14, 0), Vector3(0.074, 0.04, 0.082))
	match kind:
		"pickaxe":
			for w in [-1.0, 1.0]: # two arms that bend down to a point
				var q := 1.0 if w < 0 else 0.92
				s.loft(edge, [at(0, top - 0.02, 0.0, 0.034, 0.042), at(0, top - 0.032, w * 0.15 * q, 0.03, 0.036), at(0, top - 0.085, w * 0.27 * q, 0.023, 0.026), at(0, top - 0.15, w * 0.35 * q, 0.009, 0.01)], {"caps": "end", "bev": 0.2})
			s.box(head.merged({"c": c.darkened(0.18)}, true), Vector3(0, top - 0.02, 0), Vector3(0.088, 0.105, 0.1), 0, Vector3.ZERO, {"bev": 0.22})
			s.box(trim, Vector3(0, top - 0.02, 0), Vector3(0.098, 0.028, 0.06))
			s.box(rod, Vector3(0, top + 0.042, 0), Vector3(0.04, 0.03, 0.05))
		"axe":
			var y := top - 0.06
			s.loft(edge, [at(0, y, 0.03, 0.034, 0.055), at(0, y, -0.06, 0.03, 0.06), at(0, y - 0.015, -0.16, 0.019, 0.105), at(0, y - 0.025, -0.25, 0.005, 0.15)], {"caps": "end"})
			s.loft(head.merged({"c": c.darkened(0.16)}, true), [at(0, y, 0.01, 0.04, 0.056), at(0, y, 0.1, 0.034, 0.05)], {"bev": 0.2})
			s.box(trim, Vector3(0, y, -0.02), Vector3(0.086, 0.03, 0.05))
			s.box(rod, Vector3(0, top + 0.012, 0), Vector3(0.04, 0.03, 0.05))
		"shovel":
			s.loft(head.merged({"c": c.darkened(0.14)}, true), [at(0, top - 0.09, 0.0, 0.031, 0.034), at(0, top + 0.03, 0.0, 0.036, 0.034)], {"bev": 0.25})
			s.loft(edge, [at(0, top + 0.0, 0.0, 0.05, 0.02), at(0, top + 0.05, 0.012, 0.112, 0.014), at(0, top + 0.17, 0.016, 0.108, 0.011), at(0, top + 0.25, 0.004, 0.072, 0.009), at(0, top + 0.29, -0.008, 0.03, 0.006)])
			s.box(head.merged({"c": c.darkened(0.2)}, true), Vector3(0, top + 0.09, -0.004), Vector3(0.026, 0.15, 0.03))
			s.box(trim, Vector3(0, top - 0.06, 0), Vector3(0.074, 0.024, 0.08))
			s.box(grip, Vector3(0, -0.16, 0), Vector3(0.15, 0.04, 0.046))
		"hoe":
			s.loft(head, [at(0, top - 0.03, 0.03, 0.03, 0.032), at(0, top - 0.02, -0.08, 0.026, 0.026), at(0, top - 0.05, -0.16, 0.03, 0.02)], {"bev": 0.2})
			s.loft(edge, [at(0, top - 0.03, -0.13, 0.05, 0.016), at(0, top - 0.08, -0.2, 0.095, 0.014), at(0, top - 0.17, -0.235, 0.105, 0.007)])
			s.box(trim, Vector3(0, top - 0.03, 0.0), Vector3(0.08, 0.03, 0.05))
		"sword":
			var fine := head.merged({"bands": []})
			if tier > 2: fine.bands = [[0.05, 0.12, Color(m[4])]]
			s.loft(fine, [at(0, 0.11, 0, 0.022, 0.056), at(0, 0.5, 0, 0.019, 0.052), at(0, 0.74, 0, 0.016, 0.046), at(0, 0.87, -0.006, 0.004, 0.006)], {"bev": 0.62, "caps": "end"})
			if tier > 1: s.box(trim if tier > 2 else head.merged({"c": c.darkened(0.22)}, true), Vector3(0, 0.34, 0), Vector3(0.046, 0.4, 0.018))
			s.loft(trim if tier in [2] else head.merged({"c": (c if tier < 2 else Color(m[2])).darkened(0.12)}, true), [at(0, 0.115, 0.13, 0.022, 0.016), at(0, 0.095, 0.05, 0.032, 0.025), at(0, 0.095, -0.05, 0.032, 0.025), at(0, 0.115, -0.13, 0.022, 0.016)], {"bev": 0.2})
			s.loft(grip, [at(0, -0.1, 0, 0.028, 0.033), at(0, 0.08, 0, 0.029, 0.035)])
			s.box(trim, Vector3(0, -0.125, 0), Vector3(0.058, 0.055, 0.066), 0, Vector3.ZERO, {"bev": 0.3})
		"shears":
			var handle := {"c": Color("#c8502c"), "tex": "smooth", "shine": [0.0, 0.4, 0.0]}
			for w in [-1.0, 1.0]:
				var x: float = w * 0.008
				s.loft(edge, [at(x, 0.12, w * 0.015, 0.008, 0.024), at(x, 0.24, -w * 0.036, 0.007, 0.03), at(x, 0.42, -w * 0.02, 0.003, 0.006)], {"caps": "both"})
				var ring := [Vector2(0.015, 0.12), Vector2(0.045, 0.06), Vector2(0.1, 0.02), Vector2(0.105, -0.06), Vector2(0.05, -0.095), Vector2(0.018, -0.045), Vector2(0.03, 0.03)]
				for i in ring.size() - 1: s.loft(handle, [at(x, ring[i].y, w * ring[i].x, 0.014, 0.014), at(x, ring[i + 1].y, w * ring[i + 1].x, 0.014, 0.014)], {"caps": "none"})
			s.box(trim, Vector3(0, 0.125, 0), Vector3(0.05, 0.03, 0.03))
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
	var s := shape(id)
	var paint := Coat.new().paint(s)
	const K := 3
	var w := PIC * K
	var view := Basis(Vector3.BACK, -PI / 4) * Basis(Vector3.RIGHT, 0.24) * Basis(Vector3.UP, PI * 0.5 + (0.5 if kind_of(id) != "shovel" else 1.2))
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
		var bright := 0.62 + 0.62 * maxf(0.0, n.dot(light)) + (0.22 * pow(maxf(0.0, n.dot(Vector3(-0.25, 0.42, 0.87))), 12.0) if c0.r > 0.3 else 0.0)
		if c0.b > 0.3: bright = 1.25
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
