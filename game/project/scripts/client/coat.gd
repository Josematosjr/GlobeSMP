class_name Coat
extends RefCounted
## Paints the picture of an animal or tool made with Shaper: clean flat colours with a few crisp marks, never noise.
## A style is a dictionary; positions are in the shape's own dots (Shaper.px), negative ones count from the far end:
##   c colour; tone 0..1 how strong the few quiet patches are (0 none); grain patch|wool|rock|wood|plain
##   marks [[sides, x0, y0, x1, y1, colour], ...]: rectangles. sides are letters: r l (right, left; x from the back),
##     t b (top, bottom; x from the back, y from the left side), s e (back and front end; x from the left side)
##   spots [colour, size, share] small squares; net [colour, size] big patches with thin lines between them
##   under colour of the belly side, low 0..1 how far up it reaches; back colour of the top, high 0..1 where it starts
##   tip colour towards the end, tip0 where it starts (0..1 along the shape); base at the start, until base1; bands [[from, to, colour]]
##   shine [metal, smooth, glow]; fine: more picture dots for this shape
##   eye: the white of an eye, pupil its dark colour, white 0..1 how much of the width is white

var _px := PackedByteArray()
var _w := 128

static func h(x: int, y: int, s: int) -> float:
	var n := x * 374761393 + y * 668265263 + s * 1442695041
	n = ((n ^ ((n >> 13) & 0x7ffff)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0

func paint(s: Shaper) -> Image:
	_w = s.width
	var c0 := Color(0.5, 0.5, 0.5)
	if s.faces: c0 = s.faces[0][2].c
	var im := Image.create(_w, _w, false, Image.FORMAT_RGBA8)
	im.fill(c0)
	_px = im.get_data()
	for i in s.faces.size(): _face(s.faces[i], s.spots[i], s.px, i)
	im = Image.create_from_data(_w, _w, false, Image.FORMAT_RGBA8, _px)
	im.generate_mipmaps()
	return im

func _face(f: Array, r: Rect2i, px: float, id: int) -> void:
	var st: Dictionary = f[2]
	var side: int = f[3]
	var c: Color = st.c
	var size := Vector2(f[0], f[1]) / px
	var tone: float = st.get("tone", 0.055)
	var grain: String = st.get("grain", "patch")
	var under: Variant = st.get("under")
	var low: float = st.get("low", 0.3)
	var back: Variant = st.get("back")
	var high: float = st.get("high", 0.8)
	var tip: Variant = st.get("tip")
	var tip0: float = st.get("tip0", 0.7)
	var base: Variant = st.get("base")
	var base1: float = st.get("base1", 0.3)
	var marks := []
	for m in st.get("marks", []):
		if not "rltbse"[side] in m[0]: continue
		var q := [m[1], m[2], m[3], m[4]]
		for i in 4: if q[i] < 0.0 or (i > 1 and q[i] == 0.0): q[i] += size[i % 2]
		marks.append([q, m[5]])
	for x in r.size.x:
		var a := (x + 0.5) / r.size.x
		var X := a * size.x
		var along := a if side < Shaper.START else (0.0 if side == Shaper.START else 1.0)
		for y in r.size.y:
			var t := (y + 0.5) / r.size.y
			var Y := t * size.y
			var o := c
			if st.has("eye"): o = st.eye if a > 1.0 - st.get("white", 0.4) else st.get("pupil", Color("#17141c"))
			else:
				var up := t if side != Shaper.TOP and side != Shaper.BOTTOM else (1.0 if side == Shaper.TOP else 0.0)
				var v := 1.0
				match grain:
					"patch": # about one small rectangle in every 6 by 5 dots
						var i := int(X / 6.0); var j := int(Y / 5.0)
						if minf(size.x, size.y) > 3.5 and h(i, j, id) < 0.4:
							var p := Vector2(X - i * 6.0 - floorf(h(i, j, id + 1) * 3.0), Y - j * 5.0 - floorf(h(i, j, id + 2) * 3.0))
							if p.x >= 0.0 and p.y >= 0.0 and p.x < 2.0 + floorf(h(i, j, id + 3) * 2.6) and p.y < 1.0 + floorf(h(i, j, id + 4) * 1.8): v += tone * (1.0 if h(i, j, id + 5) > 0.6 else -1.0)
					"wool":
						var j := int(Y / 2.5); var i := int((X + (1.5 if j % 2 else 0.0)) / 3.0)
						v -= tone * float(int(h(i, j, id) * 2.6)) * 0.6
					"rock":
						var j := int(Y / 3.0); var i := int((X + h(j, 7, id) * 4.0) / 4.0)
						v += tone * float(int(h(i, j, id) * 3.0) - 1)
					"wood": # long steps along the grain
						var j := int(Y / 1.0); var i := int((X + h(j, 3, id) * 9.0) / 7.0)
						v += tone * float(int(h(i, j, id) * 3.0) - 1)
				if st.has("net"):
					var g: float = st.net[1]
					var j := int(Y / g); var i := int((X + (g * 0.5 if j % 2 else 0.0)) / g)
					var p := Vector2(X + (g * 0.5 if j % 2 else 0.0) - i * g, Y - j * g)
					var cut := h(i, j, id) * 0.9
					if p.x > 0.9 and p.y > 0.9 and not (p.x < 1.9 and p.y < 1.9 and cut > 0.45) and not (p.x > g - 1.0 and p.y > g - 1.0 and cut < 0.45): o = st.net[0]
				if st.has("spots"):
					var g: float = st.spots[1]
					var j := int(Y / g); var i := int((X + (g * 0.5 if j % 2 else 0.0)) / g)
					var p := Vector2(X + (g * 0.5 if j % 2 else 0.0) - i * g - h(i, j, id + 7) * (g - 2.0), Y - j * g - h(i, j, id + 8) * (g - 2.0))
					if h(i, j, id + 6) < st.spots[2] and p.x >= 0.0 and p.y >= 0.0 and p.x < 1.5 + h(i, j, id + 9) and p.y < 1.5 + h(i, j, id + 10) * 0.8: o = st.spots[0]
				if back != null and (side == Shaper.TOP or (side != Shaper.BOTTOM and t > high)): o = back
				if under != null and (side == Shaper.BOTTOM or (side != Shaper.TOP and t < low)): o = under
				for b in st.get("bands", []): if along >= b[0] and along <= b[1]: o = b[2]
				if tip != null and along > tip0: o = tip
				if base != null and along < base1: o = base
				o = Color(o.r * v, o.g * v, o.b * v)
				for m in marks: if X > m[0][0] and Y > m[0][1] and X < m[0][2] and Y < m[0][3]: o = m[1]
			var at := ((r.position.y + y) * _w + r.position.x + x) * 4
			_px[at] = clampi(int(o.r * 255.0), 0, 255)
			_px[at + 1] = clampi(int(o.g * 255.0), 0, 255)
			_px[at + 2] = clampi(int(o.b * 255.0), 0, 255)
			_px[at + 3] = 255
