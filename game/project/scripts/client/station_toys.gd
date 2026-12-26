class_name StationToys
extends RefCounted
## The shapes of everything that moves in the station: plain coloured boxes, with a note on each how it moves (see station_mover.gdshader).
## Forwards is -Z. One mesh per kind, shared by all its copies.

const STILL := 0
const SPIN := 1
const EYES := 2
const FIN := 3
const FISH := 4
const BELL := 5
const ARM := 6
const HANG := 7
const SWIM := 8
const CREAM := Color("F4ECDC")
const ORANGE := Color("F08A3C")
const NAVY := Color("2B3280")
const GOLD := Color("F2C14E")
const DARK := Color("3B3A54")
const STEEL := Color("A9AEC4")
const CYAN := Color("6FE6FF")
const WARM := Color("FFD27A")
const WOOD := Color("B9834F")
const TEAL := Color("2FB3A6")
const PINK := Color("F27FB2")
const RED := Color("E8574A")
static var made := {}

var st := SurfaceTool.new()
var place := Basis.IDENTITY ## turns the following boxes around the middle

func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)

const SIDES := [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
## at: the middle. glow: 0 to 1. how: what moves, around which point.
func box(at: Vector3, size: Vector3, col: Color, glow := 0.0, how := STILL, pivot := Vector3.ZERO) -> void:
	for n: Vector3 in SIDES:
		var u := Vector3(n.y, n.z, n.x).abs()
		var w := n.cross(u)
		var q := []
		for c in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]: q.append(at + (n + u * c.x + w * c.y) * size * 0.5)
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(place * n)
			st.set_color(Color(col, glow))
			st.set_custom(0, Color(how, pivot.x, pivot.y, pivot.z))
			st.add_vertex(place * q[i])

func both(at: Vector3, size: Vector3, col: Color, glow := 0.0, how := STILL, pivot := Vector3.ZERO) -> void:
	box(at, size, col, glow, how, pivot)
	box(at * Vector3(-1, 1, 1), size, col, glow, how, pivot * Vector3(-1, 1, 1))

func eyes(y: float, z: float, wide: float, s: float, col := CYAN) -> void: both(Vector3(wide, y, z), Vector3(s, s * 1.5, 0.04), col, 1.0, EYES, Vector3(wide, y, z))

static func mesh(kind: String) -> ArrayMesh:
	if not made.has(kind):
		var t := StationToys.new()
		t.call("_" + kind)
		made[kind] = t.st.commit()
	return made[kind]

# ------------------------------------------------------------------ inside
func _courier() -> void: # carries parcels, about one block wide
	box(Vector3(0, 0, 0), Vector3(0.62, 0.36, 0.84), CREAM)
	box(Vector3(0, 0.2, 0.05), Vector3(0.4, 0.08, 0.5), ORANGE)
	box(Vector3(0, 0, -0.43), Vector3(0.5, 0.26, 0.06), DARK)
	eyes(0.01, -0.47, 0.12, 0.09)
	both(Vector3(0.46, 0.08, 0), Vector3(0.34, 0.08, 0.12), STEEL)
	for z in [-0.36, 0.36]:
		both(Vector3(0.62, 0.1, z), Vector3(0.1, 0.14, 0.1), DARK)
		both(Vector3(0.62, 0.2, z), Vector3(0.62, 0.03, 0.09), CREAM, 0.25, SPIN, Vector3(0.62, 0.2, z))
	both(Vector3(0.62, 0.08, 0), Vector3(0.08, 0.08, 0.72), STEEL)
	box(Vector3(0, -0.42, 0.02), Vector3(0.5, 0.42, 0.5), WOOD)
	box(Vector3(0, -0.42, 0.02), Vector3(0.52, 0.44, 0.12), ORANGE)

func _fixer() -> void: # looks after parked ships
	box(Vector3(0, 0, 0), Vector3(0.6, 0.6, 0.6), GOLD)
	box(Vector3(0, 0.34, 0), Vector3(0.4, 0.1, 0.4), DARK)
	box(Vector3(0, 0, -0.31), Vector3(0.46, 0.36, 0.05), DARK)
	eyes(0.02, -0.35, 0.11, 0.09)
	both(Vector3(0.42, -0.1, -0.2), Vector3(0.12, 0.12, 0.7), STEEL)
	both(Vector3(0.42, -0.1, -0.6), Vector3(0.18, 0.18, 0.12), ORANGE, 0.4)
	box(Vector3(0, 0.5, 0), Vector3(1.0, 0.04, 0.12), CREAM, 0.3, SPIN, Vector3(0, 0.5, 0))
	box(Vector3(0, -0.36, 0), Vector3(0.3, 0.12, 0.3), CYAN, 1.0)

func _cleaner() -> void: # sweeps the streets, reaches to the hip
	box(Vector3(0, 0.16, 0), Vector3(1.0, 0.2, 1.0), DARK)
	box(Vector3(0, 0.44, 0.04), Vector3(0.88, 0.4, 0.84), CREAM)
	box(Vector3(0, 0.34, 0.04), Vector3(0.92, 0.1, 0.88), TEAL)
	box(Vector3(0, 0.88, 0.02), Vector3(0.7, 0.46, 0.56), CREAM)
	box(Vector3(0, 0.9, -0.28), Vector3(0.58, 0.32, 0.05), DARK)
	eyes(0.91, -0.32, 0.14, 0.1)
	box(Vector3(0.22, 1.22, 0.1), Vector3(0.06, 0.24, 0.06), STEEL)
	box(Vector3(0.22, 1.38, 0.1), Vector3(0.14, 0.14, 0.14), ORANGE, 1.0)
	for a in 2: box(Vector3(0, 0.07, -0.56), Vector3(1.0 if a else 0.14, 0.1, 0.14 if a else 1.0), GOLD, 0.0, SPIN, Vector3(0, 0.07, -0.56))
	both(Vector3(0.36, 0.44, 0.47), Vector3(0.1, 0.12, 0.04), RED, 1.0)

func _tug() -> void: # a floating cart full of crates
	box(Vector3(0, 0.45, 0), Vector3(1.7, 0.26, 3.4), NAVY)
	box(Vector3(0, 0.6, 0), Vector3(1.76, 0.08, 3.46), GOLD)
	box(Vector3(0, 0.27, 0), Vector3(1.3, 0.1, 2.8), CYAN, 1.0)
	box(Vector3(0, 0.95, -1.35), Vector3(1.2, 0.66, 0.6), CREAM)
	box(Vector3(0, 1.0, -1.67), Vector3(0.9, 0.36, 0.05), DARK)
	eyes(1.0, -1.7, 0.2, 0.13)
	for c in [[Vector3(-0.38, 1.0, -0.4), 0.7, WOOD], [Vector3(0.4, 1.02, -0.35), 0.76, TEAL], [Vector3(0.05, 1.08, 0.75), 0.9, ORANGE], [Vector3(-0.05, 1.72, -0.35), 0.62, PINK]]:
		box(c[0], Vector3.ONE * c[1], c[2])
		box(c[0], Vector3(c[1] + 0.03, 0.12, c[1] + 0.03), (c[2] as Color).darkened(0.25))

func _tram() -> void: # hangs from the rail under the ceiling of the ring
	box(Vector3(0, 0, 0), Vector3(1.8, 1.5, 6.4), CREAM)
	box(Vector3(0, -0.62, 0), Vector3(1.9, 0.5, 6.5), NAVY)
	box(Vector3(0, -0.34, 0), Vector3(1.94, 0.1, 6.54), GOLD)
	for i in 4: both(Vector3(0.91, 0.18, -2.25 + i * 1.5), Vector3(0.06, 0.6, 1.1), WARM, 0.95)
	for z in [-3.22, 3.22]: box(Vector3(0, 0.16, z), Vector3(1.4, 0.66, 0.06), DARK)
	both(Vector3(0.6, -0.55, -3.27), Vector3(0.3, 0.16, 0.06), WARM, 1.0)
	both(Vector3(0.6, -0.55, 3.27), Vector3(0.3, 0.16, 0.06), RED, 1.0)
	box(Vector3(0, -0.9, 0), Vector3(1.1, 0.08, 5.0), CYAN, 1.0)
	for z in [-1.8, 1.8]: box(Vector3(0, 0.95, z), Vector3(0.3, 0.5, 0.9), DARK)

func _rail() -> void: # one twelfth of the ring, around the station's middle
	for i in 20:
		place = Basis(Vector3.UP, -deg_to_rad(i * 1.5 + 0.75))
		box(Vector3(0, 124.4, -StationLife.RAIL), Vector3(4.4, 0.24, 0.3), STEEL)
		if i % 2 == 0: box(Vector3(0, 124.24, -StationLife.RAIL), Vector3(1.4, 0.08, 0.16), CYAN, 1.0)
		if i % 5 == 0: box(Vector3(0, 125.2, -StationLife.RAIL), Vector3(0.24, 1.6, 0.24), DARK)

func _trolley() -> void: # runs under the hangar's ceiling with a load
	box(Vector3(0, 0, 0), Vector3(2.4, 0.5, 1.8), GOLD)
	both(Vector3(0.8, 0.3, 0), Vector3(0.4, 0.3, 2.0), DARK)
	box(Vector3(0, -0.3, 0), Vector3(1.0, 0.14, 1.0), WARM, 1.0)
	both(Vector3(0.5, -1.9, 0), Vector3(0.08, 3.2, 0.08), DARK, 0.0, HANG)
	box(Vector3(0, -3.5, 0), Vector3(1.8, 0.2, 1.8), DARK, 0.0, HANG)
	box(Vector3(0, -4.4, 0), Vector3(2.0, 1.6, 3.0), TEAL, 0.0, HANG)
	box(Vector3(0, -4.4, 0), Vector3(2.06, 0.3, 3.06), CREAM, 0.0, HANG)
	for z in [-1.2, 1.2]: box(Vector3(0, -4.4, z), Vector3(2.08, 1.64, 0.2), TEAL.darkened(0.25), 0.0, HANG)

func _girder() -> void: # what the trolley runs on
	for z in [-0.7, 0.7]: box(Vector3(0, 0, z), Vector3(68, 0.4, 0.3), ORANGE)
	for i in 12: box(Vector3(-33 + i * 6, 0.35, 0), Vector3(0.3, 0.5, 2.0), DARK)

func _jelly() -> void: # a Lantern Jelly from Oruna
	var bell := Color("C79BFF")
	box(Vector3(0, 0.32, 0), Vector3(0.9, 0.26, 0.9), bell.lightened(0.3), 0.75, BELL)
	box(Vector3(0, 0.02, 0), Vector3(1.4, 0.4, 1.4), bell, 0.7, BELL)
	box(Vector3(0, -0.22, 0), Vector3(1.6, 0.1, 1.6), PINK, 0.85, BELL)
	box(Vector3(0, -0.1, 0), Vector3(0.6, 0.5, 0.6), WARM, 1.0, BELL)
	for i in 6:
		var a := i * TAU / 6.0
		for j in 4: box(Vector3(cos(a) * 0.5, -0.5 - j * 0.55, sin(a) * 0.5), Vector3.ONE * Vector3(0.16 - j * 0.025, 0.5, 0.16 - j * 0.025), CYAN if (i + j) % 2 else PINK, 0.75, ARM)

func _koi() -> void:
	box(Vector3(0, 0, -0.1), Vector3(0.26, 0.24, 0.6), CREAM, 0.1, FISH)
	box(Vector3(0, 0.03, -0.12), Vector3(0.27, 0.22, 0.24), ORANGE, 0.2, FISH)
	box(Vector3(0, 0, 0.32), Vector3(0.12, 0.18, 0.26), ORANGE, 0.2, FISH)
	box(Vector3(0, 0, 0.54), Vector3(0.05, 0.3, 0.2), CREAM, 0.1, FISH)

func _lantern() -> void: # drifts under the ceiling
	box(Vector3(0, 0, 0), Vector3(0.5, 0.62, 0.5), Color("FFC56B"), 0.9)
	box(Vector3(0, 0, 0), Vector3(0.54, 0.1, 0.54), ORANGE, 0.5)
	box(Vector3(0, 0.36, 0), Vector3(0.36, 0.1, 0.36), RED)
	box(Vector3(0, -0.36, 0), Vector3(0.36, 0.1, 0.36), RED)
	box(Vector3(0, -0.58, 0), Vector3(0.08, 0.36, 0.08), PINK, 0.3, HANG, Vector3(0, -0.4, 0))

func _fish() -> void: # a small one made of light, swims in schools
	box(Vector3(0, 0, -0.12), Vector3(0.2, 0.34, 0.56), CYAN, 0.0, FISH)
	box(Vector3(0, 0, 0.24), Vector3(0.12, 0.2, 0.2), Color("7FA8FF"), 0.0, FISH)
	box(Vector3(0, 0, 0.44), Vector3(0.05, 0.42, 0.2), PINK, 0.0, FISH)

func _whale() -> void: # a whale made of light, about 13 blocks long
	var c := Color("5CC8FF")
	box(Vector3(0, 0.2, -3.6), Vector3(3.0, 2.2, 2.4), c, 0.0, SWIM)
	box(Vector3(0, 0.3, -1.0), Vector3(3.4, 2.6, 3.0), c, 0.0, SWIM)
	box(Vector3(0, 0.4, 1.7), Vector3(2.6, 2.0, 2.6), c, 0.0, SWIM)
	box(Vector3(0, 0.5, 3.9), Vector3(1.6, 1.3, 2.0), c, 0.0, SWIM)
	box(Vector3(0, 0.55, 5.5), Vector3(0.8, 0.7, 1.4), c, 0.0, SWIM)
	box(Vector3(0, 0.6, 6.6), Vector3(4.0, 0.3, 1.2), c, 0.0, SWIM)
	box(Vector3(0, -1.0, -2.4), Vector3(2.6, 0.5, 4.4), CREAM, 0.0, SWIM)
	box(Vector3(0, 1.8, 1.2), Vector3(0.4, 0.7, 1.0), c, 0.0, SWIM)
	both(Vector3(2.7, -0.5, -1.6), Vector3(2.4, 0.3, 1.2), c, 0.0, FIN, Vector3(1.6, -0.5, -1.6))
	both(Vector3(1.55, 0.3, -3.9), Vector3(0.1, 0.4, 0.4), Color.WHITE, 0.0, SWIM)

# ------------------------------------------------------------------ outside
func _shuttle() -> void: # small craft that never stop
	box(Vector3(0, 0, 0), Vector3(1.6, 1.0, 3.6), CREAM)
	box(Vector3(0, 0.1, -2.1), Vector3(1.2, 0.7, 0.8), CREAM)
	box(Vector3(0, 0.55, -1.2), Vector3(1.1, 0.4, 1.2), NAVY, 0.25)
	box(Vector3(0, 0, 0.4), Vector3(1.66, 0.24, 2.6), ORANGE)
	both(Vector3(1.5, -0.1, 0.8), Vector3(1.6, 0.2, 1.4), NAVY)
	both(Vector3(2.3, 0.0, 0.8), Vector3(0.24, 0.6, 1.6), ORANGE)
	both(Vector3(0.5, 0, 1.95), Vector3(0.6, 0.6, 0.3), DARK)
	both(Vector3(0.5, 0, 2.5), Vector3(0.4, 0.4, 0.9), CYAN, 1.0)
	both(Vector3(0.5, 0, 3.2), Vector3(0.2, 0.2, 0.7), Color("BFF4FF"), 1.0)
	box(Vector3(0, -0.2, -2.55), Vector3(0.5, 0.2, 0.1), WARM, 1.0)
	both(Vector3(2.3, 0.36, 0.8), Vector3(0.2, 0.14, 0.2), RED, 1.0, EYES, Vector3(2.3, 0.36, 0.8))

func _barge() -> void: # carries containers from dock to dock
	box(Vector3(0, 0, 0), Vector3(3.6, 0.6, 13), DARK)
	box(Vector3(0, 0.34, 0), Vector3(3.8, 0.12, 13.2), GOLD)
	box(Vector3(0, 1.3, -5.4), Vector3(2.6, 1.9, 1.8), CREAM)
	box(Vector3(0, 1.7, -6.34), Vector3(2.0, 0.6, 0.1), WARM, 0.9)
	var cols := [TEAL, ORANGE, PINK, GOLD, NAVY.lightened(0.25), RED]
	for i in 6:
		var at := Vector3(-0.88 if i % 2 else 0.88, 1.1, -2.6 + (i / 2) * 3.1)
		box(at, Vector3(1.6, 1.4, 2.8), cols[i])
		box(at, Vector3(1.64, 1.44, 0.3), (cols[i] as Color).darkened(0.25))
	box(Vector3(0.88, 2.5, 0.5), Vector3(1.6, 1.4, 2.8), cols[3])
	both(Vector3(1.2, 0, 6.7), Vector3(0.8, 0.5, 0.5), DARK)
	both(Vector3(1.2, 0, 7.4), Vector3(0.5, 0.34, 1.0), CYAN, 1.0)
	both(Vector3(1.8, 0.5, -6.4), Vector3(0.2, 0.2, 0.2), RED, 1.0, EYES, Vector3(1.8, 0.5, -6.4))

func _dish() -> void: # turns on the roofs of the ring
	box(Vector3(0, 1.0, 0), Vector3(0.7, 2.0, 0.7), STEEL)
	box(Vector3(0, 2.2, 0), Vector3(1.4, 0.5, 1.4), DARK)
	for i in 5:
		var x := (i - 2) * 1.1
		box(Vector3(x, 3.6, -0.3 - absf(i - 2) * 0.32), Vector3(1.12, 3.0 - absf(i - 2) * 0.7, 0.28), CREAM if i % 2 else NAVY.lightened(0.2))
	box(Vector3(0, 3.6, -1.1), Vector3(0.2, 0.2, 1.6), STEEL)
	box(Vector3(0, 3.6, -2.0), Vector3(0.4, 0.4, 0.4), ORANGE, 1.0)
