class_name Quests
extends RefCounted
## Quests, contracts and random jobs: the rules both sides share. The texts and goals are data, one file for each
## thread or subject in data/quests/, found by itself. The format is in CONTRACTS.md, "Quests".
## Who decides: server/part_quests.gd. The screen: client/part_quests.gd.

const OPEN := 12 ## at most this many at a time
const SLOT := 1200.0 ## every 20 minutes the radio and the boards have something else
const ON_RADIO := 8 ## stories offered at a time by radio, for the one who asks
const JOBS_RADIO := 5
const JOBS_BOARD := 3
const DAY_PAY := 500 ## what random jobs pay in full per day. After that a quarter: they stay worth it, but nobody lives off them alone.
const WORDS := {"bring": "Bring %s", "mine": "Mine %s", "craft": "Make %s", "place": "Put up %s", "slay": "Hunt %s", "catch": "Catch %s", "photo": "Photograph %s", "sell": "Sell %s", "buy": "Buy %s",
	"eat": "Eat %s", "visit": "Go to %s", "find": "Find %s", "talk": "Talk to %s", "loot": "Open %s", "win": "Win %s", "deliver": "Deliver %s", "stay": "Stay at %s", "farm": "Harvest %s", "dig": "Dig up %s"}

static var all := {} ## id -> quest
static var from := {} ## giver -> [ids]
static var jobs := [] ## what random jobs are made of
static var codes := {} ## short code -> id

static func files() -> Array:
	var out := Array(DirAccess.get_files_at("res://data/quests")).filter(func(f): return f.ends_with(".json"))
	out.sort()
	return out.map(func(f): return "res://data/quests/" + f)

static func start() -> void:
	if not all.is_empty(): return
	Fishes.start()
	Museum.start()
	for f in files():
		var d = JSON.parse_string(FileAccess.get_file_as_string(f))
		assert(d is Dictionary, "bad data file " + f)
		for q in d.get("quests", []):
			assert(not all.has(q.id), "two quests are called " + q.id)
			_names(q)
			all[q.id] = q
			from.get_or_add(q.get("from", "radio"), []).append(q.id)
			codes[code(q.id)] = q.id
		jobs.append_array(d.get("jobs", []))

## "@baker" in any text is the name of the baker in the town of the one who asks, "@earth_ski_town/baker" of another one.
static func _names(q: Dictionary) -> void:
	if "@" not in str(q): return
	var town: String = q.get("from", "").trim_prefix("person:").trim_prefix("place:").get_slice("/", 0)
	for d in [q] + q.goals + q.get("choose", []): for k in ["title", "text", "ask", "yes", "say", "thanks"]: if d.has(k): d[k] = _name(d[k], town)
static func _name(text: String, town: String) -> String:
	var re := RegEx.create_from_string("@([a-z_]+/)?([a-z]+)")
	for m in re.search_all(text):
		var who := Gossip.person((m.get_string(1) if m.get_string(1) else town + "/") + m.get_string(2))
		if not who.is_empty(): text = text.replace(m.get_string(), who.name) if m.get_string(1) else RegEx.create_from_string("@" + m.get_string(2) + "\\b").sub(text, who.name, true)
	return text
## Who asked, in words.
static func giver(q: Dictionary) -> String:
	var f: String = q.get("from", "radio")
	if f.begins_with("place:"): return place(f.substr(6)).get("name", "?")
	if f.contains("/"): return things(f.trim_prefix("person:"), 1)
	if f.begins_with("person:"): for a in Data.read_json("aliens").people: if a.get("id", "") == f.substr(7): return a.name + ", Meridian"
	return "whoever asked"
## Somebody in a town: {id, name, job, town}, or {} for those on the station.
static func person(desk_: String) -> Dictionary:
	var id := desk_.trim_prefix("person:")
	return Gossip.person(id) if id.contains("/") else {}

## What stands for a finished quest in a save: six letters instead of the whole name, so hundreds fit.
static func code(id: String) -> String: return id.md5_text().left(6)

static func need(g: Dictionary) -> int: return int(g.get("n", 1))

## Which goals can be worked on now: one with "then" opens when everything before it is done.
static func open_goals(q: Dictionary, n: Array) -> Array:
	var out := []
	for i in q.goals.size():
		if q.goals[i].get("then", false):
			for k in i: if n[k] < need(q.goals[k]): return out
		if n[i] < need(q.goals[i]): out.append(i)
	return out
static func complete(q: Dictionary, n: Array) -> bool: return range(q.goals.size()).all(func(i): return n[i] >= need(q.goals[i]))

static func fits(want: Variant, id: String) -> bool:
	if want is Array: return want.any(func(w): return fits(w, id))
	return want == null or want == "" or want == id or Data.matches(want, id) or (want.ends_with("*") and id.begins_with(want.trim_suffix("*")))

## Where something has to be handed in: "place:<id>", "person:<id>" or "" for anywhere (a delivery drone comes for it).
static func desk(q: Dictionary, g := {}) -> String:
	if g.has("to"): return g.to
	var f: String = q.get("from", "radio")
	return "" if f == "radio" or q.get("far", false) else f
## Does the player have to come back to end it?
static func back(q: Dictionary) -> bool: return q.get("back", str(q.get("from", "")).begins_with("person:"))

static func place(id: String) -> Dictionary:
	if places.is_empty(): for w in Data.places: for p in Data.places[w]: places[p.id] = p
	return places.get(id, {})
static var places := {}

## How far a player is from the edge of a place, in blocks. Far more than anything when it is on another world.
static func off(b: int, pos: Array, q: Dictionary) -> float:
	if q.is_empty() or b != Data.planet_index[q.planet]: return 1e9
	return Vector2(Space.wrap_dx(Data.planets[b], pos[0] - q.x), pos[2] - q.z).length() - q.r

## Is somebody where a goal wants them? w: {world, biome, near, r, night, y_min, y_max, ship, space}
static func here(w: Dictionary, b: int, pos: Array, veh: String, biome: Callable, time: float) -> bool:
	if w.get("space", false): return b < 0
	if b < 0: return w.is_empty()
	var pl: Dictionary = Data.planets[b]
	if w.has("world") and w.world != pl.id: return false
	if w.has("near") and off(b, pos, place(w.near)) > float(w.get("r", 20)): return false
	if w.has("y_min") and pos[1] < w.y_min: return false
	if w.has("y_max") and pos[1] > w.y_max: return false
	if w.has("ship") and w.ship != (veh != ""): return false
	if w.has("night"):
		var t := Space.local_time(pl, pos[0], time)
		if w.night != (t < 0.23 or t > 0.79): return false
	if w.has("biome") and not fits(w.biome, biome.call()): return false
	return true

# ------------------------------------------------------------------ words
static func things(what: Variant, n: int) -> String:
	if what is Array: return ("%d x " % n if n > 1 else "") + ", ".join(what.slice(0, -1).map(func(w): return things(w, 1))) + " or " + things(what[-1], 1)
	var name := ""
	if what == null or what == "": return "%d" % n
	if what.begins_with("place:"): return place(what.substr(6)).get("name", "?")
	if not person(what).is_empty(): return "%s, %s" % [person(what).name, Towns.of(what.get_slice("/", 0)).name]
	if Data.animal_by_id.has(what): name = Data.animal_by_id[what].name.to_lower()
	elif Fishes.by_id.has(what): name = Fishes.by_id[what].name.to_lower()
	elif Data.planet_index.has(what): return Data.planets[Data.planet_index[what]].name
	else: name = Data.item_name(what).to_lower()
	return "%d x %s" % [n, name] if n > 1 else name

## A number and a name as they stand in a sentence: "8 spruce saplings", "8 wheat".
const COUNTED := ["sapling", "log", "torch", "lantern", "ingot", "brick", "lamp", "ladder", "chair", "table", "fence", "door", "crystal", "shard", "carrot", "apple", "book", "lamp", "bundle", "flower"]
static func some(what: String, n: int) -> String:
	var name := things(what, 1)
	var last := name.get_slice(" ", name.count(" "))
	return "%d %s" % [n, name + ("es" if last.ends_with("ch") else "s") if n > 1 and last in COUNTED else name]

static func goal_text(g: Dictionary) -> String:
	if g.has("text"): return g.text
	var t: String = WORDS.get(g.do, g.do.capitalize() + " %s") % things(g.get("what", g.get("where", {}).get("near", "") if g.do != "visit" else "place:" + str(g.get("where", {}).get("near", ""))), need(g))
	if g.do == "bring" and not person(g.get("to", "")).is_empty(): t += " to " + things(g.to.trim_prefix("person:"), 1)
	return t + (" at night" if g.get("where", {}).get("night", false) else "")

## Where a goal leads: {b, x, z, r, name}, or {} when it can be done anywhere.
static func leads(q: Dictionary, g: Dictionary) -> Dictionary:
	var id: String = g.get("where", {}).get("near", "")
	if id == "" and str(g.get("what", "")).begins_with("place:"): id = g.what.substr(6)
	if id == "" and g.do in ["bring", "back"] and desk(q, g).begins_with("place:"): id = desk(q, g).substr(6)
	var who: String = g.what if g.do == "talk" else desk(q, g).trim_prefix("person:") if g.do in ["bring", "back"] and desk(q, g).begins_with("person:") else ""
	if who.contains("/"): id = who.get_slice("/", 0)
	var p := place(id)
	if p.is_empty(): return {}
	var to := {"b": Data.planet_index[p.planet], "x": float(p.x), "z": float(p.z), "r": float(p.r), "name": p.name}
	if who.contains("/"):
		to.merge({"person": who, "name": things(who, 1)}, true)
		return to
	if g.do in ["bring", "back"]: to.merge(board(p), true)
	return to

## Around where the notice board of a place stands. The server finds level ground there.
static func board(p: Dictionary) -> Dictionary:
	var a: float = hash(p.id) % 628 / 100.0
	return {"id": "board:" + p.id, "x": p.x + cos(a) * p.r * 0.75, "z": p.z + sin(a) * p.r * 0.75, "yaw": PI * 0.5 - a}
static func has_board(p: Dictionary) -> bool: return not Data.places_off.has(p.id) and (p.has("pieces") or from.has("place:" + p.id)) and p.get("kind", "") != "cavern" and not p.has("house")

# ------------------------------------------------------------------ what is on offer
## who: {"id", "done": {code: true}, "open": {}, "seen": {}, "rep": {path: level}, "known": {person: what they remember}}
static func may(q: Dictionary, who: Dictionary) -> bool:
	if who.done.has(code(q.id)) or who.open.has(q.id): return false
	var n: Dictionary = q.get("needs", {})
	for r in n.get("rep", {}): if int(who.rep.get(r, 0)) < int(n.rep[r]): return false
	for d in n.get("done", []): if not who.done.has(code(d)): return false
	for d in n.get("seen", []): if not who.seen.has(d): return false
	if n.has("knows") and Gossip.level({"p": known_in(q.from.trim_prefix("person:"), who.get("known", {}))}) < int(n.knows): return false
	return true

## People in a town talk about whoever helps one of them: what all of them remember together.
static func known_in(id: String, known: Dictionary) -> int:
	if not id.contains("/"): return int(known.get(id, {}).get("p", 0))
	var n := 0
	for k in known: if k.begins_with(id.get_slice("/", 0) + "/"): n += int(known[k].get("p", 0))
	return n

static func at_giver(giver: String, who: Dictionary) -> Array: return from.get(giver, []).filter(func(id): return may(all[id], who))

static func radio(who: Dictionary, slot: int) -> Array:
	var l := at_giver("radio", who)
	l.sort_custom(func(a, b): return hash("%s %d %s" % [who.id, slot, a]) < hash("%s %d %s" % [who.id, slot, b]))
	return l.slice(0, ON_RADIO)

static func slot(time: float) -> int: return int(time / SLOT)

## A random job. Both sides make the same one from its id: "job:<slot>:<giver>:<world>:<number>".
static func job(id: String) -> Dictionary:
	start()
	var k := id.split(":")
	if k.size() != 5 or not Data.planet_index.has(k[3]) or jobs.is_empty(): return {}
	var world := k[3]
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(id)
	# not the same kind twice on one list
	var kinds := jobs.filter(func(j): return world in j.get("worlds", [world]))
	var order := RandomNumberGenerator.new()
	order.seed = hash(":".join(k.slice(0, 4)))
	for i in range(kinds.size() - 1, 0, -1):
		var j := order.randi() % (i + 1)
		var t = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = t
	if kinds.is_empty(): return {}
	var from_: Dictionary = kinds[posmod(int(k[4]), kinds.size())]
	var q := {"id": id, "from": "radio" if k[2].begins_with("@") else "place:" + k[2], "far": true, "job": from_.id, "goals": [], "again": true}
	var pay := float(from_.get("pay", 0))
	var say := {"world": Data.planets[Data.planet_index[world]].name}
	for g0 in from_.goals:
		var g: Dictionary = g0.duplicate(true)
		g.erase("pick")
		g.erase("places")
		if g0.has("pick"): # [what, fewest, most, credits each]
			var list: Array = g0.pick.get(world, g0.pick.get("any", [])) if g0.pick is Dictionary else g0.pick
			if list.is_empty(): return {}
			var c: Array = list[dice.randi() % list.size()]
			g.what = c[0]
			g.n = dice.randi_range(int(c[1]), int(c[2]))
			pay += g.n * float(c[3])
			say.what = some(g.what, 9).trim_prefix("9 ")
			say.n = g.n
		if g0.has("places"): # somewhere on this world, of these kinds
			var all_: Array = Data.places[world].filter(func(p): return not Data.places_off.has(p.id) and p.get("kind", "") != "cavern" and (g0.places.is_empty() or p.kind in g0.places))
			if all_.is_empty(): return {}
			var p: Dictionary = all_[dice.randi() % all_.size()]
			if g.do == "visit": g.what = "place:" + p.id
			else: g.where = g.get("where", {}).merged({"near": p.id, "r": 60})
			say.place = p.name
		q.goals.append(g)
	for g in q.goals: if g.has("text"): g.text = g.text.format(say)
	q.title = str(from_.title[dice.randi() % from_.title.size()]).format(say)
	q.title = q.title[0].to_upper() + q.title.substr(1)
	q.text = str(from_.text[dice.randi() % from_.text.size()]).format(say)
	q.pay = int(round(pay / 5.0)) * 5 if pay > 20 else int(round(pay))
	for f in ["rep", "items", "limit"]: if from_.has(f): q[f] = from_[f]
	return q

static func job_ids(giver: String, world: String, slot_: int, n: int) -> Array: return range(n).map(func(i): return "job:%d:%s:%s:%d" % [slot_, giver, world, i])
static func get_quest(id: String, e := {}) -> Dictionary: return e.q if e.has("q") else all.get(id, {})
