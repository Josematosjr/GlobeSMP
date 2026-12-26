extends ClientPart
## The rock finder, the miner's bench and the collection of minerals. Rules: scripts/lode.gd, server/part_miner.gd.
## The rock finder needs no server: the land is known here. A ring of listening grows from the player, a little in every
## frame, and ore that it meets lights up through the stone for a while.

const SHOW := 7.0 ## seconds a found ore stays lit
const MOST := 24 ## lights at once
const GROW := 0.09 ## seconds from one shell to the next
const FAR := 14.0

var found := {} ## mineral -> how many this player got out of geodes
var lights: Array[Sprite3D] = []
var ping := {} ## {"at": Vector3i, "r": the next shell, "far", "hears", "n": found so far}, {} when nothing listens
var ring: MeshInstance3D
var grow := 0.0
var bench := {} ## Vector3i -> {"item", "t", "all", "node", "tick"}: benches where somebody works
var shows: Array = [] ## [{"node", "t", "from"}]: what came out, on its way up
var card: Control
var card_t := 0.0

func setup() -> void:
	for i in MOST:
		var n := Sprite3D.new()
		n.texture = _glow()
		n.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		n.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		n.no_depth_test = true
		n.shaded = false
		n.render_priority = 6
		n.visible = false
		n.set_meta("t", SHOW)
		add_child(n)
		lights.append(n)
	ring = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radial_segments = 24
	s.rings = 12
	ring.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_FRONT
	m.albedo_color = Color(0.33, 0.88, 0.82, 0.2)
	ring.material_override = m
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visible = false
	add_child(ring)

## A diamond with a bright middle, in the big dots of the game.
static func _glow() -> ImageTexture:
	var im := Image.create_empty(15, 15, false, Image.FORMAT_RGBA8)
	for y in 15: for x in 15:
		var d := absi(x - 7) + absi(y - 7)
		im.set_pixel(x, y, [Color.WHITE, Color.WHITE, Color(0.94, 0.94, 0.94), Color(0.84, 0.84, 0.84), Color(0.7, 0.7, 0.7), Color(0.06, 0.07, 0.14, 0.85), Color(1, 1, 1, 0.34), Color(1, 1, 1, 0.16)][d] if d < 8 else Color.TRANSPARENT)
	return ImageTexture.create_from_image(im)

func reset() -> void:
	found = {}
	ping = {}
	ring.visible = false
	for n in lights: n.visible = false
	for at in bench.keys(): _stop(at)
	for q in shows: q.node.queue_free()
	shows.clear()
	if card: card.queue_free()
	card = null

func level() -> int: return Repute.level(c.part("quests").pts.get("miner", 0.0))

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"miner_found": found = d
		"miner_more": if d[0] == c.view.body:
			c.sfx.play("ting", -10, 1.3)
			c.ents.burst(c.view.loc([d[1] + 0.5, d[2] + 0.5, d[3] + 0.5]), Color(Lode.d().ores[d[4]][1]), 9)
		"miner_geode": if d[0] == c.view.body:
			c.sfx.play("chime", -12, 1.2)
			c.ents.burst(c.view.loc([d[1] + 0.5, d[2] + 0.5, d[3] + 0.5]), Color("#c9a6ff"), 12)
			c.ui.say("", "You found a %s. Open it at a miner's bench." % Data.item_name(d[4]).to_lower())
		"miner_work": if d[0] == c.view.body: _work(Vector3i(d[1], d[2], d[3]), d[4], d[5])
		"miner_open": if d[0] == c.view.body: _open(Vector3i(d[1], d[2], d[3]), d[4], d[5], d[6], d[7])
		_: return false
	return true

# ------------------------------------------------------------------ using things
func use(t: Dictionary, it: Dictionary) -> bool:
	var p = c.player
	if t.has("id") and Data.blocks[t.id].get("use", "") == "miner" and not p.crouching():
		p.use_wait = 0.5
		p.hand_swing = 0.7
		var id: String = it.get("id", "")
		if Lode.d().geodes.has(id) or Lode.ingot(id) != "": Net.act("miner_bench", [t.x, t.y, t.z])
		else: c.ui.open("miner")
		return true
	if it.get("id", "") == "rock_finder" and not (t.has("id") and Data.blocks[t.id].has("use") and not p.crouching()):
		p.use_wait = 0.4
		if ping.is_empty(): _listen()
		return true
	return false

func says(t: Dictionary, it: Dictionary) -> String:
	var id: String = it.get("id", "")
	if t.has("id") and Data.blocks[t.id].get("use", "") == "miner":
		if Lode.d().geodes.has(id): return "[key:RMB] Open the geode"
		if Lode.ingot(id) != "": return "[key:RMB] Refine %d for %d ingots" % [int(Lode.d().refine.ore), int(Lode.d().refine.ingots)]
		return "[key:RMB] What a miner can do"
	return "[key:RMB] Listen into the rock" if id == "rock_finder" and not (t.has("id") and Data.blocks[t.id].has("use")) else ""

# ------------------------------------------------------------------ the rock finder
func _listen() -> void:
	if c.view.body < 0 or c.player.world() == null: return
	var at: Array = c.player.pos()
	ping = {"at": Vector3i(floori(at[0]), floori(at[1] + 1.0), floori(at[2])), "r": 0, "far": Lode.reach(level()), "hears": Lode.hears(level()), "n": 0}
	grow = 0.0
	c.player.hand_swing = 0.7
	c.sfx.play("gong", -14, 1.7)
	Net.act("miner_ping", [])

func step(dt: float) -> void:
	if not ping.is_empty(): _grow(dt)
	for n in lights:
		if not n.visible: continue
		var t: float = n.get_meta("t") + dt
		n.set_meta("t", t)
		n.position = c.view.loc(n.get_meta("at"))
		n.modulate.a = smoothstep(0.0, 0.2, t) * smoothstep(SHOW, SHOW - 1.5, t) * (0.78 + 0.22 * sin(t * 5.0))
		n.pixel_size = clampf(n.position.distance_to(c.view.cam.position) * 0.0058, 0.026, 0.09) * (1.0 + 2.0 * maxf(0.0, 0.25 - t)) # far ones stay easy to see
		n.visible = t < SHOW
	for at in bench.keys(): _hammer(at, dt)
	for q in shows.duplicate():
		q.t += dt
		var k: float = clampf(q.t / 0.5, 0.0, 1.0)
		q.node.position = c.view.loc(q.from) + Vector3(q.side * k, 0.35 * (1.0 - pow(1.0 - k, 3.0)) + sin(q.t * 2.2) * 0.02, 0)
		q.node.modulate.a = smoothstep(3.2, 2.6, q.t)
		if q.t > 3.2:
			q.node.queue_free()
			shows.erase(q)
	if card:
		card_t -= dt
		card.modulate.a = clampf(card_t * 2.0, 0.0, 1.0)
		if card_t <= 0.0:
			card.queue_free()
			card = null

## One shell of blocks after the other, so no frame has much to do.
func _grow(dt: float) -> void:
	grow += dt
	ring.visible = true
	ring.position = c.view.loc([ping.at.x + 0.5, ping.at.y + 0.5, ping.at.z + 0.5])
	ring.scale = Vector3.ONE * 2.0 * minf(ping.r + grow / GROW, ping.far + 0.5)
	(ring.material_override as StandardMaterial3D).albedo_color.a = 0.2 * (1.0 - ping.r / float(ping.far + 1))
	if grow < GROW: return
	grow = 0.0
	var w: GlobeWorld = c.player.world()
	var r: int = ping.r
	if w == null or r > ping.far:
		ring.visible = false
		if w != null and ping.n == 0: c.ui.say("", "Nothing answers here. Try deeper down, or somewhere else.")
		ping = {}
		return
	var o: Vector3i = ping.at
	for x in range(-r, r + 1): for z in range(-r, r + 1):
		var edge: bool = absi(x) == r or absi(z) == r
		var y := -r
		while y <= r:
			if ping.n < MOST: _hear(w, o + Vector3i(x, y, z))
			y += 1 if edge else maxi(1, 2 * r)
	ping.r += 1

func _hear(w: GlobeWorld, at: Vector3i) -> void:
	var got := Lode.ore(maxi(0, w.get_block(at.x, at.y, at.z)))
	if got == "" or got not in ping.hears: return
	var n: Sprite3D = lights[ping.n]
	ping.n += 1
	n.set_meta("at", [at.x + 0.5, at.y + 0.5, at.z + 0.5])
	n.set_meta("t", 0.0)
	n.modulate = Color(Lode.d().ores[got][1])
	n.visible = true
	if ping.n < 7: c.sfx.play("ting", -16, 0.8 + ping.n * 0.08)

# ------------------------------------------------------------------ the bench
func _picture(id: String, size := 0.42) -> Sprite3D:
	var n := Sprite3D.new()
	n.texture = Tex.icon(id)
	n.pixel_size = size / maxf(1.0, n.texture.get_width())
	n.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	n.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	add_child(n)
	return n

func _work(at: Vector3i, item: String, secs: float) -> void:
	_stop(at)
	if item == "": return
	bench[at] = {"item": item, "t": 0.0, "all": secs, "node": _picture(item), "tick": 0.0}

func _stop(at: Vector3i) -> void:
	if bench.has(at): bench[at].node.queue_free()
	bench.erase(at)

func _hammer(at: Vector3i, dt: float) -> void:
	var j: Dictionary = bench[at]
	j.t += dt
	j.tick -= dt
	var o: Vector3 = c.view.loc([at.x + 0.5, at.y + 0.98, at.z + 0.5])
	j.node.position = o + Vector3(0, -0.03 * maxf(0.0, j.tick) * 4.0, 0)
	if j.tick <= 0.0 and j.t < j.all:
		j.tick = 0.4
		if o.distance_to(c.view.cam.position) < FAR:
			c.sfx.play("clang", -14, 1.2 + 0.25 * j.t / j.all)
			c.ents.burst(o, Color("#d9d4e2") if Lode.d().geodes.has(j.item) else Color("#ffcf7a"), 4)
	if j.t > j.all + 1.5: _stop(at) # the word that it is done was lost

func _open(at: Vector3i, _item: String, out: Array, first: bool, who: int) -> void:
	_stop(at)
	var o: Vector3 = c.view.loc([at.x + 0.5, at.y + 1.0, at.z + 0.5])
	if o.distance_to(c.view.cam.position) < FAR:
		c.sfx.play("glass" if Lode.minerals().has(out[0][0]) else "clang", -8)
		c.sfx.play("chime", -10, 1.0 if out.size() < 2 else 1.25)
		c.ents.burst(o, Color(Data.item(out[0][0]).get("color", "#ffffff")), 16)
	for i in out.size():
		var n := _picture(out[i][0], 0.5)
		shows.append({"node": n, "t": 0.0, "from": [at.x + 0.5, at.y + 1.05, at.z + 0.5], "side": (i - (out.size() - 1) * 0.5) * 0.55})
	if who == c.me and Lode.minerals().has(out[0][0]): _card(out, first)

## What was inside, for the one who opened it.
func _card(out: Array, first: bool) -> void:
	if card: card.queue_free()
	card = Kit.panel()
	var it := Data.item(out[0][0])
	var words := [Kit.label("New in your collection" if first else "You have found %d of these" % int(found.get(out[0][0], 1)), 12, Kit.WARM if first else Kit.DIM), Kit.head(it.name, 18, Color(it.color).lightened(0.25)), Kit.label(ItemInfo.stats(out[0][0])[0][1], 13, Kit.DIM)]
	if out.size() > 1: words.append(Kit.row([Kit.icon(Tex.icon(out[1][0]), 22), Kit.label("and " + Data.item_name(out[1][0]), 13)], 6))
	card.add_child(Kit.row([Kit.icon(Tex.icon(out[0][0]), 64), Kit.col(words, 2)], 14))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.ui.hud.add_child(card)
	card.reset_size()
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	card.position.y -= 150
	card_t = 4.5

# ------------------------------------------------------------------ screen and journal
func screens() -> Dictionary: return {"miner": {"draw": _draw}}

func _draw() -> void:
	var p := Kit.panel()
	p.add_child(Kit.sized(Kit.col([Kit.head("Miner's bench", 22), Kit.label("Come with a geode in your hand to open it, or with raw metal to refine it.", 13, Kit.DIM, true), _about(), Kit.row([Kit.space(), Kit.button("Close", func(): c.ui.close())])], 12), 520))
	c.ui.center(p)

## Level, what it is worth, and what the next one brings.
func _about() -> Control:
	var pts: float = c.part("quests").pts.get("miner", 0.0)
	var n := level()
	var v := Kit.col([], 7)
	var top: bool = n >= Repute.data.levels.size()
	v.add_child(Kit.row([Kit.icon(Glyph.tex("r_miner"), 30), Kit.grow(Kit.col([Kit.label("Miner of level %d" % n if n > 0 else "Not a miner yet", 16, Color(Repute.paths.miner.color)), _bar(Repute.part(pts))], 5))], 10))
	for q in [["A second piece out of the same ore", "%d%%" % roundi(Lode.more(n) * 100)], ["Your tool doesn't wear", "%d%%" % roundi(Lode.care(n) * 100)], ["The rock finder hears", "%d blocks far" % Lode.reach(n)], ["More geodes in the rock", "+%d%%" % roundi(float(Lode.d().perks.luck) * n * 100)]]:
		v.add_child(Kit.row([Kit.grow(Kit.label(q[0], 14)), Kit.label(q[1], 14, Kit.WARM)]))
	if not top:
		var more := Lode.news(n + 1)
		v.add_child(Kit.label("Level %d: a little more of everything%s." % [n + 1, ". " + more if more else ""], 13, Kit.DIM, true))
	return v

func _bar(k: float) -> Control:
	var b := ProgressBar.new()
	b.max_value = 1.0
	b.value = k
	b.show_percentage = false
	b.custom_minimum_size = Vector2(120, 8)
	b.add_theme_stylebox_override("background", Kit.box(Color(1, 1, 1, 0.1), 4, 0))
	b.add_theme_stylebox_override("fill", Kit.box(Color(Repute.paths.miner.color), 4, 0))
	return b

func pages() -> Array: return [["minerals", "Mining  %d / %d" % [found.size(), Lode.minerals().size()], _page]]

func _page() -> Control:
	var all := Kit.row([], 26)
	all.add_child(Kit.sized(_about(), 380))
	var v := Kit.col([], 10)
	for g in Lode.d().geodes:
		v.add_child(Kit.row([Kit.icon(Tex.icon(g), 26), Kit.head(Data.item_name(g), 15), Kit.label(Data.item(g).info.get_slice(". ", 0) + ".", 13, Kit.DIM)], 8))
		var r := Kit.row([], 8)
		for m in Lode.d().geodes[g].minerals:
			var have: bool = found.has(m[0])
			var p := Kit.panel(10, Kit.CARD)
			p.custom_minimum_size = Vector2(176, 62)
			var i := Kit.icon(Tex.icon(m[0]), 40)
			if not have: i.modulate = Color(0.1, 0.12, 0.2, 0.75)
			p.add_child(Kit.row([i, Kit.col([Kit.label(Data.item_name(m[0]) if have else "Not found yet", 14, Kit.TEXT if have else Kit.DIM), Kit.label("%d found" % int(found[m[0]]) if have else ItemInfo.stats(m[0])[0][1], 12, Kit.DIM)], 2)], 8))
			r.add_child(p)
		v.add_child(r)
	all.add_child(v)
	return all
