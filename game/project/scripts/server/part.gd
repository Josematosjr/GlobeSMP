class_name ServerPart
extends RefCounted
## One feature of the server in its own file: server/part_<name>.gd, "extends ServerPart". It is found by its
## name in NAMES and needs no line in server.gd. Every function here may be left out; the comments say when
## each is called. CONTRACTS.md section 6 has the rules.

const NAMES := ["tutorial", "farm", "drops", "home", "signs", "garage", "combat", "ways", "places", "eat", "aliens", "wardrobe", "traffic", "mood", "nature",
	"bank", "news", "land", "defense", "creatures", "trade", "quests", "rep", "spots", "calls", "events", "treasure", "photo", "fish", "museum", "plate", "bounty", "gear", "space", "aeris", "arena", "fort", "games", "jobs", "guide", "ride", "idle", "pad", "stalls", "meals", "cozy", "music", "miner", "perils", "songs", "orders", "rocks", "deck", "boat", "dine"] ## a name without a file on one side is fine. Hooks are asked in this order.

var s ## the server
var name := ""
var tag := "" ## its name in the cost meter

static func all(server) -> Array:
	var out := []
	for n in NAMES:
		var path := "res://scripts/server/part_%s.gd" % n
		if not ResourceLoader.exists(path): continue
		var p: ServerPart = load(path).new()
		p.s = server
		p.name = n
		p.tag = "part " + n
		out.append(p)
	return out

func start() -> void: pass ## the save is open and the other parts of the server are there
func fresh() -> Dictionary: return {} ## what a new player starts with. It is in mine(p) and is saved with the player.
func mine(p: Dictionary) -> Dictionary: ## this part's own saved values of a player. Set p.dirty after a change.
	if not p.more.has(name): p.more[name] = fresh()
	return p.more[name]
func kinds() -> Dictionary: return {} ## {kind: {id: dictionary}} saved in the world. Load with s.store.things(kind) in start(), call s.mark(kind, id) after a change.
func acts() -> Dictionary: return {} ## {request: how many values it needs}
func act(_p: Dictionary, _kind: String, _a: Array) -> void: pass
func wake(_p: Dictionary) -> Dictionary: return {} ## where a player comes back to after an accident, such as beside their bed: {"b", "pos"}, exactly there. {}: no opinion.
func joined(_p: Dictionary) -> void: pass ## after "welcome"
func left(_p: Dictionary) -> void: pass ## before the player is saved
func step(_dt: float) -> void: pass ## five times a second
func slow(_dt: float) -> void: pass ## twice a second

## True allows what the rules forbid. what: "break" or "place", id: the block that is broken or placed. Say nothing to the player here.
func allow(_p: Dictionary, _what: String, _x: int, _y: int, _z: int, _id: int) -> bool: return false
func use(_p: Dictionary, _x: int, _y: int, _z: int, _id: int) -> bool: return false ## right click on a block with a "use". True: done.
func apply(_p: Dictionary, _x: int, _y: int, _z: int, _id: int, _item: Dictionary) -> bool: return false ## right click on a block with an item that has "apply". Within reach, but land rights are for you to check. True: done.
func apply_animal(_p: Dictionary, _animal: Dictionary, _item: Dictionary) -> bool: return false ## the same on an animal
func drops(_p: Dictionary, _id: int, _held: Dictionary, list: Array) -> Array: return list ## [[item, count]] that breaking this block gives
func broken(_p: Dictionary, _x: int, _y: int, _z: int, _id: int, _held: Dictionary) -> void: pass ## a player broke it. It is gone already.
func let_go(_p: Dictionary, _item: String, _n: int, _wear: int) -> bool: return false ## a player lets this fall. True: it lies in the world now.
func spill(_p: Dictionary, _item: String, _n: int, _wear: int) -> bool: return false ## there was no room for this in the bag. True: it lies in the world now.
func placed(_p: Dictionary, _x: int, _y: int, _z: int, _id: int) -> void: pass
func opened(_p: Dictionary, _key: String) -> void: pass ## a player looks into this chest, furnace or hold. key: "body:x:y:z", "ship:<id>" or Loot.PRE + its key
func closed(_p: Dictionary, _key: String) -> void: pass ## and no longer does, also when they leave the game
func burning(_key: String, _on: bool) -> void: pass ## a furnace starts or stops smelting. After a start of the server it is called once for every furnace, so a picture that was saved while it burned can be put right. s.lit knows them all.
func dress(_p: Dictionary, _png: PackedByteArray) -> bool: return true ## the game sent this character picture. False: the player keeps the one they have. A new player (not p.started) chooses freely.
func changed(_b: int, _x: int, _y: int, _z: int, _id: int) -> void: pass ## any block of the world changed, whoever did it. Keep it fast.
func serve(_p: Dictionary, _stand: Trade.Stand, _what: String, _args: Array) -> bool: return false ## a player asks for a service of the shop they stand at (its "does"). They are near and the shop offers it. Money: s.part("trade").charge(p, cost, why). True: it was yours.
func did(_p: Dictionary, _what: String, _id: String, _n: int) -> void: pass ## a player did something that counts: see s.did(). For quests, reputation, statistics. Keep it fast.
func facts(_p: Dictionary) -> Array: return [] ## lines for the profile of this player (key I): [[glyph, "Fish caught", "12 of 43"], ...]. Everybody can read them.
func card(_p: Dictionary, _d: Dictionary) -> void: pass ## add to what everybody knows about this player: badges, titles, what they carry on their back. After a change: s.recard(p).
func versus(_p: Dictionary, _q: Dictionary) -> int: return 0 ## may player p hurt player q? 0 no opinion, 1 yes (a bounty), -1 no; 2 and -2 only for matches, they win over everything. One no beats one yes. With no opinion they may, except during the tutorial, on somebody's own plot and in the station. Keep it fast.
func has_say(_p: Dictionary) -> bool: return true ## could versus() have an opinion that involves this player now? False saves asking it for everybody they could meet.
func clashed(_p: Dictionary, _how: String, _o: Dictionary) -> void: pass ## what player p did in a fight: hit or broken (a guard) for the one who strikes, parried or dodged for the one who was struck at. o: way (melee, shot, blast), what, move. Keep it fast.
func soften(_p: Dictionary, n: float, _why: String, _by: Dictionary) -> float: return n ## what is left of this damage, after shield and armor. 0: nothing happens.
func downed(_p: Dictionary, _by: Dictionary, _why: String) -> bool: return false ## no health left. True: this part takes care of it, they keep standing where they are with full health and nobody counts it.
func felled(_p: Dictionary, _by: Dictionary, _why: String) -> void: pass ## and nobody did, so they lose and wake up elsewhere. They are still where it happened. by: see CONTRACTS.md, {} when nobody was to blame.
func frame(_dt: float) -> void: pass ## every frame of the server, only for things that fly. Everything else belongs in step or slow.
func in_way(_b: int, _from: Array, _dir: Vector3, _far: float, _shot: Dictionary) -> Dictionary: return {} ## does a shot meet something of this part within far blocks? {"dist", "what"}: then shot_hit(what, ...) is called. Asked 20 times a second for every shot. b is -1 in space.
func shot_hit(_what: Variant, _shot: Dictionary, _at: Array) -> void: pass ## shot.hit is the damage, shot.by who, shot.kind what
func boom(_b: int, _pos: Array, _r: float, _what: String, _by: Dictionary) -> void: pass ## something burst: "fire", "plasma", "pulse" (stops machines for 5 seconds) or "smoke". Players and creatures are taken care of.
func plays(_p: Dictionary, _what: String, _level: int) -> void: pass ## somebody plays an instrument (guitar, flute, hand_drum, piano): when they begin and with every change of height, 0 low to 7 high, at most eight times a second. They stand at p.b, p.pos. Whatever listens to music starts here.
func answered(_p: Dictionary, _id: String, _n: int) -> void: pass ## the player chose answer _n of an alert that this part sent, see part_news.gd
func saw(_p: Dictionary, _id: String) -> void: pass ## the player sees this alert now: its seconds begin. It may have waited behind others for up to 90 seconds.
func loaded(_p: Dictionary) -> void: pass ## a player's save was read, before they are put into the world and told about it
func stops(_p: Dictionary, _kind: String, _a: Array) -> bool: return false ## a request of a player ("break", "drop", "trade", ...) before anybody deals with it. True: it doesn't happen. Call s.undo() for blocks.
## What this player is in the middle of. Only asked when they have done nothing for a long time and are about to be let go,
## which is the same as leaving: left() is called and they can come back. {}: nothing. Otherwise any of
##   "stay": a sentence why they can't be let go yet, for what others depend on or what would be a way out (a hunt, a fight).
##           It has to end by itself, and what they do nothing in must go on: they can be caught, beaten, voted out.
##   "slow": true: they look on and need no hands (watching a game, a long flight), so they get more time.
##   "text": a sentence what becomes of it when they are let go ("Your shift ends, what you earned is yours.").
func midway(_p: Dictionary) -> Dictionary: return {}
func tied(_p: Dictionary) -> String: return "" ## why this player can't be taken elsewhere now (a game, a fight, a hunt), as a sentence for them. "": nothing against it.
