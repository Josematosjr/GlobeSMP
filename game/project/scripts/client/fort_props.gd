class_name FortProps
extends ArenaProps
## What stands around a siege besides its blocks: the banner that changes hands, its ring of light, the guns and colours of
## the ship, and two stands with people that float beside the island. Places: scripts/fort.gd.

const FOLK := [110, 200, 300, 400]
const TOP := 5.4 ## how high the cloth of whoever has the banner hangs
const LOW := 2.0
const ROWS := 6
const NEAR := 42.0 ## of the first row, from the banner
const HALF := 0.42 ## how far a stand reaches to each side, in radians

var land := {} ## facts of the round: landing, out, flags, keep
var cloths := [] ## the cloth of the attackers and of the defenders on the pole
var zone := MeshInstance3D.new()
var light: MeshInstance3D
var glow := StandardMaterial3D.new()
var barrels: Array = []
var kick := 0.0

func _people() -> void: pass # everything needs to know the land first, see put_up()
func _banners() -> void: pass
func _fires() -> void: pass

func put_up(of: Dictionary) -> void:
	land = of
	var a := cloth_of(land.flags.crests[0])
	var d := cloth_of(land.flags.crests[1])
	_pole(a, d)
	_deck(a)
	_seats(a, d)

func _solid(parts: Array, at := Vector3.ZERO, turn := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = StowawayProps._mesh(parts)
	n.position = at
	n.rotation.y = turn
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n
func _deck_at(far: float, side: float, y := 0.0) -> Vector3: return Fort.deck(land.landing, land.out, far, side, y)
func out_yaw() -> float: return atan2(land.out.x, land.out.y) ## looking away from the island

# ------------------------------------------------------------------ the banner
func _pole(a: Image, d: Image) -> void:
	var wood := StowawayProps.mat(Color("#5A3C26"))
	var gilt := StowawayProps.mat(Color("#E3B04B"))
	_solid([[StowawayProps.mat(Color("#6F7486")), [[Vector3(0, 0.12, 0), Vector3(1.1, 0.24, 1.1)], [Vector3(0, 0.34, 0), Vector3(0.7, 0.2, 0.7)]]],
		[wood, [[Vector3(0, 3.4, 0), Vector3(0.18, 6.6, 0.18)]]], [gilt, [[Vector3(0, 6.8, 0), Vector3(0.34, 0.34, 0.34)], [Vector3(0, 1.6, 0), Vector3(0.26, 0.12, 0.26)]]]], Vector3(0.5, 1, 0.5))
	for k in [a, d]:
		var n := Node3D.new()
		var way := out_yaw()
		n.add_child(hang([[Vector3.ZERO, Vector2(1.7, 2.6), 0.0]], k))
		n.add_child(_bar(wood))
		n.rotation.y = way
		add_child(n)
		cloths.append(n)
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ring_ := TorusMesh.new()
	ring_.inner_radius = Fort.ZONE - 0.14
	ring_.outer_radius = Fort.ZONE
	ring_.rings = 48
	ring_.ring_segments = 4
	ring_.material = glow
	zone.mesh = ring_
	zone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.position = Vector3(0.5, 1.06, 0.5)
	add_child(zone)
	light = _beam(Color.WHITE, 46.0)
	light.mesh.material = glow
	light.position = Vector3(0.5, 31.0, 0.5)
	add_child(light)

func _bar(m: Material) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = StowawayProps._mesh([[m, [[Vector3(0, 1.32, -0.05), Vector3(1.9, 0.1, 0.1)]]]])
	return n

## How much of the banner the attackers have (0 to 1), and the colour of whoever is beside it.
func struggle(k: float, col: Color, dt: float) -> void:
	for t in 2:
		var part := k if t == 0 else 1.0 - k
		var to := lerpf(LOW, TOP, part)
		cloths[t].visible = part > 0.01
		cloths[t].position = Vector3(0.5, to if cloths[t].position.y == 0.0 else move_toward(cloths[t].position.y, to, dt * 2.0), 0.5) + Vector3(land.out.x, 0, land.out.y) * (0.16 if t == 1 else 0.24)
	glow.albedo_color = Color(col, 0.5)

# ------------------------------------------------------------------ the ship
func _deck(a: Image) -> void:
	var wood := StowawayProps.mat(Color("#5A3C26"))
	var iron := StowawayProps.mat(Color("#4A5170"))
	var pale := StowawayProps.mat(Color("#A3A8B2"))
	var turn := out_yaw()
	var list := []
	for side in [-4.6, 4.6]:
		var at := _deck_at(9.0, side)
		_solid([[wood, [[Vector3(0, 3.6, 0), Vector3(0.22, 7.2, 0.22)], [Vector3(0, 6.9, 0), Vector3(2.4, 0.14, 0.14)]]]], at, turn)
		list.append([at + Vector3(0, 4.9, 0) - Vector3(land.out.x, 0, land.out.y) * 0.2, Vector2(2.1, 3.8), turn + PI])
	for side in [-4.0, 4.0]:
		var n := _solid([[iron, [[Vector3(0, 0.3, 0.3), Vector3(0.7, 0.7, 1.5)], [Vector3(0, 0.42, -1.0), Vector3(0.36, 0.36, 1.6)]]], [pale, [[Vector3(0, 0.42, -1.75), Vector3(0.52, 0.52, 0.3)], [Vector3(0, 0.3, 0.9), Vector3(0.8, 0.8, 0.2)]]], [StowawayProps.mat(Color("#E3703A")), [[Vector3(0, 0.67, 0.3), Vector3(0.5, 0.06, 1.0)]]]], _deck_at(1.0, side, 2.05), turn)
		barrels.append(n)
	for side in [-3.6, 3.6]: _rack(_deck_at(6.5, side), turn, wood, pale)
	add_child(hang(list, a))

## Spears, swords and a shield, ready to be taken.
func _rack(at: Vector3, turn: float, wood: Material, iron: Material) -> void:
	var bars := [[Vector3(0, 0.45, 0), Vector3(1.8, 0.1, 0.14)], [Vector3(0, 1.1, 0), Vector3(1.8, 0.1, 0.14)]]
	var blades := []
	for x in [-0.85, 0.85]: bars.append([Vector3(x, 0.7, 0), Vector3(0.12, 1.4, 0.3)])
	for i in 4:
		var x := -0.6 + i * 0.4
		bars.append([Vector3(x, 0.95, -0.14), Vector3(0.07, 1.6 if i % 2 else 0.5, 0.07)])
		blades.append([Vector3(x, 1.85 if i % 2 else 1.45, -0.14), Vector3(0.12, 0.36 if i % 2 else 0.7, 0.05)])
	_solid([[wood, bars], [iron, blades]], at, turn + (PI / 2 if at.dot(Vector3(-land.out.y, 0, land.out.x)) > 0 else -PI / 2))

func fire_guns() -> void: kick = 1.0

# ------------------------------------------------------------------ those who watch
func _seats(a: Image, d: Image) -> void:
	var all := []
	var flags := [[], []]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trim := SurfaceTool.new()
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y0: float = land.landing.y + 3.0
	var box := func(to: SurfaceTool, at: Vector3, size: Vector3, yaw: float) -> void:
		var b := BoxMesh.new()
		b.size = size
		to.append_from(b, 0, Transform3D(Basis(Vector3.UP, yaw), at))
	for s in [-1, 1]:
		var mid: float = out_yaw() + s * PI / 2
		for row in ROWS:
			var r := NEAR + row * 1.15
			var y := y0 + row * 0.72
			var n := 9
			for i in n: box.call(st, Arena.toward(mid + HALF * (2.0 * (i + 0.5) / n - 1.0), r + 0.1, y - 0.4), Vector3(2.0 * HALF * r / n + 0.15, 0.8, 1.35), mid + HALF * (2.0 * (i + 0.5) / n - 1.0))
			var many := int(2.0 * HALF * r / 1.05)
			for i in many:
				var t: float = mid + HALF * (2.0 * (i + 0.5) / many - 1.0)
				all.append([Arena.toward(t, r, y), row, fposmod(t, TAU)])
		for i in 9: # the rail in front, a wall behind, and the keel that carries it all
			var t: float = mid + HALF * (2.0 * (i + 0.5) / 9 - 1.0)
			box.call(st, Arena.toward(t, NEAR - 0.8, y0 + 0.1), Vector3(4.05, 1.1, 0.25), t)
			box.call(trim, Arena.toward(t, NEAR - 0.8, y0 + 0.7), Vector3(4.05, 0.14, 0.34), t)
			box.call(st, Arena.toward(t, NEAR + ROWS * 1.15 + 0.2, y0 + ROWS * 0.36), Vector3(4.9, ROWS * 0.72 + 2.4, 0.4), t)
			box.call(st, Arena.toward(t, NEAR + 3.4, y0 - 1.5 - 0.35 * (4 - absi(i - 4))), Vector3(4.6, 1.9 + 0.7 * (4 - absi(i - 4)), 5.6), t)
			if i % 2 == 0: flags[(i / 2 + int(s > 0)) % 2].append([Arena.toward(t, NEAR + ROWS * 1.15 - 0.1, y0 + ROWS * 0.72 + 2.0), Vector2(1.7, 3.6), t + PI])
	for q in [[st, Color("#59607A")], [trim, Color("#E3B04B")]]:
		var n := MeshInstance3D.new()
		q[0].set_material(StowawayProps.mat(q[1]))
		n.mesh = q[0].commit()
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	add_child(hang(flags[0], a))
	add_child(hang(flags[1], d))
	crowd = crowd_on(all, FOLK[Quality.level], folk, Arena.yaw)
	add_child(crowd)
	folk.set_shader_parameter("lit", 0.12)
	_torches()

## Fires at the corners of the deck and at the ends of the stands.
func _torches() -> void:
	var at := []
	for side in [-5.0, 5.0]: at.append([_deck_at(0.0, side, 1.5), 1.3])
	for s in [-1, 1]: for e in [-1, 1]: at.append([Arena.toward(out_yaw() + s * PI / 2 + e * (HALF + 0.02), NEAR - 0.6, land.landing.y + 4.6), 1.9])
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flame.gdshader")
	fires.multimesh = _flames(at.size())
	for i in at.size():
		fires.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * at[i][1]), at[i][0]))
		fires.multimesh.set_instance_color(i, Color(fposmod(i * 0.37, 1.0), 0.75, 0))
	fires.material_override = m
	fires.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fires.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 60, 120))
	add_child(fires)

func step(dt: float, bored: float) -> void:
	super(dt, bored)
	if kick <= 0.0: return
	kick = maxf(0.0, kick - dt * 1.6)
	for i in barrels.size(): barrels[i].position = _deck_at(1.0 + 0.7 * kick, [-4.0, 4.0][i], 2.05)

## The colours of a nation as cloth: its crest on its field, a gilded edge, two tails.
static var _cloths := {}
static func cloth_of(em: Dictionary) -> Image:
	var key := "%d %d %d" % [int(em.shape), int(em.a), int(em.b)]
	if _cloths.has(key): return _cloths[key]
	var im := Image.create(48, 96, false, Image.FORMAT_RGBA8)
	var field := Crest.color(int(em.a))
	var sign_ := Crest.color(int(em.b))
	var art: Array = Crest.ART[Crest.SHAPES[int(em.shape)]]
	for y in 96: for x in 48:
		var u := absf(x - 23.5)
		var end := 95.0 - (23.5 - u) * 0.6
		var c := field.lightened(0.04 * float((x / 2 + y / 2) % 2)).darkened(0.16 * smoothstep(60.0, 95.0, float(y)))
		var e := minf(23.5 - u, minf(y, end - y))
		if e >= 2.0 and e < 4.5: c = sign_.darkened(0.1 * float(y % 3 == 0))
		var sx := (x - 8) / 2
		var sy := (y - 18) / 2
		if x >= 8 and x < 40 and y >= 18 and y < 50 and art[sy][sx] == "#": c = sign_.lightened(0.06)
		for s in [64.0, 71.0]: if absf(y - s) + u * 0.4 < 1.6: c = sign_
		c.a = 0.0 if y > end else 1.0
		im.set_pixel(x, y, c)
	im.generate_mipmaps()
	_cloths[key] = im
	return im
