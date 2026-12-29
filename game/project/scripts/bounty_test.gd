class_name BountyTest
extends RefCounted
## The rules of bounties, played through with a clock of our own: who may be hunted, who may hurt whom, and that nobody earns by playing together.

## As much of the server as the part uses.
class Stub extends RefCounted:
	var players := {}
	var by_id := {}
	var nations := Lands.new()
	var friends := Pals.new()
	var store := Things.new()
	var sent := [] ## [player id, kind, data]
	var said := []
	var pots := {}
	var clock := 0.0
	func today() -> int: return 100
	func quiet(p: Dictionary) -> float: return clock - p.get("awake", 0.0)
	func did(p: Dictionary, k: String, _i := "", _n := 1) -> void: said.append([p.id, k])
	func part(n: String) -> Variant: return BountyTest.part if n == "bounty" else self
	func alert(p: Dictionary, d: Dictionary) -> void: sent.append([p.id, "alert", d])
	func track(p: Dictionary, _i: String, d: Dictionary) -> void: sent.append([p.id, "track", d])
	func drop(_p: Dictionary, _i: String) -> void: pass
	func send(p: Dictionary, k: String, d: Variant = null) -> void: sent.append([p.id, k, d])
	func tell(p: Dictionary, t: String, _c := "") -> void: said.append([p.id, t])
	func announce(t: String, _c := "") -> void: said.append(["", t])
	func record(_k: String, _t: String) -> void: pass
	func mark(_k: String, _i: String) -> void: pass
	func ground(_b: int, _x: float, _z: float) -> float: return Space.SEA + 20.0
	func teleport(p: Dictionary, b: int, at: Array) -> void:
		p.b = b
		p.pos = at
	func purse(a: String) -> int: return 1 << 40 if a == "globe" else (pots.get(a, 0) if a.begins_with("pot:") else (by_id[a].credits if by_id.has(a) else -1))
	func pay(a: String, b: String, n: int, _why: String) -> bool:
		if n <= 0 or purse(a) < n: return false
		if b != "globe" and purse(b) < 0: b = "pot:owed:" + b
		if by_id.has(a): by_id[a].credits -= n
		elif a != "globe": pots[a] -= n
		if by_id.has(b): by_id[b].credits += n
		elif b != "globe": pots[b] = pots.get(b, 0) + n
		return true
	func count(id: String, k: String) -> int: return sent.filter(func(m): return m[0] == id and m[1] == k).size()
	func last(id: String, k: String) -> Dictionary:
		for i in range(sent.size() - 1, -1, -1): if sent[i][0] == id and sent[i][1] == k: return sent[i][2]
		return {}
class Lands extends RefCounted:
	var all := {"n1": {"members": {"tar": {}, "h6": {}}}}
	var own := ""
	func claimed(_b: int, _x: int, _z: int) -> bool: return own != ""
	func may_build(p: Dictionary, _b: int, _x: int, _z: int) -> bool: return p.id == own
class Pals extends RefCounted:
	var pairs := []
	func ok(a: String, b: String) -> bool: return [a, b] in pairs or [b, a] in pairs
class Things extends RefCounted:
	func things(_k: String) -> Dictionary: return {}

static var s: Stub
static var part: ServerPart

static func _world() -> void:
	s = Stub.new()
	part = load("res://scripts/server/part_bounty.gd").new()
	part.s = s
	part.name = "bounty"
	part.start()
	for n in ["pay", "tar", "h1", "h2", "h3", "h4", "h5", "h6", "pal", "new"]: _add(n)
	s.friends.pairs = [["tar", "pal"]]
	s.by_id.new.played = 60.0
	for n in ["tar", "h6"]: s.by_id[n].nation = "n1"
	_at_board("pay")

static func _add(n: String) -> void:
	var p := {"id": n, "name": n, "peer": s.players.size() + 1, "ready": true, "started": true, "tut": -1, "played": 99999.0, "mode": "survival", "nation": "", "b": 0, "pos": [5000.0, 90.0, 9000.0], "yaw": 0.0, "veh": "", "credits": 20000, "more": {}, "dirty": false}
	s.players[p.peer] = p
	s.by_id[n] = p
	part.joined(p)

static func _at_board(n: String) -> void:
	s.by_id[n].b = Station.body()
	s.by_id[n].pos = Station.data().black.boards[0].slice(0, 3)

## Time goes by, everybody keeps moving.
static func _wait(sec: float, still := []) -> void:
	for i in int(sec * 2):
		part.late += 0.5
		s.clock += 0.5
		for p in s.players.values(): if p.id not in still: p.awake = s.clock
		part.slow(0.5)

## Where the others are, as the game of one player hears it.
static func _told(n: String) -> Array:
	var f := Friends.new(s)
	for q in s.friends.pairs: f.all[Friends.key(q[0], q[1])] = {"a": q[0], "b": q[1], "ok": true}
	for p in s.players.values(): p.erase("mates")
	var kept: Array = s.sent
	s.sent = []
	f.tell_places()
	var out: Array = s.sent.filter(func(m): return m[0] == n and m[1] == "mates")
	s.sent = kept
	return out[0][2] if out else []
static func _live(n: String) -> Array: return [_p(n).peer, _p(n).b] + _p(n).pos

static func _p(n: String) -> Dictionary: return s.by_id[n]
static func _money() -> int: return s.by_id.values().reduce(func(a, p): return a + p.credits, 0)

static func run(ok: Callable) -> void:
	_world()
	# placing
	var all := _money()
	part.place(_p("h1"), "tar", 1000, 10)
	ok.call("only at the board", part.hunts.is_empty())
	part.place(_p("pay"), "new", 1000, 10)
	part.place(_p("pay"), "pay", 1000, 10)
	part.place(_p("pay"), "tar", 5, 10)
	part.place(_p("pay"), "tar", 1000, 60)
	ok.call("not on new players, oneself, for small money or for an hour", part.hunts.is_empty() and _money() == all)
	_wait(200, ["tar"])
	part.place(_p("pay"), "tar", 1000, 10)
	ok.call("not on somebody who does nothing", part.hunts.is_empty())
	ok.call("without a bounty only friends and the own nation are told where somebody is", _told("pal") == [_live("tar")] and _told("h6") == [_live("tar")] and _told("h1").is_empty() and _told("tar").size() == 2, str(s.sent))
	_wait(2)
	_p("pay").credits = 1100
	part.place(_p("pay"), "tar", 1000, 20)
	ok.call("not without the money", part.hunts.is_empty() and _p("pay").credits == 1100)
	_p("pay").credits = 20000
	part.place(_p("pay"), "tar", 1000, 15)
	ok.call("a bounty is placed and paid", part.hunts.has("tar") and _p("pay").credits == 20000 - 1150)
	ok.call("everybody hears of it, the target knows it is them", s.last("h3", "alert").answers == ["Hunt", "Guard", "Ignore"] and s.last("pal", "alert").answers == ["Guard", "Ignore"] and "on you" in s.last("tar", "alert").title and s.last("tar", "track").title == "You are hunted" and s.said.any(func(t): return t[0] == "" and "bounty" in t[1]))
	_p("tar").pos = [5300.0, 90.0, 9000.0]
	var old := [_p("tar").peer, 0, 5000.0, 90.0, 9000.0, 1]
	ok.call("a bounty shows everybody the last known place, friends and nation too, and nobody the real one", ["pal", "h6", "h1", "pay"].all(func(n): return _told(n) == [old]), str([_told("pal"), _told("h1")]))
	ok.call("who is hunted still sees their friends, and no mark of their own", _told("tar") == [_live("pal"), _live("h6")] or _told("tar") == [_live("h6"), _live("pal")], str(_told("tar")))
	_p("tar").pos = [5000.0, 90.0, 9000.0]
	ok.call("nobody is told who paid", not s.sent.any(func(m): return m[0] != "pay" and "pay" in str(m[2]).replace("pays", "").replace("payer", "")))
	part.place(_p("pay"), "h1", 1000, 10)
	ok.call("one bounty at a time", part.hunts.size() == 1)
	# joining
	part.answered(_p("h1"), "bounty:tar", 0)
	part.answered(_p("h2"), "bounty:tar", 2)
	ok.call("the first key hunts, the last ignores", part.hunts.tar.hunters.keys() == ["h1"])
	for n in ["h1", "h2", "h3", "h4", "h5", "h6", "pal", "pay"]: part.join(_p(n), "tar", "hunter")
	ok.call("five hunters, no friends, not who paid", part.hunts.tar.hunters.keys() == ["h1", "h2", "h3", "h4", "h5"])
	part.join(_p("pal"), "tar", "guard")
	ok.call("a friend may guard", part.hunts.tar.guards.has("pal"))
	# who may hurt whom
	ok.call("no fight in the first minute", part.versus(_p("h1"), _p("tar")) == -1)
	part.felled(_p("tar"), {"player": "h1"}, "")
	ok.call("nothing can be collected in the first minute", part.hunts.has("tar"))
	_wait(62)
	var v := func(a: String, b: String) -> int: return part.versus(_p(a), _p(b))
	ok.call("hunter and target may fight, hunter and guard too", v.call("h1", "tar") == 1 and v.call("tar", "h1") == 1 and v.call("h1", "pal") == 1 and v.call("pal", "h2") == 1)
	ok.call("guards can't hurt the target", v.call("pal", "tar") == -1 and v.call("tar", "pal") == -1)
	ok.call("nobody else is touched by it", v.call("h6", "tar") == 0 and v.call("h1", "h2") == 0 and v.call("pay", "tar") == 0 and v.call("h1", "h6") == 0)
	ok.call("hunters are shown where", s.last("h1", "track").get("at", []) == [0, 5000.0, 90.0, 9000.0] and s.count("h6", "track") == 0 and s.count("pay", "track") == 0 and not s.last("tar", "track").has("at"))
	while part.seen.tar < 29.0: _wait(0.5) # just marked
	s.sent.clear()
	_p("tar").pos = [5200.0, 90.0, 9100.0]
	_wait(28)
	ok.call("friends and guards don't see them move in between either", _told("pal")[0].slice(1) == [0, 5000.0, 90.0, 9000.0, 1] and s.last("pal", "track").get("at", [0, 5000.0, 90.0, 9000.0]) == [0, 5000.0, 90.0, 9000.0])
	var hidden: bool = s.last("h1", "track").get("at", [0, 5000.0, 90.0, 9000.0]) == [0, 5000.0, 90.0, 9000.0] # not in between
	_wait(3)
	var before: Array = s.last("h1", "track").get("at", [])
	ok.call("then everybody has the new place", _told("pal")[0].slice(1) == [0, 5200.0, 90.0, 9100.0, 1] and _told("h6") == _told("pal") and s.last("pal", "track").get("at", []) == before and "last seen" in s.last("pal", "track").text, str(s.last("pal", "track")))
	_wait(60)
	ok.call("every 30 seconds the mark moves to where the target is", hidden and before == [0, 5200.0, 90.0, 9100.0] and s.sent.filter(func(m): return m[0] == "h1" and m[1] == "bounty_me" and m[2].sighted).size() == 3, str([hidden, before]))
	_p("tar").pos = [5000.0, 90.0, 9000.0]
	# the clock
	var left: float = part.hunts.tar.left
	_p("tar").b = Station.body()
	_wait(30)
	ok.call("on the station the clock stands still and nobody fights", part.hunts.tar.left == left and v.call("h1", "tar") == -1)
	_p("tar").b = 0
	s.nations.own = "tar"
	_wait(30)
	ok.call("on their own land it runs half as fast", absf(left - part.hunts.tar.left - 15.0) < 0.6, str(left - part.hunts.tar.left))
	s.nations.own = ""
	# falling
	part.felled(_p("tar"), {}, "fall")
	part.felled(_p("tar"), {"player": "h6"}, "")
	ok.call("an accident or a stranger ends nothing", part.hunts.has("tar"))
	part.felled(_p("h2"), {"player": "tar"}, "")
	part.join(_p("h2"), "tar", "hunter")
	ok.call("a hunter who goes down is out for good", not part.hunts.tar.hunters.has("h2") and v.call("h2", "tar") == 0)
	# leaving the game
	var tar := _p("tar")
	left = part.hunts.tar.left
	part.left(tar)
	s.by_id.erase("tar")
	s.players.erase(tar.peer)
	_wait(60)
	ok.call("while the target is away the clock waits and nobody fights", part.hunts.tar.left == left and part.versus(_p("h1"), tar) == 0)
	s.by_id["tar"] = tar
	s.players[tar.peer] = tar
	part.joined(tar)
	ok.call("it goes on when they are back, with time to look around", part.hunts.tar.away == 0 and v.call("h1", "tar") == -1 and part.hunts.tar.hunters.has("h1"))
	_wait(32)
	var c := _p("h1").credits as int
	part.felled(_p("tar"), {"player": "h1"}, "")
	ok.call("who fells the target gets four fifths", _p("h1").credits == c + 800 and part.hunts.is_empty() and s.last("h1", "bounty_end").won == 800 and s.last("h1", "track").is_empty() and s.pots["pot:bounty:tar"] == 0)
	ok.call("afterwards they can't hurt each other", v.call("h1", "tar") == 0)
	ok.call("and friends see where they are again, strangers nothing", _told("pal") == [_live("tar")] and _told("h1").is_empty())
	ok.call("money only became less", _money() == all - 350 - 18900 + 18900, "%d" % (all - _money()))
	# protection
	part.place(_p("pay"), "tar", 1000, 10)
	ok.call("nobody is hunted again within the hour", part.hunts.is_empty())
	_wait(3601)
	part.place(_p("pay"), "tar", 1000, 10)
	ok.call("the same payer can't pick the same person again that day", part.hunts.is_empty())
	_at_board("h6")
	part.place(_p("h6"), "tar", 10000, 20)
	ok.call("somebody else can, after the hour", part.hunts.has("tar"))
	part.join(_p("h1"), "tar", "hunter")
	part.join(_p("pal"), "tar", "guard")
	c = _p("tar").credits
	_wait(1205)
	ok.call("a survivor gets half, the guard a tenth", part.hunts.is_empty() and _p("tar").credits == c + 5000 and s.last("pal", "bounty_end").won == 1000)
	# hiding, and being paid while away
	_wait(3601)
	_at_board("h5")
	part.place(_p("h5"), "tar", 1000, 10)
	ok.call("a third time on the same day", part.hunts.has("tar"))
	_p("tar").b = Station.body()
	var h5 := _p("h5")
	c = h5.credits
	part.left(h5)
	s.by_id.erase("h5")
	s.players.erase(h5.peer)
	_wait(60 * 45 + 5)
	ok.call("hiding on the station for long calls it off, half goes back", part.hunts.is_empty() and s.pots.get("pot:owed:h5", 0) == 500)
	s.by_id["h5"] = h5
	s.players[h5.peer] = h5
	_p("tar").b = 0
	_wait(3601)
	_at_board("h4")
	part.place(_p("h4"), "tar", 1000, 10)
	ok.call("not a fourth time", part.hunts.is_empty())
	# the drop ship
	part.place(_p("h4"), "h3", 1000, 10)
	part.join(_p("h1"), "h3", "hunter")
	_at_board("h1")
	_p("h3").pos = [6000.0, 90.0, 9000.0] # walked on since they were last seen
	part.drop(_p("h1"))
	var d := Vector2(_p("h1").pos[0] - 5000.0, _p("h1").pos[2] - 9000.0).length()
	ok.call("the drop ship sets a hunter down some way off", _p("h1").b == 0 and d > 330 and d < 470, "%d blocks" % d)
	# asleep: no way out, and nothing to earn
	ok.call("who is hunted is not let go for doing nothing, who hunts or guards is", part.midway(_p("h3")).has("stay") and part.midway(_p("h1")).keys() == ["text"] and part.midway(_p("h6")).is_empty())
	part.join(_p("pal"), "h3", "guard")
	c = _p("h3").credits
	var pal: int = _p("pal").credits
	_wait(605, ["h3", "pal"])
	ok.call("nobody is paid for sleeping through a hunt", part.hunts.is_empty() and _p("h3").credits == c and _p("pal").credits == pal and s.pots["pot:bounty:h3"] == 0)
	# whoever plays together loses
	for pot in part.rules.pots: ok.call("all together get less than %d back" % pot, pot * maxf(part.rules.catcher, part.rules.survivor + part.rules.guard) < pot)
	part = null
	s = null
