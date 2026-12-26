class_name Race
extends RefCounted
## A race course and everything both sides work out from it by themselves: where the gates stand, how the line runs
## between them, and where the rivals run by the server are at any moment. Courses are in data/races.json: a closed
## loop of gates given by x and z, the heights come from the land. Places are counted from the course's own middle,
## so that numbers stay small.

const STEP := 4.0
const START := 4.0 ## seconds from the moment everybody is there to the start
## reach: how far from the middle of a gate still counts. speed: what a very good driver reaches on average.
const KIND := {
	"air": {"craft": "ship_wren", "reach": 21.0, "high": 21.0, "speed": 112.0, "row": 24.0, "side": 11.0, "clear": 25.0},
	"sea": {"craft": "hovercraft", "reach": 13.0, "high": 16.0, "speed": 41.0, "row": 9.0, "side": 5.0},
	"land": {"craft": "rover", "reach": 11.0, "high": 16.0, "speed": 26.5, "row": 7.0, "side": 4.0}}
const PACE := [0.64, 0.76, 0.88] ## of that speed: gentle, brisk and fierce rivals, and bronze, silver and gold
const MEDALS := ["Bronze", "Silver", "Gold"]

static var _data := {}
static func all() -> Array:
	if _data.is_empty(): _data = Data.read_json("races")
	return _data.courses
static func of(id: String) -> Dictionary:
	for q in all(): if q.id == id: return q
	return {}

## The ground of the courses stays free: nobody builds or claims there. The name of the course whose line touches this
## rectangle of blocks, or "". Kept in squares of 16 blocks, looked up in no time.
## A course that came with an update and lies where somebody already lives is left out on that server for good, see
## place_guard.gd: nobody races there and nothing on its ground is forbidden.
static var _roads := {} ## body -> {square: name}
static var off := {} ## id -> true
static func leave_out(ids: Dictionary) -> void:
	off = ids
	_roads = {}
static func squares(q: Dictionary) -> Dictionary: ## the ground of a course: {square: name}
	var out := {}
	var r: float = KIND[q.kind].reach + 5.0
	for p in line(q): for i in [-1, 0, 1]: for k in [-1, 0, 1]:
		out[Vector2i(floori((p.x + i * r) / 16.0), floori((p.y + k * r) / 16.0))] = q.name
	return out
static func road(b: int, x: int, z: int, w := 1, d := 1) -> String:
	if _roads.is_empty(): _pave()
	if not _roads.has(b): return ""
	for cz in range(floori(z / 16.0), floori((z + d - 1) / 16.0) + 1): for cx in range(floori(x / 16.0), floori((x + w - 1) / 16.0) + 1):
		var n: String = _roads[b].get(Vector2i(cx, cz), "")
		if n != "": return n
	return ""
static func _pave() -> void:
	_roads[-1] = {} # so that it is done once, also when no course is left
	for q in all(): if not off.has(q.id): _roads.get_or_add(Data.planet_index[q.world], {}).merge(squares(q))
## The line of a course, seen from above, one point every few blocks. first: is told which of them are gates.
static func line(q: Dictionary, first := []) -> PackedVector2Array:
	var out := PackedVector2Array()
	var g: Array = q.gates.map(func(v): return Vector2(v[0], v[1]))
	var n := g.size()
	for i in n:
		first.append(out.size())
		var k := maxi(1, int(round(g[i].distance_to(g[(i + 1) % n]) / STEP)))
		for j in k: out.append(g[i].cubic_interpolate(g[(i + 1) % n], g[(i + n - 1) % n], g[(i + 2) % n], float(j) / k))
	return out

var course := {}
var kind := {}
var body := 0
var mid := Vector2i.ZERO
var gates: Array = [] ## [{p: place, n: direction, at: how far along the line}], the first one is start and finish
var pts := PackedVector3Array()
var far := PackedFloat32Array() ## how far along the line each of them is
var long := 0.0 ## one lap

func _init(id: String, w: GlobeWorld = null) -> void:
	course = of(id)
	kind = KIND[course.kind]
	body = Data.planet_index[course.world]
	if w == null: w = Data.make_world(course.world)
	var n: int = course.gates.size()
	var m := Vector2.ZERO
	for g in course.gates: m += Vector2(g[0], g[1]) / n
	mid = Vector2i(m.round())
	var first := [] # which point of the line is a gate
	for q in line(course, first): pts.append(Vector3(q.x - mid.x, 0, q.y - mid.y))
	_heights(w)
	for i in pts.size():
		far.append(long)
		long += pts[i].distance_to(pts[(i + 1) % pts.size()])
	for i in n:
		var k: int = first[i]
		var dir := pts[(k + 1) % pts.size()] - pts[(k - 1 + pts.size()) % pts.size()]
		gates.append({"p": pts[k], "n": Vector3(dir.x, 0, dir.z).normalized(), "at": far[k]})

## Ships fly low over the land, but climb and sink gently: closer to it the ship brakes by itself; everything else stays on it.
func _heights(w: GlobeWorld) -> void:
	var n := pts.size()
	var y := PackedFloat32Array()
	var sea: float = Space.SEA + 1.0 if Data.planets[body].get("liquid") else -99.0
	for i in n:
		var q := pts[i]
		var h := maxf(w.height(mid.x + int(q.x), mid.y + int(q.z)) + 1.0, sea)
		if course.kind == "air":
			var wide := side(pts[(i + 1) % n] - pts[i - 1])
			for a in [-24.0, -16.0, -8.0, 8.0, 16.0, 24.0]: h = maxf(h, w.height(mid.x + int(q.x + wide.x * a), mid.y + int(q.z + wide.z * a)) + 1.0)
			h += kind.clear
		y.append(h)
	if course.kind == "air":
		for turn in 2: for i in n: y[i] = maxf(y[i], y[(i + n - 1) % n] - STEP * 0.2)
		for turn in 2: for i in range(n - 1, -1, -1): y[i] = maxf(y[i], y[(i + 1) % n] - STEP * 0.2)
	var r := 6 if course.kind == "air" else 1
	for i in n:
		var sum := 0.0
		for k in range(-r, r + 1): sum += y[(i + k + n) % n]
		pts[i].y = sum / (2 * r + 1)

## A place on the line, `d` blocks after the start: [place, direction]. It goes round and round.
func at(d: float) -> Array:
	d = fposmod(d, long)
	var i := maxi(0, far.bsearch(d, false) - 1)
	var j := (i + 1) % pts.size()
	var gap := (far[j] if j > 0 else long) - far[i]
	var p := pts[i].lerp(pts[j], (d - far[i]) / maxf(gap, 0.01))
	var a := pts[(i + 2) % pts.size()] - pts[(i - 1 + pts.size()) % pts.size()]
	return [p, a.normalized()]

## Where somebody stands at the start: behind the first gate, two in a row.
func back(slot: int) -> float: return kind.row * (1.0 + slot / 2) - kind.row * 0.35 * float(slot % 2)
func grid(slot: int) -> Array:
	var q := at(-back(slot))
	return [q[0] + side(q[1]) * kind.side * (0.5 if slot % 2 else -0.5) * 2.0, Vector3(q[1].x, 0, q[1].z).normalized()]
static func side(dir: Vector3) -> Vector3: return Vector3(-dir.z, 0, dir.x).normalized()
static func turn_of(dir: Vector3) -> float: return atan2(-dir.x, -dir.z)

func world(p: Vector3) -> Array: return [fposmod(mid.x + p.x, float(Data.planets[body].width)), p.y, mid.y + p.z]
func local(pos: Array) -> Vector3: return Vector3(Space.wrap_dx(Data.planets[body], pos[0] - mid.x), pos[1], pos[2] - mid.y)

# ------------------------------------------------------------------ gates
func need(laps: int) -> int: return laps * gates.size() + 1 ## how many gates one has to pass, the start is the first

## Did somebody pass gate number `n` on the way from a to b? How far along that way, or -1.
func passes(n: int, a: Vector3, b: Vector3) -> float:
	var g: Dictionary = gates[n % gates.size()]
	var da: float = (a - g.p).dot(g.n)
	var db: float = (b - g.p).dot(g.n)
	if da > 0.0 or db <= 0.0 or db - da < 0.0001: return -1.0
	var f := -da / (db - da)
	var o := a.lerp(b, f) - Vector3(g.p)
	return f if Vector2(o.x, o.z).length() < kind.reach and absf(o.y) < kind.high else -1.0

## How far somebody has come who passed n gates and is at p.
func done(n: int, p: Vector3) -> float:
	var g: Dictionary = gates[n % gates.size()]
	var goal: float = long * float(n / gates.size()) + g.at
	var before: float = goal - (long * float((n - 1) / gates.size()) + gates[(n - 1) % gates.size()].at) if n > 0 else 400.0
	return goal - minf(Vector2(p.x - g.p.x, p.z - g.p.z).length(), before)

# ------------------------------------------------------------------ rivals run by the server
## How one of them drives: always the same for the same numbers, so nobody has to be told where they are.
func rival(rng: RandomNumberGenerator, slot: int, pace: int) -> Dictionary:
	var v: float = kind.speed * PACE[pace] * rng.randf_range(0.93, 1.06)
	var w := rng.randf_range(0.11, 0.23)
	return {"back": back(slot), "v": v, "w": w, "a": v * 0.17 / w * rng.randf_range(0.5, 1.0), "f": rng.randf() * TAU, "side": kind.side * (1.0 if slot % 2 else -1.0)}
func gone(b: Dictionary, t: float) -> float: ## how far after t seconds
	if t <= 0.0: return -b.back
	return b.v * (t - 1.7 * (1.0 - exp(-t / 1.7))) + b.a * (sin(b.w * t + b.f) - sin(b.f)) * smoothstep(0.0, 6.0, t) - b.back
func takes(b: Dictionary, d: float) -> float: ## and how long for that far
	var lo := 0.0
	var hi: float = (d + b.back) / b.v * 1.6 + 12.0
	for i in 26:
		var m := (lo + hi) / 2
		if gone(b, m) < d: lo = m
		else: hi = m
	return hi

func par(laps: int, medal: int) -> float: return (long * laps + back(1)) / (kind.speed * PACE[medal]) + 1.7
func medal(laps: int, t: float) -> int: ## 2 gold, 1 silver, 0 bronze, -1 none
	for m in [2, 1, 0]: if t <= par(laps, m): return m
	return -1
static func clock(t: float) -> String: return "%d:%05.2f" % [int(t) / 60, fmod(t, 60.0)]
