class_name Arena
extends RefCounted
## The colosseum: how it is built, where people stand, the kits, the waves, and what the crowd likes. Client and server
## both use it. The rules of a match: server/round_arena.gd, what one sees: client/game_arena.gd.
## Places are those of a Stage: (0, 0, 0) is the middle of the floor, people stand on 1.
## pit.gd is another place with the same names, for the same rules: whatever a match asks its place for is in both.

const FLOOR := 21.5 ## radius of the sand
const WALL := 5 ## height of the wall around it
const STANDS := Vector2(25.5, 37.5)
const TIER := 1.5 ## blocks from one row of seats to the next, each one block higher
const EDGE := 43.5
const TOP := 24
const BOX := Vector3(0.5, 9, -27) ## the seat of honour
const FROM := 15.5 ## how far from the middle everybody begins
const TOUGH := 1.0 ## of the health of what comes out of the gates
const TITLE := "THE COLOSSEUM"
const HOST := "the gates" ## who sends what one fights alone
const GIFTS := ["health", "strength", "grenade", "health", "smoke"] ## what the crowd throws down

enum {INTRO, FIGHT, BETWEEN, END}
const INTRO_TIME := 7.0
const COUNT_TIME := 3.0
const BETWEEN_TIME := 5.0
const RING_AFTER := 75.0 ## seconds until the fire closes in, so nobody can run away for ever
const RING_TIME := 45.0
const RING_LEAST := 5.0
const RING_HIT := 2.0 ## health a second outside of it

## What a fighter may choose. Everybody has the same health and no armour: the weapon makes the difference.
const KITS := [
	{"id": "gladiator", "name": "Gladiator", "text": "Sword and shield. Good at everything, best at waiting for the moment.", "icon": "iron_sword", "inv": [["iron_sword", 1], ["throwing_axe", 2]], "off": "iron_shield"},
	{"id": "hoplite", "name": "Hoplite", "text": "Spear and shield. Keeps everybody at a distance.", "icon": "iron_spear", "inv": [["iron_spear", 1], ["throwing_knife", 4]], "off": "iron_shield"},
	{"id": "crusher", "name": "Crusher", "text": "Warhammer. Slow, breaks every guard, shakes the ground.", "icon": "iron_warhammer", "inv": [["iron_warhammer", 1], ["smoke_bomb", 1]]},
	{"id": "shade", "name": "Shade", "text": "Daggers, knives and smoke. Get behind them.", "icon": "iron_dagger", "inv": [["iron_dagger", 1], ["throwing_knife", 6], ["smoke_bomb", 2]]},
	{"id": "hunter", "name": "Hunter", "text": "Bow with three kinds of arrows, and a dagger for the worst case.", "icon": "bow", "inv": [["bow", 1], ["iron_dagger", 1], ["arrow", 14], ["fire_arrow", 3], ["shock_arrow", 3]]},
	{"id": "gunner", "name": "Gunner", "text": "Blaster, few cells, one grenade. Every shot counts.", "icon": "blaster", "inv": [["blaster", 1], ["iron_dagger", 1], ["energy_cell", 2], ["grenade", 1]]},
]
static func kit(id: String) -> Dictionary:
	for k in KITS: if k.id == id: return k
	return KITS[0]

## What the crowd likes: courage, skill and something new. The same again is worth less each time.
const LIKES := {"hit": 4, "heavy": 9, "parried": 14, "dodged": 9, "thrown": 7, "shot": 5, "blast": 6, "broken": 10, "felled": 22, "last": 12, "salute": 13}
const SALUTE := 1.2 ## seconds it takes
const SALUTE_AGAIN := 9.0
const BORED := 1.5 ## of the favour is lost each second
const GIFT := 100.0

# ------------------------------------------------------------------ places
static func toward(a: float, r: float, y := 1.0) -> Vector3: return Vector3(0.5 + sin(a) * r, y, 0.5 + cos(a) * r)
## Where number i of `many` begins, in front of the gates, looking to the middle.
static func start(i: int, many: int) -> Vector3: return toward(TAU * i / maxi(2, many), FROM)
## Gate number i (0 to 3), just inside the wall.
static func gate(i: int) -> Vector3: return toward(i * PI / 2, 19.5)
static func watch(i: int) -> Vector3: return BOX + Vector3((i % 5) * 1.6 - 3.2, 0.1, -(i / 5) * 1.5)
static func outside(at: Vector3) -> bool: return Vector2(at.x - 0.5, at.z - 0.5).length() > FLOOR + 3.5 or at.y < -1.0 or at.y > 7.0 ## where nobody who fights has any business
## The flight before a match: where the eye is at k (0 to 1), and what it looks at.
static func flight(k: float) -> Array: return [toward(lerpf(2.5, 0.35, k), lerpf(33.0, 15.0, k), lerpf(20.0, 4.0, k)), Vector3(0.5, lerpf(7.0, 3.5, k), 0.5) + Vector3(0, 0, -8.0 * k)]
static func yaw(at: Vector3) -> float: return atan2(at.x - 0.5, at.z - 0.5) # to the middle
static func ring(sec: float) -> float: return FLOOR + 1.0 if sec < RING_AFTER else lerpf(FLOOR, RING_LEAST, clampf((sec - RING_AFTER) / RING_TIME, 0.0, 1.0))
static func seats() -> Array: ## [place, row, angle] of everybody who watches
	var out := []
	for row in 8:
		var r := STANDS.x + row * TIER + 0.7
		var n := int(TAU * r / 1.0)
		for i in n:
			var a := TAU * (i + 0.5 * (row % 2)) / n
			if _aisle(a) or r < 31.0 and absf(wrapf(a - PI, -PI, PI)) * r < 7.0: continue
			out.append([toward(a, r, WALL + 2 + row), row, a])
	return out
static func _aisle(a: float) -> bool: return absf(wrapf(a - PI / 12.0, -PI / 12.0, PI / 12.0)) * 31.0 < 0.9

# ------------------------------------------------------------------ building
static func build(st: Stage) -> void:
	var b := {}
	for id in ["polished_limestone", "limestone_bricks", "travertine", "worn_travertine", "white_marble", "marble_pillar", "polished_marble", "marble_bricks", "smooth_sandstone", "carved_sandstone", "crimson_polished", "crimson_bricks", "gold_block", "amber_lamp", "polished_black_marble", "worn_limestone", "red_lacquer", "sand"]: b[id] = Data.bid(id)
	for x in range(-45, 46): for z in range(-45, 46):
		var r := Vector2(x, z).length()
		if r > EDGE: continue
		var a := fposmod(atan2(x, z), TAU)
		var q := absf(wrapf(a, -PI / 4, PI / 4)) * r # blocks to the middle of the closest gate
		if r <= FLOOR: # large pale plates in rings, a band of crimson, sand worn in between
			var id: int = b.polished_limestone
			if r < 1.6: id = b.gold_block
			elif r < 3.4: id = b.crimson_polished
			elif r < 4.4: id = b.white_marble
			elif r > 10.0 and r < 11.0: id = b.crimson_polished
			elif r > 20.4: id = b.carved_sandstone
			elif int(r) % 5 == 0 or absf(wrapf(a, -PI / 8, PI / 8)) * r < 0.6: id = b.travertine
			elif hash(Vector2i(x, z)) % 9 == 0: id = b.worn_limestone
			st.put(x, 0, z, id)
			st.put(x, -1, z, b.limestone_bricks)
			continue
		if r < STANDS.x: # the wall and the way on top of it
			for y in range(-1, WALL + 1):
				if q < 2.4 and y >= 1 and y <= 3 + int(q < 1.2) and r < 24.6: continue # a gate
				var id: int = b.limestone_bricks
				if y == WALL: id = b.polished_marble
				elif y == 0: id = b.travertine
				elif r < FLOOR + 1.5: id = b.worn_travertine if y == 1 else (b.crimson_bricks if y == WALL - 1 else (b.white_marble if q < 3.4 else b.travertine))
				st.put(x, y, z, id)
			if q < 2.4 and r >= 24.6: for y in range(1, 5): st.put(x, y, z, b.polished_black_marble)
			if r < FLOOR + 1.0: # a low rim with lamps
				var lamp := absf(wrapf(a - PI / 16, -PI / 16, PI / 16)) * r < 0.5
				st.put(x, WALL + 1, z, b.gold_block if lamp else b.travertine)
				if lamp: st.put(x, WALL + 2, z, b.amber_lamp)
			continue
		if r < STANDS.y:
			var y := WALL + 1 + int((r - STANDS.x) / TIER)
			var honour := absf(x) <= 6 and z < 0 and r < 31.0
			if honour:
				st.put(x, 7, z, b.limestone_bricks)
				st.put(x, 8, z, b.crimson_polished if absi(x) < 5 else b.gold_block)
				if absi(x) == 6: st.put(x, 9, z, b.white_marble)
				continue
			st.put(x, y - 1, z, b.limestone_bricks)
			st.put(x, y, z, b.worn_travertine if _aisle(a) else (b.polished_limestone if y % 2 else b.travertine))
			continue
		# the gallery behind the seats, with arches to the inside and to the outside
		var arch := absf(wrapf(a, -PI / 24, PI / 24)) * r
		var foot := WALL + 9
		if r < 41.0:
			st.put(x, foot, z, b.white_marble)
			if r < 38.6:
				for y in range(foot + 1, TOP - 1):
					var open := arch < 1.75 and y < TOP - 4 or arch < 1.0 and y < TOP - 3
					if not open: st.put(x, y, z, b.marble_pillar if y < TOP - 4 else b.travertine)
			st.put(x, TOP - 1, z, b.polished_marble)
			st.put(x, TOP, z, b.crimson_bricks if r < 38.6 else b.travertine)
			if r > 39.5 and r < 40.6 and arch < 0.6: st.put(x, foot + 1, z, b.amber_lamp)
			continue
		for y in range(-6, TOP + 2):
			var k := posmod(y, 8)
			var hole := y < TOP - 1 and k > 0 and (arch < 1.7 and k < 6 or arch < 1.0 and k < 7)
			if hole and r > 41.9 or hole and y > foot: continue
			st.put(x, y, z, b.amber_lamp if hole and k == 1 and arch < 0.5 else (b.white_marble if k == 0 or y == TOP + 1 else (b.travertine if hash(Vector3i(x, y, z)) % 7 else b.worn_travertine)))
	for x in [-5, 5]: for z in [-24, -29]: for y in range(9, 14): st.put(x, y, z, b.marble_pillar)
	for x in range(-6, 7): for z in range(-30, -22): st.put(x, 14, z, b.crimson_bricks if absi(x) < 6 and z > -30 and z < -23 else b.gold_block)
	for x in range(-1, 2): st.put(x, 9, -29, b.gold_block)
	for x in [-1, 1]: st.put(x, 10, -29, b.gold_block)

static var _built := {} ## the blocks as slot 0 has them: worked out once, every further match only shifts them
static func raise(st: Stage) -> void:
	if _built.is_empty():
		var first := Stage.new(0)
		build(first)
		_built = first.cols
	st.cols = {}
	for k in _built: st.cols[k + Vector2i(0, st.slot * Stage.APART / 32)] = _built[k]
