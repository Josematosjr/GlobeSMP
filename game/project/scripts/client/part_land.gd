extends ClientPart
## Land in the world: small flags where it ends, a thin line of light on the ground close by, a word when you walk
## into somebody's land, and the screen behind N. Whose land it is comes from c.land, which only knows what this
## player has explored. Flags are drawn here and nowhere else, the server never hears of them.

const CELL := 32 ## borders are looked at in quarters of a plot, so shared plots come out right
const REACH := [2, 3, 3, 4] ## cells around the player with flags, per graphics level
const MOST := 320
const LINE := 20 ## blocks around the player with the line on the ground
const LINES := 360
const SHEET := 16 ## emblems beside each other on the sheet, 256 in all
const AGAIN := 60.0 ## seconds before the same land is announced again

var flags := MultiMeshInstance3D.new()
var lines := MultiMeshInstance3D.new()
var cloth := ShaderMaterial.new()
var glow := ShaderMaterial.new()
var sheet: Image
var slot := {} ## emblem as a number -> its place on the sheet
var posts: Array = [] ## [x, z, turn, owner]: where flags belong around the player, before the ground is asked
var spots: Array = [] ## [x, z, along x, owner]: the blocks of the line
var seen := [] ## what the posts were made for: [body, cell x, cell z, land.rev, nations]
var line_at := [] ## the same for the line
var next := 0.0
var skip := PackedByteArray() ## per block: 1 leaves and plants, 2 trunks
var under := "" ## the holder of the land the player stands on
var stood := 0.0
var told := {} ## owner -> when it was announced, in c.now
var screen: NationScreen

func setup() -> void:
	add_to_group("quality")
	cloth.shader = preload("res://shaders/flag.gdshader")
	glow.shader = preload("res://shaders/border.gdshader")
	glow.set_shader_parameter("far", float(LINE))
	_clear_sheet()
	for q in [[flags, cloth, _flag(), MOST], [lines, glow, _strip(), LINES]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = q[2]
		mm.instance_count = q[3]
		mm.visible_instance_count = 0
		q[0].multimesh = mm
		q[0].material_override = q[1]
		q[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q[0].custom_aabb = AABB(Vector3.ONE * -4096.0, Vector3.ONE * 8192.0)
		add_child(q[0])
	for b in Data.blocks: skip.append(2 if b.id.ends_with("_log") else 1 if b.get("pattern", "") == "leaves" or not b.get("solid", true) else 0)

func apply_quality() -> void: seen = []

func reset() -> void:
	posts.clear()
	spots.clear()
	seen = []
	line_at = []
	told.clear()
	under = ""
	flags.multimesh.visible_instance_count = 0
	lines.multimesh.visible_instance_count = 0

func screens() -> Dictionary: return {"nation": {"draw": _open, "key": 0}}
func _open() -> void:
	screen = NationScreen.new(c)
	screen.open()

func msg(kind: String, d: Variant) -> bool:
	if kind != "land_says": return false
	if c.ui.name_ == "nation" and screen != null: screen.says(str(d))
	else: c.ui.tip(str(d))
	return true

func step(dt: float) -> void:
	var v: View = c.view
	var here: bool = v.body >= 0 and not Space.flat(Data.planets[v.body]) and c.player.l.y < 900
	flags.visible = here
	lines.visible = here
	if not here:
		under = ""
		return
	var p: Array = c.player.pos()
	var x := int(floor(p[0]))
	var z := int(floor(p[2]))
	_enter(v.body, x, z, dt)
	next -= dt
	var now := [v.body, x >> 5, z >> 5, c.land.rev, c.nations.hash() if next <= 0.0 else (seen[4] if seen.size() > 4 else 0), v.ox, v.oz]
	if now != seen:
		seen = now
		_find(v.body, x >> 5, z >> 5)
		_plant()
	elif next <= 0.0: _plant() # the ground may have changed
	var near := [v.body, x >> 2, z >> 2, c.land.rev, v.ox, v.oz]
	if near != line_at or next <= 0.0:
		line_at = near
		_line(v.body, x, z)
	if next <= 0.0: next = 1.0

# ------------------------------------------------------------------ whose land is this
func _enter(b: int, x: int, z: int, dt: float) -> void:
	var o: String = c.land.owner(b, x, z)
	if o != under:
		under = o
		stood = 0.0
		return
	if o == "" or stood < 0.0: return
	stood += dt
	if stood < 0.6: return # not for a step across a corner
	stood = -1.0
	if c.now - float(told.get(o, -1000.0)) < AGAIN: return
	told[o] = c.now
	var r: Dictionary = c.holder(o)
	var mate: bool = o[0] == "p" and c.friends.any(func(f): return f[0] == o.substr(2) and f[2] == "friend")
	var st := Access.rank(o, r, c.my_id, c.my_nation().get("id", ""), mate, int(Time.get_unix_time_from_system()))
	var d := {"id": "land", "title": Access.label(o, r), "color": "#" + c.land_color(o).to_html(false), "seconds": 4.5, "stale": 6.0, "text": words(o, r, st)}
	if o[0] == "n": d.emblem = Crest.of(r)
	else: d.icon = "home"
	if st == Access.OWNER and o[0] == "p": d.title = "Your plot"
	c.part("news").alert(d)

## One line about what somebody may do here.
static func words(o: String, r: Dictionary, st: int) -> String:
	if st >= Access.MEMBER: return "Welcome home." if o[0] == "p" else "Your nation's land."
	var bad := Access.danger(st, r, o)
	if bad == 2: return "You are not welcome here. Defenses may answer."
	if bad == 1: return "You need a visa to be here." if int(r.get("border", 0)) == 2 else "This land is closed to visitors."
	var you: String = {Access.ALLY: "You are an ally here.", Access.GUEST: "You are a guest here."}.get(st, "You may walk here.")
	return you + (" You may build." if st >= Access.need(o, r, "build") else " Only its people build here.")

# ------------------------------------------------------------------ flags
## Where flags belong: every 16 blocks along a side where the land ends, and one in each corner that sticks out.
func _find(b: int, cx: int, cz: int) -> void:
	posts.clear()
	var n: int = REACH[Quality.level]
	for i in range(-n, n + 1): for j in range(-n, n + 1):
		var x := (cx + i) * CELL
		var z := (cz + j) * CELL
		var o: String = c.land.owner(b, x, z)
		if o == "": continue
		var w: bool = c.land.owner(b, x - 1, z) != o
		var e: bool = c.land.owner(b, x + CELL, z) != o
		var no: bool = c.land.owner(b, x, z - 1) != o
		var so: bool = c.land.owner(b, x, z + CELL) != o
		for t in [8, 24]:
			if w: posts.append([x, z + t, PI * 0.5, o])
			if e: posts.append([x + CELL - 1, z + t, PI * 0.5, o])
			if no: posts.append([x + t, z, 0.0, o])
			if so: posts.append([x + t, z + CELL - 1, 0.0, o])
		if w and no: posts.append([x, z, PI * 1.75, o])
		if e and no: posts.append([x + CELL - 1, z, PI * 1.25, o])
		if w and so: posts.append([x, z + CELL - 1, PI * 0.25, o])
		if e and so: posts.append([x + CELL - 1, z + CELL - 1, PI * 0.75, o])
	if posts.size() > MOST: posts.resize(MOST)

## The ground at a block, on the water where there is water. -1: not loaded, or a trunk stands there and `any` is off.
func _ground(w: GlobeWorld, x: int, z: int, any := false) -> int:
	var y := w.top_y(x, z)
	if y < 0: return -1
	while y > 0:
		var k := skip[w.get_block(x, y, z)]
		if k == 2 and not any: return -1
		if k == 0: break
		y -= 1
	while Data.watery(w.get_block(x, y + 1, z)): y += 1
	return y

func _plant() -> void:
	var v: View = c.view
	var w := v.here()
	var mm := flags.multimesh
	var n := 0
	for q in posts:
		if not w.is_loaded(q[0], q[1]): continue
		var x: int = q[0]
		var z: int = q[1]
		var y := _ground(w, x, z)
		for s in [1, -1, 2, -2]: # beside a tree, not in it
			if y >= 0: break
			if q[2] == 0.0: x = q[0] + s
			else: z = q[1] + s
			y = _ground(w, x, z)
		if y < 0: y = _ground(w, x, z, true)
		if y < 0: continue
		var beat := fposmod(x * 0.37 + z * 0.61, 1.0)
		mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, q[2]), v.loc([x + 0.5, y + 1.0, z + 0.5])))
		mm.set_instance_color(n, _tint(q[3]))
		mm.set_instance_custom_data(n, Color(_emblem(q[3]), beat, clampf(v.day, 0.0, 1.0), 0))
		n += 1
	mm.visible_instance_count = n

func _tint(o: String) -> Color:
	return (Crest.color(Crest.of(c.holder(o)).a) if o[0] == "n" else c.land_color(o) as Color).srgb_to_linear()

## The place of an emblem on the sheet, painted when it is needed for the first time. 0 is empty: cloth of one colour.
func _emblem(o: String) -> int:
	if o[0] != "n": return 0
	var e := Crest.of(c.holder(o))
	var key := (int(e.shape) << 16) | (int(e.a) << 8) | int(e.b)
	if not slot.has(key):
		if slot.size() >= SHEET * SHEET - 1: _clear_sheet()
		var i := slot.size() + 1
		slot[key] = i
		var at := Vector2i(i % SHEET, i / SHEET) * Crest.SIDE
		var art: Array = Crest.ART[Crest.SHAPES[clampi(int(e.shape), 0, Crest.SHAPES.size() - 1)]]
		var col := Crest.color(e.b)
		for y in Crest.SIDE: for x in Crest.SIDE: if art[y][x] == "#": sheet.set_pixel(at.x + x, at.y + y, col)
		cloth.set_shader_parameter("emblems", ImageTexture.create_from_image(sheet))
	return slot[key]

func _clear_sheet() -> void:
	slot.clear()
	sheet = Image.create(SHEET * Crest.SIDE, SHEET * Crest.SIDE, false, Image.FORMAT_RGBA8)
	cloth.set_shader_parameter("emblems", ImageTexture.create_from_image(sheet))

# ------------------------------------------------------------------ the line on the ground
func _line(b: int, x0: int, z0: int) -> void:
	var v: View = c.view
	var w := v.here()
	var mm := lines.multimesh
	var n := 0
	for along in 2:
		# lines lie between cells: for `along` 0 they run east, for 1 they run south
		var a0 := (z0 if along == 0 else x0)
		for edge in range(floori((a0 - LINE) / float(CELL)) * CELL, a0 + LINE + 1, CELL):
			if absi(edge - a0) > LINE: continue
			for t in range(-LINE, LINE + 1):
				var x := x0 + t if along == 0 else edge
				var z := edge if along == 0 else z0 + t
				var one: String = c.land.owner(b, x, z)
				var two: String = c.land.owner(b, x, z - 1) if along == 0 else c.land.owner(b, x - 1, z)
				if one == two or n >= LINES: continue
				var o := one if one != "" else two
				if not w.is_loaded(x, z): continue
				var y := _ground(w, x, z, true)
				var y2 := _ground(w, x, z - 1, true) if along == 0 else _ground(w, x - 1, z, true)
				y = maxi(y, y2)
				if y < 0: continue
				var at := v.loc([x + (0.5 if along == 0 else 0.0), y + 1.0, z + (0.5 if along == 1 else 0.0)])
				mm.set_instance_transform(n, Transform3D(Basis(Vector3.UP, along * PI * 0.5), at))
				mm.set_instance_color(n, _tint(o))
				n += 1
	mm.visible_instance_count = n

# ------------------------------------------------------------------ shapes
## A post with a lamp on top and a cloth, two blocks tall so it stands out of grass and flowers.
static func _flag() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[Vector3(0, 1.0, 0), Vector3(0.08, 2.0, 0.08), 0.0], [Vector3(0, 0.06, 0), Vector3(0.24, 0.12, 0.24), 0.0], [Vector3(0, 2.06, 0), Vector3(0.15, 0.15, 0.15), 2.0]]:
		var b := BoxMesh.new()
		b.size = q[1]
		var a := b.get_mesh_arrays()
		for i in a[Mesh.ARRAY_INDEX]:
			st.set_uv(Vector2.ZERO)
			st.set_uv2(Vector2(q[2], 0))
			st.set_normal(a[Mesh.ARRAY_NORMAL][i])
			st.add_vertex(a[Mesh.ARRAY_VERTEX][i] + q[0])
	const N := 5
	const W := 0.78
	for i in N: # the cloth in strips, so it can wave
		var u := [i / float(N), (i + 1) / float(N)]
		for k in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			st.set_uv(Vector2(u[k[0]], k[1]))
			st.set_uv2(Vector2(1, 0))
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3(0.035 + u[k[0]] * W, 1.95 - k[1] * W * 0.95, 0))
	return st.commit()

## One block of the line: a thin strip on the ground and a low glow standing on it.
static func _strip() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[Vector3(-0.5, 0.03, -0.04), Vector3(0.5, 0.03, 0.04), false], [Vector3(-0.5, 0.0, 0), Vector3(0.5, 0.5, 0), true]]:
		var a: Vector3 = q[0]
		var d: Vector3 = q[1]
		for k in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
			st.set_uv(Vector2(k[0], k[1] if q[2] else 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3([a.x, d.x][k[0]], [a.y, d.y][k[1]] if q[2] else a.y, a.z if q[2] else [a.z, d.z][k[1]]))
	return st.commit()
