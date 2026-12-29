class_name Friends
extends RefCounted
## Finding each other: friends and nation members always know where the others are, nobody else does. While there is a bounty
## on somebody, everybody gets the place where they were last seen instead, friends too. A friendship needs both sides.

var s ## the server
var all := {} ## "a&b", ids in order -> {"a", "b", "names": [a, b], "ok": bool, "from": id}

func _init(server) -> void:
	s = server
	all = s.store.things("friend")

static func key(a: String, b: String) -> String: return a + "&" + b if a < b else b + "&" + a

func ok(a: String, b: String) -> bool: return all.get(key(a, b), {}).get("ok", false)

## Everything about a player's friends, for their screen: [id, name, "friend" | "asked" | "wants"].
func list(p: Dictionary) -> Array:
	var out := []
	for k in all:
		var f: Dictionary = all[k]
		if f.a != p.id and f.b != p.id: continue
		var other: String = f.b if f.a == p.id else f.a
		out.append([other, f.names[1] if f.a == p.id else f.names[0], "friend" if f.ok else ("asked" if f.from == p.id else "wants")])
	return out

func push(id: String) -> void:
	if s.by_id.has(id): s.send(s.by_id[id], "friends", list(s.by_id[id]))

func act(p: Dictionary, a: Array) -> void: # id, wanted
	var other := str(a[0])
	if other == p.id: return
	var k := key(p.id, other)
	var f: Dictionary = all.get(k, {})
	if not bool(a[1]):
		if f.is_empty(): return
		all.erase(k)
	elif f.is_empty():
		if not s.by_id.has(other): return
		var q: Dictionary = s.by_id[other]
		if list(p).size() >= 200: return
		var first: bool = p.id < other
		all[k] = {"a": p.id if first else other, "b": other if first else p.id, "names": [p.name, q.name] if first else [q.name, p.name], "ok": false, "from": p.id}
		_ask(q, p.id, p.name)
		s.tell(p, "You asked %s to be friends." % q.name)
	elif not f.ok and f.from != p.id:
		f.ok = true
		if s.by_id.has(other): _now(s.by_id[other], p.id, p.name)
		_now(p, other, f.names[1] if f.a == p.id else f.names[0])
	else: return
	changes += 1
	if not f.is_empty(): for id in [f.a, f.b]: if s.by_id.has(id): s.part("news").drop(s.by_id[id], "friend:" + (other if id == p.id else p.id)) # answered elsewhere, or taken back
	s.mark("friend", k)
	push(p.id)
	push(other)

const TONE := "#73f2b3"
func _ask(q: Dictionary, id: String, name_: String) -> void:
	s.part("news").alert(q, {"id": "friend:" + id, "title": "Friend request", "text": "%s wants to be friends." % name_, "icon": "people", "color": TONE, "seconds": 20, "keep": 900, "answers": ["Accept", "Later", "Refuse"], "from": "news", "player": id})
func _now(q: Dictionary, id: String, name_: String) -> void:
	s.part("news").alert(q, {"id": "friends:" + id, "title": "You are friends now", "text": "%s has a sign in your world and on the map, wherever they are." % name_, "icon": "people", "color": TONE, "seconds": 7, "keep": 1800, "player": id})

## Somebody joins: what they haven't answered yet. A long list stays on the players' screen.
func remind(p: Dictionary) -> void:
	for f in list(p).filter(func(q): return q[2] == "wants").slice(0, 3): _ask(p, f[0], f[1])

## Once a second: where friends and nation members are, on any planet: [peer, b, x, y, z], and a 1 at the end of a place
## where somebody with a bounty was last seen. Nothing is sent while nothing changes.
func tell_places() -> void:
	var with := {} # peer -> {peer: player}
	var pair := func(p: Dictionary, q: Dictionary) -> void:
		with.get_or_add(p.peer, {})[q.peer] = q
		with.get_or_add(q.peer, {})[p.peer] = p
	var here := func(p: Dictionary) -> bool: return not p.is_empty() and p.ready and p.started
	for id in s.by_id:
		var p: Dictionary = s.by_id[id]
		if not here.call(p): continue
		for other in known(id): if id < other and here.call(s.by_id.get(other, {})): pair.call(p, s.by_id[other])
		if p.nation == "": continue
		for other in s.nations.all.get(p.nation, {}).get("members", {}): if id < other and here.call(s.by_id.get(other, {})): pair.call(p, s.by_id[other])
	var hunted := {} # peer -> where they were last seen
	var last: Dictionary = s.part("bounty").last_seen()
	for id in last: if here.call(s.by_id.get(id, {})) and s.by_id[id].get("lent", "") == "": hunted[s.by_id[id].peer] = [s.by_id[id].peer] + last[id] + [1]
	for p in s.players.values():
		if not p.ready or not p.started: continue
		var out := []
		for q in with.get(p.peer, {}).values(): if q.get("lent", "") == "" and not last.has(q.id): out.append([q.peer, q.b, q.pos[0], q.pos[1], q.pos[2]])
		for peer in hunted: if peer != p.peer: out.append(hunted[peer])
		if out == p.get("mates", []): continue
		p.mates = out
		s.send(p, "mates", out)

var friends_of := {} ## id -> [ids of friends], made again when a friendship changes
var counted := -1
var changes := 0
func known(id: String) -> Array:
	if counted != changes:
		counted = changes
		friends_of.clear()
		for f in all.values():
			if not f.ok: continue
			friends_of.get_or_add(f.a, []).append(f.b)
			friends_of.get_or_add(f.b, []).append(f.a)
	return friends_of.get(id, [])
