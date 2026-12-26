class_name Creatures
## What animals and enemies are allowed to do, shared by server and client. A creature is one entry in animals.json or
## animals.creatures.json; nothing about a single kind is written in code except how it looks. CONTRACTS.md, "Creatures",
## lists every field. The server's half is server/part_creatures.gd, the picture client/beast.gd.

const REFUGE := 72 ## blocks around a crash site where nothing hunts
const WILD := ["ruin", "wreck", "underground", "mine", "underwater", "monument"] ## built places where enemies may be. Towns and the rest are safe
const MODES := {"off": [0.0, 0.0], "calm": [0.5, 0.6], "normal": [1.0, 1.0], "fierce": [1.6, 1.4]} ## how many come, how hard they hit
## Raiders, the hostile aliens, are on every world but not equally at home: [how often they come, 1 is every five minutes or
## so, how many at once].
const DANGER := {"earth": [0.5, [1, 2]], "oruna": [0.9, [1, 3]], "luna": [1.4, [2, 3]], "mirel": [1.4, [2, 3]], "ashka": [1.8, [2, 3]], "aeris": [0.0, [1, 1]], "below": [2.0, [2, 3]], "*": [1.0, [1, 3]]}
## At a height y. The land above the clouds of Aeris is peaceful, the one under them is not.
static func danger(pl: Dictionary, y: float) -> Array: return DANGER.below if Space.sunk(pl, y) else DANGER.get(pl.id, DANGER["*"])
const TOGETHER := 2 ## enemies that strike at the same player at the same time. The others circle

## Defaults of an attack, by what it does. range: from how far, [least, most]. hit: health it takes. wind: seconds of warning
## before it. rest: seconds after it. around: how far to each side it reaches. push: how hard it shoves, below 0 it pulls.
const DOES := {
	"bite": {"range": [0.0, 1.0], "hit": 3.0, "wind": 0.45, "rest": 1.3, "around": 0.9, "push": 3.0}, ## what is right in front
	"lunge": {"range": [2.5, 8.0], "hit": 4.0, "wind": 0.6, "rest": 1.8, "around": 0.9, "push": 5.0, "high": 1.4, "fast": 13.0}, ## jumps to where somebody stood
	"charge": {"range": [4.0, 14.0], "hit": 5.0, "wind": 0.9, "rest": 1.6, "around": 0.8, "push": 11.0, "fast": 9.5, "long": 1.7}, ## runs straight on. Into a wall: dazed
	"slam": {"range": [0.0, 2.5], "hit": 6.0, "wind": 1.0, "rest": 2.2, "around": 3.5, "push": 8.0}, ## everybody on the ground around it. A jump goes over it
	"sweep": {"range": [0.0, 2.5], "hit": 4.0, "wind": 0.7, "rest": 1.6, "around": 2.5, "push": 9.0}, ## all sides, also in the water
	"spit": {"range": [6.0, 18.0], "hit": 3.0, "wind": 0.8, "rest": 2.4, "around": 0.0, "push": 2.0, "fast": 16.0}, ## a shot of the combat system
	"touch": {"range": [0.0, 0.3], "hit": 2.0, "wind": 0.0, "rest": 1.5, "around": 0.3, "push": 2.0}, ## stings whoever comes too close
}

## Fills in what a line in the data leaves out, once at the start.
## temper: shy runs away, calm only strikes back, proud warns first and wants to be left alone, hunter comes for whoever it sees.
## group: which limit it counts towards: herd, night, day, cave, sea, deep, raid.
static func ready(k: Dictionary) -> void:
	if not k.has("temper"): k.temper = "shy" if k.get("flees", true) else "calm"
	k.flees = k.temper == "shy"
	if not k.has("group"): k.group = "herd"
	if not k.has("attacks"): k.attacks = [] if k.flees else [{"do": "bite"}]
	k.attacks = k.attacks.map(func(a): return DOES[a.do].merged(a, true))
	for q in [["drops", []], ["priority", 1], ["color2", k.get("color", "#888888")], ["run", float(k.speed) * 1.25]]: if not k.has(q[0]): k[q[0]] = q[1]

static func enemy(k: Dictionary) -> bool: return k.temper == "hunter"
## Huge ones get a bar on the screen, share their loot and can't be shoved about.
static func huge(k: Dictionary) -> bool: return k.get("huge", false)

## The box one can hit, half its width and its height. The same as on the screen (Ents.pick).
static func half(k: Dictionary) -> float: return maxf(float(k.size[0]), float(k.size[2])) * 0.5
static func tall(k: Dictionary) -> float: return float(k.size[1])

static func dark(pl: Dictionary, x: float, time: float) -> bool:
	var t := Space.local_time(pl, x, time)
	return t < 0.22 or t > 0.8

## May something that hunts be on this spot? Never near a crash site or in a town. Claimed land is asked by the server.
static func wild(b: int, x: int, z: int) -> bool:
	if Space.flat(Data.planets[b]) or Places.near_site(b, x, z, REFUGE): return false
	var p := Places.at(b, x, z)
	return p.is_empty() or not p.has("pieces") or p.kind in WILD
