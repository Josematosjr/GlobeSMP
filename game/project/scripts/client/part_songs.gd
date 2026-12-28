extends ClientPart
## Song stones as a player meets them (old_songs.gd): the rings that light up, the four notes, what happens when they are
## played back, and the echo outdoors. Everything can be read from the rings alone, so it works without sound too.
## The server decides what was right: server/part_songs.gd.

const EVERY := 13.0 ## seconds between two times a stone hums by itself
const NOTE := 0.55 ## seconds a note lasts
const HEARD := 20.0 ## blocks
const VOICES := 4
var pool := Flecks.new()
var songs := [] ## ids this player knows
var opened := {} ## hidden places whose stone they opened
var next := "" ## the hidden place the last stone pointed to
var rings := {} ## spot id -> {"node", "of": spot, "hum": seconds into its song or -1, "wait": until the next, "n": notes right so far, "hit": seconds since the last, "gold": seconds since it opened, "lit": 8 brightnesses}
var voices: Array[AudioStreamPlayer] = []
var voice := 0
var later := [] ## [seconds, Callable]
var _due := 0.0

func setup() -> void:
	pool.view = c.view
	c.view.add_child(pool)
	for i in VOICES:
		var a := AudioStreamPlayer.new()
		a.bus = Sfx.music()
		add_child(a)
		voices.append(a)

func reset() -> void:
	songs = []
	opened.clear()
	next = ""
	later.clear()
	for id in rings: rings[id].node.queue_free()
	rings.clear()

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"songs":
			songs = d[0]
			opened.clear()
			for k in d[1]: opened[k] = true
			next = d[2]
			c.part("quests")._changed()
		"song_hum": if rings.has(d): rings[d].merge({"hum": 0.0, "last": -1}, true)
		"song_note": if rings.has(d[0]):
			var o: Dictionary = rings[d[0]]
			if d[2] >= o.n or d[1] == c.me: _hit(o, d[2], d[2] > o.n)
			o.n = d[2]
			o.by = d[1]
		"song_open": if rings.has(d): _open(rings[d])
		"song_echo": _echo(d[0], d[1], d[2])
		_: return false
	return true

# ------------------------------------------------------------------ every frame
func step(dt: float) -> void:
	pool.follow()
	for q in later: q[0] -= dt
	for q in later.filter(func(x): return x[0] <= 0.0): q[1].call()
	later = later.filter(func(x): return x[0] > 0.0)
	var there: Dictionary = c.part("spots").there
	for id in rings.keys(): if not there.has(id) or there[id].node != rings[id].node.get_parent():
		if is_instance_valid(rings[id].node): rings[id].node.queue_free()
		rings.erase(id)
	for id in there:
		if not id.begins_with("song:"): continue
		if not rings.has(id):
			var n := SongArt.rings()
			n.visibility_range_end = 60.0
			there[id].node.add_child(n)
			rings[id] = {"node": n, "of": there[id], "song": there[id].look.song, "phrase": OldSongs.phrase(there[id].look.song), "hum": -1.0, "last": -1, "wait": randf_range(1.0, 4.0), "n": 0, "by": 0, "hit": 9.0, "gold": 99.0, "lit": PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])}
		if there[id].node.visible: _one(rings[id], dt)

func _one(o: Dictionary, dt: float) -> void:
	var at: Vector3 = o.of.node.position
	var far := at.distance_to(c.player.l)
	if far > 60.0: return
	var col := Color(OldSongs.COLORS[o.of.kind.trim_prefix("song:")])
	var known: bool = opened.has(o.of.look.key)
	var mine_: int = c.part("music").mine_ if far < OldSongs.REACH else -1
	var asks: bool = mine_ >= 0 and not known
	o.hit += dt
	o.gold += dt
	if mine_ < 0 and o.by == c.me: o.n = 0
	if o.hum >= 0.0: _hum(o, at, col, far, dt)
	elif not asks and far < HEARD and o.gold > 6.0:
		o.wait -= dt
		if o.wait <= 0.0: o.merge({"hum": 0.0, "last": -1, "wait": EVERY * (2.5 if known else 1.0)}, true)
	var pulse := 0.5 + 0.5 * sin(c.now * 6.0)
	for i in Tunes.LEVELS:
		var to := 0.14
		if known and i in o.phrase: to = 0.55
		if asks:
			if i in o.phrase.slice(0, o.n): to = 0.5
			if i == o.phrase[mini(o.n, OldSongs.NOTES - 1)]: to = 0.55 + 0.45 * pulse # this one comes next
		if o.hum >= 0.0 and o.last >= 0 and i == o.phrase[o.last]: to = 1.0
		if o.gold < 3.0: to = maxf(to, 0.5 + 0.5 * sin(o.gold * 9.0 - i * 0.8))
		o.lit[i] = move_toward(o.lit[i], to, dt * (9.0 if to > o.lit[i] else 2.6))
		var paint := Color("#2c2a36").lerp(col.lightened(0.35 * maxf(0.0, o.lit[i] * 2.0 - 1.0)), minf(1.0, o.lit[i] * 1.25))
		if asks and i == mine_: paint = Color.WHITE # where the player's own note is
		o.node.multimesh.set_instance_color(i, paint)

func _hum(o: Dictionary, at: Vector3, col: Color, far: float, dt: float) -> void:
	o.hum += dt
	var i := floori(o.hum / NOTE)
	if i >= OldSongs.NOTES + 1:
		o.hum = -1.0
		o.last = -1
	elif i != o.last and i < OldSongs.NOTES:
		o.last = i
		_sound("bell", o.phrase[i], 0.75 * _near(far))
		_shine(at, o.phrase[i], col, 5)

func _near(far: float) -> float: return pow(clampf(1.0 - far / (HEARD + 4.0), 0.0, 1.0), 1.4)
func _sound(what: String, level: int, loud: float) -> void:
	if loud <= 0.01: return
	var a := voices[voice]
	voice = (voice + 1) % VOICES
	a.stream = Tune.voice(what)
	a.pitch_scale = pow(2.0, OldSongs.semi(level) / 12.0) * (0.5 if what == "bell" else 1.0)
	a.volume_db = linear_to_db(loud * 0.5)
	a.play()

func _shine(at: Vector3, level: int, col: Color, n: int) -> void:
	var y := SongArt.high(level) * SpotArt.BIG.song
	for i in n:
		var a := randf() * TAU
		var out := Vector3(cos(a), 0, sin(a))
		pool.add(Flecks.STAR, at + out * 0.62 + Vector3(0, y, 0), col.lightened(randf() * 0.5), 1.2, randf_range(0.14, 0.26), 0.0, out * randf_range(0.5, 1.2) + Vector3(0, 0.3, 0), 0.0, 0.8)

## Somebody played a note to it. Right: the ring answers. Wrong: it begins again.
func _hit(o: Dictionary, n: int, right: bool) -> void:
	var at: Vector3 = o.of.node.position
	var far := at.distance_to(c.player.l)
	o.hit = 0.0
	o.hum = -1.0
	if right and n > 0:
		_sound("bell", o.phrase[n - 1], _near(far))
		_shine(at, o.phrase[n - 1], Color(OldSongs.COLORS[o.of.kind.trim_prefix("song:")]), 12)
	elif far < HEARD: c.sfx.play("soft", -10.0, 0.6)

func _open(o: Dictionary) -> void:
	var at: Vector3 = o.of.node.position
	var far := at.distance_to(c.player.l)
	var col := Color(OldSongs.COLORS[o.of.kind.trim_prefix("song:")])
	o.merge({"gold": 0.0, "n": 0, "hum": -1.0}, true)
	for i in OldSongs.NOTES: later.append([0.35 + i * 0.16, _sound.bind("bell", o.phrase[i], _near(far))])
	if far < HEARD: c.sfx.play("chime", -8.0, 1.0)
	for i in 70: # a fountain out of its top, and a ring over the floor
		var a := i * 2.4
		var out := Vector3(cos(a), 0, sin(a))
		if i % 2: pool.add(Flecks.SPARK, at + Vector3(0, 2.7, 0), col.lightened(randf() * 0.6), 1.3, randf_range(0.1, 0.2), 9.0, out * randf_range(0.8, 2.6) + Vector3(0, randf_range(4.0, 7.5), 0), randf() * TAU, 1.5, i * 0.012)
		else: pool.add(Flecks.STAR, at + out * 0.9 + Vector3(0, 0.2, 0), col.lightened(0.3), 1.2, 0.28, 0.0, out * 4.5, 0.0, 1.1, 0.3)

## A hidden place answers: its four notes from far away, and lights that drift there.
func _echo(way: float, far: float, song: String) -> void:
	var to := Vector3(cos(way), 0, sin(way))
	var id: String = Data.planets[c.view.body].id if c.view.body >= 0 else "earth"
	var col := Color(OldSongs.COLORS.get(id, "#ffffff"))
	var l := OldSongs.phrase(song)
	for i in OldSongs.NOTES: later.append([0.9 + i * NOTE, func():
		_sound("bell", l[i], lerpf(0.6, 0.25, clampf(far / 220.0, 0.0, 1.0)))
		var from: Vector3 = c.player.l + Vector3(0, 1.1 + l[i] * 0.16, 0)
		for k in 9: pool.add(Flecks.STAR, from + to * (2.2 + k * 1.1) + Vector3(randf_range(-0.2, 0.2), sin(k * 0.7 + i) * 0.25, randf_range(-0.2, 0.2)), col.lightened(0.25 if k % 2 else 0.6), 1.3, 0.34 - k * 0.018, 0.0, to * 3.0, 0.0, 1.0, k * 0.05)])
	if c.now > _due:
		_due = c.now + 90.0
		later.append([1.0, func(): c.ui.tip("Something answers. Follow the lights, and play again on the way")])

# ------------------------------------------------------------------ where the last stone points, and the journal
func marks() -> Array:
	if next == "" or c.view.body < 0: return []
	var h := Hidden.about(next)
	if h.is_empty() or next.get_slice(":", 1) != Data.planets[c.view.body].id: return []
	var at: Vector3 = c.view.loc([h.x + 0.5, c.view.absolute(c.player.l)[1], h.z + 0.5])
	var far := at.distance_to(c.player.l)
	return [] if far < 12.0 else [{"name": "Where the stone points", "at": c.view.cam.position + (at - c.view.cam.position).limit_length(1500), "dist": far, "color": Color(OldSongs.COLORS.get(next.get_slice(":", 1), "#ffffff")), "sign": "music"}]

## The lower half of the page "Music" in the journal, see part_music.gd.
func page(v: Control) -> void:
	v.add_child(Kit.head("Old songs  %d / %d" % [songs.size(), OldSongs.all().size()], 17))
	v.add_child(Kit.label("Stones in ruins and under the ground hum four notes. Take an instrument, play them back, and the stone opens. Play outdoors, and a hidden place nearby may answer.", 14, Kit.DIM, true))
	if next != "": v.add_child(Kit.row([Kit.grow(Kit.label("The last stone points to a place you have not seen. Its sign is on your compass.", 14, Kit.WARM, true)), Kit.sized(Kit.button("Forget it", func(): Net.act("songs_forget", [])), 130, 34)], 12))
	for pl in Data.planets:
		var l := OldSongs.all().keys().filter(func(id): return OldSongs.all()[id].world == pl.id)
		if l.is_empty(): continue
		v.add_child(Kit.head(pl.name, 15, Color(OldSongs.COLORS.get(pl.id, "#ffffff"))))
		var g := GridContainer.new()
		g.columns = 3
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 8)
		for id in l:
			var have: bool = id in songs
			var p := Kit.panel(12, Kit.CARD)
			p.custom_minimum_size = Vector2(300, 52)
			p.add_child(Kit.row([Kit.grow(Kit.label(OldSongs.all()[id].name if have else "Not heard yet", 14, Kit.TEXT if have else Kit.DIM))] + ([_score(id, Color(OldSongs.COLORS[pl.id]))] if have else []), 8))
			g.add_child(p)
		v.add_child(g)

## The four notes as small bars, low to high.
func _score(id: String, col: Color) -> Control:
	var n := Control.new()
	n.custom_minimum_size = Vector2(48, 28)
	n.draw.connect(func(): for i in OldSongs.NOTES: n.draw_rect(Rect2(i * 12, 25 - OldSongs.phrase(id)[i] * 3.2, 9, 3), col))
	return n

# ------------------------------------------------------------------ for films and tests
func nearest() -> Dictionary:
	var best := {}
	for o in rings.values(): if best.is_empty() or o.of.node.position.distance_to(c.player.l) < best.of.node.position.distance_to(c.player.l): best = o
	return best
func take(item: String) -> void: for i in 9: if c.inv[i] != null and c.inv[i][0] == item: c.player.slot = i
func look(level: int) -> void: c.player.pitch = (level + 0.5) / Tunes.LEVELS * 1.5 - 0.75
func note(k: int) -> void: look(nearest().phrase[k])
