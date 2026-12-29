class_name OrbitBoard
extends Node3D
## A game at a table as everybody nearby sees it: the table if it folds out, stools, the crew that plays along, the
## cards in all hands and on the table, whose turn it is, and what people do with their hands. part_games.gd makes one
## for every game the server tells about ("board"). The own hand and keys are added by game_orbit.gd.

const TOP := 0.745 ## height of the table
const FAN := Vector3(-0.06, 1.0, -0.4) ## the cards in somebody's hand, seen from their chair
const PILE := Vector3(0.3, TOP, 0.0)
const DECK := Vector3(-0.3, TOP, 0.0)
const LEAST := 0.006 ## the lowest card of the pile lies this high over the table
const THICK := 0.003 ## and every other one this much higher, or they shine through each other
const LEFT := 8 ## cards of the pile that are drawn

var c ## the client
var d := {} ## what the server's GameSeats said: id, at, phase, seats, now
var deck := OrbitDeck.new()
var people := {} ## chair -> {"node": Avatar of the crew or null, "stool", "name", "count", "act", "t"}
var mine := -1 ## the own chair, whose cards are drawn by game_orbit.gd
var table: MeshInstance3D
var marker: MeshInstance3D ## glows in front of whoever's turn it is
var signs := OrbitSigns.new() ## what the last move did
var top := 0 ## number of the uppermost card of the pile
var early := -1 ## the own card that is on its way before the server has said yes
var later: Array = [] ## [seconds, what to do then]: signs wait until the card lies there
var visits: Array = [] ## chairs the light in front of the players goes to, one after the other: [seconds, chair, skipped]
var seen := {} ## the newest state that was drawn
var turned := 0.0
var bubbles: Array = []

func setup() -> void:
	add_child(deck)
	if d.at.prop:
		table = MeshInstance3D.new()
		table.mesh = Models.mesh(Data.bid("game_table"), 0, _light())
		table.material_override = c.view.mats[4]
		table.position = Vector3(-1, 0, -1)
		add_child(table)
	marker = _glow(0.8, 0.86, 0.75)
	marker.visible = false
	add_child(signs)
	signs.setup(self)
	take(d)

func _light() -> Vector2:
	var w: GlobeWorld = c.view.here()
	return w.light_near(int(floor(d.at.x)), int(floor(d.at.y)) + 1, int(floor(d.at.z))) if w else Vector2.ONE

## Part of a flat ring that shines, lying on the table.
func _glow(r0: float, r1: float, angle: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := maxi(8, int(angle * 10))
	for i in n:
		var a := -angle / 2 + angle * i / n
		var b := -angle / 2 + angle * (i + 1) / n
		var p := [Vector3(sin(a) * r0, 0, cos(a) * r0), Vector3(sin(a) * r1, 0, cos(a) * r1), Vector3(sin(b) * r1, 0, cos(b) * r1), Vector3(sin(b) * r0, 0, cos(b) * r0)]
		for k in [0, 1, 2, 0, 2, 3]: st.add_vertex(p[k])
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position.y = TOP + 0.004
	add_child(m)
	return m

# ------------------------------------------------------------------ places
static func at_chair(i: int) -> Transform3D:
	var a := i * TAU / GameSeats.CHAIRS
	return Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * GameSeats.FAR)

static func flat(at: Vector3, turn: float, up := true) -> Transform3D: return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -PI / 2 if up else PI / 2), at)

## Card i of n in the hand of somebody else.
func in_hand(chair: int, i: int, n: int) -> Transform3D:
	var x := i - (n - 1) / 2.0
	var step_ := minf(0.2, 1.0 / maxf(1.0, n))
	var b := Basis(Vector3.RIGHT, -0.3) * Basis(Vector3.BACK, -x * step_)
	return at_chair(chair) * Transform3D(b.scaled(Vector3.ONE * 0.8), FAN + b * Vector3(0, 0.11, 0) + Vector3(0, 0, x * 0.003))

## The seat number of the game -> chair.
func chair_of(i: int) -> int: return int(d.seats[i].chair) if i >= 0 and i < d.seats.size() else 0
func seat_at(chair: int) -> Dictionary:
	for q in d.seats: if int(q.chair) == chair: return q
	return {}
static func before(chair: int) -> Vector3: return at_chair(chair) * Vector3(0, TOP + 0.52, -0.6) ## where one sees it without looking up
func head(chair: int) -> Vector3: return at_chair(chair) * Vector3(0, 1.42, 0)

# ------------------------------------------------------------------ the server tells
func msg(x: Dictionary) -> void:
	match x.k:
		"set": take(x)
		"now":
			d.now = x.d
			_cards(x.d)
		"emote": act(int(x.chair), Games.EMOTES[int(x.n)][0], Games.EMOTES[int(x.n)][1])

func take(x: Dictionary) -> void:
	d = x
	var here := {}
	for q in d.seats:
		if q.state == "out" and int(d.phase) != Games.LOBBY: continue
		here[int(q.chair)] = true
		_person(int(q.chair), q)
	for i in people.keys(): if not here.has(i): _away(i)
	if d.now.is_empty(): _clear()
	else: _cards(d.now)

func _person(chair: int, q: Dictionary) -> void:
	if people.has(chair) and people[chair].id != q.id: _away(chair)
	if not people.has(chair):
		var m := {"id": q.id, "node": null, "t": 9.0, "act": ""}
		m.stool = MeshInstance3D.new()
		m.stool.mesh = Models.mesh(Data.bid("game_table"), 0, _light(), "game_stool")
		m.stool.material_override = c.view.mats[4]
		m.stool.transform = at_chair(chair).translated_local(Vector3(-0.5, 0, -0.5))
		add_child(m.stool)
		m.label = _text("", 28)
		m.tick = Sprite3D.new() # over the place while people gather: ready or not
		OrbitSigns._plain(m.tick)
		m.tick.visible = false
		add_child(m.tick)
		people[chair] = m
	var p: Dictionary = people[chair]
	var alone: bool = q.bot or q.state == "away"
	if alone and p.node == null: # nobody's own body sits there
		var a := Avatar.new()
		a.background = true
		add_child(a)
		a.wear(GameView.look_of(q))
		a.transform = at_chair(chair).translated_local(Vector3(0, 0.03, 0))
		p.node = a
	elif not alone and p.node:
		p.node.queue_free()
		p.node = null
	p.name = q.name
	p.ready = q.get("ready", true)
	p.peer = int(q.peer)

func _text(t: String, px: int) -> Label3D:
	var l := Label3D.new()
	l.render_priority = 2
	l.outline_render_priority = 1
	l.text = t
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.0042
	l.font_size = px
	l.outline_size = 8
	l.font = Kit.bold()
	l.no_depth_test = false
	add_child(l)
	return l

func _away(chair: int) -> void:
	var p: Dictionary = people[chair]
	for k in ["node", "stool", "label", "tick"]: if p[k]: p[k].queue_free()
	if c.ents.people.has(p.get("peer", 0)): c.ents.people[p.peer].node.playing = false
	people.erase(chair)
	for k in deck.cards.keys(): if k.begins_with("h%d:" % chair): deck.drop(k)

func _clear() -> void:
	deck.cards.clear()
	deck.moving = true
	seen = {}
	top = 0
	marker.visible = false
	signs.visible = false
	later.clear()
	visits.clear()
	early = -1

# ------------------------------------------------------------------ cards
func _cards(n: Dictionary) -> void:
	if not n.has("counts"): return
	var ev: Array = n.get("ev", [])
	var was := seen
	if seen.is_empty() or ev.any(func(e): return e[0] == "deal"): # a new round: everything is dealt from the deck
		_clear()
		was = {}
		for i in 5: deck.put("deck%d" % i, -1, flat(DECK + Vector3(0, LEAST + i * 0.006, 0), 0.1 * sin(i * 2.0), false))
		deck.put("p0", int(n.top), on_pile(0, 0))
		signs.stand(n)
	for e in ev:
		match e[0]:
			"play":
				var i := chair_of(e[1])
				if i == mine and early == int(e[2]): early = -1 # it is on its way already
				else:
					take_back()
					_lay(int(e[2]), _taken(i))
				act(i, "play")
			"draw", "caught": act(chair_of(e[1]), "draw")
			"call": act(chair_of(e[1]), "call", "Last Light!")
	for i in n.counts.size():
		var chair := chair_of(i)
		if chair == mine: continue
		var gone: bool = d.seats[i].state == "out"
		var many: int = 0 if gone else mini(14, int(n.counts[i]))
		var open: Array = n.last.hands[i] if n.get("last", {}).has("hands") and not gone else []
		for k in 15:
			var key := "h%d:%d" % [chair, k]
			if k < many:
				var shown: int = open[k] if k < open.size() else 54
				deck.put(key, shown, _open(chair, k, many) if open else in_hand(chair, k, many), {"from": from_deck(), "arc": 0.25, "wait": k * 0.12 if was.is_empty() else (0.1 + 0.16 * maxi(0, k - int(was.counts[i])) if not deck.cards.has(key) else 0.0)})
			elif deck.cards.has(key): deck.drop(key)
	if was: _show(ev, n, was)
	seen = n
	marker.visible = n.get("last", {}).is_empty()

# ------------------------------------------------------------------ the pile
## Card n of the pile while the uppermost one is number `top_`. No two that are drawn lie at the same height.
static func on_pile(n: int, top_: int) -> Transform3D:
	return flat(PILE + Vector3(sin(n * 5.1) * 0.02, LEAST + (n - maxi(0, top_ - LEFT + 1)) * THICK, cos(n * 3.3) * 0.02), sin(n * 2.3) * 0.5)

func _lay(card: int, from: Transform3D) -> void:
	top += 1
	deck.put("p%d" % top, card, on_pile(top, top), {"from": from, "arc": 0.18, "speed": 2.6})
	_settle()

## The oldest go, and the others sink by as much.
func _settle() -> void:
	for k in deck.cards.keys():
		if not k.begins_with("p"): continue
		var n := int(k.substr(1))
		if n <= top - LEFT or n > top: deck.drop(k)
		else: deck.lift(k, on_pile(n, top).origin.y)

## The own card leaves the hand at once, from where it is seen. The server's word follows, or take_back() after a while.
func play_early(card: int, from: Transform3D) -> void:
	early = card
	_lay(card, from)

func take_back() -> void:
	if early < 0: return
	early = -1
	top -= 1
	_settle()

func _then(wait: float, what: Callable) -> void: later.append([wait, what])

## The signs of a move come one after the other, once its card lies on the pile.
func _show(ev: Array, n: Dictionary, was: Dictionary) -> void:
	var t := deck.rest("p%d" % top) * 0.85 if ev.any(func(e): return e[0] == "play") else 0.0
	visits = []
	var l := OrbitSigns.read(ev, n, was)
	for x in l:
		var same := l.filter(func(y): return y.k != x.k and y.k in ["draw", "skip"] and y.seat == x.seat) if x.k in ["draw", "skip"] else []
		if x.k == "draw" and same: continue # one sign says both
		if same: x.n = same[0].n
		_then(t, signs.show_.bind(x))
		if x.k == "skip": visits.append([0.75, chair_of(x.seat), true])
		if x.k in ["world", "way"]: t += 0.3
	if t > 0.0: visits.push_front([t, chair_of(was.get("turn", n.turn)), false])
	_then(t, signs.agree.bind(n))

## At the end of a round everybody lays down what they still have.
func _open(chair: int, i: int, n: int) -> Transform3D:
	return at_chair(chair) * flat(Vector3((i - (n - 1) / 2.0) * minf(0.13, 0.75 / n), TOP + 0.005 + i * 0.002, -GameSeats.FAR + 0.78), 0)

static func from_deck() -> Transform3D: return flat(DECK + Vector3(0, 0.05, 0), 0, false)
func _taken(chair: int) -> Transform3D:
	if chair == mine and get_meta("own", null) is Transform3D: return get_meta("own")
	return in_hand(chair, 0, 1)

# ------------------------------------------------------------------ what people do
func act(chair: int, what: String, says := "") -> void:
	if people.has(chair):
		people[chair].act = what
		people[chair].t = 0.0
	if says == "": return
	var l := _text(says, 40)
	l.modulate = Color("#FFC46B") if what == "call" else Color.WHITE
	l.no_depth_test = true
	l.render_priority = 5
	bubbles.append({"node": l, "chair": chair, "t": 0.0})
	l.visible = chair != mine or c.player.third > 0 # one doesn't read what is over one's own head
	c.sfx.play("pop", -10, 1.2)

func body_of(chair: int) -> Avatar:
	var p: Dictionary = people.get(chair, {})
	if p.is_empty(): return null
	if p.node: return p.node
	if chair == mine: return c.player.avatar
	return c.ents.people[p.peer].node if c.ents.people.has(p.peer) else null

func step(dt: float) -> void:
	position = c.view.loc([d.at.x, d.at.y, d.at.z])
	visible = c.view.body == int(d.at.b)
	if not visible: return
	var n: Dictionary = seen
	var turn := chair_of(n.turn) if n.has("turn") else -1
	for i in people:
		var p: Dictionary = people[i]
		p.t += dt
		var a := body_of(i)
		if a:
			a.playing = true
			a.playing_act = p.act if p.t < 1.6 else ""
			a.playing_t = p.t
			a.has_cards = n.has("counts")
		if p.node: # the crew looks at whoever plays, or at the cards
			var to := 0.0
			var down := -0.42
			if turn >= 0 and turn != i and fmod(turned + i * 1.7, 5.0) < 3.0:
				var v: Vector3 = at_chair(i).affine_inverse() * head(turn)
				to = clampf(atan2(-v.x, -v.z), -1.1, 1.1)
				down = -0.12
			p.node.distance = p.node.global_position.distance_to(c.view.cam.global_position)
			p.node.animate(dt, Avatar.SIT, down, {"head": to})
		var count := -1
		for k in d.seats.size(): if int(d.seats[k].chair) == i and n.has("counts") and k < n.counts.size(): count = int(n.counts[k])
		p.label.visible = i != mine
		p.label.position = at_chair(i) * Vector3(0, TOP + 0.09, -0.68) # a name plate on the edge of the table
		p.label.pixel_size = clampf(p.label.global_position.distance_to(c.view.cam.global_position) * 0.0016, 0.0018, 0.0042)
		p.label.modulate = Color("#FFC46B") if i == turn else Color(0.92, 0.95, 1.0)
		var t: String = (p.name if p.node else "") + ("   %d" % count if count >= 0 else "")
		p.tick.visible = int(d.phase) == Games.LOBBY and i != mine
		if p.tick.visible:
			OrbitDeck.picture(p.tick, "ready" if p.ready else "wait", 0.26 if p.ready else 0.26 + 0.03 * sin(turned * 5.0))
			p.tick.position = before(i)
			p.label.modulate = Color(0.55, 0.95, 0.6) if p.ready else Color("#FFC46B")
			if mine < 0: t = (t + "   " if t else "") + ("Ready" if p.ready else "Not ready") # whoever sits here reads it in the panel
		if p.label.text != t: p.label.text = t
	turned += dt
	for b in bubbles:
		b.t += dt
		b.node.position = before(b.chair) + Vector3(0, 0.3 + 0.12 * ease(minf(b.t, 1.0), 0.3), 0)
		b.node.modulate.a = clampf(3.0 - b.t, 0.0, 1.0)
		b.node.outline_modulate.a = b.node.modulate.a
		if b.t > 3.0: b.node.queue_free()
	bubbles = bubbles.filter(func(b): return b.t <= 3.0)
	for l in later.duplicate():
		l[0] -= dt
		if l[0] <= 0.0:
			later.erase(l)
			l[1].call()
	if n.has("turn"):
		var skips := false
		var goes := turn
		if visits:
			visits[0][0] -= dt
			goes = visits[0][1]
			skips = visits[0][2]
			if visits[0][0] <= 0.0: visits.pop_front()
		marker.rotation.y = lerp_angle(marker.rotation.y, at_chair(goes).basis.get_euler().y, 1.0 - exp(-9.0 * dt))
		marker.material_override.albedo_color = Color(Color("#FF5A4A") if skips else Color("#FFC46B"), 0.6 + 0.35 * sin(turned * 5.0))
	signs.step(dt)
	deck.step(dt)

func done() -> void:
	for i in people.keys(): _away(i)
	c.player.avatar.playing = false
	queue_free()
