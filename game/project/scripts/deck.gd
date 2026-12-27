class_name Deck
extends RefCounted
## The room inside a ship that is large enough to walk in, in the ship's own metres: x to the right, y up from the ground it
## stands on, -z ahead. It lies inside the real hull (ship_shapes.gd), so nothing here may reach through it. How it looks:
## client/inside.gd. The rules: server/part_deck.gd. A ship without a plan here is only decorated around its seat.

const HALF := 0.24
const HEIGHT := 1.78
const EYE := 1.6
const STEP := 0.32 ## how high a step the feet climb by themselves
const LOW := 1.34 ## the floor of the room
const HIGH := 2.37 ## and of the bridge
const PLANS := {
	"ship_pelican": {
		"room": AABB(Vector3(-1.7, 1.34, -5.2), Vector3(3.4, 3.2, 9.45)), # nobody gets out of this
		"solid": [ # [from, to]
			[Vector3(-2, 0, -2.25), Vector3(2, 1.34, 5)], # floor
			[Vector3(-0.56, 1.3, -2.55), Vector3(0.56, 1.6, -2.25)], [Vector3(-0.56, 1.3, -2.85), Vector3(0.56, 1.86, -2.55)], [Vector3(-0.56, 1.3, -3.15), Vector3(0.56, 2.12, -2.85)],
			[Vector3(-2, 1, -7), Vector3(2, 2.37, -3.15)], # the bridge
			[Vector3(-2, 1, -3.3), Vector3(-0.56, 2.75, -2.3)], [Vector3(0.56, 1, -3.3), Vector3(2, 2.75, -2.3)], # planters beside the steps
			[Vector3(-2, 2.3, -7), Vector3(-0.92, 3.4, -4.1)], [Vector3(0.92, 2.3, -7), Vector3(2, 3.4, -4.1)], # consoles at the sides
			[Vector3(-2, 2.3, -4.1), Vector3(-0.54, 3.4, -3.3)], [Vector3(0.54, 2.3, -4.1), Vector3(2, 3.4, -3.3)], # the two seats of the crew
			[Vector3(-1, 2.3, -7), Vector3(1, 3.5, -5.05)], # dash
			[Vector3(-0.26, 2.3, -4.55), Vector3(0.26, 3.5, -4.0)], # the pilot's seat
			[Vector3(-2, 1, -2.3), Vector3(-0.76, 1.8, -0.2)], # bed
			[Vector3(-2, 1, -0.2), Vector3(-1.22, 1.95, 0.32)], # nightstand
			[Vector3(-2, 1, 0.42), Vector3(-1.34, 3.6, 1.3)], # shelf
			[Vector3(1.02, 1, -0.85), Vector3(2, 1.85, 1.32)], # sofa
			[Vector3(-2, 1, 1.32), Vector3(-0.76, 3.6, 1.5)], [Vector3(0.76, 1, 1.32), Vector3(2, 3.6, 1.5)], # the arch
			[Vector3(-0.3, 1, 0.0), Vector3(0.3, 2.3, 0.6)], # the table
			[Vector3(-2, 1, 1.5), Vector3(-1.08, 2.3, 3.0)], # galley
			[Vector3(-2, 1, 3.0), Vector3(-1.08, 3.6, 4.4)], # lockers
			[Vector3(1.02, 1, 1.5), Vector3(2, 3.6, 4.4)], # the bench over the hold, cargo above it
			[Vector3(-2, 1, 4.05), Vector3(2, 3.6, 5)], # the back
			[Vector3(-2, 1, -3), Vector3(-1.7, 4, 5)], [Vector3(1.7, 1, -3), Vector3(2, 4, 5)]], # the hull
		"spots": { # what can be done where: [place to look at, words, how near]
			"helm": [Vector3(0, 3.0, -4.3), "Take the controls", 1.7],
			"door": [Vector3(1.7, 2.3, -1.58), "Go outside", 1.7],
			"table": [Vector3(0, 2.4, 0.3), "Ship's systems", 1.5],
			"bed": [Vector3(-1.2, 1.85, -1.2), "Rest", 1.7],
			"hold": [Vector3(1.3, 3.2, 2.5), "Open the hold", 1.8],
			"shelf": [Vector3(-1.5, 2.95, 0.86), "Shelf", 1.5],
			"locker": [Vector3(-1.3, 2.4, 3.6), "Change equipment", 1.7]},
		"seats": [ # of everybody but the pilot: [where the feet would be if they stood, which way they look, where one gets up to]
			[Vector3(0.8, 2.53, -3.68), 0.0, Vector3(0.2, 2.37, -3.55)], [Vector3(-0.8, 2.53, -3.68), 0.0, Vector3(-0.2, 2.37, -3.55)],
			[Vector3(1.3, 1.38, -0.43), PI / 2, Vector3(0.72, 1.34, -0.43)], [Vector3(1.3, 1.38, 0.21), PI / 2, Vector3(0.72, 1.34, 0.21)], [Vector3(1.3, 1.38, 0.85), PI / 2, Vector3(0.72, 1.34, 0.85)],
			[Vector3(1.28, 1.38, 1.87), PI / 2, Vector3(0.7, 1.34, 1.87)], [Vector3(1.28, 1.38, 2.48), PI / 2, Vector3(0.7, 1.34, 2.48)], [Vector3(1.28, 1.38, 3.09), PI / 2, Vector3(0.7, 1.34, 3.09)], [Vector3(1.28, 1.38, 3.7), PI / 2, Vector3(0.7, 1.34, 3.7)]],
		"door": Vector3(1.3, 1.34, -1.58), "door_yaw": PI / 2, "helm": Vector3(0, 2.37, -3.6), "helm_yaw": 0.0, "bed": Vector3(-0.5, 1.34, -1.0),
		"windows": [[-1, -2.1, 0.3, 2.0, 3.12], [1, -0.85, 0.45, 2.05, 3.12]], # [side, z, z, y, y]
		"shelf": [Vector3(-1.5, 2.84, 0.58), Vector3(-1.5, 2.84, 0.86), Vector3(-1.5, 2.84, 1.14)], # places for trophies
		"lamps": [Vector4(0, 3.4, -1.55, 1.0), Vector4(0, 3.4, 0.1, 1.0), Vector4(0, 3.4, 2.2, 1.0), Vector4(0, 3.4, 3.5, 0.8), Vector4(-1.45, 2.25, 0.06, 0.8), Vector4(1.45, 2.7, 1.2, 0.6),
			Vector4(-1.4, 2.62, 2.2, 0.5), Vector4(0, 4.2, -3.0, 0.7), Vector4(-1.3, 3.3, -4.4, 0.35), Vector4(1.3, 3.3, -4.4, 0.35), Vector4(-0.9, 2.95, -2.35, 0.4), Vector4(0.9, 2.95, -2.35, 0.4)]}}

static func has(item: String) -> bool: return PLANS.has(item)

static func _hits(o: Array, p: Vector3) -> bool:
	return p.x + HALF > o[0].x and p.x - HALF < o[1].x and p.y + HEIGHT > o[0].y and p.y < o[1].y and p.z + HALF > o[0].z and p.z - HALF < o[1].z
static func free_at(item: String, p: Vector3) -> bool:
	for o in PLANS[item].solid: if _hits(o, p): return false
	return true

## One step of somebody who walks: [place, does it stand on something, how much it was lifted by a step].
static func move(item: String, p: Vector3, d: Vector3) -> Array:
	var up := 0.0
	for a in [0, 2]:
		if absf(d[a]) < 1e-6: continue
		var q := p
		q[a] += d[a]
		if free_at(item, q): p = q
		else:
			var over := q + Vector3(0, STEP, 0)
			if d.y <= 0.0 and free_at(item, p + Vector3(0, STEP, 0)) and free_at(item, over):
				p = over
				up += STEP
	var ground := false
	var y := d.y - up # down again onto the step
	var n := maxi(1, ceili(absf(y) / 0.04))
	for i in n:
		var q := p + Vector3(0, y / n, 0)
		if not free_at(item, q):
			ground = y < 0
			break
		p = q
	return [clamp_(item, p), ground, up]

static func clamp_(item: String, p: Vector3) -> Vector3:
	var r: AABB = PLANS[item].room
	return p.clamp(r.position, r.end)

const SITS := 1.24 ## how high the eyes of somebody are who sits
static func seats(item: String) -> Array: return PLANS.get(item, {}).get("seats", [])

## What somebody here can do: a key of "spots", "seat:" with its number, or "". look: where the eyes point. taken: numbers of seats.
static func near(item: String, p: Vector3, look: Vector3, taken := []) -> String:
	var best := ""
	var most := 0.72
	var eye := p + Vector3(0, EYE, 0)
	var spots: Dictionary = PLANS[item].spots
	for k in spots:
		var to: Vector3 = spots[k][0] - eye
		if Vector2(to.x, to.z).length() > spots[k][2] or absf(to.y) > 1.9: continue
		var d := to.normalized().dot(look)
		if d > most:
			most = d
			best = k
	for i in seats(item).size():
		var to: Vector3 = seats(item)[i][0] + Vector3(0, 0.5, 0) - eye
		if i in taken or Vector2(to.x, to.z).length() > 1.5 or absf(to.y) > 1.9: continue
		var d := to.normalized().dot(look)
		if d > most:
			most = d
			best = "seat:%d" % i
	return best
