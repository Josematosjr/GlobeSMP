extends ClientPart
## The people who live on the station and in the towns. Where everybody is comes from AlienRound, how they move from AlienMoves; this file
## picks the ones worth drawing, chooses what each does from moment to moment, and handles meeting them.
## There is one crowd at a time: the one of the station or of the town the player is in. Its people are read when the player
## comes near. Only the nearest ones are drawn: LIMITS.md gives them 14 draws and 12,000 triangles on Low.

## per graphics level: how many are drawn, how many are kept ready, how far away, and up to where in full detail
const CROWD := [[14, 26, 46.0, 7.0], [24, 38, 60.0, 14.0], [44, 60, 80.0, 24.0], [64, 80, 100.0, 40.0]]
const TALK := 3.6 ## blocks
const KID := 0.68 ## size of a child
const STEP := 0.3 ## sellers stand on this behind their counter
const HELD := 2.6 ## seconds somebody stops for a hello

## What people do in one place: moves that follow each other, a doubled one is seen more often.
const DOES := {
	"sit": ["sit", "sit_look", "sit_back", "sit_read", "sit_look", "sit_swing", "sit_nap"], "cafe": ["sit_drink", "sit_eat", "sit_drink", "sit_look", "sit_read"], "browse": ["browse", "pick_up", "browse", "think", "nod"],
	"gaze": ["look_up", "point_up", "awe", "behind", "look_up", "photo", "crossed"], "lotus": ["lotus", "lotus", "float"], "type": ["type", "press", "type", "think", "tablet"], "lean": ["lean", "lean", "lean_point", "look_round"],
	"scope": ["scope", "scope", "point_up"], "wait": ["shift", "tap_foot", "check_wrist", "look_up", "crossed", "yawn", "tablet", "idle", "stretch"], "dance": ["dance_step", "dance_arms", "dance_twist", "dance_robot", "dance_spin", "dance_step", "clap"],
	"sweep": ["sweep", "sweep", "sweep", "lean_broom"], "water": ["water", "water", "kneel_plants"], "stack": ["stack"], "lift": ["stack"], "deliver": ["deliver"], "weld": ["weld", "weld", "inspect", "wipe"], "hammer": ["hammer", "hammer", "inspect", "wipe"],
	"attend": ["wipe", "shift", "sell_sort", "look_round", "hips", "wipe"], "serve": ["wait_tray", "look_round", "wait_tray", "shift", "hips"], "cook": ["stir", "stir", "sell_sort", "wipe", "stir"],
	"guard": ["attention", "behind", "look_round", "attention", "shift"], "greet": ["welcome", "tablet", "idle", "wave", "look_round"], "sell": ["sell_call", "sell_sort", "sell_offer", "sell_count", "hips", "crossed", "sell_sort"],
	"sing": ["sing", "sing", "sing_big"], "strum": ["strum"], "drum": ["drum"], "keys": ["keys"], "signal": ["signal_in", "signal_side", "signal_rest", "signal_in"], "play": ["jump", "tease", "puff", "laugh", "cheer"], "chat": ["idle", "look_round", "tablet"], "lurk": ["crossed", "crossed", "look_round", "behind", "check_wrist", "shift", "tap_foot"],
}
const TELLS := ["talk", "explain", "tell_big", "talk", "whisper", "point"]
const HEARS := ["listen", "nod", "laugh", "listen", "crossed", "hips", "shrug", "shake"]
const TELLS_SAT := ["sit_talk", "sit_tell", "sit_talk"]
const HEARS_SAT := ["sit_nod", "sit_laugh", "sit", "sit_nod", "sit_back"]
const LONG := {"lurk": 9.0, "chat": 4.8, "sit": 9.0, "cafe": 6.0, "lotus": 18.0, "dance": 4.8, "sing": 9.6, "guard": 9.0, "type": 7.2, "sell": 6.4, "play": 2.6, "browse": 5.4} ## seconds of one move, else 7
const MUSIC := ["dance", "sing", "strum", "drum", "keys"] ## these keep the beat
const ASLEEP := ["sit_nap", "lotus", "float", "scope", "weld"] ## and these don't look up
const JOB_WALK := {"sweeper": "walk_broom", "porter": "walk_carry", "guard": "march", "patrol": "march", "shady": "stroll", "gardener": "walk", "mechanic": "swagger"}
const JOB_LOOK := {"guard": {"outfit": 9, "c1": 14, "head": 3, "shoulder": 1}, "patrol": {"outfit": 9, "c1": 14, "head": 6, "head_c": 14, "shoulder": 2}, "docker": {"outfit": 14, "c1": 8, "head": 6, "head_c": 8, "ear_gear": 1}, "sweeper": {"outfit": 14, "c1": 17, "head": 6, "head_c": 17},
	"gardener": {"outfit": 14, "c1": 19, "neck": 0}, "porter": {"outfit": 7, "waist": 1, "head": 0}, "mechanic": {"outfit": 3, "head": 2}, "seller": {"outfit": 4}, "kid": {"height": 4, "beard": 0, "back": 0, "waist": 0}}

class Body: ## somebody who is on the screen or may be in a moment
	var who: AlienRound
	var node: Alien
	var far := 0.0 ## squared, from the eye
	var size := 0.0 ## grows when they appear, shrinks when they go
	var shown := false
	var shut := false ## a player has built where they are
	var wants := false
	var yaw := 0.0
	var aside := Vector3.ZERO ## making room for others
	var room := Vector3.ZERO
	var clip_until := 0.0 ## a move somebody asked for goes on until then
	var label: Label3D
	var sign_: Label3D ## what another part shows above them, such as "!"
	var said: AlienBubble
	var skip := 0
	var late := 0.0
	var think := 0.0 ## until they decide again what to do
	var turned := Vector2.ZERO ## where they look while nobody disturbs them
	var stride := 0.0 ## clip speed for each block a second
	var was := -1 ## what they were at when they decided

var people: Array[AlienRound] = []
var bodies := {} ## person -> Body
var order: Array[Body] = [] ## nearest first
var lag := {} ## person -> seconds behind their round, because somebody stopped them
var busy := {} ## person -> true: held by a talk, here or on another screen
var held := {} ## person -> until when they stop for a hello
var met := []
var known := {} ## what those with a name remember of the player, see part_aliens.gd of the server
var alarm := {} ## {"at": where the danger is (view), "until"}
var near: Body = null ## who F talks to
var hint := ""
var talk: AlienTalk
var goal := {} ## where somebody pointed: {"name", "pos", "until"}
var arrow := Label3D.new()
var blobs := Blobs.new()
var music := AlienMusic.new()
var station: StationClient
var where := "" ## the station, the id of a town, or nowhere
var town := {} ## its entry in data/towns.json
var _ask_where := 0.0
var _off := Vector3.ZERO ## from places on the station to places in the scene
var _look_at := 0 ## the next one to be looked up
var _dist := PackedFloat32Array()
var _sort := 0.0
var _chat := 2.0
var _spark := 0.0
var _signs := 0.0
var _here := false
var _loading := -1
var _loaded: Array[AlienRound] = []
var _next: Array[int] = [] ## these still have to be dressed, one in each frame
var _life: Script

func setup() -> void:
	add_child(blobs)
	add_child(music)
	add_child(arrow)
	arrow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	arrow.no_depth_test = true
	arrow.fixed_size = true
	arrow.pixel_size = 0.0012
	arrow.font_size = 26
	arrow.outline_size = 10
	arrow.modulate = Kit.WARM
	arrow.visible = false
	if ResourceLoader.exists("res://scripts/client/station_life.gd"): _life = load("res://scripts/client/station_life.gd")

func reset() -> void:
	_leave()
	met = []
	known = {}
	alarm = {}

func _leave() -> void:
	if talk: talk.close()
	for b in bodies.values(): _drop(b)
	bodies.clear()
	order.clear()
	lag.clear()
	busy.clear()
	held.clear()
	_next.clear()
	near = null
	hint = ""
	goal = {}
	arrow.visible = false
	blobs.visible = false
	music.near(INF)
	_here = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE:
		if _loading >= 0: WorkerThreadPool.wait_for_task_completion(_loading)
		AlienProps.clear()
		AlienMoves.clear()
		AlienBubble.clear()

# ------------------------------------------------------------------ every frame
func step(dt: float) -> void:
	_ask_where -= dt
	if _ask_where <= 0.0 or (c.view.body == Station.body()) != (where == AlienRound.STATION):
		_ask_where = 0.5
		_go_where()
	if where == "":
		if goal.size() or arrow.visible: _arrow(c.player.l)
		return
	if people.is_empty():
		if _loading < 0: _loading = WorkerThreadPool.add_task(_read.bind(where))
		if not WorkerThreadPool.is_task_completed(_loading): return
		WorkerThreadPool.wait_for_task_completion(_loading)
		_loading = -1
		if _loaded.size() and _loaded[0].where != where: # somewhere else by now
			_loaded = []
			return
		people = _loaded
		_look_at = 0
		_dist.resize(people.size())
	if AlienMoves.library() == null: return
	var v: View = c.view
	var eye := v.cam.position
	var crowd: Array = CROWD[Quality.level]
	_off = v.loc([256.0, 0.0, 256.0]) - Vector3(256, 0, 256) if town.is_empty() else v.loc([float(town.x), 0.0, float(town.z)]) # the same for everybody
	if not _here:
		_here = true
		for a in people: _find(a, eye)
		_choose(crowd)
	for n in ceili(people.size() * minf(dt, 0.1) * 1.5): # everybody is looked up more than once a second
		_look_at = (_look_at + 1) % people.size()
		_find(people[_look_at], eye)
	_sort -= dt
	if _sort <= 0.0:
		_sort = 0.25
		_choose(crowd)
	if _next.size(): _dress(_next.pop_front(), crowd)
	_times(dt)
	var drawn := 0
	var feet := []
	var near_feet: Array[Vector3] = []
	var calm := 420.0 if Quality.level else 120.0
	var me: Vector3 = c.player.l
	near = null
	var best := 0.80
	var front := -v.cam.basis.z
	var dress := c.get_node_or_null("part_wardrobe") as Node # at the wardrobe of a shop F is for clothes
	var may: bool = talk == null and not (dress and dress.get("fitting")) and c.player.veh == "" and c.playing_hud() and c.ui.name_ == "" and (_station() == null or station.offer.is_empty())
	for b in order:
		var n := b.node
		if not n.built(): continue
		var a := b.who
		b.skip += 1
		b.late += dt
		if b.far > calm and (b.skip + a.i) % (2 if n.visible else 3): # the further ones take turns
			if b.wants: drawn += 1
			if b.far < 2000.0: feet.append([n, 0.85 * n.scale.x])
			if _life and b.far < 900.0: near_feet.append(Vector3(a.pos.x + b.aside.x, a.pos.y, a.pos.z + b.aside.z))
			continue
		var past := b.late
		b.late = 0.0
		a.go(v.time - lag.get(a.i, 0.0))
		var at := a.pos + _off
		b.far = at.distance_squared_to(eye)
		var chest := at + Vector3(0, 1, 0)
		var in_view := b.far < 9.0 or v.cam.is_position_in_frustum(chest.move_toward(eye + front * maxf(0.0, front.dot(chest - eye)), 1.4)) # an arm may still be in the picture
		if town.size() and (b.skip + a.i) % 12 == 0: b.shut = _shut(a)
		b.wants = b.shown and not a.gone and not b.shut and (not in_view or drawn < int(crowd[0]))
		if in_view and b.wants: drawn += 1
		b.size = clampf(b.size + past * (4.0 if b.wants else -6.0), 0.0, 1.0)
		n.visible = b.size > 0.0 and in_view
		if not n.visible: continue
		_make_room(b, at, me, past)
		if _raised(a): at.y += STEP
		n.position = at + b.aside
		_move(b, past, me)
		n.rotation.y = b.yaw
		var s := (KID if a.job == "kid" else 1.0) * _pop(b.size)
		n.scale = Vector3.ONE * s
		if b.far < 2000.0: feet.append([n, 0.85 * s])
		if _life and b.far < 900.0: near_feet.append(Vector3(a.pos.x + b.aside.x, a.pos.y, a.pos.z + b.aside.z))
		if b.label: b.label.visible = b.far < 200.0 and not c.hide_ui and b.said == null
		if may and b.far < 90.0:
			var to := n.position + Vector3(0, 1.3 * s, 0) - eye
			if a.job != "clerk" and not (a.waiter and c.part("dine").place.size()) and n.position.distance_squared_to(me) < (TALK * TALK if a.job != "band" else 60.0): # the band stands on a stage
				var d := to.normalized().dot(front)
				if d > best:
					best = d
					near = b
	blobs.step(v, feet)
	_signs -= dt
	if _signs <= 0.0:
		_signs = 0.5
		_show_signs()
	if near_feet.size(): _tell_robots.call_deferred(near_feet) # after StationClient has emptied the list for this frame
	_hint()
	_sounds(dt, eye)
	_arrow(me)

static func _pop(k: float) -> float: return 1.0 if k >= 1.0 else maxf(0.01, 1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0)) ## grows a little too big, then settles

func _read(at: String) -> void: _loaded = AlienRound.everybody(at)

func _go_where() -> void:
	var b: int = c.view.body
	var to := ""
	if b >= 0 and b == Station.body(): to = AlienRound.STATION
	elif b >= 0 and c.view.cam:
		var at: Array = c.view.absolute(c.view.cam.position)
		to = Towns.folk(b, at[0], at[2], 40.0)
		if to == "" and town.size() and Towns.folk(b, at[0], at[2], 90.0) == where: to = where
	if to == where: return
	var on := goal if goal.get("b", -1) == b else {} # still on the way to where somebody pointed
	_leave()
	goal = on
	where = to
	town = Towns.of(where)
	people = []

## Cleaning robots and carts stop for these.
func _tell_robots(at: Array[Vector3]) -> void: if where == AlienRound.STATION: _life.get("people").append_array(at)

func _find(a: AlienRound, eye: Vector3) -> void:
	a.go(c.view.time - lag.get(a.i, 0.0))
	var d := a.pos + _off - eye
	d.y *= 2.5 # other floors matter less
	_dist[a.i] = d.length_squared()

## Players may build in towns. Whoever's way leads through a wall now is not drawn there.
func _shut(a: AlienRound) -> bool:
	var w: GlobeWorld = c.view.here()
	if w == null: return false
	var b := w.get_block(floori(a.pos.x + float(town.x)), floori(a.pos.y + 1.2), floori(a.pos.z + float(town.z)))
	return b > 0 and Data.blocks[b].get("solid", true) and Data.blocks[b].shape == "cube"

func _choose(crowd: Array) -> void:
	var reach: float = crowd[2]
	var list := []
	for i in people.size(): if _dist[i] < reach * reach * 1.2: list.append(i)
	list.sort_custom(func(x, y): return _dist[x] < _dist[y])
	list.resize(mini(list.size(), int(crowd[1])))
	var keep := {}
	for i in list: keep[i] = true
	for i in bodies.keys():
		if keep.has(i): continue
		var b: Body = bodies[i]
		b.shown = false
		if b.size <= 0.0 or not b.node.visible or _dist[i] > reach * reach * 1.8:
			_drop(b)
			bodies.erase(i)
	_next.assign(list.filter(func(i): return not bodies.has(i)))
	for i in list:
		if not bodies.has(i): continue
		var b: Body = bodies[i]
		b.shown = _dist[i] < reach * reach
		b.node.set_near(crowd[3])
	_line_up()

func _line_up() -> void:
	order.assign(bodies.values())
	order.sort_custom(func(x, y): return _dist[x.who.i] < _dist[y.who.i])

func _dress(i: int, crowd: Array) -> void:
	if bodies.has(i): return
	bodies[i] = _body(people[i])
	bodies[i].shown = _dist[i] < crowd[2] * crowd[2]
	bodies[i].node.set_near(crowd[3])
	_line_up()

func _drop(b: Body) -> void:
	if talk and talk.who == b: talk.close()
	b.node.queue_free()
	if near == b: near = null

func _body(a: AlienRound) -> Body:
	var b := Body.new()
	b.who = a
	b.node = Alien.new()
	b.node.visible = false
	b.yaw = a.yaw
	add_child(b.node)
	b.node.wear(look_of(a))
	if town.has("suits"): b.node.set_gear("space_helmet", "space_suit", "oxygen_tank") # there is no air where they live
	var glare: Array = AlienRound.texts(where).get("eyes", {}).get(a.job, []) # eyes that shine in the dark
	if glare.size(): b.node.mat.set_shader_parameter("glare", Color(glare[a.i % glare.size()]).srgb_to_linear())
	if _raised(a): b.node.stand_on("step")
	if a.doing() == "drum": b.node.stand_on("drums")
	if not a.card.is_empty(): b.label = _label(b.node, a.card.name)
	return b

static func look_of(a: AlienRound) -> Dictionary:
	var sp := -1
	for n in Look.SPECIES.size(): if Look.SPECIES[n].id == a.card.get("species", ""): sp = n
	var seed_ := 7100 + a.i * 13
	if a.where != AlienRound.STATION:
		seed_ += hash(a.where) % 100000
		var folk: Array = Towns.of(a.where).folk
		if sp < 0: for n in Look.SPECIES.size(): if Look.SPECIES[n].id == folk[(a.i * 7 + 3) % folk.size()]: sp = n
	var o := Look.random(seed_, sp, int(a.card.get("gender", -1)))
	var looks: Array = AlienRound.texts(a.where).get("looks", {}).get(a.job, []) # several looks for one job, from the data
	if a.card.is_empty() and looks.size(): _put(o, looks[a.i % looks.size()])
	elif a.card.is_empty() and JOB_LOOK.has(a.job): _put(o, JOB_LOOK[a.job])
	elif a.job == "kid": _put(o, JOB_LOOK.kid)
	_put(o, a.card.get("look", {}))
	return o
static func _put(o: Dictionary, with: Dictionary) -> void:
	if with.has("outfit"): Look.dress(o, int(with.outfit))
	for k in with: o[k] = int(with[k])

func _label(on: Node3D, text: String) -> Label3D:
	var t := Label3D.new()
	t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	t.fixed_size = true
	t.pixel_size = 0.0011
	t.font_size = 26
	t.outline_size = 8
	t.modulate = Kit.WARM.lightened(0.35)
	t.position.y = 2.2
	t.text = text
	on.add_child(t)
	return t

## Signs that other parts put above people one can talk to: over() in client/part.gd.
func _show_signs() -> void:
	for b in order:
		if b.label == null: continue
		var text := ""
		if b.node.visible and b.far < 1600.0 and not c.hide_ui and b.said == null and not (talk and talk.who == b):
			for q in c.parts:
				text = q.over(info(b.who))
				if text != "": break
		if text == "" and b.sign_ == null: continue
		if b.sign_ == null:
			b.sign_ = _label(b.node, "")
			b.sign_.font_size = 60
			b.sign_.position.y = 2.75
			b.sign_.modulate = Kit.WARM
		b.sign_.text = text

## Those who were stopped stay behind their round, then hurry a little until they are back in it.
func _times(dt: float) -> void:
	for i in busy: lag[i] = lag.get(i, 0.0) + dt
	for i in held.keys():
		if held[i] < c.now: held.erase(i)
		elif not busy.has(i): lag[i] = lag.get(i, 0.0) + dt
	for i in lag.keys():
		if busy.has(i) or held.has(i): continue
		lag[i] -= dt * 0.3
		if lag[i] <= 0.0 or (_dist[i] > 3600.0): lag.erase(i)

func stopped(i: int) -> bool: return busy.has(i) or held.has(i)

# ------------------------------------------------------------------ what they do
func _move(b: Body, dt: float, me: Vector3) -> void:
	var a := b.who
	var n := b.node
	var want := a.yaw
	var turn := 9.0
	var to_me := me - n.position
	var dist := to_me.length()
	var stop := stopped(a.i)
	var at := a.k * 4 + int(a.walks) * 2 + int(stop) + (1000 if a.waiter and a.waiter.tray else 0)
	b.think -= dt
	if (b.think <= 0.0 or b.was != at) and b.clip_until <= c.now:
		b.think = 0.2 + 0.1 * (a.i % 3)
		b.was = at
		b.turned = Vector2.ZERO
		var pals: int = int(a.pals[1]) if a.pals.size() else 1
		var mine: int = int(a.pals[2]) if a.pals.size() else 0
		if a.walks and not stop:
			var style := _style(a, pals, mine)
			var info: Array = AlienMoves.LIST[style]
			n.carry("tray:" + a.waiter.tray if a.waiter and a.waiter.tray else info[2])
			b.stride = info[0] / (info[3] * (KID if a.job == "kid" else 1.0))
			n.act(style, a.speed * b.stride, 0.25)
			if pals > 1 and style in ["walk_talk", "walk_listen"]: b.turned.y = 0.55 if mine > 0 else -0.55
		elif a.walks: _do(b, "idle", 0.0)
		else: _stay(b, pals, mine)
	if a.walks and not stop and b.clip_until <= c.now: n.player.speed_scale = a.speed * b.stride
	n.gaze_to = b.turned
	if stop and dist < 9.0:
		if a.walks or not n.move.begins_with("sit") and a.doing() not in ["lotus", "drum", "keys"]: want = atan2(-to_me.x, -to_me.z)
	if alarm.size() and alarm.until > c.now and n.move == "aim": want = atan2(n.position.x - alarm.at.x, n.position.z - alarm.at.z)
	b.yaw = lerp_angle(b.yaw, want, 1.0 - exp(-turn * dt)) if b.size > 0.1 else want
	if dist < (7.0 if stop else 3.4) and n.move not in ASLEEP: # whoever comes close is looked at
		var y := wrapf(atan2(-to_me.x, -to_me.z) - b.yaw, -PI, PI)
		if absf(y) < 1.5: n.gaze_to = Vector2(clampf((me.y - n.position.y) * 0.35 + (0.35 if a.job == "kid" else 0.0), -0.4, 0.5), clampf(y, -1.05, 1.05))
	# the further away, the fewer steps
	n.distance = sqrt(b.far)
	n.owed += dt
	if n.owed < (0.0 if b.far < 200.0 else 0.03 if b.far < 900.0 else 0.05) * (1.5 if Quality.level == 0 else 1.0): return
	n.live(minf(n.owed, 0.2))
	n.owed = 0.0

func _style(a: AlienRound, pals: int, mine: int) -> String:
	if a.speed > 3.2: return "run"
	if pals > 1:
		if a.job == "kid": return "bounce"
		return "walk_talk" if int((c.view.time + a.pals[0] * 3.1) / 5.0) % pals == mine else "walk_listen"
	if a.waiter and a.waiter.tray: return "walk_serve"
	if JOB_WALK.has(a.job): return JOB_WALK[a.job]
	var h := hash(a.i * 31 + a.k / 2) % 10
	if a.speed > 2.15: return "hurry" if h < 6 else "bounce"
	return ["walk", "stroll", "walk", "swagger", "walk_bag", "walk_read", "bounce", "stroll", "trudge", "walk_bag"][h]

func _stay(b: Body, pals: int, mine: int) -> void:
	var a := b.who
	if a.waiter and a.waiter.puts: return _do(b, "put_down", -1.0)
	var what := a.doing()
	var long: float = LONG.get(what, 7.0)
	var beat := what in MUSIC
	var t := fposmod(c.view.time, 9600.0) if beat else a.since + (0.0 if pals > 1 else (a.i * 1.7))
	var turn := int(t / long)
	var move := ""
	if pals > 1 and what in ["chat", "sit", "cafe", "wait", "gaze", "browse", "lean"]:
		var speaks := turn % pals == mine
		var other := posmod(turn, pals) if not speaks else (mine + 1 + turn / pals % (pals - 1)) % pals
		var sat := what in ["sit", "cafe"]
		var h := hash(a.i * 77 + turn * 13)
		if what in ["gaze", "browse", "lean"] and h % 3: move = DOES[what][h % DOES[what].size()]
		elif what == "cafe" and not speaks and h % 2: move = "sit_drink" if h % 4 == 1 else "sit_eat"
		else:
			var list: Array = (TELLS_SAT if sat else TELLS) if speaks else (HEARS_SAT if sat else HEARS)
			move = list[h % list.size()]
		var pal := _pal(a, other)
		if pal:
			var d := pal.pos - a.pos
			b.turned.y = clampf(wrapf(atan2(-d.x, -d.z) - b.yaw, -PI, PI), -0.95, 0.95)
	else:
		var list: Array = DOES.get(what, ["idle"])
		move = list[hash(a.i * 53 + turn * 7) % list.size()]
	if talk and talk.who == b: move = talk.move(what)
	elif stopped(a.i) and what not in MUSIC: move = "sit_talk" if what in ["sit", "cafe"] else "talk"
	_do(b, move, fposmod(c.view.time, 9600.0) if beat else -1.0)

func _do(b: Body, move: String, offset: float) -> void:
	b.node.carry("tray:" + b.who.waiter.tray if move == "put_down" and b.who.waiter.tray else AlienMoves.prop(move))
	if b.node.move != move: b.node.act(move, 1.0 if offset >= 0.0 else 0.92 + 0.16 * (hash(b.who.i) % 100) * 0.01, 0.35, offset if offset >= 0.0 else randf() * 0.4)

func _pal(a: AlienRound, j: int) -> AlienRound:
	var at := a.i + j - int(a.pals[2]) # friends stand next to each other in the list
	return people[at] if at >= 0 and at < people.size() and people[at].pals.size() and people[at].pals[0] == a.pals[0] else null

## Steps out of the way of the player and of others.
func _make_room(b: Body, at: Vector3, me: Vector3, dt: float) -> void:
	var a := b.who
	if (b.skip / 2 + a.i) % 3 == 0:
		b.room = Vector3.ZERO
		if a.walks or a.doing() in ["chat", "gaze", "wait", "dance", "browse"]:
			var d := at - me
			d.y = 0.0
			var l := d.length()
			if l < 1.05 and absf(at.y - me.y) < 1.5: b.room = (d / l if l > 0.05 else Vector3.RIGHT) * (1.05 - l)
			if a.walks and b.far < 900.0:
				for o in order:
					if o == b or not o.node.visible: continue
					var e := at - o.node.position
					if absf(e.x) > 0.95 or absf(e.z) > 0.95 or absf(e.y) > 1.0: continue
					var right := Vector3(cos(b.yaw), 0, -sin(b.yaw))
					b.room += right * (0.95 - e.length()) * (1.0 if not o.who.walks or a.i > o.who.i or right.dot(e) > 0.0 else -0.5)
			b.room = b.room.limit_length(0.8)
	b.aside = b.aside.lerp(b.room, 1.0 - exp(-6.0 * dt))

# ------------------------------------------------------------------ words
func say(b: Body, text: String, sec := 3.2) -> void:
	if b.said: b.said.queue_free()
	b.said = AlienBubble.new()
	b.node.add_child(b.said)
	b.said.show_text(text, sec, func(): b.said = null)

## Now and then somebody close by says something nobody asked for.
func _sounds(dt: float, eye: Vector3) -> void:
	_chat -= dt
	if _chat <= 0.0:
		_chat = randf_range(1.6, 3.4) if Quality.level else randf_range(2.6, 4.6)
		var lines: Dictionary = AlienRound.texts(where).bubble
		var list := order.filter(func(b): return b.node.visible and b.wants and b.far < 260.0 and b.said == null and not b.who.walks and lines.has(b.who.doing()) and not (talk and talk.who == b) and b.node.move not in ASLEEP)
		if list.size():
			var b: Body = list.pick_random()
			var of: Array = lines.get(b.who.card.get("shop", b.who.job) + ":" + b.who.doing(), lines[b.who.doing()]) # words of their job come first
			say(b, of.pick_random(), 2.8)
	_spark -= dt
	if _spark <= 0.0:
		_spark = randf_range(0.08, 0.22)
		for b in order:
			if b.node.visible and b.node.move == "weld" and b.far < 700.0:
				c.ents.pops.star(b.node.to_global(Vector3(-0.12, 0.98, -0.95)), 0.16, Color("#bdf6ff") if randf() < 0.5 else Color("#ffe25a"), 3)
				break
	var far := INF
	if town.is_empty(): far = eye.distance_to(c.view.loc([132.6, 110.0, 132.6]))
	elif town.has("music"):
		var m: Array = town.music # where, and from when to when
		var now := Space.local_time(Data.planets[c.view.body], town.x, c.view.time)
		if now > m[3] and now < m[4]: far = eye.distance_to(Vector3(m[0], m[1], m[2]) + _off)
	music.near(far)

func _hint() -> void:
	hint = ""
	if near and near.who.card.get("does", "") == "seat": hint = "[key:F] Ask %s for a table" % near.who.card.name
	elif near and near.who.card.get("shop", "") == "barber": hint = "[key:F] Sit down at %s's" % near.who.card.name if _works(near.who) else "[key:F] Say hello. %s is on a break" % near.who.card.name
	elif near: hint = "[key:F] Talk to %s" % near.who.card.name if near.who.card.size() else "[key:F] Say hello"

func says(_target: Dictionary, _item: Dictionary) -> String: return hint

func key(k: Key) -> bool:
	if k != KEY_F or near == null or talk: return false
	if near.who.card.is_empty() or near.who.card.get("shop", "") == "barber" and not _works(near.who): _hello(near)
	elif near.who.card.get("does", "") == "seat": _lead(near, "dine_in", [near.who.i], ["This way, please.", "A table? Right here.", "Have a seat. I'll be with you."])
	elif near.who.card.get("shop", "") == "barber": _lead(near, "aliens_trade", [near.who.i, where], ["Have a seat.", "You're next.", "Sit, sit."])
	else: _talk(near)
	return true

static func _works(a: AlienRound) -> bool: return a.doing() in ["sell", "attend"] and not a.walks

## Those who show the player to a chair don't stop for a talk.
func _lead(b: Body, what: String, with: Array, words: Array) -> void:
	if held.has(b.who.i): return
	held[b.who.i] = c.now + 1.2
	tell(b.who.i, words[int(c.now) % words.size()])
	voice(b.who.i)
	Net.act(what, with)

## Somebody who is on the screen says this.
func tell(i: int, text: String) -> void: if bodies.has(i) and bodies[i].node.visible: say(bodies[i], text)

func _hello(b: Body) -> void:
	var a := b.who
	var list: Array = AlienRound.texts(where).hail.get(a.job, AlienRound.texts(where).hail.visitor)
	held[a.i] = c.now + HELD
	say(b, list[(a.i + int(c.now / 4.0)) % list.size()], 3.4)
	voice(a.i)
	if a.walks or a.doing() in ["chat", "gaze", "wait", "guard", "sell", "browse", "lean", "type", "greet"]:
		_do(b, "salute" if a.job in ["guard", "patrol"] else "jump" if a.job == "kid" else "wave", -1.0)
		b.clip_until = c.now + (2.0 if a.job != "kid" else 1.4)

## Behind a counter on the station. The barber there stands on the floor.
func _raised(a: AlienRound) -> bool: return a.doing() == "sell" and a.acts[0][9].is_empty() and a.card.get("shop", "") != "barber"

## Two short notes, higher for some and lower for others.
func voice(i: int) -> void:
	var p := 0.55 + (i * 37 % 60) * 0.01
	for j in 3: get_tree().create_timer(j * 0.09).timeout.connect(func(): c.sfx.play("pop", -13.0, p * [1.0, 1.25, 0.9][j]))

## What other parts are told about somebody.
func info(a: AlienRound) -> Dictionary: return {"id": a.id, "name": a.card.get("name", ""), "title": a.card.get("title", ""), "job": a.job, "where": a.where, "b": c.view.body, "pos": a.pos + (Vector3(float(town.x), 0, float(town.z)) if town.size() else Vector3.ZERO)}

## Where somebody of this town is right now, for a mark on the way: {x, y, z, i}, or {} when they are in another one.
func whereabouts(id: String) -> Dictionary:
	for a in people: if a.id == id:
		var at: Vector3 = info(a).pos
		return {"x": roundf(at.x), "y": roundf(at.y), "z": roundf(at.z), "i": a.i}
	return {}

func _talk(b: Body) -> void:
	talk = AlienTalk.new()
	talk.start(self, b, b.who.card.id not in met)
	Net.act("aliens_talk", [b.who.i, true, where])
	busy[b.who.i] = true

func ended(b: Body) -> void:
	talk = null
	busy.erase(b.who.i)
	Net.act("aliens_talk", [b.who.i, false, where])

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"aliens_met":
			var m: Array = d
			var all: int = AlienRound.texts().people.size()
			d = d.filter(func(id): return not id.contains("/")) # those of the station
			var had := met.filter(func(id): return not id.contains("/")).size()
			if met.size() and d.size() > had or met.is_empty() and d.size() == 1 and talk:
				c.ui.tip("You know %d of the %d regulars of the station" % [d.size(), all] if d.size() < all else "You know everybody on the station. They know you, too.")
			met = m
		"aliens_known": known.merge(d, true)
		"aliens_gift": if talk and talk.who.who.i == int(d[0]): talk.gift(d[1])
		"aliens_alarm": if d[0] == where: _alarm(d)
		"aliens_busy":
			if d[2] != where: return true
			if talk and talk.who.who.i == int(d[0]): return true
			if d[1]: busy[int(d[0])] = true
			else: busy.erase(int(d[0]))
		_: return false
	return true

## Something that hunts is close: guards aim, the others duck.
func _alarm(d: Array) -> void:
	var new: bool = alarm.is_empty() or alarm.until < c.now
	alarm = {"at": c.view.loc([d[2], d[3], d[4]]), "until": c.now + 3.0}
	var words: Dictionary = Gossip.data().danger
	var said := 0
	for b in order:
		if not b.node.visible or b.far > 1600.0: continue
		if b.who.i == int(d[1]) or b.who.job == "patrol":
			held[b.who.i] = c.now + 2.0
			_do(b, "aim", -1.0)
			if new and said == 0: say(b, words.guard.pick_random())
		elif b.node.position.distance_squared_to(alarm.at) < 900.0 and not b.node.move.begins_with("sit"):
			held[b.who.i] = c.now + 2.0
			_do(b, "cower", -1.0)
			if new and said < 3 and b.said == null: say(b, words.folk.pick_random())
			said += 1
		b.clip_until = c.now + 2.0

## Everybody around is happy for a moment.
func cheer() -> void:
	for b in order:
		if b.node.visible and b.far < 500.0 and not b.who.walks and b.who.doing() in ["dance", "chat", "gaze", "wait"]:
			_do(b, "cheer", -1.0)
			b.clip_until = c.now + 2.8 + randf()
			c.ents.pops.star(b.node.position + Vector3(0, 2.2, 0), 0.3, [Color("#ffe25a"), Color("#ff7ab8"), Color("#5ce1ff")][b.who.i % 3], 5)
	c.sfx.play("chime", -8.0, 1.3)

# ------------------------------------------------------------------ the way
func point_to(id: String) -> void:
	if c.part("guide").can(): return c.part("guide").lead_to({"name": Station.place(id).name, "pos": Station.place(id).pos}, false)
	var p := Station.place(id)
	goal = {"name": p.name, "pos": p.pos, "until": c.now + 240.0, "b": c.view.body}

## The same for a place on this world: [x, y, z].
func point_at(name_: String, pos: Array) -> void:
	if c.part("guide").can(): return c.part("guide").lead_to({"name": name_, "pos": pos}, false) # a trail of light on the station
	goal = {"name": name_, "pos": pos, "until": c.now + 600.0, "b": c.view.body}

func _arrow(me: Vector3) -> void:
	arrow.visible = false
	if goal.is_empty(): return
	var at: Vector3 = c.view.loc(goal.pos)
	var d := at.distance_to(me)
	if d < 9.0 or goal.until < c.now:
		if d < 9.0: c.ui.tip("Here it is: " + goal.name)
		goal = {}
		return
	arrow.visible = not c.hide_ui and c.menu == null
	var cam: Camera3D = c.view.cam
	at += Vector3(0, 3.0 + 0.25 * sin(c.now * 3.0), 0)
	var l := cam.transform.affine_inverse() * at
	var side := tan(deg_to_rad(cam.fov) * 0.5) * get_viewport().get_visible_rect().size.aspect() * 0.8
	var sign_ := "\u25bc"
	if l.z > -1.0 or absf(l.x) > -l.z * side: # not in view: at the edge, on the side to turn to
		at = cam.transform * Vector3(signf(l.x) * side * 10.0, 1.5, -10.0)
		sign_ = "\u25b6" if l.x > 0.0 else "\u25c0"
	arrow.position = cam.position + (at - cam.position).limit_length(400.0)
	arrow.text = "%s\n%s\n%s" % [goal.name, Ui.dist_text(d), sign_]

func _station() -> StationClient:
	if station == null: for q in c.get_children(): if q is StationClient: station = q
	return station

## For tests and films: how busy it is.
func report() -> String:
	var on := order.filter(func(b): return b.node.visible)
	return "%d people drawn, %d ready, %d in detail, %s" % [on.size(), order.size(), on.filter(func(b): return b.far < pow(CROWD[Quality.level][3], 2.0)).size(), on.slice(0, 8).map(func(b): return b.node.move)]
