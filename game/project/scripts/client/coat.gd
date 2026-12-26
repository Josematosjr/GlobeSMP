class_name Coat
extends RefCounted
## Paints the picture of an animal or tool made with Shaper. A style is a dictionary:
##   c colour, tex fur|wool|feather|scale|hide|smooth|stone|wood|metal|shell, k strength of the texture (1)
##   mark blotch|net|rosette|spots|bands|rings|ragged and c2 its colour, size of the marks, much 0..1 how much is covered
##   under colour of the belly side, low 0..1 how far up it reaches; back colour along the spine
##   tip colour towards the end, tip0 where it starts (0..1 along the shape); base colour at the start, until base1
##   shine [metal, smooth, glow]; fine: more picture dots for this shape; end: painter for the front face: nose|snout|muzzle
##   eye: a colour, then the face is an eye; pupil round|slit|bar|dark

var noise := FastNoiseLite.new()
var cells := FastNoiseLite.new()
var _px := PackedByteArray()
var _w := 128

func _init() -> void:
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	noise.frequency = 1.0
	cells.noise_type = FastNoiseLite.TYPE_CELLULAR
	cells.fractal_type = FastNoiseLite.FRACTAL_NONE
	cells.frequency = 1.0
	cells.cellular_jitter = 0.9

static func h(x: int, y: int, s: int) -> float:
	var n := x * 374761393 + y * 668265263 + s * 1442695041
	n = ((n ^ ((n >> 13) & 0x7ffff)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0

## swap: colour -> colour, so one shape can have several coats.
func paint(s: Shaper, swap := {}, turn := 0) -> Image:
	_w = s.width
	noise.seed = 7 + turn
	cells.seed = 11 + turn
	var c0 := Color(0.5, 0.5, 0.5)
	if s.faces: c0 = _swap(s.faces[0][2].c, swap)
	c0.a = 0.55
	var im := Image.create(_w, _w, false, Image.FORMAT_RGBA8)
	im.fill(c0)
	_px = im.get_data()
	for i in s.faces.size(): _face(s.faces[i], s.spots[i], swap, i)
	im = Image.create_from_data(_w, _w, false, Image.FORMAT_RGBA8, _px)
	im.generate_mipmaps()
	return im

static func _swap(c: Color, swap: Dictionary) -> Color: return swap.get(c.to_html(false), c)

func _face(f: Array, r: Rect2i, swap: Dictionary, id: int) -> void:
	var st: Dictionary = f[2]
	var side: int = f[3]
	var c := _swap(st.c, swap)
	var c2 := _swap(st.get("c2", c), swap)
	if st.has("eye"): return _eye(st, r, c, swap)
	var line: Array = f[4]
	var ways: Array = f[5]
	var half: float = f[6]
	var run: Array = f[7]
	var long: float = maxf(run[-1], 0.001)
	var tex: String = st.get("tex", "fur")
	var k: float = st.get("k", 1.0)
	var mark: String = st.get("mark", "")
	var size: float = st.get("size", 0.3)
	var much: float = st.get("much", 0.5)
	var under: Variant = _swap(st.under, swap) if st.has("under") else null
	var low: float = st.get("low", 0.3)
	var back: Variant = _swap(st.back, swap) if st.has("back") else null
	var tip: Variant = _swap(st.tip, swap) if st.has("tip") else null
	var tip0: float = st.get("tip0", 0.7)
	var base: Variant = _swap(st.base, swap) if st.has("base") else null
	var base1: float = st.get("base1", 0.3)
	var front: String = st.get("end", "") if side == Shaper.END else ""
	var bands: Array = st.get("bands", [])
	var seg := 0
	for x in r.size.x:
		var a := (x + 0.5) / r.size.x
		var d := a * long
		while seg < run.size() - 2 and d > run[seg + 1]: seg += 1
		var q := clampf((d - run[seg]) / maxf(run[seg + 1] - run[seg], 0.0001), 0.0, 1.0)
		var mid: Vector3 = line[seg].lerp(line[seg + 1], q)
		var up: Vector3 = ways[seg].lerp(ways[seg + 1], q)
		var along := a if side < Shaper.START else (0.0 if side == Shaper.START else 1.0)
		for y in r.size.y:
			var t := (y + 0.5) / r.size.y
			var p := mid + up * (t * 2.0 - 1.0) * half
			var rough := h(x, y, id) - 0.5
			var o := c
			var z := 0.5
			var high := t if side != Shaper.TOP and side != Shaper.BOTTOM else (1.0 if side == Shaper.TOP else 0.0)
			if back != null and high > 0.86 + rough * 0.1: o = back
			if mark != "":
				match mark:
					"blotch": if noise.get_noise_3dv(p / size + Vector3(3, 0, 1)) + rough * 0.08 > 0.5 - much: o = c2
					"net":
						cells.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
						if cells.get_noise_3dv(p / size) > -1.0 + much * 0.36: o = c2
					"rosette":
						cells.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
						var n := cells.get_noise_3dv(p / size) + 1.0
						if n < 0.13 * much + 0.03: o = c.lerp(c2, 0.45)
						elif n < 0.5 * much + 0.1 and rough < 0.28: o = c2
					"spots":
						cells.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
						if high > 0.35 and cells.get_noise_3dv(p / size) + 1.0 < much * 0.5: o = c2
					"ragged": if high < much + noise.get_noise_3dv(p * 9.0) * 0.12 + rough * 0.12: o = c2
					"rings": if fposmod(d / size + 0.25, 1.0) < much: o = c2
			for b in bands: if along > b[0] and along < b[1]: o = _swap(b[2], swap)
			if under != null and (side == Shaper.BOTTOM or (side < 2 and t < low + rough * 0.14)): o = under
			if tip != null and along > tip0 + rough * 0.1: o = tip
			if base != null and along < base1 + rough * 0.1: o = base
			var v := 1.0
			match tex: # small differences between the dots, the same patchwork the people have
				"fur":
					var n := h(x >> 1, y, id + 5)
					v = 1.0 + (n - 0.5) * 0.17 * k + (h(x >> 3, y >> 2, id) - 0.5) * 0.12 * k
					z = 0.35 + n * 0.4 * k
				"wool":
					var n := noise.get_noise_3dv(p * 9.0) * 0.5 + 0.5
					n = 1.0 - absf(n * 2.0 - 1.0)
					v = 0.86 + 0.2 * n + rough * 0.05
					z = 0.1 + n * 0.85
				"feather":
					var row := x >> 1
					var n := h((y + (row & 1)) >> 1, row, id)
					var tipped := x & 1 and (y + (row & 1)) & 1
					v = 0.95 + n * 0.14 * k - (0.09 * k if tipped else 0.0)
					z = 0.45 + n * 0.2 + (0.15 if tipped else 0.0)
				"scale":
					var odd := (x + ((y >> 1) & 1)) & 1
					v = 1.0 + (0.07 * k if odd and not y & 1 else -0.05 * k) + rough * 0.08
					z = 0.65 if odd else 0.4
				"hide":
					var n := noise.get_noise_3d(p.x * 5.0, p.y * 13.0, p.z * 5.0)
					v = 1.0 + n * 0.09 * k + rough * 0.07 * k
					z = 0.5 + n * 0.45 * k
				"stone":
					cells.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
					var n := cells.get_noise_3dv(p * 6.0)
					v = 1.0 + n * 0.2 * k + rough * 0.06
					z = 0.5 + n * 0.4
				"wood":
					var n := h(x >> 2, y, id + 3)
					v = 0.9 + n * 0.2 * k
					z = 0.3 + n * 0.5
				"metal":
					var n := h(x >> 2, y >> 2, id + 9)
					v = 0.95 + n * 0.1 * k + (0.05 if rough > 0.42 else 0.0)
					z = 0.5 + (n - 0.5) * 0.12
				_:
					v = 1.0 + rough * 0.06 * k
					z = 0.5
			if side == Shaper.BOTTOM: v *= 0.93
			if front != "":
				var u := absf(a * 2.0 - 1.0)
				match front:
					"nose": # a dark nose on top, a mouth line below it
						if t > 0.52 and u < 0.62: o = c2; z = 0.75; v = 1.0 + (0.5 if t > 0.86 else 0.0)
						elif u < 0.14 and t > 0.2 or (t > 0.14 and t < 0.3 and u < 0.7): o = o.darkened(0.45); z = 0.2
					"snout": if t > 0.3 and t < 0.76 and u > 0.24 and u < 0.62: o = c2; z = 0.05
					"muzzle":
						if t > 0.5 and t < 0.82 and u > 0.4 and u < 0.78: o = c2; z = 0.1
						elif t > 0.14 and t < 0.26: o = o.darkened(0.3); z = 0.25
			var at := ((r.position.y + y) * _w + r.position.x + x) * 4
			_px[at] = clampi(int(o.r * v * 255.0), 0, 255)
			_px[at + 1] = clampi(int(o.g * v * 255.0), 0, 255)
			_px[at + 2] = clampi(int(o.b * v * 255.0), 0, 255)
			_px[at + 3] = clampi(int(z * 255.0), 0, 255)

func _eye(st: Dictionary, r: Rect2i, c: Color, swap: Dictionary) -> void:
	var eye := _swap(st.eye, swap)
	var kind: String = st.get("pupil", "round")
	for x in r.size.x:
		for y in r.size.y:
			var u := (x + 0.5) / r.size.x
			var t := (y + 0.5) / r.size.y
			var o := eye
			var z := 0.7
			var e := Vector2(u - 0.5, t - 0.46)
			match kind:
				"round": if maxf(absf(e.x), absf(e.y)) < 0.28: o = Color(0.06, 0.05, 0.08)
				"slit": if absf(e.x) < 0.14 and absf(e.y) < 0.4: o = Color(0.05, 0.04, 0.06)
				"bar": if absf(e.x) < 0.4 and absf(e.y) < 0.17: o = Color(0.08, 0.06, 0.05)
				"dark": o = eye.lerp(Color(0.05, 0.04, 0.05), 0.9 if t > 0.24 else 0.6)
			if t > 0.84: o = c.darkened(0.55) # upper lid
			elif u > 0.18 and u < 0.45 and t > 0.55 and t < 0.84: o = Color(0.95, 0.97, 1.0)
			var at := ((r.position.y + y) * _w + r.position.x + x) * 4
			_px[at] = int(o.r * 255.0); _px[at + 1] = int(o.g * 255.0); _px[at + 2] = int(o.b * 255.0); _px[at + 3] = int(z * 255.0)
