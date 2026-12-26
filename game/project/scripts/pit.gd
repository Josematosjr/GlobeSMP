class_name Pit
extends RefCounted
## The fight club in a cellar: eight walls of bricks and sheet metal, neon, a bar, and people right at the rail. Nobody
## brings a weapon. The same names as in arena.gd, so the same match runs here: server/round_pit.gd, client/game_pit.gd.

const FLOOR := 10.0 ## to the wall of the pit, measured to the middle of one of its eight sides
const WALL := 4
const ROW := 1.6 ## from one row of people to the next, each one block higher
const ROWS := 4
const EDGE := 19.0
const TOP := 16
const FROM := 7.0
const TOUGH := 0.45 ## one meets them with bare hands
const PUNCH := 2.2 ## fists do as much more here among players, or it would take all evening
const TITLE := "THE PIT"
const HOST := "the house"
const RING_AFTER := 60.0
const RING_TIME := 30.0
const RING_LEAST := 3.0
const RING_HIT := 2.0

const KITS := [{"id": "fists", "name": "Bare hands", "text": "Nothing but your hands.", "icon": "leather", "inv": []}]
static func kit(_id: String) -> Dictionary: return KITS[0]

## What people throw in: how often it holds before it breaks, or how many there are. Good for one or two fighters, never for a whole round.
const THINGS := {"iron_sword": 4, "iron_spear": 5, "iron_dagger": 6, "iron_warhammer": 3, "iron_shield": 4, "throwing_axe": 2, "throwing_knife": 3, "smoke_bomb": 1}
const FIRST := 2.5 ## seconds until the first thing flies in
const EVERY := 8.0
const LYING := 3 ## not more than that at once
const GIFTS := ["health", "strength", "health", "iron_shield", "throwing_axe", "smoke_bomb"]

## How far out in a room of eight sides.
static func out(x: float, z: float) -> float: return maxf(maxf(absf(x), absf(z)), (absf(x) + absf(z)) * 0.70711)
static func toward(a: float, r: float, y := 1.0) -> Vector3: return Arena.toward(a, r, y)
static func side(a: float, r: float, y := 1.0) -> Vector3: return toward(a, r / out(sin(a), cos(a)), y) ## the same along the eight sides
static func start(i: int, many: int) -> Vector3: return toward(TAU * i / maxi(2, many), FROM)
static func gate(i: int) -> Vector3: return toward(i * PI / 2, 8.6)
static func watch(i: int) -> Vector3: return side(PI + (i % 5 - 2) * 0.13, FLOOR + 2.4 + (i / 5) * ROW, WALL + 1.05 + i / 5) ## at the rail, among the people
static func yaw(at: Vector3) -> float: return Arena.yaw(at)
static func ring(sec: float) -> float: return FLOOR + 1.0 if sec < RING_AFTER else lerpf(FLOOR, RING_LEAST, clampf((sec - RING_AFTER) / RING_TIME, 0.0, 1.0))
static func outside(at: Vector3) -> bool: return out(at.x - 0.5, at.z - 0.5) > FLOOR + 1.2 or at.y < -1.0 or at.y > 4.5
static func flight(k: float) -> Array: return [toward(lerpf(1.9, 0.35, k), lerpf(15.0, 9.4, k), lerpf(11.5, 3.4, k)), Vector3(0.5, lerpf(6.0, 2.4, k), 0.5) + Vector3(0, 0, -4.0 * k)]

static func seats() -> Array: ## [place, row, angle], as Arena.seats()
	var list := []
	for row in ROWS:
		var r := FLOOR + 2.4 + row * ROW
		var n := int(TAU * r / 0.95)
		for i in n:
			var a := TAU * (i + 0.5 * (row % 2)) / n
			if row < 2 and absf(a - PI) * r < 4.6: continue # who has fallen looks on from there
			if _aisle(a, r) or _bar(toward(a, r)) or row == ROWS - 1 and absf(wrapf(a - PI / 4, -PI / 4, PI / 4)) * r < 3.4: continue # barrels stand there
			list.append([side(a, r, WALL + 1 + row), row, a])
	return list
static func _aisle(a: float, r: float) -> bool: return absf(wrapf(a - PI / 4, -PI / 4, PI / 4)) * r < 0.95
static func _bar(p: Vector3) -> bool: return absf(p.x - 0.5) < 7.5 and p.z < -FLOOR - 4.0

static func build(st: Stage) -> void:
	var b := {}
	for id in ["brick_block", "cracked_bricks", "polished_slate", "slate_bricks", "concrete_tiles", "corrugated_metal", "steel_beam", "metal_panel", "orange_trim", "black_concrete", "grey_concrete", "red_concrete", "spruce_planks", "spruce_log", "polished_black_marble", "amber_lamp", "lamp", "azure_lamp", "green_glass", "yellow_glass", "red_glass", "blue_glass", "barrel", "crate", "path_stones", "reinforced_concrete"]: b[id] = Data.bid(id)
	for x in range(-20, 21): for z in range(-20, 21):
		var r := out(x, z)
		if r > EDGE + 0.5: continue
		var a := fposmod(atan2(x, z), TAU)
		var luck := hash(Vector2i(x, z)) % 11
		var way: bool = mini(absi(x), absi(z)) <= 1 # in the middle of the four long sides
		var corner := absf(absf(x) - absf(z)) < 1.5 # the four slanted sides
		if r <= FLOOR: # plates, worn, with a red ring to fight in
			var c := Vector2(x, z).length()
			var id: int = b.concrete_tiles if luck else b.grey_concrete
			if c < 0.5: id = b.lamp
			elif c < 1.6: id = b.red_concrete
			elif c > 5.2 and c < 6.3: id = b.red_concrete
			elif r > FLOOR - 1.0: id = b.polished_slate
			st.put(x, 0, z, id)
			st.put(x, -1, z, b.reinforced_concrete)
		elif r <= FLOOR + 1.5: # the wall of the pit, with four doors
			for y in range(-1, WALL + 1):
				var id: int = b.corrugated_metal
				var post := mini(absi(x), absi(z)) == 2 or corner and absi(absi(x) - absi(z)) == 1
				if y <= 0: id = b.reinforced_concrete
				elif y == 3 and post and r <= FLOOR + 1.0: id = b.amber_lamp # beside the doors and in the slanted walls
				elif y == WALL: id = b.orange_trim if r <= FLOOR + 1.0 else b.metal_panel
				elif way: id = b.black_concrete if mini(absi(x), absi(z)) < 1 or y < 3 else b.steel_beam
				elif post: id = b.steel_beam
				st.put(x, y, z, id)
		elif r <= EDGE - 1.0: # rows of people, a bar behind them in the north
			var row := mini(ROWS - 1, int((r - FLOOR - 1.5) / ROW))
			var bar := _bar(Vector3(x + 0.5, 0, z + 0.5))
			var y := WALL + (2 if bar else row)
			st.put(x, y - 1, z, b.slate_bricks)
			st.put(x, y, z, b.spruce_planks if bar else (b.metal_panel if _aisle(a, r) else (b.grey_concrete if row % 2 else b.concrete_tiles)))
			if bar and z == -15 and absi(x) < 7:
				st.put(x, y + 1, z, b.spruce_log if absi(x) % 3 == 0 else b.spruce_planks)
			elif bar and z == -18 and absi(x) < 7: # bottles with light behind them
				for k in range(1, 5): st.put(x, y + k, z, b.spruce_log if absi(x) == 6 or k == 1 or k == 4 else ([b.green_glass, b.yellow_glass, b.red_glass, b.blue_glass][absi(x * 3 + k) % 4] if absi(x) % 2 else b.amber_lamp))
		if r > EDGE - 1.0: # the walls of the cellar
			for y in range(-1, TOP + 1):
				var id: int = b.brick_block if (hash(Vector3i(x, y, z)) % 31) else b.cracked_bricks
				if y < WALL + ROWS + 1: id = b.slate_bricks
				elif posmod(mini(absi(x), absi(z)) if not corner else absi(absi(x) - absi(z)) + 4, 7) == 4: id = b.amber_lamp if y == 11 and (x + z) % 2 == 0 else b.steel_beam
				st.put(x, y, z, id)
		else: # the ceiling: dark, on beams, light over the pit
			var beam: bool = absi(x) == 7 or absi(z) == 7
			st.put(x, TOP, z, b.black_concrete)
			if beam: st.put(x, TOP - 1, z, b.steel_beam)
			if absi(x) == 5 and absi(z) == 5: # four big lamps hang low over the fight
				for y in range(10, TOP): st.put(x, y, z, b.lamp if y == 10 else b.steel_beam)
	for i in 4: for k in 3: # barrels and crates where the slanted walls meet
		var q := side(PI / 4 + i * PI / 2 + (k - 1) * 0.13, 17.2, 0)
		st.put(floori(q.x), WALL + ROWS, floori(q.z), b.barrel if k != 1 else b.crate)

static var _built := {}
static func raise(st: Stage) -> void: ## as Arena.raise()
	if _built.is_empty():
		var first := Stage.new(0)
		build(first)
		_built = first.cols
	st.cols = {}
	for k in _built: st.cols[k + Vector2i(0, st.slot * Stage.APART / 32)] = _built[k]
