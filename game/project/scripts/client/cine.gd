class_name Cine
extends CanvasLayer
## Film moments made with the real game world: the arrival story and short shots for new places.

var c
var view: View
var mode := "" ## "", story, intro, discover
var t := 0.0
var reel: CanvasLayer ## the opening film, made when it is needed and thrown away after
var roar := AudioStreamPlayer.new()
var bars := [ColorRect.new(), ColorRect.new()]
var black := ColorRect.new()
var fire := ColorRect.new()
var line := Label.new()
var big := Label.new()
var small := Label.new()
var skip := KeyText.make("[key:Space] to skip", 15, Color(0.92, 0.94, 1.0), 0.0, 4)
var bar := 0.0
var site := {}
var planet := "earth"
var queue: Array = []
var titles: Array = []
var title_t := -1.0
var shot := {}
var done := {}

func setup(client) -> void:
	c = client
	view = c.view
	layer = 8
	add_child(roar)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Kit.theme()
	add_child(root)
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float k = 0.0;
float h(vec2 p){p=fract(p*vec2(.1031,.103));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
void fragment(){vec2 p=UV-.5;float r=length(p*vec2(1.15,1.0));
float frame=smoothstep(.46,.475,max(abs(p.x)*.98,abs(p.y)*1.02+.02+abs(p.x)*.05));
float strut=smoothstep(.012,.009,abs(abs(p.x)-.23-(p.y+.5)*.05));
float a=atan(p.y,p.x);float f=n(vec2(a*5.,r*7.-TIME*9.))*.6+n(vec2(a*13.,r*15.-TIME*15.))*.4;
float fl=smoothstep(.12,.62,r+f*.35-.12)*k;vec3 col=mix(vec3(1.,.35,.08),vec3(1.,.85,.5),f*fl);
COLOR=vec4(mix(col,vec3(.05,.055,.07),max(frame,strut)),max(fl*.85,max(frame,strut)));}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	fire.material = m
	fire.visible = false
	for r in [fire, black]:
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(r)
	black.color = Color(0, 0, 0, 0)
	for i in 2:
		bars[i].color = Color.BLACK
		bars[i].mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(bars[i])
		bars[i].set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE)
	for q in [[line, 24, 0.86], [big, 54, 0.36], [small, 20, 0.47]]:
		var l: Label = q[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", q[1])
		Kit.outlined(l)
		l.anchor_left = 0.08; l.anchor_right = 0.92; l.anchor_top = q[2]; l.anchor_bottom = q[2]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.modulate.a = 0
		root.add_child(l)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT # the film's own words sit bottom left, in its own letters
	line.add_theme_font_override("font", load("res://fonts/jost-latin-400-normal.woff2"))
	line.add_theme_font_size_override("font_size", 26)
	line.anchor_left = 0.0; line.anchor_top = 1.0; line.anchor_bottom = 1.0
	line.offset_left = 54; line.offset_top = -104
	skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip.offset_left = -150; skip.offset_top = -58; skip.offset_right = -40; skip.offset_bottom = -34
	skip.modulate.a = 0.0
	root.add_child(skip)

func busy() -> bool: return mode in ["story", "intro"]
func holds_player() -> bool: return busy() or (mode == "discover" and c.player.veh == "")

func input() -> void:
	if mode == "intro" and t > 0.8 and t < HIT:
		c.sfx.play("boom", -14)
		roar.stop()
		t = WAKE - 0.4
	elif mode == "discover" and t > 0.7: _end_shot()

# ------------------------------------------------------------------ the opening film
const DROP := 4.2 ## the pod has hit the air; from here we are inside it
const HIT := 7.6
const WAKE := 11.2

## The storyboard up to the pod drifting alone. `then` is called when it ends or is skipped.
func story(then: Callable) -> void: _play("story", then)
## The road ahead: the station, the two worlds and the title.
func road(then: Callable) -> void: _play("road", then)

func _play(what: String, then: Callable) -> void:
	if c.tuner.no_film(): return then.call()
	mode = "story"
	t = 0.0
	if not is_instance_valid(reel):
		reel = load("res://scripts/client/intro/reel.gd").new()
		reel.Stage.opt = c.opt
		reel.tuner = c.tuner
		get_parent().add_child(reel)
	reel.finished.connect(func():
		mode = ""
		then.call(), CONNECT_ONE_SHOT)
	reel.call(what)

func reset() -> void:
	mode = ""
	queue.clear()
	titles.clear()
	black.color = Color(0, 0, 0, 0)
	line.modulate.a = 0.0
	fire.visible = false
	roar.stop()
	_drop_reel()

func _drop_reel() -> void:
	if not is_instance_valid(reel): return
	reel.close()
	reel.free_sets()
	reel.queue_free()
	reel = null

# ------------------------------------------------------------------ the crash
func intro(planet_: String, site_: Dictionary) -> void:
	mode = "intro"
	t = 0.0
	planet = planet_
	site = site_
	done = {}
	black.color = Color.BLACK
	if not c.tuner.no_film():
		if not is_instance_valid(reel):
			reel = load("res://scripts/client/intro/reel.gd").new()
			reel.Stage.opt = c.opt
			reel.tuner = c.tuner
			get_parent().add_child(reel)
		reel.dive(planet, view.globes[planet].mat.get_shader_parameter("map"), Color(Space.planet(planet).sky.day))
	roar.stream = load("res://audio/intro_crash.ogg")
	roar.play()

func _fall(u: float, dt: float) -> void: # through the pod's window, down onto the real crash site
	var cam := view.cam
	cam.fov = 60
	var h := 5200.0 * pow(1.0 - u, 2.2) + 34.0
	var pl := Space.planet(planet)
	var back := 130.0 + h * 0.5
	var x: float = fposmod(site.site[0] + back, pl.width)
	view.set_frame(pl.index, [x, site.site[1] + h, site.site[2]])
	var at := view.loc([x, site.site[1] + h, site.site[2]])
	cam.transform = Transform3D(Basis(), at).looking_at(view.loc([site.site[0], site.site[1] - 10, site.site[2]]))
	cam.rotate_object_local(Vector3.BACK, sin(t * 2.4) * 0.12)
	var k := t * 23.0 # smooth rumble that grows as the ground comes up
	cam.position += Vector3(sin(k * 1.3), sin(k * 1.7 + 1.0), sin(k * 1.1 + 2.0)) * u * 0.3
	cam.rotate_object_local(Vector3.RIGHT, sin(k * 1.9) * 0.011 * u)
	view.render(dt, at)

func _intro(dt: float) -> void:
	var vis := 1.0
	if t < DROP: _fall(0.0, dt) # the ground below starts loading while we watch the pod
	elif t < HIT:
		_drop_reel()
		var u := (t - DROP) / (HIT - DROP)
		_fall(u, dt)
		fire.visible = true
		(fire.material as ShaderMaterial).set_shader_parameter("k", 0.35 + 0.65 * sin(u * PI))
	else:
		if not done.has("hit"):
			done.hit = true
			_drop_reel()
			fire.visible = false
			c.sfx.play("boom", -4)
			c.player.place_at(site.b, site.pos)
			c.player.yaw = -PI / 2.0 if site.site[0] < site.pos[0] else PI / 2.0
			c.player.pitch = -0.1
		c.player.step(minf(dt, 0.03))
		var u := smoothstep(WAKE, WAKE + 2.6, t)
		view.cam.position.y -= (1.0 - u) * 1.1
		view.cam.rotate_object_local(Vector3.BACK, (1.0 - u) * 0.5)
		view.render(dt, view.cam.position)
		vis = smoothstep(WAKE, WAKE + 1.6, t)
		if t < WAKE or not view.here().is_loaded(int(site.pos[0]), int(site.pos[2])): vis = 0
	black.color = Color(0, 0, 0, 1.0 - vis)
	if t >= DROP and t < DROP + 0.5: black.color = Color(1.0, 0.8, 0.6, 0.8 * (1.0 - (t - DROP) / 0.5))
	var words := ""
	var la := 0.0
	for q in Data.intro:
		if q.get("part", "") == "crash" and t >= q.t and t < q.t + q.dur:
			words = q.text
			la = clampf(minf(t - q.t, q.t + q.dur - t) / 0.4, 0, 1)
	line.text = words
	line.modulate.a = la
	if t >= WAKE + 4.6:
		mode = ""
		line.modulate.a = 0
		black.color.a = 0
		c.intro_done()

# ------------------------------------------------------------------ discovery
func discover(d: Dictionary, camera: bool) -> void:
	# only the newest place of each kind waits its turn, so names never lag behind a fast traveller
	titles = titles.filter(func(x): return x.kind != d.kind)
	queue = queue.filter(func(x): return x.kind != d.kind)
	titles.append(d)
	if camera: queue.append(d)

func _end_shot() -> void:
	mode = ""

func step(dt: float) -> void:
	t += dt
	c.ents.visible = mode != "story" and (mode != "intro" or t > HIT)
	var games = c.part("games") # a group game is not the moment to look at a new place: camera and title wait until it is over
	var plays: bool = games != null and games.view != null
	var open: bool = c.ui.name_ != "" or c.menu != null # nor is a screen over the game
	if plays and mode == "discover": _end_shot()
	if mode == "intro": _intro(dt)
	elif mode == "" and not plays and not queue.is_empty() and title_t < 0 and c.state == "play" and not open and (c.player.veh != "" or (c.player.ground and c.player.vel.length() < 8)):
		mode = "discover"
		t = 0.0
		shot = queue.pop_front()
		shot.yaw = c.player.yaw
	if mode == "discover":
		if t > (5.5 if shot.kind != "biome" else 4.6): _end_shot()
	# title card
	if title_t < 0 and not plays and not titles.is_empty() and not busy() and c.state == "play" and not open:
		var d: Dictionary = titles.pop_front()
		title_t = 0.0
		big.text = d.title
		small.text = d.text
		c.sfx.play("chime", -8)
	big.visible = not open
	small.visible = big.visible
	if plays and title_t >= 0.0: title_t = maxf(title_t, 4.6) # it goes quickly when a game begins under it
	if title_t >= 0:
		if big.visible: title_t += dt
		var a := clampf(minf(title_t / 0.6, (5.0 - title_t) / 0.8), 0, 1)
		big.modulate.a = a
		small.modulate.a = clampf(minf((title_t - 0.4) / 0.6, (5.0 - title_t) / 0.8), 0, 1)
		if title_t > 5.0: title_t = -1.0
	bar = lerpf(bar, 1.0 if mode == "discover" else 0.0, 1.0 - exp(-6 * dt))
	var h: float = bars[0].get_viewport_rect().size.y * 0.115 * bar
	bars[0].offset_bottom = h
	bars[1].offset_top = -h
	skip.modulate.a = 0.75 if mode == "intro" and t > 0.8 and t < HIT else 0.0

## Called after the player's own camera is set.
func camera() -> void:
	if mode != "discover": return
	var p: Player = c.player
	var u := t / 5.0
	var e := smoothstep(0.0, 1.0, minf(1.0, t / 2.2)) * smoothstep(0.0, 1.0, minf(1.0, ((5.5 if shot.kind != "biome" else 4.6) - t) / 0.7))
	var from := view.cam.transform
	var focus := p.l + Vector3(0, 1.6, 0)
	var to: Transform3D
	if p.veh != "":
		var b := Basis(p.q)
		var o := b * (Vector3(sin(0.6 + u * 1.3), 0.28, cos(0.6 + u * 1.3)) * 17.0)
		to = Transform3D(Basis.looking_at(-o, b.y), focus + o)
	else:
		var a: float = shot.yaw + 0.5 - u * 0.9
		var o := Vector3(sin(a) * (7 + u * 16), 4 + u * 17, cos(a) * (7 + u * 16))
		var at := focus + o
		at.y = maxf(at.y, p.surface(Vector3(at.x, 250, at.z)) + 3.0)
		to = Transform3D(Basis.looking_at(focus + Vector3(0, 2, 0) - Vector3(sin(a), 0, cos(a)) * 26 - at, Vector3.UP), at)
	view.cam.transform = from.interpolate_with(to, e)
	p.avatar.visible = p.veh == "" and e > 0.15
	p.hand.visible = false
