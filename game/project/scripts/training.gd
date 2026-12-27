class_name Training
extends RefCounted
## The training yard: six drills, one for each way to fight. What stands where and when, what it is worth, the medals, and
## the yard itself. Client and server both use it. The rules: server/round_training.gd, what one sees: client/game_training.gd.
## Everybody has a court of their own with the same course, so several can measure themselves at the same time.
## A drill is worth 1,000 points, whatever is in it: points are shared out by worth.

const COURTS := 4
const PITCH := 26 ## blocks from one court to the next
const BASE := Vector3(0.5, 1, 0.5) ## where one stands in the middle of a court
const LINE := 4.5 ## one shoots from behind this line

enum {INTRO, READY, FIGHT, BETWEEN, END}
const INTRO_TIME := 4.0
const READY_TIME := 6.0
const BETWEEN_TIME := 5.0
const END_TIME := 12.0

const FULL := 1000
const QUICK := 0.35 ## of its time: whoever is done by then gets everything
const SLOW := 0.55 ## what is left of the points at the last moment
const FRIEND := 40 ## lost for hitting a friend
const HURT := 15 ## lost for being hit
const MEDALS := ["", "Bronze", "Silver", "Gold"]
const METAL := ["#8A86A0", "#C98652", "#D5DDE8", "#FFC861"]

## Groups come one after the other, the next when the last one is done or its time is over: [what, how many, seconds, more].
## r: how far away [from, to], arc: how far to each side, hp: health, worth, high, rail: how far it slides to each side, gaze: "you" or "round".
const DRILLS := [
	{"id": "blade", "name": "The third blow", "style": "Blademaster", "icon": "iron_sword", "medals": [350, 600, 800],
	 "text": "Three full blows in a row fell a dummy. Walk around a shield, or beat on it until it breaks.",
	 "inv": [["iron_sword", 1]],
	 "groups": [["dummy", 1, 7], ["dummy", 2, 9], ["guard", 1, 9], ["dummy", 3, 11], ["guard", 2, 12], ["dummy", 2, 8], ["guard", 2, 11], ["dummy", 4, 13]]},
	{"id": "shield", "name": "Hold the line", "style": "Vanguard", "icon": "iron_shield", "medals": [350, 600, 800],
	 "text": "Raise the shield in the last moment and the shot flies back. Held up too long, it wears you out.",
	 "inv": [["iron_sword", 1]], "off": "iron_shield", "bolts": 24, "every": [2.1, 1.25],
	 "groups": [["turret", 3, 60, {"r": [13, 13], "arc": 0.75, "high": 2}]]},
	{"id": "bow", "name": "The long lane", "style": "Marksman", "icon": "bow", "medals": [350, 600, 800], "line": true,
	 "text": "Hold the aim until the string is all the way back, then shoot. Aim above what is far. Some of them don't hold still.",
	 "inv": [["bow", 1], ["arrow", 90]],
	 "groups": [["target", 2, 9, {"r": [12, 15]}], ["target", 3, 11, {"r": [17, 22]}], ["target", 2, 9, {"r": [13, 16], "rail": 4}], ["target", 3, 12, {"r": [25, 32], "worth": 14}], ["target", 3, 12, {"r": [18, 26], "rail": 5, "worth": 14}], ["target", 1, 7, {"r": [33, 33], "worth": 20}]]},
	{"id": "blaster", "name": "Friend or foe", "style": "Gunslinger", "icon": "blaster", "medals": [400, 650, 850],
	 "text": "Red ones first and quickly. Blue ones are friends. Reload when there is a moment, not when you have to.",
	 "inv": [["blaster", 1], ["energy_cell", 12]],
	 "groups": [["foe", 2, 4.0], ["foe", 2, 3.6, {"friends": 1}], ["foe", 3, 4.2, {"friends": 1}], ["foe", 1, 2.0], ["foe", 3, 4.0, {"friends": 2, "arc": 2.0}], ["foe", 1, 1.8], ["foe", 4, 4.4, {"friends": 2, "arc": 2.4}], ["foe", 2, 2.6, {"friends": 2, "arc": 2.4}], ["foe", 5, 5.0, {"friends": 2, "arc": 2.8}]]},
	{"id": "dagger", "name": "Never seen", "style": "Infiltrator", "icon": "iron_dagger", "medals": [350, 600, 800],
	 "text": "Their shields stop everything from the front. Get behind them, draw back and strike once.",
	 "inv": [["iron_dagger", 1], ["smoke_bomb", 2]],
	 "groups": [["watcher", 1, 8], ["watcher", 2, 11], ["watcher", 2, 10, {"gaze": "you"}], ["watcher", 3, 13], ["watcher", 3, 14, {"gaze": "you"}], ["watcher", 4, 15]]},
	{"id": "fists", "name": "Bare hands", "style": "Brawler", "icon": "leather", "medals": [400, 650, 850],
	 "text": "Nothing in your hands. The third blow in a row staggers, and a jump comes down on all around you.",
	 "inv": [],
	 "groups": [["dummy", 2, 6, {"hp": 3}], ["dummy", 3, 7, {"hp": 3}], ["dummy", 4, 8, {"hp": 3, "r": [3, 5]}], ["dummy", 2, 6, {"hp": 6}], ["dummy", 5, 9, {"hp": 3, "r": [3, 7]}], ["dummy", 3, 10, {"hp": 6}], ["dummy", 6, 11, {"hp": 3}]]},
]
## What a kind of target is like if the group doesn't say otherwise.
const KIND := {
	"dummy": {"r": [4, 8], "arc": 2.6, "hp": 18, "worth": 10},
	"guard": {"r": [4, 7], "arc": 1.8, "hp": 13, "worth": 18, "gaze": "you", "off": "iron_shield"},
	"watcher": {"r": [4, 8], "arc": 2.4, "hp": 9, "worth": 14, "gaze": "round", "off": "iron_shield"},
	"target": {"r": [12, 30], "arc": 0.5, "hp": 4.5, "worth": 10},
	"foe": {"r": [8, 13], "arc": 1.3, "hp": 1.5, "worth": 10},
	"friend": {"r": [7, 12], "arc": 1.6, "hp": 1.5, "worth": 0},
	"turret": {"r": [13, 13], "arc": 1.0, "hp": 999, "worth": 0},
}
const PARRY := 0.7 ## of what a bolt is worth
const RETURN := 0.3 ## and this when it hits where it came from
const BLOCK := 0.4

static func drill(id: String) -> Dictionary:
	for d in DRILLS: if d.id == id: return d
	return DRILLS[0]
static func medal(id: String, points: int) -> int: ## 0 none, 1 bronze, 2 silver, 3 gold
	var n := 0
	for m in drill(id).medals: n += int(points >= m)
	return n
## Which drills a round goes through.
static func plan(what: String) -> Array: return DRILLS.map(func(d): return d.id) if what == "all" else [what]

## The whole course of a drill: a list of groups, each {sec, list: [{kind, at, hp, share, ...}]}. The same for everybody, always.
static func course(id: String) -> Array:
	var d := drill(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("yard " + id)
	var out := []
	var all := 0.0
	for g in d.groups:
		var more: Dictionary = g[3] if g.size() > 3 else {}
		var list := []
		var many: int = g[1] + int(more.get("friends", 0))
		var order := range(many)
		for i in range(many - 1, 0, -1): # friends stand among the others
			var j := rng.randi() % (i + 1)
			var x = order[i]
			order[i] = order[j]
			order[j] = x
		var side := rng.randf_range(-0.4, 0.4)
		for i in many:
			var kind: String = g[0] if i < int(g[1]) else "friend"
			var t: Dictionary = KIND[kind].merged({} if kind == "friend" else more, true)
			t.arc = more.get("arc", t.arc)
			t.kind = kind
			var a: float = lerpf(-t.arc, t.arc, (order[i] + 0.5) / many) + (rng.randf_range(-0.12, 0.12) + side) * float(d.get("bolts", 0) == 0) * minf(1.0, float(t.arc))
			var r := rng.randf_range(t.r[0], t.r[1])
			var from: float = LINE if d.get("line", false) else 0.0
			var wide := 10.0 - float(t.get("rail", 0))
			t.at = Vector3(clampf(sin(a) * r, -wide, wide), 1.0 + float(t.get("high", 0)), clampf(from - cos(a) * r, -31.0, 8.5))
			t.beat = rng.randf_range(4.0, 6.0)
			all += float(t.worth)
			list.append(t)
		out.append({"sec": float(g[2]), "list": list})
	for g in out: for t in g.list: t.share = float(t.worth) / maxf(1.0, all) * FULL
	return out
## What is left of the points after this part of its time (0 to 1).
static func speed(k: float) -> float: return lerpf(1.0, SLOW, clampf((k - QUICK) / (1.0 - QUICK), 0.0, 1.0))

# ------------------------------------------------------------------ places
static func mid(i: int) -> Vector3: return BASE + Vector3((i - (COURTS - 1) * 0.5) * PITCH, 0, 0)
static func start(i: int, id: String) -> Vector3: return mid(i) + Vector3(0, 0, LINE + 1.5 if drill(id).get("line", false) else 0.0)
## A creature at this place of a court looks to its middle.
static func yaw(at: Vector3) -> float: return atan2(-at.x, -at.z)
static func watch(n: int) -> Vector3: return Vector3((n % 8) * 3 - 10, 7.0, 15.5)
static func seats() -> Array: ## who looks on from the gallery, as Arena.seats()
	var out := []
	for i in COURTS: for row in 2: for k in 9:
		if k == 4 and row == 0 or (k * 7 + row * 3 + i * 5) % 11 < 3: continue # some places are free
		out.append([mid(i) + Vector3((k - 4) * 2.4 + row * 0.7, 1.0 + row, 14.0 + row * 2.0), row, 0.03 * i])
	return out

# ------------------------------------------------------------------ building
static func build(st: Stage) -> void:
	var b := {}
	for id in ["smooth_sandstone", "sandstone_bricks", "carved_sandstone", "polished_limestone", "limestone_bricks", "travertine", "worn_travertine", "crimson_polished", "crimson_bricks", "white_marble", "marble_pillar", "spruce_planks", "spruce_log", "dark_glass", "amber_lamp", "lush_grass", "path_stones", "red_roof", "cypress_log", "cypress_leaves", "gold_block", "hay_bale", "lantern", "barrel", "crate", "sand"]: b[id] = Data.bid(id)
	var half := COURTS * PITCH / 2
	for x in range(-half - 1, half + 2):
		var i := clampi(floori(float(x + half) / PITCH), 0, COURTS - 1)
		var u := x - roundi(mid(i).x - 0.5) # to the middle of this court
		var wall := absi(u) > 11
		for z in range(-38, 21):
			st.put(x, -1, z, b.limestone_bricks)
			st.put(x, -2, z, b.limestone_bricks)
			if z >= 11: # the gallery behind
				_gallery(st, b, x, z, u, wall)
				continue
			if z <= -34: # the wall at the far end
				var niche := absi(posmod(u + 3, 6) - 3) < 2
				for y in range(0, 10):
					if niche and z == -34 and y >= 1 and y <= 6 - absi(posmod(u + 3, 6) - 3): continue
					st.put(x, y, z, b.white_marble if y == 7 else (b.crimson_bricks if y == 8 else (b.worn_travertine if hash(Vector3i(x, y, z)) % 9 == 0 else b.sandstone_bricks)))
				if z == -34: st.put(x, 0, z, b.travertine)
				for y in [10, 11]: if z <= -35 + (11 - y): st.put(x, y, z, b.red_roof)
				continue
			if wall:
				st.put(x, 0, z, b.limestone_bricks)
				var post := posmod(z, 7) == 0
				for y in range(1, 5): st.put(x, y, z, b.spruce_log if post and absi(u) == 12 else (b.sandstone_bricks if y < 4 else b.crimson_polished))
				st.put(x, 5, z, b.travertine)
				if post and absi(u) == 13: st.put(x, 6, z, b.lantern)
				continue
			var r := Vector2(u, z).length()
			var id: int = b.lush_grass
			if r <= 9.6: id = b.crimson_polished if r > 8.6 else (b.gold_block if r < 0.6 else (b.white_marble if r > 3.4 and r < 4.4 else (b.smooth_sandstone if hash(Vector2i(x, z)) % 7 else b.sand)))
			elif absi(u) == 11: id = b.travertine
			elif z in [-15, -20, -25, -30] or absi(u) == 6 and z < -10: id = b.path_stones # tens of blocks for the eye
			elif z > 4: id = b.smooth_sandstone
			st.put(x, 0, z, id)
	for x in range(-half - 1, half + 2, 4): # trees behind the wall, so there is a world outside
		var z := -42 + posmod(x * 7, 5) - 2
		var high := 13 + posmod(x * 11, 5)
		for y in range(-2, high): for q in [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]]:
			if y < 1 or q != [0, 0] and (y > high - 3): continue
			st.put(x + q[0], y, z + q[1], b.cypress_log if q == [0, 0] and y < high - 2 else b.cypress_leaves)
	for i in COURTS: # what lies about in a yard
		var m := roundi(mid(i).x - 0.5)
		for e in [[-10, 1, -32, "hay_bale"], [-10, 2, -32, "hay_bale"], [-9, 1, -32, "hay_bale"], [-10, 1, -31, "hay_bale"], [10, 1, -32, "barrel"], [10, 1, -31, "crate"], [10, 2, -32, "crate"], [9, 1, -32, "hay_bale"]]: st.put(m + e[0], e[1], e[2], b[e[3]])

static func _gallery(st: Stage, b: Dictionary, x: int, z: int, u: int, wall: bool) -> void:
	st.put(x, 0, z, b.limestone_bricks)
	if z == 11 and not wall and absi(u) > 2: st.put(x, 1, z, b.travertine) # steps in the middle
	if z >= 12 and z < 20:
		st.put(x, 0, z, b.polished_limestone if (x + z) % 2 else b.travertine)
		if z == 14 and not wall and absi(u) > 1: st.put(x, 1, z, b.spruce_planks) # two rows of benches
		if z >= 16 and not wall: for y in [1, 2]: st.put(x, y, z, b.spruce_planks)
	if z == 20: for y in range(1, 9): st.put(x, y, z, b.crimson_bricks if y == 4 else (b.white_marble if y == 7 else b.sandstone_bricks))
	if z == 12 and posmod(u + 12, 6) == 0:
		for y in range(1, 8): st.put(x, y, z, b.marble_pillar)
	if z >= 11: st.put(x, 8, z, b.spruce_planks if z > 11 else b.gold_block)
	if z >= 12 and z < 20 and posmod(u + 12, 6) == 0 and z % 4 == 0: st.put(x, 7, z, b.amber_lamp)
	st.put(x, 9 + (z - 11) / 4, z, b.red_roof)
	if z > 14: st.put(x, 9, z, b.spruce_planks)

## The counter one shoots over, only for some drills: [[x, y, z, block]].
static func counter(on: bool) -> Array:
	var out := []
	var wood := Data.bid("spruce_planks")
	for i in COURTS: for u in range(-11, 12): out.append([roundi(mid(i).x - 0.5) + u, 1, int(LINE - 0.5) - 1, wood if on else 0])
	return out

static var _built := {}
static func raise(st: Stage) -> void:
	if _built.is_empty():
		var first := Stage.new(0)
		build(first)
		_built = first.cols
	st.cols = {}
	for k in _built: st.cols[k + Vector2i(0, st.slot * Stage.APART / 32)] = _built[k].duplicate()
