extends ServerPart
## Fortresses of nations: a war banner on their land, who may challenge it, whom to call, and what both nations have from it.
## The siege itself is a group game (round_fort.gd), fought over a copy of the land, so the real one never changes.
##
## Saved: "fort" {nation: {b, x, y, z, turn}}. A nation's own record is sent to everybody, so it only says that there is one:
## n.fort = {"open": may others challenge it}, n.war = {"held", "lost", "taken", "prizes": [{name, tag, emblem, until}]}.

const NEAR := 160.0 ## blocks from which a banner's cloth is seen
const TIP := "#ffd27a"

var forts := {}
var where := {} ## Vector4i(body, x, y, z) -> nation
var rested := {} ## nation -> server time of its last siege
var alarms := {} ## id of a round -> {"until", "asked": {player id: true}}
var fought := {} ## "nation|nation" -> day: the same two count once a day
var knows := {} ## peer -> what they were told about banners near them
var beat := 0
var busy := [] ## sieges whose ground is being read and put up

func kinds() -> Dictionary: return {"fort": forts}
func acts() -> Dictionary: return {"fort": 1}
func start() -> void:
	forts = s.store.things("fort")
	for id in forts: where[_spot(forts[id])] = id
	Fort.keep(0, 0, 0) # thought out once, while nobody waits
	FortGround.new()
func _spot(f: Dictionary) -> Vector4i: return Vector4i(int(f.b), int(f.x), int(f.y), int(f.z))
func _hub(): return s.part("games")
func _sieges(id: String) -> Array: return _hub().rounds.values().filter(func(r): return r.game.id == "fort" and r.options.get("fort", "") == id and r.options.get("way", "") == "challenge" and r.phase != Games.RESULTS)
func _folk(id: String) -> Array: return s.nations.all.get(id, {}).get("members", {}).keys().filter(func(q): return s.by_id.has(q)).map(func(q): return s.by_id[q]) ## its people who are here

# ------------------------------------------------------------------ the banner
func _is(id: int) -> bool: return id > 0 and Data.blocks[id].get("of", Data.blocks[id].id) == Fort.BLOCK

func stops(p: Dictionary, kind: String, a: Array) -> bool:
	if kind != "home_place" or p.b < 0 or p.inv[p.slot] == null or p.inv[p.slot][0] != Fort.BLOCK: return false
	var why := ""
	if p.nation == "": why = "A war banner belongs to a nation. Press [key:N] to join or found one."
	elif s.nations.plots.owner(p.b, int(a[0]), int(a[2])) != "n:" + p.nation: why = "It has to stand on land of your nation."
	elif not s.nations.can(p, "claim"): why = "Only those who may claim land for your nation can raise its banner."
	elif forts.has(p.nation): why = "Your nation has a fortress already. Take its old banner down first."
	if why == "": return false
	s.send(p, "tip", why)
	for y in 3: s.undo(p, int(a[0]), int(a[1]) + y, int(a[2]))
	return true

func placed(p: Dictionary, x: int, y: int, z: int, id: int) -> void:
	if not _is(id) or p.nation == "" or forts.has(p.nation): return
	forts[p.nation] = {"b": p.b, "x": posmod(x, Data.planets[p.b].width), "y": y, "z": z, "turn": int(Data.blocks[id].get("turn", 0))}
	where[_spot(forts[p.nation])] = p.nation
	s.mark("fort", p.nation)
	var n: Dictionary = s.nations.all[p.nation]
	n.fort = {"open": true}
	s.nations.saved(p.nation)
	s.part("defense").note("n:" + p.nation, "fort", "%s raised the war banner" % p.name)
	s.announce("%s has a fortress now. Who dares to challenge it?" % n.name, "#ffe08a")
	s.did(p, "fort", "raised")

func changed(b: int, x: int, y: int, z: int, id: int) -> void:
	if where.is_empty(): return
	var at := Vector4i(b, posmod(x, Data.planets[b].width), y, z)
	if where.has(at) and not _is(id): _lower(where[at])

func _lower(id: String) -> void:
	where.erase(_spot(forts[id]))
	forts.erase(id)
	s.mark("fort", id)
	if not s.nations.all.has(id): return
	s.nations.all[id].erase("fort")
	s.nations.saved(id)

func use(p: Dictionary, x: int, y: int, z: int, id: int) -> bool:
	if not _is(id): return false
	s.send(p, "fort_page", where.get(Vector4i(p.b, posmod(x, Data.planets[p.b].width), y - int(Data.blocks[id].get("cell", 0)), z), ""))
	return true

# ------------------------------------------------------------------ asking
func act(p: Dictionary, _kind: String, a: Array) -> void:
	var own: Dictionary = s.nations.all.get(p.nation, {})
	match str(a[0]):
		"challenge": if a.size() > 1: _challenge(p, str(a[1]))
		"drill":
			if not forts.has(p.nation): return s.tell(p, "Your nation has no fortress. Raise a war banner on its land.", TIP)
			var r := _open(p, "drill", p.nation)
			if r: for q in _folk(p.nation): if q != p: _call(q, r, "Drill at %s" % own.name, "%s wants to practise against raiders." % p.name, "Join", own)
		"keep": if Games.anywhere or not _hub().door(p, "fort").is_empty(): _open(p, "keep", "")
		"open":
			if a.size() < 2 or not own.has("fort") or not s.nations.can(p, "claim"): return
			own.fort.open = bool(a[1])
			s.nations.saved(p.nation)

func _open(p: Dictionary, way: String, id: String) -> Round:
	var no: String = _hub().tied(p)
	if no != "":
		s.tell(p, no, TIP)
		return null
	var r: Round = _hub().open(p, "fort", {}, true)
	if r == null: return null
	r.options.merge({"fort": id, "way": way}, true)
	r.changed = true
	s.send(p, "games", {"k": "show"})
	return r

func _challenge(p: Dictionary, id: String) -> void:
	var n: Dictionary = s.nations.all.get(id, {})
	if not forts.has(id): return s.tell(p, "There is no fortress to challenge.", TIP)
	if p.nation == id: return s.tell(p, "This is your own fortress. Hold a drill instead.", TIP)
	var on := _sieges(id)
	if on: return _hub().join(p, on[0], true)
	if not n.get("fort", {}).get("open", true): return s.tell(p, "%s takes no challenges now." % n.name, TIP)
	if rests(id) != "": return s.tell(p, rests(id), TIP)
	var r := _open(p, "challenge", id)
	if r == null: return
	var own: Dictionary = s.nations.all.get(p.nation, {})
	var from: String = own.get("name", p.name)
	var asked := {}
	for q in _folk(id):
		if _hub().tied(q) != "" or q.tut >= 0: continue
		asked[q.id] = true
		_call(q, r, "%s challenges your fortress" % from, "Defend the banner. It is fought over a copy, nobody loses land or belongings.", "Defend", own)
	alarms[r.id] = {"until": s.time + Fort.WAIT / Games.haste, "asked": asked}
	if own: for q in _folk(p.nation): if q != p: _call(q, r, "To the fortress of %s" % n.name, "%s leads the attack." % p.name, "Join", n)
	s.part("defense").note("n:" + id, "fort", "%s challenged the fortress" % from)

func _call(q: Dictionary, r: Round, title: String, text: String, yes: String, of: Dictionary) -> void:
	s.part("news").alert(q, {"id": "fort:" + r.id, "title": title, "text": text, "icon": "flag", "color": of.get("color", "#ff8a4a"), "seconds": Fort.WAIT, "answers": [yes, "Not now"], "from": "fort"})

func answered(p: Dictionary, id: String, n: int) -> void:
	var rid := id.trim_prefix("fort:")
	if alarms.has(rid): alarms[rid].asked.erase(p.id)
	if n == 0: _hub().join(p, _hub().rounds.get(rid), true)

# ------------------------------------------------------------------ for the siege (round_fort.gd)
## May this fortress be fought over now? "" or why not.
func rests(id: String) -> String:
	var left: float = Fort.PAUSE / Games.haste - (s.time - float(rested.get(id, -1e9)))
	return "" if left <= 0.0 else "%s was besieged a moment ago. It can be challenged again in %s." % [s.nations.all.get(id, {}).get("name", "It"), "%d minutes" % ceili(left / 60.0) if left > 60.0 else "%d seconds" % ceili(left)]
## Its people have a moment to answer, unless all have done so.
func waits(r: Round) -> String:
	var a: Dictionary = alarms.get(r.id, {})
	if a.is_empty() or s.time >= a.until: return ""
	for id in a.asked.keys(): if not s.by_id.has(id) or not r.seat(id).is_empty(): a.asked.erase(id)
	return "" if a.asked.is_empty() else "The defenders have %d seconds to answer." % ceili(a.until - s.time)

## Lets a ground read the land around a banner: what belongs to the nation or to nobody. Land of others is nobody's business.
func show_to(g: FortGround, id: String) -> bool:
	if not forts.has(id): return false
	var f: Dictionary = forts[id]
	g.world = s.world(int(f.b))
	g.at = Vector3i(int(f.x), int(f.y), int(f.z))
	g.may = func(x: int, z: int) -> bool: return s.nations.plots.owner(int(f.b), posmod(x, Data.planets[int(f.b)].width), z) in ["", "n:" + id]
	return true

func ended(r: Round) -> void:
	alarms.erase(r.id)
	if r.way() != "challenge": return
	var id: String = r.options.fort
	rested[id] = s.time
	var n: Dictionary = s.nations.all.get(id, {})
	if n.is_empty(): return
	var real := [[], []]
	for i in r.seats.size(): if r.seats[i].state != "out": real[r.team[i]].append(r.seats[i].id)
	s.part("defense").note("n:" + id, "fort", "The fortress %s %s" % ["held against" if r.won == 1 else "fell to", r.flags.names[0]])
	if real[0].is_empty() or real[1].is_empty(): return # beating guards is practice, not war
	var from: Dictionary = {}
	for pid in real[0]: if from.is_empty(): from = s.nations.all.get(s.nations.nation_of_id(pid), {})
	var pair := "%s|%s" % [id, from.get("id", real[0][0])]
	if fought.get(pair, -1) == s.today(): return
	fought[pair] = s.today()
	_count(n, "held" if r.won == 1 else "lost", from if r.won == 1 else {})
	if from: _count(from, "taken" if r.won == 0 else "beaten", n if r.won == 0 else {})
	s.record("nation", "%s %s %s" % [n.name, "held its fortress against" if r.won == 1 else "lost a siege to", r.flags.names[0]])
	s.announce("The fortress of %s %s %s." % [n.name, "held against" if r.won == 1 else "fell to", r.flags.names[0]], "#ffe08a")

func _count(n: Dictionary, what: String, prize: Dictionary) -> void:
	var war: Dictionary = n.get_or_add("war", {})
	var was := Fort.title(war)
	war[what] = int(war.get(what, 0)) + 1
	if prize:
		var l: Array = war.get("prizes", []).filter(func(q): return q.name != prize.name)
		l.push_front({"name": prize.name, "tag": prize.tag, "emblem": prize.emblem.duplicate(), "until": int(Time.get_unix_time_from_system()) + Fort.DAYS * 86400})
		war.prizes = l.slice(0, Fort.CRESTS)
	s.nations.saved(n.id)
	if Fort.title(war) != was: for q in _folk(n.id): s.part("news").alert(q, {"id": "fort_title", "title": "%s is %s" % [n.name, Fort.title(war).to_lower()], "text": "A new name for a nation that fights well.", "icon": "flag", "color": n.color, "seconds": 8, "keep": 1800})

func facts(p: Dictionary) -> Array:
	var b: Dictionary = _hub().mine(p).get("best", {})
	if not b.has("fort_held") and not b.has("fort_taken"): return []
	return [["flag", "Sieges", "%d held, %d taken" % [int(b.get("fort_held", 0)), int(b.get("fort_taken", 0))]]]

# ------------------------------------------------------------------ all the time
func step(_dt: float) -> void:
	busy.clear()
	for r in _hub().rounds.values(): if r.game.id == "fort" and r.phase in [Games.LOBBY, Games.COUNT]:
		if not r.stands: busy.append(r)
		if r.phase == Games.LOBBY and r.soon > s.time and r.wait() == "" and s.by_id.has(r.host): _hub().begin(r, s.by_id[r.host])
func frame(_dt: float) -> void: for r in busy: r.prepare(2500 / busy.size()) ## a little in every frame, so that nobody feels it

func slow(_dt: float) -> void:
	beat += 1
	if beat % 10 == 0:
		for id in forts.keys(): if s.nations.plots.owner(int(forts[id].b), int(forts[id].x), int(forts[id].z)) != "n:" + id: _lower(id) # the land is no longer theirs
		for id in alarms.keys(): if not _hub().rounds.has(id): alarms.erase(id)
	if forts.is_empty() and knows.is_empty(): return
	for p in s.players.values(): if p.ready and p.started: _show(p)

func _show(p: Dictionary) -> void:
	var l := []
	if p.b >= 0: for id in forts:
		var f: Dictionary = forts[id]
		if int(f.b) == p.b and absf(Space.wrap_dx(Data.planets[p.b], p.pos[0] - f.x)) < NEAR and absf(p.pos[2] - f.z) < NEAR: l.append([int(f.b), int(f.x), int(f.y), int(f.z), id, int(f.get("turn", 0))])
	if knows.get(p.peer, []) == l: return
	knows[p.peer] = l
	s.send(p, "forts", l)
func left(p: Dictionary) -> void: knows.erase(p.peer)
