class_name Curved
extends Hull
## Curved, smoothly shaded shapes for ships, on top of the flat ones in hull.gd: bodies drawn through a few cross
## sections, plates that lie on their surface, wings with a real profile, and turned parts such as engines and guns.
## A cross section is [z, half width, up, down, y, x, square]: how far it reaches from the line at x, y. square is 2
## for an ellipse and grows towards a rounded box. A colour may be a Color or a function (z, a) with a = 0 on top, 0.5 at
## the side and 1 below.

const WHITE := Color("d6d3cf")
const GREY := Color("85838d")
const STEEL := Color("5b5963")
const NIGHT := Color("34333e")
const PANE := Color("1d5f86")

## The section at z, smoothly between the given ones.
static func at(sec: Array, z: float) -> Array:
	var n := sec.size()
	var k := 0
	while k < n - 2 and z > sec[k + 1][0]: k += 1
	var a: Array = sec[k]
	var b: Array = sec[k + 1]
	var d: float = b[0] - a[0]
	var t := clampf((z - a[0]) / d, 0.0, 1.0)
	var out := [z]
	for i in range(1, 7):
		var p: float = _v(a, i)
		var q: float = _v(b, i)
		var before := _v(sec[k - 1], i) if k > 0 else p
		var after := _v(sec[k + 2], i) if k + 2 < n else q
		var s := (q - p) / d
		var m0 := s if k == 0 else _slope((p - before) / (a[0] - sec[k - 1][0]), s)
		var m1 := s if k + 2 >= n else _slope(s, (after - q) / (sec[k + 2][0] - b[0]))
		var t2 := t * t
		var t3 := t2 * t
		out.append(p * (2 * t3 - 3 * t2 + 1) + m0 * d * (t3 - 2 * t2 + t) + q * (3 * t2 - 2 * t3) + m1 * d * (t3 - t2))
	return out

static func _v(s: Array, i: int) -> float: return s[i] if i < s.size() else (3.0 if i == 6 else (s[2] if i == 3 else 0.0))

## Never overshoots: flat stays flat.
static func _slope(a: float, b: float) -> float: return 0.0 if a * b <= 0 else 2.0 * a * b / (a + b)

## A point of the surface. a: 0 on top, 1 at the bottom, negative on the other side. grow: metres outwards.
static func on(sec: Array, z: float, a: float, grow := 0.0) -> Vector3:
	var s := at(sec, z)
	var g := a * PI
	var e := 2.0 / float(s[6])
	var c := cos(g)
	var x := signf(g) * pow(absf(sin(g)), e) * (float(s[1]) + grow)
	var y := signf(c) * pow(absf(c), e) * ((float(s[2]) if c > 0 else float(s[3])) + grow)
	return Vector3(float(s[5]) + x, float(s[4]) + y, z)

static func _normal(sec: Array, z: float, a: float) -> Vector3:
	var lo: float = sec[0][0]
	var hi: float = sec[-1][0]
	var da := on(sec, z, a + 0.012) - on(sec, z, a - 0.012)
	var dz := on(sec, minf(hi, z + 0.02), a) - on(sec, maxf(lo, z - 0.02), a)
	var o := dz.cross(da)
	return o.normalized() if o.length_squared() > 1e-12 else Vector3(0, 0, -1)

## The piece of a body between two places, to give it another material.
static func part(sec: Array, z0: float, z1: float) -> Array:
	var out := []
	var k := maxi(1, ceili((z1 - z0) / 0.25))
	for i in k + 1: out.append(at(sec, lerpf(z0, z1, float(i) / k)))
	return out

## Two triangles with a normal at every corner; uv in metres.
func quad(p: Array, nn: Array, uv: Array, col: Color, m := BODY) -> void:
	var out: Vector3 = nn[0] + nn[1] + nn[2] + nn[3]
	var turn := (p[2] - p[0] as Vector3).cross(p[3] - p[1]).dot(out) > 0
	var order := [0, 2, 1, 0, 3, 2] if turn else [0, 1, 2, 0, 2, 3]
	var from: int = v[m].size()
	for k in [0, 3]: # a pointed end needs one of the two only
		var e: Array = [p[order[k]], p[order[k + 1]], p[order[k + 2]]]
		if e[0].is_equal_approx(e[1]) or e[1].is_equal_approx(e[2]) or e[0].is_equal_approx(e[2]): continue
		for i in order.slice(k, k + 3): _corner(p[i], nn[i], uv[i], col, m)
	if flip: # the mirror turns the corners around
		for j in range(from, v[m].size(), 3):
			for list in [v, n, c, u]:
				var keep = list[m][j + 1]
				list[m][j + 1] = list[m][j + 2]
				list[m][j + 2] = keep

func _corner(p: Vector3, o: Vector3, uv: Vector2, col: Color, m: int) -> void:
	var w := t * p
	o = (t.basis * o).normalized()
	if flip:
		w.x = -w.x
		o.x = -o.x
	v[m].append(w)
	n[m].append(o)
	c[m].append(col)
	u[m].append(uv * 0.25)

static func _tone(col, z: float, a: float) -> Color: return col if col is Color else col.call(z, a)

## A smooth body. cuts: where along z colours change sharply. seams: thin dark gaps all around.
func body(sec: Array, col, sides := 24, step := 0.35, cuts := [], seams := [], m := BODY, grow := 0.0) -> void:
	var lo: float = sec[0][0]
	var hi: float = sec[-1][0]
	if coarse:
		sides = 6
		step = maxf((hi - lo) / 3.0, 1.2)
		seams = []
		cuts = []
		if hi - lo < 0.8: return
	var zs := [lo, hi]
	if sec.size() < 12: for s in sec: zs.append(s[0])
	for q in cuts: zs.append(q)
	for q in seams: zs.append_array([q - 0.022, q + 0.022])
	var count := maxi(1, ceili((hi - lo) / step))
	for i in range(1, count): zs.append(lo + (hi - lo) * i / count)
	zs.sort()
	var clean := [zs[0]]
	for q in zs:
		if q - clean[-1] > (0.3 if coarse else 0.012) and q <= hi: clean.append(q)
	if hi - clean[-1] > 0.001: clean.append(hi)
	var must := cuts.duplicate()
	for q in seams: must.append_array([q - 0.022, q + 0.022])
	var k_ := 1
	while k_ < clean.size() - 1: # no rings where the body is straight
		var z: float = clean[k_]
		if must.all(func(q): return absf(q - z) > 0.012):
			var a := at(sec, clean[k_ - 1])
			var b := at(sec, z)
			var d := at(sec, clean[k_ + 1])
			var f: float = (z - a[0]) / (d[0] - a[0])
			var off := 0.0
			for i in range(1, 6): off = maxf(off, absf(lerpf(a[i], d[i], f) - b[i]))
			if off < (0.05 if coarse else 0.006) and d[0] - a[0] < 2.6:
				clean.remove_at(k_)
				continue
		k_ += 1
	var rows := []
	for z in clean:
		var row := []
		var round_ := 0.0
		for i in sides + 1:
			var a := -1.0 + 2.0 * i / sides
			var p := on(sec, z, a, grow)
			if i > 0: round_ += p.distance_to(row[-1][0])
			row.append([p, _normal(sec, z, a), Vector2(round_, z)])
		for q in row: q[2].x -= round_ * 0.5
		rows.append(row)
	for k in clean.size() - 1:
		var z: float = (clean[k] + clean[k + 1]) * 0.5
		var gap := false
		for q in seams: gap = gap or absf(z - q) < 0.02
		for i in sides:
			var a := absf(-1.0 + 2.0 * (i + 0.5) / sides)
			var f := [rows[k][i], rows[k][i + 1], rows[k + 1][i + 1], rows[k + 1][i]]
			quad(f.map(func(q): return q[0]), f.map(func(q): return q[1]), f.map(func(q): return q[2]), BLACK if gap else _tone(col, z, a), m)
	for e in [0, -1]: # ends
		if coarse: break
		var s := at(sec, clean[e])
		if maxf(s[1], s[2]) < 0.02: continue
		var mid := Vector3(s[5], float(s[4]) + (float(s[2]) - float(s[3])) * 0.5, clean[e])
		var o := Vector3(0, 0, -1 if e == 0 else 1)
		for i in sides: quad([mid, rows[e][i][0], rows[e][i + 1][0], mid], [o, o, o, o], [Vector2.ZERO, Vector2(rows[e][i][0].x, rows[e][i][0].y), Vector2(rows[e][i + 1][0].x, rows[e][i + 1][0].y), Vector2.ZERO], _tone(col, clean[e], 0.5), m)

## A raised plate on the surface of a body, from z0 to z1 and from a0 to a1, with sloping edges.
func plate(sec: Array, z0: float, z1: float, a0: float, a1: float, col: Color, high := 0.045, m := BODY) -> void:
	if coarse and (z1 - z0) * absf(a1 - a0) < 0.7: return
	var nz := 1 if coarse else maxi(1, ceili((z1 - z0) / 0.45))
	var na := 1 if coarse else maxi(1, ceili(absf(a1 - a0) / 0.09))
	var edge := 0.035
	var wide := maxf(0.05, on(sec, (z0 + z1) * 0.5, a0).distance_to(on(sec, (z0 + z1) * 0.5, a1)))
	var ea := (a1 - a0) * minf(0.3, edge / wide)
	var top := []
	for k in nz + 1:
		var row := []
		var z := lerpf(z0 + edge, z1 - edge, float(k) / nz)
		for i in na + 1:
			var a := lerpf(a0 + ea, a1 - ea, float(i) / na)
			row.append([on(sec, z, a, high), _normal(sec, z, a), Vector2(wide * i / na, z)])
		top.append(row)
	for k in nz: for i in na:
		var f := [top[k][i], top[k][i + 1], top[k + 1][i + 1], top[k + 1][i]]
		quad(f.map(func(q): return q[0]), f.map(func(q): return q[1]), f.map(func(q): return q[2]), col, m)
	if coarse: return
	var mid := _normal(sec, (z0 + z1) * 0.5, (a0 + a1) * 0.5)
	var rim := func(p: Vector3, q: Vector3, zp: float, ap: float, zq: float, aq: float, out: Vector3) -> void:
		var o := (out + mid * 0.8).normalized()
		quad([p, q, on(sec, zq, aq, -0.01), on(sec, zp, ap, -0.01)], [o, o, o, o], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], col.darkened(0.12), m)
	var side := (on(sec, (z0 + z1) * 0.5, a1) - on(sec, (z0 + z1) * 0.5, a0)).normalized()
	for i in na:
		var l0 := lerpf(a0, a1, float(i) / na)
		var l1 := lerpf(a0, a1, float(i + 1) / na)
		rim.call(top[0][i][0], top[0][i + 1][0], z0, l0, z0, l1, Vector3(0, 0, -1))
		rim.call(top[nz][i][0], top[nz][i + 1][0], z1, l0, z1, l1, Vector3(0, 0, 1))
	for k in nz:
		var q0 := lerpf(z0, z1, float(k) / nz)
		var q1 := lerpf(z0, z1, float(k + 1) / nz)
		rim.call(top[k][0][0], top[k + 1][0][0], q0, a0, q1, a0, -side)
		rim.call(top[k][na][0], top[k + 1][na][0], q0, a1, q1, a1, side)

## A wing or fin through ribs [front point, chord, thickness], front to back along +Z. up: the side that is on top.
## col: Color or function (rib position 0..1, chord 0..1, on top?).
func wing(ribs: Array, col, up := Vector3.UP, m := BODY, fine := 3) -> void:
	const X := [0.0, 0.025, 0.09, 0.22, 0.42, 0.66, 0.86, 1.0]
	var xs := [0.0, 0.2, 1.0] if coarse else X
	var all := []
	var steps := (ribs.size() - 1) * (1 if coarse else fine)
	for k in steps + 1:
		var w := float(k) / steps * (ribs.size() - 1)
		var i := mini(int(w), ribs.size() - 2)
		var f := w - i
		var a: Array = ribs[i]
		var b: Array = ribs[i + 1]
		all.append([(a[0] as Vector3).lerp(b[0], f), lerpf(a[1], b[1], f), lerpf(a[2], b[2], f), float(k) / steps])
	var span: Vector3 = (all[-1][0] - all[0][0])
	span = Vector3(span.x, span.y, 0).normalized()
	var over := (up - span * up.dot(span)).normalized()
	var pt := func(r: Array, x: float, s: float) -> Vector3: return r[0] + Vector3(0, 0, x * r[1]) + over * s * float(r[2]) * _foil(x)
	for k in steps:
		var r: Array = all[k]
		var q: Array = all[k + 1]
		for s in [1.0, -1.0]:
			for i in xs.size() - 1:
				var p := [pt.call(r, xs[i], s), pt.call(r, xs[i + 1], s), pt.call(q, xs[i + 1], s), pt.call(q, xs[i], s)]
				var nn := []
				for j in [[r, i], [r, i + 1], [q, i + 1], [q, i]]:
					var x: float = xs[j[1]]
					var d := (_foil(minf(1, x + 0.01)) - _foil(maxf(0, x - 0.01))) / 0.02 * float(j[0][2]) / float(j[0][1]) if x > 0 else 9.0
					nn.append((over * s - Vector3(0, 0, 1) * d).normalized())
				var uv: Array = p.map(func(a: Vector3) -> Vector2: return Vector2(a.dot(span), a.z))
				quad(p, nn, uv, col if col is Color else col.call((float(r[3]) + float(q[3])) * 0.5, (xs[i] + xs[i + 1]) * 0.5, s > 0), m)
	for e in [0, -1]: # the ends, flat
		var r: Array = all[e]
		var o := span * (-1.0 if e == 0 else 1.0)
		for i in xs.size() - 1: quad([pt.call(r, xs[i], 1.0), pt.call(r, xs[i + 1], 1.0), pt.call(r, xs[i + 1], -1.0), pt.call(r, xs[i], -1.0)], [o, o, o, o], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], col if col is Color else col.call(float(r[3]), 0.5, true), m)

## Half the thickness of a wing along its chord: round in front, a thin edge at the back.
static func _foil(x: float) -> float: return 0.5 * (2.969 * sqrt(x) - 1.26 * x - 3.516 * x * x + 2.843 * x * x * x - 0.98 * x * x * x * x) / 1.0 + 0.06 * x if x > 0 else 0.0

## A turned part along Z around a centre: [z, radius, colour of the piece up to the next, material].
## Neighbours of the same colour are shaded smoothly when they meet at a flat angle.
func turn(o: Vector3, prof: Array, sides := 18, wide := 1.0) -> void:
	if coarse:
		if absf(prof[-1][0] - prof[0][0]) < 0.8: return
		sides = 5
	var dirs := []
	for k in prof.size() - 1: dirs.append(Vector2(prof[k + 1][0] - prof[k][0], prof[k + 1][1] - prof[k][1]).normalized())
	for k in prof.size() - 1:
		var d: Vector2 = dirs[k]
		var d0 := d
		var d1 := d
		if k > 0 and dirs[k - 1].dot(d) > 0.75: d0 = (dirs[k - 1] + d).normalized()
		if k < dirs.size() - 1 and dirs[k + 1].dot(d) > 0.75: d1 = (dirs[k + 1] + d).normalized()
		for i in sides:
			var g := [TAU * i / sides, TAU * (i + 1) / sides]
			var p := []
			var nn := []
			var uv := []
			for j in [[0, k], [1, k], [1, k + 1], [0, k + 1]]:
				var a: float = g[j[0]]
				var q: Array = prof[j[1]]
				var e := d0 if j[1] == k else d1
				var out := Vector3(cos(a) / wide, sin(a), 0).normalized()
				p.append(o + Vector3(cos(a) * q[1] * wide, sin(a) * q[1], q[0]))
				nn.append((out * e.x - Vector3(0, 0, 1) * e.y).normalized())
				uv.append(Vector2(a * q[1], o.z + q[0]))
			if absf(prof[k][1] - prof[k + 1][1]) < 1e-5 and absf(prof[k][0] - prof[k + 1][0]) < 1e-5: continue
			quad(p, nn, uv, prof[k][2], prof[k][3] if prof[k].size() > 3 else BODY)

## The same around an upright line, y instead of z.
func turn_up(o: Vector3, prof: Array, sides := 18) -> void:
	var was := t
	t = was * Transform3D(Basis(Vector3.RIGHT, -PI / 2), o)
	turn(Vector3.ZERO, prof, sides)
	t = was

## A round engine that ends at o: cowl, a gap, petals of the nozzle and the glow inside.
func jet(o: Vector3, r: float, l: float, shell := WHITE, band := ORANGE, wide := 1.0) -> void:
	if coarse: turn(o, [[-l, r * 0.8, shell], [-l * 0.3, r * 0.97, STEEL], [0.0, r * 0.7, STEEL]], 5, wide)
	else: _jet(o, r, l, shell, band, wide)
	if coarse:
		face([o + Vector3(r * wide, 0, 0) * 0.7, o + Vector3(0, r, 0) * 0.7, o - Vector3(r * wide, 0, 0) * 0.7, o - Vector3(0, r, 0) * 0.7], Vector3(0, 0, 1), Color(0.35, 0.72, 1.0), GLOW)
		return
	turn(o, [[-l * 0.1, r * 0.6, Color(0.35, 0.72, 1.0), GLOW], [-l * 0.105, r * 0.3, Color(0.8, 0.95, 1.0), GLOW], [-l * 0.106, 0.0, Color.WHITE, GLOW]], 14, wide)
	for i in 10: # petals
		var a := TAU * i / 10
		var d := Vector3(cos(a) * wide, sin(a), 0)
		var s := Vector3(-sin(a) * wide, cos(a), 0) * 0.02
		face([o + d * r * 0.955 - s + Vector3(0, 0, -l * 0.25), o + d * r * 0.955 + s + Vector3(0, 0, -l * 0.25), o + d * r * 0.755 + s + Vector3(0, 0, -0.03), o + d * r * 0.755 - s + Vector3(0, 0, -0.03)], d, NIGHT)

func _jet(o: Vector3, r: float, l: float, shell: Color, band: Color, wide: float) -> void:
	turn(o, [[-l, r * 0.62, NIGHT], [-l + 0.04, r * 0.8, shell], [-l * 0.86, r * 0.95, shell], [-l * 0.62, r, band], [-l * 0.5, r, shell], [-l * 0.3, r * 0.97, NIGHT], [-l * 0.29, r * 0.9, NIGHT],
		[-l * 0.26, r * 0.9, STEEL], [-l * 0.25, r * 0.94, STEEL], [-0.02, r * 0.74, STEEL], [0.0, r * 0.7, NIGHT], [-l * 0.12, r * 0.62, NIGHT]], 16, wide)

## A gun barrel that points forward and starts at o.
func gun(o: Vector3, l: float, r := 0.09) -> void:
	turn(o, [[l * 0.08, 0.0, NIGHT], [0.0, r * 0.6, NIGHT], [0.0, r * 1.2, ORANGE], [0.02, r * 1.35, ORANGE], [l * 0.1, r * 1.35, STEEL], [l * 0.12, r, STEEL], [l * 0.42, r, NIGHT], [l * 0.45, r * 1.5, NIGHT], [l, r * 1.5, NIGHT]], 10)

## A round pipe through points.
func pipe(pts: Array, r: float, col: Color) -> void:
	if coarse: return
	for k in pts.size() - 1:
		var a: Vector3 = pts[k]
		var b: Vector3 = pts[k + 1]
		var d := (b - a).normalized()
		var x := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var y := d.cross(x)
		for i in 6:
			var p := x * cos(TAU * i / 6) + y * sin(TAU * i / 6)
			var q := x * cos(TAU * (i + 1) / 6) + y * sin(TAU * (i + 1) / 6)
			quad([a + p * r, a + q * r, b + q * r, b + p * r], [p, q, q, p], [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO], col)

static var _sheet: ImageTexture
## Paint in large panels: fine seams with a lit edge, a few rows of screws, vents and warning marks. 4 metres wide.
static func sheet() -> ImageTexture:
	if _sheet: return _sheet
	const N := 512
	var im := Image.create(N, N, false, Image.FORMAT_L8)
	var r := RandomNumberGenerator.new()
	r.seed = 23
	var todo := [Rect2i(0, 0, N, N)]
	while not todo.is_empty():
		var q: Rect2i = todo.pop_back()
		var along := q.size.x > q.size.y * 1.15 or q.size.x * 1.15 > q.size.y and r.randf() < 0.5
		var big := maxi(q.size.x, q.size.y)
		if big > 210 or big > 96 and r.randf() < 0.62:
			var cut := (big * r.randi_range(34, 66) / 100) / 8 * 8
			if along: todo.append_array([Rect2i(q.position, Vector2i(cut, q.size.y)), Rect2i(q.position + Vector2i(cut, 0), Vector2i(q.size.x - cut, q.size.y))])
			else: todo.append_array([Rect2i(q.position, Vector2i(q.size.x, cut)), Rect2i(q.position + Vector2i(0, cut), Vector2i(q.size.x, q.size.y - cut))])
			continue
		var base := r.randf_range(0.9, 0.97)
		var tone := func(k: float) -> Color: return Color(k, k, k)
		im.fill_rect(q, tone.call(0.46))
		im.fill_rect(Rect2i(q.position + Vector2i(2, 2), q.size - Vector2i(2, 2)), tone.call(1.0))
		im.fill_rect(Rect2i(q.position + Vector2i(4, 4), q.size - Vector2i(4, 4)), tone.call(base))
		if q.size.x > 60 and q.size.y > 60:
			for c_ in [Vector2i(10, 10), Vector2i(q.size.x - 10, 10), Vector2i(10, q.size.y - 10), Vector2i(q.size.x - 10, q.size.y - 10)]: im.fill_rect(Rect2i(q.position + c_, Vector2i(3, 3)), tone.call(base - 0.28))
			var kind := r.randf()
			var o := q.position + q.size / 2
			if kind < 0.16: for i in 5: im.fill_rect(Rect2i(o + Vector2i(-18, -14 + i * 6), Vector2i(36, 3)), tone.call(0.4))
			elif kind < 0.34: im.fill_rect(Rect2i(q.position + Vector2i(16, 16), q.size - Vector2i(32, 32)), tone.call(base - 0.06))
			elif kind < 0.42: im.fill_rect(Rect2i(o - Vector2i(12, 2), Vector2i(24, 4)), tone.call(0.5))
	im.generate_mipmaps()
	_sheet = ImageTexture.create_from_image(im)
	return _sheet
