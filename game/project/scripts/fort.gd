class_name Fort
extends RefCounted
## Fortresses: a nation raises a war banner on its land, others may storm the place. They fight over a copy of it in space
## (fort_ground.gd), so nobody ever loses land, blocks or belongings. Numbers and places for both sides; the rules of a siege:
## server/round_fort.gd, who may challenge whom and what a nation has won: server/part_fort.gd, what one sees: client/game_fort.gd.

const BLOCK := "war_banner"
const R := 30 ## blocks around the banner that are fought over
const UP := 36 ## above the ground it stands on
const DOWN := 12

const ZONE := 3.6 ## whoever stands so close to the banner takes it or keeps it
const HIGH := 3.0 ## and not further above or below
const HOLD := 20.0 ## seconds the attackers need there
const STEPS := 3 ## what they have reached of it they keep, in so many steps
const FASTER := 0.3 ## each further attacker beside it
const SLIPS := 0.6 ## of a second it loses each second while only defenders are there
const TIMES := {3: 180.0, 5: 300.0, 8: 480.0}
const OVERTIME := 30.0 ## at most, while attackers still stand at the banner
const AGAIN := [6.0, 9.0] ## seconds until a fallen attacker or defender is back
const SAFE := 2.5 ## seconds nobody can hurt them then
const GUNS := 80.0 ## the attackers' guns open the wall, if there is one in the straight way
const AIMING := 6.0 ## seconds everybody hears it coming
const DECK_HURTS := 4.0 ## health a second a defender loses on the attackers' deck
const INTRO := 7.0
const END := 7.0
const COUNT := 3.0
const TEAM := ["Attackers", "Defenders"]
enum {FLY, FIGHT, OVER}

## Those the server plays: how many for each player one side has more, and how often they come again.
const HANDS := 1.7
const MORE := 0.5 ## for each of them, for each minute the siege may last
const MOST := 9
const NPC_AGAIN := 9.0
const GUARDS := ["keep_guard", "keep_guard", "keep_archer"]
const RAIDERS := ["raider_scout", "raider_scout", "raider_gunner", "raider_guard"]

const POWER := 0.8 ## how hard they hit

const DAYS := 3 ## a won crest hangs so long at the banner at home
const CRESTS := 3 ## and not more of them
const PAUSE := 600.0 ## seconds between two sieges of one fortress
const WAIT := 30.0 ## seconds the people of a fortress have to answer before it can begin

const KITS := Arena.KITS
static func kits() -> Array: return KITS
static func kit(id: String) -> Dictionary: return Arena.kit(id)

## Titles of a nation, by the sieges it held and won against other people.
const NAMES := [[0, "Untested"], [1, "Tested"], [3, "Watchful"], [7, "Steadfast"], [15, "Feared"], [30, "Unbroken"]]
static func worth(war: Dictionary) -> int: return int(war.get("held", 0)) + int(war.get("taken", 0))
static func title(war: Dictionary) -> String:
	var out := ""
	for q in NAMES: if worth(war) >= q[0]: out = q[1]
	return out
static func left(war: Dictionary) -> int: ## until the next title, 0: there is none
	for q in NAMES: if q[0] > worth(war): return q[0] - worth(war)
	return 0

## One step of the struggle for the banner. held: seconds so far; attackers and defenders beside it.
static func struggle(held: float, a: int, d: int, dt: float) -> float:
	if a > 0 and d > 0: return held
	if a > 0: return minf(HOLD, held + dt * (1.0 + FASTER * (a - 1)))
	return maxf(floorf(held / HOLD * STEPS + 0.001) * HOLD / STEPS, held - dt * SLIPS) if d > 0 else held

static func near_banner(p: Vector3) -> bool: return Vector2(p.x - 0.5, p.z - 0.5).length() <= ZONE and absf(p.y - 1.0) <= HIGH

# ------------------------------------------------------------------ the deck of the attackers
const DECK_FROM := R + 3
const DECK_LONG := 11
const DECK_WIDE := 5 ## to each side
## A wall of light keeps everybody on board until it begins.
static func barrier(g: FortGround, on: bool) -> Array:
	var l := []
	for side in range(-1, 2): for y in 3:
		var p := deck(g.landing, g.out, 0, side)
		l.append([floori(p.x), g.landing.y + y, floori(p.z), Data.bid("energy_barrier") if on else 0])
	return l
## A place on the deck: so far out from its gangway and so far to the side.
static func deck(landing: Vector3i, out: Vector2i, far: float, side: float, y := 0.0) -> Vector3:
	var o := Vector3(out.x, 0, out.y)
	var s := Vector3(-out.y, 0, out.x)
	var mid := Vector3(landing.x if out.x == 0 else 0, landing.y, landing.z if out.y == 0 else 0)
	return mid + o * (DECK_FROM + far) + s * side + Vector3(0.5, y, 0.5)
static func on_deck(landing: Vector3i, out: Vector2i, p: Vector3) -> bool:
	var q := p - deck(landing, out, 0, 0)
	return q.dot(Vector3(out.x, 0, out.y)) > -1.0 and absf(q.dot(Vector3(-out.y, 0, out.x))) < DECK_WIDE + 1.5 and absf(q.y) < 6.0
static func begins(landing: Vector3i, out: Vector2i, i: int) -> Vector3: return deck(landing, out, 3.4 + (i / 4) * 1.8, (i % 4 - 1.5) * 2.0)

## A ship like a wedge that has tied up at the island, with a gangway to the landing and two guns.
static func ship(st: Stage, g: FortGround) -> void:
	var b := {}
	for id in ["metal_panel", "steel_beam", "spruce_planks", "metal_grate", "orange_trim", "azure_lamp", "amber_lamp", "slate_bricks", "black_concrete", "corrugated_metal"]: b[id] = Data.bid(id)
	var put := func(far: int, side: int, y: int, id: int) -> void:
		var p := deck(g.landing, g.out, far, side)
		st.put(floori(p.x), g.landing.y + y, floori(p.z), id)
	var from: int = (g.landing.x if g.out.x != 0 else g.landing.z) * (g.out.x + g.out.y) - DECK_FROM
	for far in range(from, 0): for side in range(-1, 2): # the gangway: level, three wide, nothing in the way
		put.call(far, side, -1, b.spruce_planks if side == 0 or far % 4 else b.steel_beam)
		for y in range(0, 4): put.call(far, side, y, 0)
	for far in range(0, DECK_LONG + 6):
		var wide := DECK_WIDE if far < DECK_LONG else DECK_WIDE - (far - DECK_LONG + 1)
		if wide < 0: break
		for side in range(-wide, wide + 1):
			var edge := absi(side) == wide or far == 0 and absi(side) > 1 or far >= DECK_LONG and absi(side) >= wide - 1
			put.call(far, side, -1, b.orange_trim if edge else (b.metal_grate if far % 5 == 2 and absi(side) < 4 else b.spruce_planks))
			for y in range(2, 5 - absi(side) / 2 - maxi(0, far - DECK_LONG) / 2): put.call(far, side, -y, b.corrugated_metal if y == 3 else b.metal_panel)
			if edge and (far == 0 or absi(side) == wide): put.call(far, side, 0, b.amber_lamp if far % 5 == 0 and absi(side) == wide else b.metal_panel)
	for side in [-4, 4]: # the guns, on blocks, looking at the fortress
		for y in 2: put.call(1, side, y, b.slate_bricks)
	for far in range(DECK_LONG - 1, DECK_LONG + 2): for side in range(-1, 2): for y in 3: put.call(far, side, y, b.black_concrete if y == 1 and far == DECK_LONG - 1 else b.metal_panel) # a small bridge
	put.call(DECK_LONG, 0, 3, b.azure_lamp)

# ------------------------------------------------------------------ the fortress anybody may storm
## Ember Keep, for whoever has no nation or wants to try. Two walls, a moat, a keep with the banner on its roof.
const KEEP := "Ember Keep"
const RAID_CREST := {"shape": 8, "a": 4, "b": 10} ## the raiders of a drill
const FREE_CREST := {"shape": 11, "a": 3, "b": 8} ## attackers without a nation
const KEEP_CREST := {"shape": 1, "a": 10, "b": 9}
const YARD := -9 ## the ground of its yard
static var _keep := {}
static func keep(x: int, y: int, z: int) -> int:
	if _keep.is_empty(): _raise()
	return _keep.get(Vector3i(x, y, z), 0)

static func _raise() -> void:
	var b := {}
	for id in ["grass_block", "dirt", "stone", "water", "stone_bricks", "slate_bricks", "polished_slate", "smooth_stone", "path_stones", "spruce_planks", "spruce_log", "slate_roof", "red_roof", "amber_lamp", "red_concrete", "mossy_bricks", "cracked_bricks", "gold_block", "crate", "barrel", "black_concrete", "hay_bale", "gravel"]: b[id] = Data.bid(id)
	var put := func(x: int, y: int, z: int, id: int) -> void:
		if id: _keep[Vector3i(x, y, z)] = id
		else: _keep.erase(Vector3i(x, y, z))
	var fill := func(x0: int, y0: int, z0: int, x1: int, y1: int, z1: int, id: int) -> void:
		for x in range(x0, x1 + 1): for y in range(y0, y1 + 1): for z in range(z0, z1 + 1): put.call(x, y, z, id)
	var brick := func(x: int, y: int, z: int) -> int:
		var k := posmod(hash(Vector3i(x, y, z)), 23)
		return b.mossy_bricks if k < 2 and y < YARD + 4 else (b.cracked_bricks if k == 2 else (b.slate_bricks if y < YARD + 3 else b.stone_bricks))
	for x in range(-R, R + 1): for z in range(-R, R + 1): # the ground, a moat around the wall
		if x * x + z * z > R * R: continue
		var m := maxi(absi(x), absi(z))
		var y := YARD - (1 if m > 24 and hash(Vector2i(x >> 2, z >> 2)) % 3 == 0 else 0)
		for t in range(-DOWN, y): put.call(x, t, z, b.dirt if t > y - 3 else b.stone)
		put.call(x, y, z, b.grass_block)
		if m >= 18 and m <= 21:
			put.call(x, YARD - 2, z, b.gravel)
			for t in [YARD - 1, YARD]: put.call(x, t, z, b.water)
		elif m < 15: put.call(x, YARD, z, b.path_stones if hash(Vector2i(x, z)) % 4 else b.smooth_stone)
	for x in range(-17, 18): for z in range(-17, 18): # the wall, three thick, to walk on
		var m := maxi(absi(x), absi(z))
		if m < 15: continue
		for y in range(YARD - 1, YARD + 8): put.call(x, y, z, brick.call(x, y, z))
		put.call(x, YARD + 7, z, b.polished_slate)
		if m == 17 and posmod(x + z, 3): put.call(x, YARD + 8, z, b.stone_bricks)
		if m == 17 and posmod(x + z, 3) == 1: put.call(x, YARD + 9, z, b.polished_slate)
		if m == 17 and (x + z) % 8 == 0: put.call(x, YARD + 5, z, b.amber_lamp)
	for cx in [-16, 16]: for cz in [-16, 16]: # towers in the corners
		for x in range(-4, 5): for z in range(-4, 5):
			var r := Vector2(x, z).length()
			if r > 4.4: continue
			for y in range(YARD - 1, YARD + 14):
				var hollow := r < 3.0 and y > YARD + 7 and y < YARD + 13
				var door: bool = y in [YARD + 8, YARD + 9] and (absi(x) < 2 and signi(z) == -signi(cz) or absi(z) < 2 and signi(x) == -signi(cx))
				var slit: bool = y in [YARD + 10, YARD + 11] and (x == 0 or z == 0)
				put.call(cx + x, y, cz + z, 0 if hollow or door or slit else (b.polished_slate if y == YARD + 13 or y == YARD + 7 else brick.call(cx + x, y, cz + z)))
			for y in 6: if r <= 5.0 - y: put.call(cx + x, YARD + 14 + y, cz + z, b.red_roof)
		put.call(cx, YARD + 12, cz, b.amber_lamp)
	for z in [-1, 1]: # two gates, south and north, each with a bridge
		for x in range(-2, 3): for d in range(15, 18): for y in range(YARD + 1, YARD + 6 - int(absi(x) == 2)): put.call(x, y, d * z, 0)
		fill.call(-2, YARD, mini(15 * z, 17 * z), 2, YARD, maxi(15 * z, 17 * z), b.polished_slate)
		for x in [-3, 3]: for y in range(YARD + 1, YARD + 7): put.call(x, y, 18 * z, b.polished_slate if y != YARD + 4 else b.amber_lamp)
		fill.call(-2, YARD, mini(18 * z, 22 * z), 2, YARD, maxi(18 * z, 22 * z), b.spruce_planks)
		for x in [-2, 2]: for d in [18, 20, 22]: put.call(x, YARD + 1, d * z, b.spruce_log)
	for x in [-14, 14]: # stairs up to the wall
		for k in 7: for w in 2: fill.call(x - w * signi(x), YARD + 1, -4 + k, x - w * signi(x), YARD + 1 + k, -4 + k, b.polished_slate)
		fill.call(mini(x, x - signi(x)), YARD + 1, 3, maxi(x, x - signi(x)), YARD + 7, 4, b.stone_bricks)
	for x in range(-7, 8): for z in range(-7, 8): # the keep, its roof is the ground under the banner
		var m := maxi(absi(x), absi(z))
		for y in range(YARD, 1):
			var shell := m == 7 or y == 0
			put.call(x, y, z, (b.polished_slate if y == 0 else brick.call(x, y, z)) if shell else (b.spruce_planks if y == YARD else 0))
		if m == 7 and posmod(x + z, 3): put.call(x, 1, z, b.stone_bricks)
		if m == 7 and posmod(x + z, 3) == 1: put.call(x, 2, z, b.polished_slate)
		if m <= 3: put.call(x, 0, z, b.red_concrete if m == 3 or m == 0 else b.smooth_stone)
	for x in [-7, 7]: for z in [-7, 7]: fill.call(x, YARD, z, x, 4, z, b.polished_slate)
	for x in [-7, 7]: for z in [-7, 7]: put.call(x, 5, z, b.amber_lamp)
	for x in range(-1, 2): for y in range(YARD + 1, YARD + 5): # through the middle of the keep, from east and west
		for z in [-7, 7]: put.call(x, y, z, 0)
	for k in 9: # inside: a stair along the wall, up to a hatch in the roof
		var x := -5 + k
		fill.call(x, YARD + 1, 4, x, YARD + 1 + k, 6, b.spruce_planks)
		for y in range(YARD + 2 + k, 1): for z in range(4, 7): put.call(x, y, z, 0)
	for x in [-5, 5]: for z in [-5, 0]: put.call(x, YARD + 5, z, b.amber_lamp)
	for k in 10: # and one outside in the west, narrow
		fill.call(-9, YARD + 1, 5 - k, -8, YARD + k, 5 - k, b.stone_bricks)
	fill.call(-9, 0, -5, -8, 0, -4, b.polished_slate)
	for y in [1, 2]: for z in [-5, -4]: put.call(-7, y, z, 0)
	for q in [[-11, 9, "crate"], [-12, 9, "crate"], [-11, 10, "barrel"], [10, -10, "hay_bale"], [11, -10, "hay_bale"], [11, -9, "hay_bale"], [9, 11, "crate"], [12, 6, "barrel"], [-10, -12, "barrel"], [6, -12, "crate"], [-6, 12, "crate"], [-6, 13, "crate"]]:
		put.call(q[0], YARD + 1, q[1], b[q[2]])
		if q[0] in [-11, 11]: put.call(q[0], YARD + 2, q[1], b[q[2]])
	for x in range(-12, -8): for z in range(-13, -9): # a small forge with a roof
		if x in [-12, -9] and z in [-13, -10]: fill.call(x, YARD + 1, z, x, YARD + 3, z, b.spruce_log)
		put.call(x, YARD + 4, z, b.slate_roof)
