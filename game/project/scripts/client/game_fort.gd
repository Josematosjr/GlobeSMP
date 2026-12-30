extends "res://scripts/client/game_arena.gd"
## A siege on the player's side: the flight over the ship and the walls, the banner that goes up and down, how long it still
## takes, choosing weapons while one waits. The rules: server/round_fort.gd, numbers and places: fort.gd, what stands there:
## fort_props.gd. Announcements, kits and salutes are those of the Colosseum.

const COLOR := [Color("#FF8A4A"), Color("#5AA9FF")] ## attackers, defenders
const FLY := Fort.INTRO

var hud := {"h": 0.0, "in": [0, 0], "left": [0, 0]}
var steps := 0 ## thirds of the banner that were announced

func setup() -> void:
	ground = Fort
	if d.get("land", {}).is_empty(): return
	PersonBeast.crest = d.land.flags.crests[1]
	d.gifts = {}
	var fresh := world == null
	super()
	if fresh: (world as FortProps).put_up(d.land)

func _props() -> ArenaProps: return FortProps.new()
func _sky() -> Dictionary: # low and warm, from behind the attackers
	var o := Vector3(d.land.out.x, 0, d.land.out.y)
	return {"planet": Data.planets[Data.planet_index.oruna if d.land.keep else Data.planet_index.earth], "up": 0.03, "sun": (o * 0.62 + Vector3(-o.z, 0, o.x) * 0.5 + Vector3(0, 0.6, 0)).normalized()}

func side(i: int) -> int: return w.team[i] if i >= 0 and i < w.get("team", []).size() else -1
func up(i: int) -> bool: return i >= 0 and i < w.up.size() and w.up[i]
func flight() -> float: return clampf(1.0 - (left(w.ends) - Fort.COUNT) / FLY, 0.0, 1.0) if w.get("state", -1) == Fort.FLY else 1.0
func choosing() -> bool: return my_seat() >= 0 and flight() >= 1.0 and (w.state == Fort.FLY or w.state == Fort.FIGHT and not up(my_seat()))
func cup() -> Dictionary: return {}
func color(i: int) -> Color: return COLOR[maxi(0, side(i))]
func _best_ones() -> Array: return range(w.team.size()).filter(func(i): return w.team[i] == w.won and seat(i).get("state", "") == "in")
func _pose_all(off: bool) -> void:
	var was: int = w.get("state", -1)
	if w: w.state = Arena.END if was == Fort.OVER else -1 # the same gesture as in the Colosseum
	super(off)
	if w: w.state = was
func sec_left() -> float: return w.began + w.long - c.view.time

# ------------------------------------------------------------------ news
func news(k: String, x: Dictionary) -> void:
	if world == null: return
	match k:
		"state": _state(x)
		"at":
			hud = x
			var n := int(x.h / Fort.HOLD * Fort.STEPS + 0.001)
			if n > steps and n < Fort.STEPS:
				_say("%s of the banner" % ["", "A third", "Two thirds"][n], "", COLOR[0])
				c.sfx.play("chime", -8, 0.8 + 0.2 * n)
				_love(0.7)
			steps = n
		"aim":
			_say("The guns take aim", "The wall will open. Stay away from it.", COLOR[0])
			c.sfx.play("gong", -10, 0.7)
		"open":
			(world as FortProps).fire_guns()
			_say("The wall is open", "", COLOR[0])
			_love(1.0)
		"came":
			c.ui.tip("%s has come to %s." % [x.name, ["attack", "defend"][x.side]])
		"fell":
			w.up[x.i] = false
			_love(0.5)
			var by: String = seat(x.by).get("name", str(x.name)) if x.by >= 0 or x.name else ""
			if x.i == my_seat():
				c.player.pitch = -0.4
				_say("You have fallen", "to %s" % by if by and x.by != x.i else "", RED)
			elif by: c.ui.tip("%s has fallen to %s." % [seat(x.i).get("name", ""), by])

func _state(x: Dictionary) -> void:
	w = x
	hud = {"h": x.h, "in": x["in"], "left": x.left}
	if shown[0] == int(w.state): return
	var first: bool = shown[0] < 0
	shown = [int(w.state), 0]
	match int(w.state):
		Fort.FLY: counted = 9
		Fort.FIGHT:
			steps = int(x.h / Fort.HOLD * Fort.STEPS + 0.001)
			c.player.slot = 0
			slot = 0
			if first: return
			_say("Take the banner!" if side(my_seat()) == 0 else ("Hold the banner!" if side(my_seat()) == 1 else "The siege begins"), "Stand beside it for %d seconds" % Fort.HOLD if side(my_seat()) == 0 else "", color(my_seat()) if my_seat() >= 0 else GOLD)
			c.sfx.play("gong", -4)
			_love(0.8)
		Fort.OVER:
			_love(1.0)
			world.wave = 0.0
			c.sfx.play("gong", -2, 1.4 if my_seat() < 0 or side(my_seat()) == w.won else 0.7)
			_say(("Victory!" if side(my_seat()) == w.won else "Defeat") if my_seat() >= 0 else "%s wins" % d.land.flags.names[w.won], w.note, GOLD if my_seat() < 0 or side(my_seat()) == w.won else RED)
			world.petals(Vector3(0.5, 1, 0.5))

# ------------------------------------------------------------------ every frame
func step(dt: float) -> void:
	if world == null or w.is_empty(): return
	world.position = pos(Vector3.ZERO)
	world.step(dt, 0.2 + 0.25 * float(hud["in"][0] > 0))
	var on: Array = hud["in"]
	var hot: float = 0.5 + 0.5 * sin(c.now * 6.0)
	(world as FortProps).struggle(1.0 if w.state == Fort.OVER and w.won == 0 else hud.h / Fort.HOLD, Color.WHITE.lerp(GOLD, hot) if on[0] and on[1] else (COLOR[0].lerp(Color.WHITE, hot * 0.4) if on[0] else COLOR[1]), dt)
	if stands < 1.0:
		var mid := Stage.at(d.slot, Vector3(d.land.landing) - Vector3(0, 1, 0))
		if c.view.core(Data.planets[Station.body()].id).get_block(floori(mid[0]), floori(mid[1]), floori(mid[2])) > 0: stands += dt
	if w.state == Fort.FLY and flight() >= 1.0:
		var n := ceili(left(w.ends))
		if n < counted and n > 0:
			counted = n
			_say(str(n), "", Color.WHITE)
			c.sfx.play("thud", -6, 0.8 + 0.1 * (3 - n))
	if choosing() and c.player.slot != slot:
		if slot >= 0 and c.player.slot < Fort.kits().size(): do("kit", [Fort.kits()[c.player.slot].id])
		slot = c.player.slot
	elif not choosing(): slot = c.player.slot
	_pose_all(false)
	c.player.hide_hand = not up(my_seat())
	bar.queue_redraw()

func camera(dt: float) -> void:
	if world == null or w.is_empty(): return
	var cam: Camera3D = c.view.cam
	var film: bool = w.state == Fort.FLY and flight() < 1.0
	_aim(not film and w.state != Fort.OVER)
	if not film and w.state != Fort.OVER: return _own_eyes()
	_look_on()
	var o := Vector3(d.land.out.x, 0, d.land.out.y)
	var s := Vector3(-o.z, 0, o.x)
	var mid := Vector3(0.5, 2.5, 0.5)
	if film: # from behind the ship, along the walls, to the banner
		var k := smoothstep(0.0, 1.0, flight())
		var from := o * 60.0 + s * 20.0 + Vector3(0, 13, 0)
		var by := o * 44.0 - s * 34.0 + Vector3(0, 20, 0)
		var to := -s * 27.0 + o * 7.0 + Vector3(0, maxf(12.0, d.land.top + 6.0), 0)
		cam.transform = Transform3D(Basis(), pos(mid + from.lerp(by, k).lerp(by.lerp(to, k), k))).looking_at(pos(mid + Vector3(0, -3.0 * (1.0 - k), 0)))
		cam.fov = lerpf(70.0, 58.0, k)
	else:
		orbit += dt * 0.3
		var a: float = orbit + out_angle() + 0.6
		var roof: bool = d.land.top > 5
		cam.transform = Transform3D(Basis(), pos(mid + (Vector3(sin(a) * 38.0, 17, cos(a) * 38.0) if roof else Vector3(sin(a) * 9.0, 3.2, cos(a) * 9.0)))).looking_at(pos(mid + Vector3(0, 0.6, 0)))
		cam.fov = 58.0
func out_angle() -> float: return atan2(d.land.out.x, d.land.out.y)

# ------------------------------------------------------------------ keys and hints
func bag() -> bool: return up(my_seat()) and w.state == Fort.FIGHT
func place() -> Array: return [round_.get("title", Fort.KEEP), "Take the banner" if side(my_seat()) == 0 else ("Hold the banner" if side(my_seat()) == 1 else "You are watching"), "", ""]
func key(_k: Key) -> bool: return false
func says(_t: Dictionary, _i: Dictionary) -> String: return " "
func marks() -> Array:
	if w.is_empty() or w.state != Fort.FIGHT: return []
	var out := [{"name": "Banner", "at": pos(Vector3(0.5, 3.4, 0.5)), "dist": me().distance_to(Vector3(0.5, 1, 0.5)), "color": COLOR[0] if hud["in"][0] else GOLD, "main": true, "sign": "flag"}]
	if w.opened or w.hit_at > 0.0: out.append({"name": "The open wall" if w.opened else "The guns aim here", "at": pos(Vector3(w.gap) + Vector3(0.5, 1.5, 0.5)), "dist": me().distance_to(Vector3(w.gap)), "color": COLOR[0]})
	return out

# ------------------------------------------------------------------ over the picture
func _paint() -> void:
	if w.is_empty() or d.get("land", {}).is_empty(): return
	var s := bar.size
	if w.state == Fort.FLY and (flight() < 1.0 or stands < 0.5):
		return _film(s, round_.get("title", Fort.KEEP), "You attack" if side(my_seat()) == 0 else ("You defend" if side(my_seat()) == 1 else "%s against %s" % d.land.flags.names))
	if w.state != Fort.OVER:
		bar.draw_set_transform(Vector2(0, 14)) # under the signs of the compass
		_score(s)
		bar.draw_set_transform(Vector2.ZERO)
	var i := my_seat()
	if w.state == Fort.FIGHT and i >= 0:
		if up(i) and me().distance_to(Vector3(0.5, 1, 0.5)) < 7.0 and Fort.near_banner(me()):
			var foes: int = hud["in"][1 - side(i)]
			var t := "Drive them off, nobody can take it now" if foes and hud["in"][side(i)] else ("You are taking the banner" if side(i) == 0 else "The banner is safe while you stand here")
			_mid(t, s.x / 2, s.y - 118, 18, GOLD if foes else COLOR[side(i)])
		elif not up(i): _mid("Back in %d" % ceili(left(w.again[i])) if w.again[i] > 0.0 else "A moment", s.x / 2, s.y - 236, 26, Kit.TEXT)
	if choosing(): _kits(s, _mid)
	_shout(s, 0.34 if w.state != Fort.OVER else 0.24)

## Time, the banner in three parts, and who is there on both sides.
func _score(s: Vector2) -> void:
	var x := s.x / 2
	var f := Kit.bold()
	var t: float = sec_left() if w.state == Fort.FIGHT else w.long
	var last: bool = t <= 0.0
	_mid("Last stand" if last else "%d:%02d" % [int(t) / 60, int(t) % 60], x, 66, 30 if not last else 24, RED.lerp(Color.WHITE, 0.5 + 0.5 * sin(c.now * 6.0)) if t < 30.0 and w.state == Fort.FIGHT else Kit.TEXT, Kit.wide())
	var r := Rect2(x - 150, 78, 300, 12)
	bar.draw_rect(r.grow(3), Color(0.03, 0.02, 0.05, 0.8))
	bar.draw_rect(r, Color(COLOR[1], 0.8))
	bar.draw_rect(Rect2(r.position, Vector2(r.size.x * hud.h / Fort.HOLD, r.size.y)), COLOR[0])
	for k in range(1, Fort.STEPS): bar.draw_rect(Rect2(r.position.x + r.size.x * k / Fort.STEPS - 1, r.position.y - 2, 2, r.size.y + 4), Color(0.03, 0.02, 0.05))
	for e in 2:
		var q: Dictionary = d.land.flags.crests[e]
		var dir := -1 if e == 0 else 1
		bar.draw_texture_rect(Crest.tex(int(q.shape), int(q.a), int(q.b), 2), Rect2(x + dir * 174 - 16, 66, 32, 32), false)
		var name_: String = d.land.flags.names[e]
		var wide := f.get_string_size(Words.say(name_), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var from := x + dir * 200 - (wide if e == 0 else 0.0)
		bar.draw_string_outline(f, Vector2(from, 80), Words.say(name_), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 5, Color(0.02, 0.01, 0.02, 0.8))
		bar.draw_string(f, Vector2(from, 80), Words.say(name_), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, COLOR[e])
		var n := 0
		for i in w.team.size(): if w.team[i] == e and seat(i).get("state", "out") != "out":
			var p := Rect2(x + dir * (212 + n * 30) - 12, 87, 24, 24)
			bar.draw_rect(p.grow(1.5), Color(COLOR[e], 1.0 if up(i) else 0.3))
			bar.draw_texture_rect(GameView.face(c, seat(i)), p, false, Color.WHITE if up(i) else Color(0.3, 0.28, 0.32))
			if not up(i) and w.again[i] > 0.0 and w.state == Fort.FIGHT: _mid(str(ceili(left(w.again[i]))), p.get_center().x, 105, 14, Kit.TEXT)
			n += 1
		if hud.left[e] > 0: _mid("and %d %s" % [hud.left[e], ["raiders", "guards"][e] if hud.left[e] > 1 else ["raider", "guard"][e]], x + dir * (212 + n * 30 + 24), 104, 14, Kit.DIM)
	var here: Array = hud["in"]
	if w.state == Fort.FIGHT and here[0] and here[1]: _mid("Both sides are at the banner", x, 128, 15, GOLD)
