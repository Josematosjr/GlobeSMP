extends GameView
## The arena on the player's side: the flight around it before a match, choosing how to fight, the crowd's favour, the
## ring of fire, gifts, and the last picture of the winner. The rules: server/round_arena.gd, numbers and places: arena.gd,
## crowd, banners and fires: arena_props.gd.

const RED := Color("#E5534B")
const GOLD := Color("#FFC861")
const SIDE := [Color("#E5534B"), Color("#5AA9FF")] ## two teams
const FLIGHT := Arena.INTRO_TIME - Arena.COUNT_TIME

var ground: GDScript = Arena ## where it happens, as in the server's round

var world: ArenaProps
var bar: Control
var w := {} ## how the match stands: Round's _card()
var shown := [-1, -1] ## state and bout that were announced
var title := ["", "", 0.0, Color.WHITE] ## text, smaller text, when, colour
var slot := -1 ## of the hotbar: turning it chooses a kit while there is time
var third := -1 ## the camera the player had before the flight
var counted := 9
var fell := {} ## seat -> [place, yaw, when]
var salutes := {} ## seat -> when
var roar_at := 0.0
var orbit := 0.0
var stands := 0.0 ## seconds since the building is here

func setup() -> void:
	if world == null:
		world = _props()
		c.view.add_child(world)
		c.view.scene = _sky()
		bar = Control.new()
		c.ui.full(bar)
		add_child(bar)
		bar.draw.connect(_paint)
	for n in d.gifts: world.gift(n, d.gifts[n])
	_state(d.s)

func _props() -> ArenaProps: return ArenaProps.new()
func _sky() -> Dictionary: return {"planet": Data.planets[Data.planet_index.earth], "up": 0.035, "sun": Vector3(0.62, 0.60, 0.48).normalized()}

func done() -> void:
	c.view.scene = {}
	_aim(true)
	_pose_all(true)
	_own_eyes()
	c.player.hide_hand = false
	if world: world.queue_free()
	world = null

func pos(p: Vector3) -> Vector3: return c.view.loc(Stage.at(d.slot, p))
func me() -> Vector3: return Stage.local(d.slot, c.player.pos())
func up(i: int) -> bool: return i >= 0 and i < w.alive.size() and w.alive[i]
func choosing() -> bool: return w.get("choose", false) and w.state in [Arena.INTRO, Arena.BETWEEN] and my_seat() >= 0 and flight() >= 1.0 and not cup().get("places", {}).has(my_seat())
func flight() -> float: return clampf(1.0 - (left(w.ends) - Arena.COUNT_TIME) / FLIGHT, 0.0, 1.0) if w.get("state", -1) == Arena.INTRO else 1.0
func cup() -> Dictionary: return w.get("cup", {})
func duel() -> Array: return cup().rounds[cup().at[0]][cup().at[1]].slice(0, 2) if cup() and cup().at[0] < cup().rounds.size() else [] ## the two who fight now, in a tournament
func color(i: int) -> Color: return SIDE[w.team[i]] if w.mode == "teams" else (GOLD if i == my_seat() else Kit.TEXT)

# ------------------------------------------------------------------ news
func news(k: String, x: Dictionary) -> void:
	if world == null: return
	match k:
		"state": _state(x)
		"favour": w.favour = x.f
		"slain":
			w.left = x.left
			_love(0.35)
		"fell":
			fell[x.i] = [x.pos, x.yaw, c.now]
			w.alive[x.i] = false
			_love(0.8)
			var by: String = seat(x.by).get("name", str(x.name).capitalize()) if x.by >= 0 or x.name else "the fire"
			if x.i == my_seat(): c.player.pitch = -0.32 # from the box down to the sand
			if x.i == my_seat(): _say("You have fallen", "to %s" % by if x.by != x.i else "", RED)
			else: c.ui.tip("%s has fallen to %s." % [seat(x.i).get("name", ""), by])
		"gift":
			world.gift(x.n, x.g)
			_love(0.5)
			c.sfx.play("chime", -10, 1.3)
			if x.by < 0: return c.ui.tip("Thrown in: %s" % world.about(x.g[1])[1])
			c.ui.tip("The crowd loves %s and throws something down!" % ("you" if x.by == my_seat() else seat(x.by).get("name", "")))
		"taken":
			if x.i >= 0 and world.gifts.has(x.n):
				c.sfx.play("pop", -4)
				if x.i == my_seat(): c.ui.tip(world.about(x.what)[1])
			world.taken(x.n)
		"salute":
			salutes[x.i] = c.now
			_love(0.45)

func _love(k: float) -> void:
	world.cheer(k)
	if c.now < roar_at: return
	roar_at = c.now + 0.7
	c.sfx.play("cheer", lerpf(-22.0, -9.0, k), lerpf(0.9, 1.1, k))

func _say(t: String, more := "", col := Color.WHITE) -> void: title = [t, more, c.now, col]

func _state(x: Dictionary) -> void:
	w = x
	if shown == [int(w.state), int(w.bout)]: return
	var first: bool = shown[0] < 0
	shown = [int(w.state), int(w.bout)]
	match int(w.state):
		Arena.INTRO: counted = 9
		Arena.FIGHT:
			fell = {}
			c.player.slot = 0
			slot = 0
			if first: return
			_say("Fight!" if w.mode != "waves" else "Wave %d" % w.bout, ("The gates are open" if ground == Arena else "The house sends its people") if w.mode == "waves" else ("%s against %s" % duel().map(_name) if cup() else ""), RED)
			c.sfx.play("gong", -4)
			_love(0.6)
		Arena.BETWEEN:
			slot = c.player.slot
			for n in world.gifts.keys(): world.taken(n)
			_love(0.9)
			world.wave = 0.0
			_say(_winners() if w.mode != "waves" else str(w.note), "Next round in a moment" if not cup() or w.wins.max() > 0 else "%s: %s against %s" % ([Cup.title(cup())] + duel().map(_name)), GOLD)
		Arena.END:
			for n in world.gifts.keys(): world.taken(n)
			_love(1.0)
			world.wave = 0.0
			if w.won: c.sfx.play("gong", -2, 1.4)
			_say(_winners() if w.mode != "waves" else ("Glory!" if w.won else "You are beaten"), "" if w.mode != "waves" else "%d of %d waves" % [w.bout if w.won else w.bout - 1, w.goal], GOLD if w.won else RED)
			for i in w.won: world.petals(_where(i))

func _name(i: int) -> String: return "you" if i == my_seat() else str(seat(i).get("name", ""))
func _winners() -> String:
	if cup() and w.state == Arena.END:
		var first: Variant = cup().places.find_key(1)
		return "You win the tournament!" if first == my_seat() else "%s wins the tournament" % seat(first).get("name", "")
	if w.won.is_empty(): return "Nobody is left standing"
	if w.mode == "teams": return "%s wins" % ["Red", "Blue"][w.team[w.won[0]]]
	return "Victory!" if w.won[0] == my_seat() else "%s wins" % seat(w.won[0]).get("name", "")

# ------------------------------------------------------------------ every frame
func step(dt: float) -> void:
	if world == null or w.is_empty(): return
	world.position = pos(Vector3.ZERO)
	world.step(dt, clampf(0.12 + 0.003 * float(w.favour.max() if w.favour else 0), 0.0, 0.4) if w.state == Arena.FIGHT else 0.35)
	world.fly(c.view.time)
	if stands < 1.0:
		var mid := Stage.at(d.slot, Vector3.ZERO)
		if c.view.core(Data.planets[Station.body()].id).get_block(floori(mid[0]), floori(mid[1]), floori(mid[2])) > 0: stands += dt
	var sec: float = c.view.time - w.began
	world.close_in(ground.ring(sec) if w.state == Arena.FIGHT and w.mode != "waves" and sec > ground.RING_AFTER - 4.0 else 0.0)
	if w.state == Arena.INTRO and flight() >= 1.0:
		var n := ceili(left(w.ends))
		if n < counted and n > 0:
			counted = n
			_say(str(n), "", Color.WHITE)
			c.sfx.play("thud", -6, 0.8 + 0.1 * (3 - n))
	if choosing() and c.player.slot != slot:
		if slot >= 0 and c.player.slot < ground.KITS.size(): do("kit", [ground.KITS[c.player.slot].id])
		slot = c.player.slot
	_pose_all(false)
	c.player.hide_hand = not up(my_seat()) and (not cup().is_empty() or w.state == Arena.FIGHT) # whoever looks on holds nothing
	bar.queue_redraw()

func _where(i: int) -> Vector3:
	if i == my_seat(): return me()
	var p: Dictionary = c.ents.people.get(int(seat(i).get("peer", 0)), {})
	return Stage.local(d.slot, p.pos) if p else Vector3(0.5, 1, 0.5)

func _best_ones() -> Array: return w.won ## seats that throw their arms up at the end
## Somebody who plays to the crowd or has won throws the arms up.
func _pose_all(off: bool) -> void:
	for i in round_.get("seats", []).size():
		var a: Avatar = c.player.avatar if i == my_seat() else c.ents.people.get(int(seat(i).get("peer", 0)), {}).get("node")
		if a == null: continue
		var t: float = c.now - salutes.get(i, -9.0)
		var k := clampf(minf(t, Arena.SALUTE - t) * 6.0, 0.0, 1.0)
		if not off and w.get("state", -1) == Arena.END and i in _best_ones(): k = 1.0
		if off or k <= 0.0:
			if a.extra.has("won"): a.extra = {}
			continue
		var beat := sin(c.now * 9.0) * 0.18
		a.extra = {"won": Vector3.ZERO, "arm_r": Vector3(1.9 + beat, 0, 0.2) * k, "arm_l": Vector3(1.7 - beat, 0, -0.45) * k, "head": Vector3(0.28, 0, 0) * k}

## Before the land is drawn: the flight around the arena, and round the winner at the end. Otherwise it is the player's own.
func camera(dt: float) -> void:
	if world == null or w.is_empty(): return
	var cam: Camera3D = c.view.cam
	_aim(not (w.state == Arena.INTRO and flight() < 1.0 or w.state == Arena.END and w.won))
	if w.state == Arena.INTRO and flight() < 1.0:
		_look_on()
		var k := smoothstep(0.0, 1.0, flight())
		var eye: Array = ground.flight(k)
		cam.transform = Transform3D(Basis(), pos(eye[0])).looking_at(pos(eye[1]))
		cam.fov = lerpf(72.0, 60.0, k)
	elif w.state == Arena.END and w.won:
		_look_on()
		orbit += dt * 0.35
		var i: int = w.won[int(orbit / 1.4) % w.won.size()]
		var p := pos(_where(i))
		var a: float = orbit + 0.4 + PI + (c.player.yaw if i == my_seat() else float(c.ents.people.get(int(seat(i).get("peer", 0)), {}).get("yaw", 0.0))) # from the front
		cam.transform = Transform3D(Basis(), p + Vector3(sin(a) * 4.2, 1.1, cos(a) * 4.2)).looking_at(p + Vector3(0, 1.45, 0))
		cam.fov = 52.0
	else: _own_eyes()

## Without a crosshair and what stands around it while the camera flies.
func _aim(on: bool) -> void: for n in [c.ui.cross, c.part("combat").mark]: n.modulate.a = float(on)

func _look_on() -> void:
	if third >= 0: return
	third = c.player.third
	c.player.third = 1
func _own_eyes() -> void:
	if third < 0: return
	c.player.third = third
	third = -1

# ------------------------------------------------------------------ keys and hints
func bag() -> bool: return up(my_seat()) and w.state == Arena.FIGHT
func place() -> Array: return [Games.info(round_.game).name, Cup.title(cup()) if cup() else "Wave %d of %d" % [maxi(1, w.bout), w.goal] if w.mode == "waves" else "Round %d, first to %d" % [maxi(1, w.bout), w.goal], "", ""] if w else [Games.info(round_.game).name, "", "", ""]
func key(k: Key) -> bool:
	if k == KEY_F:
		if up(my_seat()) and w.state == Arena.FIGHT and c.now - salutes.get(my_seat(), -99.0) > Arena.SALUTE_AGAIN: do("salute")
		return true
	return false
func says(_t: Dictionary, _i: Dictionary) -> String:
	if w.is_empty() or w.state != Arena.FIGHT or not up(my_seat()): return " "
	return "[key:F] Play to the crowd" if w.favour[my_seat()] >= 55 and c.now - salutes.get(my_seat(), -99.0) > Arena.SALUTE_AGAIN else ""
func marks() -> Array:
	var out := []
	if world: for n in world.gifts:
		var g: Array = world.gifts[n].get_meta("g")
		out.append({"name": world.about(g[1])[1], "at": pos(g[0] + Vector3(0, 1.4, 0)), "dist": g[0].distance_to(me()), "color": Color(world.about(g[1])[0]), "sign": "box"})
	return out

# ------------------------------------------------------------------ over the picture
func _paint() -> void:
	if w.is_empty(): return
	var s := bar.size
	var mid := _mid
	if w.state == Arena.INTRO and (flight() < 1.0 or stands < 0.5):
		_film(s, ground.TITLE, {"ffa": "All against all", "teams": "Red against blue", "cup": "Tournament", "waves": "Together against %s" % ground.HOST}[w.mode])
		return
	if w.state != Arena.END: _heads(s, mid)
	var sec: float = c.view.time - w.began
	if w.state == Arena.FIGHT:
		if w.mode == "waves": mid.call("%d left" % w.left, s.x / 2, 146, 17, Kit.TEXT)
		elif sec > ground.RING_AFTER - 5.0: mid.call("The fire closes in", s.x / 2, 146, 18, Kit.WARM.lerp(RED, 0.5 + 0.5 * sin(c.now * 5.0)))
		var i := my_seat()
		if up(i): _favour(Rect2(s.x / 2 - 110, s.y - 104, 220, 7), float(w.favour[i]), mid)
		elif i >= 0: mid.call(_when(i), s.x / 2, s.y - 60, 17, Kit.DIM)
	if choosing(): _kits(s, mid)
	if cup() and (not up(my_seat()) or w.state != Arena.FIGHT): _bracket(Vector2(28, 150))
	_shout(s, 0.34 if w.state != Arena.END else 0.26)

## Words in the middle, with an edge.
func _mid(t: String, x: float, y: float, px: int, col: Color, font: Font = Kit.bold()) -> void:
	var wide := font.get_string_size(Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	bar.draw_string_outline(font, Vector2(x - wide / 2, y), Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(5, px / 7), Color(0.02, 0.01, 0.02, 0.8 * col.a))
	bar.draw_string(font, Vector2(x - wide / 2, y), Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

## While the camera flies: as in a film, with the name of the place.
func _film(s: Vector2, big: String, small: String) -> void:
	var k := smoothstep(0.0, 0.12, flight()) * (1.0 - smoothstep(0.9, 1.0, flight())) if stands >= 0.5 else 1.0
	for y in [0.0, s.y - s.y * 0.1 * k]: bar.draw_rect(Rect2(0, y, s.x, s.y * 0.1 * k), Color(0.01, 0.01, 0.015))
	bar.draw_rect(Rect2(Vector2.ZERO, s), Color(0.01, 0.01, 0.015, 1.0 - smoothstep(0.0, 0.1, flight()) * smoothstep(0.4, 1.0, stands))) # until everything stands
	_mid(big, s.x / 2, s.y * 0.44, 58, Color(GOLD, k), Kit.wide())
	_mid(small, s.x / 2, s.y * 0.44 + 40, 21, Color(1, 1, 1, k))

## What was announced last (_say), large and only for a moment.
func _shout(s: Vector2, high: float) -> void:
	var t: float = c.now - title[2]
	var long := 0.9 if str(title[0]).length() == 1 else 2.6
	if title[0] != "" and t < long:
		var a := clampf(minf(t * 8.0, (long - t) * 3.0), 0.0, 1.0)
		var px := int(lerpf(96.0, 64.0, 1.0 - pow(1.0 - clampf(t * 5.0, 0.0, 1.0), 3.0)))
		px = mini(px, int(px * s.x * 0.6 / Kit.wide().get_string_size(Words.say(str(title[0]).to_upper()), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x))
		var y := s.y * high
		_mid(str(title[0]).to_upper(), s.x / 2, y, px, Color(title[3], a), Kit.wide())
		if title[1]: _mid(title[1], s.x / 2, y + 38, 20, Color(1, 1, 1, a))

func _when(i: int) -> String:
	if w.mode == "waves": return "You fight again in the next wave"
	if not cup() or i in duel(): return "You fight again in the next round"
	return "You came in place %d" % cup().places[i] if cup().places.has(i) else "Your next duel comes soon"

## The tournament: a column for each round, the duel of now in gold, whoever lost in grey.
func _bracket(at: Vector2) -> void:
	var f := Kit.bold()
	var x: Dictionary = cup()
	var size := Vector2(132, 46)
	bar.draw_string_outline(f, at - Vector2(0, 12), Words.say(Cup.title(x)), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color(0.02, 0.01, 0.02, 0.8))
	bar.draw_string(f, at - Vector2(0, 12), Words.say(Cup.title(x)), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, GOLD)
	for n in x.rounds.size(): for k in x.rounds[n].size():
		var e: Array = x.rounds[n][k]
		var r := Rect2(at + Vector2(n * (size.x + 14), k * (size.y + 8) + n * 27), size)
		var now: bool = n == x.at[0] and k == x.at[1]
		bar.draw_rect(r, Color(Kit.BG, 0.85))
		bar.draw_rect(r, GOLD if now else Color(Kit.LINE, 0.7), false, 2.0 if now else 1.0)
		for j in 2:
			var i: int = e[j]
			var lost: bool = i >= 0 and e[2] >= 0 and e[2] != i
			var y := r.position.y + 18 + j * 19
			if i >= 0: bar.draw_texture_rect(GameView.face(c, seat(i)), Rect2(r.position.x + 7, y - 13, 16, 16), false, Color(0.4, 0.38, 0.42) if lost else Color.WHITE)
			bar.draw_string(f, Vector2(r.position.x + 30, y), Words.say(str(seat(i).get("name", "")) if i >= 0 else "rests"), HORIZONTAL_ALIGNMENT_LEFT, size.x - 36, 14, Color(Kit.DIM, 0.55) if lost or i < 0 else (GOLD if e[2] == i or i == my_seat() else Kit.TEXT))

## Everybody who fights, with what they have won.
func _heads(s: Vector2, mid: Callable) -> void:
	var n: int = round_.seats.size()
	var list := range(n).filter(func(i): return seat(i).state != "out" and i < w.team.size())
	if cup(): list = duel()
	if w.mode == "teams": list.sort_custom(func(a, b): return w.team[a] < w.team[b] or w.team[a] == w.team[b] and a < b)
	var wide := 62.0
	var x: float = s.x / 2 - (list.size() - 1) * wide / 2
	for i in list:
		var on: bool = up(i) or w.state == Arena.INTRO or not cup().is_empty() and w.state == Arena.BETWEEN
		var r := Rect2(x - 17, 42, 34, 34)
		bar.draw_rect(r.grow(2), Color(color(i), 1.0 if on else 0.3))
		bar.draw_texture_rect(GameView.face(c, seat(i)), r, false, Color.WHITE if on else Color(0.3, 0.28, 0.32))
		if not on:
			bar.draw_line(r.position + Vector2(6, 6), r.end - Vector2(6, 6), RED, 3.0)
			bar.draw_line(r.position + Vector2(28, 6), r.position + Vector2(6, 28), RED, 3.0)
		if w.mode != "waves": for k in w.goal: bar.draw_circle(Vector2(x + (k - (w.goal - 1) / 2.0) * 9.0, 85), 3.2, GOLD if k < w.wins[i] else Color(1, 1, 1, 0.22))
		elif w.fells[i]: mid.call(str(w.fells[i]), x, 95, 13, GOLD)
		x += wide

func _favour(r: Rect2, v: float, mid: Callable) -> void:
	bar.draw_rect(r.grow(2), Color(0.03, 0.02, 0.05, 0.75))
	bar.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(v / Arena.GIFT, 0.0, 1.0), r.size.y)), GOLD.lerp(Color.WHITE, 0.4 * float(v > 80.0) * (0.5 + 0.5 * sin(c.now * 9.0))))
	mid.call("Favour of the crowd", r.get_center().x, r.position.y - 7, 12, Color(1, 1, 1, 0.75))

func _kits(s: Vector2, mid: Callable) -> void:
	var n: int = ground.KITS.size()
	var size := Vector2(118, 104)
	var x: float = s.x / 2 - (size.x + 8) * n / 2 + 4
	var y := s.y - 188
	var mine: String = w.kits[my_seat()]
	mid.call("How do you want to fight?", s.x / 2, y - 16, 19, Kit.TEXT)
	for i in n:
		var k: Dictionary = ground.KITS[i]
		var on: bool = k.id == mine
		var r := Rect2(x, y - (6 if on else 0), size.x, size.y)
		bar.draw_rect(r, Color(0.16, 0.05, 0.06, 0.92) if on else Color(Kit.BG, 0.82))
		bar.draw_rect(r, GOLD if on else Color(Kit.LINE, 0.7), false, 2.0 if on else 1.0)
		bar.draw_texture_rect(Tex.icon(k.icon), Rect2(r.position + Vector2(size.x / 2 - 26, 10), Vector2(52, 52)), false)
		mid.call(k.name, r.get_center().x, r.position.y + 82, 15, Kit.TEXT if on else Kit.DIM)
		bar.draw_string(Kit.bold(), r.position + Vector2(7, 17), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD if on else Kit.DIM)
		if on: mid.call(k.text, s.x / 2, y + size.y + 26, 16, Kit.TEXT)
		x += size.x + 8
