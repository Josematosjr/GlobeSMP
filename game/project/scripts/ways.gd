class_name Ways
extends RefCounted
## The six fighting styles. A style changes how somebody fights, never how hard they hit: each has one gift and one price.
## All six are open to everybody from the start, so nobody is stronger for having played longer. Using the gift of a style
## in real fights is practice, and practice gives titles and looks for the weapon. Both sides use this file, the server
## decides (server/part_ways.gd, part_combat.gd).

## The numbers say how much more or less something costs than without a style. hold: strength a second for a raised guard,
## block: for a stopped blow, dodge, heavy: for these, reload: seconds, aim: pace while aiming.
const LIST := [
	{"id": "blade", "name": "Blademaster", "icon": "iron_sword", "color": "#5AA9FF", "hold": 1.35, "block": 1.2,
		"gift": "After a parry your next heavy blow needs no drawing back.", "price": "Holding a guard tires you faster.", "how": "Parry with a shield, then strike at once.", "act": "Heavy blows right after a parry"},
	{"id": "mark", "name": "Marksman", "icon": "bow", "color": "#8FD66A", "aim": 0.65,
		"gift": "A shot after a calm moment of aiming slows whoever it hits.", "price": "You walk more slowly while you aim.", "how": "Hold a drawn bow or an aimed blaster until it rings.", "act": "Calm shots that hit"},
	{"id": "guard", "name": "Vanguard", "icon": "iron_shield", "color": "#FFC861", "hold": 0.0, "dodge": 1.4,
		"gift": "Holding up a shield costs nothing, and it also covers friends right behind you.", "price": "Dodging tires you more.", "how": "Stand between your friends and whoever attacks them.", "act": "Blows stopped with a shield, three times as much for a friend"},
	{"id": "shade", "name": "Infiltrator", "icon": "iron_dagger", "color": "#B78CFF", "block": 1.5,
		"gift": "After a dodge nobody can keep an eye on you: creatures lose sight of you for a moment, players their lock.", "price": "Your guard breaks sooner.", "how": "Dodge past them and strike from the side they don't expect.", "act": "Blows within three seconds after a dodge"},
	{"id": "gun", "name": "Gunslinger", "icon": "blaster", "color": "#5CE1FF", "reload": 1.35,
		"gift": "A dodge also fills your blaster.", "price": "Filling it while you stand takes longer.", "how": "Shoot it empty, dodge, go on shooting.", "act": "Hits right after filling in a dodge"},
	{"id": "brawl", "name": "Brawler", "icon": "iron_warhammer", "color": "#FF7A6B", "heavy": 1.3,
		"gift": "The third blow of a row throws them much farther, and every hit you take gives you strength back.", "price": "Heavy blows tire you more.", "how": "Stay close and don't stop.", "act": "Third blows that hit"}]
const RIPOSTE := 1.5 ## seconds after a parry
const CALM := 0.6 ## seconds of aiming after which a shot is a calm one
const PIN := 1.2 ## seconds that it slows
const COVER := 2.4 ## blocks around a shield
const SLIP := 2.5 ## seconds out of sight after a dodge
const AFTER := 3.0 ## seconds after a dodge in which a hit is practice
const THROW := 1.7
const BACK := 10.0 ## strength for a hit taken

const LEVELS := [10, 40, 120, 300] ## practice for each
const NAMES := ["Beginner", "Novice", "Adept", "Expert", "Master"]
const DAILY := 40

static func of(id: String) -> Dictionary:
	for w in LIST: if w.id == id: return w
	return {}
static func k(id: String, what: String) -> float: return float(of(id).get(what, 1.0))
static func level(points: float) -> int:
	var n := 0
	for l in LEVELS: if points >= l: n += 1
	return n

# ------------------------------------------------------------------ what one can wear for it
## f: what somebody has done: {"pts": {style: practice}, "cups", "rate", "games", "golds": drills with a gold medal}
static func titles(f: Dictionary) -> Array: ## [[id, words, colour]]
	var out := []
	for w in LIST:
		var n := level(f.pts.get(w.id, 0.0))
		if n >= 2: out.append([w.id, w.name if n == 2 else "%s, %s" % [w.name, NAMES[n]], w.color])
	if f.games >= Ranks.NEW and f.rate >= Ranks.NAMES[2][0]: out.append(["rank"] + Ranks.name_of(f.rate))
	if f.cups > 0: out.append(["cup", "Tournament winner" if f.cups < 5 else "Ruler of the sand", "#FFC861"])
	if f.golds >= Training.DRILLS.size(): out.append(["golds", "Drillmaster", "#E8F4FF"])
	return out
## The light behind a weapon, and a band on its handle. [[id, name, colour, how one gets it, whether one has it, whether it burns longer]]
static func looks(f: Dictionary) -> Array:
	var out := []
	for w in LIST:
		var n := level(f.pts.get(w.id, 0.0))
		out.append([w.id, w.name, w.color, "%s in this style" % NAMES[2], n >= 2, n >= 4])
	out.append(["cup", "Laurel", "#FFD54A", "Win a tournament", f.cups > 0, f.cups >= 5])
	out.append(["golds", "White steel", "#F4FAFF", "Gold in all six drills", f.golds >= Training.DRILLS.size(), false])
	out.append(["rank", "Crimson", "#FF3B4E", "1,250 points in the ranking", f.games >= Ranks.NEW and f.rate >= 1250.0, f.rate >= 1400.0])
	return out
static func color(look: String) -> Color:
	match look:
		"": return Color.TRANSPARENT
		"cup": return Color("#FFD54A")
		"golds": return Color("#F4FAFF")
		"rank": return Color("#FF3B4E")
	return Color(of(look).get("color", "#ffffff"))
