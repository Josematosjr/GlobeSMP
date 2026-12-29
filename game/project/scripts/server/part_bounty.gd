extends ServerPart
## Bounties: somebody pays at the black market, and for 10 to 20 minutes a few hunters may hurt one player and that
## player may hurt them. All numbers are in data/bounty.json, the reasons in CONTRACTS.md, "Bounties".
## Money: what comes out of a hunt is always less than what went in, whoever plays together. Nobody loses anything by going down.
## One hunt per target; its key is the target's id. The pot lies in "pot:bounty:<target>". Cards and the clock on the screen: part_news.gd.

const RED := "#ff5a8a"

var rules: Dictionary = Data.read_json("bounty")
var hunts := {} ## target id -> {id, name, by, pot, secs, left, grace, hid, hunters: {id: name}, guards: {id: name}, out: [id], away: unix time or 0}
var fame := {} ## player id -> {name, caught, survived}
var part_in := {} ## player id -> [target id, "target" | "hunter" | "guard"], only for hunts whose target is here
var seen := {} ## target id -> seconds until the next sighting
var last := {} ## target id -> [b, x, y, z] of the last sighting: all that anybody is told while the hunt runs, friends too
var asked := {} ## player id -> what the keys J, K and L mean on the card they have
var late := 0.0 ## for the test: seconds added to the clock

func start() -> void:
	hunts = s.store.things("bounty")
	fame = s.store.things("bounty_fame")
	for id in hunts: if hunts[id].away == 0: hunts[id].away = now() # the server stopped in the middle of it
	_index()

func kinds() -> Dictionary: return {"bounty": hunts, "bounty_fame": fame}
## rest: unix time until which nobody can be put on the board again. placed: {target id: unix time}. pairs: {player id: day}.
func fresh() -> Dictionary: return {"rest": 0, "day": 0, "times": 0, "placed": {}, "pairs": {}}
func acts() -> Dictionary: return {"bounty_board": 0, "bounty_place": 3, "bounty_join": 2, "bounty_drop": 0} # target, pot, minutes; target, side
func now() -> int: return int(Time.get_unix_time_from_system() + late)

func act(p: Dictionary, kind: String, a: Array) -> void:
	match kind:
		"bounty_board": board(p)
		"bounty_place": if a[0] is String and a[1] is int and a[2] is int: place(p, a[0], a[1], a[2])
		"bounty_join": if a[0] is String and a[1] is String: join(p, a[0], a[1])
		"bounty_drop": drop(p)

## Everybody with a bounty who is here, and where they were last seen. Whoever tells players where somebody is asks this first.
func last_seen() -> Dictionary:
	var out := {}
	for id in hunts: if hunts[id].away == 0 and s.by_id.has(id): out[id] = last.get_or_add(id, _now(s.by_id[id]))
	return out
func _now(q: Dictionary) -> Array: return [q.b, q.pos[0], q.pos[1], q.pos[2]]

func no(p: Dictionary, why: String) -> void: s.tell(p, why, "#ffd27a")

# ---------------------------------------------------------------- who may do what
## Everybody hears of a hunt anywhere, but the board itself hangs in the black market.
func at_board(p: Dictionary) -> bool:
	var q: Array = Station.data().black.hall
	return p.b == Station.body() and p.veh == "" and p.pos[0] > q[0] and p.pos[0] < q[3] and p.pos[1] >= q[1] and p.pos[1] < q[4] and p.pos[2] > q[2] and p.pos[2] < q[5]

func idle(p: Dictionary) -> bool: return s.part("idle").quiet(p) > float(rules.idle_seconds)
func awake(id: String) -> bool: return s.by_id.has(id) and not idle(s.by_id[id]) ## nothing is won by walking away from the keyboard
func mates(a: Dictionary, b: Dictionary) -> bool: return s.friends.ok(a.id, b.id) or (a.nation != "" and a.nation == b.nation)
func safe(p: Dictionary) -> bool: return p.b == Station.body()

## Why nobody can be hunted right now, or "".
func shielded(q: Dictionary) -> String:
	var m := mine(q)
	if hunts.has(q.id): return "already hunted"
	if q.mode == "creative" or not q.started: return "not in play"
	if q.tut >= 0 or q.played < 60 * int(rules.new_player_minutes): return "new here"
	if m.rest > now(): return "free again in %d min" % ceili((m.rest - now()) / 60.0)
	if m.day == s.today() and m.times >= int(rules.per_day): return "hunted enough today"
	if idle(q): return "resting"
	return ""

## Why this player can't join a hunt as "hunter" or "guard", or "".
func barred(p: Dictionary, h: Dictionary, side: String) -> String:
	var q: Dictionary = s.by_id.get(h.id, {})
	if q.is_empty(): return "%s is not here right now." % h.name
	if p.id == h.id: return "They are looking for you."
	if p.id in h.out: return "You are out of this hunt."
	if part_in.has(p.id) and part_in[p.id][0] != h.id: return "You are already part of another hunt."
	if p.mode == "creative" or not p.started or p.tut >= 0: return "Finish the tutorial first."
	if p.id == h.by: return "You paid for this one. Others have to do it."
	if side == "hunter" and mates(p, q): return "%s is a friend. You can guard them." % h.name
	if side == "hunter" and h.guards.has(p.id): return "You guard %s." % h.name
	if side == "guard" and h.hunters.has(p.id): return "You hunt %s." % h.name
	if side == "hunter" and not h.hunters.has(p.id) and h.hunters.size() >= int(rules.hunters): return "Enough hunters are after %s." % h.name
	if side == "guard" and not h.guards.has(p.id) and h.guards.size() >= int(rules.guards): return "%s has enough guards." % h.name
	return ""

# ---------------------------------------------------------------- at the board
func board(p: Dictionary) -> void:
	if not at_board(p): return
	var who := []
	for q in s.players.values(): if q.ready and q.id != p.id: who.append([q.id, q.name, shielded(q)])
	var best := fame.values().filter(func(f): return f.caught > 0)
	best.sort_custom(func(x, y): return x.caught > y.caught)
	var open := []
	for h in hunts.values(): if h.away == 0: open.append(view(p, h))
	s.send(p, "bounty_board", {"who": who, "why": _payer(p), "open": open, "best": best.slice(0, 5).map(func(f): return {"name": f.name, "caught": f.caught}), "paid": mine(p).placed.keys()})

func _payer(p: Dictionary) -> String:
	if not rules.on: return "The board is closed."
	if p.tut >= 0 or p.mode == "creative": return "The brokers don't know you yet."
	if hunts.values().any(func(h): return h.by == p.id): return "Your last bounty is still open."
	if part_in.has(p.id): return "Finish the hunt you are in first."
	var m := mine(p)
	if m.placed.values().filter(func(t): return now() - t < 86400).size() >= int(rules.placed_per_day): return "That is enough for one day. Come back tomorrow."
	return ""

func place(p: Dictionary, id: String, pot: int, minutes: int) -> void:
	if not at_board(p): return
	var q: Dictionary = s.by_id.get(id, {})
	var why := _payer(p)
	if why != "": return no(p, why)
	if q.is_empty() or not q.ready or q.id == p.id: return no(p, "They are not here.")
	if rules.pots.all(func(n): return int(n) != pot) or not rules.minutes.has(str(minutes)): return
	why = shielded(q)
	if why != "": return no(p, "%s can't be hunted: %s." % [q.name, why])
	var m := mine(p)
	for k in m.placed.keys(): if now() - int(m.placed[k]) > 3600 * maxi(24, int(rules.same_target_hours)): m.placed.erase(k)
	if m.placed.has(id) and now() - int(m.placed[id]) < 3600 * int(rules.same_target_hours): return no(p, "You paid for %s not long ago. Pick somebody else." % q.name)
	var h := {"id": id, "name": q.name, "by": p.id, "pot": pot, "secs": minutes * 60, "left": minutes * 60.0, "grace": float(rules.head_start), "hid": 0.0, "hunters": {}, "guards": {}, "out": [], "away": 0}
	if not s.players.values().any(func(r): return r.ready and barred(r, h, "hunter") == ""): return no(p, "Nobody is here who could hunt %s." % q.name)
	var fee := int(rules.minutes[str(minutes)])
	if s.purse(p.id) < pot + fee: return no(p, "That costs %s." % Kit.money(pot + fee))
	s.pay(p.id, "pot:bounty:" + id, pot, "bounty on %s" % q.name)
	if fee > 0: s.pay(p.id, "globe", fee, "%d minutes for the bounty on %s" % [minutes, q.name])
	if part_in.has(id): leave(id)
	m.placed[id] = now()
	p.dirty = true
	var t := mine(q)
	if t.day != s.today():
		t.day = s.today()
		t.times = 0
	t.times += 1
	q.dirty = true
	hunts[id] = h
	seen[id] = 0.0
	last[id] = _now(q)
	s.record("bounty", "%s (%s) put %d on %s (%s) for %d minutes" % [p.name, p.id, pot, q.name, id, minutes])
	s.announce("There is a bounty of %s on %s." % [Kit.money(pot), q.name], RED)
	_changed(id)
	s.did(p, "bounty_placed", id)
	s.send(p, "bounty_placed", q.name)
	s.part("news").alert(q, {"id": "bounty:" + id, "title": "There is a bounty on you", "icon": "skull", "color": RED, "seconds": 16.0, "urgent": true,
		"text": "%s for the hunter who fells you in the next %d minutes. Nobody can touch you for the first %d seconds. You may fight back, and last until the end to earn %s. If you go down you keep everything you carry." % [Kit.money(int(pot * rules.catcher)), minutes, int(rules.head_start), Kit.money(int(pot * rules.survivor))]})
	for w in s.players.values(): if w.ready and w.started and w.id != id: _offer(w, h, minutes)

## The card everybody else gets, with the answers this player may give.
func _offer(p: Dictionary, h: Dictionary, minutes: int) -> void:
	var a := []
	for side in ["hunter", "guard"]: if barred(p, h, side) == "": a.append(side)
	var d := {"id": "bounty:" + h.id, "title": "Bounty on %s" % h.name, "icon": "skull", "color": RED, "text": "%s for whoever fells them in the next %d minutes." % [Kit.money(int(h.pot * rules.catcher)), minutes]}
	if not a.is_empty():
		asked[p.id] = a
		d.merge({"answers": a.map(func(side): return {"hunter": "Hunt", "guard": "Guard"}[side]) + ["Ignore"], "seconds": 30.0, "from": "bounty"})
	s.part("news").alert(p, d)

func answered(p: Dictionary, id: String, n: int) -> void:
	var a: Array = asked.get(p.id, [])
	if n < a.size(): join(p, id.trim_prefix("bounty:"), a[n])

## side: "hunter", "guard", or "" to step back.
func join(p: Dictionary, id: String, side: String) -> void:
	if not hunts.has(id): return
	var h: Dictionary = hunts[id]
	if side == "":
		if part_in.get(p.id, ["", ""])[0] == id and p.id != id: leave(p.id)
		return
	if side not in ["hunter", "guard"]: return
	var why := barred(p, h, side)
	if why != "": return no(p, why)
	h[side + "s"][p.id] = p.name
	s.tell(s.by_id[id], "%s %s." % [p.name, "guards you now" if side == "guard" else "is hunting you"], "#8dffb0" if side == "guard" else "#ff8aa0")
	s.did(p, "bounty_" + side, id)
	seen[id] = minf(seen.get(id, 0.0), 1.0)
	_changed(id)

## Somebody is no longer part of the hunt they were in, and can't come back into it.
func leave(who: String) -> void:
	if not part_in.has(who): return
	var h: Dictionary = hunts[part_in[who][0]]
	h.hunters.erase(who)
	h.guards.erase(who)
	if who not in h.out: h.out.append(who)
	if s.by_id.has(who): s.part("news").track(s.by_id[who], "bounty", {})
	_changed(h.id)

## A ship of the black market sets a hunter down some way off the target, once a few minutes.
func drop(p: Dictionary) -> void:
	var r: Array = part_in.get(p.id, ["", ""])
	if r[1] != "hunter" or not at_board(p): return
	var h: Dictionary = hunts[r[0]]
	var q: Dictionary = s.by_id[h.id]
	var wait: int = int(rules.drop_wait) - (now() - int(p.get("dropped", 0)))
	if wait > 0: return no(p, "The drop ship is back in %d seconds." % wait)
	if q.b < 0 or q.veh != "" or safe(q): return no(p, "The drop ship needs ground under %s. Wait until they are on foot on a planet." % h.name)
	if last[h.id][0] != q.b: return no(p, "Nobody knows where %s went. Wait until they are seen again." % h.name)
	var at := _spot(last[h.id])
	if at.is_empty(): return no(p, "There is no place to set you down near %s." % h.name)
	if not s.pay(p.id, "globe", int(rules.drop), "drop ship"): return no(p, "That costs %s." % Kit.money(int(rules.drop)))
	p.dropped = now()
	s.teleport(p, q.b, at)
	s.send(p, "bounty_dropped", h.name)

## Some way off the place where the target was last seen.
func _spot(from: Array) -> Array:
	var b: int = from[0]
	var pl: Dictionary = Data.planets[b]
	var a0 := randf() * TAU
	for i in 12:
		var r := randf_range(rules.drop_range[0], rules.drop_range[1])
		var x := fposmod(from[1] + sin(a0 + i * 2.4) * r, pl.width)
		var z: float = from[3] + cos(a0 + i * 2.4) * r
		if z < 40.0 or z > pl.depth - 40.0 or s.nations.claimed(b, int(x), int(z)) or not Places.at(b, int(x), int(z)).is_empty() or Places.near_site(b, int(x), int(z), 24): continue
		var y: float = s.ground(b, x, z)
		if pl.get("liquid") and y <= Space.SEA + 1.5: continue
		return [floorf(x) + 0.5, y + 0.05, floorf(z) + 0.5]
	return []

# ---------------------------------------------------------------- fighting
## May p hurt q? 1 yes, -1 no, 0 no opinion. Asked for everybody near a blast, so it only looks things up.
func has_say(p: Dictionary) -> bool: return not part_in.get(p.id, []).is_empty()
func versus(p: Dictionary, q: Dictionary) -> int:
	var a: Array = part_in.get(p.id, [])
	if a.is_empty(): return 0
	var b: Array = part_in.get(q.id, [])
	if b.is_empty() or a[0] != b[0] or a[1] == b[1]: return 0
	if a[1] != "hunter" and b[1] != "hunter": return -1 # the target and those who guard them
	return -1 if hunts[a[0]].grace > 0 or safe(p) or safe(q) else 1

## q has gone down, by is {"player": id} when somebody did it.
func felled(q: Dictionary, by: Dictionary, _why: String) -> void:
	var b: Array = part_in.get(q.id, [])
	by = s.by_id.get(by.get("player", ""), {})
	if b.is_empty() or by.is_empty(): return
	var a: Array = part_in.get(by.id, [])
	if a.is_empty() or a[0] != b[0] or hunts[a[0]].grace > 0: return
	if b[1] == "target":
		if a[1] == "hunter": finish(b[0], "caught", by)
	elif a[1] == "hunter" or b[1] == "hunter": # a hunter or a guard is out
		s.announce("%s is out of the hunt for %s" % [q.name, hunts[b[0]].name], "#ffd27a")
		leave(q.id)

# ---------------------------------------------------------------- the end
## how: "caught", "survived", "hid" too long, or "gone" for a day.
func finish(id: String, how: String, by := {}) -> void:
	var h: Dictionary = hunts[id]
	var pot: int = h.pot
	var there: Array = [id] + h.hunters.keys() + h.guards.keys()
	var won := {} # player id -> credits
	match how:
		"caught": won[by.id] = int(pot * rules.catcher)
		"survived":
			if awake(id): won[id] = int(pot * rules.survivor)
			for g in h.guards: if awake(g): won[g] = int(pot * rules.guard / h.guards.size())
		"hid": won[h.by] = int(pot * rules.called_off)
		"gone": won[h.by] = int(pot * rules.never_came_back)
	hunts.erase(id)
	seen.erase(id)
	last.erase(id)
	s.mark("bounty", id)
	_index()
	var from := "pot:bounty:" + id
	for w in won: s.pay(from, w, won[w], "bounty on %s, %s" % [h.name, how])
	s.pay(from, "globe", s.purse(from), "bounty on %s, the brokers' share" % h.name)
	if how == "caught": s.did(by, "bounty_caught", id)
	elif how == "survived" and awake(id): s.did(s.by_id[id], "bounty_survived", id)
	if how == "caught": _fame(by, "caught", id)
	elif how == "survived" and awake(id) and not (h.hunters.is_empty() and h.out.is_empty()): _fame(s.by_id[id], "survived", h.by)
	if s.by_id.has(id):
		mine(s.by_id[id]).rest = now() + 60 * int(rules.rest_minutes)
		s.by_id[id].dirty = true
	s.record("bounty", "the hunt for %s ended: %s%s" % [h.name, how, " by " + by.name if by else ""])
	var text: String = {"caught": "%s collected the bounty on %s." % [by.get("name", ""), h.name], "survived": "%s got away." % h.name, "hid": "Nobody finds somebody who never leaves the station.", "gone": "%s never came back." % h.name}[how]
	s.announce("The bounty on %s is over. %s" % [h.name, text], RED)
	for p in s.players.values():
		if not p.ready: continue
		s.part("news").drop(p, "bounty:" + id)
		if p.id not in there and not won.has(p.id): continue
		s.part("news").track(p, "bounty", {})
		var title := "The hunt is over"
		if p.id == id: title = {"caught": "They got you", "survived": "You made it"}.get(how, title)
		elif by and p.id == by.id: title = "You got them"
		s.part("news").alert(p, {"id": "bounty_end", "title": title, "icon": "skull", "color": "#8dffb0" if won.has(p.id) else RED, "seconds": 9.0, "text": text + (" You receive %s." % Kit.money(won[p.id]) if won.has(p.id) else "")})
		s.send(p, "bounty_end", {"id": id, "how": how, "won": won.get(p.id, 0)})

## The same two people count once a day.
func _fame(p: Dictionary, what: String, other: String) -> void:
	var m := mine(p)
	for k in m.pairs.keys(): if m.pairs[k] != s.today(): m.pairs.erase(k)
	if m.pairs.has(other): return
	m.pairs[other] = s.today()
	p.dirty = true
	var f: Dictionary = fame.get(p.id, {"name": p.name, "caught": 0, "survived": 0})
	f.name = p.name
	f[what] += 1
	fame[p.id] = f
	s.mark("bounty_fame", p.id)

# ---------------------------------------------------------------- coming, going, time
func joined(p: Dictionary) -> void:
	if hunts.has(p.id):
		var h: Dictionary = hunts[p.id]
		h.away = 0
		h.grace = maxf(h.grace, float(rules.head_start) * 0.5)
		for w in h.hunters.keys() + h.guards.keys(): # they may have found something else to do
			if part_in.has(w):
				h.hunters.erase(w)
				h.guards.erase(w)
		_changed(p.id)
		s.part("news").alert(p, {"id": "bounty:" + p.id, "title": "The bounty on you goes on", "icon": "skull", "color": RED, "text": "The clock waited while you were away. Nobody can touch you for the next %d seconds." % ceili(h.grace)})

func left(p: Dictionary) -> void:
	asked.erase(p.id)
	var r: Array = part_in.get(p.id, [])
	if not r.is_empty() and r[1] != "target": # their place is free for somebody else, they may come back to it
		hunts[r[0]].hunters.erase(p.id)
		hunts[r[0]].guards.erase(p.id)
		_changed(r[0])
	if not hunts.has(p.id): return
	hunts[p.id].away = now()
	s.mark("bounty", p.id)
	_index()
	for w in hunts[p.id].hunters.keys() + hunts[p.id].guards.keys():
		if not s.by_id.has(w): continue
		s.part("news").track(s.by_id[w], "bounty", {})
		s.tell(s.by_id[w], "%s left. The hunt goes on when they come back." % p.name, "#ffd27a")

## Doing nothing is no way out of a hunt: the target stays until it is over, and can be caught. The others make room.
func midway(p: Dictionary) -> Dictionary:
	var r: Array = part_in.get(p.id, [])
	if r.is_empty(): return {}
	if r[1] == "target": return {"stay": "There is a bounty on you, so you stay in the world until the hunt is over."}
	return {"text": "You are out of the hunt for %s, and somebody else can take your place." % hunts[r[0]].name}

## How fast the clock runs: not at all on the station, slower on the target's own land.
func pace(q: Dictionary) -> float:
	if safe(q): return 0.0
	if q.b >= 0 and s.nations.claimed(q.b, int(q.pos[0]), int(q.pos[2])) and s.nations.may_build(q, q.b, int(q.pos[0]), int(q.pos[2])): return float(rules.own_land_pace)
	return 1.0

func slow(dt: float) -> void:
	for id in hunts.keys():
		var h: Dictionary = hunts[id]
		if h.away > 0:
			if now() - h.away > 3600 * int(rules.away_hours): finish(id, "gone")
			continue
		var q: Dictionary = s.by_id[id]
		var v := pace(q)
		var before: float = h.left
		if v == 0.0:
			h.hid += dt
			if h.hid > 60.0 * float(rules.hide_minutes):
				finish(id, "hid")
				continue
		var grace: float = h.grace
		h.grace = maxf(0.0, grace - dt)
		h.left -= dt * v
		if h.left <= 0:
			finish(id, "survived")
			continue
		if int(before / 15.0) != int(h.left / 15.0): s.mark("bounty", id)
		var close: int = h.hunters.keys().filter(func(w): return s.by_id.has(w) and _near(s.by_id[w], q)).size()
		if v != h.get("pace", -1.0) or close != h.get("near", -1) or (grace > 0 and h.grace == 0):
			h.pace = v
			h.near = close
			_changed(id)
		seen[id] = seen.get(id, 0.0) - dt
		if seen[id] <= 0.0 and v > 0.0:
			seen[id] = float(rules.sighting_seconds)
			last[id] = _now(q)
			for w in h.hunters.keys() + h.guards.keys(): if s.by_id.has(w): _line(s.by_id[w], h, true)

func _near(a: Dictionary, q: Dictionary) -> bool:
	if a.b != q.b: return false
	var dx: float = a.pos[0] - q.pos[0]
	if q.b >= 0: dx = Space.wrap_dx(Data.planets[q.b], dx)
	return Vector3(dx, a.pos[1] - q.pos[1], a.pos[2] - q.pos[2]).length() < float(rules.close)

func _index() -> void:
	part_in.clear()
	for id in hunts:
		var h: Dictionary = hunts[id]
		if h.away > 0: continue
		part_in[id] = [id, "target"]
		for w in h.hunters: part_in[w] = [id, "hunter"]
		for w in h.guards: part_in[w] = [id, "guard"]

## Something about a hunt is different: everybody in it sees it in their list.
func _changed(id: String) -> void:
	s.mark("bounty", id)
	_index()
	for w in [id] + hunts[id].hunters.keys() + hunts[id].guards.keys(): if s.by_id.has(w): _line(s.by_id[w], hunts[id])

func _line(p: Dictionary, h: Dictionary, sighted := false) -> void:
	var me: String = part_in.get(p.id, ["", ""])[1]
	var v: float = h.get("pace", 1.0)
	var many := func(n: int, what: String) -> String: return "%d %s%s" % [n, what, "" if n == 1 else "s"]
	var d := {"title": {"target": "You are hunted", "hunter": "Hunt %s" % h.name, "guard": "Guard %s" % h.name}[me], "icon": "skull", "color": "#8dffb0" if me == "guard" else RED}
	var text := []
	if h.grace > 0: text.append("Head start")
	elif me == "target":
		text.append(many.call(h.hunters.size(), "hunter"))
		if h.get("near", 0) > 0: text.append("%s close by" % ("one" if h.near == 1 else str(h.near)))
	elif last.has(h.id): text.append("last seen %s" % where(last[h.id]))
	if h.grace > 0: d.seconds = h.grace
	elif v == 0.0: text.append("the clock stands still on the station")
	else: d.seconds = h.left / v
	if v == 0.5: text.append("slower on their land" if me != "target" else "slower on your land")
	d.text = ", ".join(text)
	if me != "target" and last.has(h.id): d.merge({"at": last[h.id], "mark": h.name + ", last seen"})
	s.part("news").track(p, "bounty", d)
	s.send(p, "bounty_me", {"me": me, "name": h.name, "near": h.get("near", 0), "grace": h.grace, "left": h.left, "secs": h.secs, "sighted": sighted})

func where(at: Array) -> String:
	if at[0] >= 0: return "on " + Data.planets[at[0]].name
	return "in space near " + Space.nearest([at[1], at[2], at[3]]).name

## One hunt on the board. Who paid is only in the server's own record.
func view(p: Dictionary, h: Dictionary) -> Dictionary:
	var r: Array = part_in.get(p.id, ["", ""])
	return {"id": h.id, "name": h.name, "prize": int(h.pot * rules.catcher), "left": h.left, "me": r[1] if r[0] == h.id else "", "hunters": h.hunters.size(), "guards": h.guards.size(), "most": int(rules.hunters),
		"no_hunt": barred(p, h, "hunter"), "no_guard": barred(p, h, "guard"), "drop": int(rules.drop)}
