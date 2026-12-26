class_name FreighterLook
extends RefCounted
## Draws the inside of the freighter Halcyon from the numbers of freighter.gd: curved and layered walls with lights set
## into them, windows, ribs, door frames, furniture and screens. One mesh for each room and one for the corridors, light
## painted into the vertices, all with shaders/freighter.gdshader. Coordinates are the stage's own.

enum {PAINT, GLOW, LAMP, BLINK, FLOW, SCREEN}
## wall, its upper half, ribs, light strips, second light
const LOOKS := {
	"Bridge": ["#26304F", "#33406A", "#55608A", "#FFA63D", "#4FA8FF"], "Comms": ["#2B2750", "#3E3872", "#6A64A0", "#A98BFF", "#5CE1FF"],
	"Medbay": ["#8FA3BD", "#B9CCDF", "#DDE8F2", "#5CE1FF", "#7BE07B"], "Mess": ["#5A4238", "#86624A", "#B08A64", "#FFC46B", "#FFA63D"],
	"Quarters": ["#3A4668", "#54648C", "#8C7A6A", "#FFB45C", "#8B5CF6"], "Greenhouse": ["#3E5C54", "#6E9484", "#C9D8CC", "#B8F28A", "#FFD27A"],
	"Engine room": ["#33302F", "#4D4542", "#8A6A4A", "#FF8A3D", "#FFC46B"], "Coolant room": ["#22405C", "#2F5C80", "#6C8FA8", "#5CE1FF", "#4FA8FF"],
	"Cargo hold": ["#4A4C52", "#66686E", "#B28A3C", "#FFC46B", "#FFA63D"], "Airlock": ["#6E7686", "#98A2B4", "#A85A4C", "#FF6B5A", "#5CE1FF"],
	"Brig": ["#3A2E38", "#54404C", "#7A5A60", "#FF6B5A", "#FFA63D"], "": ["#2C3654", "#3D4A70", "#66719A", "#5CC8FF", "#FFA63D"]}
const FLOORS := {"Bridge": "#2B3454", "Comms": "#302D52", "Medbay": "#7C8CA6", "Mess": "#6E4C38", "Quarters": "#5E4A40", "Greenhouse": "#4C6E50",
	"Engine room": "#443B36", "Coolant room": "#24405A", "Cargo hold": "#55534C", "Airlock": "#5A6272", "Brig": "#43343F", "": "#303A5A"}
const DARK := Color("#141A2E")
const METAL := Color("#4A5472")
const PALE := Color("#C9D3EA")
const SEAT := Color("#2C3250")

var pos := PackedVector3Array()
var nor := PackedVector3Array()
var col := PackedColorArray()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()
var at := Transform3D() ## of whatever is drawn now

# ------------------------------------------------------------------ simple shapes
func _v(p: Vector3, n: Vector3, c: Color, k: Vector2, u := Vector2.ZERO) -> void:
	pos.append(p)
	nor.append(n)
	col.append(c if k.x > 0.5 else c * clampf(0.8 + 0.28 * n.y + 0.07 * n.x + 0.04 * n.z, 0.3, 1.1))
	uv.append(k)
	uv2.append(u)

## Four corners, seen from the side where they go round against the clock. ca: colour of the first two, cb: of the others.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb := Color.TRANSPARENT, k := PAINT, n := 0.0) -> void:
	if cb.a == 0.0: cb = ca
	a = at * a; b = at * b; c = at * c; d = at * d
	var up := (c - a).cross(d - b)
	if up.length_squared() < 1e-8: return
	up = up.normalized()
	var kk := Vector2(k, n)
	for e in [[a, ca, Vector2(0, 1)], [c, cb, Vector2(1, 0)], [b, ca, Vector2(1, 1)], [a, ca, Vector2(0, 1)], [d, cb, Vector2(0, 0)], [c, cb, Vector2(1, 0)]]: _v(e[0], up, e[1], kk, Vector2(e[2].x, 1.0 - e[2].y))

## The same, turned so that it is seen from a point.
func face(see: Vector3, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ca: Color, cb := Color.TRANSPARENT, k := PAINT) -> void:
	if (c - a).cross(d - b).dot(see - (a + c) / 2) >= 0: quad(a, b, c, d, ca, cb, k)
	else: quad(b, a, d, c, ca, cb, k)

func box(p: Vector3, s: Vector3, c: Color, k := PAINT, turn := Basis(), n := 0.0) -> void:
	var was := at
	at = at * Transform3D(turn, p)
	var h := s / 2
	for f in [[Vector3(0, 0, 1), Vector3(1, 0, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0)], [Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(-1, 0, 0), Vector3(0, 0, 1)]]:
		var o: Vector3 = f[0] * h
		var r: Vector3 = f[1] * h
		var u := Vector3(0, h.y, 0)
		quad(o - r - u, o + r - u, o + r + u, o - r + u, c * (0.86 if k == PAINT else 1.0), c, k, n)
	quad(Vector3(-h.x, h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z), c, c, k, n)
	quad(Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, -h.y, h.z), Vector3(-h.x, -h.y, h.z), c, c, k, n)
	at = was

func drum(p: Vector3, r: float, h: float, c: Color, k := PAINT, sides := 12, r2 := -1.0, turn := Basis()) -> void:
	if r2 < 0: r2 = r
	var was := at
	at = at * Transform3D(turn, p)
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var u := Vector3(sin(a), 0, cos(a))
		var w := Vector3(sin(b), 0, cos(b))
		quad(u * r, w * r, w * r2 + Vector3(0, h, 0), u * r2 + Vector3(0, h, 0), c * (0.8 if k == PAINT else 1.0), c, k)
		quad(u * r2 + Vector3(0, h, 0), w * r2 + Vector3(0, h, 0), Vector3(0, h, 0), Vector3(0, h, 0), c, c, k)
	at = was

func ring(p: Vector3, r0: float, r1: float, h: float, c: Color, k := PAINT, sides := 32) -> void:
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var u := Vector3(sin(a), 0, cos(a))
		var w := Vector3(sin(b), 0, cos(b))
		var y := Vector3(0, h, 0)
		quad(p + u * r1, p + w * r1, p + w * r1 + y, p + u * r1 + y, c, c, k)
		quad(p + w * r0, p + u * r0, p + u * r0 + y, p + w * r0 + y, c, c, k)
		quad(p + u * r1 + y, p + w * r1 + y, p + w * r0 + y, p + u * r0 + y, c, c, k)
		quad(p + u * r0, p + w * r0, p + w * r1, p + u * r1, c, c, k)

## A picture that moves: 0 wave, 1 bars, 2 radar, 3 text, 4 course, 5 heart.
func screen(p: Vector3, s: Vector2, turn: Basis, c: Color, what: int, frame := true) -> void:
	if frame: box(p - turn * Vector3(0, 0, 0.045), Vector3(s.x + 0.1, s.y + 0.1, 0.07), DARK, PAINT, turn)
	var r := turn * Vector3(s.x / 2, 0, 0)
	var u := turn * Vector3(0, s.y / 2, 0)
	quad(p - r - u, p + r - u, p + r + u, p - r + u, c, c, SCREEN, what)

func pipe(a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var d := (b - a).normalized()
	var x := d.cross(Vector3(0.3, 0.9, 0.2)).normalized()
	drum(a, r, a.distance_to(b), c, PAINT, 8, -1.0, Basis(x, d, x.cross(d)))

func mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	if pos.is_empty(): return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pos
	a[Mesh.ARRAY_NORMAL] = nor
	a[Mesh.ARRAY_COLOR] = col
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

# ------------------------------------------------------------------ rooms
## Points along the wall at equal steps: [place, inwards, angle].
static func _round(i: int, step: float) -> Array:
	var p := []
	for k in 721: p.append(Freighter.rim(i, TAU * k / 720.0))
	var l := 0.0
	for k in 720: l += p[k].distance_to(p[k + 1])
	var n := maxi(12, roundi(l / step))
	var out := []
	var gone := 0.0
	var k := 0
	for j in n:
		while gone + p[k].distance_to(p[k + 1]) < l * j / n:
			gone += p[k].distance_to(p[k + 1])
			k += 1
		var u: float = (l * j / n - gone) / maxf(1e-6, p[k].distance_to(p[k + 1]))
		var q: Vector2 = p[k].lerp(p[k + 1], u)
		var t: Vector2 = (p[(k + 3) % 720] - p[(k + 718) % 720]).normalized()
		out.append([q, Vector2(-t.y, t.x), TAU * (k + u) / 720.0])
	return out

static func _in_window(i: int, a: float) -> bool:
	for w in Freighter.WINDOWS: if w[0] == i and fposmod(rad_to_deg(a) - w[1], 360.0) <= w[2] - w[1]: return true
	return false

func room(i: int) -> void:
	var r: Array = Freighter.ROOMS[i]
	var look: Array = LOOKS[r[0]].map(func(x): return Color(x))
	var tall: float = r[6]
	var sill := 1.62 if i == 0 else 1.95
	# the wall from the floor up: [how far in, height, colour here, colour at the next, what]
	var rows := [[0.0, 1.0, DARK * 0.7, DARK, PAINT], [0.0, 1.3, METAL * 0.7, METAL, PAINT], [0.16, 1.36, look[0] * 0.8, look[0], PAINT], [0.16, sill, look[2] * 0.7, look[2] * 0.5, PAINT],
		[0.02, sill + 0.07, look[3], look[3], LAMP], [0.02, sill + 0.16, look[1] * 1.1, look[1] * 1.25, PAINT], [0.12, sill + 0.22, look[1] * 1.2, look[0] * 0.9, PAINT], [0.5, tall - 0.15, look[2] * 0.6, look[2] * 0.8, PAINT],
		[0.66, tall + 0.05, look[4], look[4], LAMP], [0.72, tall + 0.14, look[1] * 1.15, look[0] * 0.75, PAINT], [1.5, tall + 0.7, look[0] * 0.7, look[0] * 0.7, PAINT]]
	var q := _round(i, 0.5)
	var n := q.size()
	var p := func(k: int, d: float, y: float) -> Vector3:
		var e: Array = q[posmod(k, n)]
		return Vector3(e[0].x + e[1].x * d, y, e[0].y + e[1].y * d)
	var ribs := maxi(4, roundi(n / 5.0))
	var mid := Vector3(r[1], tall + 0.7, r[2])
	var see := Vector3(r[1], 2.4, r[2])
	for k in n:
		var m: Vector2 = (q[k][0] + q[(k + 1) % n][0]) / 2
		var door := Freighter.in_hall(m.x, m.y, 0.02) >= 0
		var glass := not door and _in_window(i, (q[k][2] + (q[(k + 1) % n][2] if k + 1 < n else TAU)) / 2)
		var tone := 1.0 if (k / 5) % 2 else 1.1 # plates
		for j in rows.size() - 1:
			if glass and j >= 4 and j < 7: continue
			var y0: float = rows[j][1]
			var y1: float = rows[j + 1][1]
			if door:
				if y1 <= 3.87: continue
				y0 = maxf(y0, 3.87)
			face(see, p.call(k + 1, rows[j][0], y0), p.call(k, rows[j][0], y0), p.call(k, rows[j + 1][0], y1), p.call(k + 1, rows[j + 1][0], y1), rows[j][2] * (tone if rows[j][4] == PAINT else 1.0), rows[j][3] * (tone if rows[j][4] == PAINT else 1.0), rows[j][4])
		if glass: # a deep frame
			face(see, p.call(k + 1, 0.16, sill), p.call(k, 0.16, sill), p.call(k, -0.5, sill + 0.05), p.call(k + 1, -0.5, sill + 0.05), look[2], look[2] * 0.6)
			face(see, p.call(k + 1, -0.3, tall - 0.05), p.call(k, -0.3, tall - 0.05), p.call(k, 0.5, tall - 0.15), p.call(k + 1, 0.5, tall - 0.15), look[2] * 0.7, look[2] * 0.5)
		# ceiling: a flat ring, a line of light, and plates in the middle
		var a: Vector3 = p.call(k, 1.5, tall + 0.7)
		var b: Vector3 = p.call(k + 1, 1.5, tall + 0.7)
		var plate := 1.0 if (k / 4) % 2 else 1.18
		face(see, b, a, mid.lerp(a, 0.72), mid.lerp(b, 0.72), look[0] * 1.5, look[1] * 1.5)
		face(see, mid.lerp(b, 0.72), mid.lerp(a, 0.72), mid.lerp(a, 0.67), mid.lerp(b, 0.67), look[3], look[3], LAMP)
		face(see, mid.lerp(b, 0.67), mid.lerp(a, 0.67), mid.lerp(a, 0.24), mid.lerp(b, 0.24), look[1] * 1.6 * plate, look[0] * 1.2 * plate)
		face(see, mid.lerp(b, 0.24), mid.lerp(a, 0.24), mid, mid, look[0], look[0] * 0.8)
		# floor: dark at the wall, a line of light, and plates that shine under the lamps
		var ground := Color(FLOORS[r[0]])
		var flat := mid - Vector3(0, tall + 0.7 - 1.004, 0)
		a = p.call(k, 0.0, 1.004)
		b = p.call(k + 1, 0.0, 1.004)
		var a1: Vector3 = p.call(k, 0.66, 1.004)
		var b1: Vector3 = p.call(k + 1, 0.66, 1.004)
		face(see, a, b, b1, a1, ground * 0.35, ground * 0.6)
		face(see, a1, b1, flat.lerp(b1, 0.72), flat.lerp(a1, 0.72), ground * 0.62 * plate, ground * 0.8 * plate)
		plate = 1.0 if (k / 6) % 2 else 0.9
		face(see, flat.lerp(a1, 0.71), flat.lerp(b1, 0.71), flat.lerp(b1, 0.36), flat.lerp(a1, 0.36), ground * 0.8 * plate, ground * 0.95 * plate)
		for seam in [[0.72, 0.71], [0.36, 0.352]]: face(see, flat.lerp(a1, seam[0]), flat.lerp(b1, seam[0]), flat.lerp(b1, seam[1]), flat.lerp(a1, seam[1]), ground * 0.4)
		face(see, flat.lerp(a1, 0.352), flat.lerp(b1, 0.352), flat, flat, ground * 0.95, ground)
		if not door: face(see, a1 + Vector3(0, 0.008, 0), b1 + Vector3(0, 0.008, 0), p.call(k + 1, 0.74, 1.012), p.call(k, 0.74, 1.012), look[3], look[3], LAMP)
		# the hull, for whoever looks out of another window
		var out0: Vector3 = p.call(k, -0.5, 0.2)
		var out1: Vector3 = p.call(k + 1, -0.5, 0.2)
		var up := Vector3(0, tall + 0.9, 0)
		var away := out0 + (out0 - Vector3(r[1], 0, r[2])) * 2.0
		if not glass and Freighter.in_hall(out0.x, out0.z, 0.3) < 0: face(away, out0, out1, out1 + up, out0 + up, METAL * 0.5, METAL * (1.1 if (k / 3) % 2 else 0.9))
	for e in ribs: # beams that follow the wall
		var k := roundi(float(e) * n / ribs) % n
		if Freighter.in_hall(q[k][0].x, q[k][0].y, 0.55) >= 0: continue
		var glass := _in_window(i, q[k][2])
		var side := Vector3(-q[k][1].y, 0, q[k][1].x) * (0.09 if glass else 0.2)
		var line := [[0.2, 1.0], [0.36, 1.3], [0.36, sill + 0.1], [0.3 if not glass else 0.2, sill + 0.22], [0.7, tall - 0.15], [0.92, tall + 0.1], [1.7, tall + 0.62]]
		if i > 0: line.append([minf(r[3], r[4]) * 0.33 + 0.6, tall + 0.66])
		for j in line.size() - 1:
			var a0: Vector3 = p.call(k, line[j][0], line[j][1])
			var a1: Vector3 = p.call(k, line[j + 1][0], line[j + 1][1])
			var b0: Vector3 = p.call(k, line[j][0] - 0.4, line[j][1])
			var b1: Vector3 = p.call(k, line[j + 1][0] - 0.4, line[j + 1][1])
			var c: Color = look[2] * (0.75 if j < 2 else (1.0 if j == 3 else 0.85))
			quad(a0 + side, a0 - side, a1 - side, a1 + side, c)
			quad(a0 - side, b0 - side, b1 - side, a1 - side, c * 0.8)
			quad(b0 + side, a0 + side, a1 + side, b1 + side, c * 0.8)
			if j in [1, 3] and not glass or j == 5: # a bar of light in the beam
				var inn: Vector3 = Vector3(q[k][1].x, 0, q[k][1].y) * 0.012 + Vector3(0, -0.012 if j == 5 else 0.0, 0)
				var s := side * 0.34
				var u0 := a0.lerp(a1, 0.12) + inn
				var u1 := a0.lerp(a1, 0.8) + inn
				quad(u0 + s, u0 - s, u1 - s, u1 + s, look[3 if j != 5 else 4], look[3 if j != 5 else 4], LAMP)
	for t in Freighter.THINGS: if Freighter.room_of(t[1] + 0.5, t[2] + 0.5) == i: thing(t, look)
	for j in Freighter.JOBS.size():
		var x: Array = Freighter.JOBS[j]
		if x[0] == r[0]:
			if x[2] == "carry": _goal(x, look)
			else: console(x[3], x[4], x[5], look, j)
		if x.size() > 6 and Freighter.room_of(x[6][1] + 0.5, x[6][2] + 0.5) == i: _store(x[6], look)
	for x in Freighter.PANELS: if x[1] == r[0]: panel(x, look)
	if i == 1: console(Freighter.LOG[0], Freighter.LOG[1], Freighter.LOG[2], look, 99)
	match r[0]:
		"Bridge":
			ring(Vector3(0.5, 5.55, -27.5), 2.6, 3.1, 0.35, look[2] * 0.7)
			ring(Vector3(0.5, 5.5, -27.5), 2.68, 3.02, 0.06, look[3], LAMP)
			ring(Vector3(0.5, 5.8, -27.5), 1.6, 1.85, 0.2, look[2] * 0.6)
			ring(Vector3(0.5, 5.76, -27.5), 1.65, 1.8, 0.05, look[4], LAMP)
			for a in 6: box(Vector3(0.5 + sin(a * TAU / 6) * 2.2, 6.1, -27.5 + cos(a * TAU / 6) * 2.2), Vector3(0.14, 0.9, 0.14), METAL)
			for s in [-1, 1]: for z in 2: screen(Vector3(0.5 + s * (9.35 - z * 0.55), 2.35, -26.4 + z * 2.0), Vector2(1.4, 0.8), Basis(Vector3.UP, -s * (PI / 2 - 0.12 + z * 0.2)) * Basis(Vector3.RIGHT, 0.1), look[4] if z else look[3], [1, 3][z] if s < 0 else [2, 5][z])
		"Engine room":
			for s in [-1, 1]: for z in [16.0, 23.0]: pipe(Vector3(0.5 + s * 2.2, 5.6, z), Vector3(0.5 + s * 6.4, 5.6, z), 0.22, look[2])
			for s in [-1, 1]: pipe(Vector3(0.5 + s * 5.2, 5.2, 14.5), Vector3(0.5 + s * 5.2, 5.2, 24.5), 0.16, Color("#7A4A34"))
		"Coolant room":
			for z in [12.0, 17.0]: pipe(Vector3(-20.0, 5.1, z), Vector3(-14.5, 5.1, z), 0.2, look[2])
			pipe(Vector3(-15, 5.1, 10.0), Vector3(-15, 5.1, 19.0), 0.26, PALE)
			for x in [-23.0, -12.3]: pipe(Vector3(x, 3.4, 11), Vector3(x, 3.4, 18), 0.12, look[3])
		"Greenhouse":
			for x in [19.5, 21.5]: box(Vector3(x, 4.4, -4.0), Vector3(0.3, 0.12, 4.6), Color("#FFE8FF"), LAMP)
		"Brig": for k in 5: box(Vector3(-4.9, 2.2, 5.3 + k * 0.6), Vector3(0.05, 2.3, 0.05), look[3], GLOW)
		"Airlock":
			ring(Vector3(8.5, 1.013, 6.5), 1.0, 1.12, 0.01, Color("#FFC46B"), GLOW)

# ------------------------------------------------------------------ corridors
func halls() -> void:
	var look: Array = LOOKS[""].map(func(x): return Color(x))
	var rows := [[0.0, 1.0, DARK * 0.7, DARK, PAINT], [0.0, 1.28, METAL * 0.7, METAL, PAINT], [0.1, 1.34, look[0] * 0.85, look[0], PAINT], [0.1, 1.98, look[3], look[3], LAMP],
		[0.1, 2.08, look[1] * 1.25, look[1], PAINT], [0.24, 2.85, look[1] * 0.9, look[0] * 0.8, PAINT], [0.85, 3.5, look[0] * 0.7, look[0] * 0.6, PAINT]]
	for h in Freighter.HALLS.size():
		var r: Array = Freighter.HALLS[h]
		var long: bool = r[3] - r[1] > r[2] - r[0]
		var a := float(r[1] if long else r[0])
		var b := float(r[3] + 1 if long else r[2] + 1)
		var side := float(r[0] if long else r[1])
		var n := roundi((b - a) * 2)
		var pt := func(t: float, d: float, y: float) -> Vector3: return Vector3(side + d, y, t) if long else Vector3(t, y, side + d)
		for k in n:
			var t0 := a + k * 0.5
			var t1 := t0 + 0.5
			var c: Vector3 = pt.call(t0 + 0.25, 1.5, 0.0)
			if Freighter.room_of(c.x, c.z) < 0:
				var lamp := k % 5 in [1, 2, 3]
				var ground := Color(FLOORS[""]) * (1.0 if (k / 3) % 2 else 0.9)
				var see := c + Vector3(0, 2, 0)
				for z in [[0.85, 1.25, false], [1.25, 1.75, lamp], [1.75, 2.15, false]]:
					face(see, pt.call(t0, z[0], 3.5), pt.call(t1, z[0], 3.5), pt.call(t1, z[1], 3.5), pt.call(t0, z[1], 3.5), Color("#CFE6FF") if z[2] else look[0], Color.TRANSPARENT, LAMP if z[2] else PAINT)
				for z in [[0.0, 0.5, 0.45, 0.6], [0.5, 1.5, 0.75, 0.95], [1.5, 2.5, 0.95, 0.75], [2.5, 3.0, 0.6, 0.45]]:
					face(see, pt.call(t0, z[0], 1.003), pt.call(t1, z[0], 1.003), pt.call(t1, z[1], 1.003), pt.call(t0, z[1], 1.003), ground * z[2], ground * z[3])
			for far in [false, true]:
				var edge: Vector3 = pt.call(t0 + 0.25, 3.0 if far else 0.0, 0.0)
				if Freighter.room_of(edge.x, edge.z) >= 0: continue
				var other := false
				for i in Freighter.HALLS.size(): if i != h:
					var o: Array = Freighter.HALLS[i]
					if edge.x > o[0] - 0.05 and edge.x < o[2] + 1.05 and edge.z > o[1] - 0.05 and edge.z < o[3] + 1.05: other = true
				var w := func(t: float, d: float, y: float) -> Vector3: return pt.call(t, 3.0 - d if far else d, y)
				var see := c + Vector3(0, 2, 0)
				if other: # another corridor begins here
					if Freighter.room_of(c.x, c.z) < 0: face(see, w.call(t0, 0.0, 3.5), w.call(t1, 0.0, 3.5), w.call(t1, 0.85, 3.5), w.call(t0, 0.85, 3.5), look[0])
					continue
				for j in rows.size() - 1: face(see, w.call(t0, rows[j][0], rows[j][1]), w.call(t1, rows[j][0], rows[j][1]), w.call(t1, rows[j + 1][0], rows[j + 1][1]), w.call(t0, rows[j + 1][0], rows[j + 1][1]), rows[j][2], rows[j][3], rows[j][4])
				face(edge + (edge - c) * 4.0, w.call(t0, -0.3, 0.2), w.call(t1, -0.3, 0.2), w.call(t1, -0.3, 4.0), w.call(t0, -0.3, 4.0), METAL * 0.5, METAL)
				if k % 6 == 3: # a rib
					var m := t0 + 0.25
					for z in [[0.12, 1.0, 0.12, 2.9], [0.12, 2.9, 0.75, 3.5]]:
						var p0: Vector3 = w.call(m, z[0], z[1])
						var p1: Vector3 = w.call(m, z[2], z[3])
						var mid := (p0 + p1) / 2
						var tilt := atan2(z[2] - z[0], z[3] - z[1]) * (1 if far else -1)
						box(mid, Vector3(0.3, p0.distance_to(p1) + 0.1, 0.34) if long else Vector3(0.34, p0.distance_to(p1) + 0.1, 0.3), look[2] * 0.85, PAINT, Basis(Vector3.BACK, tilt) if long else Basis(Vector3.RIGHT, -tilt))
					var bar: Vector3 = w.call(m, 0.29, 2.45)
					box(bar, Vector3(0.03, 0.7, 0.1) if long else Vector3(0.1, 0.7, 0.03), look[4], LAMP)
	for e in Freighter.doors(): frame(e.at + Vector3(e.dir.x, 0, e.dir.y) * 0.28, e.dir, LOOKS[Freighter.ROOMS[e.room][0]])
	for r in Freighter.HALLS: # where a corridor meets another one
		var long: bool = r[3] - r[1] > r[2] - r[0]
		for back in [false, true]:
			var p := Vector3(r[0] + 1.5, 1, r[3] + 1 if back else r[1]) if long else Vector3(r[2] + 1 if back else r[0], 1, r[1] + 1.5)
			if Freighter.room_of(p.x, p.z) < 0: frame(p, Vector2(0, 1) if long else Vector2(1, 0), LOOKS[""])

## The frame of a door, across the way.
func frame(p: Vector3, dir: Vector2, look: Array) -> void:
	var was := at
	at = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), Vector3(p.x, 0, p.z))
	var c := Color(look[2])
	for s in [-1, 1]:
		box(Vector3(s * 1.52, 2.1, 0), Vector3(0.34, 2.3, 0.9), c * 0.8)
		box(Vector3(s * 1.5, 1.2, 0), Vector3(0.42, 0.4, 1.0), METAL)
		box(Vector3(s * 1.2, 3.12, 0), Vector3(0.95, 0.3, 0.9), c * 0.8, PAINT, Basis(Vector3.BACK, -s * 0.72))
		box(Vector3(s * 1.34, 2.05, 0), Vector3(0.03, 1.2, 0.12), Color(look[3]), LAMP)
	box(Vector3(0, 3.62, 0), Vector3(3.3, 0.5, 0.9), c * 0.7)
	for s in [-1, 1]: box(Vector3(s * 1.95, 2.6, -0.34), Vector3(0.8, 3.4, 0.08), Color(look[0])) # no gap to the curved wall
	box(Vector3(0, 3.95, -0.34), Vector3(4.6, 0.8, 0.08), Color(look[0]))
	for s in [-1, 1]: box(Vector3(0, 3.52, s * 0.46), Vector3(1.5, 0.1, 0.03), Color(look[3]), LAMP)
	at = was

# ------------------------------------------------------------------ what stands there
static func _turn(face: int) -> Basis: return Basis(Vector3.UP, [PI, PI / 2, 0.0, -PI / 2][face])

const PICTURE := {"route": 4, "code": 3, "gauge": 0, "cables": 1, "sort": 1}
## A desk with a slanted keyboard, a big screen and a second one of light above it.
func console(x: int, z: int, face: int, look: Array, n: int) -> void:
	var was := at
	at = Transform3D(_turn(face), Vector3(x + 0.5, 1, z + 0.5))
	var kind: String = Freighter.JOBS[n][2] if n < 99 else "log"
	box(Vector3(0, 0.36, -0.12), Vector3(0.94, 0.72, 0.56), METAL * 0.8)
	box(Vector3(0, 0.08, 0.1), Vector3(1.04, 0.16, 0.8), DARK)
	box(Vector3(0, 0.79, 0.08), Vector3(1.16, 0.12, 0.8), look[2] * 0.9, PAINT, Basis(Vector3.RIGHT, 0.18))
	box(Vector3(0, 0.9, 0.12), Vector3(0.8, 0.03, 0.34), Color("#0D1730"), PAINT, Basis(Vector3.RIGHT, 0.18))
	for i in 5: box(Vector3(-0.32 + i * 0.16, 0.915, 0.14), Vector3(0.1, 0.03, 0.09), [look[3], look[4], PALE][i % 3], BLINK if i % 2 else GLOW, Basis(Vector3.RIGHT, 0.18), 0.1 + i * 0.13)
	screen(Vector3(0, 1.32, -0.26), Vector2(1.06, 0.72), Basis(Vector3.RIGHT, -0.16), Color(StowawayProps.KIND.get(kind, "#A98BFF")), PICTURE.get(kind, 3))
	for s in [-1, 1]: box(Vector3(s * 0.62, 1.05, -0.12), Vector3(0.08, 0.7, 0.3), look[2] * 0.7, PAINT, Basis(Vector3.RIGHT, -0.16))
	at = was

## Something that breaks: a switch box, a valve wheel, a helm or a relay.
func panel(p: Array, look: Array) -> void:
	var was := at
	at = Transform3D(_turn(p[4]), Vector3(p[2] + 0.5, 1, p[3] + 0.5))
	box(Vector3(0, 0.75, -0.2), Vector3(0.96, 1.5, 0.46), METAL * 0.75)
	box(Vector3(0, 1.62, -0.2), Vector3(1.06, 0.14, 0.56), look[2] * 0.8)
	match p[0]:
		"lights": for i in 5: box(Vector3(-0.32 + i * 0.16, 1.0, 0.06), Vector3(0.08, 0.3, 0.1), [Color("#FFA63D"), PALE][i % 2])
		"leak":
			ring_up(Vector3(0, 1.0, 0.12), 0.24, 0.32, Color("#FF6B5A"))
			for i in 3: box(Vector3(0, 1.0, 0.12), Vector3(0.58, 0.06, 0.05), Color("#C8503C"), PAINT, Basis(Vector3.BACK, i * PI / 3))
		"course":
			screen(Vector3(0, 1.18, 0.045), Vector2(0.8, 0.5), Basis(), look[4], 4)
			for s in [-1, 1]: box(Vector3(s * 0.26, 0.78, 0.2), Vector3(0.08, 0.3, 0.08), Color("#FFA63D"), PAINT, Basis(Vector3.RIGHT, 0.3))
		"comms":
			screen(Vector3(0, 1.2, 0.045), Vector2(0.8, 0.4), Basis(), look[4], 0)
			for i in 6: box(Vector3(-0.3 + i * 0.12, 0.8, 0.05), Vector3(0.07, 0.07, 0.04), [look[3], Color("#7BE07B")][i % 2], BLINK, Basis(), 0.15 * i)
	at = was

func ring_up(p: Vector3, r0: float, r1: float, c: Color) -> void:
	for i in 14:
		var a := TAU * i / 14
		var b := TAU * (i + 1) / 14
		var u := Vector3(cos(a), sin(a), 0)
		var w := Vector3(cos(b), sin(b), 0)
		quad(p + u * r0, p + u * r1, p + w * r1, p + w * r0, c)
		quad(p + u * r1, p + u * r1 - Vector3(0, 0, 0.1), p + w * r1 - Vector3(0, 0, 0.1), p + w * r1, c * 0.7)

## Where a thing to carry waits, and where it belongs.
func _store(f: Array, look: Array) -> void:
	var was := at
	at = Transform3D(_turn(f[3]), Vector3(f[1] + 0.5, 1, f[2] + 0.5))
	box(Vector3(0, 0.42, -0.05), Vector3(0.98, 0.84, 0.8), METAL * 0.8)
	box(Vector3(0, 0.9, -0.02), Vector3(1.08, 0.12, 0.92), look[2] * 0.9)
	box(Vector3(0, 0.62, 0.37), Vector3(0.6, 0.08, 0.02), look[3], LAMP)
	carried(f[0], Vector3(0.22, 0.96, 0), 1.0)
	carried(f[0], Vector3(-0.22, 0.96, -0.08), 1.0)
	at = was
func _goal(x: Array, look: Array) -> void:
	var was := at
	at = Transform3D(_turn(x[5]), Vector3(x[3] + 0.5, 1, x[4] + 0.5))
	box(Vector3(0, 0.5, -0.05), Vector3(0.96, 1.0, 0.76), METAL * 0.7)
	box(Vector3(0, 0.95, 0.1), Vector3(1.06, 0.1, 0.9), look[2] * 0.9)
	ring(Vector3(0, 1.0, 0.1), 0.2, 0.28, 0.05, look[3], LAMP, 16)
	screen(Vector3(0, 1.38, -0.3), Vector2(0.8, 0.44), Basis(Vector3.RIGHT, -0.12), look[4], 1)
	at = was

func carried(what: String, p: Vector3, k: float) -> void:
	match what:
		"water":
			drum(p, 0.13 * k, 0.24 * k, Color("#4FA8FF"), PAINT, 10)
			box(p + Vector3(0.18, 0.18, 0) * k, Vector3(0.16, 0.05, 0.05) * k, PALE, PAINT, Basis(Vector3.BACK, 0.6))
		"soup":
			drum(p, 0.12 * k, 0.12 * k, PALE, PAINT, 12, 0.17 * k)
			drum(p + Vector3(0, 0.1, 0) * k, 0.145 * k, 0.025 * k, Color("#FF9A4A"), GLOW, 12)
		"cell":
			drum(p, 0.13 * k, 0.4 * k, METAL, PAINT, 10)
			drum(p + Vector3(0, 0.1, 0) * k, 0.14 * k, 0.2 * k, Color("#FF8A3D"), FLOW, 10)
		_:
			drum(p, 0.15 * k, 0.36 * k, PALE, PAINT, 10)
			for i in 3: drum(p + Vector3(0, 0.06 + i * 0.1, 0) * k, 0.16 * k, 0.04 * k, Color("#5CE1FF"), GLOW, 10)

func thing(t: Array, look: Array) -> void:
	var was := at
	at = Transform3D(_turn(t[6]) if t[6] else Basis(), Vector3(t[1] + t[3] / 2.0, 1, t[2] + t[4] / 2.0))
	match t[0]:
		"nav":
			drum(Vector3(0, 0, 0), 1.0, 0.7, METAL * 0.7, PAINT, 8, 0.7)
			drum(Vector3(0, 0.62, 0), 1.35, 0.2, look[2] * 0.8, PAINT, 16, 1.55)
			ring(Vector3(0, 0.8, 0), 1.38, 1.6, 0.1, look[2], PAINT, 24)
			ring(Vector3(0, 0.84, 0), 1.3, 1.36, 0.05, look[3], LAMP, 24)
			drum(Vector3(0, 0.78, 0), 1.3, 0.03, Color("#123A66"), FLOW, 24)
			for a in 8: box(Vector3(sin(a * TAU / 8) * 1.5, 0.9, cos(a * TAU / 8) * 1.5), Vector3(0.18, 0.03, 0.1), [look[3], look[4]][a % 2], BLINK, Basis(Vector3.UP, a * TAU / 8), a * 0.11)
		"captain", "pilot":
			var big := 1.2 if t[0] == "captain" else 1.0
			if t[0] == "captain":
				drum(Vector3(0, 0, 0), 0.62, 0.14, look[2] * 0.7, PAINT, 16)
				ring(Vector3(0, 0.02, 0), 0.62, 0.66, 0.05, look[3], LAMP, 16)
			drum(Vector3(0, 0, 0.1), 0.12, 0.45, METAL, PAINT, 8)
			box(Vector3(0, 0.5, 0.1), Vector3(0.62, 0.14, 0.6) * big, SEAT)
			box(Vector3(0, 0.98, 0.42), Vector3(0.6, 0.9, 0.14) * big, SEAT, PAINT, Basis(Vector3.RIGHT, 0.14))
			box(Vector3(0, 1.52, 0.5), Vector3(0.36, 0.22, 0.14) * big, SEAT * 1.3, PAINT, Basis(Vector3.RIGHT, 0.14))
			for s in [-1, 1]:
				box(Vector3(s * 0.36 * big, 0.72, 0.12), Vector3(0.1, 0.08, 0.5) * big, look[2])
				box(Vector3(s * 0.31 * big, 1.0, 0.345), Vector3(0.03, 0.7, 0.03) * big, look[3], LAMP, Basis(Vector3.RIGHT, 0.14))
		"rack":
			box(Vector3(0, 1.45, 0), Vector3(0.96, 2.9, 0.9), DARK * 1.3)
			for i in 9: for k in 4: box(Vector3(-0.3 + k * 0.2, 0.35 + i * 0.28, 0.46), Vector3(0.12, 0.05, 0.03), [look[3], look[4], Color("#7BE07B")][(i * 3 + k) % 3], BLINK, Basis(), fposmod(i * 0.17 + k * 0.31, 1.0))
		"dish":
			drum(Vector3(0, 0, 0), 0.36, 0.5, METAL, PAINT, 10)
			drum(Vector3(0, 1.0, 0), 0.1, 0.5, PALE, PAINT, 10, 0.55, Basis(Vector3.RIGHT, 0.5))
			drum(Vector3(0, 0.45, 0), 0.08, 0.7, PALE, PAINT, 6)
		"pod":
			box(Vector3(0, 0.3, 0), Vector3(1.8, 0.6, 0.9), PALE)
			drum(Vector3(0, 0.55, -0.45), 0.42, 0.9, look[3] * 0.8, FLOW, 12, -1.0, Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, 0.0))
			box(Vector3(-0.8, 0.9, 0), Vector3(0.24, 0.7, 0.8), PALE * 0.9)
			screen(Vector3(0.0, 1.45, -0.3), Vector2(0.9, 0.45), Basis(Vector3.RIGHT, -0.1), Color("#7BE07B"), 5)
		"bed", "cot":
			var l: float = maxf(t[3], t[4])
			at = Transform3D(Basis(Vector3.UP, 0.0 if t[3] > t[4] else PI / 2), at.origin)
			box(Vector3(0, 0.25, 0), Vector3(l - 0.1, 0.3, 0.86), METAL)
			box(Vector3(0, 0.46, 0), Vector3(l - 0.16, 0.16, 0.8), PALE if t[0] == "bed" else look[2])
			box(Vector3(l / 2 - 0.35, 0.58, 0), Vector3(0.4, 0.14, 0.6), Color.WHITE * 0.95)
			box(Vector3(-0.3, 0.56, 0), Vector3(l * 0.5, 0.06, 0.84), look[3] * 0.6)
		"shelf":
			box(Vector3(0, 1.4, -0.3), Vector3(0.96, 2.8, 0.2), look[2] * 0.7)
			for i in 4:
				box(Vector3(0, 0.3 + i * 0.68, 0), Vector3(0.96, 0.06, 0.7), PALE * 0.8)
				for k in 3: drum(Vector3(-0.28 + k * 0.28, 0.33 + i * 0.68, 0.05), 0.09, 0.26, [look[3], look[4], Color("#FF8FB0")][(i + k) % 3] * 0.85, PAINT, 8)
		"stove":
			box(Vector3(0, 0.45, 0), Vector3(0.96, 0.9, 0.86), PALE * 0.8)
			for k in 2: drum(Vector3(-0.22 + k * 0.44, 0.9, 0), 0.17, 0.03, Color("#FF6B3A"), GLOW, 10)
			drum(Vector3(0.22, 0.93, 0), 0.19, 0.24, METAL, PAINT, 10)
		"counter":
			box(Vector3(0, 0.42, 0), Vector3(t[3] - 0.02, 0.84, 0.84), look[0])
			box(Vector3(0, 0.88, 0.02), Vector3(t[3] + 0.04, 0.1, 0.94), PALE * 0.9)
			drum(Vector3(0.1, 0.93, 0), 0.12, 0.3, Color("#C8503C"), PAINT, 8, 0.08)
		"fridge":
			box(Vector3(0, 0.95, 0), Vector3(0.94, 1.9, 0.84), PALE * 0.85)
			box(Vector3(-0.3, 1.1, 0.44), Vector3(0.05, 0.7, 0.05), METAL)
			box(Vector3(0.12, 1.4, 0.43), Vector3(0.4, 0.2, 0.02), look[4], GLOW)
		"dinner":
			drum(Vector3(0, 0, 0), 0.4, 0.08, METAL, PAINT, 10)
			drum(Vector3(0, 0, 0), 0.1, 0.72, METAL, PAINT, 8)
			drum(Vector3(0, 0.7, 0), 0.82, 0.1, look[2], PAINT, 16)
			for a in 3: drum(Vector3(sin(a * 2.1 + t[1]) * 0.45, 0.8, cos(a * 2.1 + t[1]) * 0.45), 0.1, 0.07, [PALE, Color("#FF9A4A"), Color("#7BE07B")][a], PAINT, 8, 0.14)
			drum(Vector3(0, 0.8, 0), 0.05, 0.16, look[3], GLOW, 6)
			for a in 4: # stools at the corners
				var p := Vector3(sin(a * PI / 2 + PI / 4), 0, cos(a * PI / 2 + PI / 4)) * 1.12
				drum(p, 0.05, 0.42, METAL, PAINT, 6)
				drum(p + Vector3(0, 0.4, 0), 0.22, 0.1, look[4] * 0.7, PAINT, 10)
		"bunk":
			at = Transform3D(Basis(Vector3.UP, PI / 2), at.origin)
			for y in [0.0, 1.35]:
				box(Vector3(0, 0.3 + y, 0), Vector3(1.96, 0.14, 0.96), look[2])
				box(Vector3(0, 0.44 + y, 0), Vector3(1.84, 0.16, 0.84), PALE)
				box(Vector3(-0.2, 0.54 + y, 0), Vector3(1.2, 0.08, 0.88), [look[3], look[4]][int(y > 0)] * 0.6)
				box(Vector3(0.7, 0.58 + y, 0), Vector3(0.34, 0.14, 0.6), Color.WHITE * 0.95)
				box(Vector3(0.2, 1.22 + y, 0.42), Vector3(0.8, 0.04, 0.05), look[3], LAMP)
			for x in [-0.95, 0.95]: box(Vector3(x, 1.45, 0), Vector3(0.08, 2.9, 0.98), look[2] * 0.7)
		"locker", "suits":
			box(Vector3(0, t[5] * 0.48, 0), Vector3(0.94, t[5] * 0.96, 0.8), METAL * 0.9)
			for s in [-1, 1]: box(Vector3(s * 0.23, t[5] * 0.48, 0.41), Vector3(0.42, t[5] * 0.88, 0.04), look[2] * 0.75)
			box(Vector3(0.0, t[5] * 0.8, 0.44), Vector3(0.5, 0.05, 0.02), look[3], LAMP)
		"sofa":
			box(Vector3(0, 0.25, 0), Vector3(0.96, 0.4, 0.8), look[4] * 0.5)
			box(Vector3(0, 0.7, 0.34), Vector3(0.96, 0.6, 0.18), look[4] * 0.6)
		"bed_soil":
			box(Vector3(0, 0.32, 0), Vector3(t[3] - 0.04, 0.64, t[4] - 0.04), PALE * 0.75)
			box(Vector3(0, 0.62, 0), Vector3(t[3] - 0.16, 0.1, t[4] - 0.16), Color("#4A3226"))
			box(Vector3(t[3] * 0.5, 0.3, 0), Vector3(0.02, 0.08, t[4] - 0.4), look[3], LAMP)
			var rng := RandomNumberGenerator.new()
			rng.seed = t[1] * 7 + t[2]
			for k in int(t[3] * t[4] * 5):
				var p := Vector3(rng.randf_range(-0.36, 0.36) * t[3], 0.66, rng.randf_range(-0.46, 0.46) * t[4])
				var high := rng.randf_range(0.2, 0.75)
				var green := Color("#5FAE4A").lerp(Color("#9ADB62"), rng.randf())
				box(p + Vector3(0, high / 2, 0), Vector3(0.05, high, 0.05), green * 0.8)
				for l in 3: box(p + Vector3(rng.randf_range(-0.1, 0.1), high * (0.4 + l * 0.25), rng.randf_range(-0.1, 0.1)), Vector3(0.24, 0.04, 0.13), green, PAINT, Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, 0.4))
				if rng.randf() < 0.6: box(p + Vector3(0, high + 0.05, 0), Vector3.ONE * 0.15, [Color("#FF6B5A"), Color("#FFC46B"), Color("#C98BFF"), Color("#FF8FC8")][rng.randi() % 4], PAINT, Basis(Vector3.UP, rng.randf()))
		"tree":
			drum(Vector3(0, 0, 0), 0.42, 0.5, look[2], PAINT, 10, 0.5)
			drum(Vector3(0, 0.4, 0), 0.13, 2.2, Color("#6B4A34"), PAINT, 7, 0.08)
			for a in 6: box(Vector3(sin(a * 1.9) * 0.45, 2.3 + (a % 3) * 0.32, cos(a * 1.9) * 0.45), Vector3.ONE * (0.75 - (a % 3) * 0.1), Color("#5FAE4A").lerp(Color("#A6E070"), a / 6.0), PAINT, Basis(Vector3.UP, a))
		"reactor":
			drum(Vector3(0, 0, 0), 2.45, 0.35, METAL * 0.7, PAINT, 8, 2.3)
			ring(Vector3(0, 0.36, 0), 1.9, 2.0, 0.03, look[3], LAMP, 24)
			drum(Vector3(0, 0.35, 0), 1.6, 0.8, look[2], PAINT, 12, 1.15)
			drum(Vector3(0, 1.1, 0), 0.85, 3.3, look[3], FLOW, 16)
			drum(Vector3(0, 4.3, 0), 1.15, 1.4, look[2], PAINT, 12, 1.7)
			for y in [1.7, 2.7, 3.7]: ring(Vector3(0, y, 0), 0.95, 1.2, 0.2, METAL, PAINT, 16)
			for a in 4:
				var p := Vector3(sin(a * PI / 2 + PI / 4), 0, cos(a * PI / 2 + PI / 4))
				box(p * 1.45 + Vector3(0, 2.6, 0), Vector3(0.3, 4.6, 0.3), METAL * 0.9, PAINT, Basis(Vector3.UP, a * PI / 2 + PI / 4))
				box(p * 1.62 + Vector3(0, 2.4, 0), Vector3(0.1, 1.8, 0.03), look[4], LAMP, Basis(Vector3.UP, a * PI / 2 + PI / 4))
		"tank":
			drum(Vector3(0, 0, 0), 0.95, 0.4, METAL * 0.8, PAINT, 12)
			drum(Vector3(0, 0.4, 0), 0.78, 2.7, look[3] * 0.85, FLOW, 16)
			drum(Vector3(0, 3.05, 0), 0.95, 0.5, look[2], PAINT, 12, 0.6)
			for a in 6: box(Vector3(sin(a * TAU / 6) * 0.84, 1.7, cos(a * TAU / 6) * 0.84), Vector3(0.1, 2.8, 0.1), look[2] * 0.8, PAINT, Basis(Vector3.UP, a * TAU / 6))
			ring(Vector3(0, 1.6, 0), 0.8, 0.9, 0.12, look[2], PAINT, 16)
			pipe(Vector3(0, 3.4, 0), Vector3(0, 4.4, 0), 0.2, look[2])
		"pump":
			at = Transform3D(Basis(), at.origin)
			box(Vector3(0, 0.4, 0), Vector3(0.9, 0.8, 1.9), METAL)
			drum(Vector3(0, 0.8, -0.4), 0.34, 0.9, look[2], PAINT, 10)
			drum(Vector3(0, 0.8, 0.45), 0.26, 0.6, look[3], FLOW, 10)
			screen(Vector3(-0.47, 0.5, 0), Vector2(0.8, 0.4), Basis(Vector3.UP, -PI / 2), look[4], 1)
		"crates":
			for x in t[3]: for z in t[4]: for y in t[5] - ((x + z) % 2 if t[5] > 1 else 0):
				var c: Color = [Color("#B28A3C"), Color("#5E7FA8"), Color("#8A5A44"), Color("#6E7A86")][(x * 3 + z * 5 + y * 7 + t[1]) & 3]
				var o := Vector3(x - t[3] / 2.0 + 0.5, y + 0.49, z - t[4] / 2.0 + 0.5)
				box(o, Vector3(0.94, 0.94, 0.94), c)
				for s in [-0.33, 0.33]: box(o + Vector3(0, s, 0), Vector3(0.98, 0.1, 0.98), c * 0.65)
				box(o + Vector3(0.2, 0.02, 0.48), Vector3(0.24, 0.16, 0.02), look[3], GLOW)
	at = was

# ------------------------------------------------------------------ pictures of light
## The whole ship over the table on the bridge. Rooms are numbered, so that one of them can turn red.
func hologram() -> void:
	const K := 0.042
	var o := Freighter.TABLE + Vector3(0, 1.15, 0)
	var put := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col_: Color, strong: float, n: int) -> void:
		for e in [a, c, b, a, d, c]:
			pos.append(e)
			nor.append(Vector3.UP)
			col.append(col_)
			uv.append(Vector2(strong, n))
			uv2.append(Vector2.ZERO)
	var spot := func(x: float, z: float, y := 0.0) -> Vector3: return o + Vector3((x - 0.5) * K, y, (z + 4.0) * K)
	var blue := Color("#5CC8FF")
	for i in Freighter.ROOMS.size():
		var q := _round(i, 1.6)
		var m := Vector2(Freighter.ROOMS[i][1], Freighter.ROOMS[i][2])
		var h: float = Freighter.ROOMS[i][6] * K
		for k in q.size():
			var a: Vector2 = q[k][0]
			var b: Vector2 = q[(k + 1) % q.size()][0]
			put.call(spot.call(a.x, a.y), spot.call(b.x, b.y), spot.call(b.x, b.y, h), spot.call(a.x, a.y, h), blue, 0.85, i)
			put.call(spot.call(a.x, a.y), spot.call(b.x, b.y), spot.call(m.x, m.y), spot.call(m.x, m.y), blue, 0.28, i)
	for r in Freighter.HALLS: put.call(spot.call(r[0], r[1]), spot.call(r[2] + 1, r[1]), spot.call(r[2] + 1, r[3] + 1), spot.call(r[0], r[3] + 1), blue, 0.3, -1)
	for a in 24: # the beam it stands in
		var u := Vector3(sin(TAU * a / 24), 0, cos(TAU * a / 24))
		var w := Vector3(sin(TAU * (a + 1) / 24), 0, cos(TAU * (a + 1) / 24))
		put.call(Freighter.TABLE + Vector3(0, 0.85, 0) + u * 1.2, Freighter.TABLE + Vector3(0, 0.85, 0) + w * 1.2, o + w * 1.5, o + u * 1.5, blue, 0.05, -1)

# ------------------------------------------------------------------ all of it
static var _made: Array = []
static var _wait: Array = []
static var _task := 0
## Calls back with a mesh for each room, one for the corridors and the hologram. Drawn once, beside the game, then kept.
static func make(then: Callable) -> void:
	if _made: return then.call(_made)
	_wait.append(then)
	if _wait.size() > 1: return
	Freighter.plan()
	Freighter.doors()
	var n := Freighter.ROOMS.size()
	var out := []
	out.resize(n + 2)
	_task = WorkerThreadPool.add_group_task(func(i: int) -> void:
		var l := FreighterLook.new()
		if i < n: l.room(i)
		elif i == n: l.halls()
		else: l.hologram()
		(func() -> void:
			out[i] = l.mesh()
			if out.any(func(m): return m == null): return
			WorkerThreadPool.wait_for_group_task_completion(_task)
			_made = out
			for t in _wait: t.call(out)
			_wait = []).call_deferred(), n + 2)

static var _small := {}
static func thing_mesh(what: String) -> ArrayMesh: ## something one can carry
	if not _small.has(what):
		var l := FreighterLook.new()
		l.carried(what, Vector3.ZERO, 1.25)
		_small[what] = l.mesh()
	return _small[what]

## Half of a door that is locked, or half of the bars of the Brig. It fills x from 0 to -1.5.
static func leaf(bars: bool) -> ArrayMesh:
	var k := "bars" if bars else "leaf"
	if not _small.has(k):
		var l := FreighterLook.new()
		if bars:
			for i in 5: l.box(Vector3(-0.15 - i * 0.3, 2.2, 0), Vector3(0.07, 2.4, 0.07), PALE)
			for y in [1.5, 2.9]: l.box(Vector3(-0.75, y, 0), Vector3(1.5, 0.08, 0.1), METAL)
			l.box(Vector3(-0.1, 2.2, 0), Vector3(0.05, 0.4, 0.12), Color("#FF6B5A"), GLOW)
		else:
			l.box(Vector3(-0.76, 2.25, 0), Vector3(1.5, 2.5, 0.22), METAL)
			l.box(Vector3(-0.76, 1.5, 0), Vector3(1.3, 0.7, 0.28), METAL * 0.75)
			l.box(Vector3(-0.76, 2.75, 0), Vector3(1.3, 0.8, 0.28), METAL * 0.75)
			l.box(Vector3(-0.06, 2.25, 0), Vector3(0.08, 2.4, 0.26), Color("#FFC46B"))
			l.box(Vector3(-0.5, 2.12, 0), Vector3(0.7, 0.1, 0.3), Color("#FF5A4A"), BLINK, Basis(), 0.6)
		_small[k] = l.mesh()
	return _small[k]
