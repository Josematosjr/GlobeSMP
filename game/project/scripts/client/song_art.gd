class_name SongArt
## A song stone (old_songs.gd), drawn by SpotArt as "song:<world>". Its eight rings are not part of it: client/part_songs.gd
## lights them. Lengths in sixteenths before it is made larger, see SpotArt.BIG.

const STONE := {"earth": ["#c2b9a4", "#a39a86", "#d8cfba", "#6fb066"], "oruna": ["#9a86bc", "#7f6c9f", "#b7a4d6", "#f08fd2"], "luna": ["#9aa0b4", "#7c8299", "#b6bccd", "#cfe2ff"], "ashka": ["#7d6668", "#604d50", "#9c8286", "#e8844a"], "mirel": ["#8fb6cf", "#6f97b3", "#b4d3e4", "#eefaff"]}
const FOOT := 6.0 ## where the lowest ring sits
const STEP := 2.5 ## from ring to ring
const WIDE := 7.4

static func shape(s: Shaper, world: String) -> bool:
	var c: Array = STONE.get(world, STONE.earth)
	SpotArt._b(s, SpotArt._c(c[1], 0.16), 0, 1.2, 0, 15, 2.6, 15, Vector3(0, 0.12, 0))
	SpotArt._b(s, SpotArt._c(c[2], 0.16), 0, 3.2, 0, 11, 2.2, 11)
	SpotArt._b(s, SpotArt._c(c[0], 0.16), 0, 14.5, 0, WIDE - 1.0, 22, WIDE - 1.0)
	for a in 4: # four ribs hold the rings
		var x := (1.0 if a % 2 else -1.0) * WIDE * 0.5
		var z := (1.0 if a / 2 else -1.0) * WIDE * 0.5
		SpotArt._b(s, SpotArt._c(c[2], 0.16), x, 14.5, z, 1.8, 22, 1.8)
		SpotArt._b(s, SpotArt._c(c[1], 0.16), x * 1.75, 2.6, z * 1.75, 3.2, 5.0 + a % 3, 3.2, Vector3(0, 0.3 * a, 0))
	SpotArt._b(s, SpotArt._c(c[2], 0.16), 0, 26.2, 0, 10.4, 2.2, 10.4)
	SpotArt._b(s, SpotArt._c(c[0], 0.16), 0, 28.2, 0, 7, 2.2, 7, Vector3(0, PI / 4, 0))
	for q in [[-6.6, 1.8, 5.0, 4.6, 0.4], [5.6, 2.8, -5.8, 3.6, 1.1], [-2.0, 27.8, 3.6, 3.4, 0.2]]: SpotArt._b(s, SpotArt._c(c[3], 0.16), q[0], q[1], q[2], q[3], 1.6, q[3] * 0.8, Vector3(0, q[4], 0))
	return true

## Eight rings, one draw call. Their colours are set by whoever holds them.
static func rings() -> MultiMeshInstance3D:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3(WIDE + 0.1, 1.5, WIDE + 0.1) * SpotArt.D
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	box.material = mat
	m.mesh = box
	m.instance_count = Tunes.LEVELS
	for i in Tunes.LEVELS: m.set_instance_transform(i, Transform3D(Basis(), Vector3(0, high(i), 0)))
	var n := MultiMeshInstance3D.new()
	n.multimesh = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

static func high(level: int) -> float: return (FOOT + level * STEP) * SpotArt.D
