extends ServerPart
## Quests, contracts and random jobs. The rules and the format: scripts/quests.gd and CONTRACTS.md, "Quests".
## Nothing is asked every tick: did() says what a player does, and `waits` knows which open goals wait for that word.
## Only goals about being somewhere are looked at, once a second and only for players who have one.
##
## For other parts: offer(p, quest) gives a player a quest made on the spot, for which no data exists (a contract);
## has_done(p, id) and running(p, id) tell how far they are; finish(p, id) ends one from outside.

var waits := {} ## player id -> {word: [[quest id, goal], ...]}
var done := {} ## player id -> {code: true}, made from what is saved
var since := 0.0
var stood := {} ## player id -> {"quest:goal": seconds} for goals that want somebody to stay a while

func start() -> void:
	Quests.start()
	var sp: ServerPart = s.part("spots")
	for w in Data.places: for q in Data.places[w]: if Quests.has_board(q):
		sp.add({"kind": "board", "from": name, "b": Data.planet_index[w], "spread": 0.6, "name": "Notice board", "hint": "Read", "afloat": "raft"}.merged(Quests.board(q)))

func spot(p: Dictionary, o: Dictionary) -> void: s.send(p, "quests_board", o.id.trim_prefix("board:"))

func fresh() -> Dictionary: return {"open": {}, "done": "", "day": 0, "paid": 0, "taken": {}, "track": "", "count": 0}
func facts(p: Dictionary) -> Array: return [["quest", "Quests finished", str(int(mine(p).count))]]
func acts() -> Dictionary: return {"quests_take": 1, "quests_give": 1, "quests_end": 2, "quests_drop": 1, "quests_track": 1, "quests_tell": 2}

func joined(p: Dictionary) -> void:
	var m := mine(p)
	done[p.id] = {}
	for i in range(0, str(m.done).length(), 6): done[p.id][m.done.substr(i, 6)] = true
	for id in m.open.keys():
		var q := Quests.get_quest(id, m.open[id])
		if q.is_empty() or q.goals.size() != m.open[id].n.size() or not _known(q): _forget(p, id) # an update took it away
	_index(p)
	s.send(p, "quests", {"open": m.open, "done": m.done, "track": m.track, "taken": m.taken, "count": m.count, "paid": m.paid if m.day == s.today() else 0})

func left(p: Dictionary) -> void: for d in [waits, done, stood]: d.erase(p.id)

func midway(p: Dictionary) -> Dictionary: # only those with a clock can be lost
	var open: Dictionary = mine(p).open
	var l := open.keys().filter(func(id): return open[id].has("until")).map(func(id): return "\"%s\"" % Quests.get_quest(id, open[id]).get("title", ""))
	return {} if l.is_empty() else {"text": "The clock of %s keeps running." % l[0] if l.size() == 1 else "The clocks of %s keep running." % " and ".join(l)}

## A saved job may ask for things that an update renamed or removed.
func _known(q: Dictionary) -> bool:
	if not q.get("job", ""): return true
	for g in q.goals: if g.do in ["bring", "mine", "craft"] and not Data.items.has(g.get("what", "")): return false
	return true

func _index(p: Dictionary) -> void:
	var w := {}
	var open: Dictionary = mine(p).open
	for id in open:
		var q := Quests.get_quest(id, open[id])
		for i in Quests.open_goals(q, open[id].n):
			var word: String = q.goals[i].do
			w.get_or_add("stay" if word == "visit" else word, []).append([id, i])
			if q.goals[i].do == "find": s.part("spots").hide(p, "%s#%d" % [id, i], q.goals[i])
	waits[p.id] = w

func who(p: Dictionary) -> Dictionary: return {"id": p.id, "done": done.get(p.id, {}), "open": mine(p).open, "seen": p.seen, "rep": s.part("rep").levels(p), "known": s.part("aliens").mine(p).get("known", {})}
func has_done(p: Dictionary, id: String) -> bool: return done.get(p.id, {}).has(Quests.code(id))
func running(p: Dictionary, id: String) -> bool: return mine(p).open.has(id)

# ------------------------------------------------------------------ what players do
func did(p: Dictionary, what: String, id: String, n: int) -> void:
	if what == "break": return # broken() knows whether it was natural
	_count(p, what, id, n)

func broken(p: Dictionary, x: int, y: int, z: int, id: int, _held: Dictionary) -> void:
	if not waits.get(p.id, {}).has("mine") or p.b < 0: return
	if s.world(p.b).origin(x, y, z) == id: _count(p, "mine", Data.base(id), 1)

func _count(p: Dictionary, what: String, id: String, n: int) -> void:
	var l: Array = waits.get(p.id, {}).get(what, [])
	if l.is_empty(): return
	for e in l.duplicate():
		if not mine(p).open.has(e[0]): continue
		var g: Dictionary = Quests.get_quest(e[0], mine(p).open[e[0]]).goals[e[1]]
		if Quests.fits(g.get("what"), id) and (not g.has("where") or _here(p, g.where)): advance(p, e[0], e[1], n)

func _here(p: Dictionary, w: Dictionary) -> bool:
	return Quests.here(w, p.b, p.pos, p.veh, func(): return Data.biome_info(Data.planets[p.b].id, s.world(p.b).biome(int(floor(p.pos[0])), int(floor(p.pos[2])))).get("id", ""), s.time)

func slow(dt: float) -> void:
	since += dt
	if since < 1.0: return
	for pid in waits:
		var l: Array = waits[pid].get("stay", [])
		if l.is_empty() or not s.by_id.has(pid): continue
		var p: Dictionary = s.by_id[pid]
		for e in l.duplicate():
			if not mine(p).open.has(e[0]): continue
			var g: Dictionary = Quests.get_quest(e[0], mine(p).open[e[0]]).goals[e[1]]
			var w: Dictionary = g.get("where", {})
			if str(g.get("what", "")).begins_with("place:"): w = w.merged({"near": g.what.substr(6)})
			var key := "%s#%d" % e
			if not _here(p, w):
				if stood.has(pid): stood[pid].erase(key)
				continue
			var t: float = stood.get_or_add(pid, {}).get(key, 0.0) + since
			stood[pid][key] = t
			if t >= float(g.get("secs", 0)): advance(p, e[0], e[1], 1)
	since = 0.0
	var now := int(Time.get_unix_time_from_system())
	for p in s.players.values(): # those with a clock
		if not p.ready: continue
		var open: Dictionary = mine(p).open
		for id in open.keys():
			if open[id].has("until") and now > open[id].until:
				s.tell(p, "Too late for \"%s\"." % Quests.get_quest(id, open[id]).title, "#ffb4a8")
				_forget(p, id)
				_index(p)

## Also for hidden things that were found (part_spots.gd) and for other parts.
func advance(p: Dictionary, id: String, goal: int, n: int) -> void:
	var e: Dictionary = mine(p).open.get(id, {})
	if e.is_empty(): return
	var q := Quests.get_quest(id, e)
	if goal not in Quests.open_goals(q, e.n): return
	var need := Quests.need(q.goals[goal])
	e.n[goal] = mini(need, e.n[goal] + n)
	p.dirty = true
	if e.n[goal] >= need: _index(p)
	if Quests.complete(q, e.n) and not Quests.back(q) and not q.has("choose"): finish(p, id)
	else: s.send(p, "quest", [id, e])

# ------------------------------------------------------------------ requests
func act(p: Dictionary, kind: String, a: Array) -> void:
	var id := str(a[0])
	var m := mine(p)
	match kind:
		"quests_take": take(p, id)
		"quests_track":
			m.track = id if m.open.has(id) else ""
			p.dirty = true
		"quests_drop":
			if m.open.has(id):
				_forget(p, id)
				_index(p)
		"quests_give": if m.open.has(id): _give(p, id)
		"quests_tell": # a goal "talk": said to the right one
			if not m.open.has(id) or not a[1] is int: return
			var q := Quests.get_quest(id, m.open[id])
			if a[1] in Quests.open_goals(q, m.open[id].n) and q.goals[a[1]].do == "talk" and _at(p, "person:" + q.goals[a[1]].what): advance(p, id, a[1], 1)
		"quests_end":
			if not m.open.has(id) or not a[1] is int: return
			var q := Quests.get_quest(id, m.open[id])
			if Quests.complete(q, m.open[id].n) and _at(p, Quests.desk(q) if Quests.back(q) else ""): finish(p, id, a[1])

## Is this player where something can be handed in?
func _at(p: Dictionary, desk: String) -> bool:
	if desk == "": return true
	if desk.begins_with("place:"): return Quests.off(p.b, p.pos, Quests.place(desk.substr(6))) < 40
	if desk.begins_with("person:"):
		var al: ServerPart = s.part("aliens")
		var who_ := desk.substr(7)
		if al.has_method("near"): return al.near(p, who_)
		for i in al.people.size(): if al.people[i].id == who_: return p.b == Station.body() and al._near(p, i)
	return false

func take(p: Dictionary, id: String) -> void:
	var m := mine(p)
	if m.open.has(id): return
	if m.open.size() >= Quests.OPEN: return s.tell(p, "You have %d quests already. Finish or drop one first." % Quests.OPEN, "#ffd27a")
	if id.begins_with("job:"):
		var k := id.split(":")
		var now := Quests.slot(s.time)
		if k.size() != 5 or absi(int(k[1]) - now) > 1 or m.taken.has(id) or int(k[4]) < 0 or not Data.planet_index.has(k[3]): return
		var by_radio := k[2].begins_with("@")
		if int(k[4]) >= (Quests.JOBS_RADIO if by_radio else Quests.JOBS_BOARD): return
		if not (k[2] == "@" + p.id.md5_text().left(8) if by_radio else _at(p, "place:" + k[2])): return
		var q := Quests.job(id)
		if q.is_empty(): return
		for old in m.taken.keys(): if int(old.split(":")[1]) < now - 1: m.taken.erase(old)
		m.taken[id] = true
		return offer(p, q)
	var q: Dictionary = Quests.all.get(id, {})
	if q.is_empty() or not Quests.may(q, who(p)): return
	var f: String = q.get("from", "radio")
	var slot := Quests.slot(s.time)
	if not (id in Quests.radio(who(p), slot) or id in Quests.radio(who(p), slot - 1) if f == "radio" else _at(p, f)): return
	_open(p, id, {})

## A quest made on the spot, in the same shape as those in the data. Its id must be new.
func offer(p: Dictionary, q: Dictionary) -> void: if not mine(p).open.has(q.id) and mine(p).open.size() < Quests.OPEN: _open(p, q.id, {"q": q})

func _open(p: Dictionary, id: String, e: Dictionary) -> void:
	var q := Quests.get_quest(id, e)
	e.n = q.goals.map(func(_g): return 0)
	if q.has("limit"): e.until = int(Time.get_unix_time_from_system()) + int(q.limit)
	mine(p).open[id] = e
	mine(p).track = id
	p.dirty = true
	_index(p)
	for i in q.goals.size(): # what the player has done long ago counts where that is only fair
		if q.goals[i].do == "discover" and p.seen.has(q.goals[i].what): advance(p, id, i, 1)
	s.send(p, "quest", [id, e, true])

func _forget(p: Dictionary, id: String) -> void:
	mine(p).open.erase(id)
	if mine(p).track == id: mine(p).track = ""
	if stood.has(p.id): for k in stood[p.id].keys(): if k.begins_with(id + "#"): stood[p.id].erase(k)
	s.part("spots").unhide(p, id + "#")
	p.dirty = true
	s.send(p, "quest", [id, null])

func _give(p: Dictionary, id: String) -> void:
	var e: Dictionary = mine(p).open[id]
	var q := Quests.get_quest(id, e)
	var gave := false
	for i in Quests.open_goals(q, e.n):
		var g: Dictionary = q.goals[i]
		if g.do != "bring" or not _at(p, Quests.desk(q, g)): continue
		var n: int = mini(Quests.need(g) - e.n[i], _have(p, g.what))
		if n <= 0: continue
		var left := n
		for w in (g.what if g.what is Array else [g.what]): # one of several things
			var k := mini(left, Game.count_of(p.inv, w))
			if k > 0: Game.take_from(p.inv, w, k)
			left -= k
		p.inv_dirty = true
		gave = true
		advance(p, id, i, n)
		if not mine(p).open.has(id): return # that was all
	if not gave: s.tell(p, "Nothing to hand in here.", "#ffd27a")

func _have(p: Dictionary, what: Variant) -> int:
	return what.reduce(func(k, w): return k + Game.count_of(p.inv, w), 0) if what is Array else Game.count_of(p.inv, what)

# ------------------------------------------------------------------ the end of one
func finish(p: Dictionary, id: String, choice := -1) -> void:
	var m := mine(p)
	var e: Dictionary = m.open.get(id, {})
	if e.is_empty(): return
	var q := Quests.get_quest(id, e)
	var won := q
	if q.has("choose"):
		if choice < 0 or choice >= q.choose.size(): return
		won = q.choose[choice]
	_forget(p, id)
	m.count += 1
	if not q.get("again", false) and Quests.all.has(id):
		m.done += Quests.code(id)
		done[p.id][Quests.code(id)] = true
	var pay := int(won.get("pay", 0))
	if q.get("again", false): # jobs that come back every day pay in full only up to a point
		if m.day != s.today():
			m.day = s.today()
			m.paid = 0
		var full := clampi(Quests.DAY_PAY - m.paid, 0, pay)
		m.paid += pay
		pay = full + (pay - full) / 4
	if pay > 0: s.pay("globe", p.id, pay, "quest " + id)
	for i in won.get("items", {}): s.give(p, i, int(won.items[i]))
	for r in won.get("rep", {}): s.part("rep").gain(p, r, float(won.rep[r]))
	if won.has("map"): s.part("treasure").draw(p, won.map)
	p.dirty = true
	s.send(p, "quest_done", {"id": id, "title": q.title, "text": won.get("thanks", q.get("thanks", "")), "pay": pay, "less": pay < int(won.get("pay", 0)), "items": won.get("items", {}), "rep": won.get("rep", {}), "code": "" if q.get("again", false) else Quests.code(id), "count": m.count, "paid": m.paid})
	s.did(p, "quest", id)
	if q.has("job"): s.did(p, "deliver", q.job)
