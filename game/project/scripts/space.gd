class_name Space
## The solar system and the maths that joins flat planet coordinates to round planets in space.
## Positions are [x, y, z] arrays of 64-bit floats. Vector3 is only used for nearby offsets.

const SEA := 96.0
## Under a sea of clouds, on worlds that have one (sky.h: GLOW_AT + 6).
static func sunk(p: Dictionary, y: float) -> bool: return p.get("floating", false) and y < 98.0
const TOP := 6000.0 ## Above this height you are in space coordinates.
const BEND_LO := 1300.0
const BEND_HI := 4600.0
const SUN := Vector3(-0.8, 0.0, 0.6)
const STATION_RANGE := 700.0
const BELT_RANGE := 300.0 ## how far the space of a belt reaches past its rocks
static var POS := {
	"earth": [0.0, 0.0, 0.0],
	"meridian": [-18000.0, 9000.0, 66500.0],
	"luna": [150000.0, 24000.0, 170000.0],
	"oruna": [-700000.0, 60000.0, 1250000.0],
	"ashka": [-560000.0, 75000.0, 1120000.0],
	"mirel": [-860000.0, 20000.0, 1090000.0],
	"aeris": [620000.0, 140000.0, 760000.0],
}

## The station and the asteroid belts: boxes that lie in space as they are. They don't turn, bend or wrap around.
static func flat(p: Dictionary) -> bool: return p.kind == "station" or p.kind == "belt"
static func belt(b: int) -> bool: return b >= 0 and Data.planets[b].kind == "belt"
## The height in blocks that lies on a flat body's place in space.
static func middle(p: Dictionary) -> float: return 100.0 if p.kind == "station" else 128.0
## Radius of the ball a body fills, seen from outside.
static func size(p: Dictionary) -> float: return 240.0 if p.kind == "station" else float(p.radius)
## How far a point is outside of the space that belongs to a flat body, 0 inside. Ships there use the body's coordinates.
static func outside(p: Dictionary, s: Array) -> float:
	if p.kind == "station": return maxf(0.0, dist(s, POS[p.id]) - STATION_RANGE)
	var d := diff(s, POS[p.id])
	return Vector3(maxf(0.0, absf(d.x) - p.width / 2.0 - BELT_RANGE), maxf(0.0, absf(d.y) - 128.0 - BELT_RANGE), maxf(0.0, absf(d.z) - p.depth / 2.0 - BELT_RANGE)).length()

static func planet(id: String) -> Dictionary: return Data.planets[Data.planet_index[id]]

static func spin(p: Dictionary, time: float) -> float:
	return 0.0 if flat(p) else fposmod(TAU * time / (float(p.day_minutes) * 60.0), TAU)

static func lat(p: Dictionary, z: float) -> float: return PI * (0.5 - z / float(p.depth))

## Axes east, up, south at a point on a planet, in space.
static func basis(p: Dictionary, x: float, z: float, time: float) -> Basis:
	if flat(p): return Basis()
	var l := TAU * x / float(p.width) + spin(p, time)
	var f := lat(p, z)
	var e := Vector3(-sin(l), 0, -cos(l))
	var u := Vector3(cos(f) * cos(l), sin(f), -cos(f) * sin(l))
	return Basis(e, u, e.cross(u))

static func to_space(p: Dictionary, x: float, y: float, z: float, time: float) -> Array:
	var c: Array = POS[p.id]
	if flat(p): return [c[0] + x - p.width / 2.0, c[1] + y - middle(p), c[2] + z - p.depth / 2.0]
	var l := TAU * x / float(p.width) + spin(p, time)
	var f := lat(p, z)
	var r: float = p.radius + y - SEA
	return [c[0] + cos(f) * cos(l) * r, c[1] + sin(f) * r, c[2] - cos(f) * sin(l) * r]

static func to_flat(p: Dictionary, s: Array, time: float) -> Array:
	var c: Array = POS[p.id]
	var dx: float = s[0] - c[0]
	var dy: float = s[1] - c[1]
	var dz: float = s[2] - c[2]
	if flat(p): return [dx + p.width / 2.0, dy + middle(p), dz + p.depth / 2.0]
	var r := sqrt(dx * dx + dy * dy + dz * dz)
	var l := atan2(-dz, dx) - spin(p, time)
	return [fposmod(l / TAU, 1.0) * p.width, r - p.radius + SEA, (0.5 - asin(clampf(dy / r, -1, 1)) / PI) * p.depth]

static func dist(a: Array, b: Array) -> float:
	var x: float = a[0] - b[0]
	var y: float = a[1] - b[1]
	var z: float = a[2] - b[2]
	return sqrt(x * x + y * y + z * z)

static func diff(a: Array, b: Array) -> Vector3: return Vector3(a[0] - b[0], a[1] - b[1], a[2] - b[2])

## Height above a body's surface for a point in space.
static func altitude(p: Dictionary, s: Array) -> float:
	return dist(s, POS[p.id]) - size(p)

static func nearest(s: Array) -> Dictionary:
	var best := {}
	var bd := INF
	for p in Data.planets:
		var d := altitude(p, s)
		if d < bd:
			bd = d
			best = p
	return best

static func wrap_dx(p: Dictionary, dx: float) -> float: ## asked for more often than anything else here, and nearly always for something close by
	if absf(dx) * 2.0 < p.width or flat(p): return dx
	return fposmod(dx + p.width / 2.0, p.width) - p.width / 2.0

static func bend_amount(p: Dictionary, y: float) -> float:
	return 0.0 if flat(p) else smoothstep(BEND_LO, BEND_HI, y)

## Same formula as bend.gdshaderinc, for things that are not terrain. d is relative to the anchor at y = 0.
static func bend(p: Dictionary, anchor_z: float, d: Vector3, t: float) -> Vector3:
	if t <= 0.0: return d
	var r0: float = p.radius
	var f := lat(p, anchor_z)
	var dl := d.x / r0
	var dp := -d.z / r0
	var r := r0 + d.y - SEA
	var cp := cos(f + dp)
	var k := 2.0 * pow(sin(dl * 0.5), 2)
	var q := Vector3(cp * sin(dl) * r, d.y - r * (2.0 * pow(sin(dp * 0.5), 2) + cp * cos(f) * k), -r * (sin(dp) + cp * sin(f) * k))
	return d.lerp(q, t)

## 0 midnight, 0.5 noon, at a longitude.
static func local_time(p: Dictionary, x: float, time: float) -> float:
	return fposmod(0.5 + (TAU * x / float(p.width) + spin(p, time) - atan2(-SUN.z, SUN.x)) / TAU, 1.0)

static func ship_speed(v: Dictionary, alt: float, space: bool) -> float:
	var lo := float(v.get("speed_low", 90))
	var hi := float(v.get("speed_high", 1500))
	if not space: return lerpf(lo, hi, smoothstep(250.0, float(v.get("high_altitude", 1000)) + 400.0, alt))
	return clampf(alt * 0.22, hi, hi * 26.0)
