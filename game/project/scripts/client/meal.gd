class_name Meal
extends RefCounted
## Eating: when the bites are, what is left after each and what falls off. The button is held for Game.MEAL seconds
## (player_hands.gd), the own hand is in player_hold.gd, everybody else sees it on the body in avatar.gd.

const BITES := [0.36, 0.7, 1.04] ## seconds

static func bites(t: float) -> int:
	var n := 0
	for b in BITES: if t >= b: n += 1
	return n

## Size of what is still in the hand: it jumps down with each bite and wobbles for a moment. The last bite takes the rest.
static func left(t: float) -> float:
	var n := bites(t)
	if n == 0: return 1.0
	var s: float = [0.8, 0.58, 0.001][n - 1]
	var since: float = t - BITES[n - 1]
	if n == BITES.size(): return maxf(0.001, 0.58 * (1.0 - since / 0.09))
	return s + 0.16 * exp(-13.0 * since) * cos(since * 34.0)

## The push into each bite: back a little first, then quickly in, and a springy way out. 0 to about 1.
static func push(t: float) -> float:
	var out := 0.0
	for b in BITES:
		var d: float = t - b
		if d > -0.14 and d <= 0.0: out += lerpf(-0.25, 1.0, pow((d + 0.14) / 0.14, 2.0))
		elif d > 0.0 and d < 0.22: out += exp(-14.0 * d) * cos(d * 16.0)
	return out

## Where the fork is: 0 at the plate, 1 at the mouth. It gets there with each bite.
static func fork(t: float) -> float:
	var out := 0.0
	for b in BITES:
		var d: float = t - b
		if d > -0.2 and d < 0.14: out = maxf(out, smoothstep(-0.2, -0.03, d) * (1.0 - smoothstep(0.03, 0.14, d)))
	return out

## True on the way from the plate to the mouth: something is on the fork.
static func loaded(t: float) -> bool:
	for b in BITES: if t > b - 0.17 and t < b: return true
	return false

static var _cols := {}
## What the crumbs look like: the middle colour of the picture, without its dark outline.
static func color(id: String) -> Color:
	if not _cols.has(id):
		var im: Image = Tex.icon(id).get_image()
		var sum := Vector3.ZERO
		var n := 0
		for y in im.get_height():
			for x in im.get_width():
				var p := im.get_pixel(x, y)
				if p.a < 0.5 or p.v < 0.35: continue
				sum += Vector3(p.r, p.g, p.b)
				n += 1
		sum /= maxi(n, 1)
		_cols[id] = Color(sum.x, sum.y, sum.z).lightened(0.08) if n else Color("#d8a860")
	return _cols[id]
