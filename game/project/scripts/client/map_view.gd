class_name MapView
extends Control
## The map, like the one in the launcher: every world as a ball seen from space that unrolls into a flat map of the
## ground as you zoom in. Only ground this player has found is shown up close. While it is open the 3D world behind
## it is not drawn, so it is lighter than the game itself. shaders/map.gdshader draws the ball, pages of ground
## pictures come from GlobeWorld.map_page on other threads.

const PAGE := 256 ## pixels
const STEPS := [16, 4, 1] ## blocks per pixel, one kind of page for each
const FROM := [0.06, 0.25, 1.2] ## pixels per block from which each kind is used
const KEEP := 72 ## pages in memory, a quarter of a megabyte each
const CLOSEST := 5.0 ## pixels per block
const MASK := 128 ## blocks for one dot of the picture of what was found
const ALL := "" ## planet: all of them
const WORDS := {"city": "City", "town": "Town", "settlement": "Settlement", "ruin": "Ruin", "monument": "Monument", "landmark": "Landmark", "cavern": "Cave", "underground": "Underground", "industrial": "Works", "mine": "Mine", "science": "Research site", "wreck": "Wreck", "underwater": "Under water", "rift": "Canyon", "springs": "Springs", "falls": "Waterfall", "region": "Region", "peak": "Mountain", "spires": "Rock spires", "volcano": "Volcano", "lake": "Lake", "table": "Table mountain", "arch": "Rock arch", "crater": "Crater"}

## What is worth keeping while the map is closed.
static var pages := {} ## key -> {tex, stale, used}
static var jobs := {} ## key -> {task, box, ...}
static var masks := {} ## planet -> {im, tex, n}
static var plan: ImageTexture ## the station from above
static var owner_: Dictionary = {} ## whose discoveries the pages show
static var last_zoom := 0.0
static var clock := 0
static var mist: NoiseTexture2D

var c
var planet := ALL
var p := {} ## the planet's data
var mid := Vector2.ZERO ## longitude and latitude, radians
var r := 300.0 ## pixels per radian: the radius of the ball
var want_r := 300.0
var goal = null ## where mid is going
var hold = null ## [screen point, longitude and latitude] that stays under the mouse while zooming
var flat_k := 0.0
var half := 700.0 ## half of the screen's diagonal
var mat := ShaderMaterial.new()
var ground := Control.new()
var marks := Control.new()
var worlds := Control.new()
var card := Kit.panel(14)
var bar := HBoxContainer.new()
var buttons := {}
var hover := Kit.panel(10)
var where := Kit.outlined(Kit.label("", 13, Kit.DIM))
var spots := [] ## found places here: {x, z, name, sign, what, text}
var spots_n := -1
var on_screen := [] ## [point, mark] of the last drawing
var last := []
var redraw_t := 0.0
var offer: PanelContainer ## "Taxi here", where the player clicked
var offer_on := Vector2.ZERO ## that place, in blocks
var moved := 0.0 ## how far the mouse was dragged since it was pressed
var discs := {} ## planet -> {node, at, r} in the picture of all worlds
var minis := [] ## [material, planet] waiting for their pictures

func setup(client) -> void:
	c = client
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true
	if not is_same(owner_, c.disc):
		owner_ = c.disc
		pages.clear()
		masks.clear()
	for k in pages: pages[k].stale = true # the land may have changed since
	if mist == null:
		mist = NoiseTexture2D.new()
		mist.width = 256; mist.height = 256
		mist.seamless = true
		mist.noise = FastNoiseLite.new()
		mist.noise.frequency = 0.012
		mist.noise.fractal_octaves = 4
	if not c.tree_exiting.is_connected(MapView.forget): c.tree_exiting.connect(MapView.forget)
	mat.shader = preload("res://shaders/map.gdshader")
	mat.set_shader_parameter("mist", mist)
	mat.set_shader_parameter("space", 1.0)
	var back: ColorRect = c.ui.full(ColorRect.new())
	back.material = mat
	add_child(back)
	for n in [ground, worlds, marks]: add_child(c.ui.full(n))
	ground.texture_filter = TEXTURE_FILTER_NEAREST
	ground.draw.connect(_draw_ground)
	worlds.draw.connect(_draw_worlds)
	Badge.smooth(marks)
	marks.draw.connect(_draw_marks)
	_controls()
	resized.connect(func(): last = [])
	var b: int = c.view.body
	if b < 0: show_planet(ALL)
	else:
		show_planet(Data.planets[b].id, true)
		if not _station() or _belt(): mid = _ll(_me().x, _me().y)
		if not _station(): want_r = _ground_r(last_zoom if last_zoom > 0.0 else 0.6)
		if last_zoom > 0.0: r = want_r # the first time it flies down from space
	get_viewport().disable_3d = true
	tree_exiting.connect(func(): get_viewport().disable_3d = false)

## Everything kept is let go when the game closes.
static func forget() -> void:
	for k in jobs: WorkerThreadPool.wait_for_task_completion(jobs[k].task)
	jobs.clear()
	pages.clear()
	masks.clear()
	plan = null
	mist = null

func _me() -> Vector2:
	var q: Array = c.player.pos()
	return Vector2(q[0], q[2])
func _station() -> bool: return planet != ALL and Space.flat(p) ## the station or an asteroid belt: a plan, not a ball
func _belt() -> bool: return planet != ALL and p.kind == "belt"
func _rad() -> float: return float(p.width) / TAU ## blocks for each radian
func _ground_r(zoom: float) -> float: return zoom * _rad()
func _zoom() -> float: return r / _rad() ## pixels per block
func _page_from() -> float: return maxf(FROM[0], 2.6 * half / _rad())
func _r_min() -> float: return maxf(150.0, minf(size.y * 0.36, size.x * 0.3)) if not _station() else _ground_r(0.8 if not _belt() else 0.14)
func _r_max() -> float: return _ground_r(CLOSEST)
func _here() -> bool: return planet != ALL and c.view.body == Data.planet_index[planet]

# ------------------------------------------------------------------ choosing a world
func show_planet(id: String, at_once := false) -> void:
	var from: Dictionary = discs.get(id, {})
	planet = id
	p = Data.planets[Data.planet_index[id]] if id != ALL else {}
	hold = null
	goal = null
	_no_offer()
	spots_n = -1
	last = []
	hover.visible = false
	where.text = ""
	if id != ALL:
		half = maxf(400.0, size.length() / 2)
		if _station(): mid = Vector2(PI, 0)
		else:
			var d: Dictionary = c.disc.get(id, {})
			if _here(): mid = _ll(_me().x, _me().y)
			elif not d.is_empty():
				var k: int = d.keys()[-1]
				mid = _ll((k >> 16) * 64 + 32, (k & 65535) * 64 + 32)
			else: mid = Vector2(1.6, 0.25)
		want_r = _r_min() if not _station() else _ground_r(1.2 if not _belt() else 0.17)
		if not from.is_empty() and not at_once: r = from.r
		else: r = want_r * 0.72
	_title()
	_bar()

func _title() -> void:
	for k in card.get_children(): k.free() # gone at once, so the card can shrink
	var out := []
	if planet == ALL: out = [Kit.label("All worlds", 24), Kit.label("Pick a world to look at.", 14, Kit.DIM)]
	else:
		var n: int = c.disc.get(planet, {}).size()
		var f := _spots().size()
		var t := "You haven't been here yet."
		if _station():
			if c.seen.has("place:" + planet): t = ""
		elif n > 0: t = "You've uncovered %s %s and found %s %s." % [Kit.commas(n), "area" if n == 1 else "areas", Kit.commas(f) if f else "no", "place" if f == 1 else "places"]
		out = [Kit.label(p.name, 24), Kit.label(p.tagline, 14, Kit.DIM, true)]
		if t: out.append(Kit.label(t, 14, Kit.WARM, true))
		if p.kind == "station" and c.part("guide").can(): out.append(Kit.label("Click a sign, and lights on the floor lead you there.", 13, Kit.ACCENT, true))
		elif not _belt() and c.part("ride").cant() == "" and c.part("ride").state() in ["", "ride"]: out.append(Kit.label("Click a place, and a taxi takes you there.", 13, Kit.ACCENT, true))
	for l in out: l.custom_minimum_size.x = 236 # known before the text is wrapped, or the card gets far too tall
	var col := Kit.col(out, 3)
	card.add_child(col)
	card.reset_size()

# ------------------------------------------------------------------ buttons
func _controls() -> void:
	add_child(card)
	card.position = Vector2(18, 70)
	card.mouse_filter = MOUSE_FILTER_IGNORE
	var right := Kit.col([_round("+", func(): zoom_by(1.8)), _round("−", func(): zoom_by(1 / 1.8))], 6)
	for k in right.get_children(): k.size_flags_horizontal = SIZE_SHRINK_END
	var me := Kit.button("Find me", find_me)
	me.icon = Glyph.tex("arrow")
	me.add_theme_constant_override("icon_max_width", 16)
	me.add_theme_stylebox_override("normal", Kit.pad_box(Kit.BG, Kit.LINE))
	right.add_child(me)
	c.ui.put(right, self, PRESET_BOTTOM_RIGHT, Vector2(-18, -18))
	var holder := PanelContainer.new()
	holder.add_theme_stylebox_override("panel", Kit.box(Kit.BG, 5, 6, Kit.LINE))
	holder.add_child(bar)
	bar.add_theme_constant_override("separation", 2)
	add_child(holder)
	holder.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	holder.grow_horizontal = GROW_DIRECTION_BOTH
	holder.grow_vertical = GROW_DIRECTION_BEGIN
	holder.offset_top = -58 if Controls.pad else -16 # above the line with the buttons
	holder.offset_bottom = holder.offset_top
	# all of them, then each planet with its moons and what floats nearby
	var groups := [[ALL]]
	for q in Data.planets:
		if q.kind == "planet": groups.append([q.id] + _family(q.id))
	for i in groups.size():
		if i:
			var line := ColorRect.new()
			line.color = Color(Kit.LINE, 0.5)
			line.custom_minimum_size.x = 1
			bar.add_child(line)
		for id in groups[i]:
			buttons[id] = _world_button(id)
			bar.add_child(buttons[id])
	add_child(where)
	where.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	where.offset_left = 18; where.offset_top = -38; where.offset_bottom = -16
	hover.visible = false
	hover.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(hover)

func _round(t: String, f: Callable) -> Button:
	var b := Kit.button(t, f)
	b.custom_minimum_size = Vector2(42, 42)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_stylebox_override("normal", Kit.box(Kit.BG, 5, 4, Kit.LINE))
	b.add_theme_stylebox_override("hover", Kit.box(Color(0.1, 0.2, 0.42, 0.95), 5, 4, Kit.GLOW))
	return b

## Moons of a planet, and a station that is closer to it than to any other.
func _family(id: String) -> Array:
	var out := []
	for q in Data.planets:
		if q.get("parent") == id: out.append(q.id)
		elif q.kind == "station":
			var near := ""
			for w in Data.planets: if w.kind == "planet" and (near == "" or Space.dist(Space.POS[w.id], Space.POS[q.id]) < Space.dist(Space.POS[near], Space.POS[q.id])): near = w.id
			if near == id: out.append(q.id)
	return out

func _world_button(id: String) -> Button:
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	b.custom_minimum_size = Vector2(76, 66)
	for k in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(k, Kit.box(Kit.CARD_HI if k == "hover" else Color.TRANSPARENT, 5))
	var big: bool = id != ALL and Data.planets[Data.planet_index[id]].kind == "planet"
	var face := _face(id, 36.0 if big else 24.0) if id != ALL else Kit.icon(Glyph.tex("orbits"), 38)
	b.add_child(face)
	face.position = Vector2(38, 25) - face.custom_minimum_size / 2
	face.size = face.custom_minimum_size
	var l := Kit.label(Data.planets[Data.planet_index[id]].name.trim_suffix(" Station") if id != ALL else "All worlds", 12, Kit.DIM)
	b.add_child(l)
	l.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	l.offset_top = -20; l.offset_bottom = -2
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.set_meta("label", l)
	b.draw.connect(func():
		var m := Vector2(38, 25)
		var rr := face.custom_minimum_size.x / 2
		if id == planet: b.draw_arc(m, rr + 3.5, 0, TAU, 40, Kit.GLOW, 2.0, true)
		if id != ALL and c.view.body == Data.planet_index[id]: b.draw_colored_polygon(_arrow(m + Vector2(rr + 3, -rr), 0.0, 6.0), Kit.GLOW)
		elif c.mates.values().any(func(q): return not q.has("last") and (q.b < 0 if id == ALL else q.b == Data.planet_index[id])): b.draw_circle(m + Vector2(rr + 2, -rr + 2), 3.5, c.FRIEND))
	b.pressed.connect(func():
		c.sfx.play("click", -14)
		show_planet(id))
	return b

func _bar() -> void:
	for id in buttons:
		buttons[id].queue_redraw()
		buttons[id].get_meta("label").add_theme_color_override("font_color", Kit.TEXT if id == planet else Kit.DIM)

## A little ball that shows a world.
func _face(id: String, d: float) -> Control:
	if Space.belt(Data.planet_index[id]): # a handful of rocks
		var f := Control.new()
		f.mouse_filter = MOUSE_FILTER_IGNORE
		f.custom_minimum_size = Vector2(d, d) * 1.5
		var col := Color(Data.planets[Data.planet_index[id]].map_color)
		f.draw.connect(func():
			for i in 13:
				var k := (i - 6) / 6.0
				var at := Vector2(d * (0.75 + 0.72 * k), d * (0.75 + 0.2 * sin(i * 2.4) + 0.16 * k * k))
				f.draw_circle(at, d * (0.045 + 0.05 * absf(sin(i * 1.7))) * (1.2 - 0.6 * absf(k)), col.darkened(0.3 * absf(sin(i * 3.1))), true, -1, true))
		return f
	if Data.planets[Data.planet_index[id]].kind == "station":
		var t := Kit.icon(null, d + 10)
		t.texture_filter = TEXTURE_FILTER_LINEAR
		t.modulate = Color(1.5, 1.5, 1.6)
		minis.append([t, id])
		return t
	var n := ColorRect.new()
	n.mouse_filter = MOUSE_FILTER_IGNORE
	n.custom_minimum_size = Vector2(d, d)
	var m := ShaderMaterial.new()
	m.shader = mat.shader
	m.set_shader_parameter("size", Vector2(d, d))
	m.set_shader_parameter("scale", d / 2 - 0.5)
	m.set_shader_parameter("ball", 0.0)
	m.set_shader_parameter("mid", Vector2(1.6 if id != "earth" else 4.5, 0.3))
	m.set_shader_parameter("sun", 1.0 if id != "earth" else 4.0)
	m.set_shader_parameter("glow", _glow(id))
	n.material = m
	minis.append([m, id])
	return n

static func _glow(id: String) -> Vector3:
	var k := Color(Data.planets[Data.planet_index[id]].sky.horizon).lerp(Color(Data.planets[Data.planet_index[id]].sky.day), 0.6)
	return Vector3(k.r, k.g, k.b)

# ------------------------------------------------------------------ from the ground to the screen and back
func _ll(x: float, z: float) -> Vector2: return Vector2(x, p.depth * 0.5 - z) / _rad()
func _block(ll: Vector2) -> Vector2: return Vector2(fposmod(ll.x / TAU, 1.0) * p.width, p.depth * 0.5 - ll.y * _rad())

## Longitude (from the middle) and latitude under a point, both in radians. The same sums as in the shader.
func _under(at: Vector2) -> Vector2:
	var q := at / r
	var flat := Vector2(q.x, mid.y - q.y)
	if flat_k >= 1.0: return flat
	if q.length_squared() > 0.9999: q = q.normalized() * 0.9999
	var z := sqrt(1.0 - q.length_squared())
	var n := Vector3(q.x, -q.y * cos(mid.y) + z * sin(mid.y), z * cos(mid.y) + q.y * sin(mid.y))
	return Vector2(atan2(n.x, n.z), asin(clampf(n.y, -1, 1))).lerp(flat, flat_k)

## Where a place is on the screen, from its middle. INF: on the far side.
func _screen(ll: Vector2) -> Vector2:
	var to := Vector2(wrapf(ll.x - mid.x, -PI, PI), ll.y)
	var flat := Vector2(to.x, mid.y - to.y)
	if flat_k >= 1.0: return flat * r
	var n := Vector3(cos(to.y) * sin(to.x), sin(to.y), cos(to.y) * cos(to.x))
	var z := n.y * sin(mid.y) + n.z * cos(mid.y)
	var ball := Vector2(n.x, -(n.y * cos(mid.y) - n.z * sin(mid.y)))
	if flat_k <= 0.0: return ball * r if z > 0.06 else Vector2.INF
	if z <= 0.0 and flat.length() * r > half * 2: return Vector2.INF
	var at := ball.lerp(flat, flat_k)
	for i in 5:
		var off := to - _under(at * r)
		at += Vector2(off.x / ((1.0 - flat_k) / maxf(0.2, cos(mid.y)) + flat_k), -off.y)
		at = at.limit_length(4.0)
	return at * r

func at_block(x: float, z: float) -> Vector2:
	var s := _screen(_ll(x, z))
	return s + size / 2 if s.is_finite() else s

# ------------------------------------------------------------------ every frame
func zoom_by(k: float, at = null) -> void:
	if planet == ALL:
		if k > 1.0: show_planet(Data.planets[c.view.body].id if c.view.body >= 0 else Space.nearest(c.player.pos()).id)
		return
	if k < 1.0 and want_r <= _r_min() * 1.01:
		if r < _r_min() * 1.15: show_planet(ALL)
		return
	_no_offer()
	want_r = clampf(want_r * k, _r_min(), _r_max())
	goal = null
	var q: Vector2 = (at if at != null else size / 2) - size / 2
	hold = [q, _under(q) + Vector2(mid.x, 0)] if q.length() < r * 0.8 or flat_k >= 1.0 else null

func find_me() -> void:
	if c.view.body < 0:
		show_planet(ALL)
		return
	var id: String = Data.planets[c.view.body].id
	if planet != id: show_planet(id)
	goal = _ll(_me().x, _me().y)
	hold = null
	want_r = maxf(want_r, _ground_r(0.8 if not _station() else 2.0))

func _process(dt: float) -> void:
	if c.ui.flash.color.a > 0.3: # something hurts: back to the game
		c.ui.close.call_deferred()
		return
	half = maxf(400.0, size.length() / 2)
	dt = minf(dt, 0.1)
	redraw_t -= dt
	_faces()
	if planet == ALL:
		_params()
		if redraw_t <= 0.0:
			redraw_t = 0.1
			worlds.queue_redraw()
			marks.queue_redraw()
		return
	if absf(want_r / r - 1.0) > 0.001: r *= pow(want_r / r, 1.0 - exp(-dt * (9.0 if goal == null else 4.0)))
	else: r = want_r
	flat_k = 1.0 if _station() else smoothstep(log(1.15), log(2.6), log(r / half))
	if hold != null:
		for i in 3: # keep what is under the mouse there
			var off: Vector2 = hold[1] - _under(hold[0]) - Vector2(mid.x, 0)
			mid += Vector2(wrapf(off.x, -PI, PI), off.y)
		if r == want_r: hold = null
	if goal != null:
		var d := Vector2(wrapf(goal.x - mid.x, -PI, PI), goal.y - mid.y)
		mid += d * (1.0 - exp(-dt * 7.0))
		if d.length() * r < 0.5: goal = null
	mid.x = fposmod(mid.x, TAU)
	var most := PI / 2 if flat_k >= 1.0 else 1.35
	mid.y = clampf(mid.y, -most, most)
	if flat_k >= 1.0 and not _station(): last_zoom = _zoom() if _here() else last_zoom
	_mask()
	_collect()
	var now_ := [mid, r, size, planet]
	if now_ != last:
		last = now_
		_params()
		ground.queue_redraw()
		redraw_t = 0.0
	if redraw_t <= 0.0:
		redraw_t = 0.1
		if spots_n != c.seen.size(): _title()
		_params() # the sun moves on
		marks.queue_redraw()
		_point(Controls.mouse(self))

func _params() -> void:
	mat.set_shader_parameter("size", size)
	var on := planet != ALL and not _station()
	mat.set_shader_parameter("ball", 1.0 if on else 0.0)
	worlds.visible = planet == ALL
	ground.visible = planet != ALL
	if not on: return
	var g: Dictionary = c.view.globes[planet]
	if c.view.want_map(planet): c.view._night_map(planet, g)
	var z := _zoom()
	mat.set_shader_parameter("scale", r)
	mat.set_shader_parameter("mid", mid)
	mat.set_shader_parameter("flat_k", flat_k)
	mat.set_shader_parameter("fog", smoothstep(log(0.95), log(2.2), log(r / half)))
	mat.set_shader_parameter("show", 1.0 - smoothstep(_page_from() * 1.05, _page_from() * 1.5, z))
	mat.set_shader_parameter("sun", atan2(-Space.SUN.z, Space.SUN.x) - Space.spin(p, c.view.time))
	mat.set_shader_parameter("glow", _glow(planet))
	mat.set_shader_parameter("cells", Vector2(p.width, p.depth) / 1024.0)
	mat.set_shader_parameter("pic", g.mat.get_shader_parameter("map"))
	mat.set_shader_parameter("lights", g.mat.get_shader_parameter("lights"))
	mat.set_shader_parameter("ball", 1.0 if g.map else 0.0)
	if g.map == null: last = [] # ask again
	mat.set_shader_parameter("found", masks[planet].tex if masks.has(planet) else null)

## Pictures of the worlds are made while the map is open, one after the other.
func _faces() -> void:
	var made := false
	for i in range(minis.size() - 1, -1, -1):
		var id: String = minis[i][1]
		if Data.planets[Data.planet_index[id]].kind == "station":
			if plan == null: _plan()
			if plan == null: continue
			minis[i][0].texture = plan
		else:
			if not c.view.cores.has(id): # getting a world ready takes a moment, so only one in a frame
				if made: continue
				made = true
			if c.view.want_map(id) == null: continue
			minis[i][0].set_shader_parameter("pic", c.view.globes[id].mat.get_shader_parameter("map"))
			minis[i][0].set_shader_parameter("ball", 1.0)
		minis.remove_at(i)

func _plan() -> void:
	var id: String = Data.planets[Station.body()].id
	if not jobs.has("plan"):
		var w: GlobeWorld = c.view.core(id)
		var box := []
		jobs.plan = {"task": WorkerThreadPool.add_task(func(): box.append(w.map_plan())), "box": box}
	elif WorkerThreadPool.is_task_completed(jobs.plan.task):
		WorkerThreadPool.wait_for_task_completion(jobs.plan.task)
		var w := int(Data.planets[Station.body()].width)
		var im := Image.create_from_data(w, w, false, Image.FORMAT_RGBA8, jobs.plan.box[0])
		im.generate_mipmaps()
		plan = ImageTexture.create_from_image(im)
		jobs.erase("plan")
		last = []

# ------------------------------------------------------------------ what was found
## One dot for every 128 blocks, for looking at a world from further away. Pages with new squares are made again.
func _mask() -> void:
	if _station(): return
	var d: Dictionary = c.disc.get(planet, {})
	var fresh := not masks.has(planet)
	if fresh:
		var im := Image.create_empty(p.width / MASK, p.depth / MASK, false, Image.FORMAT_R8)
		masks[planet] = {"im": im, "tex": ImageTexture.create_from_image(im), "n": 0}
	var m: Dictionary = masks[planet]
	if m.n == d.size(): return
	var keys := d.keys()
	for i in range(m.n, keys.size()):
		var k: int = keys[i]
		m.im.set_pixel(mini((k >> 16) >> 1, m.im.get_width() - 1), mini((k & 65535) >> 1, m.im.get_height() - 1), Color.WHITE)
		if fresh: continue
		for l in STEPS.size():
			var key := _key(l, ((k >> 16) * 64) / (PAGE * STEPS[l]), ((k & 65535) * 64) / (PAGE * STEPS[l]))
			if pages.has(key): pages[key].stale = true
	m.n = keys.size()
	m.tex.update(m.im)
	last = []
	_title()

func _key(l: int, x: int, z: int) -> String: return "%s:%d:%d:%d" % [planet, l, x, z]

func _ask(key: String, l: int, x: int, z: int) -> void:
	if jobs.size() >= 3 or jobs.has(key): return
	var span: int = PAGE * STEPS[l]
	var side := span / 64
	var f := PackedByteArray()
	f.resize(side * side)
	var d: Dictionary = c.disc.get(planet, {})
	var wide: int = p.width / 64
	var any := false
	for j in side:
		for i in side:
			if d.has(((x * side + i) % wide) * 65536 + z * side + j):
				f[j * side + i] = 1
				any = true
	if not any:
		pages[key] = {"tex": null, "stale": false, "used": clock}
		return
	if pages.has(key): pages[key].stale = false
	var w: GlobeWorld = c.view.core(planet)
	var box := []
	jobs[key] = {"task": WorkerThreadPool.add_task(func(): box.append(w.map_page(x * span, z * span, STEPS[l], PAGE, f))), "box": box, "w": w, "x": x * span, "z": z * span, "step": STEPS[l], "of": owner_}

func _collect() -> void:
	for key in jobs.keys():
		var j: Dictionary = jobs[key]
		if key == "plan" or not WorkerThreadPool.is_task_completed(j.task): continue
		WorkerThreadPool.wait_for_task_completion(j.task)
		jobs.erase(key)
		if not is_same(j.of, owner_): continue
		var im := Image.create_from_data(PAGE, PAGE, false, Image.FORMAT_RGBA8, j.w.map_live(j.box[0], j.x, j.z, j.step, PAGE))
		if pages.has(key) and pages[key].tex: pages[key].tex.update(im)
		else: pages[key] = {"tex": ImageTexture.create_from_image(im), "stale": false, "used": clock}
		if pages.size() > KEEP * 2 or pages.values().filter(func(q): return q.tex != null).size() > KEEP:
			var old := pages.keys()
			old.sort_custom(func(a, b): return pages[a].used < pages[b].used)
			for i in old.size() / 4: pages.erase(old[i])
		ground.queue_redraw()

func _level() -> int:
	var z := _zoom()
	var l := -1
	for i in STEPS.size(): if z >= (FROM[i] if i else _page_from()): l = i
	return l

func _draw_ground() -> void:
	clock += 1
	if planet == ALL: return
	var z := _zoom()
	if _belt(): return _draw_rocks(z)
	if _station():
		if plan:
			var w := float(p.width) * z
			ground.draw_texture_rect(plan, Rect2(at_block(0, 0), Vector2(w, w)), false)
		return
	if flat_k < 1.0: return
	var now_ := _level()
	for l in now_ + 1: _draw_level(l, z, l == now_)
	_draw_claims(z)

## The asteroids of a belt from above, each in the colour of its stone, with its crystals.
func _draw_rocks(z: float) -> void:
	var w := float(p.width) * z
	ground.draw_rect(Rect2(at_block(0, 0), Vector2(w, w)), Color(0.25, 0.42, 0.8, 0.35), false, 1.0)
	var list: PackedFloat32Array = c.view.core(planet).rocks()
	for i in range(0, list.size(), 7):
		var at := at_block(list[i], list[i + 2])
		var rr := maxf(2.0, list[i + 3] * z)
		if not Rect2(Vector2.ZERO, size).grow(rr * 1.5).has_point(at): continue
		var kind: Dictionary = p.rocks.kinds[int(list[i + 4])]
		var edge := PackedVector2Array()
		var n := 9 if rr < 8.0 else 18
		for k in n: edge.append(at + Vector2.from_angle(TAU * k / n) * rr * (1.0 + 0.16 * sin(k * 2.7 + i) + 0.1 * sin(k * 5.1 + i * 2)))
		var col := Color(Data.blocks[Data.bid(kind.crust)].color).lightened(0.12)
		ground.draw_colored_polygon(edge, col)
		if list[i + 5] > 0.0: ground.draw_circle(at, rr * 0.5, col.lightened(0.18)) # level ground
		if kind.has("gem"): for k in 4: ground.draw_circle(at + Vector2.from_angle(k * 1.7 + i) * rr * 0.8, maxf(1.0, rr * 0.16), Color(Data.blocks[Data.bid(kind.gem)].color))

## All pages of one kind on the screen. Coarser ones only fill in until the right ones are there.
func _draw_level(l: int, z: float, ask: bool) -> void:
	var span: int = PAGE * STEPS[l]
	var m := _block(mid)
	var a := m - size / 2 / z
	var b := m + size / 2 / z
	var wide: int = ceili(float(p.width) / span)
	var missing := false
	for turn in range(floori(a.x / p.width), floori(b.x / p.width) + 1):
		var off: float = turn * float(p.width)
		for x in range(maxi(0, floori((a.x - off) / span)), mini(wide - 1, floori((b.x - off) / span)) + 1):
			for y in range(maxi(0, floori(a.y / span)), mini(ceili(float(p.depth) / span) - 1, floori(b.y / span)) + 1):
				var key := _key(l, x, y)
				var q: Dictionary = pages.get(key, {})
				if ask and (q.is_empty() or q.stale):
					_ask(key, l, x, y)
					missing = true
				if q.is_empty() or q.tex == null: continue
				q.used = clock
				ground.draw_texture_rect(q.tex, Rect2((Vector2(x * span + off, y * span) - m) * z + size / 2, Vector2(span, span) * z), false)
	if missing: last = [] # comes back next frame

func _draw_claims(z: float) -> void:
	if z < 0.04: return
	var b: int = Data.planet_index[planet]
	var side := Vector2.ONE * maxf(3, Plots.SIZE * z)
	var all: Dictionary = c.land.by[b]
	for k in all:
		var box := Rect2(at_block(Plots.px(k) * Plots.SIZE, Plots.pz(k) * Plots.SIZE), side)
		if not Rect2(Vector2.ZERO, size).intersects(box): continue
		var o: String = all[k]
		var col: Color = c.land_color(o)
		ground.draw_rect(box, Color(col, 0.34))
		# a line only where the land ends, so a nation reads as one shape
		for e in [[1, 0, Vector2(side.x, 0), Vector2(side.x, side.y)], [-1, 0, Vector2.ZERO, Vector2(0, side.y)], [0, 1, Vector2(0, side.y), Vector2(side.x, side.y)], [0, -1, Vector2.ZERO, Vector2(side.x, 0)]]:
			var n := Plots.beside(b, k, e[0], e[1])
			if n >= 0 and all.get(n, "") == o: continue
			ground.draw_line(box.position + e[2], box.position + e[3], Color(0.02, 0.04, 0.1, 0.55), 4.0)
			ground.draw_line(box.position + e[2], box.position + e[3], col.lightened(0.25), 2.0)
	for k in c.land.odd[b]: # plots that two owners share since the days of 32 by 32
		for i in 4:
			var o: String = c.land.odd[b][k][i]
			if o == "": continue
			var box := Rect2(at_block(Plots.px(k) * Plots.SIZE + (i & 1) * 32, Plots.pz(k) * Plots.SIZE + (i >> 1) * 32), side / 2)
			var col: Color = c.land_color(o)
			ground.draw_rect(box, Color(col, 0.34))
			ground.draw_rect(box, Color(col, 0.95), false, 1.0)
	if z < 0.12: return
	for o in c.land.own: # its emblem in the middle of a nation's land
		if o[0] != "n": continue
		var ks: PackedInt32Array = c.land.land(o, b)
		if ks.is_empty(): continue
		var mean := Vector2.ZERO
		for k in ks: mean += Vector2(Plots.px(k), Plots.pz(k))
		mean /= ks.size()
		var best := ks[0]
		for k in ks: if mean.distance_squared_to(Vector2(Plots.px(k), Plots.pz(k))) < mean.distance_squared_to(Vector2(Plots.px(best), Plots.pz(best))): best = k
		var w := clampf(side.x * 0.7, 16.0, 48.0)
		ground.draw_texture_rect(Crest.tex_of(c.holder(o)), Rect2(at_block(Plots.px(best) * Plots.SIZE, Plots.pz(best) * Plots.SIZE) + (side - Vector2.ONE * w) / 2, Vector2.ONE * w), false, Color(1, 1, 1, 0.9))

# ------------------------------------------------------------------ marks
func _spots() -> Array:
	if spots_n == c.seen.size(): return spots
	spots_n = c.seen.size()
	spots = []
	if p.kind == "station":
		for id in Guide.data().places:
			var g := Guide.find(id)
			if g.has("pos"): spots.append({"guide": id, "x": float(g.pos[0]), "z": float(g.pos[2]), "name": g.name, "text": g.text, "what": Guide.district(g.pos), "sign": Badge.of(g.icon), "col": Kit.WARM})
		return spots
	for q in Data.places.get(planet, []):
		if not c.seen.has("place:" + q.id): continue
		var kind: String = q.get("kind", "")
		spots.append({"ride": q.id, "x": float(q.x), "z": float(q.z), "name": q.name, "text": q.get("text", ""), "what": WORDS.get(kind, "Place"), "sign": Badge.of(kind, "nature" if q.get("natural", false) else "monument"), "col": Kit.TEXT})
	for key in c.seen:
		if not str(key).begins_with("hidden:%s:" % planet): continue
		var h := Hidden.about(key)
		if not h.is_empty(): spots.append({"x": float(h.x), "z": float(h.z), "name": h.title, "text": h.text, "what": "Hidden place", "sign": "hidden", "col": Kit.TEXT})
	return spots

## Everything with a sign on this world, the most important first.
func _marks() -> Array:
	var b: int = Data.planet_index[planet]
	var out := []
	if _here(): out.append({"x": _me().x, "z": _me().y, "name": "You", "me": true, "col": Kit.GLOW})
	for peer in c.mates:
		var q: Dictionary = c.mates[peer]
		var who: Dictionary = c.ents.people.get(peer, {})
		if q.b != b or not who.has("card"): continue
		var at: Array = c.mate_pos(peer)
		if q.has("last"):
			out.append({"x": float(at[0]), "z": float(at[2]), "name": who.card.name + ", last seen", "what": "There is a bounty on them", "col": c.HUNTED, "sign": "skull"})
			continue
		out.append({"x": float(at[0]), "z": float(at[2]), "name": who.card.name, "ride": "friend:" + str(who.card.id), "what": "Friend", "col": c.FRIEND, "dot": true, "sign": "friend"})
	for s in c.ents.ships.values():
		if s.b == b and s.owner == c.my_id and s.id != c.player.veh: out.append({"x": float(s.pos[0]), "z": float(s.pos[2]), "name": Data.item(s.item).name, "what": "Your ship", "sign": Badge.of_ride(s.item), "col": Kit.WARM})
	if c.home.get("b", -1) == b and not _station(): out.append({"x": float(c.home.pos[0]), "z": float(c.home.pos[2]), "name": "Home", "ride": "home", "what": "You wake up here", "sign": "home", "col": Kit.TEXT})
	return out + _spots()

static func _arrow(at: Vector2, yaw: float, s: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in [Vector2(0, -1), Vector2(0.75, 0.85), Vector2(0, 0.45), Vector2(-0.75, 0.85)]: out.append(at + (q * s).rotated(-yaw))
	return out

func _text(f: Font, at: Vector2, t: String, px: int, col: Color) -> void:
	marks.draw_string_outline(f, at, Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px, 5, Color(0.01, 0.02, 0.05, 0.75))
	marks.draw_string(f, at, Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

func _draw_marks() -> void:
	on_screen = []
	if planet == ALL: return
	var f := get_theme_default_font()
	var area := Rect2(Vector2.ZERO, size)
	var taken: Array[Rect2] = []
	var list := []
	for m in _marks():
		var at := at_block(m.x, m.z)
		if at.is_finite() and area.has_point(at): list.append([at, m])
	var room := [] # signs that would cover another one wait until there is room, the important ones come first
	for q in list:
		var box := Rect2(q[0] - Vector2(12, 12), Vector2(24, 24))
		if q[1].has("sign") and not q[1].has("text"): for i in 6: # one's own things beside each other, such as a ship at home
			if not taken.any(func(t): return t.intersects(box.grow(4))): break
			q[0].x += 12
			box.position.x += 12
		if q[1].has("text") and taken.any(func(t): return t.intersects(box)): continue
		taken.append(box)
		room.append(q)
	list = room
	var names := []
	for q in list: # a name only where there is room for it
		var at: Vector2 = q[0]
		var m: Dictionary = q[1]
		var w := f.get_string_size(Words.say(m.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var box := Rect2(at + Vector2(17 if m.has("sign") else 12, -8), Vector2(w + 4, 16))
		if taken.any(func(t): return t.intersects(box)): continue
		taken.append(box)
		names.append([box.position + Vector2(1, 13), m.name, m.col])
	list.reverse()
	for q in list:
		var at: Vector2 = q[0]
		var m: Dictionary = q[1]
		on_screen.push_front(q)
		if m.has("me"):
			for k in [[17, Color(0.01, 0.03, 0.1, 0.6)], [15.5, Color.WHITE], [11, Badge.strong(Kit.ACCENT)]]: marks.draw_colored_polygon(_arrow(at, c.player.yaw, k[0]), k[1])
		elif m.has("sign"): Badge.draw(marks, m.sign, at, 17.0 if m.sign == "home" or m.get("what") == "Your ship" else 15.0, m.col if m.sign == "friend" else Color.TRANSPARENT)
		else:
			for k in [[8.0, Color(0.01, 0.03, 0.1, 0.6)], [7.0, Color.WHITE], [4.6, Color(Badge.INK)]]: marks.draw_circle(at, k[0], k[1], true, -1, true)
	for q in names: _text(f, q[0], q[1], 13, q[2].lerp(Color.WHITE, 0.75))
	if offer:
		var at := at_block(offer_on.x, offer_on.y)
		if at.is_finite(): for k in [[5.0, 3.0], [13.0, 2.0]]: marks.draw_arc(at, k[0], 0, TAU, 32, Kit.WARM, k[1], true)

## The card and the line of text for what is under the mouse.
func _point(at: Vector2) -> void:
	var best: Dictionary = {}
	var near := 18.0
	var inside: bool = (Controls.pointed(get_viewport()) == self or Controls.pad and Controls.me.pointer.roam)
	if inside: for q in on_screen: if q[0].distance_to(at) < near:
		near = q[0].distance_to(at)
		best = q[1]
	if best.has("me"): best = {}
	if best.is_empty() or offer: hover.visible = false
	else:
		if not hover.visible or hover.get_meta("of", "") != best.name:
			hover.set_meta("of", best.name)
			for k in hover.get_children(): k.free()
			var l := [Kit.label(best.name, 16), Kit.label("", 13, Kit.ACCENT)]
			if best.get("text", ""): l.append(Kit.label(best.text, 13, Kit.DIM, true))
			for k in l: k.custom_minimum_size.x = 230
			var col := Kit.col(l, 2)
			hover.add_child(col)
			hover.reset_size()
		var t: String = best.get("what", "")
		if _here(): t += "   " + Ui.dist_text(Vector2(Space.wrap_dx(p, best.x - _me().x), best.z - _me().y).length())
		hover.get_child(0).get_child(1).text = t
		hover.visible = true
		var to := at + Vector2(18, 14)
		if to.x + hover.size.x > size.x - 8: to.x = at.x - hover.size.x - 14
		if to.y + hover.size.y > size.y - 8: to.y = at.y - hover.size.y - 10
		hover.position = to.round()
	var line := ""
	if inside and flat_k >= 1.0 and not _station():
		var b := _block(_under(at - size / 2) + Vector2(mid.x, 0))
		if b.y >= 0 and b.y < p.depth and c.disc.get(planet, {}).has((int(b.x) >> 6) * 65536 + (int(b.y) >> 6)):
			line = Data.biome_info(planet, c.view.core(planet).biome(int(b.x), int(b.y))).get("name", "")
			if c.opt.coords: line += "   %d, %d" % [b.x, b.y]
	where.text = line

# ------------------------------------------------------------------ all worlds
const BELTS := {"earth": ["quarry", "lantern"], "oruna": ["cinder", "frostfall"], "sun": ["drift"]} ## what each asteroid belt lies closest to
## Not to scale: planets on wide rings around the sun, moons close to their planet.
func _place_discs() -> void:
	var m := Vector2(size.x * 0.5, size.y * 0.47)
	var main := Data.planets.filter(func(q): return q.kind == "planet")
	for i in main.size():
		var a := PI * 0.86 + TAU * i / main.size()
		var ring := Vector2(size.x * (0.27 + 0.05 * i), size.y * (0.2 + 0.04 * i))
		_disc(main[i].id, m + Vector2(cos(a), sin(a)) * ring, 48.0, m, ring)
		var kids := _family(main[i].id)
		for j in kids.size():
			var o := Vector2(96 + 42 * j, 40 + 20 * j)
			var b := -0.6 + 4.24 * j
			_disc(kids[j], discs[main[i].id].at + Vector2(cos(b), sin(b)) * o, 15.0, discs[main[i].id].at, o)
		for j in BELTS.get(main[i].id, []).size(): # further out, on the same rings
			var o: Vector2 = Vector2(96 + 42 * (kids.size() + j), 40 + 20 * (kids.size() + j))
			var b: float = 2.6 - 1.5 * float(j)
			_disc(str(BELTS[main[i].id][j]), discs[main[i].id].at + Vector2(cos(b), sin(b)) * o, 13.0, discs[main[i].id].at, o)
	for id: String in BELTS.sun: _disc(id, m + Vector2(0.12, 1.0) * Vector2(size.x, size.y * 0.33), 13.0, m, Vector2.ZERO)

func _disc(id: String, at: Vector2, rr: float, around: Vector2, ring: Vector2) -> void:
	if not discs.has(id):
		var n := _face(id, rr * 2)
		worlds.add_child(n)
		n.size = n.custom_minimum_size
		discs[id] = {"node": n}
	discs[id].merge({"at": at, "r": rr, "around": around, "ring": ring}, true)
	discs[id].node.position = at - discs[id].node.size / 2

func _draw_worlds() -> void:
	_place_discs()
	var f := get_theme_default_font()
	var m := Vector2(size.x * 0.5, size.y * 0.47)
	for id in discs:
		var d: Dictionary = discs[id]
		var line := PackedVector2Array()
		for i in 97: line.append(d.around + Vector2(cos(i * TAU / 96), sin(i * TAU / 96)) * d.ring)
		worlds.draw_polyline(line, Color(0.25, 0.42, 0.8, 0.45), 1.2, true)
	for i in 14: worlds.draw_circle(m, 40.0 + 60.0 * pow(1.0 - i / 14.0, 1.6), Color(1.0, 0.42, 0.1, 0.035))
	worlds.draw_circle(m, 40, Color(1.0, 0.55, 0.16), true, -1, true)
	worlds.draw_circle(m, 34, Color(1.0, 0.72, 0.3), true, -1, true)
	worlds.draw_circle(m, 25, Color(1.0, 0.86, 0.52), true, -1, true)
	var over := _disc_at(Controls.mouse(self))
	var in_space: String = Space.nearest(c.player.pos()).id if c.view.body < 0 and c.player.pos_ok else ""
	var near := {} # world -> friends who fly in space, closest to it
	for peer in c.mates:
		if c.mates[peer].b < 0 and not c.mates[peer].has("last") and c.ents.people.get(peer, {}).has("card"): near.get_or_add(Space.nearest(c.mates[peer].pos).id, []).append(c.ents.people[peer].card.name + " (in space)")
	for id in discs:
		var d: Dictionary = discs[id]
		if id == over: worlds.draw_arc(d.at, d.r + 6, 0, TAU, 48, Kit.GLOW, 2.0, true)
		var b: int = Data.planet_index[id]
		var names := [[Data.planets[b].name, Kit.TEXT if d.r > 20 or id == over else Kit.DIM]]
		if c.view.body == b: names.append(["You are here", Kit.GLOW])
		elif in_space == id: names.append(["You are flying near here", Kit.GLOW])
		var friends := []
		for peer in c.mates: if c.mates[peer].b == b and not c.mates[peer].has("last") and c.ents.people.get(peer, {}).has("card"): friends.append(c.ents.people[peer].card.name)
		friends.append_array(near.get(id, []))
		if friends: names.append([", ".join(friends.slice(0, 3)) + (" and %d more" % (friends.size() - 3) if friends.size() > 3 else ""), c.FRIEND])
		var hunted := []
		for peer in c.mates: if c.mates[peer].has("last") and (c.mates[peer].b == b or c.mates[peer].b < 0 and Space.nearest(c.mates[peer].pos).id == id) and c.ents.people.get(peer, {}).has("card"): hunted.append(c.ents.people[peer].card.name)
		if hunted: names.append(["Last seen: " + ", ".join(hunted.slice(0, 3)), c.HUNTED])
		var y: float = d.at.y + d.r + 20
		for q in names:
			var w := f.get_string_size(Words.say(q[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			worlds.draw_string_outline(f, Vector2(d.at.x - w / 2, y), Words.say(q[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0, 0, 0, 0.7))
			worlds.draw_string(f, Vector2(d.at.x - w / 2, y), Words.say(q[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, q[1])
			y += 16

func _disc_at(at: Vector2) -> String:
	for id in discs: if discs[id].at.distance_to(at) < discs[id].r + 10: return id
	return ALL

# ------------------------------------------------------------------ controller
## The left stick moves over the map, the triggers and the right stick go closer. Between the worlds the pointer moves instead.
func pad_help() -> String: return "[pad:ls] Move   [pad:rs] Zoom"

func pad_sticks(ls: Vector2, rs: Vector2, dt: float) -> bool:
	var q: Pointer = Controls.me.pointer
	if planet != ALL:
		var by := -rs.y + float(Controls.me.held.get("rt", 0.0)) - float(Controls.me.held.get("lt", 0.0))
		if absf(by) > 0.05: zoom_by(exp(by * 2.2 * dt), size / 2)
	if ls == Vector2.ZERO: return q.roam
	if planet == ALL:
		if not q.roam: q.spot = size / 2 if q.on == null else q.spot
		q.spot = (q.spot + ls * 620.0 * dt).clamp(Vector2(20, 20), size - Vector2(20, 20))
		return true
	goal = null
	hold = null
	mid += Vector2(ls.x / lerpf(maxf(0.25, cos(mid.y)), 1.0, flat_k), -ls.y) * 640.0 * dt / r
	q.spot = size / 2
	return true

# ------------------------------------------------------------------ mouse
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		if planet == ALL:
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if _disc_at(e.position) != ALL else CURSOR_ARROW
			return
		if e.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			if moved > 6.0: _no_offer()
			goal = null
			hold = null
			moved += e.relative.length()
			mid += Vector2(-e.relative.x / (lerpf(maxf(0.25, cos(mid.y)), 1.0, flat_k)), e.relative.y) / r
	elif e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP: zoom_by(1.32, e.position)
			MOUSE_BUTTON_WHEEL_DOWN: zoom_by(1 / 1.32, e.position)
			MOUSE_BUTTON_LEFT:
				moved = 0.0
				if planet == ALL and _disc_at(e.position) != ALL: show_planet(_disc_at(e.position))
				elif e.double_click: zoom_by(2.5, e.position)
			_: return
		if e.button_index != MOUSE_BUTTON_LEFT or e.double_click or planet == ALL: _no_offer()
		accept_event()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and moved < 6.0 and planet != ALL: _offer(e.position)

func _no_offer() -> void:
	if offer: offer.queue_free()
	offer = null

## A taxi to where the player clicked, for this many credits.
func _offer(at: Vector2) -> void:
	_no_offer()
	var mark := {}
	var near := 18.0
	for q in on_screen: if q[0].distance_to(at) < near:
		near = q[0].distance_to(at)
		mark = q[1]
	if mark.has("me"): return
	if mark.has("guide") and c.part("guide").can():
		offer_on = Vector2(mark.x, mark.z)
		return _put_offer(at, mark.name, Kit.button("Show me the way", func(): c.part("guide").lead(mark.guide), true), "pin")
	var ll := _under(at - size / 2) + Vector2(mid.x, 0)
	if flat_k < 1.0 and mark.is_empty(): return # from space only what has a sign, a finger is as wide as a country
	var b := _block(ll)
	var q: Dictionary = c.part("ride").on_map(Data.planet_index[planet], b.x, b.y, mark)
	if q.is_empty(): return
	offer_on = Vector2(q.to.x, q.to.z)
	_put_offer(at, "" if q.name == "Here" else q.name, Kit.button("Taxi here   " + ("Free" if q.cost == 0 else Kit.money(q.cost)), func(): c.part("ride").call_to(q.id), true), "taxi")

func _put_offer(at: Vector2, name_: String, go: Button, icon: String) -> void:
	offer = Kit.panel(10)
	go.icon = Glyph.tex(icon)
	go.expand_icon = true
	go.add_theme_constant_override("icon_max_width", 20)
	offer.add_child(Kit.col(([] if name_ == "" else [Kit.label(name_, 16)]) + [Kit.sized(go, 170, 40)], 6))
	add_child(offer)
	offer.reset_size()
	offer.position = (at + Vector2(-offer.size.x / 2, 16)).clamp(Vector2(8, 60), size - offer.size - Vector2(8, 90)).round()
	hover.visible = false
	c.sfx.play("click", -10)
