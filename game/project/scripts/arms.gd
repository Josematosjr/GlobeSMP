class_name Arms
## Fighting rules that both sides share: how each kind of weapon strikes, how shots fly, what a shield does.
## What flies and what it does: data/combat.json. Weapons and ammunition: design/tools/arms.py.
## The server decides everything (server/part_combat.gd); the client shows it at once and waits for its word.

## How a weapon strikes. wind: seconds from the click to the blow, arc: degrees to each side, share: part of the damage
## for others in the arc, back: more from behind, holds and block: what it can stop when held up without a shield.
const STYLES := {
	"fist": {"wind": 0.07, "arc": 40, "share": 0.0, "holds": 6, "block": 0.0},
	"dagger": {"wind": 0.07, "arc": 45, "share": 0.0, "back": 1.75, "holds": 7, "block": 0.4},
	"sword": {"wind": 0.13, "arc": 80, "share": 0.5, "holds": 11, "block": 0.6},
	"axe": {"wind": 0.2, "arc": 60, "share": 0.4, "holds": 9, "block": 0.45},
	"spear": {"wind": 0.14, "arc": 18, "share": 0.7, "holds": 9, "block": 0.45},
	"hammer": {"wind": 0.3, "arc": 55, "share": 0.5, "holds": 12, "block": 0.5},
	"throw": {"wind": 0.1, "arc": 40, "share": 0.0, "holds": 6, "block": 0.0},
}
const TOOL := {"wind": 0.1, "arc": 45, "share": 0.0, "holds": 6, "block": 0.0}

## Moves. The number travels with the state of a player, so others see the same one. Only add at the end.
enum {NONE, ONE, TWO, THREE, LUNGE, SLAM, SWEEP, SHOOT, THROW, DODGE, RELOAD, HURT, BROKEN, CHEER, HEAVY}
const MOVES := {
	ONE: {"hit": 1.0, "cost": 0.0},
	TWO: {"hit": 1.0, "cost": 0.0},
	THREE: {"hit": 1.35, "cost": 0.0, "stun": 0.35, "push": 1.8}, ## the end of three full blows in a row
	LUNGE: {"hit": 1.15, "cost": 14.0, "reach": 0.4, "push": 1.4}, ## out of a run
	SLAM: {"hit": 1.3, "cost": 18.0, "round": 2.4, "push": 1.6}, ## out of a jump, hits all around
	SWEEP: {"hit": 0.8, "cost": 10.0, "slow": 1.6, "arc": 90}, ## crouching: slows the legs
}
## The heavy blow, different for each kind of weapon: drawn back for "draw" seconds, then let go. It costs strength,
## staggers and pushes, and takes longer than two light blows that do as much: it is for the right moment.
const HEAVIES := {
	"dagger": {"draw": 0.3, "hit": 1.6, "cost": 14.0, "reach": 0.5, "stun": 0.25, "push": 0.8}, ## a leap forward
	"sword": {"draw": 0.45, "hit": 1.6, "cost": 20.0, "arc": 180, "stun": 0.35, "push": 1.6}, ## all the way round
	"axe": {"draw": 0.5, "hit": 1.65, "cost": 24.0, "breaks": 2.2, "stun": 0.4, "push": 1.4}, ## splits a guard
	"spear": {"draw": 0.45, "hit": 1.6, "cost": 20.0, "reach": 0.7, "stun": 0.3, "push": 2.4}, ## far and straight through
	"hammer": {"draw": 0.7, "hit": 1.5, "cost": 30.0, "round": 3.0, "stun": 0.6, "push": 2.0}, ## the ground shakes
}
const AFTER_TWO := 1.15 ## a heavy blow that ends a row of two light ones
static func heavy(it: Dictionary) -> Dictionary: return HEAVIES.get(kind(it), {}) if Game.is_weapon(it) else {}
static func move(it: Dictionary, m: int) -> Dictionary: return HEAVIES.get(kind(it), MOVES[ONE]) if m == HEAVY else MOVES[m]
static func strikes(m: int) -> bool: return m >= ONE and m <= SWEEP or m == HEAVY
const LATE := 0.6 ## blocks
const CHAIN := 0.75 ## seconds after a weapon is ready again in which the next blow still belongs to the row

## What a player is doing, as bits in their state. The rest of the number above MOVE is the move they make.
enum {GUARD = 1, AIM = 2, LOADING = 4, BURNS = 8, STUNNED = 16, SLOWED = 32, READY = 64, JAMMED = 128, POISONED = 256}
const MOVE := 512 ## bits * 1, move * MOVE

# ------------------------------------------------------------------ strength for blocking, dodging and special blows
const WIND := 100.0
const WIND_BACK := 24.0 ## a second, once nothing was spent for REST seconds
const GUARD_COST := 5.0 ## a second, for as long as a guard is up
const REST := 0.7
const PARRY := 0.24 ## seconds after a shield goes up in which it throws a blow back
const PARRY_AGAIN := 0.9 ## and only when it was down for this long
const FRONT := 0.26 ## cosine of the angle a guard covers to each side, about 75 degrees
const BROKEN_FOR := 1.3
const DODGE_COST := 26.0
const DODGE_TIME := 0.34 ## seconds in which nothing hits
const DODGE_GAP := 0.65
const DODGE_SPEED := 10.5

const PULL := 22.0 ## blocks a second, every second, on Earth
const TICK := 0.05
const MOST := 200 ## shots in the air on the whole server
const MOST_NEAR := 40 ## and around one player
const SEEN := 120.0

static var book: Dictionary = {}
static func _read() -> void: if book.is_empty(): book = JSON.parse_string(FileAccess.get_file_as_string("res://data/combat.json"))
static func shot(kind: String) -> Dictionary:
	_read()
	return book.shots.get(kind, {})
static func effect(kind: String) -> Dictionary:
	_read()
	return book.effects.get(kind, {})

static func kind(it: Dictionary) -> String: return it.get("arm", "fist" if it.is_empty() else it.get("tool", ""))
static func style(it: Dictionary) -> Dictionary: return STYLES.get(kind(it), TOOL)
## Blocks from the eyes to the closest part of whoever is hit. An aimed blow may be LATE further: they moved meanwhile.
static func reach(it: Dictionary, m := ONE) -> float: return float(it.get("reach", 2.6)) + float(move(it, m).get("reach", 0.0))
static func shoots(it: Dictionary) -> bool: return it.has("shot") and it.has("clip")
## Strength after so many seconds: a guard uses it up, otherwise it comes back.
static func wind_after(now: float, sec: float, up: bool, cost := 1.0) -> float: return maxf(0.0, now - GUARD_COST * cost * sec) if up else minf(WIND, now + WIND_BACK * sec)
static func bow(it: Dictionary) -> bool: return it.get("arm", "") == "bow"
static func throws(it: Dictionary) -> bool: return it.get("arm", "") in ["throw", "bomb"]
static func melee(it: Dictionary) -> bool: return not (shoots(it) or bow(it) or it.get("arm", "") in ["bomb", "ammo", "shield"])

## What stops a blow: the shield on the arm, or else the weapon in the hand. {} when there is nothing to hold up.
static func guard(held: Dictionary, off: Dictionary) -> Dictionary:
	if off.get("arm", "") == "shield" and not two_hands(held): return {"block": float(off.block), "holds": float(off.holds), "shield": true, "heavy": off.get("heavy", false)}
	var st := style(held)
	return {"block": float(st.block), "holds": float(st.holds), "shield": false} if not held.is_empty() and st.block > 0 and melee(held) else {}
static func two_hands(it: Dictionary) -> bool: return bow(it) or it.get("arm", "") in ["hammer", "blaster", "rifle", "cannon"]
## How fast somebody walks with this, 1 is normal.
static func pace(held: Dictionary, off: Dictionary, bits: int, way := "") -> float:
	var k := 1.0
	if bits & GUARD: k *= 0.45 if guard(held, off).get("heavy", false) else 0.6
	if bits & AIM: k *= 0.6 * Ways.k(way, "aim")
	if held.get("heavy", false): k *= 0.8
	if bits & SLOWED: k *= effect("slow").share
	if bits & STUNNED: k *= effect("stun").share
	return k

# ------------------------------------------------------------------ how things fly
static func pull(sh: Dictionary, b: int) -> float: return PULL * float(sh.get("fall", 0)) * (clampf(Data.planets[b].gravity, 0.3, 1.4) if b >= 0 else 0.0)
static func at(from: Vector3, v: Vector3, g: float, t: float) -> Vector3: return from + v * t + Vector3(0, -0.5 * g * t * t, 0)
static func toward(yaw: float, pitch: float) -> Vector3: return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
static func drawn(it: Dictionary, held: float) -> float: return clampf(held / float(it.get("draw", 1.0)), 0.0, 1.0)
static func bow_speed(k: float) -> float: return 0.3 + 0.7 * k
static func bow_hit(k: float) -> float: return 0.2 + 0.8 * k * k
const BOW_LEAST := 0.15 ## a string pulled less than this only comes back
const AIM_TIME := 0.18 ## seconds of aiming until a shot is exact
## Things are thrown a little higher than one looks.
static func thrown(yaw: float, pitch: float) -> Vector3: return toward(yaw, minf(pitch + 0.09 * cos(pitch), 1.56))
## What a bow or blaster shoots next: the kind chosen, or else the first one there is. "": nothing.
static func next_ammo(it: Dictionary, inv: Array, chosen: String, free := false) -> String:
	if chosen in it.ammo and (free or Game.count_of(inv, chosen) > 0): return chosen
	for a in it.ammo: if free or Game.count_of(inv, a) > 0: return a
	return ""
## The kind after this one that is in the bag, or the same.
static func after(it: Dictionary, inv: Array, now: String, free := false) -> String:
	var n: int = it.ammo.find(now)
	for i in it.ammo.size():
		var a: String = it.ammo[posmod(n + 1 + i, it.ammo.size())]
		if free or Game.count_of(inv, a) > 0: return a
	return now
## How much of the damage is left after this many blocks.
static func faded(sh: Dictionary, dist: float) -> float: return 1.0 if not sh.has("near") else 1.0 - 0.5 * smoothstep(float(sh.near), float(sh.far), dist)
## The same small error on both sides: n counts this player's shots.
static func scatter(dir: Vector3, degrees: float, n: int) -> Vector3:
	if degrees <= 0: return dir
	var h := hash(n * 7919 + 13)
	var a := (h & 1023) / 1024.0 * TAU
	var r := sqrt(((h >> 10) & 1023) / 1024.0) * deg_to_rad(degrees)
	var side := dir.cross(Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT).normalized()
	return (dir + side * cos(a) * tan(r) + side.cross(dir) * sin(a) * tan(r)).normalized()

## The first firm block on the way, plants and water let everything through. {} or what GlobeWorld.raycast says.
static func wall(w: GlobeWorld, ox: int, oz: int, from: Vector3, dir: Vector3, far: float) -> Dictionary:
	var gone := 0.0
	for i in 40:
		var hit: Dictionary = w.raycast(ox, oz, from + dir * gone, dir, far - gone, false)
		if hit.is_empty() or Data.blocks[hit.id].solid:
			if hit: hit.dist += gone
			return hit
		gone += maxf(hit.dist, 0.0) + 0.02
		var in_ := from + dir * gone # out of this plant again
		var out := 9.0
		for a in 3: if absf(dir[a]) > 1e-5: out = minf(out, ((floorf(in_[a]) + 1.0 if dir[a] > 0 else floorf(in_[a])) - in_[a]) / dir[a])
		gone += maxf(out, 0.0) + 0.01
		if gone >= far: return {}
	return {}

## Where a line enters a box, in blocks from its start, or -1.
static func box(from: Vector3, dir: Vector3, far: float, lo: Vector3, hi: Vector3) -> float:
	var a := 0.0
	var b := far
	for i in 3:
		if absf(dir[i]) < 1e-6:
			if from[i] < lo[i] or from[i] > hi[i]: return -1.0
			continue
		var t0 := (lo[i] - from[i]) / dir[i]
		var t1 := (hi[i] - from[i]) / dir[i]
		a = maxf(a, minf(t0, t1))
		b = minf(b, maxf(t0, t1))
	return a if a <= b else -1.0

## Something with a fuse jumps off what it meets: [speed after].
static func bounce(v: Vector3, normal: Vector3) -> Vector3:
	var out := v - normal * 2.0 * v.dot(normal)
	var up := normal * out.dot(normal)
	return (out - up) * 0.62 + up * 0.38

## The middle of the fighting is always closer than the edge: full in the middle, a third at the edge.
static func burst(dist: float, r: float) -> float: return clampf(1.0 - 0.67 * dist / r, 0.0, 1.0) if dist < r else 0.0
