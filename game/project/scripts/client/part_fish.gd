extends ClientPart
## Fishing on the player's side: the throw, the float and the line of everybody near, the pull (hold and let go of the
## right button) and the log of what was caught, a page of the journal. Rules: scripts/fishes.gd. Server: part_fish.gd.

const POINTS := 14
var log_ := {}
var best := {}
var lines := {} ## peer -> {"pos", "bob", "line", "age", "dip"}
var held := false ## the button is still down from the last press
var fight := -1 ## how hard the fish pulls, -1 when none is on the hook
var st := {}
var beat := 0.0
var surge := false
var bar: Control
var jumps := [] ## [node, time, from]
var bite := 0.0

func setup() -> void:
	Fishes.start()
	bar = Control.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.visible = false
	bar.draw.connect(_draw_bar)
	c.ui.hud.add_child(bar)

func reset() -> void:
	for p in lines.keys(): _gone(p)
	for j in jumps: j[0].queue_free()
	jumps.clear()
	log_ = {}
	best = {}
	_off()

func _off() -> void:
	fight = -1
	bar.visible = false

func _gone(peer: int) -> void:
	if not lines.has(peer): return
	lines[peer].bob.queue_free()
	lines[peer].line.queue_free()
	lines.erase(peer)

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"fish_log":
			log_ = d[0]
			best = d[1]
		"fish_best": best[d[0]] = d[1]
		"fish_line":
			_gone(d[0])
			if d[1] == null:
				if d[0] == c.me: _off()
				return true
			var line := MeshInstance3D.new()
			line.mesh = ImmediateMesh.new()
			var look := StandardMaterial3D.new()
			look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			look.albedo_color = Color(0.93, 0.95, 1.0)
			line.material_override = look
			line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bob := SpotArt.node("float")
			add_child(line)
			add_child(bob)
			lines[d[0]] = {"pos": d[1], "bob": bob, "line": line, "age": 0.0, "dip": 0.0}
		"fish_bite":
			if not lines.has(d): return true
			lines[d].dip = Fishes.WINDOW
			var at: Vector3 = c.view.loc(lines[d].pos)
			c.ents.burst(at + Vector3(0, 0.2, 0), Color("#d8f0ff"), 8)
			c.sfx.play("splash", -8.0 - at.distance_to(c.player.l) * 0.5, 1.6)
			if d == c.me:
				bite = Fishes.WINDOW
				c.sfx.play("pop", -2, 1.4)
		"fish_on":
			fight = int(d)
			st = {"near": 1.0, "strain": 0.15}
			beat = 0.8
			surge = false
			bar.visible = true
			c.sfx.play("splash", -6, 1.0)
		"fish_got": _got(d)
		_: return false
	return true

func _got(d: Dictionary) -> void:
	_off()
	if d.has("fish"):
		var f: Dictionary = Fishes.by_id[d.fish]
		var had: Array = log_.get(d.fish, [0, 0.0])
		log_[d.fish] = [int(had[0]) + 1, maxf(float(had[1]), d.cm)]
		var n := SpotArt.node("fish:" + f.color)
		n.scale = Vector3.ONE * clampf(d.cm / 90.0, 0.35, 2.6)
		add_child(n)
		jumps.append([n, 0.0, d.pos])
		var more: String = "New in your log: %s" % f.text if d.first else ("Your longest so far." if d.longer else "")
		if d.get("record", false): more = "The longest that anybody here has caught!"
		c.part("news").alert({"id": "fish", "title": "%s, %s" % [f.name, size(d.cm)], "text": "%s%s" % [Fishes.RARE[f.rare] + ". " + more, "\n%d credits" % d.pay if d.get("pay", 0) else ""], "icon": "fish", "color": Fishes.TONE[f.rare], "seconds": 6.0 if d.first else 4.0})
		c.sfx.play("chime" if d.first or f.rare > 2 else "pop", -6, 1.1)
	else:
		c.part("news").alert({"id": "fish", "title": {"junk": "Not a fish", "bottle": "A bottle", "chest": "A box"}[d.what], "text": d.text + ("\n%d credits" % d.pay if d.has("pay") else ""), "icon": "fish", "color": "#c9ced9", "seconds": 5.0})
	c.sfx.play("splash", -6, 1.3)

static func size(cm: float) -> String: return "%.1f m" % (cm / 100.0) if cm >= 100 else "%d cm" % int(cm)

func _rod() -> bool: return c.player.held().get("id", "") == "fishing_rod" and c.player.veh == "" and c.view.body >= 0

func use(_target: Dictionary, item: Dictionary) -> bool:
	if item.get("id", "") != "fishing_rod": return false
	if held or fight >= 0: return true
	held = true
	c.player.hand_swing = 1.0
	if lines.has(c.me):
		bite = 0.0
		Net.act("fish_pull")
		return true
	var from: Array = c.player.pos()
	from[1] += 1.6
	var hit := Fishes.throw(c.view.here(), Data.planets[c.view.body].width, from, c.player.look())
	c.sfx.play("swish", -6, 0.8)
	if hit.is_empty(): c.ui.tip("Throw the line into water")
	else: Net.act("fish_cast", [hit.pos])
	return true

func says(_t: Dictionary, item: Dictionary) -> String:
	if item.get("id", "") != "fishing_rod": return ""
	if fight >= 0: return "Hold [key:RMB] to reel in, let go when the line turns red"
	if bite > 0: return "[key:RMB] Now!"
	return "[key:RMB] Take the line in" if lines.has(c.me) else "[key:RMB] Throw the line"

func step(dt: float) -> void:
	bite = maxf(0.0, bite - dt)
	if held and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT): held = false
	if fight >= 0: _reel(dt)
	for peer in lines.keys(): _line(peer, dt)
	for j in jumps.duplicate():
		j[1] += dt
		if j[1] > 0.95:
			j[0].queue_free()
			jumps.erase(j)
			continue
		var a: Vector3 = c.view.loc(j[2])
		var k: float = j[1] / 0.95
		j[0].position = a.lerp(c.player.l + Vector3(0, 0.9, 0), k) + Vector3(0, sin(k * PI) * 2.4, 0)
		j[0].rotation = Vector3(k * 7.0, k * 4.0, 0.4)

## The end of the own rod, where the line begins.
func _tip() -> Vector3:
	if c.player.hand.visible and _rod():
		for m in c.player.rig.item.get_children(): if m is MeshInstance3D and m != c.player.rig.hold: return m.global_transform * (Vector3(0, 43.0, -3.0) * ToolArt.DOT)
	return c.player.l + Vector3(0, 1.9, 0) + Basis(Vector3.UP, c.player.yaw) * Vector3(0.45, 0, -1.2)

func _reel(dt: float) -> void:
	if not _rod():
		Net.act("fish_end", [false])
		return _off()
	beat -= dt
	if beat <= 0:
		surge = not surge
		beat = randf_range(0.5, 1.1) if surge else randf_range(0.9, 2.2) / (0.6 + 0.3 * fight)
		if surge and lines.has(c.me):
			c.ents.burst(c.view.loc(lines[c.me].pos) + Vector3(0, 0.2, 0), Color("#d8f0ff"), 6)
			c.sfx.play("splash", -14, 1.4)
	if not Fishes.pull(st, fight, Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and c.ui.name_ == "", surge, dt):
		var ok: bool = st.near <= 0.0
		Net.act("fish_end", [ok])
		_off()
		held = true
		if not ok:
			c.sfx.play("glass", -10, 1.6)
			c.ui.tip("The line went. So did the fish.")
	bar.queue_redraw()

func _draw_bar() -> void:
	var w := 320.0
	var at := Vector2(bar.get_viewport_rect().size.x / 2 / maxf(0.01, bar.get_global_transform().get_scale().x) - w / 2, bar.get_viewport_rect().size.y / maxf(0.01, bar.get_global_transform().get_scale().y) * 0.66)
	bar.draw_style_box(Kit.box(Color(0.07, 0.09, 0.17, 0.82), 6, 0, Color(Kit.LINE, 0.6)), Rect2(at - Vector2(14, 12), Vector2(w + 28, 54)))
	bar.draw_style_box(Kit.box(Color(1, 1, 1, 0.1), 4), Rect2(at, Vector2(w, 12)))
	var red := Color("#7fd66a").lerp(Color("#ffc24a"), clampf(st.strain * 2, 0, 1)).lerp(Color("#ff4a4a"), clampf(st.strain * 2 - 1, 0, 1))
	if st.strain > 0.02: bar.draw_style_box(Kit.box(red, 4), Rect2(at, Vector2(w * minf(1, st.strain), 12)))
	bar.draw_line(at + Vector2(0, 26), at + Vector2(w, 26), Color(1, 1, 1, 0.2), 2)
	var x: float = at.x + w * (1.0 - clampf(st.near / 1.25, 0, 1))
	var y := at.y + 26 + (sin(c.now * 40) * 2.5 if surge else 0.0)
	bar.draw_colored_polygon(PackedVector2Array([Vector2(x - 9, y), Vector2(x, y - 6), Vector2(x + 9, y), Vector2(x, y + 6)]), Color("#ffd36b"))
	bar.draw_colored_polygon(PackedVector2Array([Vector2(x - 8, y), Vector2(x - 15, y - 6), Vector2(x - 15, y + 6)]), Color("#ffd36b"))

func _line(peer: int, dt: float) -> void:
	var l: Dictionary = lines[peer]
	l.age += dt
	l.dip = maxf(0.0, l.dip - dt)
	var tip: Vector3
	if peer == c.me: tip = _tip()
	elif c.ents.people.has(peer) and c.ents.people[peer].node.visible:
		var p: Dictionary = c.ents.people[peer]
		tip = p.node.position + Basis(Vector3.UP, p.yaw) * Vector3(0.45, 1.9, -1.2)
	else:
		l.bob.visible = false
		l.line.visible = false
		return
	l.bob.visible = true
	l.line.visible = true
	var to: Vector3 = c.view.loc(l.pos) + Vector3(0, sin(l.age * 2.1) * 0.04 - (0.22 + 0.1 * sin(l.age * 30.0) if l.dip > 0 or peer == c.me and fight >= 0 else 0.0), 0)
	var k := minf(1.0, l.age / 0.55)
	if k < 1.0: to = tip.lerp(to, k) + Vector3(0, sin(k * PI) * 2.0, 0)
	elif l.age - dt < 0.55: c.sfx.play("splash", -14.0 - to.distance_to(c.player.l) * 0.4, 1.8)
	l.bob.position = to
	var m: ImmediateMesh = l.line.mesh
	m.clear_surfaces()
	m.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	var sag := 0.05 if peer == c.me and fight >= 0 else tip.distance_to(to) * 0.035
	for i in POINTS + 1:
		var q := i / float(POINTS)
		m.surface_add_vertex(tip.lerp(to + Vector3(0, 0.2, 0), q) - Vector3(0, sin(q * PI) * sag, 0))
	m.surface_end()

# ------------------------------------------------------------------ the log
func pages() -> Array: return [["fish", "Fish  %d / %d" % [log_.size(), Fishes.list.size()], _page]]

func _page() -> Control:
	var v := Kit.col([], 10)
	for world in ["earth", "oruna"]:
		v.add_child(Kit.head(Data.planets[Data.planet_index[world]].name, 15))
		var g := GridContainer.new()
		g.columns = 3
		g.add_theme_constant_override("h_separation", 8)
		g.add_theme_constant_override("v_separation", 8)
		for f in Fishes.list: if f.world == world: g.add_child(_card(f))
		v.add_child(g)
	return Kit.scroll(v, 960, 500)

func _card(f: Dictionary) -> Control:
	var had: bool = log_.has(f.id)
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Kit.box(Kit.CARD, 4, 8, Color(Fishes.TONE[f.rare], 0.5 if had else 0.15)))
	var pic := Control.new()
	pic.custom_minimum_size = Vector2(64, 40)
	pic.draw.connect(func(): draw_fish(pic, f, had))
	var words: Control
	if had:
		var top: Dictionary = best.get(f.id, {})
		words = Kit.col([Kit.label(f.name, 15, Color(Fishes.TONE[f.rare])), Kit.label("%d caught, longest %s" % [log_[f.id][0], size(log_[f.id][1])], 12, Kit.DIM), Kit.label("Record: %s, %s" % [size(top.get("cm", 0.0)), top.get("by", "")], 12, Kit.DIM)], 0)
	else: words = Kit.col([Kit.label("?", 15, Kit.DIM), Kit.label(where(f), 12, Kit.DIM, true)], 0)
	box.add_child(Kit.row([pic, Kit.sized(words, 208)], 10))
	box.custom_minimum_size = Vector2(308, 68)
	if had: box.tooltip_text = f.text
	return box

static func where(f: Dictionary) -> String:
	var l: Array = Data.planets[Data.planet_index[f.world]].biomes.filter(func(b): return b.id in f.biomes.slice(0, 2)).map(func(b): return b.name)
	return ", ".join(l) + (" and elsewhere" if f.biomes.size() > 2 else "") + (", at night" if f.get("when") == "night" else (", by day" if f.get("when") == "day" else ""))

## A small fish out of squares: long ones for long fish.
static func draw_fish(on: Control, f: Dictionary, known: bool) -> void:
	var a := Color(f.color) if known else Color(0.3, 0.35, 0.5, 0.6)
	var n := hash(f.id)
	var tall: int = [3, 4, 2, 5][n % 4]
	var px := 3.0
	var mid := Vector2(30, 20)
	for x in range(-7, 8):
		var h := int(round(tall * sqrt(maxf(0.0, 1.0 - pow(x / 7.6, 2)))))
		for y in range(-h, h + 1):
			var q := a
			if known:
				if y <= -h + 1: q = a.darkened(0.25)
				elif y >= h - 1: q = a.lightened(0.35)
				if (n >> 3) % 3 == 0 and posmod(x, 4) == 0 and y < h - 1: q = a.darkened(0.35)
				if (n >> 3) % 3 == 1 and y == 0: q = a.lightened(0.5)
			on.draw_rect(Rect2(mid + Vector2(x, y) * px, Vector2(px, px)), q)
	for x in 4: for y in range(-x - 1, x + 2): on.draw_rect(Rect2(mid + Vector2(-8 - x, y) * px, Vector2(px, px)), a.darkened(0.2))
	for x in range(-2, 3): on.draw_rect(Rect2(mid + Vector2(x, -tall - 1) * px, Vector2(px, px)), a.darkened(0.3))
	if known:
		on.draw_rect(Rect2(mid + Vector2(4, -1) * px, Vector2(px * 1.4, px * 1.4)), Color.WHITE)
		on.draw_rect(Rect2(mid + Vector2(4.4, -0.8) * px, Vector2(px, px)), Color("#14182a"))
