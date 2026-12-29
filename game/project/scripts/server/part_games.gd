extends ServerPart
## Group games: who plays what with whom. Lobbies, waiting for everybody, bots, bets, watching, leaving, coming back,
## results, and above all that nobody loses anything by playing. The games themselves: round.gd and round_<id>.gd.
##
## Belongings: lend() writes down what a player has and where they are (mine(p).kept), and gives them things for the
## game. Both are saved in the same moment, so whatever happens (they leave, the connection breaks, the server stops)
## home() or loaded() puts everything back. While something is lent, only what the game allows() gets through.
## Bets lie in a pot of their own for each player, "pot:game:<round>:<player>", and go back if the server stops.

const MOST := 24 ## games at the same time
const FREE := ["game", "slot", "close", "news_answer", "friend"] ## what somebody with lent things may always ask for

var rounds := {} ## id -> Round
var where := {} ## player id -> id of the round they play in or watch
var lost := {} ## player id -> time (ms) until which their place is kept
var looking := {} ## peer -> true: has the games screen open
var stale := true ## the list of games changed
var next := 1
var tables: GameSeats ## games at a table in the world

func start() -> void:
	tables = GameSeats.new(self)
	for id in s.part("bank").pots.keys(): # the server stopped in the middle of a game
		if id.begins_with("game:"): s.pay("pot:" + id, id.get_slice(":", 2), s.purse("pot:" + id), "game was stopped")
	for id in s.ships.keys(): # vehicles of races
		if id.begins_with("game:"):
			s.ships.erase(id)
			s.mark("ship", id)

	for d in Games.doors(): # where one goes to play
		var sea: bool = d.get("sea", false)
		var o := {"id": "game:" + d.id, "kind": "game:" + d.game + (":sea" if sea else ""), "from": name, "b": d.b, "x": float(d.at[0]), "z": float(d.at[2]), "yaw": float(d.yaw), "name": d.name, "hint": "Play " + d.name, "see": 200.0, "reach": 4.6 if sea else 3.8, "solid": 1.0, "sign": [40.4, 3.2, 2.1]}
		if sea: o.float = true
		if float(d.at[1]) > 0: o.y = float(d.at[1])
		s.part("spots").add(o)

func fresh() -> Dictionary: return {} ## kept: what they had, day and earned: rewards of today, best: records
func acts() -> Dictionary: return {"game": 1}

# ------------------------------------------------------------------ asking
func round_of(p: Dictionary) -> Round: return rounds.get(where.get(p.get("id", ""), ""))
## Is this player inside a game right now, with lent things? Then nobody may move them, trade with them or fight them.
func inside(p: Dictionary) -> bool: return p.get("lent", "") != ""

# ------------------------------------------------------------------ one has to go there
func spot(p: Dictionary, o: Dictionary) -> void: s.send(p, "games", {"k": "door", "id": o.id.trim_prefix("game:")})

## The stand of this game that a player is at, {} when there is none. Races ask for one certain stand.
func door(p: Dictionary, kind: String, id := "") -> Dictionary:
	for d in Games.doors():
		if d.game != kind or d.b != p.b or id != "" and d.id != id: continue
		var y: float = s.part("spots").things.get("game:" + d.id, {}).get("y", p.pos[1])
		if Vector3(Space.wrap_dx(Data.planets[p.b], d.at[0] - p.pos[0]), y - p.pos[1], d.at[2] - p.pos[2]).length() < 14.0: return d
	return {}
## Is this player where the round is played? Whoever is in it already may do as they like.
func there(p: Dictionary, r: Round) -> bool:
	if Games.anywhere or round_of(p) == r: return true
	if r.game.where == "table": return p.b == r.at.get("b", -9) and Vector2(Space.wrap_dx(Data.planets[p.b], p.pos[0] - r.at.x), p.pos[2] - r.at.z).length() < GameSeats.JOIN + 1.0
	return not door(p, r.game.id, r.door.get("id", "")).is_empty()
## Shows a player where a round is played.
func way(p: Dictionary, r: Round) -> void:
	var d: Dictionary = r.door
	if r.game.where == "table": d = {"b": r.at.b, "at": [r.at.x, r.at.y, r.at.z], "where": Data.planets[r.at.b].name}
	elif d.is_empty(): for q in Games.doors(): if q.game == r.game.id: d = q
	if not d.is_empty(): s.send(p, "games", {"k": "way", "to": {"game": r.game.id, "b": d.b, "at": d.at, "id": d.get("id", ""), "name": title(r), "where": d.where}})
func title(r: Round) -> String: return r.title() if r.title() != "" else str(r.game.name)

func act(p: Dictionary, _kind: String, a: Array) -> void:
	var r := round_of(p)
	match str(a[0]):
		"look":
			if a.size() > 1 and a[1]:
				looking[p.peer] = true
				s.send(p, "games", {"k": "list", "rounds": list(), "best": mine(p).get("best", {})})
			else: looking.erase(p.peer)
		"open": if a.size() > 1:
			var d := door(p, str(a[1]))
			if d.is_empty() and not Games.anywhere: return s.tell(p, "Games are played at their own places. The page Games of the menu shows the way.", "#ffd27a")
			var made := open(p, str(a[1]), {}, true)
			if made == null: return
			made.door = d
			made.options.merge(d.get("options", {}), true)
			made.changed = true
			_invite(p, made)
		"join", "watch": if a.size() > 1:
			var to: Round = rounds.get(str(a[1]))
			if to and not there(p, to): return way(p, to)
			if a[0] == "join": join(p, to)
			else: watch(p, to)
		"leave": leave(p)
		"sit": if a.size() > 1 and rounds.has(str(a[1])): # somebody stands beside the table
			var t: Round = rounds[str(a[1])]
			if p.b == t.at.get("b", -9) and Vector2(Space.wrap_dx(Data.planets[p.b], p.pos[0] - t.at.x), p.pos[2] - t.at.z).length() < GameSeats.JOIN + 1.0: tables.use(p, t.at)
		"emote": if a.size() > 1 and a[1] is int: tables.emote(p, a[1])
		"do":
			if r and r.phase == Games.PLAY and a.size() > 1:
				var q := r.seat(p.id)
				if not q.is_empty() and q.state != "away": r.act(q, str(a[1]), a.slice(2))
		_: if r and r.phase == Games.LOBBY: _lobby(p, r, a)

func _lobby(p: Dictionary, r: Round, a: Array) -> void:
	var me := r.seat(p.id)
	if me.is_empty(): return
	if a[0] == "ready":
		me.ready = not me.ready
		r.changed = true
		return
	if r.host != p.id: return
	match str(a[0]):
		"bot": r.add_bot()
		"drop": # one of the bots, or a player
			if a.size() > 1: for q in r.seats: if q.id == str(a[1]) and q.id != p.id:
				if q.bot: r.seats.erase(q)
				elif s.by_id.has(q.id): leave(s.by_id[q.id], "%s took you off the list." % p.name)
				r.changed = true
				return
		"option":
			if a.size() > 2 and str(a[1]) not in r.fixed() and not r.door.get("options", {}).has(str(a[1])) and Games.may(r.game, str(a[1]), a[2]):
				r.options[str(a[1])] = a[2]
				if "stake" in r.fixed(): r.stake = 0
				_unready(r)
		"stake":
			if a.size() > 1 and "stake" not in r.fixed() and (a[1] is int or a[1] is float) and r.game.get("stakes", [0]).any(func(n): return int(n) == int(a[1])):
				r.stake = int(a[1])
				_unready(r)
		"start": begin(r, p)

func _unready(r: Round) -> void: # nobody plays for something they haven't seen
	for q in r.seats: if not q.bot and q.id != r.host: q.ready = false
	r.changed = true

# ------------------------------------------------------------------ gathering
## Opens a game for others to join. at: {b, x, y, z} of a table, or {}. Returns null when it can't be.
func open(p: Dictionary, kind: String, at := {}, quiet := false) -> Round:
	var g := Games.info(kind)
	if g.is_empty() or rounds.size() >= MOST: return null
	if p.tut >= 0:
		s.tell(p, "Finish the tutorial first, then games are open to you.", "#ffd27a")
		return null
	if round_of(p):
		if round_of(p).phase != Games.LOBBY and not round_of(p).seat(p.id).is_empty(): return null
		leave(p)
	if g.where == "table":
		if trouble(p) != "":
			s.tell(p, trouble(p), "#ffd27a")
			return null
		if at.is_empty(): at = tables.place(p)
		if at.is_empty() or tables.chairs(at).size() < 2:
			s.tell(p, "There is no room to sit around a table here. Find some level ground.", "#ffd27a")
			return null
	var r: Round = load("res://scripts/server/round_%s.gd" % kind).new()
	r.hub = self
	r.s = s
	r.id = "%d-%d" % [int(Time.get_unix_time_from_system()) % 1000000, next]
	next += 1
	r.game = g
	r.options = Games.usual(g)
	r.at = at
	if at: r.chairs = tables.chairs(at)
	r.host = p.id
	r.rng.randomize()
	rounds[r.id] = r
	join(p, r)
	if not quiet: _invite(p, r)
	return r

## Brings these players together in a game and starts it at once: they asked for it. null when one of them can't come.
func arrange(list: Array, kind: String, options: Dictionary) -> Round:
	for p in list: if round_of(p) != null or trouble(p) != "": return null
	var r := open(list[0], kind, {}, true)
	if r == null: return null
	r.options.merge(options, true)
	for p in list.slice(1): join(p, r)
	for q in r.seats: q.ready = true
	begin(r, list[0])
	if r.phase != Games.LOBBY: return r
	for p in list: leave(p)
	return null

func _invite(p: Dictionary, r: Round) -> void:
	if Time.get_ticks_msec() - int(p.get("invited", -60000)) < 45000: return
	p.invited = Time.get_ticks_msec()
	for q in s.players.values():
		if q.ready and q.started and q != p and q.tut < 0 and not where.has(q.id) and q.veh == "":
			s.part("news").alert(q, {"id": "game:" + r.id, "title": r.game.name, "text": "%s wants to play. %s" % [p.name, r.game.text] if there(q, r) else "%s is waiting for players. %s." % [p.name, _where(r)], "color": r.game.color, "icon": r.game.get("icon", ""), "seconds": 20, "answers": ["Join" if there(q, r) else "Show me the way", "Not now"], "from": "games"})

func _where(r: Round) -> String:
	if r.door.has("where"): return r.door.where
	return "At a table on " + ("Meridian Station" if r.at.b == Station.body() else Data.planets[r.at.b].name) if r.at else r.game.text.trim_suffix(".")

func answered(p: Dictionary, id: String, n: int) -> void:
	if n != 0 or not id.begins_with("game:"): return
	var r: Round = rounds.get(id.substr(5))
	if r and not there(p, r): way(p, r)
	else: join(p, r, true)

func join(p: Dictionary, r: Round, show_it := false) -> void:
	if r == null:
		s.tell(p, "That game is over.", "#ffd27a")
		return
	if p.tut >= 0 or not p.started: return
	if round_of(p) != r and tied(p) != "":
		s.tell(p, tied(p), "#ffd27a")
		return
	var was := r.seat(p.id)
	if round_of(p) == r and not was.is_empty(): return
	var late: bool = r.phase == Games.PLAY and was.is_empty() and r.stake == 0 and r.seats.size() < r.most() and trouble(p) == "" and r.takes(p)
	if r.phase != Games.LOBBY and was.is_empty() and not late:
		if r.game.where == "table": s.tell(p, "They are playing already. You can watch at the table and join the next game.", "#ffd27a")
		watch(p, r)
		return
	if r.game.where == "table" and trouble(p) != "":
		s.tell(p, trouble(p), "#ffd27a")
		return
	if r.seats.size() >= r.most():
		for q in r.seats: if q.bot: # a real player goes first
			r.seats.erase(q)
			break
	if r.seats.size() >= r.most():
		s.tell(p, "%s is full." % r.game.name, "#ffd27a")
		return
	leave(p)
	where[p.id] = r.id
	r.watchers.erase(p.id)
	r.seats.append({"id": p.id, "name": p.name, "bot": false, "ready": r.host == p.id, "state": "in"})
	if r.game.where == "table":
		tables.seat(r, r.seats[-1])
		tables.sit(r, p)
	r.changed = true
	stale = true
	if late:
		r.back(r.seats[-1])
		_push(r, p)
		r.show(p)
	if show_it: s.send(p, "games", {"k": "show"})

func watch(p: Dictionary, r: Round) -> void:
	if r == null or not r.game.get("watch", false) or round_of(p) == r or p.tut >= 0: return
	if tied(p) != "":
		s.tell(p, tied(p), "#ffd27a")
		return
	if r.phase == Games.PLAY and r.game.get("where", "") == "stage" and trouble(p) != "":
		s.tell(p, trouble(p), "#ffd27a")
		return
	leave(p)
	where[p.id] = r.id
	r.watchers[p.id] = true
	r.changed = true
	stale = true
	if r.phase in [Games.COUNT, Games.PLAY]:
		r.watch(p)
		_push(r, p)
		r.show(p)

## Out of whatever game they are in. Everything they had comes back.
func leave(p: Dictionary, why := "") -> void:
	var r := round_of(p)
	where.erase(p.id)
	lost.erase(p.id)
	home(p)
	if r == null: return
	r.watchers.erase(p.id)
	var q := r.seat(p.id)
	if not q.is_empty():
		if r.phase in [Games.LOBBY, Games.RESULTS]: r.seats.erase(q)
		else: r.out(q)
	s.send(p, "games", {"k": "out", "why": why})
	_host(r)
	r.changed = true
	stale = true

func _host(r: Round) -> void:
	var real := r.people().filter(func(q): return q.state == "in" and s.by_id.has(q.id))
	if real.any(func(q): return q.id == r.host): return
	r.host = real[0].id if real else ""
	r.called = false # that was the wish of somebody else
	if real: real[0].ready = true

## Why this player can't be taken into a game now, "" when they can.
func trouble(p: Dictionary) -> String:
	if p.veh != "": return "Get out of your vehicle first."
	if p.b < 0: return "Land first."
	if inside(p): return ""
	for q in s.parts:
		var no: String = q.tied(p) if q != self else ""
		if no != "": return no
	return ""

func begin(r: Round, by: Dictionary) -> void:
	if r.wait() != "":
		s.tell(by, r.wait(), "#ffd27a")
		r.soon = s.time + 40.0
		return
	r.soon = 0.0
	for q in r.people():
		var p := r.who(q)
		if p.is_empty(): continue
		if not q.ready and q.id != r.host:
			if not r.called:
				for o in r.people(): if not o.ready and o.id != r.host: s.tell(r.who(o), "%s wants to start %s and waits for you to be ready." % [by.name, title(r)], "#ffd27a")
				s.tell(by, "%s is not ready yet. It starts as soon as everybody is." % q.name, "#ffd27a")
			r.called = true
			r.changed = true
			return
		if r.game.get("where", "") != "table" and trouble(p) != "":
			s.tell(by, "%s can't start yet: %s" % [q.name, trouble(p)] if p != by else trouble(p), "#ffd27a")
			if p != by: s.tell(p, "%s is waiting for you. %s" % [r.game.name, trouble(p)], "#ffd27a")
			return
		if r.stake > 0 and p.credits < r.stake:
			s.tell(by, "%s doesn't have %s." % [q.name, Kit.money(r.stake)], "#ffd27a")
			return
	while r.seats.size() < mini(r.most(), int(r.game.get("fill", r.game.min))) and r.game.get("bots", true) and r.add_bot(): pass
	if r.seats.size() < int(r.game.min):
		s.tell(by, "%s needs at least %d players." % [r.game.name, int(r.game.min)], "#ffd27a")
		return
	if r.game.where == "table": r.seats.sort_custom(func(a, b): return a.chair < b.chair) # the turn goes round the table
	r.pot = 0
	r.called = false
	for q in r.people(): if r.stake > 0 and s.pay(q.id, "pot:game:%s:%s" % [r.id, q.id], r.stake, "bet on " + r.game.id): r.pot += r.stake
	r.results = []
	r.phase = Games.COUNT
	r.until = s.time + Games.COUNTDOWN / Games.haste
	r.changed = true
	stale = true
	for p in r.here(): _push(r, p) # first what they play, then what they see: who was brought together (arrange) knows nothing of it yet
	r.ready_up()
	for p in r.here(): r.show(p)

# ------------------------------------------------------------------ lending
func lend(p: Dictionary, r: Round, kit: Dictionary) -> void:
	var m := mine(p)
	s.look_into(p, "")
	if not m.has("kept"): m.kept = {"inv": p.inv.duplicate(true), "hp": p.hp, "food": p.food, "air": p.air, "mode": p.mode, "b": p.b, "pos": p.pos.duplicate(), "yaw": p.yaw, "slot": p.slot}
	p.lent = r.id
	var bag := []
	bag.resize(Game.EQUIP)
	for e in kit.get("inv", []): Game.add_to(bag, e[0], int(e[1]), 0, Game.INV)
	for i in kit.get("worn", {}): bag[int(i)] = [kit.worn[i], 1, int(Data.item(kit.worn[i]).get("durability", 0))]
	p.inv = bag
	var arms: Dictionary = s.part("combat").lend(p, bag)
	if not m.kept.has("arms"): m.kept.arms = arms
	p.hp = 20.0
	p.food = 20.0
	p.air = 1.0
	_mode(p, "creative" if kit.get("creative", false) else "survival", kit.get("fly", false))
	unseen(p, kit.get("unseen", false))
	if kit.has("pos"): move(p, int(kit.b), kit.pos, float(kit.get("yaw", 0.0)))
	s.recard(p)

func _mode(p: Dictionary, mode: String, fly: bool) -> void:
	p.mode = mode
	p.fly = fly
	p.inv_dirty = true
	p.dirty = true
	p.stat_dirty = false
	s.send(p, "stats", {"hp": p.hp, "food": p.food, "air": p.air, "credits": p.credits, "mode": p.mode}) # before "fly", which it would undo
	s.send(p, "games", {"k": "fly", "may": fly or mode == "creative", "on": fly and mode != "creative"})

func move(p: Dictionary, b: int, pos: Array, yaw := 0.0) -> void:
	p.yaw = yaw
	s.teleport(p, b, pos)
	s.send(p, "games", {"k": "turn", "yaw": yaw})

func unseen(p: Dictionary, on: bool) -> void:
	if on: s.unseen[p.peer] = true
	else: s.unseen.erase(p.peer)

## Gives back what a player had. `quiet`: they are not here to be told, only to be saved.
func home(p: Dictionary, quiet := false) -> void:
	var m := mine(p)
	p.erase("lent")
	s.unseen.erase(p.peer)
	if not m.has("kept"): return
	var k: Dictionary = m.kept
	m.erase("kept")
	if p.veh.begins_with("game:"): p.veh = ""
	p.inv = k.inv
	if k.has("arms"): s.part("combat").give_back(p, k.arms)
	p.inv.resize(Game.EQUIP)
	p.hp = maxf(1.0, k.hp)
	p.food = k.food
	p.air = k.get("air", 1.0)
	p.slot = k.get("slot", 0)
	p.mode = k.mode
	p.b = k.b
	p.pos = k.pos
	p.yaw = k.yaw
	p.dirty = true
	if quiet: return
	_mode(p, k.mode, k.mode == "creative")
	if Data.planets[p.b].kind == "station": s.station.check_player(p)
	elif s._stuck(s.world(p.b), p): p.pos[1] = s.ground(p.b, p.pos[0], p.pos[2]) # somebody built there meanwhile
	move(p, p.b, p.pos, p.yaw)
	s.recard(p)

func loaded(p: Dictionary) -> void: home(p, true) # the server stopped while they were in a game

func use(p: Dictionary, x: int, y: int, z: int, id: int) -> bool:
	if Data.blocks[id].get("use", "") != "games": return false
	tables.use(p, tables.table_of(p.b, x, y, z, id))
	return true

func stops(p: Dictionary, kind: String, a: Array) -> bool:
	if kind == "break" and not rounds.is_empty() and p.b >= 0 and a.size() > 2: # nobody takes the table away while people play
		var id: int = s.world(p.b).get_block(int(a[0]), int(a[1]), int(a[2]))
		if id > 0 and Data.blocks[id].get("use", "") == "games" and tables.round_at(tables.table_of(p.b, int(a[0]), int(a[1]), int(a[2]), id)):
			s.undo(p, int(a[0]), int(a[1]), int(a[2]))
			s.tell(p, "People are playing here.", "#ffd27a")
			return true
	if kind == "board" and a.size() and str(a[0]).begins_with("game:"): return true # lent to somebody who races
	if not inside(p) or kind in FREE: return false
	var r := round_of(p)
	if r and r.allows(p, kind, a): return false
	if kind in ["break", "place", "apply"] and a.size() > 2 and p.b >= 0: s.undo(p, int(a[0]), int(a[1]), int(a[2]))
	return true

## The next three are asked by the fighting (part_combat.gd). Inside a game only its own rules count.
func has_say(p: Dictionary) -> bool: return inside(p)
func versus(p: Dictionary, q: Dictionary) -> int:
	if not inside(p) and not inside(q): return 0
	var r := round_of(p)
	return 2 if r and r == round_of(q) and inside(p) and inside(q) and r.phase == Games.PLAY and r.versus(p, q) else -2

func soften(p: Dictionary, n: float, why: String, by: Dictionary) -> float:
	if not inside(p): return n
	var r := round_of(p)
	return r.soften(p, n, why, by) if r and r.phase == Games.PLAY else 0.0

## Told by the fighting: what somebody did in a fight.
func clashed(p: Dictionary, how: String, o: Dictionary) -> void:
	if not inside(p): return
	var r := round_of(p)
	if r and r.phase == Games.PLAY: r.clashed(p, how, o)

func downed(p: Dictionary, by: Dictionary, why: String) -> bool:
	if not inside(p): return false
	p.hp = 20.0
	p.stat_dirty = true
	var r := round_of(p)
	if r: r.downed(p, by, why)
	return true

## Somebody who fell asleep holds up the others: they are out like anybody who leaves, and their bet is gone.
func midway(p: Dictionary) -> Dictionary:
	var r := round_of(p)
	if r == null or r.phase not in [Games.COUNT, Games.PLAY]: return {}
	if r.seat(p.id).get("state", "out") == "out": return {"slow": true} # they watch
	return {"text": ("Your place in %s is kept for %d seconds, then you are out" % [r.game.name, int(Games.AWAY)] if r.game.get("late", false) else "You are out of %s" % r.game.name) + (", and your bet stays in the pot." if r.stake > 0 else ".")}

func tied(p: Dictionary) -> String:
	var r := round_of(p)
	return "Leave the game first." if inside(p) or (r and r.phase in [Games.COUNT, Games.PLAY] and not r.seat(p.id).is_empty()) else ""

# ------------------------------------------------------------------ leaving the server and coming back
func left(p: Dictionary) -> void:
	looking.erase(p.peer)
	home(p, true)
	var r := round_of(p)
	if r == null: return
	var q := r.seat(p.id)
	if q.is_empty() or r.phase in [Games.LOBBY, Games.RESULTS]:
		where.erase(p.id)
		r.watchers.erase(p.id)
		r.seats.erase(q)
	elif q.state == "in" and r.game.get("late", false):
		q.state = "away"
		lost[p.id] = Time.get_ticks_msec() + int(Games.AWAY * 1000)
		r.gone(q)
	else:
		where.erase(p.id)
		r.out(q)
	r.changed = true
	stale = true

func joined(p: Dictionary) -> void:
	var r := round_of(p)
	if r == null: return
	var q := r.seat(p.id)
	lost.erase(p.id)
	if q.get("state", "") != "away" or r.phase not in [Games.COUNT, Games.PLAY] or trouble(p) != "":
		where.erase(p.id)
		if not q.is_empty(): r.out(q)
		return
	q.state = "in"
	r.back(q)
	r.changed = true
	_host(r)
	_push(r, p)
	r.show(p)
	s.send(p, "games", {"k": "show"})

# ------------------------------------------------------------------ all the time
func step(dt: float) -> void:
	if rounds.is_empty() and not stale: return
	tables.step(dt)
	var now := Time.get_ticks_msec()
	for pid in lost.keys(): if now > lost[pid]:
		lost.erase(pid)
		var r: Round = rounds.get(where.get(pid, ""))
		where.erase(pid)
		if r and r.phase in [Games.COUNT, Games.PLAY]: r.out(r.seat(pid))
	for id in rounds.keys():
		var r: Round = rounds[id]
		match r.phase:
			Games.COUNT: if s.time >= r.until:
				r.phase = Games.PLAY
				r.changed = true
				r.begin()
				for p in r.here(): r.show(p)
			Games.PLAY: r.tick(dt)
			Games.RESULTS: if s.time >= r.until: _again(r)
			Games.LOBBY: if r.called and s.by_id.has(r.host) and r.people().all(func(q): return q.ready or q.id == r.host):
				r.called = false # once: whatever else is in the way is told to the host
				begin(r, s.by_id[r.host])
		if r.phase in [Games.COUNT, Games.PLAY] and not r.people().any(func(q): return q.state != "out"): _close(r) # only bots are left
		elif r.phase == Games.LOBBY and not r.people().any(func(q): return s.by_id.has(q.id)): _close(r)
		elif r.changed:
			r.changed = false
			for p in r.here(): _push(r, p)
			tables.changed(r)
			stale = true
	if stale:
		stale = false
		if not looking.is_empty():
			var l := list()
			for peer in looking: if s.players.has(peer): s.send(s.players[peer], "games", {"k": "list", "rounds": l})

func _push(r: Round, p: Dictionary) -> void: s.send(p, "games", {"k": "round", "round": r.card(), "watching": r.watchers.has(p.id)})
func list() -> Array:
	var out := []
	for r in rounds.values():
		var c: Dictionary = r.card()
		c.erase("results")
		out.append(c)
	return out

## ranks: [{id, place, note}]. The pot goes to the best who didn't leave, everybody who played gets a little.
func finish(r: Round, ranks: Array) -> void:
	if r.phase == Games.RESULTS: return
	for q in r.seats: if not ranks.any(func(e): return e.id == q.id): ranks.append({"id": q.id, "place": 99, "note": "left"})
	ranks.sort_custom(func(a, b): return a.place < b.place)
	var out := r.seats.filter(func(q): return q.state == "out" and not r.game.get("dead_win", false)).map(func(q): return q.id)
	var payers := ranks.filter(func(e): return s.purse("pot:game:%s:%s" % [r.id, e.id]) > 0)
	var can := payers.filter(func(e): return e.id not in out)
	var part := Games.shares(r.pot, r.split if r.split else r.game.get("split", [1.0]), can if can else payers)
	var purse := "pot:game:%s" % r.id
	for e in payers: s.pay("%s:%s" % [purse, e.id], purse + ":all", s.purse("%s:%s" % [purse, e.id]), "bets on " + r.game.id)
	var real: int = r.people().filter(func(q): return q.state != "out").size()
	for e in ranks:
		var q := r.seat(e.id)
		e.name = q.name
		e.bot = q.bot
		e.won = int(part.get(e.id, 0))
		if e.won > 0: s.pay(purse + ":all", e.id, e.won, "won at " + r.game.id)
		if q.bot or q.state == "out" and not r.game.get("dead_win", false): continue
		var p := r.who(q)
		if p.is_empty(): continue
		e.reward = _reward(p, r, int(e.place) == 1, real)
		s.did(p, "play", r.game.id)
		if int(e.place) == 1 and (r.game.get("win_alone", true) or real > 1): s.did(p, "win", r.game.id)
	r.results = ranks
	r.phase = Games.RESULTS
	r.until = s.time + Games.SHOW_RESULTS / Games.haste
	r.changed = true
	stale = true
	r.finished()

## A little for everybody who plays, less without other people, and not more than so much a day.
func _reward(p: Dictionary, r: Round, won: bool, real: int) -> int:
	var w: Dictionary = r.game.get("reward", {})
	var n := int(w.get("play", 0)) + (int(w.get("win", 0)) if won else 0)
	if real < 2: n /= 2
	var m := mine(p)
	if int(m.get("day", 0)) != s.today():
		m.day = s.today()
		m.earned = 0
	n = mini(n, int(Games.data().daily) - int(m.get("earned", 0)))
	if n <= 0 or not s.pay("globe", p.id, n, "played " + r.game.id): return 0
	m.earned = int(m.get("earned", 0)) + n
	return n

## After the results: everybody goes home, and the same people can play again.
func _again(r: Round) -> void:
	if r.game.where != "table": for p in r.here(): home(p)
	r.over()
	if r.stage: r.stage.clear(s)
	r.stage = null
	r.phase = Games.LOBBY
	r.until = 0.0
	r.pot = 0
	for q in r.seats.duplicate():
		if q.bot: q.state = "in"
		elif q.state != "in" or not s.by_id.has(q.id):
			if where.get(q.id) == r.id and not r.watchers.has(q.id):
				if s.by_id.has(q.id) and q.state == "out": # was out of the game, but stayed
					q.state = "in"
					q.ready = false
					continue
				where.erase(q.id)
			r.seats.erase(q)
		else: q.ready = q.id == r.host
	_host(r)
	r.changed = true
	stale = true

func _close(r: Round) -> void:
	for p in r.here(): leave(p, "The game was closed.")
	r.over()
	if r.stage: r.stage.clear(s)
	r.stage = null
	for pid in where.keys(): if where[pid] == r.id: where.erase(pid)
	for q in r.people(): # nobody is left to win it
		var pot := "pot:game:%s:%s" % [r.id, q.id]
		if s.purse(pot) > 0: s.pay(pot, "globe", s.purse(pot), "left " + r.game.id)
	tables.close(r)
	rounds.erase(r.id)
	stale = true

## A record of this player, such as the best time on a course. True when it is better than the old one.
func best(p: Dictionary, what: String, value: float, low := true) -> bool:
	var b: Dictionary = mine(p).get_or_add("best", {})
	if b.has(what) and (value >= b[what] if low else value <= b[what]): return false
	b[what] = value
	p.dirty = true
	return true
