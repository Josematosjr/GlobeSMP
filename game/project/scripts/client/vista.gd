extends Node
## Development tool: `-- --windowed --vista <list.txt> --shots <folder>` photographs fixed views of every world, without a server.
## The same list on two versions of the game gives pictures that can be laid side by side.
## Each line: name body x z height hour yaw pitch fov [set=value ...]
##   height: above the ground (or the sea), with = in front an exact height. hour: 0 to 24, sun position there.
##   yaw: degrees, 0 north and 90 west, or `sun` plus an offset such as sun+20. body `space`: x z height are space coordinates (x, z, y), yaw looks at a planet by name; that works on the ground too, with +20 to put it left of the middle.
##   clock=600: exact seconds of the world's clock instead of the hour. film=5: a short film, see _film.
##   set: rain=1, wind=1, aurora=1, strike=300 and so on go to View.vista_set when it exists; under=1 means the camera is in water; torch=1 carries one.
##   beasts=cow:-2:g:8:140:1.5,fox:1:g:6:40 : animals in the picture, each kind:right:up:ahead:turn[:speed[:look[:spin[:number]]]]. up g stands on the
##   ground, turn is in degrees (0 looks away from the camera). In a film they walk on.
var c
var cast: Array[Beast] = []

func _ready() -> void:
	c = get_parent()
	var Main := preload("res://scripts/main.gd")
	var out := Main.arg("--shots", "user://shots")
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().process_frame
	c._reset()
	c.show_menu(null)
	c.state = "bench"
	for l in FileAccess.get_file_as_string(Main.arg("--vista")).split("\n", false):
		var a := l.split(" ", false)
		if a.is_empty() or l.begins_with("#"): continue
		await _one(a, out)
	get_tree().quit()

func _one(a: PackedStringArray, out: String) -> void:
	var v: View = c.view
	var RS := RenderingServer
	var opts := {}
	for s in a.slice(9): opts[s.get_slice("=", 0)] = s.get_slice("=", 1)
	_draw(false)
	var b: int = -1 if a[1] == "space" else Data.planet_index[a[1]]
	var pos: Array
	if b < 0:
		pos = [float(a[2]), float(a[4]), float(a[3])]
		v.time = float(a[5]) * 50.0
	else:
		var pl: Dictionary = Data.planets[b]
		var x := float(a[2])
		var z := float(a[3])
		v.set_frame(b, [x, 100.0, z])
		v.time = fposmod(float(a[5]) / 24.0 - Space.local_time(pl, x, 0.0), 1.0) * float(pl.day_minutes) * 60.0
		var h: float = float(a[4].substr(1)) if a[4].begins_with("=") else maxf(v.here().height(int(x), int(z)), Space.SEA if pl.liquid else 0.0) + float(a[4])
		pos = [x, h, z]
	if opts.has("clock"): v.time = float(opts.clock) # to catch something that moves
	v.set_frame(b, pos)
	var l := v.loc(pos)
	v.underwater = opts.has("under")
	v.cam.fov = float(a[8])
	v.cam.position = l
	if v.has_method("vista_set"): v.vista_set(opts)
	var none := Vector4()
	RS.global_shader_parameter_set("g_held", Projection(Vector4(l.x, l.y - 0.4, l.z, 0.93) if opts.has("torch") else none, none, none, none))
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000:
		v.cam.position = l
		v.render(0.0, l)
		_turn(v, b, pos, a)
		await get_tree().process_frame
		if b < 0:
			if v.globes.values().all(func(g): return g.map != null) and Time.get_ticks_msec() - t0 > 1500: break
			continue
		var s: Dictionary = v.here().stats()
		if not s.busy and s.inflight == 0 and s.gen == 0 and s.lod_inflight == 0 and Time.get_ticks_msec() - t0 > 600 and (v.bend_t <= 0.0 or v.globes[a[1]].map): break
	_draw(true)
	if b >= 0: print("ready after %d ms %s" % [Time.get_ticks_msec() - t0, str(v.here().stats())])
	v._shore_old = 0.0 # the coast is complete now
	v._weather_old = 0.0 # and so is the cave
	if opts.has("pop"): # what breaking, landing and splashing look like, side by side ahead of the camera
		_turn(v, b, pos, a)
		var ahead := -v.cam.basis.z
		var right := v.cam.basis.x
		for i in 5: v.bits.pop(l + ahead * 4.0 + right * (i - 2) * 1.5 - Vector3(0, 0.6, 0), [Color("#6fbf3c"), Color("#a8764a"), Color("#e8e0d0"), Color("#d2f0ff"), Color("#ffd24a")][i], [8, 6, 9, 12, 8][i], ["crumb", "chip", "puff", "splash", "spark"][i], l.y - 1.6)
	_cast(v, a, pos, opts.get("beasts", ""))
	for i in 12: # a few frames, so the sky's soft light and slow things settle
		v.render(1.0 / 60.0, l)
		_turn(v, b, pos, a)
		if i < 8: _draw(false)
		else: _draw(true)
		await get_tree().process_frame
	await RS.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(a[0] + ".png"))
	if opts.has("film"): await _film(v, b, pos, a, opts, l, out)
	if opts.has("who"): _who(v)
	var vp := get_viewport().get_viewport_rid()
	var st: Dictionary = v.here().stats() if v.here() else {"lit_tris": 0, "dark_tris": 0, "lod_tris": 0, "lods": 0}
	print("vista %s  %.1f s  draws %d  tris %d  (blocks %d, caves %d, far land %d in %d tiles)" % [a[0], (Time.get_ticks_msec() - t0) / 1000.0, RS.viewport_get_render_info(vp, RS.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RS.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RS.viewport_get_render_info(vp, RS.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RS.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME), st.lit_tris, st.dark_tris, st.lod_tris, st.lods])

## who=1: which kinds of things the triangles belong to. Counts whole nodes that touch the picture; the ground is drawn without nodes.
func _who(v: View) -> void:
	var RS := RenderingServer
	var sum := {}
	for n: Node in v.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree(): continue
		var mesh: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else null)
		if mesh == null: continue
		var k := 0
		for i in mesh.get_surface_count():
			var ix: int = RS.mesh_get_surface(mesh.get_rid(), i).get("index_count", 0)
			k += (ix if ix > 0 else int(RS.mesh_get_surface(mesh.get_rid(), i).vertex_count)) / 3
		if g is MultiMeshInstance3D: k *= g.multimesh.instance_count if g.multimesh.visible_instance_count < 0 else g.multimesh.visible_instance_count
		var id: String = str(v.get_path_to(g)).get_slice("/", 0) + ":" + (str(g.get_script().resource_path).get_file() if g.get_script() else g.get_class())
		sum[id] = sum.get(id, 0) + k
	var keys := sum.keys()
	keys.sort_custom(func(a, b): return sum[a] > sum[b])
	for k in keys.slice(0, 14): print("vista who  %s %d" % [k, sum[k]])

## film=5 go=3,0,-4 turn=10: five seconds at 24 pictures a second, while the camera slides (right, up, back) and turns that far.
func _film(v: View, b: int, pos: Array, a: PackedStringArray, opts: Dictionary, l: Vector3, out: String) -> void:
	var n := int(float(opts.film) * 24.0)
	var go: PackedStringArray = opts.get("go", "0,0,0").split(",")
	var slide := v.cam.basis * Vector3(float(go[0]), float(go[1]), float(go[2]))
	var from := v.time
	var yaw := float(a[6])
	for i in n:
		var k := smoothstep(-0.25, 1.25, i / float(n))
		v.time = from + i / 24.0
		a[6] = str(yaw + float(opts.get("turn", "0")) * k)
		v.cam.position = l + slide * k
		_turn(v, b, pos, a)
		v.render(1.0 / 24.0, l + slide * k)
		_turn(v, b, pos, a)
		for q in cast:
			var o: PackedFloat32Array = q.get_meta("moves")
			q.rotation.y += o[1] / 24.0
			q.position += q.basis.z * o[0] / 24.0
			q.move(1.0 / 24.0, o[0], o[1])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(out.path_join("%s_%04d.jpg" % [a[0], i]), 0.92)

func _cast(v: View, a: PackedStringArray, pos: Array, list: String) -> void:
	for q in cast: q.queue_free()
	cast.clear()
	var yaw := v.cam.global_basis.get_euler().y
	for l in list.split(",", false):
		var q := l.split(":")
		var n := Beast.new(Data.animals.find_custom(func(x): return x.id == q[0]), int(q[8]) if q.size() > 8 else 0)
		v.add_child(n)
		n.dress(int(q[6]) if q.size() > 6 else 0, true)
		var at := Basis(Vector3.UP, yaw) * Vector3(float(q[1]), 0.0, -float(q[3]))
		var y: float = v.here().height_at(int(floor(pos[0] + at.x)), int(floor(pos[2] + at.z)), pos[1]) + 1.0 if q[2] == "u" else v.here().top_y(int(floor(pos[0] + at.x)), int(floor(pos[2] + at.z))) + 1.0 if q[2] == "g" else float(pos[1]) + float(q[2])
		n.position = v.loc([pos[0] + at.x, y, pos[2] + at.z])
		n.rotation.y = yaw + PI + deg_to_rad(float(q[4]))
		n.set_meta("moves", PackedFloat32Array([float(q[5]) if q.size() > 5 else 0.0, float(q[7]) if q.size() > 7 else 0.0]))
		n._blink = 99.0 # nobody blinks in a photograph
		for i in 120 + cast.size() * 23: n.move(0.02, n.get_meta("moves")[0], n.get_meta("moves")[1])
		cast.append(n)

func _turn(v: View, b: int, pos: Array, a: PackedStringArray) -> void:
	var y := a[6]
	var pitch := deg_to_rad(float(a[7]))
	if b < 0:
		var to := Space.diff(Space.POS[y.get_slice("+", 0)], pos).normalized() if Space.POS.has(y.get_slice("+", 0)) else (Space.SUN if y.begins_with("sun") else Vector3(0, 0, -1))
		v.cam.basis = Basis.looking_at(to, Vector3.UP) * Basis(Vector3.UP, deg_to_rad(float(y.get_slice("+", 1)) if "+" in y else 0.0)) * Basis(Vector3.RIGHT, pitch)
		return
	var yaw := 0.0
	if y.begins_with("sun"):
		var s := (v.to_local.basis * Space.SUN)
		yaw = atan2(-s.x, -s.z) + deg_to_rad(float(y.substr(3)))
	elif Space.POS.has(y.get_slice("+", 0)): # another world in the sky
		var s := (v.to_local.basis * Space.diff(Space.POS[y.get_slice("+", 0)], Space.to_space(Data.planets[b], pos[0], pos[1], pos[2], v.time))).normalized()
		yaw = atan2(-s.x, -s.z) - deg_to_rad(float(y.get_slice("+", 1)) if "+" in y else 0.0)
		if v.get_meta("said", "") != a[0]:
			v.set_meta("said", a[0])
			print("%s: %s stands %d degrees high" % [a[0], y, rad_to_deg(asin(s.y))])
	else: yaw = deg_to_rad(float(y))
	v.cam.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)

## Loading goes much faster without drawing. render_loop_enabled alone does not stop this engine from drawing.
func _draw(on: bool) -> void:
	RenderingServer.render_loop_enabled = on
	RenderingServer.viewport_set_update_mode(get_viewport().get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_ALWAYS if on else RenderingServer.VIEWPORT_UPDATE_DISABLED)
