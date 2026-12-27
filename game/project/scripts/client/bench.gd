class_name Bench
extends Node
## A repeatable speed test of the real renderer: same places, same camera paths, no server needed.
## From the menu, or `-- --bench` (with `--quality low`, `--bench-out file.json`, `--bench-quick` for a slow software renderer).

signal done(report: Dictionary)

const STEP := 1.0 / 60.0
## name, body, place [x, z] from a fixed list (or the nearest forest to it), height above ground (or absolute when > 1000), metres per second, seconds, animals, people
const RUNS := [
	["Field", "earth", 0, 3.0, 0.0, 6.0, 0, 0],
	["Forest", "earth", 5, 3.0, 0.0, 8.0, 0, 0],
	["Crowd", "earth", 0, 3.0, 0.0, 8.0, 12, 8],
	["Running", "earth", 1, 3.0, 6.0, 8.0, 0, 0],
	["Low flight", "earth", 2, 70.0, 90.0, 12.0, 0, 0],
	["High flight", "earth", 2, 2500.0, 600.0, 8.0, 0, 0],
	["Second world", "oruna", 3, 3.0, 6.0, 8.0, 0, 0],
	["Orbit", "", 0, 0.0, 0.0, 6.0, 0, 0],
	["Station", "meridian", 4, 2.0, 0.0, 8.0, 0, 8],
	["City street", "earth", 6, 3.0, 0.0, 8.0, 0, 0],
	["City from above", "earth", 6, 170.0, 20.0, 8.0, 0, 0],
]
const PLACES := [[72820.0, 41600.0], [190300.0, 47700.0], [165100.0, 43300.0], [120000.0, 60000.0], [256.5, 283.0], [72820.0, 41600.0], [92857.0, 43336.0], [41000.0, 41000.0]] # the last two: an avenue in New York, islands of Aeris
const FOREST := 5
const CITY := 6

var c ## the client
var quick := false
var only := ""
var report := {}
var stop := false
var label: Label
var old_vsync := DisplayServer.VSYNC_ENABLED

static func memory_mb() -> float: return GlobeWorld.process_memory() / 1048576.0

func setup(client) -> Bench:
	c = client
	return self

func _ready() -> void:
	var Main := preload("res://scripts/main.gd")
	quick = quick or "--bench-quick" in OS.get_cmdline_user_args()
	only = Main.arg("--bench-only")
	if DisplayServer.get_name() != "headless":
		old_vsync = DisplayServer.window_get_vsync_mode()
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	label = Kit.outlined(Kit.label("", 18))
	label.position = Vector2(24, 20)
	layer.add_child(label)
	_run()

func _run() -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	report = {"game": Data.VERSION, "quality": c.opt.get("quality", ""), "view": c.view.radius * 32, "scale": c.opt.scale, "shadows": c.view.shadows,
		"gpu": RenderingServer.get_video_adapter_name(), "driver": RenderingServer.get_current_rendering_driver_name(), "method": RenderingServer.get_current_rendering_method(), "cpu": OS.get_processor_name(), "threads": OS.get_processor_count(),
		"ram_mb": int(OS.get_memory_info().physical / 1048576.0), "system": OS.get_name(), "size": [get_viewport().size.x, get_viewport().size.y], "start_mb": snappedf(memory_mb(), 0.1), "runs": []}
	for i in RUNS.size():
		var r: Array = RUNS[i]
		if only != "" and not only.to_lower() in r[0].to_lower(): continue
		label.text = "Speed test %d of %d: %s\nEsc stops the test" % [i + 1, RUNS.size(), r[0]]
		await _one(r, vp)
		if stop: break
	RenderingServer.viewport_set_measure_render_time(vp, false)
	c.ents.clear()
	if DisplayServer.get_name() != "headless": DisplayServer.window_set_vsync_mode(old_vsync)
	report.peak_mb = report.runs.reduce(func(a, r): return maxf(a, r.memory_mb), 0.0)
	report.stopped = stop
	done.emit(report)

func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		stop = true
		get_viewport().set_input_as_handled()

func _one(r: Array, vp: RID) -> void:
	var v: View = c.view
	var place: Array = PLACES[r[2]]
	var at := preload("res://scripts/main.gd").arg("--bench-at") # `--bench-only City --bench-at 159706,36044` looks at Paris instead
	if r[2] == CITY and at != "": place = Array(at.split_floats(","))
	if r[2] == FOREST: place = _forest(v.core(r[1]), r[1], place)
	var b: int = Data.planet_index[r[1]] if r[1] != "" else -1
	var pos: Array
	c.ents.clear()
	if b >= 0:
		var pl: Dictionary = Data.planets[b]
		v.set_frame(b, [place[0], 100.0, place[1]])
		if pl.kind == "station": pos = [place[0], float(Station.data().floor) + r[3], place[1]]
		else:
			v.time = _noon(pl, place[0])
			pos = [place[0], maxf(v.here().height(int(place[0]), int(place[1])), Space.SEA) + r[3], place[1]]
	else: pos = [-64000.0, 9000.0, 48000.0]
	var t0 := Time.get_ticks_msec()
	# load everything first, so the run measures drawing and streaming apart from the first visit
	var yaw := 0.6
	if quick: RenderingServer.render_loop_enabled = false # software drawing would slow the loading down
	while Time.get_ticks_msec() - t0 < 60000 and not stop:
		_look(b, pos, yaw, r)
		await get_tree().process_frame
		if b < 0:
			if c.view.globes.earth.map and Time.get_ticks_msec() - t0 > 1500: break
			continue
		var s: Dictionary = v.here().stats()
		if not s.busy and s.inflight == 0 and s.gen == 0 and s.lod_inflight == 0 and Time.get_ticks_msec() - t0 > 400: break
	RenderingServer.render_loop_enabled = true
	var load_ms := Time.get_ticks_msec() - t0
	GlobeWorld.tidy_memory()
	if r[6] or r[7]: _crowd(b, pos, r[6], r[7])
	var times: Array[float] = []
	var sum := {"draws": 0.0, "shadow_draws": 0.0, "tris": 0.0, "shadow_tris": 0.0, "script_ms": 0.0, "core_ms": 0.0, "cpu_ms": 0.0, "gpu_ms": 0.0}
	var behind := 0.0
	var frames := 0
	var t := 0.0
	var last := Time.get_ticks_usec()
	var dur: float = r[5]
	var step := dur / 8.0 if quick else 0.0
	while t < dur and not stop:
		var p := pos.duplicate()
		p[0] += r[4] * t
		if b >= 0 and not Space.flat(Data.planets[b]) and r[4] > 0 and r[3] < 1000: # follow the ground softly
			var g := 0.0
			for k in 5: g += maxf(v.here().height(int(p[0] + (k - 1) * 16), int(p[2])), Space.SEA) / 5.0
			p[1] = g + r[3] + (4.0 if r[3] < 10 else 0.0)
		yaw = 0.6 + TAU * t / dur if r[4] == 0.0 else -PI / 2 + sin(t * 0.7) * 0.5
		var c0 := Time.get_ticks_usec()
		_look(b, p, yaw, r)
		sum.core_ms += (Time.get_ticks_usec() - c0) / 1000.0
		if r[6] or r[7]: _crowd(b, pos, r[6], r[7], t)
		c.ents.step(step if quick else minf(0.1, (Time.get_ticks_usec() - last) / 1e6))
		sum.script_ms += (Time.get_ticks_usec() - c0) / 1000.0
		await get_tree().process_frame
		var n := Time.get_ticks_usec()
		times.append((n - last) / 1000.0)
		t += step if quick else (n - last) / 1e6
		last = n
		frames += 1
		var V := RenderingServer
		sum.draws += V.viewport_get_render_info(vp, V.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, V.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		sum.shadow_draws += V.viewport_get_render_info(vp, V.VIEWPORT_RENDER_INFO_TYPE_SHADOW, V.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
		sum.tris += V.viewport_get_render_info(vp, V.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, V.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		sum.shadow_tris += V.viewport_get_render_info(vp, V.VIEWPORT_RENDER_INFO_TYPE_SHADOW, V.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		sum.cpu_ms += V.viewport_get_measured_render_time_cpu(vp) + V.get_frame_setup_time_cpu()
		sum.gpu_ms += V.viewport_get_measured_render_time_gpu(vp)
		if b >= 0: behind = maxf(behind, v.radius * 32 - v.near_r)
	if times.is_empty(): return
	if times.size() > 3: times.pop_front()
	var total: float = times.reduce(func(a, x): return a + x, 0.0)
	times.sort()
	var worst := times.slice(int(times.size() * 0.99))
	var out := {"name": r[0], "fps": snappedf(1000.0 * times.size() / total, 0.1), "low_fps": snappedf(1000.0 * worst.size() / worst.reduce(func(a, x): return a + x, 0.0), 0.1), "worst_ms": snappedf(times[-1], 0.1),
		"load_ms": load_ms, "frames": frames, "behind": int(behind), "memory_mb": snappedf(memory_mb(), 0.1), "video_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0, 0.1)}
	for k in sum: out[k] = snappedf(sum[k] / frames, 0.01) if k.ends_with("ms") else int(sum[k] / frames)
	if b >= 0: out.core = v.here().stats()
	report.runs.append(out)
	print("bench ", JSON.stringify(out))
	var shots := preload("res://scripts/main.gd").arg("--shots")
	if shots != "":
		for i in 4000: # what was forgotten on the way is loaded again
			_look(b, pos, 0.6, r)
			await get_tree().process_frame
			if b < 0: break
			var s: Dictionary = v.here().stats()
			if not s.busy and s.inflight == 0 and s.gen == 0 and s.lod_inflight == 0: break
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(shots.path_join(r[0].to_lower().replace(" ", "_") + ".png"))

## `-- --bench-core`: terrain making and meshing alone, without drawing.
static func core_report() -> void:
	for r in [["plains", "earth", 0], ["hills", "earth", 1], ["coast", "earth", 2], ["oruna", "oruna", 3], ["aeris", "aeris", 7]]:
		var p: Array = PLACES[r[2]]
		var d: Dictionary = Data.make_world(r[1]).survey(int(p[0]) >> 5, int(p[1]) >> 5, 6)
		var o := "%-8s" % r[0]
		for k in d: o += "  %s %.1f" % [k, d[k]]
		print(o)

## `--headless -- --bench-stream`: moves in real time without drawing, to see if loading keeps up and how long each frame's share of it takes.
static func stream_report(host: Node) -> void:
	var v := View.new()
	host.add_child(v)
	var Main := preload("res://scripts/main.gd")
	v.radius = int(Main.arg("--view", "12"))
	for r in [["run", "earth", 1, 3.0, 7.0], ["fly", "earth", 2, 70.0, 90.0]]:
		var place: Array = PLACES[r[2]]
		v.set_frame(Data.planet_index[r[1]], [place[0], 100.0, place[1]])
		var w := v.here()
		var t0 := Time.get_ticks_usec()
		var ms := []
		var full := -1.0
		var low := 1e9
		var t := -999.0
		var last := t0
		while t < 10.0:
			var x: float = place[0] + r[4] * maxf(0.0, t)
			var l := v.loc([x, maxf(w.height(int(x), int(place[1])), Space.SEA) + r[3], place[1]])
			v.cam.transform = Transform3D(Basis(Vector3.UP, -PI / 2), l)
			if absf(l.x) > 1000.0:
				v.set_frame(v.body, [x, 100.0, place[1]])
				l = v.loc([x, l.y, place[1]])
			var a := Time.get_ticks_usec()
			v.render(0.0, l)
			ms.append((Time.get_ticks_usec() - a) / 1000.0)
			await host.get_tree().process_frame
			OS.delay_usec(maxi(0, 16000 - (Time.get_ticks_usec() - a)))
			var n := Time.get_ticks_usec()
			if full < 0 and v.near_r >= v.radius * 32 - 1:
				full = (n - t0) / 1e6
				t = 0.0
				ms.clear()
			elif full >= 0:
				t += (n - last) / 1e6
				low = minf(low, v.near_r)
			elif n - t0 > 60e6: break
			last = n
		ms.sort()
		print("stream %s: first view %.1f s, then nearest gap %d of %d blocks, frame share avg %.2f ms, 99%% %.2f, worst %.2f, blocks %.0f MB, memory %d MB" % [r[0], full, low, v.radius * 32, ms.reduce(func(q, y): return q + y, 0.0) / ms.size(), ms[int(ms.size() * 0.99)], ms[-1], w.stats().block_mb, memory_mb()])

## `--headless -- --bench-server 40`: how long the server thinks about that many players walking on Earth, half of them alone and
## half in one town, with animals around them, and how many bytes about moving things it sends them.
static func server_report(host: Node, n: int) -> void:
	var s: Node = load("res://scripts/server/server.gd").new()
	host.add_child(s)
	s.set_process(false)
	seed(1)
	for i in n:
		var p: Dictionary = s.fresh_player()
		p.merge({"peer": 100 + i, "id": "b%d" % i, "ready": true, "started": true, "b": 0, "pos": [PLACES[1][0] + (i * 700.0 if i % 2 else randf() * 60.0), 0.0, PLACES[1][1] + randf() * 60.0]}, true)
		s.players[p.peer] = p
	var w: GlobeWorld = s.world(0)
	for p in s.players.values():
		p.pos[1] = w.height(int(p.pos[0]), int(p.pos[2])) + 1.0
		for z in range(-3, 4): for x in range(-3, 4): w.request((int(p.pos[0]) >> 5) + x, (int(p.pos[2]) >> 5) + z)
	while w.stats().gen > 0:
		w.poll()
		await host.get_tree().process_frame
	for i in 3000: s.boxes["0:%d:1:1" % i] = {"type": "furnace" if i % 3 == 0 else "chest", "slots": [null, null, null], "burn": 0.0, "prog": 0.0}
	for i in 100: s.part("creatures").herd(0, 0.2)
	var t := {"animals": 0.0, "sending": 0.0, "furnaces": 0.0}
	var bytes := 0
	var a := Time.get_ticks_usec()
	for sec in 10:
		for q in 5:
			a = Time.get_ticks_usec()
			s.ticks += 1
			s.part("creatures").herd(0, 0.2)
			t.animals += (Time.get_ticks_usec() - a) / 1000.0
			for r in 3:
				a = Time.get_ticks_usec()
				var all: Array = s.states()
				t.sending += (Time.get_ticks_usec() - a) / 1000.0
				for e in all: bytes += var_to_bytes(e[1]).size()
		for q in 2:
			a = Time.get_ticks_usec()
			s._slow(0.5)
			while not s.later.is_empty(): s.later.pop_front()[1].call()
			t.furnaces += (Time.get_ticks_usec() - a) / 1000.0
	print("server with %d players and %d animals: per second %.1f ms animals, %.1f ms who sees what, %.1f ms slow things; %.1f KB sent to each player; memory %d MB" % [n, s.beasts[0].size(), t.animals / 10, t.sending / 10, t.furnaces / 10, bytes / 10240.0 / n, memory_mb()])

## The middle of the wood closest to a place, on any version of the terrain.
static func _forest(w: GlobeWorld, id: String, at: Array) -> Array:
	for r in range(0, 400):
		for i in maxi(1, r * 6):
			var a := TAU * i / maxi(1, r * 6)
			var p := [at[0] + cos(a) * r * 96.0, at[1] + sin(a) * r * 96.0]
			var all := true
			for q in [[0, 0], [80, 0], [-80, 0], [0, 80], [0, -80]]:
				var x := int(p[0]) + int(q[0]); var z := int(p[1]) + int(q[1])
				all = all and String(Data.biome_info(id, w.biome(x, z)).get("id", "")).ends_with("forest") and w.height(x, z) > Space.SEA + 1
			if all: return p
	return at

static func _noon(pl: Dictionary, x: float) -> float:
	var day := float(pl.day_minutes) * 60.0
	return fposmod(0.42 - Space.local_time(pl, x, 0.0), 1.0) * day

func _look(b: int, p: Array, yaw: float, r: Array) -> void:
	var v: View = c.view
	v.set_frame(b, p) if b < 0 or absf(p[0] - v.ox) > 1000.0 else null
	var l := v.loc(p)
	var pitch := -0.12 if r[3] < 1000 else -0.55
	v.cam.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch), l)
	if b < 0:
		var to := Space.diff(Space.POS.earth, p).normalized()
		v.cam.transform.basis = Basis.looking_at(to, Vector3.UP) * Basis(Vector3.UP, 0.25)
	v.cam.fov = c.opt.fov
	v.underwater = false
	v.render(0.0 if quick else STEP, l)

func _crowd(b: int, at: Array, beasts: int, people: int, t := 0.0) -> void:
	var w: GlobeWorld = c.view.core(Data.planets[b].id)
	var spot := func(i: int, n: int, r: float) -> Array:
		var a := TAU * i / n + t * 0.05
		var x: float = at[0] + cos(a) * r
		var z: float = at[2] + sin(a) * r
		return [x, w.top_y(int(floor(x)), int(floor(z))) + 1.0, z, -a]
	var pl := []
	var an := []
	for i in people:
		if not c.ents.people.has(-10 - i): c.ents.who({"peer": -10 - i, "name": "Player %d" % (i + 1), "tag": "", "skin": PackedByteArray(), "head": "", "body": "", "back": ""})
		var s: Array = spot.call(i, people, 7.0 + i % 3 * 3)
		pl.append([-10 - i, b, s[0], s[1], s[2], s[3], 0.0, 1, "", "", [], false, s[3], 0])
	for i in beasts:
		var s: Array = spot.call(i, beasts, 14.0 + i % 4 * 6)
		an.append([-100 - i, i % Data.animals.size(), s[0], s[1], s[2], s[3], 0.0])
	c.ents.states([c.view.time, pl, an])

# ------------------------------------------------------------------ results
## The level that would suit this computer better, or "".
static func advice(r: Dictionary) -> String:
	var worst := slowest(r)
	var i := Quality.NAMES.find(r.quality)
	if i < 0 or r.stopped or r.runs.is_empty(): return ""
	if worst < 40.0 and i > 0: return Quality.NAMES[i - 1]
	if worst > 130.0 and i < 3: return Quality.NAMES[i + 1]
	return ""

static func slowest(r: Dictionary) -> float: return r.runs.reduce(func(a, x): return minf(a, minf(x.fps, x.low_fps * 1.6)), 1e9)

static func verdict(r: Dictionary) -> String:
	if r.stopped: return "Stopped early."
	match advice(r):
		"low": return "This level is heavy for this computer. Low should run better."
		"medium": return "Medium should suit this computer better."
		"high": return "This computer can handle High."
		"ultra": return "This computer can handle Ultra."
	if slowest(r) < 40.0: return "Not smooth yet. Turn down the picture sharpness first, then the view distance."
	return "These settings suit this computer."

## A short plain text a player can read or paste into a chat.
static func text(r: Dictionary) -> String:
	var o := "Globe %s speed test, %s quality\n%s, %s (%s)\n%s, %d threads, %d MB memory\nPicture %d x %d at %d%%, view distance %d blocks, shadows %s\n\n" % [r.game, r.quality if r.quality else "own", r.system, r.gpu, r.driver, r.cpu, r.threads, r.ram_mb, r.size[0], r.size[1], roundi(r.scale * 100), r.view, "on" if r.shadows else "off"]
	for x in r.runs: o += "%s: %d fps, slowest 1%% %d fps, graphics %.1f ms, processor %.1f ms, %d MB\n" % [x.name, roundi(x.fps), roundi(x.low_fps), x.gpu_ms, x.cpu_ms + x.script_ms, x.memory_mb]
	return o + ("\nStopped early." if r.stopped else "")
