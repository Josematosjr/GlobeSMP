class_name FighterBrain
## How creatures with a person's body fight (raiders, fighters of an arena): they pick a way for a second or two and change it.
## Shooters keep their distance, walk sideways and go behind something to load; blades come in zigzag, strike and step back;
## shields walk straight on. Wounded ones fall back once. When and whom they may strike is decided in part_creatures.gd, the
## same rules as for everybody else, so a squad also takes turns.

## Moves this fighter for one step. True: that was all, false: it wants to get closer the normal way.
static func go(life: ServerPart, b: int, id: int, a: Dictionary, k: Dictionary, p: Dictionary, d: Vector3, gap: float, dt: float, w: GlobeWorld, pl: Dictionary) -> bool:
	var yaw := atan2(d.x, d.z)
	var now: float = life.clock
	var plan: Array = a.get("plan", ["", 0.0, 1.0]) # what, until when, which side
	var near := float(k.get("ring", 0.0))
	var speed := float(k.run)
	if a.hp < a.full * 0.35 and not a.has("fled"):
		a.fled = true
		plan = _cover(life, b, a, k, p, w, pl, 3.5)
	elif now > float(plan[1]):
		plan = _next(life, b, id, a, k, p, gap, near, w, pl)
	a.plan = plan
	match plan[0]:
		"cover":
			var to: Vector3 = life._to(pl, a, plan[3])
			if Vector2(to.x, to.z).length() > 0.7:
				if not life._toward(a, k, w, atan2(to.x, to.z), speed, dt, 0.0): plan[1] = 0.0
			else: a.duck = true
			a.yaw = yaw
			return true
		"side":
			var out := 1.45 if near > 0.0 else 0.75 # blades come closer while they do it
			if near > 0.0 and gap < near * 0.55: out = 2.3
			elif near > 0.0 and gap > near * 1.5: out = 0.8
			if not life._toward(a, k, w, yaw + plan[2] * out, speed * (0.62 if near > 0.0 else 0.95), dt, d.y): plan[1] = 0.0
			a.yaw = yaw
			return near > 0.0 or gap > 0.4
		"back":
			if not life._move(a, k, w, yaw + PI + plan[2] * 0.5, speed * 0.8, dt, d.y, true): plan[1] = 0.0
			a.yaw = yaw
			return true
		"stand":
			a.yaw = lerp_angle(a.yaw, yaw, 0.7)
			return true
	return false

static func _next(life: ServerPart, b: int, id: int, a: Dictionary, k: Dictionary, p: Dictionary, gap: float, near: float, w: GlobeWorld, pl: Dictionary) -> Array:
	var now: float = life.clock
	var side := 1.0 if randf() < 0.5 else -1.0
	a.erase("duck")
	if near > 0.0: # a shooter
		if gap > near * 2.0: return ["", now + 0.6, side]
		if a.get("empty", false):
			a.empty = false
			return _cover(life, b, a, k, p, w, pl, randf_range(1.2, 2.2))
		return ["side", now + randf_range(0.8, 2.0), side] if randf() < 0.75 else ["stand", now + randf_range(0.3, 0.8), side]
	if now < a.ready_ and gap < 3.0: return ["back", now + randf_range(0.4, 0.8), side]
	if k.get("steady", false) or gap < 2.0: return ["", now + 0.5, side]
	return ["side", now + randf_range(0.5, 1.1), side]

## The closest spot where the player can't see it, or a few steps back when there is none.
static func _cover(life: ServerPart, b: int, a: Dictionary, k: Dictionary, p: Dictionary, w: GlobeWorld, pl: Dictionary, sec: float) -> Array:
	var best := []
	var far := 99.0
	var eye := Vector3(0, p.pos[1] + 1.5, 0)
	for i in 14:
		var ang := i * TAU / 14.0
		var r := 3.0 if i % 2 else 5.5
		var x := fposmod(a.x + cos(ang) * r, float(pl.width))
		var z: float = a.z + sin(ang) * r
		var y: int = life._floor(w, int(floor(x)), int(floor(a.y + 0.2)), int(floor(z)), k, 1, 2)
		if y < 0 or not life._may_enter(a, int(floor(x)), int(floor(z))): continue
		var to := Vector3(x - floorf(x), y + 1.1, z - floorf(z))
		var at := Vector3(to.x + Space.wrap_dx(pl, p.pos[0] - x), eye.y, to.z + p.pos[2] - z)
		if at.distance_to(to) < 3.0 or w.raycast(int(floor(x)), int(floor(z)), to, at - to, at.distance_to(to) - 0.4, false).is_empty(): continue
		if r < far:
			far = r
			best = [x, float(y), z]
	if best.is_empty(): return ["back", life.clock + minf(sec, 1.4), 1.0 if randf() < 0.5 else -1.0]
	return ["cover", life.clock + sec + 1.0, 1.0, best]
