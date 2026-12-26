class_name Look
extends RefCounted
## What a character is made of: species, body, face, hair, clothes and accessories, all as small numbers.
## The numbers travel inside the character picture itself (see SkinArt), so one PNG is still the whole person.

const VERSION := 2
## Saved in this order. Only ever add to the end: old pictures simply miss the last ones and get the default.
const KEYS := ["species", "body", "height", "tone", "marks", "mark_c", "brows", "eyes", "mouth", "ears", "hair", "hair_c",
	"outfit", "c1", "c2", "c3", "neck", "neck_c", "back", "back_c", "head", "ear_gear", "shoulder", "waist", "emblem", "beard",
	"gender", "lips", "head_c", "crest", "crest_a", "crest_b"]

const BODIES := ["Standard", "Slim", "Curvy", "Athletic", "Stocky"]
const MARKS := ["None", "Streaks", "Bands", "Freckles", "Flecks", "Marble", "War paint"]
const BROWS := ["Straight", "Heavy", "Soft", "Thin", "None"]
const MOUTHS := ["Calm", "Smile", "Stern", "Smirk"]
const EARS := ["Rounded", "Pointed", "None"]
const BEARDS := ["None", "Stubble", "Beard", "Long beard"]
const HAIRS := ["None", "Buzz", "Crop", "Tousled", "Swept", "Layered", "Fringe", "Bob", "Long", "Ponytail", "Topknot", "Short locks", "Long locks", "Swept locks", "Braids", "Crest",
	"Pixie", "High ponytail", "Side braid", "Twin tails", "Bun", "Space buns", "Waves", "Half up", "Long braid", "Curls"]
## Offered first when creating a woman or a man. Everybody may wear every style.
const HAIR_FIRST := [[1, 2, 3, 4, 5, 6, 10, 11, 12, 13, 15], [16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 7, 8, 9, 12, 13, 14]]
const GENDERS := ["Man", "Woman"]
const LIPS := ["Natural", "Rose", "Red", "Plum", "Coral", "Blue"]
const LIP_C := ["#ffffff", "#c9607a", "#b8303c", "#74345c", "#de6a4c", "#4a6ab8"]
const OUTFITS := ["Plain", "Explorer", "Pilot", "Engineer", "Merchant", "Civilian", "Formal", "Ranger", "Envoy", "Guard", "Evacuee",
	"Summer dress", "Skirt and jacket", "Tunic", "Overalls", "Sportswear", "Evening gown", "Wrap robe", "Royal robe",
	"Nation uniform", "Nation jacket", "Fur coat", "Star robe", "Desert duster", "Patchwork coat", "Oilskin coat"]
const NECKS := ["None", "Scarf", "Shawl", "High collar", "Gold chain", "Choker", "Pendant", "Bow"]
const BACKS := ["None", "Cape", "Long cloak", "Backpack", "Tech pack", "Shoulder bag", "Nation cape", "Fur mantle"]
const HEADS := ["None", "Goggles", "Goggles up", "Visor", "Hood", "Headband", "Cap", "Flower", "Hair bow", "Glasses", "Sunglasses", "Beret", "Wide hat", "Tiara", "Crown",
	"Bone mask", "Slit mask", "Hood and mask", "Fur hat", "Nation cap"]
const EAR_GEAR := ["None", "Comm unit", "Gold cuffs", "Earrings", "Hoops", "Drops", "Crystals"]
const SHOULDERS := ["None", "Plates", "Lights"]
const WAISTS := ["None", "Pouches", "Sash", "Wide belt"]
const EMBLEMS := ["None", "Globe", "Star", "Peak", "Nation crest"]
## Made in the colours of the nation of whoever wears it, see "crest". Everything here is also in SHOP_ONLY.
const NATION := {"outfit": [19, 20], "back": [6], "head": [19], "emblem": [4]}

const DYES := ["#ddd3d6", "#a49caa", "#6d6878", "#3d3945", "#26232c", "#5a4038", "#97694a", "#cdaa80", "#e0802e", "#e3b04a",
	"#b23a3a", "#74283f", "#8c4678", "#6b4a9c", "#3a3680", "#28407a", "#3f7fce", "#6fc0ea", "#2f8f8a", "#4f7f3f", "#6c7434"]
const HAIR_C := ["#2b2024", "#46302f", "#6e4634", "#a87848", "#d9b678", "#9c4a34", "#d8d2e4", "#8f8a9c", "#34346e", "#5c86c8", "#6f45a6", "#8a3140", "#50692f", "#c8649c"]
const DEAD := [["#86a06a", "#d8ffb0"], ["#6f8f7a", "#bfefff"], ["#7f8fae", "#ff9ad8"], ["#a3bccc", "#a8f4ff"], ["#9a9aae", "#7fe8ff"]] ## skin and eyes of zombies ("dead" in a look, never saved)
const EYES := ["#5a3320", "#e39a2b", "#5f9a48", "#4a86d8", "#8a93a5", "#8d5fd0", "#c8453a", "#7fe0ea"]
const MARK_C := ["#ffffff", "#e0a452", "#2a2430", "#7fb6f2", "#b98ae8", "#d8566a", "#9fce6a"]

## w widens the whole body, s only the shoulders, leg and neck are extra length in 1/16 of a block.
const SPECIES := [
	{"id": "humanid", "name": "Humanid", "info": "Adaptable and stubborn. At home almost anywhere.", "w": 1.0, "s": 1.0, "leg": 0.0, "neck": 0.0, "head": 1.0,
		"tones": ["#f4cfb4", "#eeb48c", "#d69a78", "#c07f62", "#a4644c", "#8a5038", "#f0a06a", "#b46f4c", "#7c4634", "#683a2c", "#54302a", "#40272a"],
		"def": {"tone": 6, "hair": 3, "hair_c": 1, "eyes": 0, "outfit": 1},
		"her": {"hair": 22, "hair_c": 5, "eyes": 2, "outfit": 1, "lips": 1}},
	{"id": "aelari", "name": "Aelari", "info": "Tall star readers with pale streaks in their skin.", "w": 0.93, "s": 0.98, "leg": 0.7, "neck": 0.3, "head": 0.98,
		"tones": ["#4f97e6", "#6faeee", "#94c6f4", "#3f78cc", "#5b7fd6", "#8fb8d8"],
		"def": {"tone": 0, "hair": 12, "hair_c": 8, "eyes": 0, "marks": 1, "mark_c": 0, "outfit": 8, "ear_gear": 2},
		"her": {"hair": 23, "outfit": 13, "ear_gear": 6, "lips": 5}},
	{"id": "vekran", "name": "Vekran", "info": "Traders and storytellers with golden eyes.", "w": 0.98, "s": 1.0, "leg": 0.2, "neck": 0.2, "head": 1.0,
		"tones": ["#8a50c6", "#7440b0", "#a06ad8", "#6b55b8", "#9a5cae", "#5a3a92"],
		"def": {"tone": 0, "hair": 13, "hair_c": 10, "eyes": 1, "outfit": 4, "neck": 2, "neck_c": 11, "ears": 1},
		"her": {"hair": 24, "outfit": 4, "neck": 0, "ear_gear": 4, "lips": 3}},
	{"id": "thoran", "name": "Thoran", "info": "Broad, patient builders with thick skin.", "w": 1.1, "s": 1.04, "leg": -0.8, "neck": -0.3, "head": 1.03,
		"tones": ["#7fa03a", "#93b048", "#667f34", "#5d8a4a", "#a0a850", "#4f6a38"],
		"def": {"tone": 0, "hair": 2, "hair_c": 12, "eyes": 0, "brows": 1, "outfit": 7, "ear_gear": 1},
		"her": {"hair": 20, "brows": 0, "outfit": 14, "ear_gear": 2}},
	{"id": "syrith", "name": "Syrith", "info": "Quiet scholars from the far cold.", "w": 0.92, "s": 0.96, "leg": 0.5, "neck": 0.3, "head": 0.98,
		"tones": ["#b494e2", "#c9b2ea", "#d8cbe8", "#a7a6de", "#c39ccc", "#9a86c4"],
		"def": {"tone": 0, "hair": 8, "hair_c": 6, "eyes": 0, "marks": 0, "mark_c": 0, "outfit": 2, "ears": 0},
		"her": {"hair": 8, "outfit": 12, "neck": 6, "lips": 1}},
	{"id": "kaelor", "name": "Kaelor", "info": "Warm-blooded wanderers of the red deserts.", "w": 1.02, "s": 1.07, "leg": 0.0, "neck": 0.0, "head": 1.0,
		"tones": ["#c8505a", "#b43c48", "#dc6c6c", "#a4485c", "#d86a50", "#8c343e"],
		"def": {"tone": 0, "hair": 13, "hair_c": 11, "eyes": 1, "outfit": 9, "ear_gear": 3},
		"her": {"hair": 17, "outfit": 9, "ear_gear": 4, "lips": 2}},
]

## Only sold in shops, never offered when a character is made.
const SHOP_ONLY := {"outfit": [16, 17, 18, 19, 20, 21, 22, 23, 24, 25], "head": [10, 12, 13, 14, 15, 16, 17, 18, 19], "ear_gear": [5], "back": [5, 6, 7], "waist": [3], "emblem": [4],
	"crest": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]}
const HERS := {"outfit": [11, 12, 16], "head": [7, 8, 13], "ear_gear": [4, 5], "neck": [5, 6]} ## what random men don't get
## Colours an outfit starts with: main, second, accent.
const OUTFIT_C := [[16, 3, 9], [0, 3, 8], [3, 4, 17], [8, 3, 9], [1, 13, 9], [5, 3, 1], [15, 3, 1], [5, 4, 9], [0, 15, 17], [12, 3, 5], [4, 3, 9],
	[17, 0, 9], [15, 0, 9], [18, 5, 9], [16, 0, 9], [3, 17, 0], [11, 11, 9], [10, 4, 9], [13, 0, 9],
	[2, 3, 1], [2, 3, 1], [5, 3, 0], [14, 13, 9], [7, 5, 10], [18, 8, 9], [9, 3, 5]]

const HER := {"brows": 2, "mouth": 1, "beard": 0}
const DEFAULT := {"v": 2, "species": 0, "body": 0, "height": 5, "tone": 6, "marks": 0, "mark_c": 0, "brows": 0, "eyes": 0, "mouth": 0, "ears": 0, "hair": 3, "hair_c": 1,
	"outfit": 1, "c1": 0, "c2": 3, "c3": 8, "neck": 0, "neck_c": 11, "back": 0, "back_c": 14, "head": 0, "ear_gear": 0, "shoulder": 0, "waist": 0, "emblem": 1, "beard": 0,
	"gender": 0, "lips": 0, "head_c": 10, "crest": 0, "crest_a": 0, "crest_b": 0} ## crest: 0 none, else the shape in Crest.SHAPES + 1

static func options(key: String) -> int:
	return {"species": SPECIES.size(), "body": BODIES.size(), "height": 11, "tone": 12, "marks": MARKS.size(), "mark_c": MARK_C.size(), "brows": BROWS.size(), "eyes": EYES.size(), "mouth": MOUTHS.size(),
		"ears": EARS.size(), "hair": HAIRS.size(), "hair_c": HAIR_C.size(), "outfit": OUTFITS.size(), "neck": NECKS.size(), "back": BACKS.size(), "head": HEADS.size(), "ear_gear": EAR_GEAR.size(),
		"shoulder": SHOULDERS.size(), "waist": WAISTS.size(), "emblem": EMBLEMS.size(), "beard": BEARDS.size(), "gender": GENDERS.size(), "lips": LIPS.size(), "crest": 13}.get(key, DYES.size())

static func tone(o: Dictionary) -> Color:
	if o.has("dead"): return Color(DEAD[o.dead][0])
	var t: Array = SPECIES[o.species].tones
	return Color(t[o.tone % t.size()])

## A typical man (0) or woman (1) of a species.
static func of(species: int, gender := 0) -> Dictionary:
	var o := DEFAULT.duplicate()
	o.species = clampi(species, 0, SPECIES.size() - 1)
	o.merge(SPECIES[o.species].def, true)
	o.gender = clampi(gender, 0, 1)
	if o.gender: o.merge(HER, true); o.merge(SPECIES[o.species].her, true)
	dress(o, o.outfit)
	return o

## The same person as a man or a woman: skin, eyes, markings and clothes stay, the face and hair follow.
static func turned(o: Dictionary, gender: int) -> Dictionary:
	var out := o.duplicate()
	if gender == o.gender: return out
	var like := of(o.species, gender)
	for k in ["gender", "hair", "brows", "beard", "lips"]: out[k] = like[k]
	return out

## Puts on an outfit together with its own colours.
static func dress(o: Dictionary, outfit: int) -> void:
	o.outfit = outfit
	for i in 3: o["c%d" % (i + 1)] = OUTFIT_C[outfit][i]

## Somebody of this kind in clothes that can be chosen at the start. gender: 0 a man, 1 a woman, -1 either.
static func random(s: int, species := -1, gender := -1) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = s
	var she := gender == 1 or (gender < 0 and r.randf() < 0.5)
	var o := of(species if species >= 0 else r.randi() % SPECIES.size(), int(she))
	var one := func(key: String) -> int: # one that isn't only for sale; hats, dresses and bows go to whoever they usually suit
		var list := range(options(key)).filter(func(i): return i not in SHOP_ONLY.get(key, []) and (she or i not in HERS.get(key, [])))
		return list[r.randi() % list.size()]
	o.body = r.randi() % BODIES.size()
	o.height = 2 + r.randi() % 7
	o.tone = r.randi() % SPECIES[o.species].tones.size()
	o.brows = [0, 2, 3][r.randi() % 3] if she else r.randi() % 4
	o.mouth = r.randi() % MOUTHS.size()
	if r.randf() < 0.75: o.hair = HAIR_FIRST[o.gender][r.randi() % HAIR_FIRST[o.gender].size()]
	if o.species == 0: o.hair_c = r.randi() % 8
	elif r.randf() < 0.35: o.hair_c = r.randi() % HAIR_C.size()
	if o.species == 0 and not she and r.randf() < 0.25: o.beard = 1 + r.randi() % 3
	if she and r.randf() < 0.6: o.lips = r.randi() % LIPS.size()
	if o.species != 0:
		if r.randf() < 0.6: o.marks = r.randi() % MARKS.size()
		o.mark_c = r.randi() % 5
		o.ears = r.randi() % 2
	if r.randf() < 0.5: o.eyes = r.randi() % EYES.size()
	dress(o, one.call("outfit"))
	if r.randf() < 0.4: o.c1 = r.randi() % DYES.size()
	if r.randf() < 0.3: o.c3 = r.randi() % DYES.size()
	for q in [["neck", 0.35], ["back", 0.3], ["head", 0.35], ["ear_gear", 0.4 if she else 0.25], ["waist", 0.25]]: if r.randf() < q[1]: o[q[0]] = one.call(q[0])
	for k in ["neck_c", "back_c", "head_c"]: o[k] = r.randi() % DYES.size()
	return o

## Makes any saved look safe to use, and turns the first prototype's choices into the closest new ones.
static func fix(d: Dictionary) -> Dictionary:
	if d.has("v"):
		var o := DEFAULT.duplicate()
		for k in KEYS: if d.get(k) is int: o[k] = clampi(d[k], 0, options(k) - 1)
		if d.has("trim"): o.trim = clampi(d.trim, 0, DYES.size() - 1) # station people only: this dye where others wear gold. Never saved.
		if d.has("dead"): o.dead = clampi(d.dead, 0, DEAD.size() - 1)
		return o
	if not d.has("tone"): return DEFAULT.duplicate()
	var n := func(k: String, def: int, size: int) -> int: return posmod(int(d.get(k, def)), size)
	var t: int = n.call("tone", 1, 8)
	var o := of([0, 0, 0, 0, 0, 0, 1, 4][t])
	o.tone = [0, 1, 2, 4, 5, 10, 2, 1][t]
	o.hair = [4, 8, 1, 15, 0][n.call("hair_style", 0, 5)]
	o.hair_c = [0, 1, 2, 4, 5, 6, 9, 13][n.call("hair", 1, 8)]
	var dye := [10, 8, 9, 19, 18, 16, 13, 0, 1, 3]
	o.eyes = [6, 1, 1, 2, 7, 3, 5, 4, 4, 0][n.call("eyes", 5, 10)]
	o.outfit = [0, 0, 5, 9, 0][n.call("top_style", 2, 5)]
	o.c1 = dye[n.call("top", 5, 10)]
	o.c2 = dye[n.call("pants", 9, 10)]
	o.c3 = dye[n.call("top2", 7, 10)]
	var x: int = n.call("extra", 0, 4)
	o.neck = 4 if x == 1 else 0
	o.neck_c = o.c3
	o.head = 3 if x == 2 else 0
	o.ear_gear = 3 if x == 3 else 0
	o.waist = 2 if d.get("top_style", 0) == 4 else 0
	return o

static func bytes(o: Dictionary) -> PackedByteArray:
	var b := PackedByteArray()
	for k in KEYS: b.append(int(o[k]))
	return b

static func from_bytes(b: PackedByteArray) -> Dictionary:
	var o := {"v": VERSION}
	for i in mini(b.size(), KEYS.size()): o[KEYS[i]] = b[i]
	return fix(o)
