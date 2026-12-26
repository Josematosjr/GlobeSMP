extends ClientPart
## Treasure maps: the page "Maps" of the journal. The land is drawn from the world itself, as somebody with a brown
## pencil would do it. Server: server/part_treasure.gd.

const SIDE := 72 ## points of the drawing
const STEP := 4 ## blocks from one to the next
const PAPER := Color("#e6d3a3")
var maps := []
var found := 0
var chosen := 0
var drawn := {} ## id -> [picture, x and z of its corner]

func reset() -> void:
	maps = []
	drawn.clear()

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"treasure":
			maps = d[0]
			found = d[1]
			c.part("quests")._changed()
		"treasure_dig":
			c.sfx.play("soft" if d[1] < 3 else "wood", 0.0, 0.8)
			if d[1] == 3: c.sfx.play("chime", -4, 0.9)
		_: return false
	return true

func pages() -> Array: return [["maps", "Maps  %d" % maps.size() if maps else "Maps", _page]]

func _page() -> Control:
	if maps.is_empty(): return Kit.sized(Kit.label("No maps. They turn up in places that nobody has seen for a while, in bottles that drift in the sea, and as thanks for some quests." + ("\n\nTreasures dug up so far: %d" % found if found else ""), 15, Kit.DIM, true), 700)
	var t: Dictionary = maps[0]
	for m in maps: if int(m.id) == chosen: t = m
	chosen = int(t.id)
	var left := Kit.col([], 6)
	for m in maps: left.add_child(Kit.sized(Kit.button("%s, map %d" % [Data.planets[int(m.b)].name, int(m.id)], func(): chosen = int(m.id); c.ui.refresh.call(), int(m.id) == chosen), 260, 40))
	left.add_child(Kit.label(clue(t), 15, Kit.TEXT, true))
	left.add_child(Kit.label("Take a shovel. Where the ground looks turned over, dig with F.", 13, Kit.DIM, true))
	left.add_child(Kit.sized(Kit.button("Throw it away", func(): Net.act("treasure_burn", [chosen])), 160, 32))
	var sheet := Control.new()
	sheet.custom_minimum_size = Vector2(500, 500)
	var pic := picture(t)
	sheet.draw.connect(func():
		sheet.draw_texture_rect(pic[0], Rect2(0, 0, 500, 500), false)
		if int(t.b) != c.view.body: return
		var p: Array = c.player.pos()
		var at := Vector2(Space.wrap_dx(Data.planets[int(t.b)], p[0] - pic[1]), p[2] - pic[2]) / (SIDE * STEP) * 500.0
		if Rect2(12, 12, 476, 476).has_point(at):
			sheet.draw_circle(at, 8, Color("#2b1d10"))
			sheet.draw_circle(at, 5, Color("#3f8fe0")))
	return Kit.row([Kit.scroll(left, 420, 500), sheet], 24)

## Words that lead there without giving it away: which way from a place that is on the player's big map.
func clue(t: Dictionary) -> String:
	var p: Dictionary = Data.planets[int(t.b)]
	var best := {}
	var far := 1e9
	for q in Data.places.get(p.id, []):
		var d := Vector2(Space.wrap_dx(p, t.x - q.x), t.z - q.z).length()
		if d < far:
			far = d
			best = q
	var out := ""
	if not best.is_empty(): out = "%s of %s, about %s away." % [way(Vector2(Space.wrap_dx(p, t.x - best.x), t.z - best.z)), best.name, c.ui.dist_text(snappedf(far, 50))]
	var land: Dictionary = Data.biome_info(p.id, c.view.core(p.id).biome(int(t.x), int(t.z)))
	out += " The land there: %s." % str(land.get("name", "nobody knows")).to_lower()
	if int(t.b) == c.view.body:
		var me: Array = c.player.pos()
		var v := Vector2(Space.wrap_dx(p, t.x - me[0]), t.z - me[2])
		out += "\n\nYou are on this map." if maxf(absf(v.x), absf(v.y)) < SIDE * STEP * 0.36 else "\n\nFrom here it should be to the %s." % way(v).to_lower()
	return out

static func way(v: Vector2) -> String: return ["East", "South-east", "South", "South-west", "West", "North-west", "North", "North-east"][posmod(int(round(v.angle() / (PI / 4))), 8)]

func picture(t: Dictionary) -> Array:
	if drawn.has(t.id): return drawn[t.id]
	var w: GlobeWorld = c.view.core(Data.planets[int(t.b)].id)
	var dice := RandomNumberGenerator.new()
	dice.seed = int(t.seed)
	var half := SIDE * STEP * 0.5
	var x0: float = t.x - half + dice.randf_range(-0.28, 0.28) * SIDE * STEP # the cross is not in the middle
	var z0: float = t.z - half + dice.randf_range(-0.28, 0.28) * SIDE * STEP
	var width: int = Data.planets[int(t.b)].width
	var h := PackedInt32Array()
	h.resize((SIDE + 1) * (SIDE + 1))
	for j in SIDE + 1: for i in SIDE + 1: h[j * (SIDE + 1) + i] = w.height(posmod(int(x0) + i * STEP, width), int(z0) + j * STEP)
	var im := Image.create(SIDE * 4, SIDE * 4, false, Image.FORMAT_RGBA8)
	for y in SIDE * 4:
		for x in SIDE * 4:
			var i := x >> 2
			var j := y >> 2
			var a := h[j * (SIDE + 1) + i]
			var r := h[j * (SIDE + 1) + i + 1]
			var d := h[(j + 1) * (SIDE + 1) + i]
			var edge := mini(mini(x, y), mini(SIDE * 4 - 1 - x, SIDE * 4 - 1 - y))
			if edge < 3 + (hash(Vector2i((x + y) >> 2, int(t.seed))) & 3): continue # torn
			var col := PAPER
			if a <= Space.SEA:
				col = Color("#a9bda0") if (y + (x >> 3) % 2 * 2) % 8 > 0 or (x >> 2) % 5 > 2 else Color("#7f9c92") # waves
				if (r > Space.SEA and (x & 3) == 3) or (d > Space.SEA and (y & 3) == 3): col = Color("#5a4026")
			else:
				col = PAPER.darkened(clampf((a - 100) * 0.0035, 0.0, 0.3))
				if ((a >> 3) != (r >> 3) and (x & 3) == 3) or ((a >> 3) != (d >> 3) and (y & 3) == 3): col = Color("#a5804d") # lines of equal height
				if absi(a - r) + absi(a - d) > 9 and (x + y) % 3 == 0: col = Color("#8a6538") # steep: hatched
				if (r <= Space.SEA and (x & 3) == 3) or (d <= Space.SEA and (y & 3) == 3): col = Color("#5a4026")
			col = col.darkened(((hash(Vector2i(x >> 1, y >> 1)) & 7) * 0.006) + maxf(0.0, 14 - edge) * 0.012)
			im.set_pixel(x, y, col)
	var cx := int((t.x - x0) / STEP * 4)
	var cy := int((t.z - z0) / STEP * 4)
	for i in range(-7, 8): for k in range(-1, 2):
		im.set_pixel(clampi(cx + i + k, 0, SIDE * 4 - 1), clampi(cy + i, 0, SIDE * 4 - 1), Color("#b5291f"))
		im.set_pixel(clampi(cx - i + k, 0, SIDE * 4 - 1), clampi(cy + i, 0, SIDE * 4 - 1), Color("#b5291f"))
	drawn[t.id] = [ImageTexture.create_from_image(im), x0, z0]
	return drawn[t.id]
