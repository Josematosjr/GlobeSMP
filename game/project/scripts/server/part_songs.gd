extends ServerPart
## Song stones (old_songs.gd) and the echo. A stone hums four notes. Whoever plays them back near it, with any instrument,
## opens it: something lies in it for everybody who listened, once for each player, and it points to the next hidden place.
## Outdoors, music is answered from the direction of a hidden place that this player has not found yet.

const NEAR := 56.0 ## blocks from a hidden place at which its stone is put up
const FAR := 1600 ## how far away the next place may be
const ECHO := 220 ## and how far music carries
const PATIENT := 12.0 ## seconds between two echoes
const GIFTS := 3

var stones := {} ## key of the hidden place -> {"id": spot, "song", "phrase", "b", "at", "title", "world"}, {} where there is no room for one
var cells := {} ## block a stone needs -> key
var here := {} ## peer -> {"b", "at": square, "list": hidden places around}
var hands := {} ## peer -> {"level", "since": ms, "began": ms, "stone": key, "n": notes right so far, "done": this height was dealt with}
var echoed := {} ## peer -> ms of the last echo
var tidy := 0.0

func fresh() -> Dictionary: return {"songs": [], "stones": {}, "next": ""}
func joined(p: Dictionary) -> void: _tell(p)
func left(p: Dictionary) -> void: for d in [here, hands, echoed]: d.erase(p.peer)
func acts() -> Dictionary: return {"songs_forget": 0}
func act(p: Dictionary, _kind: String, _a: Array) -> void: _next(p, "")
func facts(p: Dictionary) -> Array: return [["music", "Old songs", "%d of %d" % [mine(p).songs.size(), OldSongs.all().size()]]]

func _tell(p: Dictionary) -> void: s.send(p, "songs", [mine(p).songs, mine(p).stones.keys(), mine(p).next])
func _next(p: Dictionary, key: String) -> void:
	mine(p).next = key
	p.dirty = true
	_tell(p)
func did(p: Dictionary, what: String, id: String, _n: int) -> void: if what == "discover" and id == mine(p).next and id != "": _next(p, "")

# ------------------------------------------------------------------ putting them up
func slow(dt: float) -> void:
	var made := false # one in a call, so nobody waits for the search
	for p in s.players.values():
		if not p.ready or not p.started or p.b < 0 or p.pos[1] > 330 or Data.planets[p.b].get("hidden", []).is_empty(): continue
		var me: Dictionary = here.get_or_add(p.peer, {"b": -1, "at": Vector2i.ZERO, "list": []})
		var at := Vector2i(floori(p.pos[0] / 16.0), floori(p.pos[2] / 16.0))
		if me.b != p.b or me.at != at: me.merge({"b": p.b, "at": at, "list": Hidden.near(p.b, s.world(p.b), floori(p.pos[0]), floori(p.pos[2]), int(NEAR)).filter(func(h): return OldSongs.PLACES.has(h.kind))}, true)
		if made: continue
		for h in me.list: if not stones.has(h.key) and s.world(p.b).is_loaded(h.x, h.z):
			_raise(p.b, h)
			made = true
			break
	_echoes()
	tidy += dt
	if tidy < 20.0: return
	tidy = 0.0
	var used := {}
	for me in here.values(): for h in me.list: used[h.key] = true
	for key in stones.keys(): if not used.has(key): _drop(key)

func _raise(b: int, h: Dictionary) -> void:
	var w: GlobeWorld = s.world(b)
	var at := OldSongs.spot(w, h)
	if at.is_empty():
		stones[h.key] = {}
		return
	var pl: Dictionary = Data.planets[b]
	var song := OldSongs.of(pl.id, h.kind, h.people)
	stones[h.key] = {"id": "song:" + h.key, "song": song, "phrase": OldSongs.phrase(song), "b": b, "at": at, "title": h.title, "world": pl.id}
	for i in 4: cells[Vector4i(b, posmod(floori(at[0]), pl.width), int(at[1]) - 1 + i, floori(at[2]))] = h.key
	s.part("spots").add({"id": "song:" + h.key, "kind": "song:" + pl.id, "from": name, "b": b, "x": at[0], "y": at[1], "z": at[2], "name": OldSongs.all()[song].name, "hint": "Listen", "see": 72, "solid": 0.62, "look": {"song": song, "key": h.key}})

func _drop(key: String) -> void:
	s.part("spots").drop("song:" + key)
	stones.erase(key)
	for q in cells.keys(): if cells[q] == key: cells.erase(q)

## Somebody built where it stands, or took away its floor: it finds another place.
func changed(b: int, x: int, y: int, z: int, _id: int) -> void:
	if cells.is_empty(): return
	var key: String = cells.get(Vector4i(b, posmod(x, Data.planets[b].width), y, z), "")
	if key != "": _drop(key)

# ------------------------------------------------------------------ playing to them
func spot(p: Dictionary, o: Dictionary) -> void:
	s.send(p, "song_hum", o.id)
	if mine(p).stones.has(o.look.key): return s.send(p, "tip", "You have played this one. It remembers you.")
	if p.inv.slice(0, Game.INV).any(func(q): return q != null and Data.item(q[0]).has("instrument")): s.send(p, "tip", "Four notes. Play them back: look up or down until the ring that calls you lights up")
	else: s.send(p, "tip", "Four notes. With a flute, a guitar or a drum somebody could answer")

func plays(p: Dictionary, _what: String, level: int) -> void:
	var now := Time.get_ticks_msec()
	var j: Dictionary = hands.get_or_add(p.peer, {"began": now, "stone": "", "n": 0})
	j.merge({"level": level, "since": now, "done": false}, true)

func step(_dt: float) -> void:
	if hands.is_empty(): return
	var now := Time.get_ticks_msec()
	var music: ServerPart = s.part("music")
	for peer in hands.keys():
		var p: Dictionary = s.players.get(peer, {})
		if p.is_empty() or not music.jam.has(peer) or p.b < 0:
			hands.erase(peer)
			continue
		var j: Dictionary = hands[peer]
		if j.done or now - j.since < OldSongs.HOLD * 1000.0: continue
		var key := _hears(p)
		if key != j.stone: j.merge({"stone": key, "n": 0}, true)
		if key == "": continue
		var o: Dictionary = stones[key]
		if j.level == o.phrase[j.n]:
			j.n += 1
			j.done = true
			_note(p, o, j)
			if j.n == OldSongs.NOTES:
				j.n = 0
				_open(p, key, o)
		elif j.n > 0 and j.level == o.phrase[j.n - 1]: j.done = true # still the last one
		elif now - j.since > OldSongs.WRONG * 1000.0:
			j.done = true
			if j.n == 0: continue
			j.n = 1 if j.level == o.phrase[0] else 0
			_note(p, o, j)

func _note(p: Dictionary, o: Dictionary, j: Dictionary) -> void: s.send_to(s.nearby.people(o.b, o.at, 32.0).map(func(q): return q.peer), "song_note", [o.id, p.peer, j.n])

## The nearest stone that listens to this player and has something for them or for somebody beside them, "" for none.
func _hears(p: Dictionary) -> String:
	var best := ""
	var least := OldSongs.REACH
	for h in here.get(p.peer, {}).get("list", []):
		var o: Dictionary = stones.get(h.key, {})
		if o.is_empty(): continue
		var far := _far(p, o)
		if far < least and not _crowd(h.key, o).is_empty():
			least = far
			best = h.key
	return best

func _far(p: Dictionary, o: Dictionary) -> float: return Vector3(Space.wrap_dx(Data.planets[o.b], p.pos[0] - o.at[0]), p.pos[1] - o.at[1], p.pos[2] - o.at[2]).length() if p.b == o.b else 1e9
func _crowd(key: String, o: Dictionary) -> Array: return s.nearby.people(o.b, o.at, OldSongs.REACH + 2.0).filter(func(q): return q.ready and q.started and _far(q, o) < OldSongs.REACH + 2.0 and not mine(q).stones.has(key))

func _open(p: Dictionary, key: String, o: Dictionary) -> void:
	s.send_to(s.nearby.people(o.b, o.at, 48.0).map(func(q): return q.peer), "song_open", o.id)
	for q in _crowd(key, o):
		var m := mine(q)
		m.stones[key] = 1
		var first: bool = o.song not in m.songs
		if first: m.songs.append(o.song)
		var got := []
		for x in s.loot.roll(o.world, "wild", "chest").filter(func(r): return r != null).slice(0, GIFTS + (1 if first else 0)):
			s.give(q, x[0], x[1], x[2] if x[2] > 0 else -1)
			got.append("%d x %s" % [x[1], Data.item_name(x[0])] if x[1] > 1 else Data.item_name(x[0]))
		var to := _another(q, key)
		var way := ""
		if to.is_empty(): _next(q, "")
		else:
			_next(q, to.key)
			way = " It hums towards another place, %d blocks to the %s." % [roundi(to.far / 10.0) * 10, to.way]
		s.part("news").alert(q, {"id": "song", "title": OldSongs.all()[o.song].name, "text": "The stone opens: %s.%s" % [", ".join(got), way], "icon": "music", "color": OldSongs.COLORS[o.world], "seconds": 11})
		if first: s.did(q, "old_song", o.song, 1)
		s.did(q, "song_stone", key, 1)

## The nearest hidden place that this player has not seen: the hidden place with "far" and "way", or {}.
func _another(p: Dictionary, but := "") -> Dictionary:
	var pl: Dictionary = Data.planets[p.b]
	var best := {}
	for r in [500, FAR]:
		for h in Hidden.near(p.b, s.world(p.b), floori(p.pos[0]), floori(p.pos[2]), r):
			if h.key == but or p.seen.has(h.key) or not OldSongs.PLACES.has(h.kind): continue
			var d := Vector2(Space.wrap_dx(pl, h.x - p.pos[0]), h.z - p.pos[2])
			if best.is_empty() or d.length() < best.far: best = h.merged({"far": d.length(), "way": way_(d)})
		if not best.is_empty(): break
	return best

static func way_(d: Vector2) -> String: return ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"][posmod(roundi(d.angle() / (PI / 4)), 8)]

# ------------------------------------------------------------------ the echo
func _echoes() -> void:
	var now := Time.get_ticks_msec()
	for peer in hands:
		var p: Dictionary = s.players.get(peer, {})
		if p.is_empty() or p.b < 0 or now - hands[peer].began < 2500 or now - echoed.get(peer, -100000) < PATIENT * 1000.0: continue
		if Data.planets[p.b].get("hidden", []).is_empty() or _hears(p) != "" or not s.world(p.b).sky_open(floori(p.pos[0]), floori(p.pos[1] + 1.0), floori(p.pos[2])): continue
		echoed[peer] = now
		var best := {}
		for h in Hidden.near(p.b, s.world(p.b), floori(p.pos[0]), floori(p.pos[2]), ECHO):
			if p.seen.has(h.key) or not OldSongs.PLACES.has(h.kind): continue
			var d := Vector2(Space.wrap_dx(Data.planets[p.b], h.x - p.pos[0]), h.z - p.pos[2])
			if best.is_empty() or d.length() < best.far: best = {"far": d.length(), "d": d, "song": OldSongs.of(Data.planets[p.b].id, h.kind, h.people)}
		if best.is_empty(): continue
		s.send(p, "song_echo", [snappedf(best.d.angle(), PI / 16), snappedf(best.far, 40.0), best.song]) # roughly, so one has to walk and play again
		s.did(p, "echo", best.song, 1)
