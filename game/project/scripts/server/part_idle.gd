extends ServerPart
## Whoever does nothing for long leaves the server by themselves: first a question on their screen, then they are saved
## and let go exactly as if they had left, so left() of every part puts things in order and joined() picks them up again.
##
## There is one clock for it: p.awake, the time of the last sign of life (server.gd). It comes from the player's hands,
## see client/part_idle.gd: a key, a click, the mouse, a stick. Being carried, pushed or shot at is none.
## A part that has somebody in the middle of something says so in midway(p), see part.gd. The times are in
## data/idle.json; admins change the first one with /idle <minutes> or /idle off, and that is saved.

const EVERY := 0.4 ## seconds between two people who are let go: each is saved at once

var times: Dictionary = Data.read_json("idle")
var rules := {"minutes": -1.0} ## what an admin chose: -1 the usual, 0 never
var asked := {} ## peer -> {since, stay, text}: the question is on their screen
var spot := {} ## peer -> where their craft was a moment ago
var wait := 0.0

func start() -> void:
	rules.merge(s.store.things("idle").get("rules", {}), true)
	var t := preload("res://scripts/main.gd").arg("--idle").split_floats(",") # tests: seconds alone, looking on, of warning, staying at most
	if t.size() == 4: times = {"minutes": t[0] / 60.0, "looking_on_minutes": t[1] / 60.0, "warn_seconds": t[2], "stay_minutes": t[3] / 60.0}

func kinds() -> Dictionary: return {"idle": {"rules": rules}}
func joined(p: Dictionary) -> void: p.awake = Time.get_ticks_msec()
func left(p: Dictionary) -> void:
	asked.erase(p.peer)
	spot.erase(p.peer)

## Seconds since the last sign of life. For every part that wants to know whether somebody is there.
func quiet(p: Dictionary) -> float: return (Time.get_ticks_msec() - int(p.get("awake", 0))) / 1000.0

## How long somebody may do nothing, in minutes. 0: as long as they like.
func minutes() -> float: return float(times.minutes) if rules.minutes < 0 else float(rules.minutes)
func set_minutes(n: float) -> void:
	rules.minutes = n
	s.mark("idle", "rules")

## Everything this player is in the middle of: {stay: why they can't be let go yet, slow: they look on, text: what happens to it}.
func midway_all(p: Dictionary) -> Dictionary:
	var out := {"stay": "", "slow": false, "text": ""}
	var said := PackedStringArray()
	for q: ServerPart in s.parts:
		var d := q.midway(p)
		if d.is_empty(): continue
		if out.stay == "": out.stay = d.get("stay", "")
		if d.get("slow", false): out.slow = true
		if d.get("text", "") != "": said.append(d.text)
	out.text = " ".join(said)
	return out

## A craft on its way needs no hands: cruise control, or somebody else flies.
func midway(p: Dictionary) -> Dictionary:
	var ship: Dictionary = s.ships.get(p.veh, {}) if p.veh != "" else {}
	if ship.is_empty(): return {}
	var was: Array = spot.get(p.peer, [])
	spot[p.peer] = [ship.b] + ship.pos
	var out := {"slow": was.is_empty() or was[0] != ship.b or Space.dist(was.slice(1), ship.pos) > 0.5}
	if s.yard.aloft.flying(ship): out.text = "You will be back in your seat, in the same place." if ship.pilot != p.peer or ship.crew.is_empty() else "Somebody else aboard takes over the controls."
	return out

func slow(dt: float) -> void:
	wait -= dt
	var alone := minutes() * 60.0
	if s.until_empty or alone <= 0.0: # somebody's own world on their own computer
		for peer in asked.keys(): _calm(peer)
		return
	var warn := float(times.warn_seconds)
	for p in s.players.values():
		if not p.ready: continue
		var q := quiet(p)
		if q < alone - warn: # nearly everybody, nearly always
			_calm(p.peer)
			continue
		var m := midway_all(p)
		var most := maxf(alone, float(times.looking_on_minutes) * 60.0) if m.slow else alone
		if q < most - warn:
			_calm(p.peer)
			continue
		if q > most + float(times.stay_minutes) * 60.0: m.stay = "" # whatever it is, not for ever
		var a: Dictionary = asked.get(p.peer, {})
		if a.is_empty() or a.stay != m.stay or a.text != m.text:
			if a.is_empty() or a.stay != "" or m.stay != "": a = {"since": Time.get_ticks_msec()} # a full minute again after a reason to stay is gone
			a.merge({"stay": m.stay, "text": m.text}, true)
			asked[p.peer] = a
			s.send(p, "idle", {"left": warn - (Time.get_ticks_msec() - a.since) / 1000.0, "stay": m.stay, "text": m.text})
		if m.stay == "" and Time.get_ticks_msec() - a.since >= warn * 1000.0 and wait <= 0.0:
			wait = EVERY
			_let_go(p, m.text)

func _calm(peer: int) -> void:
	if not asked.has(peer): return
	asked.erase(peer)
	if s.players.has(peer): s.send(s.players[peer], "idle", {})

## They leave as if they had pressed the button themselves: left(), saved, the others are told. Their game shows why.
func _let_go(p: Dictionary, text: String) -> void:
	var n := maxi(1, roundi(quiet(p) / 60.0))
	var peer: int = p.peer
	s.send(p, "idle_out", ("You were away for %d minute%s, so you left the world. Everything is saved. %s" % [n, "" if n == 1 else "s", text]).strip_edges())
	s.say("%s did nothing for %d min and is let go" % [p.name, n])
	s._on_leave(peer)
	s.get_tree().create_timer(0.5).timeout.connect(func(): if peer in s.multiplayer.get_peers(): Net.peer.disconnect_peer(peer))
