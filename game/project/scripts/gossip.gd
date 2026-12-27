class_name Gossip
extends RefCounted
## What makes people more than a shop, the same on both sides: their temper, whom they know in town, how well they know a
## player, and what they can tell about their corner of the world. Everything follows from their id and the day, only what
## they remember of a player is saved (server/part_aliens.gd, "known"). Words: data/folk_talk.json.

static var _d := {}
static var _ties := {} ## town -> {id: [other id, line]}
static func data() -> Dictionary:
	if _d.is_empty(): _d = JSON.parse_string(FileAccess.get_file_as_string("res://data/folk_talk.json"))
	return _d

static func _pick(list: Array, key: String) -> Variant: return list[posmod(hash(key), list.size())]
static func temper(id: String) -> Dictionary: return data().tempers[_pick(data().tempers.keys(), id + " temper")]

## 0 a stranger, 1 a known face, 2 a regular, 3 a friend. known: {"p": points, "day", "n", "last", "thing"}
static func level(known: Dictionary) -> int:
	var l := 0
	for v in data().levels: if int(known.get("p", 0)) >= int(v): l += 1
	return l
static func level_name(l: int) -> String: return data().level_names[l]

static func person(id: String) -> Dictionary: ## the card of somebody with a shop, from data/towns.json
	for q in Towns.of(id.get_slice("/", 0)).get("people", []): if q.id == id: return q
	return {}
static func job(q: Dictionary) -> String: return str(AlienRound.texts(q.id.get_slice("/", 0)).jobs[q.job].title).to_lower()

## Whom this person is close to, or not at all: [their id, what is said about it] or []. The other one tells the same story.
static func tie(id: String) -> Array:
	var town := id.get_slice("/", 0)
	if not id.contains("/"): return []
	if not _ties.has(town):
		var all := {}
		var list: Array = Towns.of(town).get("people", []).duplicate()
		var r := RandomNumberGenerator.new()
		r.seed = hash(town + " ties")
		var kinds := range(data().ties.size())
		while list.size() > 1:
			var a: Dictionary = list.pop_at(r.randi() % list.size())
			var b: Dictionary = list.pop_at(r.randi() % list.size())
			var k: Array = data().ties[kinds.pop_at(r.randi() % kinds.size())]
			all[a.id] = [b.id, k[0].format({"other": b.name, "job": job(b)})]
			all[b.id] = [a.id, k[1].format({"other": a.name, "job": job(a)})]
		_ties[town] = all
	return _ties[town].get(id, [])

static func story(where: String) -> String: return data().stories.get(where, "")
static func how(id: String, day: int) -> String: return _pick(temper(id).how, "%s %d" % [id, day])

## How somebody who remembers the player says hello, "" for a stranger. again: they have met on an earlier day.
static func hello(id: String, known: Dictionary, you: String, day: int) -> String:
	var l := level(known)
	if l == 0 or int(known.get("day", day)) >= day: return ""
	var t: String = temper(id).again[l - 1].format({"you": you})
	var last: String = known.get("last", "")
	if data().last.has(last):
		var thing: String = known.get("thing", "")
		var line: String = _pick(data().last[last], "%s %d" % [id, day])
		if not line.contains("{thing}"): t += " " + line
		elif Data.items.has(thing): t += " " + line.format({"thing": Data.item_name(thing).to_lower()})
	return t

## What this person has heard today, the most useful first: [[text, name of a place, its x, its z], ...], the last three only
## where there is somewhere to go. at: x and z of the person.
static func news(id: String, b: int, at: Vector2, day: int) -> Array:
	var town := Towns.crowd(id.get_slice("/", 0)) if id.contains("/") else ""
	var p: Dictionary = Data.planets[b]
	var out := []
	for q in Towns.all().get(town, {}).get("people", []): # what the neighbours are short of
		if q.id == id: continue
		var d := Trade.Stand.from({"id": q.job, "place": town, "world": p.id, "day": day})
		var o := d.order()
		if o.size() and hash("%s order news %d" % [q.id, day]) % 2 == 0: out.append(["%s, the %s, ordered %d x %s. Everybody can bring some of it." % [q.name, job(q), o[1], Data.item_name(o[0])]])
		elif not d.card().is_empty() and d.wish() != "": out.append(["%s, the %s, is short of %s today and pays well for it." % [q.name, job(q), Data.item_name(d.wish()).to_lower()]])
	var near := []
	for q in Data.places.get(p.id, []):
		if q.id == town or Data.places_off.has(q.id): continue
		var far := Vector2(Space.wrap_dx(p, q.x - at.x), q.z - at.y).length()
		if far < 6000.0: near.append([far, q])
	near.sort_custom(func(x, y): return x[0] < y[0])
	for q in near.slice(0, 3): out.append(["%s Have you been to %s? They say: %s" % [_pick(["You like old things?", "If you have a day to spare.", "Not many go out that way."], q[1].id + id), q[1].name, q[1].get("text", "")], q[1].name, float(q[1].x), float(q[1].z)])
	for t in data().worlds.get(p.id, []): out.append([t])
	var r := RandomNumberGenerator.new()
	r.seed = hash("%s news %d" % [id, day])
	for i in range(out.size() - 1, 0, -1):
		var j := r.randi() % (i + 1)
		var o = out[i]
		out[i] = out[j]
		out[j] = o
	return out
