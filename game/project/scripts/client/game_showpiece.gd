extends GameView
## Showpiece on the player's side: choosing a theme, the own plot, filling and taking back, and the tour with the stars.
## Themes and stars are chosen like things on the belt, with the number keys, the wheel or the shoulder buttons.
## The rules: server/round_showpiece.gd and showground.gd.

const GOLD := Color("#FFC861")
var world: Node3D
var bar: Control
var hint: KeyText
var ghost: MeshInstance3D ## the space that would be filled
var from = null ## first corner of a filling
var state := -1
var place_ := -1 ## which stop of the tour is shown
var picked := -1
var since := 0.0 ## when this part began
var votes := [0, 0]
var stands := 0.0
var counted := 99
var signs: Array = []
var third := -1
var ticks := 0

func setup() -> void:
	if world == null: _build()
	for i in d.scores.keys(): _sign(int(i))
	votes = [int(d.get("votes", 0)), int(d.get("voters", 0))]
	if state != int(d.state) or place_ != int(d.get("stop", -1)):
		state = int(d.state)
		place_ = int(d.get("stop", -1))
		since = c.now
		from = null
		picked = -1
		ticks = 0
		c.player.slot = 0 if state == Showground.BUILD else 8
		if state in [Showground.CHOOSE, Showground.TOUR, Showground.END] and c.ui.name_ == "bag": c.ui.close()
		if state == Showground.BUILD: c.sfx.play("gong", -8, 1.3)
		elif state == Showground.TOUR: c.sfx.play("chime", -8, 0.9)
	elif d.get("shown", false): c.sfx.play("cheer", -14)
	_hints()

func _build() -> void:
	world = Node3D.new()
	c.view.add_child(world)
	var s := Showground.setting(d.setting)
	if s.has("planet"): c.view.scene = {"planet": Data.planets[Data.planet_index[s.planet]], "up": s.up, "sun": Vector3(s.sun[0], s.sun[1], s.sun[2]).normalized()}
	for i in int(d.plots):
		var m := Showground.mid(i, d.plots)
		var frame := _box(Vector3(Showground.SIZE, 0, Showground.SIZE), Color(color(i), 0.95), 0.12)
		frame.position = m + Vector3(0, 0.05, 0)
		world.add_child(frame)
		if mine() == i: # how high it may get
			var all := _box(Vector3(Showground.SIZE, Showground.HIGH, Showground.SIZE), Color(color(i), 0.22), 0.06)
			all.position = frame.position
			world.add_child(all)
		var l := Label3D.new()
		l.font = Kit.bold()
		l.font_size = 64
		l.outline_size = 16
		l.pixel_size = 0.012
		l.modulate = color(i).lightened(0.4)
		l.position = m + Vector3(0, 0.06, (Showground.SIZE / 2.0 + 2.6) * -signf(m.z)) # lies on the way, where it covers nothing
		l.rotation = Vector3(-PI / 2, 0.0 if m.z < 0 else PI, 0)
		world.add_child(l)
		signs.append(l)
		_sign(i)
	if s.has("planet"): _under(Color(s.air))
	ghost = MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3.ONE
	ghost.mesh = b
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(Kit.ACCENT, 0.3)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ghost.material_override = mat
	ghost.visible = false
	world.add_child(ghost)
	bar = Control.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.ui.full(bar)
	add_child(bar)
	bar.draw.connect(_paint)
	hint = Kit.keys("", 15, Kit.TEXT)
	hint.align = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_top = -168
	hint.offset_bottom = -142

## What is below: air that gets lighter far away, and clouds as blocky as those above.
func _under(air: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[0.0, air.darkened(0.16)], [160.0, air.darkened(0.1)], [700.0, air], [1500.0, Color(air, 0.0)]]
	for i in 3: for k in 40:
		var q := []
		for r in [rings[i], rings[i + 1]]: for a in [k, k + 1]: q.append([Vector3(cos(a * TAU / 40), 0, sin(a * TAU / 40)) * r[0], r[1]])
		for n in [0, 1, 2, 1, 3, 2]:
			st.set_color(q[n][1])
			st.add_vertex(q[n][0])
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog = true
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	n.material_override = mat
	n.position.y = -60.0
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(n)
	var box := BoxMesh.new()
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = air.lerp(Color.WHITE, 0.62)
	white.disable_fog = true
	box.material = white
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box
	mm.instance_count = 150
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var at := Vector3.ZERO
	for i in 150: # three slabs to a cloud
		if i % 3 == 0:
			var far := rng.randf_range(60.0, 620.0)
			at = Vector3(far, rng.randf_range(-52.0, -34.0), 0).rotated(Vector3.UP, rng.randf() * TAU)
		var size_ := Vector3(rng.randi_range(4, 10) * 6.0, 5.0, rng.randi_range(3, 8) * 6.0)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(size_), at + Vector3(rng.randi_range(-4, 4) * 6.0, (i % 3) * 2.0, rng.randi_range(-4, 4) * 6.0)))
	var clouds := MultiMeshInstance3D.new()
	clouds.multimesh = mm
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(clouds)

func done() -> void:
	c.view.scene = {}
	c.player.hand.visible = true
	_own_eyes()
	if world: world.queue_free()
	world = null

func color(i: int) -> Color: return Color(Showground.COLORS[i % Showground.COLORS.size()])
func mine() -> int: return int(d.plot[d.me]) if int(d.me) >= 0 else -1
func pos(p: Vector3) -> Vector3: return c.view.loc(Stage.at(d.slot, p))
func in_it() -> bool: return int(d.me) >= 0 and seat(int(d.me)).get("state", "") == "in"
func builders(k: int) -> String: return " and ".join(range(d.plot.size()).filter(func(i): return int(d.plot[i]) == k).map(func(i): return str(seat(i).get("name", ""))))

## While somebody builds it says whose plot it is. On the tour nobody knows, until the stars are given.
func _sign(i: int) -> void:
	if i >= signs.size(): return
	var open: bool = int(d.state) < Showground.TOUR or d.scores.has(i) or d.scores.has(str(i))
	signs[i].text = builders(i) if open else "?"

## The twelve edges of a box that stands on its middle, as thin bars.
func _box(size_: Vector3, col: Color, thick: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := size_ / 2
	for a in 3:
		if size_[a] <= 0: continue
		var u := (a + 1) % 3
		var v := (a + 2) % 3
		var seen := {}
		for q in [[-1, -1], [-1, 1], [1, -1], [1, 1]]:
			var at := Vector3.ZERO
			at[u] = q[0] * h[u]
			at[v] = q[1] * h[v]
			if seen.has(at): continue
			seen[at] = true
			var m := BoxMesh.new()
			var s := Vector3.ONE * thick
			s[a] = size_[a] + thick
			m.size = s
			st.append_from(m, 0, Transform3D(Basis(), at + Vector3(0, h.y, 0)))
	var n := MeshInstance3D.new()
	n.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = col
	if col.a < 0.9: mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

# ------------------------------------------------------------------ news
func news(k: String, x: Dictionary) -> void:
	match k:
		"wish": d.wish = x.wish
		"done":
			d.done = x.done
			c.sfx.play("pop", -10)
			_hints()
		"votes": votes = [int(x.votes), int(x.voters)]
func changed() -> void: for i in signs.size(): _sign(i)

# ------------------------------------------------------------------ every frame
func step(dt: float) -> void:
	if world == null or not d.has("slot"): return
	world.position = pos(Vector3.ZERO)
	if stands < 1.0:
		var p := Stage.at(d.slot, Vector3.ZERO)
		if c.view.core(Data.planets[Station.body()].id).get_block(floori(p[0]), floori(p[1]), floori(p[2])) > 0: stands += dt
	if playing() and in_it(): _choose()
	var n := ceili(left(d.ends))
	if state == Showground.BUILD and n != counted and n <= 10 and n > 0: c.sfx.play("thud", -8, 1.4)
	counted = n
	c.player.hand.visible = state == Showground.BUILD
	hint.modulate.a = 1.0 if c.ui.screen == null else 0.0
	_ghost()
	bar.queue_redraw()

## What is chosen on the belt is a theme or a number of stars.
func _choose() -> void:
	var n: int = c.player.slot
	if state == Showground.CHOOSE:
		if n >= 3 and n < 8: c.player.slot = 2 if picked != 2 else 0
		elif n < 3 and n != picked:
			picked = n
			c.sfx.play("click", -8)
			do("wish", [n])
	elif state == Showground.TOUR and not d.shown and int(d.at) != mine():
		if n >= 5 and n < 8: c.player.slot = 4 if picked != 4 else 0
		elif n < 5 and n != picked:
			picked = n
			c.sfx.play("chime", -14, 0.8 + 0.12 * n)
			do("stars", [n + 1])

# ------------------------------------------------------------------ building
func building() -> bool: return playing() and state == Showground.BUILD and in_it()
func bag() -> bool: return state == Showground.BUILD and int(d.me) >= 0
func place() -> Array: return ["Showpiece", str(d.theme), "", ""]
func offers(id: String) -> bool: return Showground.may(id)
func guard(t: Dictionary) -> Variant:
	if not building(): return "Not now."
	return "" if Showground.holds(mine(), d.plots, _cell(Vector3i(t.x, t.y, t.z))) else "Only your own plot is yours to change."
func says(_t: Dictionary, _i: Dictionary) -> String: return " "
func use(t: Dictionary, _i: Dictionary) -> bool: ## nothing is placed outside the own plot
	if not t.has("x"): return false
	var at := _cell(Vector3i(t.x, t.y, t.z))
	if Data.fills(t.id): at += Vector3i(t.normal)
	if building() and Showground.holds(mine(), d.plots, at): return false
	if building(): c.ui.tip("Only your own plot is yours to change.")
	c.player.use_wait = 0.5
	return true

func _cell(w: Vector3i) -> Vector3i:
	var l := Stage.local(d.slot, [float(w.x), float(w.y), float(w.z)])
	return Vector3i(roundi(l.x), roundi(l.y), roundi(l.z))
func _held() -> String:
	var it = c.inv[c.player.slot] if c.inv.size() > c.player.slot else null
	return str(it[0]) if it != null else ""

## Where a corner would be: where the block in the hand would go, the block one looks at with empty hands, or thin air.
func _corner() -> Vector3i:
	var t: Dictionary = c.player.target
	var at: Vector3i
	if t.has("x"):
		at = _cell(Vector3i(t.x, t.y, t.z))
		if _held() != "" and Data.fills(t.id): at += Vector3i(t.normal)
	else:
		var p: Vector3 = Stage.local(d.slot, c.player.pos()) + Vector3(0, 1.6, 0) + c.player.look() * 5.0
		at = Vector3i(floori(p.x), floori(p.y), floori(p.z))
	var lo := Showground.corner(mine(), d.plots)
	return Vector3i(clampi(at.x, lo.x, lo.x + Showground.SIZE - 1), clampi(at.y, 1 - Showground.DEEP, Showground.HIGH), clampi(at.z, lo.z, lo.z + Showground.SIZE - 1))

func _ghost() -> void:
	ghost.visible = from != null and building()
	if not ghost.visible: return
	var b := _corner()
	var lo := Vector3(mini(from.x, b.x), mini(from.y, b.y), mini(from.z, b.z))
	var size_ := Vector3((from - b).abs()) + Vector3.ONE
	ghost.position = lo + size_ / 2
	ghost.scale = size_ + Vector3.ONE * 0.04
	var many := size_.x * size_.y * size_.z > Showground.FILL
	ghost.material_override.albedo_color = Color(Kit.BAD if many or _held() == "" else Kit.ACCENT, 0.32)

func key(k: Key) -> bool:
	if not playing() or not in_it(): return k in [KEY_F, KEY_R]
	if state != Showground.BUILD: return k in [KEY_F, KEY_R]
	match k:
		KEY_F: do("done")
		KEY_Z:
			if from != null: from = null
			else:
				do("back")
				c.sfx.play("place", -8, 0.7)
			_hints()
		KEY_R:
			if from == null: from = _corner()
			else:
				var b := _corner()
				do("fill", [from.x, from.y, from.z, b.x, b.y, b.z, _held()])
				from = null
				c.sfx.play("place", -2, 0.8)
			_hints()
		_: return false
	return true

func _hints() -> void:
	hint.visible = building()
	if from != null: hint.set_text("[key:R] Fill up to here with what you hold, or empty it with empty hands   [key:Z] Never mind")
	else: hint.set_text("[key:E] All blocks   [key:R] Fill a space   [key:Z] Take back   [key:F] " + ("Keep building" if int(d.me) in d.done.map(func(i): return int(i)) else "I'm done"))

# ------------------------------------------------------------------ the camera
const SWEEP := 5.0
## A look at every plot from one side to the other before one flies there alone, and all around the winner.
func camera(_dt: float) -> void:
	var sweeps: bool = state == Showground.TOUR and c.now - since < SWEEP and not d.get("shown", false)
	if world == null or not d.has("at") or state != Showground.END and not sweeps: return _own_eyes()
	if third < 0:
		third = c.player.third
		c.player.third = 1
	var a := PI if int(d.at) % 2 else 0.0
	a += lerpf(-0.85, 0.35, smoothstep(0.0, 1.0, (c.now - since) / SWEEP)) if sweeps else (c.now - since) * 0.16
	var r := 23.5 if sweeps else 28.0 # not through what stands on the other side of the way
	var m := Showground.mid(int(d.at), d.plots)
	var cam: Camera3D = c.view.cam
	cam.transform = Transform3D(Basis(), pos(m + Vector3(sin(a) * r, 13.0, cos(a) * r))).looking_at(pos(m + Vector3(0, 6.0, 0)))
func _own_eyes() -> void:
	if third < 0: return
	c.player.third = third
	third = -1

# ------------------------------------------------------------------ over the picture
func _text(t: String, x: float, y: float, px: int, col: Color, font: Font = Kit.bold()) -> void:
	var w := font.get_string_size(Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	bar.draw_string_outline(font, Vector2(x - w / 2, y), Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(5, px / 7), Color(0.02, 0.03, 0.07, 0.85 * col.a))
	bar.draw_string(font, Vector2(x - w / 2, y), Words.say(t), HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)

func _panel(r: Rect2, edge := Color("#3A5C9E"), a := 0.86) -> void: bar.draw_style_box(Kit.box(Color(Kit.BG, a), 10, 0, edge), r)

func _star(at: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array()
	for i in 10: p.append(at + Vector2.UP.rotated(i * TAU / 10) * r * (1.0 if i % 2 == 0 else 0.46))
	bar.draw_colored_polygon(p, col)

func _stars(x: float, y: float, r: float, n: float, gap := 2.5) -> void: ## a row of five, n of them full
	for i in 5:
		var at := Vector2(x + (i - 2) * r * gap, y)
		_star(at, r * 1.18, Color(0.02, 0.03, 0.07, 0.8))
		_star(at, r, Color("#2A3B66"))
		var k := clampf(n - i, 0.0, 1.0)
		if k > 0.0: _star(at, r * (0.35 + 0.65 * k), GOLD)

func _clock(sec: float) -> String: return "%d:%02d" % [ceili(sec) / 60, ceili(sec) % 60]

func _paint() -> void:
	var s := bar.size
	if stands < 1.0: bar.draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.03, 0.07, 1.0 - smoothstep(0.3, 1.0, stands)))
	if not d.has("state") or c.ui.screen != null: return
	var t := left(d.ends)
	match state:
		Showground.CHOOSE:
			_text("SHOWPIECE", s.x / 2, s.y * 0.2, 46, Color.WHITE, Kit.wide())
			_text("What shall everybody build?" if playing() else "Three themes, one choice", s.x / 2, s.y * 0.2 + 34, 19, Kit.TEXT)
			for i in 3:
				var r := Rect2(s.x / 2 + (i - 1) * 290.0 - 135, s.y * 0.2 + 62, 270, 104)
				_panel(r, GOLD if picked == i else Color("#3A5C9E"))
				_text(str(d.themes[i]), r.get_center().x, r.position.y + 48, Kit.fits(str(d.themes[i]), 21, r.size.x - 24), Color.WHITE)
				var n: int = d.wish.filter(func(w): return int(w) == i).size()
				_text("%d" % (i + 1) + ("     " + "%d vote%s" % [n, "" if n == 1 else "s"] if n else ""), r.get_center().x, r.position.y + 82, 15, GOLD if n else Kit.DIM)
			_jury(s.y * 0.2 + 192, [])
			if playing(): _text(_clock(t), s.x / 2, s.y * 0.2 + 300, 24, GOLD)
		Showground.BUILD:
			var wide := maxf(300.0, Kit.wide().get_string_size(str(d.theme), HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 190.0)
			_panel(Rect2(s.x / 2 - wide / 2, 58, wide, 74))
			_text(str(d.theme), s.x / 2, 90, 26, Color.WHITE, Kit.wide())
			var ready: int = d.done.size()
			_text(_clock(t) + ("     %d of %d done" % [ready, round_.seats.filter(func(q): return q.state == "in").size()] if ready else ""), s.x / 2, 118, 17, Kit.BAD if t < 30 else GOLD)
			if c.now - since < 4.0: _text("Build it!", s.x / 2, s.y * 0.34, 44, Color(1, 1, 1, clampf(4.0 - (c.now - since), 0, 1)), Kit.wide())
		Showground.TOUR:
			var own: bool = int(d.at) == mine()
			_panel(Rect2(s.x / 2 - 260, 58, 520, 74))
			_text(str(d.theme), s.x / 2, 90, 26, Color.WHITE, Kit.wide())
			_text("Plot %d of %d" % [int(d.stop) + 1, int(d.tour)], s.x / 2, 118, 16, Kit.DIM)
			if d.shown:
				var e: Dictionary = d.scores.get(d.at, d.scores.get(int(d.at), {}))
				if e.is_empty(): return
				_panel(Rect2(s.x / 2 - 330, s.y - 252, 660, 216), GOLD)
				_text(builders(int(d.at)), s.x / 2 - 150, s.y - 212, 24, Color.WHITE, Kit.wide())
				_stars(s.x / 2 + 120, s.y - 221, 16, float(e.score) * smoothstep(0.0, 1.0, (c.now - since) * 0.8))
				_text("%.1f" % float(e.score), s.x / 2 + 256, s.y - 210, 28, GOLD)
				_jury(s.y - 188, e.jury)
			elif own: _hint_box(s, "This one is yours. Listen to what they say!", 0)
			elif int(d.me) < 0: _hint_box(s, "The players are giving their stars", 0)
			else: _hint_box(s, "How many stars?   " + Controls.plain("<<1 to 5, or turn the wheel||[pad:lb] and [pad:rb] choose>>"), picked + 1)

func _hint_box(s: Vector2, t: String, n: int) -> void:
	var k: bool = n > 0 or t.begins_with("How")
	_panel(Rect2(s.x / 2 - 260, s.y - (210 if k else 140), 520, 142 if k else 72))
	if k: _stars(s.x / 2, s.y - 168, 25, n)
	_text(t, s.x / 2, s.y - (112 if k else 108), 17, Color.WHITE)
	_text("%s     %d of %d have voted" % [_clock(left(d.ends)), votes[0], votes[1]] if votes[1] else _clock(left(d.ends)), s.x / 2, s.y - 84, 14, Kit.DIM)

## The three of the jury: what they love, or what they say to this.
func _jury(y: float, gave: Array) -> void:
	var l: Array = Showground.data().jury
	for i in l.size():
		var x := bar.size.x / 2 + (i - 1) * (214.0 if gave else 290.0)
		var f := GameView.face(c, {"id": "jury", "name": l[i].name})
		bar.draw_texture_rect(f, Rect2(x - 18, y, 36, 36), false)
		_text(l[i].name, x, y + 56, 15, Color.WHITE)
		if gave.is_empty(): _text(l[i].taste, x, y + 76, 13, Kit.DIM)
		else:
			_stars(x, y + 76, 8, int(gave[i]))
			for k in 2: _text(_lines(l[i].words[clampi(int(gave[i]) - 1, 0, 4) * 3 / 4])[k], x, y + 104 + k * 17, 13, Kit.TEXT)
func _lines(t: String) -> Array: ## in two lines of about the same length
	if t.length() < 27: return [t, ""]
	var at := t.rfind(" ", t.length() / 2 + 4)
	return [t.substr(0, at), t.substr(at + 1)]
