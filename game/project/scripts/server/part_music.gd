extends ServerPart
## Radios, record players and people who play instruments. The server only says what plays where; every game makes the sound
## itself (client/part_music.gd), so nothing heavy goes over the network. Songs and notes: tunes.gd.
##
## What is saved: which station or record is on which piece (kind "music"), and what a player earned with music today.
## A record in a player is out of the bag, and comes back into it when it is taken out or the player is broken.

const HEAR := 28.0 ## blocks within which a game is told what plays. How loud it is there, the game decides.
const JAM := 32.0 ## and who plays an instrument
const EVERY := 2.0 ## seconds between two full lists, for people who come by
const QUIET := 5.0 ## seconds without a word until somebody has stopped playing

var boxes := {} ## "b:x:y:z" -> {"s": station or -1} for a radio, {"r": record, "on": bool, "t": world time it began} for a record player
var on := {} ## the keys of those that play -> [body, x, y, z]
var carried := {} ## peer -> station of the radio they carry
var jam := {} ## peer -> {"what", "level", "last": ms of the last word, "said": ms of the last message, "sec": seconds since the last tip, "moves": changes of height since then, "did": seconds since the last did()}
var told := {} ## peer -> the last list was not empty
var wait := 0.0

func kinds() -> Dictionary: return {"music": boxes}
func acts() -> Dictionary: return {"music_set": 4, "music_carry": 1, "music_jam": 1}
func fresh() -> Dictionary: return {"day": 0, "tips": 0, "found": []}
func start() -> void:
	boxes = s.store.things("music")
	for k in boxes: _list(k)

static func _at(k: String) -> Array: return Array(k.split(":")).map(func(q): return int(q))
func _key(b: int, x: int, y: int, z: int) -> String: return "%d:%d:%d:%d" % [b, posmod(x, Data.planets[b].width), y, z]
static func _sounds(o: Dictionary) -> bool: return int(o.get("s", -1)) >= 0 or (o.get("on", false) and o.get("r", "") != "")
func _list(k: String) -> void:
	changes += 1
	if boxes.has(k) and _sounds(boxes[k]): on[k] = _at(k)
	else: on.erase(k)

func left(p: Dictionary) -> void:
	carried.erase(p.peer)
	told.erase(p.peer)
	_stop(p)

func act(p: Dictionary, kind: String, a: Array) -> void:
	match kind:
		"music_set": if p.b >= 0 and p.veh == "": _put(p, int(a[0]), int(a[1]), int(a[2]), a[3])
		"music_carry":
			var st := clampi(int(a[0]), -1, Tunes.stations().size() - 1)
			if st >= 0 and _has_radio(p): carried[p.peer] = st
			else: carried.erase(p.peer)
			if p.b >= 0: _around(p.b, p.pos)
		"music_jam": if p.b >= 0 and p.veh == "": _jam(p, int(a[0]))

# ------------------------------------------------------------------ radios and record players
func _of(b: int, x: int, y: int, z: int) -> Dictionary:
	var d := Pieces.of(maxi(0, s.world(b).get_block(x, y, z)))
	return d if d.get("of", d.get("id", "")) in ["radio", "record_player"] else {}

## v: a station (-1 is off) for a radio. For a record player "play", "stop", "out", or a record of one's own bag.
func _put(p: Dictionary, x: int, y: int, z: int, v: Variant) -> void:
	if not s.reach_ok(p, x, y, z): return
	s.near_world(p, x, y, z)
	var d := _of(p.b, x, y, z)
	if d.is_empty(): return
	if p.role != "admin" and not s.access.may(p, "use", p.b, x, z): return s.tell(p, "This belongs to %s." % s.nations.owner_name(p.b, x, z), "#ffd27a")
	var k := _key(p.b, x, y, z)
	var o: Dictionary = boxes.get(k, {})
	if d.get("of", d.id) == "radio":
		if not (v is int or v is float): return
		o = {"s": clampi(int(v), -1, Tunes.stations().size() - 1)}
	else:
		if not v is String: return
		if not o.has("r"): o = {"r": "", "on": false, "t": 0.0}
		match v:
			"stop": o.on = false
			"play": o.merge({"on": o.r != "", "t": s.time}, true)
			"out": _out(p, o)
			_:
				if Tunes.record(v) == "" or not p.inv.slice(0, Game.INV).any(func(q): return q != null and q[0] == v): return
				_out(p, o)
				Game.take_from(p.inv, v, 1)
				p.inv_dirty = true
				o.merge({"r": v, "on": true, "t": s.time}, true)
				s.did(p, "listen", v, 1)
	boxes[k] = o
	_show(p.b, x, y, z, k)

func _out(p: Dictionary, o: Dictionary) -> void:
	if o.r != "": s.give(p, o.r, 1)
	o.merge({"r": "", "on": false}, true)

## The piece looks like what it does, and everybody near is told.
func _show(b: int, x: int, y: int, z: int, k: String) -> void:
	var o: Dictionary = boxes[k]
	var d := _of(b, x, y, z)
	var way := "playing" if _sounds(o) else "loaded" if o.get("r", "") != "" else ""
	var id := Data.turned(Data.bid(d.get("of", d.id)), int(d.get("turn", 0)), way)
	if id != d.num: s.set_block(b, x, y, z, id)
	if way == "" : boxes.erase(k)
	s.mark("music", k)
	_list(k)
	_around(b, [x + 0.5, float(y), z + 0.5])

func broken(p: Dictionary, x: int, y: int, z: int, _id: int, _held: Dictionary) -> void:
	if boxes.is_empty(): return
	var k := _key(p.b, x, y, z)
	if not boxes.has(k): return
	if boxes[k].get("r", "") != "": s.give(p, boxes[k].r, 1)
	_gone(k)
	_around(p.b, [x + 0.5, float(y), z + 0.5])

func _gone(k: String) -> void:
	boxes.erase(k)
	on.erase(k)
	changes += 1
	s.mark("music", k)

func _has_radio(p: Dictionary) -> bool: return p.inv.slice(0, 9).any(func(q): return q != null and q[0] == "radio")

## Everything one can hear at this place: ["at", x, y, z, station or record, world time it began] and ["with", peer, station].
func _around(b: int, pos: Array) -> void: for q in s.nearby.people(b, pos, HEAR): _tell(q)
const SQUARE := 7 ## bits: 128 blocks, more than one can hear
var squares := {} ## planet and square -> [keys of `on`], made anew when `on` is another one
var squares_of := -1
var changes := 0 ## of `on`
func _near(q: Dictionary) -> Array:
	if squares_of != changes:
		squares_of = changes
		squares.clear()
		for k in on: squares.get_or_add(Vector3i(on[k][0], on[k][1] >> SQUARE, on[k][3] >> SQUARE), []).append(k)
	var out := []
	if q.b < 0 or on.is_empty(): return out
	var wide: int = int(Data.planets[q.b].width)
	var had := {}
	for x in [q.pos[0] - HEAR, q.pos[0] + HEAR]: for z in [q.pos[2] - HEAR, q.pos[2] + HEAR]:
		var c := Vector3i(q.b, posmod(int(floorf(x)), wide) >> SQUARE, int(floorf(z)) >> SQUARE)
		if not had.has(c): out.append_array(squares.get(c, []))
		had[c] = true
	return out
const MOST := 6 ## things that play around one player at once, the closest ones
func _far(q: Dictionary, o: Array) -> float: return Vector3(Space.wrap_dx(Data.planets[q.b], o[1] + 0.5 - q.pos[0]), o[2] - q.pos[1], o[3] + 0.5 - q.pos[2]).length()
func _tell(q: Dictionary) -> void:
	var out := []
	var close := [] # [how far, key]
	for k in _near(q):
		var a: Array = on[k]
		if a[0] != q.b or absf(Space.wrap_dx(Data.planets[q.b], a[1] + 0.5 - q.pos[0])) > HEAR or absf(a[3] + 0.5 - q.pos[2]) > HEAR or absf(a[2] - q.pos[1]) > HEAR: continue
		close.append([_far(q, a), k])
	if carried and q.b >= 0: for r in s.nearby.people(q.b, q.pos, HEAR): if carried.has(r.peer) and Space.dist(r.pos, q.pos) < HEAR: out.append(["with", r.peer, carried[r.peer]])
	if close.size() > MOST - out.size(): # nobody can tell more apart
		close.sort()
		close.resize(maxi(0, MOST - out.size()))
	var keys := close.map(func(e): return e[1])
	keys.sort() # who only walks a few steps is not told the same again in another order
	for k in keys:
		var a: Array = on[k]
		var o: Dictionary = boxes[k]
		out.append(["at", a[1], a[2], a[3], o.s if o.has("s") else Tunes.record(o.r), o.get("t", 0.0)])
	if out.size() > MOST: out.resize(MOST)
	if out == told.get(q.peer, []): return
	told[q.peer] = out
	s.send(q, "music", out)

# ------------------------------------------------------------------ instruments
func _jam(p: Dictionary, level: int) -> void:
	var it: Dictionary = Data.item(p.inv[p.slot][0]) if p.inv[p.slot] != null else {}
	if level < 0 or not it.has("instrument"): return _stop(p)
	var now := Time.get_ticks_msec()
	level = mini(level, Tunes.LEVELS - 1)
	var j: Dictionary = jam.get(p.peer, {})
	if not j.is_empty() and j.what == it.id and now - j.said < 100: return # faster than hands are
	_play(p, it.id, level, now)
	s.send_to(s.nearby.people(p.b, p.pos, JAM).filter(func(q): return q.peer != p.peer).map(func(q): return q.peer), "jam", [p.peer, it.id, level])

func _play(p: Dictionary, what: String, level: int, now: int) -> void:
	var j: Dictionary = jam.get(p.peer, {})
	var begins: bool = j.is_empty() or j.what != what
	if begins:
		j = {"what": what, "level": level, "last": now, "said": now, "sec": 0.0, "moves": 0, "did": 0.0}
		jam[p.peer] = j
	var other: bool = j.level != level
	if other: j.moves += 1
	j.merge({"level": level, "last": now, "said": now}, true)
	if begins or other: for q in s.parts: q.plays(p, what, level)

## A key of a piano, 0 to 24, see part_home.gd.
func struck(p: Dictionary, n: int) -> void: _play(p, "piano", n * 7 / 24, Time.get_ticks_msec())

func _stop(p: Dictionary) -> void:
	if not jam.has(p.peer): return
	var what: String = jam[p.peer].what
	jam.erase(p.peer)
	if what != "piano" and p.b >= 0: s.send_to(s.nearby.people(p.b, p.pos, JAM + 8.0).filter(func(q): return q.peer != p.peer).map(func(q): return q.peer), "jam", [p.peer, what, -1])
	if p.get("busks", false):
		p.busks = false
		s.part("news").track(p, "busk", {})

## Who plays within so many blocks of this player, without them.
func band(p: Dictionary, r: float) -> int: return s.nearby.people(p.b, p.pos, r).filter(func(q): return q.peer != p.peer and jam.has(q.peer) and Space.dist(q.pos, p.pos) < r).size()

func slow(dt: float) -> void:
	var now := Time.get_ticks_msec()
	for peer in jam.keys():
		var p: Dictionary = s.players.get(peer, {})
		var j: Dictionary = jam[peer]
		if p.is_empty(): jam.erase(peer)
		elif p.b < 0 or p.veh != "" or now - j.last > QUIET * 1000.0 or (j.what != "piano" and (p.inv[p.slot] == null or p.inv[p.slot][0] != j.what)): _stop(p)
		else:
			j.did += dt
			if j.did >= 10.0:
				j.did = 0.0
				s.did(p, "perform", j.what, 1)
			j.sec += dt
			if j.sec >= float(Tunes.d().tips.every): _tip(p, j)
	wait -= dt
	if wait > 0.0: return
	wait = EVERY
	for k in on.keys(): # somebody took it away in a way that broken() doesn't hear of
		var a: Array = on[k]
		if s.world(a[0]).is_loaded(a[1], a[3]) and _of(a[0], a[1], a[2], a[3]).is_empty(): _gone(k)
	for peer in carried.keys(): if not s.players.has(peer) or not _has_radio(s.players[peer]): carried.erase(peer)
	if on.is_empty() and carried.is_empty() and told.is_empty(): return
	for q in s.players.values(): if q.ready and q.b >= 0: _tell(q)

# ------------------------------------------------------------------ playing for people
## People in towns and on the station give a little to whoever really plays for them, more when several play together.
func _tip(p: Dictionary, j: Dictionary) -> void:
	var t: Dictionary = Tunes.d().tips
	var lively: bool = j.moves >= 3 # a stone on the button is no musician
	j.sec = 0.0
	j.moves = 0
	if not lively: return
	var where := _audience(p, float(t.near))
	if where == "": return
	var m := mine(p)
	if int(m.day) != s.today(): m.merge({"day": s.today(), "tips": 0}, true)
	var others := mini(band(p, float(t.near)), int(t.most_band))
	var n := mini(int(t.each) + int(t.band) * others, int(t.day) - int(m.tips))
	if n > 0 and s.pay("town", p.id, n, "played music"):
		m.tips = int(m.tips) + n
		p.dirty = true
		s.did(p, "busk", j.what, n)
	p.busks = true
	s.part("news").track(p, "busk", {"title": "Playing for people" if others == 0 else "Playing together for people", "text": "Tips today: %d of %d credits%s" % [m.tips, t.day, "" if others else ". A band earns more."], "icon": "music", "color": "#ffcf7a", "seconds": float(t.every) + 8.0})

## The town or station whose people hear them, "" when nobody is there.
func _audience(p: Dictionary, r: float) -> String:
	var al: ServerPart = s.part("aliens")
	var w: String = AlienRound.STATION if p.b == Station.body() else Towns.at(p.b, p.pos[0], p.pos[2], r)
	if w == "": return ""
	for a in al.crowd(w):
		a.go(s.time)
		if a.doing() == "home": continue
		var at: Array = al.spot(a)
		if Vector3(Space.wrap_dx(Data.planets[p.b], at[1] - p.pos[0]), at[2] - p.pos[1], at[3] - p.pos[2]).length() < r: return w
	return ""

# ------------------------------------------------------------------ the collection
func did(p: Dictionary, what: String, id: String, _n: int) -> void:
	if what not in ["collect", "craft", "buy"]: return
	var r := Tunes.record(id)
	if r == "" or r in mine(p).found: return
	mine(p).found.append(r)
	p.dirty = true
	s.send(p, "music_found", mine(p).found)
	var have: int = mine(p).found.size()
	if have == Tunes.ids().size(): s.did(p, "all_records", "", 1)

func joined(p: Dictionary) -> void: s.send(p, "music_found", mine(p).found)
func facts(p: Dictionary) -> Array: return [["music", "Records found", "%d of %d" % [mine(p).found.size(), Tunes.ids().size()]]]
