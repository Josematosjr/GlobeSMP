class_name Game
## Rules used by both sides, so what the player sees is what the server allows.

const HOTBAR := 9
const INV := 36 ## 0-8 hotbar, 9-35 bag
const EQUIP := 40 ## 36 head, 37 body, 38 back, 39 the left arm: a shield
const SLOT_OF := {"head": 36, "body": 37, "back": 38, "off": 39}
const REACH := 6.0
const EYE := 1.62
const HEIGHT := 1.8
const HALF := 0.3

## Seconds to break a block with an item in hand. INF means it can't be broken.
static func break_time(block: Dictionary, item: Dictionary, creative := false) -> float:
	var h := float(block.get("hardness", 1))
	if h < 0: return 0.0 if creative and block.get("admin", false) else INF # admins only, checked by the server
	if creative: return 0.0
	if h == 0 or (item.get("tool", "") == "shears" and block.get("pattern") in ["leaves", "wool"]): return 0.05
	if Gear.fits(item, block.get("tool")): return maxf(0.05, h * 1.5 / float(item.get("speed", 1)))
	return h * (5.0 if int(block.get("tier", 0)) > 0 else 1.5)

# ------------------------------------------------------------------ fighting
## Hits per second at full strength, for things whose data doesn't say (attack_speed).
const PACE := {"sword": 1.6, "axe": 1.0, "pickaxe": 1.2, "shovel": 1.0}
const HAND_PACE := 4.0
const MEAL := 1.4 ## seconds the button is held to eat one thing
const HIT_GRACE := 0.07 ## seconds: messages don't all travel equally fast, a full hit should not count as less for that
static func pace(item: Dictionary) -> float: return clampf(float(item.get("attack_speed", PACE.get(item.get("tool", ""), HAND_PACE))), 0.25, 8.0)
static func is_weapon(item: Dictionary) -> bool: return item.get("weapon", item.get("tool", "") in ["sword", "axe"])
## The same for quick weapons, where so many seconds would be worth much more: at most a twentieth of a blow.
static func grace(item: Dictionary) -> float: return minf(HIT_GRACE, 0.05 / pace(item))
## How ready the next hit is, 0 to 1, this many seconds after the last one.
static func charge(item: Dictionary, since: float) -> float: return clampf(since * pace(item), 0.0, 1.0)
## A full hit does all the damage, half ready does a third. Never more in total than waiting for the full hit gives.
static func hit_damage(item: Dictionary, ready: float) -> float: return float(item.get("damage", 1)) * ready * (0.25 + 0.75 * ready)

static func can_drop(block: Dictionary, item: Dictionary) -> bool:
	var tier := int(block.get("tier", 0))
	if tier <= 0: return true
	return Gear.fits(item, block.get("tool")) and int(item.get("tier", 0)) >= tier

static func add_to(slots: Array, id: String, count: int, from := 0, to := INV, dur := -1) -> int:
	var it: Dictionary = Data.item(id)
	var stack := int(it.get("stack", 99))
	if dur < 0: dur = int(it.get("durability", 0))
	if stack > 1:
		for i in range(from, to):
			var s = slots[i]
			if s != null and s[0] == id and s[1] < stack:
				var n := mini(count, stack - s[1])
				slots[i] = [id, s[1] + n, s[2]]
				count -= n
				if count == 0: return 0
	for i in range(from, to):
		if slots[i] == null:
			var n := mini(count, stack)
			slots[i] = [id, n, dur]
			count -= n
			if count == 0: return 0
	return count

static func count_of(slots: Array, want: String, to := INV) -> int:
	var n := 0
	for i in to:
		if slots[i] != null and Data.matches(want, slots[i][0]): n += slots[i][1]
	return n

static func take_from(slots: Array, want: String, count: int, to := INV) -> void:
	for i in range(to - 1, -1, -1):
		if count <= 0: return
		var s = slots[i]
		if s == null or not Data.matches(want, s[0]): continue
		var n := mini(count, s[1])
		count -= n
		slots[i] = [s[0], s[1] - n, s[2]] if s[1] > n else null

static func has_all(slots: Array, r: Dictionary, times := 1) -> bool:
	for i in r["in"]:
		if count_of(slots, i.item) < int(i.count) * times: return false
	return true

## Where the closest block of this kind stands within a few steps of pos, whichever way it faces: a Vector3i, or null.
static func station(w: GlobeWorld, pos: Array, block: String) -> Variant:
	var o := Vector3i(int(floor(pos[0])), int(floor(pos[1])), int(floor(pos[2])))
	var best = null
	var far := INF
	for y in range(-2, 4):
		for z in range(-5, 6):
			for x in range(-5, 6):
				var id := w.get_block(o.x + x, o.y + y, o.z + z)
				if id <= 0 or x * x + y * y + z * z >= far or Data.base(id) != block: continue
				far = x * x + y * y + z * z
				best = o + Vector3i(x, y, z)
	return best

static func furnace_recipe(id: String) -> Dictionary:
	for r in Data.recipes:
		if r.station == "furnace" and Data.matches(r["in"][0].item, id): return r
	return {}

static func clean_name(s: String, lo: int, hi: int) -> String:
	var out := ""
	for c in s.strip_edges():
		if c.unicode_at(0) >= 32 and c not in ["[", "]", "<", ">"]: out += c
	out = out.substr(0, hi).strip_edges()
	return out if out.length() >= lo else ""

static func take_slot(slots: Array, i: int, n: int) -> void:
	var s = slots[i]
	if s == null: return
	slots[i] = [s[0], s[1] - n, s[2]] if s[1] > n else null
