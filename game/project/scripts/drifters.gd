class_name Drifters
## Loose rocks in open space: around every asteroid belt, and in swarms of their own near other worlds. A ship's blaster
## breaks them and the pieces go into its hold. Both sides work out the same rocks from the name of the swarm, so nothing
## but broken ones is ever sent. Numbers: "loose" in data/belts.json. Server: part_rocks.gd, game: client/drifters_view.gd.

const FAR := 9000.0 ## how far from a swarm its rocks matter
const GLOW := {"iron": "f0b890", "copper": "ff8a3c", "coal": "4a4d58", "tin": "d8e0ea", "quartz": "fff0f6", "gold": "ffd23c", "silver": "cfe6ff", "bauxite": "e0683c", "lumite": "7dffd8", "sapphire": "3c7dff", "emerald": "2fe87d", "ruby": "ff3c58",
	"ember": "ff6a1e", "sulfur": "ffe23c", "opal": "ff7a3c", "tungsten": "8fa0b8", "titanium": "b8c8e0", "frostglass": "9ff0ff", "diamond": "a8fff8", "helion": "ffe88a", "sunstone": "ffb02e"}

static var _all := []

static func book() -> Dictionary: return Data.belts.loose

## Every swarm: {"id", "name", "at": middle, "r": how far out, "n", "belt": the entry whose kinds it has, "ring": the belt it lies around, if one}
static func all() -> Array:
	if _all.is_empty():
		for q in Data.belts.belts: _all.append({"id": "loose_" + q.id, "name": q.name, "at": q.at, "r": 7000.0, "n": int(book().around_belts), "belt": q, "ring": true})
		for o in book().swarms: for q in Data.belts.belts: if q.id == o.like: _all.append({"id": o.id, "name": o.name, "at": o.at, "r": float(o.r), "n": int(o.n), "belt": q, "ring": false})
	return _all

## The number of the swarm a point in space is close to, or -1.
static func near(at: Array, far := FAR) -> int:
	var l := all()
	for i in l.size(): if absf(at[0] - l[i].at[0]) < far and Space.dist(at, l[i].at) < far: return i
	return -1

## Its rocks: [place from the middle, radius, kind, luck 0 to 1]. Always the same ones.
static func rocks(i: int) -> Array:
	var f: Dictionary = all()[i]
	if f.has("rocks"): return f.rocks
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(f.id)
	var out := []
	var kinds: Array = f.belt.rocks.kinds
	var share := 0
	for k in kinds: share += int(k.share)
	var clumps := []
	for n in 5: clumps.append(Vector3(rng.randfn(), rng.randfn() * 0.35, rng.randfn()) * f.r * 0.33)
	var size: Array = book().size
	var tries := 0
	while out.size() < f.n and tries < 4000:
		tries += 1
		var at := Vector3.ZERO
		if f.ring:
			at = Vector3(rng.randf_range(-1, 1) * 6000.0, rng.randfn() * 480.0, rng.randf_range(-1, 1) * 6000.0)
			var in_ := maxf(absf(at.x), absf(at.z)) < 2048.0 + Space.BELT_RANGE + 60.0 and absf(at.y) < 128.0 + Space.BELT_RANGE + 60.0
			if in_ or absf(at.y) > 1300.0: continue
		else: at = clumps[rng.randi() % 5] + Vector3(rng.randfn(), rng.randfn() * 0.6, rng.randfn()) * f.r * 0.17
		if at.length() > f.r * 1.25: continue
		var r := lerpf(size[0], size[1], pow(rng.randf(), 1.8))
		var free := true
		for o in out: if at.distance_to(o[0]) < r + o[1] + 30.0:
			free = false
			break
		if not free: continue
		var pick := rng.randi() % share
		var kind := 0
		while pick >= int(kinds[kind].share):
			pick -= int(kinds[kind].share)
			kind += 1
		out.append([at, r, kind, rng.randf()])
	f.rocks = out
	return out

static func kind(i: int, n: int) -> Dictionary: return all()[i].belt.rocks.kinds[rocks(i)[n][2]]
static func health(i: int, n: int) -> float: return float(book().health[0]) + pow(rocks(i)[n][1], 2.0) * float(book().health[1])

## Which rock a line meets first: {"n", "dist"} or {}. from: seen from the middle of the swarm.
static func hit(i: int, from: Vector3, dir: Vector3, far: float, more: float, gone: Dictionary) -> Dictionary:
	var best := {}
	var l := rocks(i)
	for n in l.size():
		var at: Vector3 = l[n][0] - from
		var along := at.dot(dir)
		var r: float = l[n][1] * 0.92 + more
		if along < -r or along - r > far: continue
		var side := at.length_squared() - along * along
		if side > r * r or gone.has(n): continue
		var d := maxf(0.0, along - sqrt(r * r - side))
		if d <= far and (best.is_empty() or d < best.dist): best = {"n": n, "dist": d}
	return best

## What is in a rock, as [[item, count]]: metal and gems by what its kind holds, and some plain stone.
static func loot(i: int, n: int, rng: RandomNumberGenerator) -> Array:
	var k := kind(i, n)
	var r: float = rocks(i)[n][1]
	var got := {}
	var most := 0.0
	for o in k.ores: most += float(o[1])
	for roll in 2 + int(r / 8.0):
		var x := rng.randf() * most
		for o in k.ores:
			x -= float(o[1])
			if x > 0.0: continue
			_add(got, o[0], 1 if roll % 2 else rng.randi_range(1, 2), rng)
			break
	if k.has("gem") and rng.randf() < float(k.get("gems", 0.5)): _add(got, k.gem, 1, rng)
	_add(got, k.rock, 2 + int(r / 10.0), rng)
	return got.keys().map(func(id): return [id, got[id]])

static func _add(got: Dictionary, block: String, n: int, rng: RandomNumberGenerator) -> void:
	for d in Data.blocks[Data.bid(block)].get("drops", []): if rng.randf() <= float(d.chance): got[d.item] = int(got.get(d.item, 0)) + int(d.count) * n

## The colour of its stone, and of the glowing spots in it.
static func stone(k: Dictionary) -> Color: return Color(Data.blocks[Data.bid(k.crust)].color).lerp(Color(Data.blocks[Data.bid(k.rock)].color), 0.5)
static func glow(k: Dictionary, luck: float) -> Color:
	if k.has("gem") and luck < 0.6: return Color(Data.blocks[Data.bid(k.gem)].color)
	var o: String = k.ores[int(luck * 97.0) % k.ores.size()][0]
	for w in GLOW: if o.contains(w): return Color(GLOW[w])
	return Color.WHITE
