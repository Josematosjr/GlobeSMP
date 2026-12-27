extends ClientPart
## What music there is around the player: one song at a time (the radio or record that is loudest here), and the instruments
## of everybody who plays nearby. The server says what plays where (server/part_music.gd); which second of the song it is
## follows from the time of the world, so all hear the same. Instruments play on the half beats of that song, see tunes.gd.

const FAR := 26.0 ## blocks a radio that stands somewhere is heard
const CARRIED := 14.0 ## and one that somebody carries
const JAM := 30.0
const FADE := 1.6 ## seconds
const SIGNS := 14 ## little notes in the air at once

var list := [] ## what the server said, see _tell() there
var jam := {} ## peer -> {"what", "level", "from": half beat of the last change, "t": seconds since the last word}
var found := [] ## the records this player has had
var tuned := -1 ## station of the radio this player carries
var song := "" ## what is heard now, "" for none
var at_ := 0.0 ## seconds into it
var loud := 0.0
var from := Vector3.ZERO ## where it comes from, in the view
var decks: Array[AudioStreamPlayer] = []
var side := 0
var notes: Array[AudioStreamPlayer] = []
var note_i := 0
var tick := -1
var mine_ := -1 ## the height the player plays now, -1 not at all
var hold := 0.0 ## until they have let go of the button
var said := 0.0
var said_level := -1
var signs: Array[Sprite3D] = []
var discs := {} ## Vector3i -> {"node", "of"}: records that turn
var about := {} ## what the open screen is about: {"kind": radio, record_player or carry, "at"}
var hum := 0.0
var _look := 0.0

func setup() -> void:
	Sfx.music_volume(c.opt.music)
	for i in 2: decks.append(_player())
	for i in 14: notes.append(_player())
	var pic := Glyph.tex("music")
	for i in SIGNS:
		var s := Sprite3D.new()
		s.texture = pic
		s.pixel_size = 0.028
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.visible = false
		s.set_meta("t", 9.0)
		add_child(s)
		signs.append(s)

func _player() -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	a.bus = Sfx.music()
	add_child(a)
	return a

func reset() -> void:
	list = []
	jam.clear()
	found = []
	tuned = -1
	song = ""
	mine_ = -1
	for d in decks: d.stop()
	for k in discs: discs[k].node.queue_free()
	discs.clear()
	for s in signs: s.visible = false

func _exit_tree() -> void: Tune.clear()

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"music": list = d
		"music_found": found = d
		"jam":
			if d[2] < 0: _ends(d[0])
			elif c.opt.others: _plays(d[0], d[1], d[2])
		_: return false
	return true

# ------------------------------------------------------------------ using things
func use(t: Dictionary, it: Dictionary) -> bool:
	var p = c.player
	if it.get("instrument", false):
		if t.has("id") and Data.blocks[t.id].has("use") and not p.crouching() and mine_ < 0: return false
		hold = 0.3
		p.use_wait = 0.05
		return true
	if t.has("id") and Data.blocks[t.id].get("use", "") == "music" and not p.crouching():
		var at := Vector3i(t.x, t.y, t.z)
		p.use_wait = 0.4
		p.hand_swing = 0.7
		var what: String = Data.base(t.id)
		if what == "record_player" and Tunes.record(it.get("id", "")) != "": _put(at, it.id)
		else:
			about = {"kind": what, "at": at}
			c.ui.open("music")
		return true
	if it.get("id", "") == "radio" and not t.has("id"):
		p.use_wait = 0.4
		about = {"kind": "carry"}
		c.ui.open("music")
		return true
	return false

func says(t: Dictionary, it: Dictionary) -> String:
	if it.get("instrument", false) and not (t.has("id") and Data.blocks[t.id].has("use")):
		return "Hold [key:RMB] Play" if mine_ < 0 else "Look up or down for other notes" + ("" if song == "" else ". You play along with %s" % Tunes.tune(song).name)
	if t.has("id"): return "[key:RMB] Play this record" if Data.base(t.id) == "record_player" and Tunes.record(it.get("id", "")) != "" else ""
	return "[key:RMB] Choose a station" if it.get("id", "") == "radio" else ""

func _put(at: Vector3i, v: Variant) -> void: Net.act("music_set", [at.x, at.y, at.z, v])

# ------------------------------------------------------------------ every frame
func step(dt: float) -> void:
	_listen(dt)
	_own(dt)
	var id := song if song != "" else "campfire"
	var now := floori((at_ if song != "" else fposmod(c.view.time, Tunes.length(id))) / Tunes.tick_time(id))
	for peer in jam.keys():
		jam[peer].t += dt
		if jam[peer].t > 5.0 or not _there(peer): _ends(peer)
	if now != tick:
		tick = now
		for peer in jam: _beat(peer, id)
	_shows(dt)

## Which song is loudest here, and fading over to it.
func _listen(dt: float) -> void:
	var best := ""
	var most := 0.0
	var since := 0.0
	for q in list:
		var far := 0.0
		var place := Vector3.ZERO
		var v: Variant
		if q[0] == "at":
			place = c.view.loc([q[1] + 0.5, q[2] + 0.4, q[3] + 0.5])
			far = place.distance_to(c.view.cam.position) / FAR
			v = q[4]
		else:
			if q[1] != c.me and (not c.opt.others or not _there(q[1])): continue
			place = _spot(q[1]) + Vector3(0, 1.0, 0)
			far = 0.12 if q[1] == c.me else place.distance_to(c.view.cam.position) / CARRIED
			v = q[2]
		var k := pow(maxf(0.0, 1.0 - far), 1.6) * (0.75 if q[0] == "with" else 1.0)
		if k <= 0.0: continue
		var what := [v, fposmod(c.view.time - q[5], Tunes.length(v))] if v is String else Tunes.on_air(int(v), c.view.time)
		if k > most + (0.08 if what[0] != song else 0.0): # the same one goes on when two are as loud
			most = k
			best = what[0]
			since = what[1]
			from = place
	loud = most
	var a := decks[side]
	if best != song:
		if best != "":
			var s := Tune.get_song(best)
			if s == null: # it is being made. The old one goes on until then, if there is one.
				best = ""
				most = 0.0
			else:
				side = 1 - side
				a = decks[side]
				a.stream = s
				a.volume_db = -60.0
				a.play(since)
		song = best
	if song != "":
		at_ = since
		hum -= dt
		if hum <= 0.0: # the clock of the sound and that of the world drift apart slowly
			hum = 5.0
			var off := absf(a.get_playback_position() - since)
			if minf(off, Tunes.length(song) - off) > 0.12: a.seek(since)
	for i in 2:
		var to := linear_to_db(maxf(0.0005, most * 0.55)) if i == side and song != "" else -70.0
		decks[i].volume_db = move_toward(decks[i].volume_db, to, dt * (70.0 / FADE if to < decks[i].volume_db else 90.0))
		if decks[i].volume_db < -66.0 and decks[i].playing: decks[i].stop()

## The player's own hands. The look goes from the feet to the sky over all heights.
func _own(dt: float) -> void:
	var p = c.player
	hold -= dt
	var it: Dictionary = p.held() if p.veh == "" and c.playing() else {}
	var on: bool = hold > 0.0 and it.get("instrument", false)
	said += dt
	if not on:
		if mine_ >= 0:
			mine_ = -1
			said_level = -1
			_ends(c.me)
			Net.act("music_jam", [-1])
		return
	if hold < 0.1 and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): hold = 0.3
	mine_ = clampi(int((p.pitch + 0.75) / 1.5 * Tunes.LEVELS), 0, Tunes.LEVELS - 1)
	if not jam.has(c.me) or jam[c.me].level != mine_ or jam[c.me].what != it.id: _plays(c.me, it.id, mine_)
	jam[c.me].t = 0.0
	if (mine_ != said_level and said > 0.13) or said > 2.0:
		said = 0.0
		said_level = mine_
		Net.act("music_jam", [mine_])

func _there(peer: int) -> bool: return peer == c.me or (c.ents.people.has(peer) and c.ents.people[peer].b == c.view.body and c.ents.people[peer].node.is_inside_tree())
func _body(peer: int) -> Avatar: return c.player.avatar if peer == c.me else c.ents.people[peer].node
func _spot(peer: int) -> Vector3: return c.player.l if peer == c.me else c.ents.people[peer].node.position

func _plays(peer: int, what: String, level: int) -> void:
	if not _there(peer): return
	var had: Dictionary = jam.get(peer, {})
	if had.is_empty() or had.what != what: jam[peer] = {"what": what, "level": level, "from": tick + 1, "t": 0.0}
	else:
		if had.level != level: had.from = tick + 1
		had.level = level
		had.t = 0.0
	_body(peer).play(what)

func _ends(peer: int) -> void:
	jam.erase(peer)
	if peer == c.me or c.ents.people.has(peer): _body(peer).play("")

## One half beat of one player.
func _beat(peer: int, id: String) -> void:
	var j: Dictionary = jam[peer]
	var since: int = posmod(tick - j.from, Tunes.TICKS)
	var l := Tunes.plays(j.what, id, tick, j.level, since)
	if l.is_empty(): return
	var at := _spot(peer)
	var far := 0.1 if peer == c.me else at.distance_to(c.view.cam.position) / JAM
	var k := pow(maxf(0.0, 1.0 - far), 1.6)
	var body := _body(peer)
	body.strum = 1.0
	if peer == c.me: c.player.rig.strum = 1.0
	if k <= 0.0: return
	var card := Tunes.instrument(j.what)
	for q in l:
		var a := notes[note_i]
		note_i = (note_i + 1) % notes.size()
		a.stream = Tune.voice(q[0] if q[0] is String else card.voice)
		a.pitch_scale = 1.0 if q[0] is String else pow(2.0, q[0] / 12.0)
		a.volume_db = linear_to_db(maxf(0.0005, k * q[1] * card.loud * 0.6))
		if q[2] > 0.0: get_tree().create_timer(q[2]).timeout.connect(a.play)
		else: a.play()
	if tick % 2 == 0 and far < 0.8: _sign(at + Vector3(0, 1.5, 0) + body.basis * Vector3(0.45, 0, -0.35) if peer != c.me or c.player.third else at + Vector3(0, 1.0, 0) + Basis(Vector3.UP, c.player.yaw) * Vector3(1.0, 0, -2.4), Color.from_hsv(fposmod(j.level * 0.11 + 0.05, 1.0), 0.45, 1.0))

# ------------------------------------------------------------------ what one sees
func _sign(at: Vector3, col: Color) -> void:
	for s in signs:
		if s.get_meta("t") < 1.7: continue
		s.position = at + Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12))
		s.modulate = col
		s.set_meta("t", 0.0)
		s.visible = true
		return

func _shows(dt: float) -> void:
	for s in signs:
		if not s.visible: continue
		var t: float = s.get_meta("t") + dt
		s.set_meta("t", t)
		s.position += Vector3(sin(t * 4.0) * 0.18, 0.55, 0) * dt
		s.modulate.a = smoothstep(0.0, 0.15, t) * smoothstep(1.7, 0.9, t)
		s.visible = t < 1.7
	_look -= dt
	if _look <= 0.0:
		_look = 0.9
		var places := {}
		for q in list:
			if q[0] == "at":
				var at := Vector3i(q[1], q[2], q[3])
				var o: Vector3 = c.view.loc([at.x + 0.5, at.y + 0.75, at.z + 0.5])
				if o.distance_to(c.view.cam.position) < 22.0: _sign(o, Color("#ffe2a8"))
				if q[4] is String: places[at] = true
			elif _there(q[1]) and (q[1] != c.me or c.player.third) and _spot(q[1]).distance_to(c.view.cam.position) < 18.0: _sign(_spot(q[1]) + Vector3(0.3, 1.2, 0), Color("#ffe2a8"))
		for at in places: if not discs.has(at): _disc(at)
		for at in discs.keys(): if not places.has(at): _undisc(at)
	for at in discs:
		var m: Dictionary = discs[at]
		var off := Vector3(-1.2, 0, 0.2) / 16.0
		m.node.transform = Transform3D(Basis(Vector3.UP, m.turn * PI / 2), c.view.loc([float(at.x), float(at.y), float(at.z)]) + Vector3(0.5, 0, 0.5)) * Transform3D(Basis(Vector3.UP, -c.view.time * 3.5), off) * Transform3D(Basis(), -off - Vector3(0.5, 0, 0.5))

func _disc(at: Vector3i) -> void:
	var w: GlobeWorld = c.view.here()
	var id := 0 if w == null else maxi(0, w.get_block(at.x, at.y, at.z))
	if id == 0 or Data.base(id) != "record_player": return
	var n := MeshInstance3D.new()
	n.mesh = Models.mesh(id, 0, w.light_near(at.x, at.y, at.z), "record_disc")
	n.material_override = c.view.mats[4]
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	discs[at] = {"node": n, "turn": Data.blocks[id].get("turn", 0)}
func _undisc(at: Vector3i) -> void:
	discs[at].node.queue_free()
	discs.erase(at)

# ------------------------------------------------------------------ the screen
func screens() -> Dictionary: return {"music": {"draw": _draw}}

func _now() -> Variant: ## what the piece on the screen plays: a station, a song or null
	for q in list:
		if about.kind == "carry":
			if q[0] == "with" and q[1] == c.me: return q[2]
		elif q[0] == "at" and Vector3i(q[1], q[2], q[3]) == about.at: return q[4]
	return null

func _pick(v: Variant) -> void:
	if about.kind == "carry":
		tuned = int(v)
		Net.act("music_carry", [tuned])
	else: _put(about.at, v)
	c.sfx.play("click", -8)
	c.ui.close()

func _draw() -> void:
	var v := Kit.col([], 8)
	var now: Variant = _now()
	if about.kind == "record_player":
		var w: GlobeWorld = c.view.here()
		var id := maxi(0, w.get_block(about.at.x, about.at.y, about.at.z)) if w else 0
		var full: bool = now != null or (id > 0 and Data.blocks[id].id.contains("~loaded"))
		if full: v.add_child(Kit.row([Kit.grow(Kit.label("Playing: %s" % Tunes.tune(now).name if now != null else "A record is on it.", 15)), Kit.button("Stop" if now != null else "Play", func(): _pick("stop" if now != null else "play"), now == null), Kit.button("Take it off", func(): _pick("out"))]))
		var had := {}
		for q in c.inv.slice(0, Game.INV): if q != null and Tunes.record(q[0]) != "": had[q[0]] = true
		for r in had: v.add_child(_line(r, Tunes.tune(Tunes.record(r)), func(): _pick(r)))
		if had.is_empty(): v.add_child(Kit.label("You carry no %srecord. Three can be made at a crafting table, the others lie in old chests or are sold in taverns." % ("other " if full else ""), 14, Kit.DIM, true))
	else:
		for i in Tunes.stations().size():
			var st: Dictionary = Tunes.stations()[i]
			var b := Kit.button(st.name, func(): _pick(i), now is int and now == i)
			b.custom_minimum_size = Vector2(190, 44)
			var t := Tunes.tune(Tunes.on_air(i, c.view.time)[0])
			v.add_child(Kit.row([b, Kit.grow(Kit.col([Kit.label(st.text, 14), Kit.label("Now: %s, %s" % [t.name, t.by], 12, Color(st.color))], 0))], 14))
		if now != null: v.add_child(Kit.button("Switch it off", func(): _pick(-1)))
	var s := HSlider.new()
	s.max_value = 1.0
	s.step = 0.05
	s.value = c.opt.music
	s.focus_mode = Control.FOCUS_NONE
	s.custom_minimum_size = Vector2(180, 24)
	s.value_changed.connect(func(x: float):
		c.change_option("music", x))
	v.add_child(Kit.row([Kit.grow(Kit.col([Kit.label("Music volume", 14), Kit.label("Only for you, also in the settings.", 12, Kit.DIM)], 0)), s], 12))
	var p := Kit.panel()
	v.custom_minimum_size.x = 500
	p.add_child(Kit.col([Kit.head({"radio": "Radio", "carry": "Radio in your hand", "record_player": "Record player"}[about.kind], 22)] + ([Kit.label("It plays as long as the radio is in your quick slots. People close to you hear it too.", 13, Kit.DIM, true)] if about.kind == "carry" else []) + [v, Kit.row([Kit.space(), Kit.button("Close", func(): c.ui.close())])], 12))
	c.ui.center(p)

func _line(item: String, t: Dictionary, f: Callable) -> Control:
	return Kit.row([Kit.icon(Tex.icon(item), 32), Kit.grow(Kit.col([Kit.label(t.name, 15), Kit.label("By " + t.by, 12, Kit.DIM)], 0)), Kit.button("Play", f, true)], 10)

# ------------------------------------------------------------------ the collection, in the journal
func pages() -> Array: return [["records", "Music", _page, found.size(), Tunes.ids().size()]] ## records, and below them the songs of old stones (part_songs.gd)

func _page() -> Control:
	var v := Kit.col([], 10)
	v.add_child(Kit.head("Records  %d / %d" % [found.size(), Tunes.ids().size()], 17))
	for st in Tunes.stations():
		v.add_child(Kit.head(st.name, 15, Color(st.color)))
		var r := Kit.row([], 8)
		for id in st.tunes:
			var t := Tunes.tune(id)
			var have: bool = id in found
			var p := Kit.panel(12, Kit.CARD)
			p.custom_minimum_size = Vector2(300, 64)
			p.add_child(Kit.col([Kit.label(t.name if have else "Not found yet", 15, Kit.TEXT if have else Kit.DIM), Kit.label("By " + t.by if have else "You may have heard it on the radio.", 12, Kit.DIM)], 2))
			r.add_child(p)
		v.add_child(r)
	v.add_child(Kit.label("Records lie in old chests and are sold in taverns. Three can be made at a crafting table. Spare ones are good to swap.", 13, Kit.DIM, true))
	if c.part("songs"): c.part("songs").page(v)
	return Kit.scroll(v, 0, 0)
