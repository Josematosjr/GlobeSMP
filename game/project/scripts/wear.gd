class_name Wear
extends RefCounted
## Clothes and accessories as things one owns. Client and server both use this.
## A piece is [slot, number in Look's list, colours...], such as ["outfit", 1, 0, 3, 8] or ["ear_gear", 4].
## Everybody owns what they chose at the start. More comes from the shops (goods and prices: data/wardrobe.json), and a
## wardrobe is where one changes. Species, gender, hair, face and skin are never part of it.

const SLOTS := ["outfit", "head", "ear_gear", "neck", "back", "shoulder", "waist", "emblem"]
const TITLES := {"outfit": "Clothes", "head": "Head", "ear_gear": "Ears", "neck": "Neck", "back": "Back", "shoulder": "Shoulders", "waist": "Waist", "emblem": "Badge"}
const DYE_TITLES := {"c1": "Main colour", "c2": "Second colour", "c3": "Accent", "neck_c": "Colour", "back_c": "Colour", "head_c": "Colour"}
const REACH := 6.0 ## how far from the seller one can buy, in blocks
const MOST := 400 ## pieces one person can own

static func names(slot: String) -> Array:
	return {"outfit": Look.OUTFITS, "head": Look.HEADS, "ear_gear": Look.EAR_GEAR, "neck": Look.NECKS, "back": Look.BACKS, "shoulder": Look.SHOULDERS, "waist": Look.WAISTS, "emblem": Look.EMBLEMS}[slot]

## The colours a piece brings along, as keys of a Look.
static func dyes(slot: String, v: int) -> Array:
	if nation(slot, v): return []
	match slot:
		"outfit": return ["c1", "c2", "c3"]
		"neck": return ["neck_c"] if v in [1, 2, 3, 5, 7] else []
		"back": return ["back_c"] if v else []
		"head": return ["back_c"] if v == 4 else (["head_c"] if v >= 7 and v != 15 else [])
	return []

## Is this made in the colours of a nation?
static func nation(slot: String, v: int) -> bool: return v in Look.NATION.get(slot, [])

## Gives the clothes that belong to a nation its colours and emblem {"shape", "a", "b"}. {}: plain grey, for somebody
## without a nation. Whoever wears none of them carries no crest.
static func crested(o: Dictionary, em: Dictionary) -> Dictionary:
	var on: Array = Look.NATION.keys().filter(func(s): return nation(s, o[s]))
	o.crest = 0 if on.is_empty() or em.is_empty() else clampi(int(em.shape), 0, Crest.SHAPES.size() - 1) + 1
	o.crest_a = int(em.a) if o.crest else 0
	o.crest_b = int(em.b) if o.crest else 0
	var a: int = o.crest_a if o.crest else 2
	var b: int = o.crest_b if o.crest else 1
	if "outfit" in on: o.merge({"c1": a, "c2": 1 if a in [3, 4] else 3, "c3": b}, true)
	if "back" in on: o.back_c = a
	if "head" in on: o.head_c = a
	return o

## A piece as it may be stored, or [] when this is none. Everything from the network goes through here.
static func clean(a: Variant) -> Array:
	if not a is Array or a.size() < 2 or not a[0] is String or a[0] not in SLOTS: return []
	for i in range(1, a.size()): if not a[i] is int: return []
	if a[1] < (0 if a[0] == "outfit" else 1) or a[1] >= names(a[0]).size(): return []
	var d := dyes(a[0], a[1])
	if a.size() != 2 + d.size(): return []
	for i in d.size(): if a[2 + i] < 0 or a[2 + i] >= Look.DYES.size(): return []
	return a.duplicate()

static func title(q: Array) -> String: return names(q[0])[q[1]]

## What somebody wears, one piece for every slot that isn't empty.
static func pieces(look: Dictionary) -> Array:
	var out := []
	for s in SLOTS:
		var v: int = look[s]
		if v == 0 and s != "outfit": continue
		out.append([s, v] + dyes(s, v).map(func(k): return look[k]))
	return out

static func put(look: Dictionary, q: Array) -> void:
	look[q[0]] = q[1]
	var d := dyes(q[0], q[1])
	for i in d.size():
		if q[0] == "head" and d[i] == "back_c" and look.back: continue # a hood belongs to the cape it is worn with
		look[d[i]] = q[2 + i]

static func bare(look: Dictionary, slot: String) -> void: look[slot] = 0

static func wears(look: Dictionary, q: Array) -> bool:
	if look[q[0]] != q[1]: return false
	if q[0] == "head" and q[1] == 4 and look.back: return true
	var d := dyes(q[0], q[1])
	for i in d.size(): if look[d[i]] != q[2 + i]: return false
	return true

## The same person in other clothes. pieces: at most one per slot; slots that aren't named become empty, except the outfit.
static func dressed(look: Dictionary, worn: Array) -> Dictionary:
	var o := look.duplicate()
	for s in SLOTS: if s != "outfit": o[s] = 0
	for s in ["outfit", "back", "head", "ear_gear", "neck", "shoulder", "waist", "emblem"]: # a cape before its hood
		for q in worn: if q[0] == s: put(o, q)
	return o

# ------------------------------------------------------------------ pictures
## Who is in a character picture: [look, the picture in today's layout, "it was painted by hand"].
static func open(png: PackedByteArray) -> Array:
	var r := SkinArt.open(png)
	var o: Dictionary = r[1].duplicate()
	if not r[2]: # painted before clothes were layers: hair and clothes are part of the skin
		o.merge({"hair": 0, "ears": 2, "outfit": 0, "emblem": 0}, true)
		return [o, r[0], true]
	return [o, r[0], not _same(r[0], SkinArt.paint(o))]

static func _boxes(parts: Array) -> Array: ## where these limbs are in a picture
	var out := []
	for p in parts:
		var d: Vector3 = Avatar.PARTS[p][0]
		var u: Vector2 = Avatar.PARTS[p][1]
		var r := Rect2i(int(u.x) * 2, int(u.y) * 2, int(d.x + d.z) * 4, int(d.y + d.z) * 2)
		for at in [Vector2i.ZERO, Vector2i(SkinArt.H, 0), Vector2i(0, SkinArt.H)]: out.append(Rect2i(r.position + at, r.size))
	return out

static func _same(a: Image, b: Image) -> bool:
	for r in _boxes(["head", "torso", "arm_r", "arm_l", "leg_r", "leg_l"]): if a.get_region(r).get_data() != b.get_region(r).get_data(): return false
	return true

## Paints somebody. base: their hand-painted picture as given by open(), or null. What was painted by hand stays: always the
## head and the hair, and every piece of clothing for as long as it is worn.
static func paint(look: Dictionary, base: Image = null, was := {}) -> Image:
	var im := SkinArt.paint(look)
	if base == null: return im
	var same := func(keys: Array) -> bool: return keys.all(func(k): return look[k] == was[k])
	var patches := ["hair", "tips", "skin"]
	var boxes := _boxes(["head"])
	if same.call(["outfit", "c1", "c2", "c3"]):
		boxes += _boxes(["torso", "arm_r", "arm_l", "leg_r", "leg_l"])
		patches += ["c1", "c2", "c3", "dark", "metal", "white", "grey", "orange", "glow", "blue", "straw", "glass", "gold", "leather", "shirt"]
		if same.call(["emblem", "crest", "crest_a", "crest_b"]): patches.append("emblem")
	if same.call(["neck", "neck_c"]): patches.append("neck")
	if same.call(["back", "back_c"]): patches.append("back")
	if same.call(["back", "back_c", "emblem", "crest", "crest_a", "crest_b"]): patches.append("cape")
	if same.call(["head", "head_c"]): patches += ["hat", "hat2"]
	for p in patches:
		var r: Rect2 = SkinArt.PATCH[p]
		boxes.append(Rect2i(Vector2i(r.position * 2) + Vector2i(SkinArt.H, SkinArt.H), Vector2i(r.size * 2)))
	for r in boxes: im.blit_rect(base, r, r.position)
	return im

# ------------------------------------------------------------------ hair: only a barber changes it
const STYLES := ["hair", "hair_c", "beard", "brows", "lips"]
static func style_price(key: String) -> int: return int(Trade.data().services.hair.prices.get(key, 0))
static func style_cost(was: Dictionary, now: Dictionary) -> int:
	var sum := 0
	for k in STYLES: if was[k] != now[k]: sum += style_price(k)
	return sum
## The same person after a visit to the barber. list: a number for each of STYLES. {} when this is no such list.
static func styled(look: Dictionary, list: Variant) -> Dictionary:
	if not list is Array or list.size() != STYLES.size(): return {}
	var o := look.duplicate()
	for i in STYLES.size():
		if not list[i] is int or list[i] < 0 or list[i] >= Look.options(STYLES[i]): return {}
		o[STYLES[i]] = list[i]
	return o
## Another cut for a picture that was painted by hand: what the painter left alone changes, their own pixels stay.
## was and now: who is in it before and after. Gives [picture, now].
static func restyle(im: Image, was: Dictionary, now: Dictionary) -> Array:
	var a := SkinArt.paint(was)
	var b := SkinArt.paint(now)
	var out: Image = im.duplicate()
	var boxes := _boxes(["head"])
	for p in ["hair", "tips"]:
		var r: Rect2 = SkinArt.PATCH[p]
		boxes.append(Rect2i(Vector2i(r.position * 2) + Vector2i(SkinArt.H, SkinArt.H), Vector2i(r.size * 2)))
	for r in boxes:
		var x := im.get_region(r).get_data().to_int32_array()
		var old := a.get_region(r).get_data().to_int32_array()
		var new := b.get_region(r).get_data().to_int32_array()
		for i in x.size(): if x[i] == old[i]: x[i] = new[i]
		out.blit_rect(Image.create_from_data(r.size.x, r.size.y, false, Image.FORMAT_RGBA8, x.to_byte_array()), Rect2i(Vector2i.ZERO, r.size), r.position)
	out.blit_rect(b, Rect2i(SkinArt.H, SkinArt.W - 1, SkinArt.H, 1), Vector2i(SkinArt.H, SkinArt.W - 1)) # the Look itself
	return [out, now]
## Who is in a picture, quickly: open() without looking at how it was painted.
static func who(png: PackedByteArray) -> Dictionary:
	var r := SkinArt.open(png)
	var o: Dictionary = r[1].duplicate()
	if not r[2]: o.merge({"hair": 0, "ears": 2, "outfit": 0, "emblem": 0}, true)
	return o

# ------------------------------------------------------------------ shops
static var _shop := {}
static func shop() -> Dictionary: ## data/wardrobe.json
	if _shop.is_empty(): _shop = JSON.parse_string(FileAccess.get_file_as_string("res://data/wardrobe.json"))
	return _shop

## The slots a kind of shop sells, "clothes" or "accessories".
static func sells(kind: String) -> Array: return shop().kinds.get(kind, {}).get("slots", [])

## Credits for a piece in any colour, 0 when no shop has it.
static func price(slot: String, v: int) -> int:
	var l: Array = shop().prices.get(slot, [])
	return int(l[v]) if v >= 0 and v < l.size() else 0

## Where the sellers stand: {"kind", "x", "y", "z", "yaw"}
static func counters() -> Array: return Station.data().shops

## The counter somebody stands at, or {}. kind "": any.
static func counter(b: int, pos: Array, kind := "") -> Dictionary:
	if b < 0 or Data.planets[b].kind != "station": return {}
	var best := {}
	var near := REACH
	for q in counters():
		if kind != "" and q.kind != kind: continue
		var d := Vector3(q.x - pos[0], q.y - pos[1], q.z - pos[2]).length()
		if d < near:
			near = d
			best = q
	return best

## Is this the wardrobe that stands beside the counter of a shop? What was just bought can be put on there.
static func at_wardrobe(b: int, pos: Array) -> bool:
	if b < 0 or Data.planets[b].kind != "station": return false
	for q in counters():
		var m := wardrobe(q)
		if absf(m.y - pos[1]) < 2.0 and Vector2(m.x - pos[0], m.z - pos[2]).length() < 2.6: return true
	return false

static func wardrobe(q: Dictionary) -> Vector3: # see shop() in tools/station/decor.py: 5.2 to the side, 1.15 in front of the seller
	return Vector3(q.x, q.y, q.z) + Vector3(cos(q.yaw), 0, -sin(q.yaw)) * 5.2 - Vector3(sin(q.yaw), 0, cos(q.yaw)) * 1.15
