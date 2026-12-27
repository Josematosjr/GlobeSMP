class_name Figure
extends RefCounted
## Builds one person as a single skinned mesh: body, hair, clothes, accessories, then helmets and suits.
## Every shape is a "tube": a box with any number of rings, and one or two bones per ring. The shader softens the edges,
## only the head and helmets have really rounded ones, so a dressed person stays under 2,000 triangles.
## Lengths are in 1/16 block "units"; x is the person's right, front is -z, y is up from the feet.

const S := 1.8 / 32.0
enum {HIPS, TORSO, HEAD, ARM_R, FORE_R, ARM_L, FORE_L, LEG_R, SHIN_R, LEG_L, SHIN_L, CAPE, CAPE2, COAT_R, COAT_L, COAT_B, HAIR, HAIR2, BONES}
const NAMES := ["hips", "torso", "head", "arm_r", "fore_r", "arm_l", "fore_l", "leg_r", "shin_r", "leg_l", "shin_l", "cape", "cape2", "coat_r", "coat_l", "coat_b", "hair", "hair2"]
const PARENT := [-1, 0, 1, 1, 3, 1, 5, 0, 7, 0, 9, 1, 11, 0, 0, 0, 2, 16]
const ELBOW := 0.47 ## where arms and legs bend, as a share of their length
const SHINE := {"hair": [0.0, 0.32, 0.0], "tips": [0.0, 0.32, 0.0], "metal": [0.75, 0.6, 0.0], "gold": [1.0, 0.75, 0.0], "glow": [0.0, 0.5, 1.0], "blue": [0.0, 0.5, 1.0], "white": [0.0, 0.5, 0.0], "grey": [0.2, 0.45, 0.0], "orange": [0.0, 0.45, 0.0],
	"glass": [0.4, 0.95, 0.12], "leather": [0.0, 0.3, 0.0], "skin": [0.0, 0.22, 0.0]}
## What each piece of gear covers. A layer below that sits in a covered place is left out instead of poking through.
const COVERS := {
	"helmet": ["hair_top", "hair_hang", "hat", "face", "ears", "ear_gear", "collar", "beard"],
	"hat": ["hair_top", "hat"],
	"suit": ["neck", "collar", "chest", "arms", "shoulder", "waist", "coat", "legs", "chain"],
	"tank": ["back"], "chute": ["back"], "glider": ["back"], "jet": ["back"],
	"hood": ["hair_top", "hair_hang", "ears", "ear_gear"],
	"cap": ["hair_top"], "mask": ["beard"], "masked": ["hair_top", "hair_hang", "ears", "ear_gear", "beard"], "mantle": ["collar"],
	"goggles": [],
	"shawl": ["collar"],
	"scarf": ["collar"],
	"cape": [], "cloak": [], "backpack": ["hair_long"], "tech": ["hair_long"], "bow": ["collar"]}

static var WORN := RaiderFigure.COVERS.merged(BoneFigure.COVERS).merged(DeadFigure.COVERS) ## what creatures with a person's body wear, not items

var far := false ## the light version for people 40 blocks away and more: no small pieces, no soft edges
const FAR_MOST := 600 ## triangles of the light version, see _lighten()
var _parts := [] # of the light version: [first index, end, how much of it one sees]
var bevel := 0.0
var only_arm := false ## just the right arm, for the first-person view
var covered := {}
var zone := ""
var o := {} ## the Look
var d := {} ## measurements
var rest: Array = [] ## bone positions, whole body space
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _t := PackedFloat32Array()
var _u := PackedVector2Array()
var _c := PackedColorArray()
var _e := PackedFloat32Array() ## where on its face a corner is and how big half the face is, for the soft edges
var _b := PackedInt32Array()
var _w := PackedFloat32Array()
var _i := PackedInt32Array()
var _seed := 0
var _odd := false

# ------------------------------------------------------------------ measurements
static func measure(look: Dictionary) -> Dictionary:
	var s: Dictionary = Look.SPECIES[look.species]
	# shoulders, waist, hips, depth, arm width, leg width
	var q: Array = [[7.4, 6.7, 6.9, 4.0, 3.1, 3.35], [6.6, 5.7, 6.1, 3.6, 2.7, 2.95], [6.7, 5.4, 7.1, 3.9, 2.75, 3.4], [8.5, 6.6, 6.9, 4.4, 3.5, 3.4], [8.5, 8.3, 8.1, 5.2, 3.65, 3.9]][look.body]
	if look.gender: q = [[6.5, 5.3, 6.9, 3.6, 2.6, 3.15], [6.0, 4.8, 6.2, 3.3, 2.4, 2.8], [6.7, 5.4, 7.6, 3.9, 2.75, 3.5], [7.1, 5.6, 6.9, 3.9, 2.95, 3.3], [7.5, 7.0, 8.0, 4.7, 3.2, 3.7]][look.body]
	var w: float = s.w
	var m := {"sh": q[0] * w * s.s, "wa": q[1] * w, "hp": q[2] * w, "td": q[3] * w, "aw": q[4] * w, "ad": q[4] * w * 1.1, "lw": q[5] * w, "ld": q[5] * w * 1.12, "head": 7.3 * s.head, "neck": 0.8 + s.neck, "th": 10.8, "al": 11.0 + s.leg * 0.4, "ll": 12.6 + s.leg}
	m.tall = 0.95 + 0.01 * look.height
	m.bust = [0.5, 0.4, 0.6, 0.45, 0.65][look.body] * w if look.gender else 0.0 ## how much further the chest comes forward
	m.shoulder = m.ll + m.th
	m.chin = m.shoulder + m.neck
	return m

func setup(look: Dictionary, gear := ["", "", ""], layers := true) -> Figure:
	o = look
	d = measure(look)
	var ax: float = d.sh / 2 + d.aw / 2 - 0.1
	var ay: float = d.shoulder - d.aw * 0.42
	var lx: float = d.hp / 4 + 0.08
	rest = [Vector3(0, d.ll, 0), Vector3(0, d.ll + d.th * 0.22, 0), Vector3(0, d.shoulder + d.neck * 0.5, 0),
		Vector3(ax, ay, 0), Vector3(ax, d.shoulder - d.al * ELBOW, 0), Vector3(-ax, ay, 0), Vector3(-ax, d.shoulder - d.al * ELBOW, 0),
		Vector3(lx, d.ll, 0), Vector3(lx, d.ll * (1 - ELBOW), 0), Vector3(-lx, d.ll, 0), Vector3(-lx, d.ll * (1 - ELBOW), 0),
		Vector3(0, d.shoulder - 0.3, d.td / 2 + 0.6), Vector3(0, d.shoulder - 8.5, d.td / 2 + 0.6),
		Vector3(d.hp / 4, d.ll + 1.6, -d.td / 2), Vector3(-d.hp / 4, d.ll + 1.6, -d.td / 2), Vector3(0, d.ll + 1.6, d.td / 2),
		Vector3(0, d.chin + d.head * 0.45, d.head * 0.42), Vector3(0, d.chin - 1.5, d.head * 0.6)]
	covered.clear()
	if layers:
		for z in COVERS.get({3: "", 4: "hood", 6: "cap", 11: "cap", 12: "cap", 15: "mask", 16: "mask", 17: "masked", 18: "cap", 19: "cap"}.get(int(o.head), ""), []): covered[z] = true
		for z in COVERS.get({1: "scarf", 2: "shawl", 7: "bow"}.get(int(o.neck), ""), []): covered[z] = true
		for z in COVERS.get({3: "backpack", 4: "tech", 7: "mantle"}.get(int(o.back), ""), []): covered[z] = true
	for i in 3:
		for z in COVERS.get(gear_kind(gear[i]), WORN.get(gear[i], [])): covered[z] = true
	if not covered.has("body") and not (far and RaiderFigure.COVERS.has(gear[1])): _body() # armour hides all of it
	if layers:
		_hair()
		_face_gear()
		_clothes()
		_accessories()
	_gear(gear)
	for id in gear:
		RaiderFigure.draw(self, id)
		BoneFigure.draw(self, id)
		DeadFigure.draw(self, id)
	if far: _lighten()
	return self

## Gear is universal: any wearable item becomes one of these shapes.
static func gear_kind(id: String) -> String:
	if id == "": return ""
	if WORN.has(id): return id
	var it: Dictionary = Data.item(id)
	if id.contains("hat"): return "hat"
	if it.has("gear"): return it.gear
	return {"helmet": "helmet", "suit": "suit", "tank": "tank"}.get(it.get("icon", ""), "")

# ------------------------------------------------------------------ the mesh
func mesh() -> ArrayMesh: return make(arrays(), not only_arm)

## Everything slow, safe to do in another thread.
func arrays() -> Array:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	a[Mesh.ARRAY_TANGENT] = _t
	a[Mesh.ARRAY_TEX_UV] = _u
	a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_CUSTOM0] = _e
	a[Mesh.ARRAY_INDEX] = _i
	if not only_arm:
		a[Mesh.ARRAY_BONES] = _b
		a[Mesh.ARRAY_WEIGHTS] = _w
	return a

static func make(a: Array, whole := true) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	if whole: m.custom_aabb = AABB(Vector3(-1.4, -0.8, -1.4), Vector3(2.8, 3.6, 2.8))
	return m

func _vert(p: Vector3, n: Vector3, t: Vector3, uv: Vector2, c: Color, r: Array, ex := 0.0, ey := 0.0, hx := 99.0, hy := 99.0) -> int:
	_e.append(ex); _e.append(ey); _e.append(hx); _e.append(hy)
	_v.append((p - rest[ARM_R] if only_arm else p) * S)
	_n.append(n)
	_t.append(t.x); _t.append(t.y); _t.append(t.z); _t.append(1.0)
	_u.append(uv / 128.0)
	_c.append(c)
	_b.append(r[5]); _b.append(r[6]); _b.append(0); _b.append(0)
	_w.append(1.0 - r[7]); _w.append(r[7]); _w.append(0.0); _w.append(0.0)
	return _v.size() - 1

func _quad(a: int, b: int, c: int, e: int) -> void:
	_i.append(a); _i.append(b); _i.append(c); _i.append(a); _i.append(c); _i.append(e)

## rings, top to bottom: [y, half width, half depth, centre x, centre z, bone, second bone, share of the second bone]
## faces: front, left, back, right, top, bottom as picture rectangles in units
func tube(rings: Array, faces: Array, col: Color, xf := Transform3D.IDENTITY, bev := -1.0) -> void:
	if zone != "" and covered.has(zone): return
	if only_arm and rings[0][5] != ARM_R and rings[0][5] != FORE_R: return
	var last := rings.size() - 1
	var first := _i.size()
	if far and zone != "":
		var s := [rings[0][1] * 2.0, rings[0][2] * 2.0, absf(rings[0][0] - rings[last][0])]
		s.sort()
		if s[1] < 1.9 or s[0] * s[1] * s[2] < 5.0: return
		if last > 1 and rings[0][5] == rings[last][5] and rings[0][6] == rings[last][6]:
			rings = [rings[0], rings[last]]
			last = 1
	var flat := bev == 0.0
	var b := maxf(bevel, bev if bev > 0.9 and not far else 0.0)
	for r in rings: b = minf(b, minf(r[1], r[2]) * 0.45)
	b = minf(b, absf(rings[0][0] - rings[last][0]) * 0.3)
	var soft := b > 0.02
	if not soft: b = 0.0
	var edge := Color(col, 1.0)
	col.a = 0.0
	var span: float = maxf(0.001, rings[0][0] - rings[last][0])
	var pts := [] # [ring][side] -> [start, end]
	for k in rings.size():
		var r: Array = rings[k]
		var y: float = r[0] - (b if k == 0 else 0.0) + (b if k == last else 0.0)
		var hx: float = r[1]; var hz: float = r[2]; var cx: float = r[3]; var cz: float = r[4]
		pts.append([[Vector3(cx + hx - b, y, cz - hz), Vector3(cx - hx + b, y, cz - hz)], [Vector3(cx - hx, y, cz - hz + b), Vector3(cx - hx, y, cz + hz - b)],
			[Vector3(cx - hx + b, y, cz + hz), Vector3(cx + hx - b, y, cz + hz)], [Vector3(cx + hx, y, cz + hz - b), Vector3(cx + hx, y, cz - hz + b)]])
	var ns := []
	var ts := []
	for j in 4:
		var t: Vector3 = (pts[0][j][1] - pts[0][j][0]).normalized()
		ts.append((xf.basis * t).normalized())
		ns.append((xf.basis * t.cross(pts[last][j][0] - pts[0][j][0])).normalized() * -1.0)
	for j in 4: if ns[j].dot(xf.basis * [Vector3.FORWARD, Vector3.LEFT, Vector3.BACK, Vector3.RIGHT][j]) < 0: ns[j] = -ns[j]
	var up := xf.basis.y.normalized()
	for j in 4:
		var f: Rect2 = faces[j]
		var next := (j + 1) % 4
		var pa := 0
		var pc := 0
		for k in rings.size():
			var v: float = f.position.y + f.size.y * clampf((rings[0][0] - rings[k][0]) / span, 0.01, 0.99)
			var hw: float = 99.0 if flat or soft else rings[k][1 if j % 2 == 0 else 2]
			var hh: float = 99.0 if flat or soft else span * 0.5
			var ey: float = 0.0 if flat or soft else rings[k][0] - rings[last][0] - hh
			var a := _vert(xf * pts[k][j][0], ns[j], ts[j], Vector2(f.position.x + 0.05, v), col, rings[k], -hw if hw < 99 else 0.0, ey, hw, hh)
			_vert(xf * pts[k][j][1], ns[j], ts[j], Vector2(f.end.x - 0.05, v), col, rings[k], hw if hw < 99 else 0.0, ey, hw, hh)
			if k > 0: _quad(pa, pa + 1, a + 1, a)
			pa = a
		if soft:
			for k in rings.size():
				var v: float = f.position.y + f.size.y * clampf((rings[0][0] - rings[k][0]) / span, 0.01, 0.99)
				var uv := Vector2(f.end.x - 0.1, v)
				var a := _vert(xf * pts[k][j][1], ns[j], ts[j], uv, edge, rings[k])
				_vert(xf * pts[k][next][0], ns[next], ts[next], uv, edge, rings[k])
				if k > 0: _quad(pc, pc + 1, a + 1, a)
				pc = a
	for e in 2: # caps
		var k := 0 if e == 0 else last
		var r: Array = rings[k]
		var y: float = r[0]
		var hx: float = r[1] - b; var hz: float = r[2] - b; var cx: float = r[3]; var cz: float = r[4]
		var q := [xf * Vector3(cx + hx, y, cz - hz), xf * Vector3(cx - hx, y, cz - hz), xf * Vector3(cx - hx, y, cz + hz), xf * Vector3(cx + hx, y, cz + hz)]
		var nn := up if e == 0 else -up
		var f: Rect2 = faces[4 + e]
		var x0 := f.position.x + 0.05; var x1 := f.end.x - 0.05; var y0 := f.position.y + 0.05; var y1 := f.end.y - 0.05
		var i0: int
		var ew := 0.0 if flat or soft else hx
		var ed := 0.0 if flat or soft else hz
		var mw := 99.0 if flat or soft else hx
		var md := 99.0 if flat or soft else hz
		if e == 0:
			i0 = _vert(q[3], nn, ts[0], Vector2(x0, y0), col, r, -ew, ed, mw, md); _vert(q[2], nn, ts[0], Vector2(x1, y0), col, r, ew, ed, mw, md); _vert(q[1], nn, ts[0], Vector2(x1, y1), col, r, ew, -ed, mw, md); _vert(q[0], nn, ts[0], Vector2(x0, y1), col, r, -ew, -ed, mw, md)
		else:
			i0 = _vert(q[0], nn, ts[0], Vector2(x0, y0), col, r, -ew, ed, mw, md); _vert(q[1], nn, ts[0], Vector2(x1, y0), col, r, ew, ed, mw, md); _vert(q[2], nn, ts[0], Vector2(x1, y1), col, r, ew, -ed, mw, md); _vert(q[3], nn, ts[0], Vector2(x0, y1), col, r, -ew, -ed, mw, md)
		_quad(i0, i0 + 1, i0 + 2, i0 + 3)
		if not soft: continue
		for j in 4:
			var next := (j + 1) % 4
			var g: Rect2 = faces[j]
			var v := g.position.y + (0.1 if e == 0 else g.size.y - 0.1)
			var ua := Vector2(g.position.x + 0.1, v)
			var ub := Vector2(g.end.x - 0.1, v)
			var i: int
			if e == 0:
				i = _vert(q[j], nn, ts[j], ua, edge, r); _vert(q[next], nn, ts[j], ub, edge, r); _vert(xf * pts[k][j][1], ns[j], ts[j], ub, edge, r); _vert(xf * pts[k][j][0], ns[j], ts[j], ua, edge, r)
			else:
				i = _vert(xf * pts[k][j][0], ns[j], ts[j], ua, edge, r); _vert(xf * pts[k][j][1], ns[j], ts[j], ub, edge, r); _vert(q[next], nn, ts[j], ub, edge, r); _vert(q[j], nn, ts[j], ua, edge, r)
			_quad(i, i + 1, i + 2, i + 3)
			var c0 := _vert(q[next], nn, ts[j], ub, edge, r)
			var c1 := _vert(xf * pts[k][next][0], ns[next], ts[next], ub, edge, r)
			_vert(xf * pts[k][j][1], ns[j], ts[j], ub, edge, r)
			if e == 0: _i.append(c0); _i.append(c1); _i.append(c1 + 1)
			else: _i.append(c0); _i.append(c1 + 1); _i.append(c1)
	if far:
		var s := [rings[0][1] * 2.0, rings[0][2] * 2.0, span]
		s.sort()
		_parts.append([first, _i.size(), s[1] * s[2] * (20.0 if col.b > 0.5 else 1.0)]) # what glows is seen from afar

## The light version keeps its biggest pieces, as many as fit.
func _lighten() -> void:
	if _i.size() <= FAR_MOST * 3: return
	_parts.sort_custom(func(a, b): return a[2] > b[2])
	var out := PackedInt32Array()
	for q in _parts: if out.size() + q[1] - q[0] <= FAR_MOST * 3: out.append_array(_i.slice(q[0], q[1]))
	_i = out

static func shine(patch: String) -> Color:
	var s: Array = SHINE.get(patch, [0.0, 0.12, 0.0])
	return Color(s[0], s[1], s[2], 0)

## Picture rectangles for a shape of this size, taken from different spots of a colour patch.
func _spots(patch: String, w: float, h: float, z: float) -> Array:
	var p: Rect2 = SkinArt.PATCH[patch]
	var out := []
	for s in [Vector2(w, h), Vector2(z, h), Vector2(w, h), Vector2(z, h), Vector2(w, z), Vector2(w, z)]:
		_seed += 1
		var q: Vector2 = s.min(p.size)
		var r: Vector2 = Vector2(Tex.h(_seed, 3, 41), Tex.h(_seed, 8, 42)) * (p.size - q)
		out.append(Rect2(p.position + r.snapped(Vector2(0.5, 0.5)).min(p.size - q) + Vector2(64, 64), q))
	return out

## A box: centre, size, colour patch, bone, turn, and how much wider or narrower the bottom is.
func box(p: Vector3, s: Vector3, patch: String, bone: int, turn := Vector3.ZERO, low := 1.0, bev := -1.0) -> void:
	var h := s * 0.5
	tube([[h.y, h.x, h.z, 0.0, 0.0, bone, bone, 0.0], [-h.y, h.x * low, h.z * low, 0.0, 0.0, bone, bone, 0.0]], _spots(patch, s.x, s.y, s.z), shine(patch), Transform3D(Basis.from_euler(turn), p), bev)

## A flat picture on the front of something: a whole patch shown on one thin plate.
func plate(p: Vector3, s: Vector3, patch: String, bone: int, turn := Vector3.ZERO) -> void:
	var f := _spots(patch, s.x, s.y, s.z)
	f[0] = Rect2(SkinArt.PATCH[patch].position + Vector2(64, 64), SkinArt.PATCH[patch].size)
	var h := s * 0.5
	tube([[h.y, h.x, h.z, 0.0, 0.0, bone, bone, 0.0], [-h.y, h.x, h.z, 0.0, 0.0, bone, bone, 0.0]], f, shine(patch), Transform3D(Basis.from_euler(turn), p), 0.12)

## A chain of boxes along points, for locks of hair and straps. bones: one per segment.
func strand(pts: Array, w0: float, w1: float, thick: float, patch: String, bones: Array, side := Vector3.RIGHT, tip := "") -> void:
	if far and pts.size() > 3:
		var m := pts.size() / 2
		pts = [pts[0], pts[m], pts[-1]]
		bones = [bones[0], bones[mini(m, bones.size() - 1)]]
	var n := pts.size() - 1
	for i in n:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var y := (a - b).normalized()
		var z := side.cross(y).normalized()
		var x := y.cross(z).normalized()
		var h := (a - b).length() * 0.5 + 0.16
		var wa := lerpf(w0, w1, float(i) / n) * 0.5
		var wb := lerpf(w0, w1, float(i + 1) / n) * 0.5
		var k := thick / w0
		var bone: int = bones[mini(i, bones.size() - 1)]
		var use := tip if tip != "" and i == n - 1 else patch
		tube([[h, wa, wa * k, 0.0, 0.0, bone, bone, 0.0], [-h, wb, wb * k, 0.0, 0.0, bone, bone, 0.0]], _spots(use, wa * 2, h * 2, wa * k * 2), shine(use), Transform3D(Basis(x, y, z), (a + b) * 0.5), 0.28)

## A ring around an arm or a leg from share t0 to t1 of its length, bending where the limb bends. grow is its thickness.
func sleeve(bone: int, t0: float, t1: float, grow: float, patch: String, wide0 := 0.0, wide1 := 0.0, faces := []) -> void:
	var arm := bone in [ARM_R, ARM_L]
	var top: float = d.shoulder if arm else d.ll
	var l: float = d.al if arm else d.ll
	var hx: float = (d.aw if arm else d.lw) * 0.5 + grow
	var hz: float = (d.ad if arm else d.ld) * 0.5 + grow
	var x: float = rest[bone].x
	if not arm: # trousers and boots grow outwards, so the legs stay two legs
		hx -= grow * 0.45
		x += signf(x) * grow * 0.45
	var rings := []
	var at := [t0]
	for t in [ELBOW - 0.07, ELBOW, ELBOW + 0.07]: if t > t0 + 0.02 and t < t1 - 0.02: at.append(t)
	at.append(t1)
	for t in at:
		var k: float = 0.0 if t < ELBOW - 0.03 else (1.0 if t > ELBOW + 0.03 else 0.5)
		var e: float = lerpf(wide0, wide1, (t - t0) / (t1 - t0))
		rings.append([top - l * t, hx + e, hz + e, x, 0.0, bone, bone + 1, k])
	tube(rings, faces if not faces.is_empty() else _spots(patch, hx * 2, l * (t1 - t0), hz * 2), shine(patch) if patch else Color(0, 0, 0, 0))
func sleeves(t0: float, t1: float, grow: float, patch: String, wide0 := 0.0, wide1 := 0.0) -> void: for b in [ARM_R, ARM_L]: sleeve(b, t0, t1, grow, patch, wide0, wide1)
func legs(t0: float, t1: float, grow: float, patch: String, wide0 := 0.0, wide1 := 0.0) -> void: for b in [LEG_R, LEG_L]: sleeve(b, t0, t1, grow, patch, wide0, wide1)

## Half width of the torso at a height measured up from the hips, 0 to 1.
func girth(k: float) -> float: return lerpf(d.hp, d.wa, k / 0.38) * 0.5 if k < 0.38 else lerpf(d.wa, d.sh, minf(1.0, (k - 0.38) / 0.45)) * 0.5
func ty(k: float) -> float: return d.ll + d.th * k

## A ring around the torso between two heights.
func shell(k0: float, k1: float, grow: float, patch: String, wide0 := 0.0, wide1 := 0.0, faces := []) -> void:
	var rings := []
	var at := [k1]
	for k in ([0.83, 0.64, 0.46, 0.38, 0.2] if d.bust > 0 and not far else [0.83, 0.38, 0.2]): if k < k1 - 0.04 and k > k0 + 0.04: at.append(k)
	at.append(k0)
	for k in at:
		var e: float = grow + lerpf(wide0, wide1, (k - k0) / maxf(0.01, k1 - k0))
		var dz: float = d.td * 0.5 * (1.0 if k > 0.3 else 0.97)
		var b: float = d.bust * {0.83: 0.55, 0.64: 1.0}.get(k, 0.0) * 0.5
		rings.append([ty(k), girth(k) + e, dz + e + b, 0.0, -b, TORSO, HIPS, 0.0 if k > 0.3 else (0.5 if k > 0.15 else 1.0)])
	tube(rings, faces if not faces.is_empty() else _spots(patch, d.sh, d.th * (k1 - k0), d.td), shine(patch) if patch else Color(0, 0, 0, 0))

func _sides(part: String) -> Array: return ["front", "left", "back", "right", "top", "bottom"].map(func(s): return SkinArt.side(part, s))

# ------------------------------------------------------------------ body
func _body() -> void:
	zone = ""
	bevel = 0.0
	shell(0.0, 1.0, 0.0, "", 0.0, 0.0, _sides("torso"))
	for q in [[ARM_R, "arm_r"], [ARM_L, "arm_l"], [LEG_R, "leg_r"], [LEG_L, "leg_l"]]: sleeve(q[0], 0.0, 1.0, 0.0, "", 0.0, 0.0, _sides(q[1]))
	var h: float = d.head * 0.5
	var neck := []
	for i in 6: neck.append(Rect2(18, 2, 4, 1))
	tube([[d.chin + 0.6, h * 0.5, h * 0.5, 0.0, 0.0, HEAD, HEAD, 0.0], [d.shoulder - 0.6, h * 0.54, h * 0.54, 0.0, 0.0, TORSO, TORSO, 0.0]], neck, Color(0, 0.2, 0, 0), Transform3D.IDENTITY, 0.0)
	bevel = 0.0 if far else 0.4
	tube([[d.chin + d.head, h, h, 0.0, 0.0, HEAD, HEAD, 0.0], [d.chin + d.head * 0.3, h, h, 0.0, 0.0, HEAD, HEAD, 0.0], [d.chin, h * 0.94, h * 0.95, 0.0, 0.0, HEAD, HEAD, 0.0]], _sides("head"), Color(0, 0, 0, 0))
	bevel = 0.0

# ------------------------------------------------------------------ hair, in a head that is 8 wide, 0 to 8 high
func _hp(p: Vector3) -> Vector3: return Vector3(0, d.chin, 0) + p * (d.head / 8.0)
func hb(p: Vector3, s: Vector3, patch := "hair", turn := Vector3.ZERO, bone := HEAD, low := 1.0, bev := -1.0) -> void: box(_hp(p), s * (d.head / 8.0), patch, bone, turn, low, bev)
func hs(pts: Array, w0: float, w1: float, thick: float, bones := [HEAD], side := Vector3.RIGHT, tip := "", patch := "hair") -> void:
	var k: float = d.head / 8.0 * (1.3 if far and w0 < 3.0 else 1.0)
	strand(pts.map(func(p): return _hp(p)), w0 * k, w1 * k, thick * k, patch, bones, side, tip)

func _cap(front: float, sides: float, back: float, t := 1.0) -> void:
	hb(Vector3(0, 7.95 + t * 0.45, 0.2), Vector3(8.2 + t, t + 0.1, 8.1 + t))
	for i in [-1, 1]: hb(Vector3(i * (4.0 + t * 0.42), (8.4 + sides) * 0.5, 1.15), Vector3(t, 8.4 - sides, 6.4 + t))
	hb(Vector3(0, (8.4 + back) * 0.5, 4.0 + t * 0.42), Vector3(8.2 + t, 8.4 - back, t))
	if front < 8: hb(Vector3(0, (8.5 + front) * 0.5, -3.8 - t * 0.3), Vector3(8.2 + t * 0.8, 8.5 - front, t * 0.8 + 0.4))

## Strands from the forehead over the top to the back, the look most styles in the art share.
func _swept(lean := 0.0, front := 7.0, back := 5.0, count := 5, puff := 0.0) -> void:
	for i in count:
		var x := (i - (count - 1) * 0.5) * (8.6 / count)
		var r := Tex.h(i, 5, 51)
		var up := 9.0 + puff + r * 0.55 - absf(x) * 0.13
		hs([Vector3(x + lean * 1.2, front + r * 0.8, -4.3), Vector3(x + lean * 0.6, 8.2, -4.0), Vector3(x + lean * 0.3, up, -2.7), Vector3(x, up + 0.3, 0.6), Vector3(x * 1.02, up - 0.7, 3.9), Vector3(x * 1.02, back + r, 4.9)], 8.9 / count, 8.7 / count, 1.2, [HEAD], Vector3.RIGHT, "tips" if i % 3 == 1 else "")

## One hanging lock from a root, pushed outwards first and then pulled down.
func _lock(root: Vector3, out: Vector3, length: float, w := 1.4, bead := false) -> void:
	if far: # fewer and wider, so the shape stays the same from a distance
		_odd = not _odd
		if _odd: return
		w *= 2.0
	var p := root
	var v := out.normalized()
	var pts := [p]
	var n := 4
	for i in n:
		p += v * length / n
		v = (v + Vector3(0, -0.76, 0)).normalized()
		pts.append(p)
	var side := out.cross(Vector3.UP)
	if side.length() < 0.1: side = Vector3.RIGHT
	hs(pts, w, w * 0.72, w * 0.9, [HEAD, HAIR, HAIR, HAIR2], side.normalized(), "tips")
	if bead: hb(pts[3], Vector3(w, 0.7, w) * 1.12, "gold", Vector3.ZERO, HAIR)

## Thin strands in front of the ears, for hair that is tied back. only: 1 the right, -1 the left, 0 both.
func _wisps(only := 0) -> void:
	for k in [-1, 1]: if only in [0, k]: hs([Vector3(3.9 * k, 7.9, -4.3), Vector3(4.6 * k, 5.4, -4.5), Vector3(4.5 * k, 1.8, -4.3)], 1.3, 0.8, 0.8, [HEAD], Vector3(1, 0.5 * k, 0.2), "tips")

## Hair with a parting in the middle that frames the face.
func _parted() -> void:
	_cap(9.0, 3.4, 1.0, 1.0)
	_swept(0.0, 8.7, 5.0, 4)
	for k in [-1, 1]: hs([Vector3(0.8 * k, 9.3, -3.6), Vector3(3.1 * k, 8.5, -4.8), Vector3(4.7 * k, 5.6, -4.6), Vector3(5.2 * k, 2.0, -4.0)], 2.4, 2.0, 1.1, [HEAD], Vector3(1, 0.5 * k, 0.2))

## A strand that swings out and in on its way down.
func _wave(root: Vector3, out: Vector3, length: float, w: float, odd: int, side: Vector3) -> void:
	var pts := []
	for i in 6: pts.append(root + Vector3(0, -length * i / 5.0, 0) + out * (0.45 + (0.55 if (i + odd) % 2 else -0.15)) + side * (0.35 if (i + odd) % 2 else -0.35))
	hs(pts, w, w * 0.75, w * 0.55, [HEAD, HEAD, HAIR, HAIR, HAIR2], side, "tips")

## Knots one under the other, tied at the end. bones: from the top to the bottom.
func _braid(a: Vector3, b: Vector3, count: int, w: float, bones: Array) -> void:
	for i in count:
		if far and i % 2: continue
		var t := float(i) / (count - 1)
		var s := w * (1.0 - 0.35 * t)
		hb(a.lerp(b, t), Vector3(s, absf(a.y - b.y) / count * (1.25 if not far else 2.4), s * 0.85), "tips" if i % 3 == 2 else "hair", Vector3(0, 0, 0.5 if i % 2 else -0.5), bones[mini(int(t * bones.size()), bones.size() - 1)], 0.75)
	var end := b + (b - a).normalized() * 1.3
	hb(end, Vector3(w * 0.75, 0.9, w * 0.75), "c3", Vector3.ZERO, bones[-1])
	hb(end + (b - a).normalized() * 1.2, Vector3(w * 0.7, 1.8, w * 0.7), "tips", Vector3.ZERO, bones[-1], 0.6)

func _hair() -> void:
	zone = "ears"
	if o.ears < 2:
		for i in [-1, 1]:
			if o.ears == 0: hb(Vector3(4.25 * i, 3.9, 0.4), Vector3(0.9, 2.1, 1.5), "skin")
			else:
				hb(Vector3(4.4 * i, 4.0, 0.5), Vector3(1.0, 2.2, 1.7), "skin", Vector3(0, 0.25 * i, 0))
				hs([Vector3(4.4 * i, 4.4, 0.8), Vector3(5.5 * i, 5.2, 1.7), Vector3(6.5 * i, 6.2, 2.7)], 1.7, 0.6, 0.6, [HEAD], Vector3(0, 0.8, -0.6), "", "skin")
	zone = "beard"
	if o.beard >= 2:
		hb(Vector3(0, 0.4, -4.1), Vector3(6.6, 2.2, 1.0))
		if o.beard == 3:
			for i in 3: hs([Vector3((i - 1) * 1.7, 0.2, -4.2), Vector3((i - 1) * 1.5, -2.0 - (i % 2) * 1.2, -4.0)], 1.7, 1.1, 1.1, [HEAD], Vector3.RIGHT, "tips")
	zone = "hair_top"
	var h := func(i: int, j: int) -> float: return Tex.h(i, j, 61)
	match int(o.hair):
		2:
			hb(Vector3(0, 8.2, 0.35), Vector3(8.6, 0.7, 8.1))
			for i in 3: hb(Vector3((i - 1) * 2.6, 8.55, 0.5), Vector3(2.3, 0.6, 7.2))
			for k in [-1, 1]: hb(Vector3(4.15 * k, 6.5, 1.2), Vector3(0.55, 3.8, 6.4))
			hb(Vector3(0, 5.9, 4.15), Vector3(8.7, 5.0, 0.55))
		3: # tousled blocks
			_cap(7.3, 4.8, 2.4, 0.9)
			for i in 5: for j in 5:
				if far and (i + j) % 2: continue
				var r: float = h.call(i, j)
				hb(Vector3((i - 2) * 1.9 + (r - 0.5) * 0.7, 8.75 + r * 0.95 - absf(i - 2) * 0.18, (j - 2) * 1.95 - 0.1), Vector3(2.0 + r * 0.6, 1.7, 2.1 + r * 0.4), "tips" if r > 0.86 else "hair", Vector3((r - 0.5) * 0.4, (h.call(j, i) - 0.5) * 0.6, (r - 0.5) * 0.3))
			for i in 5:
				var r: float = h.call(i, 9)
				hb(Vector3((i - 2) * 1.95, 7.35 - r * 0.5, -4.6), Vector3(1.9, 2.1 + r * 1.2, 1.2), "hair", Vector3(0.12, 0, (r - 0.5) * 0.3))
			for k in [-1, 1]: for j in 4:
				var r: float = h.call(j, 12 + k)
				hb(Vector3(4.8 * k, 6.5 - r * 0.9, -2.6 + j * 2.1), Vector3(1.3, 3.2 + (1.2 if j > 1 else 0.0), 2.0), "hair", Vector3((r - 0.5) * 0.3, 0, 0.06 * k))
			for i in 4: for j in 2:
				var r: float = h.call(i, 20 + j)
				hb(Vector3((i - 1.5) * 2.3, 6.4 - j * 2.7 - r * 0.5, 4.85 - j * 0.15), Vector3(2.2, 2.9, 1.4), "tips" if r > 0.85 else "hair", Vector3(-0.08, 0, (r - 0.5) * 0.25))
		4:
			_cap(7.2, 4.4, 2.6, 0.9)
			_swept(-1.1, 6.4, 5.4, 5)
			hs([Vector3(0.6, 9.4, -2.0), Vector3(-0.6, 8.9, -4.6), Vector3(-1.7, 5.9, -5.0)], 2.4, 1.7, 1.3)
		5:
			_cap(7.0, 4.0, 1.4, 1.0)
			_swept(0.4, 6.2, 5.2, 6)
			for k in [-1, 1]: for j in 4: hs([Vector3(4.7 * k, 7.6, -3.4 + j * 2.2), Vector3(5.1 * k, 4.4 - h.call(j, 3) * 1.6 - (0.0 if j < 1 else 1.4), -3.4 + j * 2.25)], 2.1, 1.3, 1.1, [HEAD], Vector3(0, 0, 1), "tips" if j % 2 else "")
			for i in 5: hs([Vector3((i - 2) * 1.9, 6.6, 4.9), Vector3((i - 2) * 1.95, 0.8 - h.call(i, 6) * 1.6, 5.1)], 2.0, 1.3, 1.2, [HEAD], Vector3.RIGHT, "")
		6:
			_cap(6.1, 4.0, 2.0, 1.1)
			hs([Vector3(0, 9.6, 2.4), Vector3(0, 9.6, -3.4), Vector3(0, 6.6, -5.0)], 2.2, 2.0, 1.0, [HEAD], Vector3.RIGHT, "tips")
			for k in [-1, 1]: hb(Vector3(2.7 * k, 9.1, -0.2), Vector3(2.9, 0.9, 8.2), "hair", Vector3(0, 0, -0.1 * k))
		7:
			_cap(6.2, 1.0, 0.3, 1.1)
			for k in [-1, 1]:
				hb(Vector3(4.6 * k, 3.2, -2.9), Vector3(1.15, 6.4, 1.9))
				hb(Vector3(4.7 * k, 0.9, 1.0), Vector3(1.4, 1.5, 6.6), "tips")
			hb(Vector3(0, 0.6, 4.8), Vector3(8.8, 1.6, 1.4), "tips")
		8:
			_cap(9.0, 4.0, 1.0, 1.0)
			for k in [-1, 1]:
				hs([Vector3(0.9 * k, 9.2, -3.6), Vector3(3.2 * k, 8.4, -4.7), Vector3(4.6 * k, 5.2, -4.4), Vector3(4.9 * k, 1.0, -4.0), Vector3(4.6 * k, -3.6, -3.9)], 2.3, 1.7, 1.1, [HEAD], Vector3(1, 0.5 * k, 0.2), "tips")
				for j in 3: hs([Vector3(4.7 * k, 7.8, -1.2 + j * 2.0), Vector3(5.0 * k, 3.0, -0.8 + j * 2.1), Vector3(4.8 * k, -1.8 - j, 0.4 + j * 2.0)], 2.1, 1.8, 1.0, [HEAD], Vector3(0, 0, 1), "")
			_swept(0.0, 8.7, 5.0, 4)
			zone = "hair_long"
			for i in 5: hs([Vector3((i - 2) * 1.9, 6.0, 4.9), Vector3((i - 2) * 2.0, 0.6, 5.3), Vector3((i - 2) * 2.0, -4.0, 5.4), Vector3((i - 2) * 1.9, -8.2 + absf(i - 2) * 0.9, 5.2)], 2.1, 1.7, 1.1, [HEAD, HAIR, HAIR2], Vector3.RIGHT, "tips")
		9:
			_cap(7.2, 5.0, 3.6, 0.8)
			_swept(0.0, 7.0, 6.4, 5)
			hb(Vector3(0, 7.2, 5.4), Vector3(2.4, 2.0, 1.6), "c3")
			zone = "hair_long"
			for i in 3: _lock(Vector3((i - 1) * 0.9, 7.4, 5.6), Vector3((i - 1) * 0.25, 0.35, 1), 11.0, 1.9)
		10:
			_cap(7.2, 4.8, 3.0, 0.8)
			_swept(0.2, 6.9, 6.0, 5)
			for q in [[0, 10.7, 1.6, 3.4, 2.4, 3.2, 0.2], [0.3, 11.9, 1.7, 2.3, 1.4, 2.2, 0.7], [-1.4, 10.9, 1.9, 1.5, 1.8, 2.0, -0.4], [1.5, 10.6, 1.3, 1.4, 1.7, 2.2, 0.5]]: hb(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), "hair", Vector3(0.1, q[6], 0.1))
			hb(Vector3(0, 9.7, 1.6), Vector3(2.4, 0.9, 2.4), "c3")
		11, 12, 13:
			_cap(8.0 if o.hair != 11 else 7.2, 5.2, 3.4, 0.8)
			_swept(0.0, 7.6 if o.hair != 11 else 6.7, 6.0, 5, 0.1)
			zone = "hair_hang"
			var long: float = {11: 5.2, 12: 11.5, 13: 10.0}[int(o.hair)]
			if o.hair == 13: # thrown back from the crown
				for i in 5: _lock(Vector3((i - 2) * 1.75, 8.7 - absf(i - 2) * 0.3, 2.8), Vector3((i - 2) * 0.22, 0.5, 1), long + h.call(i, 1) * 2.0, 1.75, i == 1)
				for i in 4: _lock(Vector3((i - 1.5) * 2.2, 6.4, 4.2), Vector3((i - 1.5) * 0.25, 0.1, 1), long * 0.85 + h.call(i, 2), 1.6)
				for k in [-1, 1]: for j in 2: _lock(Vector3(4.3 * k, 6.9 - j * 1.6, 1.4 + j * 1.4), Vector3(0.75 * k, 0.25, 0.9), long * 0.75, 1.5, j == 0 and k == 1)
			else:
				for i in 5: _lock(Vector3((i - 2) * 1.9, 7.4, 4.4), Vector3((i - 2) * 0.12, -0.2, 0.55), long + h.call(i, 1) * 1.6, 1.7, i == 3)
				for k in [-1, 1]: for j in 4: _lock(Vector3(4.5 * k, 7.9 - j * 0.3, -1.6 + j * 1.75), Vector3(0.6 * k, -0.2, 0.3 + j * 0.1), long * (0.72 + 0.09 * j), 1.55, j == 1)
				for i in 4: _lock(Vector3((i - 1.5) * 2.1, 5.6, 4.5), Vector3((i - 1.5) * 0.1, -0.5, 0.45), long * 0.85, 1.6)
		14:
			_cap(7.0, 4.4, 2.0, 0.9)
			_swept(0.0, 7.4, 5.0, 4)
			zone = "hair_hang"
			for k in [-1, 1]:
				for j in 6: hb(Vector3((4.9 - j * 0.12) * k, 4.8 - j * 1.55, -1.6 - j * 0.42), Vector3(1.9 - (j % 2) * 0.4 - j * 0.08, 1.7, 1.9 - (j % 2) * 0.4 - j * 0.08), "hair", Vector3(0, 0.785, 0))
				hb(Vector3(4.2 * k, -4.6, -4.2), Vector3(1.3, 0.8, 1.3), "gold")
				hb(Vector3(4.2 * k, -5.6, -4.2), Vector3(1.2, 1.5, 1.2), "tips", Vector3.ZERO, HEAD, 0.6)
		15:
			for i in 7:
				var a := -0.75 + i * 0.42
				hb(Vector3(0, 7.4 + cos(a) * 2.2, -0.4 + sin(a) * 5.0 + 0.3), Vector3(1.9, 3.6 + sin(i * 0.52) * 1.5, 2.1), "tips" if i % 2 else "hair", Vector3(a * 0.9, 0, 0), HEAD, 1.0)
		16: # pixie: short and close, a long fringe to one side
			_cap(7.6, 4.6, 1.6, 0.7)
			_swept(-0.9, 6.9, 4.2, 5)
			for q in [[2.6, 5.6, 0.35], [0.6, 5.9, 0.3], [-1.6, 6.3, 0.2]]: hb(Vector3(q[0], q[1] + 1.2, -4.75), Vector3(2.4, 3.0, 0.9), "tips" if q[0] > 2 else "hair", Vector3(0.08, 0, q[2]))
			for k in [-1, 1]: hs([Vector3(4.6 * k, 6.4, -3.2), Vector3(4.75 * k, 4.2, -3.4), Vector3(4.3 * k, 2.2, -3.7)], 1.5, 0.8, 0.8, [HEAD], Vector3(0, 0, 1), "tips")
			for i in 4: hs([Vector3((i - 1.5) * 2.0, 5.2, 4.7), Vector3((i - 1.5) * 1.7, 1.2, 4.7)], 2.0, 1.2, 0.9, [HEAD], Vector3.RIGHT, "tips" if i % 2 else "")
		17: # high ponytail
			_cap(7.4, 4.6, 2.4, 0.8)
			_swept(0.0, 7.2, 6.6, 5)
			_wisps()
			hb(Vector3(0, 9.4, 4.0), Vector3(2.8, 2.2, 2.2), "c3", Vector3(-0.6, 0, 0))
			zone = "hair_long"
			for i in 3: hs([Vector3((i - 1) * 1.0, 9.8, 4.6), Vector3((i - 1) * 1.7, 9.8, 7.0), Vector3((i - 1) * 1.9, 6.4, 8.4), Vector3((i - 1) * 1.8, 1.4, 8.0), Vector3((i - 1) * 1.2, -3.8 + absf(i - 1), 7.0)], 2.2, 1.6, 1.8, [HEAD, HEAD, HAIR, HAIR2], Vector3.RIGHT, "tips")
		18: # one thick braid over the shoulder
			_cap(7.4, 2.2, 0.8, 0.9)
			_swept(0.8, 7.0, 3.6, 5)
			_wisps(-1)
			zone = "hair_hang"
			hs([Vector3(-2.0, 2.4, 4.9), Vector3(2.4, 1.2, 4.9), Vector3(4.9, 0.2, 2.6), Vector3(5.0, -0.2, -1.4), Vector3(4.2, -0.9, -4.3)], 2.5, 2.3, 2.0, [HEAD])
			_braid(Vector3(3.9, -2.0, -4.4), Vector3(3.5, -9.6, -4.5), 6, 2.5, [TORSO])
		19: # twin tails
			_cap(7.2, 4.2, 2.0, 0.9)
			_swept(0.0, 6.6, 4.6, 5)
			_wisps()
			for k in [-1, 1]:
				zone = "hair_top"
				hb(Vector3(4.9 * k, 7.4, 1.4), Vector3(1.4, 2.0, 2.0), "c3", Vector3(0, 0, 0.3 * k))
				zone = "hair_hang"
				for j in 2: hs([Vector3(5.2 * k, 7.6, 0.8 + j * 1.3), Vector3(7.2 * k, 6.6, 1.0 + j * 1.5), Vector3(7.6 * k, 2.2, 1.0 + j * 1.6), Vector3(6.8 * k, -4.2 - j, 1.2 + j * 1.3)], 2.0, 1.5, 1.9, [HEAD, HAIR, HAIR2], Vector3(0, 0, 1), "tips")
		20: # a bun low at the back
			_cap(7.4, 3.6, 1.6, 0.8)
			_swept(0.6, 7.2, 4.0, 5)
			_wisps()
			zone = "hair_hang"
			hb(Vector3(0, 3.6, 6.0), Vector3(4.6, 4.2, 3.0), "hair", Vector3.ZERO, HEAD, 1.0, 1.0)
			hb(Vector3(0, 3.6, 6.7), Vector3(2.8, 2.6, 2.6), "tips", Vector3(0, 0, 0.785), HEAD, 1.0, 0.6)
			hb(Vector3(0, 3.6, 5.0), Vector3(5.0, 1.0, 1.4), "c3")
		21: # two buns on top
			_cap(6.4, 4.2, 2.0, 1.0)
			_swept(0.0, 6.4, 4.4, 5)
			_wisps()
			for k in [-1, 1]:
				hb(Vector3(3.5 * k, 10.7, 1.2), Vector3(3.5, 3.3, 3.5), "hair", Vector3(0.1, 0.3 * k, -0.25 * k), HEAD, 1.0, 1.0)
				hb(Vector3(3.7 * k, 12.0, 1.2), Vector3(1.9, 1.1, 1.9), "tips", Vector3(0.1, 0.7, -0.25 * k), HEAD, 1.0, 0.4)
				hb(Vector3(3.2 * k, 9.5, 1.2), Vector3(3.0, 0.8, 3.0), "c3", Vector3(0.1, 0.3 * k, -0.25 * k))
		22: # long waves
			_parted()
			zone = "hair_long"
			for i in 5: _wave(Vector3((i - 2) * 1.95, 6.4, 4.8), Vector3(0, 0, 1), 13.6 - absf(i - 2) * 1.0, 2.3, i % 2, Vector3.RIGHT)
			zone = "hair_hang"
			for k in [-1, 1]: for j in 3: _wave(Vector3(4.7 * k, 7.4, -2.8 + j * 2.4), Vector3(k, 0, 0), 9.4 + j * 1.6, 2.4, j % 2, Vector3(0, 0, 1))
		23: # half up: tied at the crown, the rest falls straight
			_cap(7.4, 3.2, 1.0, 0.8)
			_swept(0.0, 7.2, 6.8, 5)
			_wisps()
			hb(Vector3(0, 8.0, 5.2), Vector3(3.0, 1.8, 1.6), "gold")
			zone = "hair_long"
			for i in 5: hs([Vector3((i - 2) * 1.95, 5.8, 4.8), Vector3((i - 2) * 2.0, 0.4, 5.2), Vector3((i - 2) * 2.0, -4.6, 5.3), Vector3((i - 2) * 1.9, -9.6 + absf(i - 2) * 0.8, 5.0)], 2.2, 1.8, 1.1, [HEAD, HAIR, HAIR2], Vector3.RIGHT, "tips")
			for i in 2: _lock(Vector3((i - 0.5) * 1.5, 8.0, 5.6), Vector3((i - 0.5) * 0.3, 0.2, 1), 9.0, 1.9)
			zone = "hair_hang"
			for k in [-1, 1]: for j in 2: hs([Vector3(4.6 * k, 5.6, 0.8 + j * 2.0), Vector3(4.9 * k, 0.6, 1.0 + j * 2.0), Vector3(4.7 * k, -4.4, 1.6 + j * 1.8)], 2.1, 1.7, 0.9, [HEAD, HAIR], Vector3(0, 0, 1), "tips")
		24: # one long braid down the back
			_cap(7.4, 4.2, 1.8, 0.9)
			_swept(0.0, 7.2, 4.4, 5)
			_wisps()
			zone = "hair_long"
			hb(Vector3(0, 4.4, 5.3), Vector3(4.4, 3.4, 2.0), "hair", Vector3.ZERO, HEAD, 0.7)
			_braid(Vector3(0, 2.0, 5.9), Vector3(0, -11.6, 6.0), 8, 2.9, [HEAD, HAIR, HAIR2])
		25: # a round head of curls
			_cap(7.4, 2.0, 0.6, 1.0)
			for j in 5: for i in 5: # rows from the forehead to the back
				if far and (i + j) % 2: continue
				var r: float = h.call(i, j)
				var x := (i - 2) * 2.15 + (0.5 if j % 2 else -0.5)
				hb(Vector3(x, 9.7 - absf(x) * absf(x) * 0.075 + r * 0.5 - (0.9 if j in [0, 4] else 0.0), -4.0 + j * 2.2), Vector3.ONE * (2.5 + r * 0.5), "tips" if r > 0.75 else "hair", Vector3((r - 0.5) * 0.5, r * 0.5, (r - 0.5) * 0.5), HEAD, 1.0, 0.7)
			zone = "hair_hang"
			for k in [-1, 1]: for y in 4: for j in 4 if y < 3 else 3:
				if far and (y + j) % 2: continue
				var r: float = h.call(j + y * 5, 40 + k)
				hb(Vector3((5.0 + r * 0.5 + (0.5 if y in [1, 2] else 0.0)) * k, 7.3 - y * 2.25, -3.0 + j * 2.3 + (0.9 if y % 2 else 0.0)), Vector3.ONE * (2.4 + r * 0.5), "tips" if r > 0.75 else "hair", Vector3((r - 0.5) * 0.5, r * 0.5, (r - 0.5) * 0.4), HEAD, 1.0, 0.7)
			for y in 4: for i in 4:
				if far and (y + i) % 2: continue
				var r: float = h.call(i + y * 5, 47)
				hb(Vector3((i - 1.5) * 2.3 + (0.5 if y % 2 else -0.5), 7.3 - y * 2.25, 5.3 + r * 0.5 + (0.4 if y in [1, 2] else 0.0)), Vector3.ONE * (2.5 + r * 0.5), "tips" if r > 0.75 else "hair", Vector3((r - 0.5) * 0.5, r * 0.5, (r - 0.5) * 0.4), HEAD, 1.0, 0.7)
	zone = ""

func _face_gear() -> void:
	zone = "ear_gear"
	match int(o.ear_gear):
		1:
			hb(Vector3(4.9, 4.2, 0.3), Vector3(1.3, 3.2, 2.6), "metal")
			hb(Vector3(5.6, 4.2, 0.3), Vector3(0.3, 1.5, 1.2), "blue", Vector3.ZERO, HEAD, 1.0, 0.1)
			hb(Vector3(4.9, 6.6, 1.2), Vector3(0.5, 2.6, 0.5), "grey")
		2: for k in [-1, 1]: hb(Vector3(4.75 * k, 4.8, 0.5), Vector3(0.9, 1.0, 1.9), "gold")
		3: for k in [-1, 1]:
			hb(Vector3(4.75 * k, 2.7, 0.3), Vector3(0.5, 0.9, 0.5), "gold")
			hb(Vector3(4.8 * k, 1.9, 0.3), Vector3(0.7, 0.9, 0.7), "c3")
		4: for k in [-1, 1]: # hoops
			for q in [[0, 2.9, 1.5, 0.35], [0, 0.9, 1.5, 0.35], [-0.75, 1.9, 0.35, 2.0], [0.75, 1.9, 0.35, 2.0]]: hb(Vector3(4.85 * k, q[1], 0.3 + q[0]), Vector3(0.35, q[3], q[2]), "gold", Vector3.ZERO, HEAD, 1.0, 0.0)
		5: for k in [-1, 1]:
			hb(Vector3(4.8 * k, 2.8, 0.3), Vector3(0.4, 0.8, 0.4), "gold")
			hb(Vector3(4.8 * k, 1.6, 0.3), Vector3(0.3, 1.8, 0.3), "gold")
			hb(Vector3(4.8 * k, 0.2, 0.3), Vector3(0.8, 1.3, 0.8), "white", Vector3(0, 0.785, 0), HEAD, 1.0, 0.3)
		6: for k in [-1, 1]:
			hb(Vector3(4.8 * k, 2.7, 0.3), Vector3(0.5, 0.6, 0.6), "metal")
			hb(Vector3(4.85 * k, 1.6, 0.3), Vector3(0.6, 1.7, 0.7), "blue", Vector3(0.785, 0, 0), HEAD, 1.0, 0.1)
	zone = "face"
	match int(o.head):
		1, 2:
			var y := 4.4 if o.head == 1 else 7.3
			var z := -4.45 if o.head == 1 else -5.3
			for k in [-1, 1]:
				hb(Vector3(2.05 * k, y, z), Vector3(3.4, 2.7, 1.1), "grey", Vector3(0, 0.08 * k, 0))
				hb(Vector3(2.05 * k, y, z - 0.55), Vector3(2.2, 1.6, 0.3), "blue", Vector3(0, 0.08 * k, 0), HEAD, 1.0, 0.15)
				hb(Vector3(4.35 * k, y, -0.3), Vector3(0.5, 1.1, 9.0 if o.head == 1 else 9.8), "leather")
			hb(Vector3(0, y, z), Vector3(1.0, 1.0, 0.8), "metal")
			hb(Vector3(0, y, 4.4 if o.head == 1 else 5.2), Vector3(8.6, 1.1, 0.5), "leather")
		3:
			hb(Vector3(0, 4.6, -4.5), Vector3(8.6, 1.9, 0.7), "blue")
			for k in [-1, 1]: hb(Vector3(4.4 * k, 4.6, -1.8), Vector3(0.7, 1.2, 5.6), "metal")
		5:
			for q in [[0, -4.35, 8.8, 0.6], [0, 4.35, 8.8, 0.6]]: hb(Vector3(q[0], 6.5, q[1]), Vector3(q[2], 1.3, q[3]), "c3")
			for k in [-1, 1]: hb(Vector3(4.35 * k, 6.5, 0), Vector3(0.6, 1.3, 9.0), "c3")
		9, 10: # glasses, dark or clear
			for k in [-1, 1]:
				if o.head == 10: hb(Vector3(2.1 * k, 4.0, -4.6), Vector3(3.2, 2.1, 0.4), "glass", Vector3.ZERO, HEAD, 1.0, 0.1)
				else: for q in [[0, 1.2, 3.4, 0.45], [0, -1.2, 3.4, 0.45], [-1.5, 0, 0.45, 2.0], [1.5, 0, 0.45, 2.0]]: hb(Vector3(2.1 * k + q[0], 4.0 + q[1], -4.6), Vector3(q[2], q[3], 0.45), "hat", Vector3.ZERO, HEAD, 1.0, 0.0)
				if o.head == 10: hb(Vector3(2.1 * k, 5.15, -4.65), Vector3(3.6, 0.5, 0.5), "hat", Vector3.ZERO, HEAD, 1.0, 0.0)
				hb(Vector3(4.35 * k, 4.7, -1.9), Vector3(0.35, 0.5, 5.4), "hat", Vector3.ZERO, HEAD, 1.0, 0.0)
			hb(Vector3(0, 4.4, -4.65), Vector3(1.0, 0.45, 0.4), "hat", Vector3.ZERO, HEAD, 1.0, 0.0)
		15: # carved out of bone
			hb(Vector3(0, 4.6, -4.75), Vector3(8.8, 7.2, 1.1), "white", Vector3.ZERO, HEAD, 0.72, 0.6)
			for k in [-1, 1]:
				hb(Vector3(2.0 * k, 4.9, -5.3), Vector3(2.3, 2.0, 0.4), "dark", Vector3(0, 0, 0.22 * k), HEAD, 0.8, 0.3)
				hb(Vector3(2.1 * k, 6.6, -5.35), Vector3(3.4, 1.0, 0.7), "white", Vector3(0, 0, 0.2 * k))
				hb(Vector3(3.6 * k, 8.8, -4.9), Vector3(1.1, 3.0, 1.0), "white", Vector3(0, 0, -0.35 * k), HEAD, 1.6, 0.2)
				hb(Vector3(4.4 * k, 5.0, -1.8), Vector3(0.4, 0.9, 5.6), "leather")
				hb(Vector3(0.45 * k, 3.4, -5.35), Vector3(0.5, 1.0, 0.3), "dark", Vector3(0, 0, -0.2 * k), HEAD, 1.4, 0.0)
			for x in 5: hb(Vector3((x - 2) * 1.1, 1.3, -5.35), Vector3(0.8, 1.5, 0.4), "shirt", Vector3.ZERO, HEAD, 0.8, 0.15)
		16: # smooth and dark, two bright slits
			hb(Vector3(0, 4.2, -4.8), Vector3(9.0, 8.8, 1.2), "hat", Vector3.ZERO, HEAD, 0.86, 0.8)
			for k in [-1, 1]:
				hb(Vector3(2.0 * k, 4.7, -5.45), Vector3(2.6, 0.7, 0.25), "blue", Vector3(0, 0, 0.16 * k), HEAD, 1.0, 0.1)
				hb(Vector3(4.6 * k, 4.4, -2.6), Vector3(0.9, 7.6, 4.4), "hat", Vector3.ZERO, HEAD, 0.9, 0.3)
			hb(Vector3(0, 2.0, -5.5), Vector3(0.6, 4.2, 0.3), "hat2", Vector3.ZERO, HEAD, 0.6, 0.1)
	zone = "hat"
	match int(o.head):
		17: # a hood with a cloth over mouth and nose
			hb(Vector3(0, 9.0, 0.4), Vector3(10.4, 1.5, 9.8), "hat")
			for k in [-1, 1]:
				hb(Vector3(4.9 * k, 4.3, 0.4), Vector3(1.4, 9.0, 9.8), "hat", Vector3(0, 0, 0.03 * k))
				hb(Vector3(3.2 * k, -0.3, -2.4), Vector3(4.4, 1.6, 5.4), "hat", Vector3(0, 0, 0.35 * k))
			hb(Vector3(0, 8.5, -5.0), Vector3(9.4, 1.5, 1.0), "hat", Vector3(-0.2, 0, 0))
			hb(Vector3(0, 4.3, 4.9), Vector3(9.4, 9.6, 1.5), "hat")
			hb(Vector3(0, 7.6, 5.9), Vector3(5.4, 3.0, 1.4), "hat", Vector3(0.3, 0, 0))
			hb(Vector3(0, 1.7, -4.7), Vector3(8.8, 4.0, 1.0), "hat2", Vector3.ZERO, HEAD, 0.9, 0.4)
			hb(Vector3(0, 3.7, -4.9), Vector3(8.8, 0.6, 0.9), "hat")
		18: # fur all around, flaps over the ears
			hb(Vector3(0, 9.4, 0.2), Vector3(9.4, 2.8, 9.4), "hat", Vector3.ZERO, HEAD, 1.08, 0.8)
			hb(Vector3(0, 8.0, -4.9), Vector3(10.0, 2.8, 1.5), "shirt", Vector3(-0.1, 0, 0), HEAD, 1.0, 0.7)
			hb(Vector3(0, 7.8, 5.1), Vector3(10.0, 2.6, 1.4), "shirt", Vector3.ZERO, HEAD, 1.0, 0.7)
			for k in [-1, 1]:
				hb(Vector3(5.1 * k, 7.8, 0.1), Vector3(1.4, 2.6, 9.6), "shirt", Vector3.ZERO, HEAD, 1.0, 0.7)
				hb(Vector3(5.2 * k, 4.4, 0.8), Vector3(1.0, 5.2, 4.4), "shirt", Vector3(0, 0, 0.05 * k), HEAD, 0.8, 0.5)
		19: # a peaked cap with the crest of the nation
			hb(Vector3(0, 7.9, 0.2), Vector3(9.5, 1.7, 9.5), "hat2")
			hb(Vector3(0, 9.6, -0.1), Vector3(11.4, 1.9, 11.2), "hat", Vector3(0.1, 0, 0), HEAD, 0.86, 0.7)
			hb(Vector3(0, 7.2, -5.7), Vector3(7.8, 0.5, 3.0), "dark", Vector3(-0.28, 0, 0), HEAD, 1.0, 0.25)
			if o.crest: plate(_hp(Vector3(0, 9.2, -5.6)), Vector3(3.0, 3.0, 0.5) * (d.head / 8.0), "emblem", HEAD, Vector3(0.1, 0, 0))
		4: # hood, open at the face
			hb(Vector3(0, 9.0, 0.4), Vector3(10.4, 1.5, 9.8), "back")
			for k in [-1, 1]:
				hb(Vector3(4.9 * k, 4.3, 0.4), Vector3(1.4, 9.0, 9.8), "back", Vector3(0, 0, 0.03 * k))
				hb(Vector3(4.3 * k, 4.6, -4.9), Vector3(1.6, 7.8, 0.8), "gold")
				hb(Vector3(3.2 * k, -0.3, -2.4), Vector3(4.4, 1.6, 5.4), "back", Vector3(0, 0, 0.35 * k))
			hb(Vector3(0, 8.7, -4.9), Vector3(8.4, 1.2, 0.8), "gold")
			hb(Vector3(0, 4.3, 4.9), Vector3(9.4, 9.6, 1.5), "back")
			hb(Vector3(0, 7.6, 5.9), Vector3(5.4, 3.0, 1.4), "back", Vector3(0.3, 0, 0))
		6:
			hb(Vector3(0, 8.3, 0.2), Vector3(9.2, 2.4, 9.2), "c1")
			hb(Vector3(0, 7.4, -5.8), Vector3(7.4, 0.6, 3.2), "c3", Vector3(-0.12, 0, 0))
			hb(Vector3(0, 7.5, 0.2), Vector3(9.4, 0.8, 9.4), "c2")
		7: # a flower over the ear
			var at := Vector3(5.9, 7.0, -2.4)
			for i in 5:
				var a := i * TAU / 5
				hb(at + Vector3(0.25, cos(a) * 1.5, sin(a) * 1.5), Vector3(0.9, 1.9, 1.9), "hat" if i % 2 else "hat2", Vector3(a, 0, 0), HEAD, 1.0, 0.3)
			hb(at + Vector3(0.6, 0, 0), Vector3(0.9, 1.3, 1.3), "gold", Vector3(0.785, 0, 0), HEAD, 1.0, 0.2)
			hb(at + Vector3(0.1, -1.4, 1.9), Vector3(0.4, 1.0, 2.0), "leather", Vector3(0.5, 0, 0))
		8: # a bow on top
			for k in [-1, 1]:
				hb(Vector3(1.9 * k, 10.9, 1.0), Vector3(3.0, 2.8, 1.3), "hat", Vector3(0, 0, 0.22 * k), HEAD, 0.75, 0.4)
				hb(Vector3(2.1 * k, 10.9, 0.5), Vector3(1.6, 1.4, 0.9), "hat2", Vector3(0, 0, 0.22 * k), HEAD, 0.75, 0.2)
			hb(Vector3(0, 10.7, 0.9), Vector3(1.2, 1.4, 1.7), "hat2")
		11: # beret, pulled to one side
			hb(Vector3(0, 7.9, 0.2), Vector3(9.3, 1.0, 9.3), "hat")
			hb(Vector3(-0.7, 9.1, 0.4), Vector3(10.6, 2.0, 10.4), "hat", Vector3(0, 0, 0.13), HEAD, 0.92, 0.9)
			hb(Vector3(-0.9, 10.4, 0.4), Vector3(7.6, 1.2, 7.4), "hat", Vector3(0, 0, 0.13), HEAD, 1.2, 0.5)
			hb(Vector3(-1.0, 11.3, 0.4), Vector3(0.8, 1.0, 0.8), "hat2")
		12: # wide hat with a ribbon
			hb(Vector3(0, 8.0, 0.2), Vector3(15.2, 0.7, 15.2), "hat", Vector3(0.05, 0, 0.03), HEAD, 1.0, 0.3)
			hb(Vector3(0, 9.7, 0.2), Vector3(8.8, 3.0, 8.8), "hat", Vector3.ZERO, HEAD, 1.1, 0.6)
			hb(Vector3(0, 8.9, 0.2), Vector3(9.9, 1.0, 9.9), "hat2")
			hb(Vector3(4.6, 9.2, 2.6), Vector3(1.0, 2.2, 2.2), "hat2", Vector3(0.785, 0, 0))
		13: # tiara
			for i in 5:
				var a := (i - 2) * 0.42
				hb(Vector3(sin(a) * 5.0, 8.2 + (1.3 - absf(i - 2) * 0.45), -cos(a) * 4.9), Vector3(1.0, 2.6 - absf(i - 2) * 0.6, 0.5), "gold", Vector3(0, -a, 0), HEAD, 1.3, 0.1)
			for q in [[0, 7.6, -4.9, 9.6, 0.7, 0.6]]: hb(Vector3(q[0], q[1], q[2]), Vector3(q[3], q[4], q[5]), "gold")
			for k in [-1, 1]: hb(Vector3(4.8 * k, 7.6, -2.6), Vector3(0.6, 0.7, 5.0), "gold")
			hb(Vector3(0, 8.8, -5.2), Vector3(1.0, 1.0, 0.5), "hat2", Vector3(0, 0, 0.785), HEAD, 1.0, 0.15)
		14: # crown
			for q in [[0, -4.9, 10.4, 0.8], [0, 5.1, 10.4, 0.8], [-4.9, 0.1, 0.8, 9.6], [4.9, 0.1, 0.8, 9.6]]: hb(Vector3(q[0], 9.9, q[1]), Vector3(q[2], 1.6, q[3]), "gold")
			for x in [-1, 0, 1]: for z in [-1, 0, 1]: if x or z:
				hb(Vector3(4.7 * x, 11.5, 0.1 + 4.8 * z), Vector3(1.6, 1.8, 1.6), "gold", Vector3(0, 0.785, 0), HEAD, 1.2, 0.2)
				if x == 0 or z == 0: hb(Vector3(5.35 * x, 9.9, 0.1 + 5.4 * z), Vector3(1.1, 1.1, 1.1), "hat2", Vector3(0, 0, 0.0), HEAD, 1.0, 0.3)
	zone = ""

# ------------------------------------------------------------------ clothes
func _belt(patch := "leather", buckle := "gold", gem := "") -> void:
	zone = "waist"
	shell(0.06, 0.19, 0.38, patch)
	var z: float = -d.td * 0.5 - 0.5
	box(Vector3(0, ty(0.125), z), Vector3(2.0, 1.9, 0.6), buckle, HIPS)
	box(Vector3(0, ty(0.125), z - 0.25), Vector3(1.1, 1.0, 0.35), gem if gem else "dark", HIPS, Vector3.ZERO, 1.0, 0.1)

func _collar(patch: String, high := 1.4, lining := "") -> void:
	zone = "collar"
	var h: float = d.head * 0.5
	var y: float = d.shoulder + high * 0.5 - 0.2
	box(Vector3(0, y + 0.2, d.td * 0.5), Vector3(h * 1.75, high + 0.6, 0.8), patch, TORSO, Vector3(-0.1, 0, 0))
	for k in [-1, 1]:
		box(Vector3(h * 0.82 * k, y, 0.1), Vector3(0.8, high + 0.3, d.td + 0.6), patch, TORSO, Vector3(0, 0, -0.1 * k))
		box(Vector3(h * 0.62 * k, d.shoulder - 0.4, -d.td * 0.5 - 0.35), Vector3(1.5, high + 1.0, 0.6), lining if lining else patch, TORSO, Vector3(0, 0, 0.32 * k))

## An open jacket or coat. long is how far it hangs below the hips, 0 for a jacket.
func _coat(patch: String, trim: String, long: float, gap := 2.6, low := 0.14) -> void:
	zone = "coat"
	var f: float = -d.td * 0.5 - 0.32 - d.bust * 0.5
	var y0 := ty(low)
	var h: float = d.shoulder + 0.25 - y0
	var ym := y0 + h * 0.5
	var hw: float = d.sh * 0.5 + 0.35
	var pw := hw - gap * 0.5
	for k in [-1, 1]:
		box(Vector3((gap * 0.5 + pw * 0.5) * k, ym, f), Vector3(pw, h, 0.8), patch, TORSO)
		box(Vector3((gap * 0.5 + 0.35) * k, ym, f - 0.28), Vector3(0.8, h, 0.5), trim, TORSO, Vector3.ZERO, 1.0, 0.15)
		box(Vector3(hw * 0.97 * k, ym - h * 0.12, 0), Vector3(0.8, h * 0.76, d.td + 0.5), patch, TORSO)
	box(Vector3(0, ym, -f), Vector3(hw * 2, h, 0.8), patch, TORSO)
	if long <= 0: return
	zone = "coat"
	var l := long
	var top: float = d.ll + 1.9
	for k in [-1, 1]:
		var b := COAT_R if k > 0 else COAT_L
		var w: float = hw - gap * 0.35
		tube([[top, w * 0.5, 0.45, (hw - w * 0.5) * k, f, b, b, 0.0], [top - l + 1.0, w * 0.56, 0.45, (hw - w * 0.42) * k, f - 0.7, b, b, 0.0]], _spots(patch, w, l, 1), shine(patch))
		tube([[top - l + 1.3, w * 0.57, 0.5, (hw - w * 0.42) * k, f - 0.7, b, b, 0.0], [top - l, w * 0.58, 0.5, (hw - w * 0.4) * k, f - 0.8, b, b, 0.0]], _spots(trim, w, 1.2, 1), shine(trim))
		tube([[top, 0.45, d.td * 0.5 + 0.4, hw * k, 0.0, b, b, 0.0], [top - l + 0.4, 0.45, d.td * 0.5 + 0.8, (hw + 0.7) * k, 0.0, b, b, 0.0]], _spots(patch, 1, l, d.td), shine(patch))
		tube([[top, hw * 0.5, 0.45, hw * 0.5 * k, -f, COAT_B, COAT_B, 0.0], [top - l + 1.0, hw * 0.52, 0.45, hw * 0.55 * k, -f + 0.9, COAT_B, COAT_B, 0.0]], _spots(patch, hw, l, 1), shine(patch))
		tube([[top - l + 1.3, hw * 0.53, 0.5, hw * 0.55 * k, -f + 0.9, COAT_B, COAT_B, 0.0], [top - l, hw * 0.54, 0.5, hw * 0.56 * k, -f + 1.0, COAT_B, COAT_B, 0.0]], _spots(trim, hw, 1.2, 1), shine(trim))

func _robe(patch: String, middle: String, long: float) -> void:
	zone = "coat"
	var top: float = d.ll + 1.6
	var hw: float = d.hp * 0.5 + 0.5
	var f: float = d.td * 0.5 + 0.35
	for k in [-1, 1]:
		var b := COAT_R if k > 0 else COAT_L
		tube([[top, hw * 0.5, f * 0.5, hw * 0.5 * k, -f * 0.5, b, b, 0.0], [top - long, hw * 0.66, f * 0.62, hw * 0.64 * k, -f * 0.78, b, b, 0.0]], _spots(patch, hw, long, f), shine(patch))
		tube([[top, hw * 0.5, f * 0.5, hw * 0.5 * k, f * 0.5, COAT_B, COAT_B, 0.0], [top - long, hw * 0.66, f * 0.62, hw * 0.64 * k, f * 0.78, COAT_B, COAT_B, 0.0]], _spots(patch, hw, long, f), shine(patch))
	if middle: tube([[top + 0.2, 1.3, 0.3, 0.0, -f - 0.1, COAT_L, COAT_R, 0.5], [top - long + 0.8, 1.7, 0.3, 0.0, -f * 1.4 - 0.2, COAT_L, COAT_R, 0.5]], _spots(middle, 3, long, 1), shine(middle))

## A skirt that follows the legs. wide is how far it stands out at the hem.
func _skirt(patch: String, trim: String, long: float, wide: float) -> void:
	zone = "coat"
	var top: float = d.ll + 2.2
	var hw: float = d.hp * 0.5 + 0.45
	var f: float = d.td * 0.5 + 0.4
	for k in [-1, 1]:
		for s in [-1, 1]: # front, then back
			var b := COAT_B if s > 0 else (COAT_R if k > 0 else COAT_L)
			var ring := func(t: float, more := 0.0) -> Array:
				var e: float = wide * t
				return [top - long * t, (hw + e) * 0.5 + 0.05 + more, (f + e * 0.8) * 0.5 + 0.05 + more, (hw + e) * 0.5 * k, (f + e * 0.8) * 0.5 * s, HIPS, b, minf(1.0, t * 2.5)]
			tube([ring.call(0.0), ring.call(0.4), ring.call(1.0)], _spots(patch, hw, long, f), shine(patch))
			if trim: tube([ring.call(0.9, 0.12), ring.call(1.03, 0.14)], _spots(trim, hw, 1.2, f), shine(trim))

func _straps(patch: String, buckle := "gold") -> void:
	zone = "chest"
	var f: float = d.td * 0.5 + 0.2 + d.bust * 0.7
	for k in [-1, 1]:
		for s in [-1, 1]: box(Vector3(d.sh * 0.29 * k, ty(0.6), f * s), Vector3(1.3, d.th * 0.82, 0.55), patch, TORSO, Vector3.ZERO, 1.0, 0.15)
		box(Vector3(d.sh * 0.29 * k, d.shoulder + 0.1, 0), Vector3(1.35, 0.5, d.td + 0.9), patch, TORSO, Vector3.ZERO, 1.0, 0.15)
		box(Vector3(d.sh * 0.29 * k, ty(0.72), -f - 0.25), Vector3(1.6, 1.2, 0.4), buckle, TORSO, Vector3.ZERO, 1.0, 0.12)

func _pads(patch: String, trim: String, lit := "") -> void:
	zone = "arms"
	sleeves(-0.035, 0.3, 0.62, patch, 0.0, 0.18)
	if trim: sleeves(0.26, 0.32, 0.86, trim)
	if lit: for k in [-1, 1]: box(Vector3((rest[ARM_R].x + d.aw * 0.5 + 0.75) * k, d.shoulder - d.al * 0.14, 0), Vector3(0.4, 1.9, 1.7), lit, ARM_R if k > 0 else ARM_L, Vector3.ZERO, 1.0, 0.12)

func _guards(patch: String, trim: String, lit := "", t0 := 0.56, t1 := 0.8) -> void:
	zone = "arms"
	sleeves(t0, t1, 0.5, patch, 0.0, 0.15)
	if trim: sleeves(t1 - 0.05, t1 + 0.01, 0.72, trim)
	if lit: for k in [-1, 1]: box(Vector3((rest[ARM_R].x + d.aw * 0.5 + 0.62) * k, d.shoulder - d.al * (t0 + t1) * 0.5, 0), Vector3(0.4, 1.4, 1.5), lit, FORE_R if k > 0 else FORE_L, Vector3.ZERO, 1.0, 0.12)

func _boots(patch: String, t0 := 0.74, grow := 0.38) -> void:
	zone = "legs"
	legs(t0, 1.0, grow, patch, 0.12, 0.0)
	for k in [[LEG_R, SHIN_R], [LEG_L, SHIN_L]]: box(Vector3(rest[k[0]].x + signf(rest[k[0]].x) * grow * 0.45, 0.95, -d.ld * 0.5 - 0.6), Vector3(d.lw + grow * 1.1, 1.9, 1.5), patch, k[1])

func _clothes() -> void:
	match int(o.outfit):
		0: _boots("dark", 0.8, 0.25)
		1:
			_belt("leather", "gold")
			_coat("c1", "c3", 7.4)
			_collar("c1", 1.4, "c3")
			_pads("c1", "c1")
			if o.emblem: zone = "arms"; for k in [-1, 1]: plate(Vector3((rest[ARM_R].x + d.aw * 0.5 + 0.8) * k, d.shoulder - d.al * 0.13, 0), Vector3(2.9, 2.9, 0.3), "emblem", ARM_R if k > 0 else ARM_L, Vector3(0, -PI * 0.5 * k, 0))
			_guards("c1", "c1", "glow")
			_boots("dark")
			zone = "legs"
			legs(0.5, 0.64, 0.35, "c1")
			legs(0.62, 0.67, 0.4, "c3")
		2:
			_belt("dark", "metal", "blue")
			_collar("c2", 1.0)
			_straps("c2", "metal")
			_pads("c1", "c2", "glow")
			_guards("c1", "c2", "glow")
			_boots("c2")
			zone = "legs"
			legs(0.42, 0.56, 0.35, "c2")
		3:
			_belt("leather", "gold")
			_straps("c1")
			_collar("c2", 0.8)
			_pads("c1", "c1")
			_guards("c1", "c3")
			_boots("dark")
			zone = "legs"
			legs(0.44, 0.58, 0.38, "c1")
			zone = "waist"
			for k in [-1, 1]: box(Vector3((d.hp * 0.5 + 0.7) * k, ty(0.02), 0), Vector3(1.4, 2.6, 2.6), "leather", HIPS)
		4:
			_robe("c1", "shirt", 10.0)
			_belt("leather", "gold")
			zone = "arms"
			sleeves(-0.03, 0.55, 0.35, "c1", 0.0, 0.25)
			sleeves(0.55, 0.78, 0.5, "c2", 0.1, 0.35)
			_boots("leather", 0.8, 0.25)
		5:
			_coat("c1", "c1", 0.0, 3.4, 0.05)
			_collar("c1", 0.9)
			zone = "arms"
			sleeves(-0.03, 0.5, 0.35, "c1")
			sleeves(0.48, 0.58, 0.55, "c1")
			_belt("leather", "metal")
			_boots("leather", 0.78, 0.25)
		6:
			_coat("c1", "c3", 8.6, 3.0)
			_collar("c1", 1.1, "c3")
			zone = "arms"
			sleeves(-0.03, 0.78, 0.35, "c1")
			sleeves(0.74, 0.8, 0.5, "c3")
			_belt("dark", "metal")
			_boots("dark", 0.86, 0.2)
		7:
			zone = "chest"
			shell(0.3, 0.9, 0.42, "c1")
			_straps("leather")
			_collar("c2", 0.8)
			_pads("metal", "")
			_guards("c1", "leather")
			_belt("leather", "gold")
			zone = "waist"
			for k in [-1, 1]: box(Vector3(d.hp * 0.32 * k, ty(-0.02), -d.td * 0.5 - 0.7), Vector3(1.8, 2.3, 1.1), "leather", HIPS)
			_boots("c1")
		8:
			_robe("c1", "c2", 10.2)
			_coat("c1", "c1", 0.0, 3.2, 0.12)
			_collar("c1", 1.3)
			_pads("c1", "metal", "metal")
			_guards("c1", "c2")
			_belt("leather", "gold", "blue")
			_boots("c1", 0.84, 0.2)
		9:
			zone = "chest"
			shell(0.24, 0.98, 0.45, "c2")
			for k in [-1, 1]: box(Vector3(d.sh * 0.24 * k, ty(0.7), -d.td * 0.5 - 0.6 - d.bust), Vector3(d.sh * 0.4, d.th * 0.3, 0.6), "dark", TORSO)
			_collar("dark", 1.0)
			zone = "arms"
			sleeve(ARM_R, -0.04, 0.27, 0.8, "c1", 0.0, 0.25)
			sleeve(ARM_L, -0.04, 0.2, 0.5, "dark", 0.0, 0.1)
			_guards("c3", "dark")
			_belt("leather", "metal", "gold")
			_boots("dark")
			zone = "legs"
			legs(0.42, 0.56, 0.35, "c1")
		10:
			_coat("c1", "c3", 0.0, 2.2, 0.1)
			_collar("c1", 2.0, "c3")
			zone = "arms"
			sleeves(-0.03, 0.8, 0.35, "c1")
			sleeves(0.5, 0.56, 0.5, "c3")
			sleeves(0.76, 0.82, 0.5, "c3")
			_belt("c2", "gold")
			_boots("c2")
		11: # summer dress
			_skirt("c1", "c3", 7.6, 2.2)
			zone = "waist"
			shell(0.2, 0.3, 0.35, "c3")
			zone = "arms"
			sleeves(-0.03, 0.2, 0.5, "c1", 0.0, 0.35)
			_boots("c2", 0.9, 0.2)
		12: # skirt, blouse and a short jacket
			_skirt("c1", "", 6.4, 1.2)
			_coat("c1", "c3", 0.0, 3.0, 0.24)
			_collar("c1", 0.9, "c3")
			zone = "arms"
			sleeves(-0.03, 0.72, 0.35, "c1")
			sleeves(0.7, 0.76, 0.5, "c3")
			_boots("dark", 0.72, 0.3)
		13: # tunic over leggings
			_skirt("c1", "c3", 5.6, 1.1)
			_belt("leather", "gold")
			_collar("c1", 0.7, "c3")
			zone = "arms"
			sleeves(-0.03, 0.5, 0.35, "c1", 0.0, 0.3)
			sleeves(0.46, 0.53, 0.75, "c3")
			_boots("leather", 0.66, 0.32)
		14: # overalls
			_straps("c1")
			zone = "chest"
			shell(0.02, 0.44, 0.3, "c1")
			box(Vector3(0, ty(0.52), -d.td * 0.5 - 0.35 - d.bust * 0.8), Vector3(d.sh * 0.62, d.th * 0.36, 0.6), "c1", TORSO)
			box(Vector3(0, ty(0.5), -d.td * 0.5 - 0.65 - d.bust * 0.8), Vector3(2.4, 1.9, 0.4), "c3", TORSO, Vector3.ZERO, 1.0, 0.1)
			zone = "legs"
			legs(0.0, 0.72, 0.4, "c1", 0.0, 0.1)
			legs(0.68, 0.74, 0.55, "c1")
			_boots("leather", 0.78, 0.35)
		15: # sportswear
			zone = "chest"
			shell(0.0, 0.12, 0.25, "c2")
			_collar("c2", 0.7)
			zone = "arms"
			sleeves(0.7, 0.8, 0.22, "c2")
			_boots("c3", 0.86, 0.35)
			zone = "legs"
			legs(0.94, 1.0, 0.5, "white")
		16: # evening gown
			_skirt("c1", "c3", 12.6, 2.6)
			zone = "waist"
			shell(0.22, 0.34, 0.35, "c3")
			box(Vector3(d.hp * 0.3, ty(0.26), -d.td * 0.5 - 0.7), Vector3(1.6, 1.6, 0.6), "gold", TORSO, Vector3(0, 0, 0.785), 1.0, 0.2)
			zone = "shoulder"
			tube([[d.shoulder - 0.5, d.sh * 0.5 + 0.55, d.td * 0.5 + 0.5, 0.0, 0.0, TORSO, TORSO, 0.0], [d.shoulder - 2.2, d.sh * 0.5 + 0.8, d.td * 0.5 + 0.7 + d.bust, 0.0, 0.0, TORSO, TORSO, 0.0]], _spots("c1", 8, 2, 5), shine("c1"))
		17: # wrap robe with wide sleeves and a broad sash
			_skirt("c1", "c3", 10.6, 0.9)
			zone = "waist"
			shell(0.1, 0.36, 0.5, "c2")
			shell(0.2, 0.26, 0.65, "c3")
			box(Vector3(0, ty(0.26), d.td * 0.5 + 1.1), Vector3(4.6, 3.6, 1.6), "c2", TORSO)
			_collar("c1", 0.8, "c3")
			zone = "arms"
			sleeves(-0.03, 0.45, 0.4, "c1")
			sleeves(0.42, 0.82, 0.6, "c1", 0.0, 1.3)
			sleeves(0.79, 0.85, 1.95, "c3")
		18: # royal robe
			_skirt("c1", "c3", 11.6, 1.6)
			_coat("c1", "c3", 0.0, 3.4, 0.12)
			_collar("c1", 2.4, "c3")
			_belt("c3", "gold", "blue")
			_pads("c1", "gold")
			zone = "arms"
			sleeves(0.28, 0.6, 0.35, "c1")
			sleeves(0.56, 0.84, 0.55, "c2", 0.0, 0.6)
			sleeves(0.8, 0.87, 1.2, "gold")
		19: # uniform of a nation
			_coat("c1", "c3", 4.4, 0.5, 0.1)
			_collar("c1", 1.9, "c3")
			_pads("c1", "c3")
			_belt("leather", "gold")
			zone = "arms"
			sleeves(-0.03, 0.8, 0.35, "c1")
			sleeves(0.7, 0.8, 0.55, "c3")
			zone = "chest"
			for k in [-1, 1]: for i in 3: box(Vector3(d.sh * 0.2 * k, ty(0.8 - i * 0.2), -d.td * 0.5 - 1.0 - d.bust * 0.5), Vector3(0.8, 0.8, 0.4), "gold", TORSO, Vector3.ZERO, 1.0, 0.2)
			_badge(0.31, 0.84, 2.3)
			_boots("dark", 0.68, 0.36)
		20: # the same colours for every day
			_coat("c1", "c3", 0.0, 2.4, 0.2)
			_collar("c3", 1.0, "c1")
			zone = "arms"
			sleeves(-0.03, 0.78, 0.4, "c1", 0.0, 0.15)
			sleeves(0.74, 0.82, 0.5, "c3")
			sleeves(0.3, 0.36, 0.5, "c3")
			zone = "chest"
			shell(0.13, 0.22, 0.62, "c3")
			if o.crest and o.back == 0: plate(Vector3(0, ty(0.62), d.td * 0.5 + 1.0 + d.bust * 0.5), Vector3(5.2, 5.2, 0.4), "emblem", TORSO)
			_badge(0.3, 0.72, 2.2)
			_boots("dark", 0.82, 0.25)
		21: # long coat with fur at every edge
			_coat("c1", "c3", 8.8, 1.2, 0.1)
			_belt("leather", "metal")
			zone = "arms"
			sleeves(-0.03, 0.76, 0.5, "c1", 0.0, 0.2)
			sleeves(0.72, 0.84, 1.1, "c3")
			_fur("c3")
			_boots("leather", 0.7, 0.45)
		22: # night with stars on it
			_robe("c1", "c3", 10.6)
			_coat("c1", "c3", 0.0, 2.0, 0.1)
			_collar("c1", 1.8, "c3")
			zone = "waist"
			shell(0.14, 0.24, 0.55, "c2")
			zone = "arms"
			sleeves(-0.03, 0.5, 0.4, "c1")
			sleeves(0.46, 0.82, 0.6, "c1", 0.0, 1.1)
			sleeves(0.79, 0.85, 1.75, "c3")
		23: # against sand and sun
			_coat("c1", "c2", 11.4, 3.2, 0.06)
			_collar("c1", 2.2, "c2")
			_belt("leather", "gold")
			zone = "arms"
			sleeves(-0.03, 0.78, 0.4, "c1", 0.0, 0.3)
			sleeves(0.72, 0.8, 0.8, "c2")
			sleeves(-0.05, 0.2, 0.85, "c1", 0.0, 0.7)
			zone = "chest"
			box(Vector3(0, d.shoulder - 1.5, d.td * 0.5 + 0.9), Vector3(d.sh + 1.4, 4.0, 0.7), "c1", TORSO, Vector3(-0.12, 0, 0), 1.08)
			_boots("leather", 0.7, 0.4)
		24: # every patch from another coat
			_coat("c1", "c2", 7.6, 2.2, 0.1)
			_collar("c2", 1.3, "c3")
			zone = "arms"
			sleeves(-0.03, 0.8, 0.42, "c1", 0.0, 0.2)
			sleeves(0.74, 0.82, 0.6, "c2")
			_belt("leather", "gold")
			_boots("leather", 0.78, 0.35)
		25: # for wind and spray, buttoned up
			_coat("c1", "c1", 7.0, 0.3, 0.08)
			_collar("c2", 1.7, "c1")
			zone = "arms"
			sleeves(-0.03, 0.8, 0.5, "c1", 0.0, 0.25)
			sleeves(0.72, 0.76, 0.85, "c2")
			zone = "chest"
			for i in 4: box(Vector3(0, ty(0.82 - i * 0.2), -d.td * 0.5 - 1.0 - d.bust * 0.5), Vector3(2.6, 0.7, 0.4), "leather", TORSO, Vector3.ZERO, 1.0, 0.15)
			_boots("c2", 0.6, 0.6)
	if o.emblem == 4 and o.crest and int(o.outfit) not in Look.NATION.outfit: _badge(0.27, 0.76, 2.2)
	zone = ""

## The crest on the left side of the chest.
func _badge(x: float, y: float, side: float) -> void:
	zone = "chest"
	if o.crest: plate(Vector3(-d.sh * x, ty(y), -d.td * 0.5 - 1.05 - d.bust * 0.6), Vector3(side, side, 0.4), "emblem", TORSO)

## Thick fur around neck and shoulders.
func _fur(patch: String) -> void:
	zone = "neck"
	var h: float = d.head * 0.5
	box(Vector3(0, d.shoulder + 0.5, d.td * 0.5 + 0.5), Vector3(h * 2.3, 2.6, 1.8), patch, TORSO, Vector3(-0.15, 0, 0), 1.1, 0.8)
	for k in [-1, 1]:
		box(Vector3(h * 1.0 * k, d.shoulder + 0.3, 0.1), Vector3(1.9, 2.4, d.td + 1.8), patch, TORSO, Vector3(0, 0, -0.2 * k), 1.1, 0.8)
		box(Vector3(h * 0.6 * k, d.shoulder - 1.6, -d.td * 0.5 - 1.0 - d.bust * 0.3), Vector3(2.2, 4.4, 1.2), patch, TORSO, Vector3(0, 0, 0.25 * k), 0.8, 0.6)

# ------------------------------------------------------------------ accessories
func _accessories() -> void:
	var y: float = d.shoulder
	var sh: float = d.sh * 0.5
	zone = "neck"
	match int(o.neck):
		1, 2:
			var wide: float = 0.6 if o.neck == 1 else 1.0
			tube([[y + 1.25, d.head * 0.43, d.head * 0.43, 0.0, 0.0, TORSO, TORSO, 0.0], [y - 0.9, sh * 0.8 + wide, d.td * 0.5 + wide + 0.4, 0.0, -0.1, TORSO, TORSO, 0.0]], _spots("neck", 8, 2, 6), shine("neck"))
			if o.neck == 1:
				box(Vector3(1.8, y - 2.9, -d.td * 0.5 - 0.95), Vector3(1.9, 4.6, 0.7), "neck", TORSO, Vector3(0.05, 0, 0.07))
				box(Vector3(1.6, y - 5.3, -d.td * 0.5 - 1.0), Vector3(1.95, 0.7, 0.75), "gold", TORSO, Vector3(0.05, 0, 0.07))
			else:
				tube([[y - 0.2, sh + 0.7, d.td * 0.5 + 0.9, 0.0, 0.0, TORSO, TORSO, 0.0], [y - 2.2, sh + 1.0, d.td * 0.5 + 1.1, 0.0, 0.0, TORSO, TORSO, 0.0]], _spots("neck", 10, 2, 7), shine("neck"))
				tube([[y - 1.4, 1.5, 0.4, sh * 0.45, -d.td * 0.5 - 1.15, TORSO, TORSO, 0.0], [d.ll + 1.0, 1.2, 0.4, sh * 0.5, -d.td * 0.5 - 0.9, TORSO, HIPS, 0.5], [d.ll - 5.0, 1.4, 0.4, sh * 0.55, -d.td * 0.5 - 1.6, COAT_R, COAT_R, 0.0]], _spots("neck", 3, 14, 1), shine("neck"))
		3:
			covered.collar = true
			var h: float = d.head * 0.5
			box(Vector3(0, y + 1.0, d.td * 0.5 + 0.3), Vector3(h * 2.1, 3.6, 0.8), "neck", TORSO, Vector3(-0.18, 0, 0))
			for k in [-1, 1]:
				box(Vector3(h * 1.02 * k, y + 0.7, 0.2), Vector3(0.8, 3.0, d.td + 1.0), "neck", TORSO, Vector3(0, 0, -0.16 * k))
				box(Vector3(h * 0.98 * k, y + 0.5, -d.td * 0.5 - 0.3), Vector3(1.0, 2.8, 0.6), "gold", TORSO, Vector3(0, 0, -0.16 * k))
		4:
			zone = "chain"
			box(Vector3(0, ty(0.62), -d.td * 0.5 - 0.5), Vector3(1.3, 1.5, 0.45), "gold", TORSO, Vector3(0, 0, 0.785))
		5:
			zone = "chain"
			tube([[y + d.neck * 0.5 + 0.35, d.head * 0.3, d.head * 0.3, 0.0, 0.0, TORSO, TORSO, 0.0], [y + d.neck * 0.5 - 0.45, d.head * 0.3, d.head * 0.3, 0.0, 0.0, TORSO, TORSO, 0.0]], _spots("neck", 4, 1, 4), shine("neck"))
			box(Vector3(0, y + 0.1, -d.head * 0.3 - 0.1), Vector3(0.9, 0.9, 0.4), "gold", TORSO, Vector3(0, 0, 0.785), 1.0, 0.1)
		6:
			zone = "chain"
			for k in [-1, 1]: box(Vector3(d.sh * 0.13 * k, ty(0.86), -d.td * 0.5 - 0.2 - d.bust * 0.5), Vector3(0.4, d.th * 0.3, 0.4), "gold", TORSO, Vector3(-0.08 if d.bust else 0.0, 0, -0.5 * k), 1.0, 0.0)
			box(Vector3(0, ty(0.7), -d.td * 0.5 - 0.45 - d.bust), Vector3(1.4, 1.4, 0.5), "gold", TORSO, Vector3(0, 0, 0.785), 1.0, 0.2)
			box(Vector3(0, ty(0.7), -d.td * 0.5 - 0.7 - d.bust), Vector3(0.8, 0.8, 0.3), "blue", TORSO, Vector3(0, 0, 0.785), 1.0, 0.1)
		7:
			var at := Vector3(0, y - 0.5, -d.td * 0.5 - 0.7 - d.bust * 0.3)
			for k in [-1, 1]:
				box(at + Vector3(1.4 * k, 0, 0), Vector3(2.2, 2.1, 0.8), "neck", TORSO, Vector3(0, 0, 0.18 * k), 1.0, 0.3)
				box(at + Vector3(0.8 * k, -1.9, 0.05), Vector3(1.0, 2.6, 0.5), "neck", TORSO, Vector3(0, 0, 0.25 * k))
			box(at + Vector3(0, 0, -0.25), Vector3(1.0, 1.1, 0.8), "neck", TORSO)
	zone = "shoulder"
	if o.shoulder == 1:
		for k in [[ARM_R, 1], [ARM_L, -1]]:
			sleeve(k[0], -0.07, 0.14, 1.25, "metal", -0.2, 0.2)
			sleeve(k[0], 0.12, 0.27, 1.05, "metal", 0.0, 0.1)
			box(Vector3((rest[ARM_R].x + d.aw * 0.5 + 1.35) * k[1], y - 0.7, 0), Vector3(0.4, 1.3, 2.2), "gold", k[0], Vector3.ZERO, 1.0, 0.12)
	elif o.shoulder == 2:
		for k in [[ARM_R, 1], [ARM_L, -1]]:
			var x: float = (rest[ARM_R].x + d.aw * 0.5 + 0.95) * k[1]
			box(Vector3(x, y - 1.7, 0), Vector3(0.9, 2.8, 2.6), "grey", k[0])
			box(Vector3(x + 0.45 * k[1], y - 1.7, 0), Vector3(0.3, 1.9, 1.7), "blue", k[0], Vector3.ZERO, 1.0, 0.12)
			box(Vector3(x, y - d.al * 0.68, 0), Vector3(0.8, 1.9, 2.0), "grey", k[0] + 1)
			box(Vector3(x + 0.4 * k[1], y - d.al * 0.68, 0), Vector3(0.3, 1.1, 1.2), "blue", k[0] + 1, Vector3.ZERO, 1.0, 0.12)
	zone = "waist"
	if o.waist == 1:
		for q in [[0.36, -1], [-0.36, -1], [0.3, 1], [-0.3, 1]]:
			box(Vector3(d.hp * q[0], ty(0.04), (d.td * 0.5 + 0.9) * q[1]), Vector3(2.0, 2.4, 1.3), "leather", HIPS)
			box(Vector3(d.hp * q[0], ty(0.09), (d.td * 0.5 + 1.55) * q[1]), Vector3(0.8, 0.7, 0.3), "gold", HIPS, Vector3.ZERO, 1.0, 0.1)
	elif o.waist == 2:
		shell(0.05, 0.24, 0.55, "c3")
		box(Vector3(-d.hp * 0.36, d.ll - 2.6, -d.td * 0.5 - 0.8), Vector3(2.0, 6.0, 0.6), "c3", COAT_L, Vector3(0.04, 0, -0.06))
	elif o.waist == 3:
		shell(0.14, 0.42, 0.55, "leather")
		shell(0.24, 0.3, 0.7, "gold")
		box(Vector3(0, ty(0.27), -d.td * 0.5 - 0.9), Vector3(2.4, 2.4, 0.6), "gold", TORSO, Vector3.ZERO, 1.0, 0.2)
	zone = "back"
	var z: float = d.td * 0.5 + 0.9
	match int(o.back):
		1: _cape(sh * 2 + 1.2, d.ll * 0.62 + d.th, 1.12)
		6:
			_cape(sh * 2 + 1.8, d.ll * 0.7 + d.th, 1.15)
			for k in [-1, 1]: box(Vector3(sh * 0.62 * k, y - 0.5, -d.td * 0.5 - 0.9), Vector3(1.6, 1.6, 0.6), "gold", TORSO, Vector3(0, 0, 0.785), 1.0, 0.2)
		7:
			_cape(sh * 2 + 2.4, d.ll * 0.5 + d.th, 1.2)
			for k in [-1, 1]: box(Vector3((sh + 0.5) * k, y - 0.6, 0.2), Vector3(3.6, 2.6, d.td + 3.0), "shirt", TORSO, Vector3(0, 0, -0.14 * k), 1.1, 0.9)
			_fur("shirt")
		2:
			_cape(sh * 2 + 3.2, d.ll * 0.86 + d.th, 1.25)
			for k in [-1, 1]:
				box(Vector3((sh + 0.9) * k, y - 1.0, 0.2), Vector3(3.4, 2.6, d.td + 2.4), "back", TORSO, Vector3(0, 0, -0.12 * k))
				box(Vector3(sh * 0.55 * k, y - 0.4, -d.td * 0.5 - 0.9), Vector3(1.5, 1.5, 0.6), "gold", TORSO)
		3:
			box(Vector3(0, y - 4.6, z + 1.5), Vector3(7.0, 8.4, 4.0), "back", TORSO)
			box(Vector3(0, y - 0.9, z + 1.5), Vector3(7.4, 2.2, 4.5), "leather", TORSO)
			for k in [-1, 1]:
				box(Vector3(2.0 * k, y - 4.4, z + 3.6), Vector3(1.0, 8.0, 0.5), "leather", TORSO)
				box(Vector3(2.0 * k, y - 2.8, z + 3.85), Vector3(1.4, 1.2, 0.5), "gold", TORSO)
				box(Vector3(4.2 * k, y - 6.0, z + 1.4), Vector3(1.8, 4.2, 3.0), "leather", TORSO)
				box(Vector3(d.sh * 0.32 * k, ty(0.62), -d.td * 0.5 - 0.65), Vector3(1.2, d.th * 0.8, 0.5), "leather", TORSO)
				box(Vector3(d.sh * 0.32 * k, y + 0.3, 0.2), Vector3(1.2, 0.6, d.td + 2.2), "leather", TORSO)
			box(Vector3(0, y - 0.1, z + 1.6), Vector3(6.0, 1.7, 1.7), "neck", TORSO)
		4:
			box(Vector3(0, y - 4.0, z + 1.2), Vector3(6.6, 7.0, 3.0), "metal", TORSO)
			box(Vector3(0, y - 4.0, z + 2.9), Vector3(4.0, 4.0, 0.8), "grey", TORSO)
			box(Vector3(0, y - 4.0, z + 3.4), Vector3(2.2, 2.2, 0.5), "blue", TORSO, Vector3(0, 0, 0.785), 1.0, 0.2)
			for k in [-1, 1]:
				box(Vector3(3.3 * k, y - 4.6, z + 1.4), Vector3(1.6, 5.4, 2.0), "back", TORSO)
				box(Vector3(d.sh * 0.32 * k, ty(0.62), -d.td * 0.5 - 0.65), Vector3(1.1, d.th * 0.8, 0.5), "dark", TORSO)
		5: # a bag at the side, its strap across the chest
			box(Vector3(d.hp * 0.5 + 1.5, d.ll - 0.6, 0.4), Vector3(2.0, 4.6, 5.0), "back", HIPS, Vector3.ZERO, 1.05)
			box(Vector3(d.hp * 0.5 + 1.7, d.ll + 0.8, 0.4), Vector3(2.0, 2.4, 5.3), "leather", HIPS)
			box(Vector3(d.hp * 0.5 + 2.8, d.ll - 0.4, 0.4), Vector3(0.4, 1.0, 1.1), "gold", HIPS, Vector3.ZERO, 1.0, 0.1)
			var a := atan2(d.sh * 0.95 + 1.0, d.th * 1.0)
			for s in [-1, 1]: box(Vector3(0, ty(0.53), (d.td * 0.5 + 0.75 + (d.bust * 0.8 if s < 0 else 0.0)) * s), Vector3(1.1, d.th * 1.42, 0.5), "leather", TORSO, Vector3(0, 0, a * s * -1.0))
			box(Vector3(-d.sh * 0.4, y + 0.35, 0), Vector3(1.3, 0.6, d.td + 2.0), "leather", TORSO)
	zone = ""

func _cape(w: float, l: float, flare: float) -> void:
	var y: float = d.shoulder + 0.1
	var z: float = d.td * 0.5 + 1.0
	var p: Rect2 = SkinArt.PATCH.cape
	for i in 5: # columns, so the hem can be cut like a banner
		var k := i - 2
		var hw := w / 10.0
		var end: float = l - [0.0, 1.6, 2.6, 1.6, 0.0][i]
		var rings := []
		for q in [[0.0, CAPE, CAPE, 0.0], [0.3, CAPE, CAPE2, 0.15], [0.55, CAPE, CAPE2, 0.6], [1.0, CAPE2, CAPE2, 0.0]]:
			var f := lerpf(1.0, flare, q[0])
			rings.append([y - end * q[0], hw * f + 0.02, 0.3, k * hw * 2 * f, z + q[0] * 1.6, q[1], q[2], q[3]])
		var u := Rect2(p.position + Vector2(64 + i * p.size.x / 5, 64), Vector2(p.size.x / 5, p.size.y))
		if absf(end - l) > 0.1: u.size.y = p.size.y
		var plain: Array = _spots("back", hw * 2, 14, 0.6)
		tube(rings, [plain[0], plain[1], u, plain[3], plain[4], plain[5]], Color(0, 0.12, 0, 0), Transform3D.IDENTITY, 0.0)
	box(Vector3(0, y + 0.1, z - 0.2), Vector3(w * 0.9, 1.0, 1.2), "back", TORSO)

# ------------------------------------------------------------------ gear worn over everything
func _gear(gear: Array) -> void:
	zone = ""
	match gear_kind(gear[0]):
		"helmet":
			var g := 1.35
			hb(Vector3(0, 9.0, 0.2), Vector3(10.6, 1.7, 10.4), "white", Vector3.ZERO, HEAD, 1.0, g)
			hb(Vector3(0, 9.7, 0.6), Vector3(3.0, 1.0, 9.0), "grey")
			hb(Vector3(0, 4.2, 5.1), Vector3(10.4, 9.6, 1.5), "white", Vector3.ZERO, HEAD, 1.0, g)
			hb(Vector3(0, -0.6, 0.1), Vector3(10.4, 1.7, 10.4), "white", Vector3.ZERO, HEAD, 1.0, g)
			for k in [-1, 1]:
				hb(Vector3(5.0 * k, 4.2, 1.9), Vector3(1.4, 9.6, 7.0), "white", Vector3.ZERO, HEAD, 1.0, 0.5)
				hb(Vector3(5.9 * k, 4.4, 1.6), Vector3(0.9, 3.6, 3.6), "grey")
				hb(Vector3(6.3 * k, 4.4, 1.6), Vector3(0.4, 1.6, 1.6), "orange", Vector3.ZERO, HEAD, 1.0, 0.12)
				hb(Vector3(4.7 * k, 4.2, -4.4), Vector3(0.9, 8.4, 1.0), "grey")
			hb(Vector3(0, 8.0, -4.6), Vector3(9.4, 0.9, 1.0), "grey")
			hb(Vector3(0, 0.4, -4.6), Vector3(9.4, 0.9, 1.0), "grey")
			hb(Vector3(3.4, 9.0, -5.1), Vector3(1.6, 0.8, 0.5), "blue", Vector3.ZERO, HEAD, 1.0, 0.12)
		"hat":
			hb(Vector3(0, 8.1, 0), Vector3(14.4, 0.7, 14.4), "straw", Vector3(0.03, 0, 0.02))
			hb(Vector3(0, 9.6, 0), Vector3(8.8, 2.8, 8.8), "straw", Vector3.ZERO, HEAD, 1.14)
			hb(Vector3(0, 8.8, 0), Vector3(10.0, 0.9, 10.0), "c3")
	if gear_kind(gear[1]) == "suit":
		shell(-0.02, 1.02, 0.75, "white")
		sleeves(-0.05, 0.42, 0.72, "white", 0.1, 0.0)
		sleeves(0.4, 0.55, 0.6, "grey")
		sleeves(0.53, 0.84, 0.78, "white")
		sleeves(0.8, 0.87, 0.95, "orange")
		sleeves(0.86, 1.03, 0.45, "grey")
		legs(-0.01, 0.42, 0.55, "white")
		legs(0.4, 0.54, 0.5, "grey")
		legs(0.52, 0.78, 0.62, "white")
		_boots("grey", 0.76, 0.75)
		zone = ""
		legs(0.74, 0.79, 0.9, "orange")
		shell(0.06, 0.18, 1.0, "grey")
		tube([[d.shoulder + 0.9, d.head * 0.5, d.head * 0.5, 0.0, 0.0, TORSO, TORSO, 0.0], [d.shoulder - 0.6, d.head * 0.56, d.head * 0.52, 0.0, 0.0, TORSO, TORSO, 0.0]], _spots("grey", 8, 2, 8), shine("grey"))
		var z: float = -d.td * 0.5 - 1.2
		box(Vector3(0, ty(0.58), z), Vector3(5.0, 3.6, 1.3), "grey", TORSO)
		box(Vector3(-1.2, ty(0.62), z - 0.65), Vector3(1.6, 1.4, 0.3), "blue", TORSO, Vector3.ZERO, 1.0, 0.12)
		for i in 2: box(Vector3(0.7 + i * 1.1, ty(0.62), z - 0.65), Vector3(0.7, 0.7, 0.3), "orange" if i else "metal", TORSO, Vector3.ZERO, 1.0, 0.1)
		box(Vector3(0, ty(0.5), z - 0.65), Vector3(3.8, 0.6, 0.3), "dark", TORSO, Vector3.ZERO, 1.0, 0.1)
		for k in [-1, 1]: box(Vector3((rest[ARM_R].x + d.aw * 0.5 + 0.9) * k, d.shoulder - d.al * 0.16, 0), Vector3(0.4, 1.8, 2.0), "orange", ARM_R if k > 0 else ARM_L, Vector3.ZERO, 1.0, 0.12)
	_pack(gear_kind(gear[2]))
	if gear_kind(gear[2]) == "tank":
		var z: float = d.td * 0.5 + 2.4
		var y: float = d.shoulder - 4.6
		box(Vector3(0, y + 0.4, z - 0.9), Vector3(6.4, 8.0, 1.4), "grey", TORSO)
		for k in [-1, 1]:
			box(Vector3(1.75 * k, y, z + 0.7), Vector3(3.0, 8.6, 3.0), "white", TORSO, Vector3.ZERO, 1.0, 0.9)
			for q in [2.6, -2.4]: box(Vector3(1.75 * k, y + q, z + 0.7), Vector3(3.3, 0.8, 3.3), "orange", TORSO, Vector3.ZERO, 1.0, 0.7)
			box(Vector3(1.75 * k, y + 4.8, z + 0.7), Vector3(1.2, 1.2, 1.2), "metal", TORSO)
			box(Vector3(d.sh * 0.34 * k, ty(0.62), -d.td * 0.5 - 0.95), Vector3(1.1, d.th * 0.78, 0.5), "dark", TORSO)
		box(Vector3(0, y + 5.3, z + 0.7), Vector3(4.4, 0.6, 0.7), "metal", TORSO)

## Parachute, glider and jetpack as they are carried. Open they are drawn by gear_view.gd.
func _pack(kind: String) -> void:
	if kind not in ["chute", "glider", "jet"]: return
	var z: float = d.td * 0.5 + 1.0
	var y: float = d.shoulder - 5.0
	for k in [-1, 1]: box(Vector3(d.sh * 0.32 * k, ty(0.6), -d.td * 0.5 - 0.95), Vector3(1.2, d.th * 0.8, 0.5), "dark", TORSO)
	match kind:
		"chute":
			box(Vector3(0, y, z + 1.0), Vector3(6.6, 8.2, 3.0), "orange", TORSO, Vector3.ZERO, 0.92, 0.9)
			box(Vector3(0, y + 1.4, z + 2.5), Vector3(4.6, 3.4, 0.6), "white", TORSO, Vector3.ZERO, 1.0, 0.3)
			for q in [2.9, -2.7]: box(Vector3(0, y + q, z + 1.1), Vector3(6.9, 0.8, 3.3), "dark", TORSO)
			box(Vector3(0, y - 1.6, z + 2.7), Vector3(1.6, 1.0, 0.6), "metal", TORSO)
		"glider": # both wings folded along the back, tips up
			box(Vector3(0, y, z + 0.4), Vector3(6.6, 9.0, 1.8), "dark", TORSO)
			box(Vector3(0, y - 1.0, z + 2.2), Vector3(1.5, 9.4, 1.5), "metal", TORSO)
			for k in [-1, 1]:
				var lean := Vector3(0, 0, -0.24 * k)
				box(Vector3(2.7 * k, y + 1.0, z + 1.8), Vector3(3.3, 13.0, 1.1), "white", TORSO, lean, 0.7)
				box(Vector3(4.5 * k, y + 8.3, z + 1.8), Vector3(2.6, 3.4, 1.3), "orange", TORSO, lean, 0.7)
				box(Vector3(2.35 * k, y - 0.6, z + 1.9), Vector3(3.7, 1.3, 1.3), "orange", TORSO, lean)
				box(Vector3(1.5 * k, y - 4.4, z + 1.9), Vector3(3.3, 1.6, 1.4), "dark", TORSO, lean)
		"jet":
			box(Vector3(0, y + 0.6, z + 0.2), Vector3(5.6, 7.6, 1.6), "dark", TORSO)
			for k in [-1, 1]:
				box(Vector3(2.5 * k, y + 0.8, z + 1.9), Vector3(3.9, 8.0, 3.9), "white", TORSO, Vector3.ZERO, 1.0, 0.9)
				box(Vector3(2.5 * k, y + 5.3, z + 1.9), Vector3(2.7, 1.4, 2.7), "grey", TORSO, Vector3.ZERO, 1.3, 0.9)
				box(Vector3(2.5 * k, y + 2.1, z + 1.9), Vector3(4.2, 1.0, 4.2), "orange", TORSO, Vector3.ZERO, 1.0, 0.7)
				box(Vector3(2.5 * k, y - 0.6, z + 3.95), Vector3(1.6, 2.8, 0.4), "blue", TORSO, Vector3.ZERO, 1.0, 0.1)
				box(Vector3(2.5 * k, y - 4.0, z + 1.9), Vector3(2.4, 2.0, 2.4), "grey", TORSO, Vector3.ZERO, 1.25, 0.5)
			box(Vector3(0, y + 3.6, z + 1.6), Vector3(2.2, 1.6, 1.6), "blue", TORSO)

## The see-through part of a helmet, drawn only for people who wear one.
func glass() -> ArrayMesh:
	var m := BoxMesh.new()
	m.size = Vector3(8.7, 7.2, 0.35) * (d.head / 8.0) * S
	var a := m.get_mesh_arrays()
	var at: Vector3 = (_hp(Vector3(0, 4.2, -4.85)) - rest[HEAD]) * S
	for i in a[Mesh.ARRAY_VERTEX].size(): a[Mesh.ARRAY_VERTEX][i] += at
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return out
