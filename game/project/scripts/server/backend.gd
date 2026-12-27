class_name Backend
extends Node
## Talks to the launcher's backend (see launcher/LAUNCHER_API.md). Without an address the server runs alone.

var server
var url := OS.get_environment("GLOBE_BACKEND_URL").trim_suffix("/")
var key := OS.get_environment("GLOBE_SERVER_KEY")
var active := url != "" and key != ""
var queue: Array = [] ## [method, path, body]
var busy := false
var beat := 14.0 ## the first heartbeat goes out right away
var sums := 0.0
var tiles := {} ## "world:x:z" -> time last sent
var want := {} ## world -> {Vector2i: true}

func _ready() -> void:
	if not active: return
	for p in Data.planets:
		if p.kind == "belt": continue # the launcher does not know them yet
		queue.append([HTTPClient.METHOD_PUT, "/v1/server/worlds/" + p.id, {"name": p.name, "width": p.width, "depth": p.depth, "wraps_x": not Space.flat(p), "order": p.index + 1}])
	var bodies := []
	for p in Data.planets:
		if p.kind == "belt": continue
		var o := {"id": p.id, "name": p.name, "kind": p.kind, "parent": p.get("parent"), "radius": float(p.get("radius", 60.0)), "pos": Space.POS[p.id], "day_minutes": p.day_minutes}
		if p.breathable and not Space.flat(p): o.air = p.sky.day
		bodies.append(o)
	queue.append([HTTPClient.METHOD_PUT, "/v1/server/universe", {"sun": [Space.SUN.x, Space.SUN.y, Space.SUN.z], "bodies": bodies}])
	_orbits.call_deferred()

## Launchers get it with every sign-in pass, and the game then accepts only a server that has the key for it.
func tell_certificate(pem: String) -> void:
	if active: queue.push_front([HTTPClient.METHOD_PUT, "/v1/server/cert", {"pem": pem}])

## Pictures of every world from space for the launcher: the ground, made again only when the terrain changes,
## and what shines on it at night, at most every few minutes and only when lights were placed or removed.
const LOOK_EVERY := 240.0
var skies := {} ## body -> packed GlobeWorld.sky_image
func _orbits() -> void:
	while true:
		for b in Data.planets.size():
			var p: Dictionary = Data.planets[b]
			if Space.flat(p): continue
			var placed: PackedInt32Array = server.lights.pack(b, server.lights.cells[b].keys())
			placed.sort()
			var land: String = Data.content_hash + url
			var marks := {"orbit": land, "glow": land + str(hash(placed))}
			for kind in marks:
				if server.store.meta(kind + "_" + p.id) == marks[kind]: continue
				var box := []
				var had: PackedByteArray = skies.get(b, PackedByteArray())
				var w: GlobeWorld = Data.make_world(p.id) if had.is_empty() else null
				var job := WorkerThreadPool.add_task(func():
					var size := NightLights.W * NightLights.H * 6
					var sky := w.sky_image(NightLights.W, NightLights.H) if w else had.decompress(size, FileAccess.COMPRESSION_ZSTD)
					box.append(NightLights.ground_png(sky) if kind == "orbit" else NightLights.glow_png(sky, placed))
					box.append(sky.compress(FileAccess.COMPRESSION_ZSTD) if w else had))
				while not WorkerThreadPool.is_task_completed(job): await get_tree().process_frame
				WorkerThreadPool.wait_for_task_completion(job)
				skies[b] = box[1]
				var r := await call_api(HTTPClient.METHOD_PUT, "/v1/server/worlds/%s/%s" % [p.id, kind], box[0])
				if r[0] >= 200 and r[0] < 300: server.store.set_meta_value(kind + "_" + p.id, marks[kind])
		await get_tree().create_timer(LOOK_EVERY).timeout

func call_api(method: int, path: String, body: Variant) -> Array: # [status, dictionary]
	var h := HTTPRequest.new()
	h.timeout = 10.0
	add_child(h)
	var auth := "Authorization: Bearer " + key
	var e: int
	if body is PackedByteArray: e = h.request_raw(url + path, [auth, "Content-Type: image/png"], method, body)
	else: e = h.request(url + path, [auth, "Content-Type: application/json"], method, JSON.stringify(body))
	if e != OK:
		h.queue_free()
		return [0, {}]
	var r: Array = await h.request_completed
	h.queue_free()
	var j = JSON.parse_string((r[3] as PackedByteArray).get_string_from_utf8()) if r[0] == HTTPRequest.RESULT_SUCCESS and not r[3].is_empty() else null
	return [r[1] if r[0] == HTTPRequest.RESULT_SUCCESS else 0, j if j is Dictionary else {}]

func redeem(token: String) -> Dictionary:
	if token == "" or token.length() > 4096: return {"error": "Start Globe from the launcher to join this server."}
	var r := await call_api(HTTPClient.METHOD_POST, "/v1/server/redeem", {"token": token})
	if r[0] == 200 and r[1].has("player_id") and r[1].has("username"):
		return {"player_id": str(r[1].player_id), "username": str(r[1].username), "role": str(r[1].get("role", "player"))}
	if r[0] == 403: return {"error": "This account is banned."}
	if r[0] == 401: return {"error": "Your sign-in has expired. Start Globe from the launcher again."}
	return {"error": "Sign-in is not available right now. Try again in a minute."}

func _process(dt: float) -> void:
	if not active: return
	beat += dt
	sums += dt
	if beat > 15.0:
		beat = 0.0
		_land()
		push(HTTPClient.METHOD_POST, "/v1/server/heartbeat", {"players": server.by_id.size(), "max_players": server.max_players, "build": int(OS.get_environment("GLOBE_BUILD")), "time": server.time})
	if sums > 30.0:
		sums = 0.0
		for p in server.by_id.values(): summary(p)
	for w in want.keys():
		if want[w].is_empty() or queue.size() > 50: continue
		var gw: GlobeWorld = server.worlds[Data.planet_index[w]]
		var out := []
		for c in want[w].keys().slice(0, 32):
			want[w].erase(c)
			out.append({"x": c.x, "z": c.y, "rgb": Marshalls.raw_to_base64(gw.map_tile(c.x, c.y))})
		push(HTTPClient.METHOD_POST, "/v1/server/worlds/%s/tiles" % w, {"tiles": out})
	if not busy and not queue.is_empty(): _pump()

func _pump() -> void:
	busy = true
	var q: Array = queue[0]
	var r := await call_api(q[0], q[1], q[2])
	if r[0] >= 200 and r[0] < 500: queue.pop_front() # sent, or refused for good
	else:
		if queue.size() > 2000:
			queue = queue.slice(1000)
			told.clear() # land may have been among what was dropped
			named = false
		await get_tree().create_timer(5.0).timeout
	busy = false

func push(method: int, path: String, body: Dictionary) -> void:
	if active: queue.append([method, path, body])

func discovered(p: Dictionary, w: String, cells: Array) -> void:
	if not active: return
	var c := []
	for k in cells:
		var v := Vector2i(int(k) >> 16, int(k) & 65535)
		c.append([v.x, v.y])
		var t := "%s:%d:%d" % [w, v.x, v.y]
		if Time.get_ticks_msec() - tiles.get(t, -1000000) > 60000:
			tiles[t] = Time.get_ticks_msec()
			if not want.has(w): want[w] = {}
			want[w][v] = true
	push(HTTPClient.METHOD_POST, "/v1/server/players/%s/discoveries" % p.id.uri_encode(), {"world": w, "cells": c, "places": []})

func place(p: Dictionary, k: String, title: String, kind: String) -> void:
	if not active or p.b < 0: return
	push(HTTPClient.METHOD_POST, "/v1/server/players/%s/discoveries" % p.id.uri_encode(), {"world": Data.planets[p.b].id, "cells": [], "places": [{"id": k.replace(":", "_"), "name": title, "kind": kind, "x": int(p.pos[0]), "z": int(p.pos[2])}]})

func summary(p: Dictionary) -> void:
	if not active: return
	var d := {"ship": server.yard.aloft.report(p), "credits": p.credits, "nation": server.nations.all[p.nation].name if server.nations.all.has(p.nation) else "", "nation_id": p.nation, "playtime_s": int(p.played)}
	var bed: Dictionary = server.part("home").mine(p).get("bed", {})
	d.bed = null if bed.is_empty() else {"world": Data.planets[bed.b].id, "x": int(bed.x), "z": int(bed.z)}
	if p.b >= 0: d.merge({"world": Data.planets[p.b].id, "x": int(p.pos[0]), "z": int(p.pos[2])})
	push(HTTPClient.METHOD_PUT, "/v1/server/players/%s/summary" % p.id.uri_encode(), d)

## Land for the launcher's map: each holder whole, and only when something about them changed. The backend shows a
## player only what they have discovered.
const PLOT_COLOR := "#e8923c" ## somebody's own plot, as on the map in the game
var told := {} ## holder -> hash of what was sent last
var named := false ## the backend knows who still has land
func _land() -> void:
	var L: Plots = server.nations.plots
	var parts := {} ## holder -> {world id: [[x, z, quarters]]}, from plots that several share
	for b in L.odd.size():
		for k in L.odd[b]:
			var q := {}
			for i in 4: if L.odd[b][k][i] != "": q[L.odd[b][k][i]] = q.get(L.odd[b][k][i], 0) | 1 << i
			for o in q: parts.get_or_add(o, {}).get_or_add(Data.planets[b].id, []).append([Plots.px(k), Plots.pz(k), q[o]])
	var now := {}
	for o in L.own: now[o] = true
	for o in parts: now[o] = true
	if not named: push(HTTPClient.METHOD_PUT, "/v1/server/land", {"holders": now.keys()})
	named = true
	for o in told.keys():
		if now.has(o): continue
		told.erase(o)
		push(HTTPClient.METHOD_PUT, "/v1/server/land/" + o.uri_encode(), {"name": "-", "color": PLOT_COLOR, "land": {}})
	for o in now:
		var r: Dictionary = server.access.rec(o)
		var e: Dictionary = Crest.of(r) if Plots.is_nation(o) else {}
		var h := hash([L.own.get(o, {}), parts.get(o, {}), server.access.title(o), e])
		if told.get(o) == h: continue
		told[o] = h
		var land: Dictionary = parts.get(o, {}).duplicate(true)
		for w in L.own.get(o, {}): for k in L.own[o][w]: land.get_or_add(w, []).append([Plots.px(k), Plots.pz(k), 15])
		var d := {"name": server.access.title(o), "color": PLOT_COLOR, "land": land}
		if not e.is_empty(): d.merge({"color": "#" + Crest.color(e.a).to_html(false), "emblem": _picture(e)}, true)
		push(HTTPClient.METHOD_PUT, "/v1/server/land/" + o.uri_encode(), d)

func _picture(e: Dictionary) -> Array: ## the emblem, one line of colours for each row
	var img := Image.create(Crest.SIDE, Crest.SIDE, false, Image.FORMAT_RGBA8)
	Crest.paint(img, Rect2i(0, 0, Crest.SIDE, Crest.SIDE), e.shape, e.a, e.b)
	var out := []
	for y in Crest.SIDE:
		var row := ""
		for x in Crest.SIDE: row += img.get_pixel(x, y).to_html(false) if img.get_pixel(x, y).a > 0.5 else "------"
		out.append(row)
	return out
