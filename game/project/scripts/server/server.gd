extends Node
## The dedicated server. It owns the world, the players' things, nations and money, and saves by itself.

const SAVE_EVERY := 2.0 ## a sudden stop loses at most this many seconds
const VIEW := 3 ## columns kept loaded around each player on the server
const FEW := 60 ## up to so many players. With more it is one less: a third less land to make and half of the memory
const SEND_VIEW := 25 ## columns around a player whose edits they are sent

var store := Store.new()
var nations: Nations
var friends: Friends
var access: Access ## who may do what where: CONTRACTS.md section 11
var commands: Commands
var loot: Loot
var lights: NightLights ## what players built, as seen from space at night
var backend: Backend
var yard: ShipServer ## ships: placing, calling, boarding
var station: StationServer ## landing pads, storage hangar, transit
var framers: Array = [] ## parts with something to do every frame
var named := {} ## name -> part
var parts: Array = [] ## features in their own files, see part.gd
var worlds: Array = [] ## by planet index, made on first visit
var versions := [] ## by planet index: {column: how often it changed}. Players hold the version they were last sent.
var changes := 0 ## all changes so far
var players := {} ## peer -> player
var by_id := {} ## player id -> player, only those online
var ships := {}
var boxes := {} ## "body:x:y:z" -> chest, furnace
var lit := {} ## furnace -> does it smelt right now
var fires := {} ## the furnaces that may be working; all others cost nothing
var beasts := {} ## planet index -> {id: animal}
var dirty := {} ## [kind, id] pairs to save, as "kind|id"
var unsaved := {} ## [planet index, column] changed since the last save that worked
var late := {} ## player id -> players who left and are not on the disk yet
var unseen := {} ## peer -> true: only others in here see them, such as those who watch a game
var ledger := [] ## payments since the last save that worked
var save_fails := 0 ## in a row
var save_again := 0 ## when to try again after a failed save
var saved_at := 0 ## when the last save worked
var time := 300.0
var sky := "" ## weather chosen by an admin, "" leaves it to Weather
var sky_until := 0.0
var next_id := 1
var turn := 0 ## counts what is sent about moving things
var ticks := 0 ## counts the steps of water and animals
var told := 0
var walked := 0 ## counts how often all animals had their turn
var dev := true
var admins: Array = []
var log_lines: Array = []
var max_players := 300
var acc := {"state": 0.0, "tick": 0.0, "half": 0.0, "sec": 0.0, "save": 0.0, "regrow": 0.0, "day": 0.0, "tidy": 0.0}
var stdin_thread: Thread
var stdin_lines: Array = []
var stdin_lock := Mutex.new()
var closing := false
var managed := false ## started by the server program (server/), which makes the backups and stops us by closing stdin
var land: Land
var nearby: Nearby ## who is close to a place
var regrow_every := 60.0 * float(Data.read_json("crash_sites").starter_ring.regrow_minutes) ## seconds
var until_empty := false
var alone := 0
var visited := false

func _ready() -> void:
	Engine.max_fps = 60
	get_tree().auto_accept_quit = false
	GlobeWorld.set_share(maxi(1, int(preload("res://scripts/main.gd").arg("--share", "1"))))
	var Main := preload("res://scripts/main.gd")
	var port := int(Main.arg("--port", str(Net.PORT)))
	var id := Main.arg("--id", "main")
	# Worlds live outside the game folder, so an update can never touch them. Early builds saved beside the game: keep using such a world.
	var beside := OS.get_executable_path().get_base_dir().path_join("server_data")
	var folder := Main.arg("--data", beside if FileAccess.file_exists(beside.path_join("world.db")) else OS.get_user_data_dir().path_join("server").path_join(id))
	max_players = int(Main.arg("--max-players", "300"))
	if Main.arg("--admin") != "": admins.append(Main.arg("--admin").to_lower())
	managed = "--managed" in OS.get_cmdline_user_args()
	if not store.open(folder, not managed):
		say("Could not open the save in %s. %s" % [folder, store.problem.message])
		print("GLOBE-ERROR " + JSON.stringify(store.problem))
		get_tree().quit(3)
		return
	for n in store.notes: say(n)
	land = store.land
	saved_at = int(Time.get_unix_time_from_system())
	worlds.resize(Data.planets.size())
	for i in worlds.size(): versions.append({})
	time = float(store.meta("time", "300"))
	next_id = int(store.meta("next_id", "1"))
	ships = store.things("ship")
	boxes = store.things("box")
	for k in boxes: if boxes[k].type == "furnace": fires[k] = true
	nations = Nations.new(self)
	friends = Friends.new(self)
	commands = Commands.new(self)
	yard = ShipServer.new(self)
	station = StationServer.new(self)
	yard.aloft.start()
	nearby = Nearby.new(self)
	loot = Loot.new(self)
	lights = NightLights.new(self)
	parts = ServerPart.all(self)
	framers = having("frame")
	for q in parts: q.start()
	backend = Backend.new()
	backend.server = self
	add_child(backend)
	dev = not backend.active
	Net.server = self
	Race.road(0, 0, 0) # reads the courses now and not when the first block is broken
	var secret: TLSOptions = null
	if backend.active or "--encrypt" in OS.get_cmdline_user_args():
		secret = Net.certificate(folder)
		if secret == null:
			say("Could not write the key for encrypted connections to %s." % folder)
			get_tree().quit(1)
			return
		backend.tell_certificate(FileAccess.get_file_as_string(folder.path_join("connection.crt")))
	var e := Net.host(port, max_players, secret)
	if e != OK:
		say("Could not open port %d (error %d). Is another server running?" % [port, e])
		get_tree().quit(1)
		return
	var room := GlobeWorld.network_room(port, 4 << 20)
	if room >= 0 and room < 1 << 20 and max_players > 60 and managed:
		say("This computer keeps only %d KB of what players send. With many of them some will wait long or lose the connection. Run once as administrator: sysctl -w net.core.rmem_max=4194304 net.core.wmem_max=4194304" % (room / 1024))
	multiplayer.peer_connected.connect(_on_join)
	multiplayer.peer_disconnected.connect(_on_leave)
	say("Globe server %s ready on port %d, %s, saving to %s" % [Data.VERSION, port, "local names" if dev else "launcher sign-in", folder])
	if Meter.print_it: print("PACE %.2f" % Meter.pace())
	until_empty = "--until-empty" in OS.get_cmdline_user_args()
	if managed or "--stdin" in OS.get_cmdline_user_args():
		stdin_thread = Thread.new()
		stdin_thread.start(_read_stdin)

func _read_stdin() -> void:
	while not closing:
		var l := OS.read_string_from_stdin(1024)
		if l == "":
			if managed: stop.call_deferred()
			break
		stdin_lock.lock()
		stdin_lines.append(l.strip_edges())
		stdin_lock.unlock()
		if l.strip_edges() == "stop" and not managed: break # waiting for another line would keep the program from ending

func say(t: String) -> void:
	var line := "[%s] %s" % [Time.get_time_string_from_system(), t]
	print(line)
	log_lines.append(line)
	if log_lines.size() > 400: log_lines.pop_front()
	for p in players.values():
		if p.get("console", false): send(p, "log", line)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: stop()

func stop() -> void:
	if closing: return
	closing = true
	land.finish(self)
	save_all(true)
	for i in 5: # a full disk may just need a moment
		if save_fails == 0: break
		await get_tree().create_timer(2.0).timeout
		save_all(true)
	for p in players.values(): send(p, "kick", "The server is closing. Your progress is saved." if save_fails == 0 else "The server is closing.")
	Net.deliver_all()
	say("Saved. Goodbye." if save_fails == 0 else "Closing WITHOUT saving the changes since %s: %s" % [Time.get_datetime_string_from_unix_time(saved_at, true), store.trouble])
	await get_tree().create_timer(0.4).timeout
	if sharing >= 0: _hand_out()
	Net.leave()
	settle_save()
	store.db.close()
	get_tree().quit(0 if save_fails == 0 else 6)

# ------------------------------------------------------------------ sending
func send(p: Dictionary, kind: String, data: Variant = null) -> void:
	if not players.has(p.peer): return
	if not p.ready: # perhaps an older game that has to be told so
		Net._s_msg.rpc_id(p.peer, kind, data)
		return
	var m := var_to_bytes([kind, data])
	Net.post(p.peer, m)
	Meter.count(kind, m.size())
## The same for several, packed once. to: numbers of players (peer).
func send_to(to: Variant, kind: String, data: Variant) -> void:
	if to.is_empty(): return
	var m := var_to_bytes([kind, data])
	Meter.count(kind, m.size(), Net.post_many(PackedInt32Array(to), m))
func tell(p: Dictionary, text: String, color := "") -> void: send(p, "chat", ["", text, color])
func broadcast(kind: String, data: Variant) -> void:
	send_to(players.keys(), kind, data)
## An admin's weather, the same everywhere, for ten minutes.
func set_sky(kind: String) -> void:
	sky = kind
	sky_until = time + 600.0
	broadcast("sky", sky)
func announce(text: String, color := "") -> void:
	say(text)
	broadcast("chat", ["", text, color])
func record(kind: String, text: String) -> void:
	store.db.query("INSERT INTO history(at, kind, text) VALUES(?,?,?)", [int(Time.get_unix_time_from_system()), kind, text])

func world(b: int) -> GlobeWorld:
	if worlds[b] == null:
		var id: String = Data.planets[b].id
		var w := Data.make_world(id)
		for r in store.db.query("SELECT cx, cz, data FROM chunks WHERE body=?", [id]):
			w.apply_edits(int(r.cx), int(r.cz), (r.data as PackedByteArray).to_int32_array(), true)
			versions[b][Vector2i(int(r.cx), int(r.cz))] = 1
		land.load_into(w, id)
		worlds[b] = w
		beasts[b] = {}
	return worlds[b]

## This body is another one from now on, with nothing in it: every change that was made there is dropped. See part_rocks.gd.
func forget_body(b: int) -> void:
	settle_save()
	worlds[b] = null
	versions[b] = {}
	held.erase(b)
	changes += 1
	for u in unsaved.keys(): if u[0] == b: unsaved.erase(u)
	for p in players.values(): for k in p.sent.keys(): if k[0] == b: p.sent.erase(k)
	store.begin()
	store.clear_land("body=?", [Data.planets[b].id])
	store.commit()

func mark(kind: String, id: String) -> void: dirty[kind + "|" + id] = true
func new_id() -> String:
	next_id += 1
	return str(next_id)

# ------------------------------------------------------------------ saving
## Everything goes to the disk in one step or not at all. If it fails (a full disk, say), all of it stays in
## memory and is tried again, so nothing is half saved or forgotten.
## What is written is how everything was in this one moment. The writing itself is done by a thread, and _process() asks how it
## went. Only save_all(true) waits for that.
var going := {} ## what the save holds that is being written, {} when there is none
func save_all(everything := false) -> bool:
	if everything: settle_save()
	elif not going.is_empty() or Time.get_ticks_msec() < save_again: return false
	var t0 := Time.get_ticks_usec()
	for b in worlds.size():
		if worlds[b] == null: continue
		var d: PackedInt32Array = worlds[b].take_dirty()
		for i in range(0, d.size(), 2): unsaved[[b, Vector2i(d[i], d[i + 1])]] = true
	var t := Meter.now()
	store.gather()
	for u in unsaved:
		var w: GlobeWorld = worlds[u[0]]
		var body: String = Data.planets[u[0]].id
		var k: Vector2i = u[1]
		var e := w.get_edits(k.x, k.y, true)
		if e.is_empty(): store.clear_land("body=? AND cx=? AND cz=?", [body, k.x, k.y])
		else:
			store.write("INSERT INTO chunks VALUES(?,?,?,?) ON CONFLICT(body,cx,cz) DO UPDATE SET data=excluded.data", [body, k.x, k.y, e.to_byte_array()])
			land.save_column(w, body, k)
	land.save_fresh()
	Meter.add("  saving land", t)
	var now := Time.get_ticks_msec()
	t = Meter.now()
	var who := players.values().filter(func(p): return p.ready and (everything or p.dirty))
	if not everything: # those who only walked, a few at a time
		var walked := players.values().filter(func(p): return p.ready and not p.dirty and p.moved and now - p.wrote > MOVED_EVERY)
		walked.sort_custom(func(a, b): return a.wrote < b.wrote)
		who.append_array(walked.slice(0, 2 + players.size() / 7))
	who.append_array(late.values())
	for p in who: save_player(p)
	Meter.add("  saving players", t)
	t = Meter.now()
	for k in dirty:
		var kind: String = k.get_slice("|", 0)
		var id: String = k.get_slice("|", 1)
		var v = null
		match kind:
			"ship": v = ships.get(id)
			"box": v = boxes.get(id)
			"nation": v = nations.all.get(id)
			"friend": v = friends.all.get(id)
			"claim": v = nations.claims.get(id)
			_: for q in parts: if q.kinds().has(kind): v = q.kinds()[kind].get(id)
		if v == null: store.drop(kind, id)
		else: store.put(kind, id, v)
	for l in ledger: store.write("INSERT INTO ledger(at, src, dst, amount, why) VALUES(?,?,?,?,?)", l)
	store.set_meta_value("time", str(time))
	store.set_meta_value("next_id", str(next_id))
	Meter.add("  saving things", t)
	going = {"unsaved": unsaved, "dirty": dirty, "late": late.duplicate(), "ledger": ledger, "who": who, "time": int(Time.get_unix_time_from_system()), "sent": false}
	unsaved = {}
	dirty = {}
	ledger = []
	for p in who:
		p.dirty = false
		p.moved = false
		p.wrote = now
	var n: int = going.unsaved.size() + going.dirty.size()
	if n > 400 or Time.get_ticks_usec() - t0 > 50000: say("Autosave: %d changed parts, %.1f ms" % [n, (Time.get_ticks_usec() - t0) / 1000.0])
	return _save_on(true) if everything else true

## The save goes on: first the last pieces of ground it needs, then the thread, then what became of it.
func _save_on(wait := false) -> bool:
	if not going.sent:
		if not land.ready(self, wait): return false
		going.sent = true
		store.send()
	var how := store.sent(wait)
	if how < 2: return false
	var g := going
	going = {}
	if how == 3:
		unsaved.merge(g.unsaved)
		dirty.merge(g.dirty)
		ledger = g.ledger + ledger
		land.failed()
		for p in g.who:
			loot.failed(p)
			p.dirty = true
		_save_failed()
		return false
	land.saved(g.unsaved.keys().map(func(u): return [Data.planets[u[0]].id, u[1]]))
	for id in g.late: if is_same(late.get(id), g.late[id]): late.erase(id)
	for p in g.who: loot.saved(p)
	saved_at = g.time
	if save_fails > 0:
		save_fails = 0
		_alarm("Saving works again. Everything is saved.")
	return true

## Whoever changes the save directly lets the one that is being written end first.
func settle_save() -> void: if not going.is_empty(): _save_on(true)

func _save_failed() -> void:
	save_fails += 1
	save_again = Time.get_ticks_msec() + 5000
	if save_fails == 1 or save_fails % 60 == 0:
		_alarm("The server can't save right now (%s). New progress is only in memory until this is fixed. Is the disk full?" % store.trouble)

func _alarm(text: String) -> void:
	say(text)
	for p in players.values(): if p.ready and p.role == "admin": tell(p, text, "#ffb4a8")

const MOVED_EVERY := 15000 ## where somebody walked is worth less than what they own, and costs as much to save
const KEEP := ["id", "name", "role", "b", "pos", "yaw", "hp", "food", "inv", "credits", "tut", "tut_n", "mode", "spawn", "nation", "skin", "disc", "seen", "started", "day", "sold", "played", "site", "ship", "ground", "recall", "seat", "more"]
func save_player(p: Dictionary) -> void:
	yard.aloft.note(p)
	loot.save(p)
	store.write("INSERT INTO players VALUES(?,?,?,?) ON CONFLICT(id) DO UPDATE SET name=excluded.name, data=excluded.data, updated=excluded.updated", [p.id, p.name, player_pieces(p), int(Time.get_unix_time_from_system())])

const BIG := ["skin", "disc", "seen", "more"] ## long and seldom different: their text is kept
## Reads back like var_to_str() of a dictionary with everything in KEEP, and is ten times faster.
static func player_text(p: Dictionary) -> String: return "".join(player_pieces(p))
static func player_pieces(p: Dictionary) -> PackedStringArray: ## the long ones are not copied: whoever writes the text puts it together
	var out := PackedStringArray()
	for k in KEEP:
		var text := ""
		if k in BIG:
			var h := [hash(p[k]), p[k].size()]
			if not p.has("texts"): p.texts = {}
			if p.texts.get(k, [null])[0] != h: p.texts[k] = [h, var_to_str(p[k])]
			text = p.texts[k][1]
		else: text = var_to_str(p[k])
		out.append(("{\n\"" if out.is_empty() else ",\n\"") + k + "\": ")
		out.append(text)
	out.append("\n}")
	return out

func fresh_player() -> Dictionary:
	var inv := []
	inv.resize(Game.EQUIP)
	return {"id": "", "name": "", "role": "player", "b": 0, "pos": [0.0, 200.0, 0.0], "yaw": 0.0, "hp": 20.0, "food": 20.0, "inv": inv, "credits": int(Data.rules.starting_credits),
		"tut": 0, "tut_n": 0, "mode": "survival", "spawn": {}, "nation": "", "skin": PackedByteArray(), "disc": {}, "seen": {}, "started": false, "day": 0, "sold": 0, "played": 0.0, "site": -1, "ship": "", "ground": Land.current(), "seat": {}, "more": {},
		# not saved
		"peer": 0, "ready": false, "dirty": true, "moved": false, "wrote": 0, "land": {}, "land_at": [], "pitch": 0.0, "body_yaw": 0.0, "swings": 0, "anim": 0, "slot": 0, "veh": "", "q": [0.0, 0.0, 0.0, 1.0], "air": 1.0, "box": "", "seq": 0, "last": 0, "brk": 0, "struck": 0, "hit": 0, "sent": {}, "sent_at": [], "inv_dirty": true, "stat_dirty": true, "fly": false, "hurt": 0, "console": false, "burst": 0.0, "recall": 0, "back": {},
		"awake": 0, "loot": {}, "loot_new": {}, "loot_going": {}, "loot_shown": -1} # kept in their own table

# ------------------------------------------------------------------ joining
func _on_join(peer: int) -> void:
	var p := fresh_player()
	p.peer = peer
	players[peer] = p
	get_tree().create_timer(40.0).timeout.connect(func(): if players.has(peer) and not players[peer].ready and players[peer].id == "": Net.peer.disconnect_peer(peer))

func refuse(p: Dictionary, why: String) -> void:
	send(p, "kick", why)
	say("Refused %s: %s" % [p.name if p.name else str(p.peer), why])
	var peer: int = p.peer
	get_tree().create_timer(0.5).timeout.connect(func(): if peer in multiplayer.get_peers(): Net.peer.disconnect_peer(peer))

func hello(p: Dictionary, a: Dictionary) -> void:
	if p.id != "": return
	if int(a.get("protocol", 0)) != Data.PROTOCOL or a.get("hash", "") != Data.content_hash:
		refuse(p, "Update needed: a new version of Globe is out. Close the game and press Play in the launcher again.")
		return
	var who := {}
	if dev:
		var n := Game.clean_name(str(a.get("name", "")), 2, 20)
		if n == "":
			refuse(p, "Choose a name with 2 to 20 letters.")
			return
		var local: bool = Net.peer.address(p.peer) in ["127.0.0.1", "::1", "0:0:0:0:0:0:0:1", "::ffff:127.0.0.1"]
		who = {"player_id": "local_" + n.to_lower().validate_filename(), "username": n, "role": "admin" if local or n.to_lower() in admins else "player"}
	else:
		p.id = "checking"
		who = await backend.redeem(str(a.get("token", "")))
		if not players.has(p.peer): return
		p.id = ""
		if who.has("error"):
			refuse(p, who.error)
			return
	p.id = "at the door"
	door.append([p, a, who])

## After a restart everybody comes back at once. So they are let in one after the other, between the frames of those who play already.
var door := [] ## [player, what their game said, who they are]
const DOOR := 8000 ## microseconds of a frame for this
func _let_in() -> void:
	var t := Meter.now()
	while not door.is_empty() and Meter.now() - t < DOOR:
		var l: Array = door.pop_front()
		l[0].id = ""
		if players.get(l[0].peer) == l[0]: _enter(l[0], l[1], l[2])
	Meter.add("> joining", t)

func _enter(p: Dictionary, a: Dictionary, who: Dictionary) -> void:
	if by_id.has(who.player_id):
		refuse(by_id[who.player_id], "You joined from another window.")
		_on_leave(by_id[who.player_id].peer)
	var ban := store.db.query("SELECT reason FROM bans WHERE id=?", [who.player_id])
	if not ban.is_empty():
		refuse(p, "You are banned: %s" % ban[0].reason)
		return
	loot.join(p, who.player_id, late.get(who.player_id, {}))
	if late.has(who.player_id): # they left a moment ago and could not be saved yet
		for k in KEEP: p[k] = late[who.player_id][k]
		late.erase(who.player_id)
	else:
		var rows := store.db.query("SELECT data FROM players WHERE id=?", [who.player_id])
		if not rows.is_empty():
			var d = str_to_var(rows[0].data)
			if not d is Dictionary: # never write a new player over it
				refuse(p, "Your saved progress can't be read. It is still there: ask the server's owner to bring back a backup.")
				return
			p.ground = "" # saved before this was written down
			for k in d: p[k] = d[k]
		elif store.db.error() != "":
			refuse(p, "The server can't read its save right now. Try again in a minute.")
			return
	while p.inv.size() < Game.EQUIP: p.inv.append(null) # saved before there was a place for a shield
	p.id = who.player_id
	p.name = who.username
	if who.role == "admin": p.role = "admin"
	elif not dev: p.role = "player"
	var skin = a.get("skin")
	if skin is PackedByteArray and skin.size() > 0 and having("dress").all(func(q): return q.dress(p, skin)): set_skin(p, skin)
	by_id[p.id] = p
	for q in having("loaded"): q.loaded(p)
	settle(p)
	p.ready = true
	Net.listen(p.peer, true)
	p.last = Time.get_ticks_msec()
	p.fly = p.mode == "creative"
	send(p, "welcome", {"you": p.peer, "id": p.id, "name": p.name, "role": p.role, "time": time, "started": p.started, "b": p.b, "pos": p.pos, "yaw": p.yaw, "mode": p.mode,
		"skin": p.skin, "disc": p.disc, "seen": p.seen, "ships": ships, "nations": nations.public_all(), "land": nations.welcome(p), "off": Data.places_off, "courses_off": Race.off, "seq": p.seq, "dev": dev, "back": p.back, "sky": sky})
	send(p, "lights", lights.everything())
	if p.b >= 0: land.send_to(p, world(p.b))
	for q in players.values(): if q.ready and q.peer != p.peer: Net.post(p.peer, _card_m(q))
	recard(p)
	for id in yard.ferries: send(p, "ferry", yard.ferries[id])
	send(p, "friends", friends.list(p))
	if not p.spawn.is_empty(): send(p, "home", p.spawn)
	for q in having("joined"): q.joined(p)
	tut_push(p)
	announce("%s joined" % p.name, "#8fd3ff")
	if rate != 15: send(p, "rate", rate)
	player_pieces(p) # the long texts are kept, so the first save has them already

## Puts a returning player somewhere they can stand, if the place where they left is gone.
func settle(p: Dictionary) -> void:
	if not p.started: return
	if yard.aloft.back(p):
		p.ground = Land.current()
		return
	if p.b < 0: # the server stopped suddenly while they were in space
		p.b = Data.planet_index["meridian"]
		p.pos = Station.spawn()
	elif p.b >= Data.planets.size(): return
	elif Data.planets[p.b].kind == "station":
		station.check_player(p)
	elif Space.belt(p.b): part("rocks").settle(p)
	elif p.ground != Land.current():
		var w := world(p.b)
		var k := Vector2i(int(floor(p.pos[0])) >> 5, int(floor(p.pos[2])) >> 5)
		if not land.have[Data.planets[p.b].id].has(k) or _stuck(w, p): p.pos[1] = ground(p.b, p.pos[0], p.pos[2])
	var s: Dictionary = ships.get(p.ship, {})
	if p.ground != Land.current() and not s.is_empty() and s.pilot == 0 and s.b >= 0 and not Space.flat(Data.planets[s.b]) and not land.have[Data.planets[s.b].id].has(Vector2i(int(floor(s.pos[0])) >> 5, int(floor(s.pos[2])) >> 5)):
		s.pos[1] = ground(s.b, s.pos[0], s.pos[2]) + 0.1
		mark("ship", s.id)
	p.ground = Land.current()

func _stuck(w: GlobeWorld, p: Dictionary) -> bool:
	for dz in [-1, 0, 1]: for dx in [-1, 0, 1]: w.ensure((int(floor(p.pos[0])) + dx) >> 5, clampi(int(floor(p.pos[2])) + dz, 0, Data.planets[p.b].depth - 1) >> 5)
	var ox := int(floor(p.pos[0]))
	var oz := int(floor(p.pos[2]))
	return w.overlaps(ox, oz, Vector3(p.pos[0] - ox, p.pos[1] + 0.05, p.pos[2] - oz), 0.29, 1.7)

func card(p: Dictionary) -> Dictionary:
	var d := {"peer": p.peer, "id": p.id, "name": p.name, "face": hash(p.skin), "tag": nations.tag_of(p), "head": p.inv[36][0] if p.inv[36] else "", "body": p.inv[37][0] if p.inv[37] else "", "back": p.inv[38][0] if p.inv[38] else "", "off": p.inv[39][0] if p.inv[39] else ""}
	for q in having("card"): q.card(p, d)
	return d

## Something about a player changed that everybody sees: their badge, title, gear or picture. The picture itself is many times
## larger than all the rest, so only its number is in here ("face"); a game asks for it with "skins" when that player comes into sight.
func recard(p: Dictionary) -> void:
	if not p.ready: return
	p.card_at = 0
	var m := _card_m(p)
	Meter.count("who", m.size(), Net.post_many(PackedInt32Array(players.keys()), m))

## The card as a message. Kept for a moment: when many join, everybody's is needed for each of them.
func _card_m(p: Dictionary) -> PackedByteArray:
	if p.get("card_at", 0) == 0 or Time.get_ticks_msec() - p.card_at > 5000:
		p.card_m = var_to_bytes(["who", card(p)])
		p.card_at = Time.get_ticks_msec()
	return p.card_m

## Their picture is another one, or their game showed one that was refused: their own game is told which one counts.
func reface(p: Dictionary) -> void:
	recard(p)
	send(p, "skin", {"peer": p.peer, "png": p.skin})

func set_skin(p: Dictionary, png: PackedByteArray) -> void:
	if png.size() > 65536: return
	var im := Image.new()
	if im.load_png_from_buffer(png) != OK or im.get_width() != im.get_height() or im.get_width() not in [64, 128, 256]: return
	p.skin = png
	p.dirty = true

func _on_leave(peer: int) -> void:
	if not players.has(peer): return
	var p: Dictionary = players[peer]
	players.erase(peer)
	if peer in multiplayer.get_peers(): Net.deliver(peer) # why they have to go is their last message
	Net.listen(peer, false)
	if not p.ready: return
	look_into(p, "")
	for q in having("left"): q.left(p)
	yard.aloft.note(p)
	p.ready = false
	yard.leave(p, true)
	if by_id.get(p.id) == p: by_id.erase(p.id)
	late[p.id] = p
	save_all()
	backend.summary(p)
	broadcast("gone", peer)
	announce("%s left" % p.name, "#8fa3b8")

## Land around old buildings stays as an earlier version made it. There the tutorial's materials may be missing.
func _old_ground(planet: String, x: int, z: int) -> bool:
	for dz in [-48, -16, 16, 48]: for dx in [-48, -16, 16, 48]:
		if land.other[planet].has(Vector2i(posmod(x + dx, Data.planets[Data.planet_index[planet]].width) >> 5, (z + dz) >> 5)): return true
	return false

## First arrival: a random protected crash site on the chosen planet.
func start_on(p: Dictionary, planet: String) -> void:
	if p.started or planet not in ["earth", "oruna"]: return
	var s: PackedInt32Array = Data.sites[planet]
	var used := {}
	for q in players.values(): if q.started and q.tut >= 0: used[q.site] = true
	var i := randi() % (s.size() / 2)
	for t in 60: # an empty site where the sun is up, and with this version's ground
		var lt := Space.local_time(Data.planets[Data.planet_index[planet]], s[i * 2], time)
		if not used.has(i) and lt > 0.27 and lt < 0.62 and not _old_ground(planet, s[i * 2], s[i * 2 + 1]): break
		i = randi() % (s.size() / 2)
	var b: int = Data.planet_index[planet]
	var w := world(b)
	var x := s[i * 2]
	var z := s[i * 2 + 1]
	w.ensure(x >> 5, z >> 5)
	w.ensure((x + 3) >> 5, z >> 5)
	p.site = i
	p.started = true
	p.b = b
	var y := maxi(w.top_y(x + 3, z), int(Space.SEA)) + 1.0
	p.pos = [x + 3.5, y, z + 0.5]
	p.spawn = {"b": b, "pos": p.pos.duplicate()}
	send(p, "home", p.spawn)
	p.dirty = true
	p.seq += 1
	nearby.moved()
	send(p, "arrive", {"b": b, "pos": p.pos, "site": [x, w.top_y(x, z) + 1, z], "seq": p.seq})
	record("arrival", "%s crashed on %s" % [p.name, Data.planets[b].name])

func teleport(p: Dictionary, b: int, pos: Array) -> void:
	leave_ship(p)
	p.b = b
	p.pos = pos.duplicate()
	p.seq += 1
	nearby.moved()
	p.dirty = true
	send(p, "tp", {"b": b, "pos": pos, "seq": p.seq})

func ground(b: int, x: float, z: float, y := 999.0) -> float: ## y: for somebody at that height
	var w := world(b)
	w.ensure(int(floor(x)) >> 5, int(floor(z)) >> 5)
	return maxf(w.top_at(int(floor(x)), int(floor(z)), y) + 1.0, Space.SEA + 1.0 if Data.planets[b].get("liquid") else 0.0)

## The floor a few blocks above or below the player: under trees and roofs the highest block is the wrong one.
func floor_near(p: Dictionary, x: float, z: float) -> float:
	var top := ground(p.b, x, z, p.pos[1])
	if absf(top - p.pos[1]) < 3.0: return top
	var hit := world(p.b).raycast(int(floor(x)), int(floor(z)), Vector3(0.5, p.pos[1] + 2.5, 0.5), Vector3.DOWN, 12.0, true)
	return hit.y + 1.0 if hit.has("y") and hit.y < p.pos[1] + 2.0 else top

# ------------------------------------------------------------------ per-frame work
func _process(dt: float) -> void:
	if closing: return
	var began := Meter.now()
	time += dt
	stdin_lock.lock()
	var lines := stdin_lines.duplicate()
	stdin_lines.clear()
	stdin_lock.unlock()
	for l in lines: say(commands.run({}, l))
	if not door.is_empty(): _let_in()
	var t := Meter.now()
	for b in worlds.size():
		if worlds[b]: worlds[b].poll()
	Meter.add("land", t)
	for k in acc: acc[k] += dt
	if sharing >= 0 and WorkerThreadPool.is_task_completed(sharing): _hand_out()
	if acc.state >= 1.0 / rate and sharing < 0:
		acc.state = 0.0
		_send_states()
	if acc.tick >= 0.2 and work.is_empty():
		_plan(acc.tick)
		acc.tick = 0.0
	_work()
	for q in framers:
		t = Meter.now()
		q.frame(dt)
		Meter.add(q.tag, t)
	if acc.half >= 0.5 and later.is_empty():
		_slow(acc.half)
		acc.half = 0.0
	if acc.sec >= 1.0:
		acc.sec = 0.0
		if Meter.print_it: # not part of any row
			t = Meter.now()
			Meter.paces.append(snappedf(Meter.pace(1), 0.01))
			began += Meter.now() - t
		if sky != "" and time > sky_until: set_sky("")
		_pace()
		if until_empty: # started by a player's own game: close shortly after they leave
			alone = alone + 1 if players.is_empty() else 0
			if alone > (6 if visited else 90): stop()
			visited = visited or not by_id.is_empty()
		t = Meter.now()
		_views()
		Meter.add("land around players", t)
		t = Meter.now()
		friends.tell_places()
		Meter.add("friends", t)
	if not rounds.is_empty():
		t = Meter.now()
		for i in mini(rounds.size(), 1 + players.size() / 40): _view(rounds.pop_back())
		Meter.add("land around players", t)
	if acc.tidy >= 20.0:
		acc.tidy = 0.0
		GlobeWorld.tidy_memory()
	if acc.save >= SAVE_EVERY:
		acc.save = 0.0
		t = Meter.now()
		save_all()
		Meter.add("saving", t)
	if not going.is_empty():
		t = Meter.now()
		_save_on()
		Meter.add("saving", t)
	if acc.regrow >= regrow_every:
		acc.regrow = 0.0
		_regrow()
	if acc.day >= 6 * 3600.0:
		acc.day = 0.0
		if not managed and store.backup("auto") == "": _alarm("The automatic backup failed. Is the disk full?")
	t = Meter.now()
	for p in players.values():
		if not p.ready: continue
		if p.inv_dirty:
			p.inv_dirty = false
			p.dirty = true
			send(p, "inv", p.inv)
		if p.stat_dirty:
			p.stat_dirty = false
			send(p, "stats", {"hp": p.hp, "food": p.food, "air": p.air, "credits": p.credits, "mode": p.mode})
	Meter.add("bags and health", t)
	t = Meter.now()
	Net.deliver_all()
	Meter.add("sending messages", t)
	Meter.add(Meter.WHOLE, began)
	if Meter.turn() and Meter.print_it: print(Meter.line())

## With very many players everybody's place goes out, and comes in, ten times a second instead of fifteen. The games glide in between.
var rate := 15
func _pace() -> void:
	var r := 10 if players.size() > (100 if rate == 10 else 120) else 15
	if r == rate: return
	rate = r
	for p in players.values(): if p.ready: send(p, "rate", rate)

## Where everybody is, 15 times a second. Animals only move with each tick, so they are sent once per tick,
## and those that stand still twice a second.
func _send_states() -> void:
	var t := Meter.now()
	var d := _see()
	if d.who.size() < 40 * 6: shared = _share(d)
	else: sharing = WorkerThreadPool.add_task(func(): shared = _share(d), true, "who sees what")
	Meter.add("who sees what", t)
	if sharing < 0: _hand_out()

## Sends what _share() has found out. With many players a thread does that, and this is one frame later.
var sharing := -1 ## the task of it
var shared := []
func _hand_out() -> void:
	if sharing >= 0: WorkerThreadPool.wait_for_task_completion(sharing)
	sharing = -1
	var t := Meter.now()
	for m in shared:
		if not players.has(m[0]): continue # gone since
		Net._s_states.rpc_id(m[0], m[1])
		Meter.count("(people and animals)", m[1][1].size() + m[1][2].size() + 24)
	shared = []
	Meter.add("sending positions", t)

func states() -> Array: return _share(_see()) # [player, [time, people, animals]], packed as in report.gd

## Everybody and every animal that has news, packed: all that _share() needs. It runs on another thread and must not look at the game.
func _see() -> Dictionary:
	turn += 1
	var who := PackedFloat64Array() # peer, body, x, z, how wide the world is, 1 flies or drives + 2 not seen by others
	var text := PackedByteArray()
	var ends := PackedInt32Array()
	var arms: ServerPart = part("combat")
	var wide := Data.planets.map(func(q): return 0 if Space.flat(q) else q.width)
	for p in players.values():
		if not p.ready or not p.started: continue
		var riding: bool = p.veh != ""
		Report.put_person(text, [p.peer, p.b, p.pos[0], p.pos[1], p.pos[2], p.yaw, p.pitch, p.anim, "dish:" + p.dish if p.get("eats", false) and p.get("dish", "") else p.inv[p.slot][0] if p.inv[p.slot] else "", p.veh, p.q if riding else [], riding and ships.get(p.veh, {}).get("pilot", 0) == p.peer, p.body_yaw, p.swings, p.get("eats", false), arms.bits(p), p.deck.slice(1) if riding and p.get("deck", []) and p.deck[0] == p.veh else []])
		ends.append(text.size())
		who.append_array([p.peer, p.b, p.pos[0], p.pos[2], wide[p.b] if p.b >= 0 else 0, int(riding) + (2 if unseen.has(p.peer) else 0)])
	var herds := _animals_for(who) if walked != told else []
	told = walked
	return {"who": who, "text": text, "ends": ends, "turn": turn, "time": time, "herds": herds, "ticks": ticks}

static func _share(d: Dictionary) -> Array:
	var who: PackedFloat64Array = d.who
	var people := GlobeWorld.share_out(who, d.text, d.ends, d.turn)
	var near := []
	near.resize(people.size())
	near.fill(PackedByteArray())
	for h in d.herds:
		var got := GlobeWorld.share_near(h[1], h[2], h[3], Report.BEAST, h[4], 90.0, d.ticks)
		for i in got.size(): near[h[0][i]] = got[i]
	var out := []
	for i in people.size(): out.append([int(who[i * 6]), [d.time, people[i], near[i]]])
	return out

## Animals that have news, for everybody within 90 blocks of them: for each planet [who (numbers), their eyes, places, texts, how wide it is].
func _animals_for(who: PackedFloat64Array) -> Array:
	var out := []
	for b in beasts:
		var here := PackedInt32Array()
		var eyes := PackedFloat64Array()
		for i in who.size() / 6:
			if int(who[i * 6 + 1]) != b: continue
			here.append(i)
			eyes.append_array([who[i * 6 + 2], who[i * 6 + 3]])
		if here.is_empty(): continue
		var at := PackedFloat64Array()
		var text := PackedByteArray()
		text.resize(beasts[b].size() * Report.BEAST)
		var n := 0
		var npc = part("combat").npc
		for id in beasts[b]:
			var a: Dictionary = beasts[b][id]
			if (a.still or a.wait > 0) and (ticks + id) % 3: continue
			Report.put_beast(text, n * Report.BEAST, id, a)
			at.append(a.x)
			at.append(a.z)
			n += 1
			if a.has("held"): # a fighter, see server/fighter_brain.gd
				Report.put_arms(text, n * Report.BEAST, a, npc.bits(a))
				at.append(a.x)
				at.append(a.z)
				n += 1
		if n: out.append([here, eyes, at, text, float(Data.planets[b].width)])
	return out

## What happens five times a second and what happens twice a second is a list of small jobs, done one after the other over the
## frames until the next time, so that no frame has to do all of it and everybody's places go out on time. With too much to do the
## steps get longer and fewer; the frames stay short.
var work: Array[Array] = [] ## [name in the cost meter, Callable] of this step
var later: Array[Array] = [] ## the same of what is slow
const FRAME := 6000 ## microseconds of a frame for them; when a step takes longer than it should, more
func _plan(dt: float) -> void:
	ticks += 1
	step_began = Time.get_ticks_usec()
	work.append(["kept land", land.step.bind(self)])
	for b in worlds.size():
		if worlds[b] == null: continue
		work.append(["water", _water.bind(b)])
		_animals(b, dt)
	work.append(["animals", func(): walked += 1])
	work.append(["ships", yard.tick])
	for q: ServerPart in having("step"): work.append([q.tag, q.step.bind(dt)])

var step_began := 0
func _work() -> void:
	var from := Time.get_ticks_usec()
	var late_ := from - step_began > 150000 # of 200000
	while not work.is_empty() or not later.is_empty():
		var j: Array = work.pop_front() if not work.is_empty() else later.pop_front()
		var t := Meter.now()
		j[1].call()
		Meter.add(j[0], t)
		if Time.get_ticks_usec() - from > (FRAME * 3 if late_ else FRAME): break

## For a part whose turn takes long with many players: the rest of it follows as a job of its own, in the next frames.
func soon(name_: String, f: Callable) -> void: later.append([name_, f])

func _water(b: int) -> void: if worlds[b]: send_blocks(b, worlds[b].tick_fluids(1500))

## Tells everyone who is near about changed blocks. Whoever is far away or on another planet is sent the
## whole column when they come close: their version of it is out of date. The one who made the change hears it
## too: they already show it, but somebody else's news may have crossed it on the way.
var gathers := false
var gathered := PackedInt32Array()
## Everything f changes on this world reaches the players as one message: for whatever takes several blocks at once.
func together(b: int, f: Callable) -> void:
	if gathers: return f.call()
	gathers = true
	f.call()
	gathers = false
	var ch := gathered
	gathered = PackedInt32Array()
	send_blocks(b, ch)

func send_blocks(b: int, ch: PackedInt32Array) -> void:
	if ch.is_empty(): return
	if gathers: return gathered.append_array(ch)
	yard.changed(b, ch)
	var pl: Dictionary = Data.planets[b]
	var touched := {}
	for i in range(0, ch.size(), 4): touched[Vector2i(ch[i] >> 5, ch[i + 2] >> 5)] = true
	var was := {}
	for k in touched:
		was[k] = versions[b].get(k, 0)
		versions[b][k] = was[k] + 1
		land.touch(worlds[b], pl.id, k)
	changes += 1
	var one: bool = touched.size() == 1 # nearly always
	var packed := PackedByteArray()
	var who: Array = nearby.far(b, ch[0], ch[2], (SEND_VIEW + 3) * 32) if one else players.values()
	for p in who: # whoever comes close later is sent the whole column
		if p.b != b or not p.ready: continue
		var cx: float = p.pos[0]
		var cz: float = p.pos[2]
		var current := {}
		for k in touched:
			if absf(k.y * 32.0 + 16 - cz) >= (SEND_VIEW + 1) * 32 or absf(Space.wrap_dx(pl, k.x * 32.0 + 16 - cx)) >= (SEND_VIEW + 1) * 32: continue
			var at := [b, k]
			if p.sent.get(at, 0) != was[k]: continue
			current[k] = true
			p.sent[at] = was[k] + 1
		if current.is_empty(): continue
		if one or current.size() == touched.size(): # the same for everybody, so it is packed once
			if packed.is_empty(): packed = var_to_bytes(["", b, ch])
			Net.post(p.peer, packed)
			Meter.count("(blocks)", packed.size())
			continue
		var mine := PackedInt32Array()
		for i in range(0, ch.size(), 4):
			if current.has(Vector2i(ch[i] >> 5, ch[i + 2] >> 5)): mine.append_array(ch.slice(i, i + 4))
		tell_blocks(p, b, mine)

## Sends the changed columns around a player that they don't have in the latest version.
func _send_columns(p: Dictionary, b: int, w: GlobeWorld) -> void:
	var cx := int(floor(p.pos[0])) >> 5
	var cz := int(floor(p.pos[2])) >> 5
	var key := [b, cx, cz, changes]
	if p.sent_at == key: return
	p.sent_at = key
	var pl: Dictionary = Data.planets[b]
	var nc: int = pl.width / 32
	var v: Dictionary = versions[b]
	var close := []
	if v.size() < 2000:
		for k in v:
			if absi(k.y - cz) <= SEND_VIEW and absi(posmod(k.x - cx + nc / 2, nc) - nc / 2) <= SEND_VIEW: close.append(k)
	else:
		for z in range(cz - SEND_VIEW, cz + SEND_VIEW + 1):
			for x in range(cx - SEND_VIEW, cx + SEND_VIEW + 1):
				var k := Vector2i(posmod(x, nc), z)
				if v.has(k): close.append(k)
	for k in close:
		if p.sent.get([b, k], 0) == v[k]: continue
		p.sent[[b, k]] = v[k]
		Net.deliver(p.peer)
		Net._s_column.rpc_id(p.peer, b, k.x, k.y, w.get_edits(k.x, k.y, false))

func set_block(b: int, x: int, y: int, z: int, id: int) -> bool:
	if not world(b).set_block(x, y, z, id): return false
	lights.changed(b, x, z, id)
	for q in having("changed"): q.changed(b, x, y, z, id)
	var pl: Dictionary = Data.planets[b]
	if not Space.flat(pl): x = posmod(x, pl.width)
	send_blocks(b, PackedInt32Array([x, y, z, id]))
	return true

var held := {} ## body -> {column: time until which it stays loaded}
## Asks for land away from everybody, for a ship that is about to fly there, and keeps it for a while. Returns what is still missing.
func hold_land(b: int, cols: Array, sec := 8.0) -> Array:
	var w := world(b)
	var pl: Dictionary = Data.planets[b]
	if not held.has(b): held[b] = {}
	var out := []
	for c: Vector2i in cols:
		if c.y < 0 or c.y >= int(pl.depth) >> 5: continue
		held[b][Vector2i(posmod(c.x, int(pl.width) >> 5), c.y)] = Time.get_ticks_msec() + int(sec * 1000)
		if w.is_loaded(c.x << 5, c.y << 5): continue
		w.request(c.x, c.y)
		out.append(c)
	return out

## Once a second: the land around everybody stays loaded, all other is let go. What each of them has to be sent and what they
## discover there is looked at over the frames of that second, a few players in each.
var rounds: Array = []
func _views() -> void:
	var now := Time.get_ticks_msec()
	var also := {}
	for b in held:
		also[b] = PackedInt32Array()
		for k in held[b].keys():
			if held[b][k] < now: held[b].erase(k)
			else: also[b].append_array([k.x, k.y])
	var at := {}
	for p in players.values():
		if not p.ready or not p.started or p.b < 0: continue
		world(p.b)
		if p.pos[1] < 700: at.get_or_add(p.b, []).append_array([int(floor(p.pos[0])) >> 5, int(floor(p.pos[2])) >> 5])
	for b in worlds.size(): if worlds[b]: worlds[b].look_after(PackedInt32Array(at.get(b, [])), VIEW if players.size() <= FEW else VIEW - 1, also.get(b, PackedInt32Array()))
	rounds = players.values()

func _view(p: Dictionary) -> void:
	if not p.ready or not p.started or p.b < 0 or not players.has(p.peer): return
	var w := world(p.b)
	_send_columns(p, p.b, w)
	land.send_to(p, w)
	loot.show(p)
	if p.get("lent", "") == "": _discover(p, Data.planets[p.b], w)

func _discover(p: Dictionary, pl: Dictionary, w: GlobeWorld) -> void:
	if pl.kind == "station":
		see(p, "place:meridian", pl.name, pl.get("discover_text", ""), "station")
		return
	if pl.kind == "belt":
		see(p, "place:" + pl.id, pl.name, pl.discover_text, "place")
		return
	if p.pos[1] > 900: return
	see(p, "planet:" + pl.id, pl.name, pl.get("discover_text", ""), "planet")
	var r := 2
	var cx := int(p.pos[0]) >> 6
	var cz := int(p.pos[2]) >> 6
	if not p.disc.has(pl.id): p.disc[pl.id] = {}
	var d: Dictionary = p.disc[pl.id]
	var fresh := []
	for z in range(maxi(0, cz - r), mini(pl.depth / 64 - 1, cz + r) + 1):
		for x in range(cx - r, cx + r + 1):
			var k: int = posmod(x, pl.width / 64) * 65536 + z
			if not d.has(k):
				d[k] = 1
				fresh.append(k)
	if not fresh.is_empty():
		p.dirty = true
		send(p, "disc", [pl.id, fresh])
		backend.discovered(p, pl.id, fresh)
		nations.found(p, p.b, fresh)
	if p.pos[1] < 330:
		var q := Places.at(p.b, int(floor(p.pos[0])), int(floor(p.pos[2])))
		if not q.is_empty(): # its name comes first, the land around it can wait
			see(p, "place:" + q.id, q.name, q.get("text", ""), "place")
			return
		var h := Hidden.found(p.b, w, p.pos)
		if not h.is_empty(): see(p, h.key, h.title, h.text, "hidden")
		var bi: Dictionary = Data.biome_info(pl.id, w.biome_at(int(floor(p.pos[0])), int(floor(p.pos[2])), p.pos[1]))
		if bi.has("name"): see(p, "biome:%s:%s" % [pl.id, bi.id], bi.name, bi.get("discover_text", ""), "biome")
	var from: Array = p.get("around", []) # [planet, x, z, the places not far from there]
	if from.is_empty() or from[0] != p.b or absf(p.pos[2] - from[2]) > 200 or absf(Space.wrap_dx(pl, p.pos[0] - from[1])) > 200:
		from = [p.b, p.pos[0], p.pos[2], Data.places[pl.id].filter(func(q): return absf(q.z - p.pos[2]) < q.r + 270 and absf(Space.wrap_dx(pl, q.x - p.pos[0])) < q.r + 270)]
		p.around = from
	for q in from[3]:
		var dx := absi(int(p.pos[0]) - q.x)
		if q.r + 60 < mini(dx, pl.width - dx) or absi(int(p.pos[2]) - q.z) > q.r + 60 or p.seen.has("place:" + q.id) or Data.places_off.has(q.id): continue
		if _at_place(p, q, w, Vector2(mini(dx, pl.width - dx), p.pos[2] - q.z).length()): see(p, "place:" + q.id, q.name, q.get("text", ""), "place")

## Has the player really found this place, not only flown past high above it?
func _at_place(p: Dictionary, q: Dictionary, w: GlobeWorld, far: float) -> bool:
	match q.kind:
		"cavern": return far < q.r and p.pos[1] < q.y + q.h + 3 and p.pos[1] > q.y - 6 # it has to be entered
		"region": return far < q.r * 0.8 and p.pos[1] < 330
	return far < q.r + 40 and p.pos[1] < maxf(w.height(int(floor(p.pos[0])), int(floor(p.pos[2]))), 96.0) + 160.0

func see(p: Dictionary, key: String, title: String, text: String, kind: String) -> void:
	if p.seen.has(key): return
	p.seen[key] = int(Time.get_unix_time_from_system())
	p.dirty = true
	send(p, "discover", {"key": key, "title": title, "text": text, "kind": kind})
	backend.place(p, key, title, kind)
	did(p, "discover", key)

func _regrow() -> void:
	var ids := PackedInt32Array()
	for n in ["iron_ore", "copper_ore", "coal_ore", "oak_log", "oak_leaves", "berry_bush", "violet_iron_ore", "violet_copper_ore", "ember_ore", "goldleaf_log", "goldleaf_leaves", "ember_bush"]: ids.append(Data.bid(n))
	for pid in ["earth", "oruna"]:
		var b: int = Data.planet_index[pid]
		if worlds[b] == null: continue
		var s: PackedInt32Array = Data.sites[pid]
		for i in range(0, s.size(), 2):
			if worlds[b].is_loaded(s[i], s[i + 1]) and not part("tutorial").sites.has([b, i]): send_blocks(b, worlds[b].regrow(s[i], s[i + 1], 24, 64, ids))

# ------------------------------------------------------------------ survival
const LOST := {"ship": "lost their ship for a moment", "fall": "fell too far", "air": "ran out of air", "void": "drifted away", "hunger": "starved", "animal": "lost to wildlife", "burn": "burned", "poison": "was poisoned", "blast": "was caught in a blast", "spark": "was struck by a storm crystal", "lightning": "was struck by lightning"}
## Every loss of health goes through here. by: who did it and how, see CONTRACTS.md section 7.
## Returns "hit", or what stopped it: "blocked", "parried", "dodged", "broken" (through a shield), "" (nothing happened).
func hurt(p: Dictionary, n: float, why: String, by := {}) -> String:
	if p.mode == "creative" or n <= 0 or not p.started: return ""
	var fight = part("combat")
	var how: Array = fight.guarded(p, n, by)
	n = how[0]
	if n <= 0: return how[1]
	var suit = p.inv[37]
	if suit and why != "air": n *= 1.0 - 0.04 * float(Data.item(suit[0]).get("armor", 0))
	for q in having("soften"): n = q.soften(p, n, why, by)
	if n <= 0: return ""
	p.hp -= n
	p.hurt = Time.get_ticks_msec()
	p.stat_dirty = true
	send(p, "hurt", why)
	if p.hp > 0:
		fight.shoved(p, by)
		return how[1]
	by = fight.culprit(p, by)
	p.hp = 20.0
	p.food = maxf(p.food, 12.0)
	p.air = 1.0
	for q in parts:
		if q.downed(p, by, why):
			fight.woke(p)
			return how[1]
	for q in having("felled"): q.felled(p, by, why)
	var winner: Dictionary = by_id.get(by.get("player", ""), {})
	if winner and winner.id != p.id:
		announce("%s was beaten by %s" % [p.name, winner.name], "#ffb4a8")
		did(winner, "beat", p.id)
	else: announce("%s %s" % [p.name, "lost to a " + by.name if by.has("name") else LOST.get(why, "died")], "#ffb4a8")
	var sp: Dictionary = p.spawn
	var pos: Array = sp.pos.duplicate()
	var bed := waking(p)
	if not bed.is_empty():
		sp = bed
		pos = bed.pos
	elif Data.planets[sp.b].kind == "station": pos = Station.spawn()
	else: pos[1] = ground(sp.b, pos[0], pos[2])
	teleport(p, sp.b, pos)
	fight.woke(p)
	send(p, "died", why)
	return how[1]

## Where a part of the server lets this player come back, such as beside their bed. {} is where they started from.
func waking(p: Dictionary) -> Dictionary:
	for q in parts:
		var d: Dictionary = q.wake(p)
		if not d.is_empty(): return d
	return {}

func breath_seconds(p: Dictionary) -> float:
	var s := 0.0
	for i in [36, 38]: if p.inv[i]: s += float(Data.item(p.inv[i][0]).get("breath_seconds", 0))
	return s if p.inv[36] and s > 0 else 15.0

func _slow(dt: float) -> void:
	later.append(["station", station.tick.bind(dt)])
	for q: ServerPart in having("slow"): later.append([q.tag, q.slow.bind(dt)])
	later.append(["night lights", lights.tick.bind(dt)])
	later.append(["breath, hunger, furnaces", _breathe.bind(dt)])

func _breathe(dt: float) -> void:
	for p in players.values():
		if not p.ready or not p.started: continue
		p.played += dt
		if p.mode != "creative":
			var air := true
			if p.veh == "" and p.b >= 0:
				var pl: Dictionary = Data.planets[p.b]
				air = pl.breathable
				var head: int = world(p.b).get_block(int(floor(p.pos[0])), int(floor(p.pos[1] + 1.6)), int(floor(p.pos[2])))
				if Data.watery(head): air = false
			var a0: float = p.air
			p.air = minf(1.0, p.air + dt * 0.5) if air else p.air - dt / breath_seconds(p)
			if p.air <= 0:
				p.air = 0.0
				hurt(p, 2.0 * dt, "air")
			if a0 != p.air: p.stat_dirty = true
			if not p.get("fed", false): p.food = maxf(0.0, p.food - dt * (0.016 if p.anim == 2 else 0.008)) # see part_meals.gd
			if p.food > 6 and p.hp < 20 and Time.get_ticks_msec() - p.hurt > 4000:
				p.hp = minf(20.0, p.hp + dt)
				p.food = maxf(0.0, p.food - dt * 0.12)
				p.stat_dirty = true
			elif p.food <= 0 and p.hp > 8: hurt(p, 0.5 * dt, "hunger")
			if Engine.get_process_frames() % 300 < 31: p.stat_dirty = true
	for k in fires.keys():
		var on: bool = boxes.has(k) and _furnace(k, boxes[k], dt)
		if not on: fires.erase(k)
		if lit.get(k) == on: continue # unknown at first, so each one is told once after a start
		lit[k] = on
		if not boxes.has(k): lit.erase(k)
		for q in having("burning"): q.burning(k, on)

## Returns false when it has nothing to do until somebody changes what is in it.
func _furnace(k: String, f: Dictionary, dt: float) -> bool:
	var s: Array = f.slots # 0 input, 1 fuel, 2 output
	var r: Dictionary = Game.furnace_recipe(s[0][0]) if s[0] else {}
	var ok = not r.is_empty() and (s[2] == null or (s[2][0] == r.out.item and s[2][1] + int(r.out.count) <= 99))
	if not ok:
		if f.prog > 0:
			f.prog = 0.0
			_box_changed(k)
		return false
	if f.burn <= 0:
		var fu := float(Data.item(s[1][0]).get("fuel", 0)) if s[1] else 0.0
		if fu <= 0:
			if s[1] and "logs" in Data.item(s[1][0]).get("groups", []) or (s[1] and "planks" in Data.item(s[1][0]).get("groups", [])): fu = 1.5
			else:
				f.prog = 0.0
				return false
		f.burn = fu
		s[1] = [s[1][0], s[1][1] - 1, 0] if s[1][1] > 1 else null
	f.prog += dt / float(r.time)
	if f.prog >= 1.0:
		f.prog = 0.0
		f.burn -= 1.0
		s[0] = [s[0][0], s[0][1] - 1, 0] if s[0][1] > 1 else null
		s[2] = [r.out.item, (s[2][1] if s[2] else 0) + int(r.out.count), 0]
	_box_changed(k)
	return true

func _box_changed(k: String) -> void:
	mark("box", k)
	if boxes[k].type == "furnace": fires[k] = true
	for p in players.values(): if p.box == k: send(p, "box", [k, boxes[k]])

# ------------------------------------------------------------------ animals
var herd: ServerPart = null
func _animals(b: int, dt: float) -> void: ## all of it is in part_creatures.gd
	if herd == null: herd = part("creatures")
	for f in herd.herd_jobs(b, dt): work.append(["animals", f])

func act_hit(p: Dictionary, a: Array) -> void: part("combat").act(p, "combat_hit", [1, int(a[0]), 0, 0, Arms.ONE])

# ------------------------------------------------------------------ inventory
func give(p: Dictionary, id: String, n: int, dur := -1) -> int:
	var left := Game.add_to(p.inv, id, n, 0, Game.INV, dur)
	p.inv_dirty = true
	if n - left > 0:
		send(p, "got", [id, n - left])
		tut(p, "collect", id, n - left)
	if left > 0: return spill(p, id, left, dur)
	return 0

## No room in the bag: the rest lies at the feet. Returns what found no place there either.
func spill(p: Dictionary, id: String, n: int, dur := -1) -> int:
	if having("spill").any(func(q): return q.spill(p, id, n, dur)):
		tell(p, "Your bag is full. The rest lies on the ground.", "#ffd27a")
		return 0
	tell(p, "Your bag is full.", "#ffd27a")
	return n

func wear(p: Dictionary, at := -1) -> void: # what is in the hand, or in another place of the bag
	if at < 0: at = p.slot
	var s = p.inv[at]
	if s == null or s[2] <= 0 or p.mode == "creative" or Data.item(s[0]).has("serving"): return # the servings of a dish are no wear
	s[2] -= 1
	if s[2] <= 0 and Data.item(s[0]).has("tank"): # an empty tank is no reason to throw a tool away
		if not Gear.refill(p.inv, at): tell(p, "Your %s is empty. Put a fuel cell in your bag." % Data.item(s[0]).name, "#ffd27a")
	elif s[2] <= 0:
		p.inv[at] = null
		send(p, "broke", s[0])
		if at >= Game.INV: recard(p)
	p.inv_dirty = true

func slots_for(p: Dictionary, i: int) -> Array: # [array, index]
	if i >= 0 and i < Game.EQUIP: return [p.inv, i]
	var j := i - 100
	if p.box.begins_with(Loot.PRE):
		var l := loot.slots(p)
		return [l, j] if j >= 0 and j < l.size() else []
	if p.box != "" and boxes.has(p.box) and j >= 0 and j < boxes[p.box].slots.size(): return [boxes[p.box].slots, j]
	if p.box.begins_with("ship:"):
		var s: Dictionary = ships.get(p.box.substr(5), {})
		if not s.is_empty() and j >= 0 and j < s.cargo.size(): return [s.cargo, j]
	return []

## In creative mode: back into the list of everything, which means it is gone. Lent things have to be handed in where they came from.
func act_put_back(p: Dictionary, i: int, n: int) -> void:
	if p.mode != "creative" or i < 0 or i >= Game.EQUIP or n < 1: return
	var it = p.inv[i]
	if it == null or Data.item(it[0]).get("bound", false): return
	p.inv[i] = [it[0], it[1] - n, it[2]] if n < it[1] else null
	p.inv_dirty = true
	if i >= Game.INV: recard(p)

func slot_ok(p: Dictionary, i: int, it) -> bool:
	if it == null: return true
	if i >= Game.INV and i < Game.EQUIP: return Game.SLOT_OF.get(Data.item(it[0]).get("slot", ""), -1) == i
	if p.box != "" and boxes.has(p.box) and boxes[p.box].type == "furnace" and i == 102: return false
	return true

func act_move(p: Dictionary, a: Array) -> void: # from, to, count
	var f := slots_for(p, int(a[0]))
	var t := slots_for(p, int(a[1]))
	var n := int(a[2])
	if f.is_empty() or t.is_empty() or int(a[0]) == int(a[1]): return
	if loot.forbids(p, int(a[0]), int(a[1])): return
	var s = f[0][f[1]]
	var d = t[0][t[1]]
	if s == null or n <= 0: return
	n = mini(n, s[1])
	if Data.item(s[0]).get("bound", false) and int(a[1]) >= 100: return
	if not slot_ok(p, int(a[1]), s): return
	if d == null or (d[0] == s[0] and int(Data.item(s[0]).get("stack", 99)) > 1):
		var room: int = int(Data.item(s[0]).get("stack", 99)) - (d[1] if d else 0)
		n = mini(n, room)
		if n <= 0: return
		t[0][t[1]] = [s[0], (d[1] if d else 0) + n, s[2]]
		f[0][f[1]] = [s[0], s[1] - n, s[2]] if s[1] > n else null
	elif n == s[1]:
		if not slot_ok(p, int(a[0]), d): return
		t[0][t[1]] = s
		f[0][f[1]] = d
	else: return
	_moved(p, int(a[0]), int(a[1]), s[0], n)

func _moved(p: Dictionary, from: int, to: int, id: String, n: int) -> void:
	p.inv_dirty = true
	if from >= 100 or to >= 100:
		if p.box.begins_with(Loot.PRE): loot.taken(p, id, n)
		elif boxes.has(p.box): _box_changed(p.box)
		else:
			mark("ship", p.box.substr(5))
			send(p, "box", [p.box, {"type": "ship", "slots": ships[p.box.substr(5)].cargo}])
	if from >= 100 and to < 100 and boxes.has(p.box) and boxes[p.box].type == "furnace" and from == 102: tut(p, "collect", id, n)
	if (from >= Game.INV and from < 100) or (to >= Game.INV and to < 100): recard(p)

func act_quick(p: Dictionary, a: Array) -> void: # shift-click
	var i := int(a[0])
	var f := slots_for(p, i)
	if f.is_empty() or f[0][f[1]] == null: return
	var s: Array = f[0][f[1]]
	var it: Dictionary = Data.item(s[0])
	if i >= 100 or (i >= Game.INV and i < Game.EQUIP):
		var left := Game.add_to(p.inv, s[0], s[1], 0, Game.INV, s[2])
		f[0][f[1]] = [s[0], left, s[2]] if left > 0 else null
		_moved(p, i, 0, s[0], s[1] - left)
	elif p.box.begins_with(Loot.PRE): return
	elif p.box != "" and not it.get("bound", false):
		var t := slots_for(p, 100)
		if t.is_empty(): return
		var left: int
		if boxes.has(p.box) and boxes[p.box].type == "furnace":
			var to := 1 if float(it.get("fuel", 0)) > 0 else 0
			if to == 0 and Game.furnace_recipe(s[0]).is_empty(): return
			left = Game.add_to(t[0], s[0], s[1], to, to + 1, s[2])
		else: left = Game.add_to(t[0], s[0], s[1], 0, t[0].size(), s[2])
		p.inv[i] = [s[0], left, s[2]] if left > 0 else null
		_moved(p, i, 100, s[0], s[1] - left)
	elif it.has("slot"): act_move(p, [i, Game.SLOT_OF[it.slot], s[1]]) # what was worn there comes into this slot
	else:
		p.inv[i] = null
		var left := Game.add_to(p.inv, s[0], s[1], Game.HOTBAR if i < Game.HOTBAR else 0, Game.INV if i < Game.HOTBAR else Game.HOTBAR, s[2])
		if left > 0: p.inv[i] = [s[0], left, s[2]]
		p.inv_dirty = true

func near_station(p: Dictionary, block: String) -> bool: return p.mode == "creative" or station_near(p, block) != null

## Where the closest of these blocks stands, whichever way it faces: a Vector3i, or null.
func station_near(p: Dictionary, block: String) -> Variant:
	return Game.station(world(p.b), p.pos, block) if p.b >= 0 else null

func act_craft(p: Dictionary, a: Array) -> void: # recipe, times
	var r: Dictionary = Data.recipe_by_id.get(str(a[0]), {})
	if r.is_empty() or r.station == "furnace": return
	var times := clampi(int(a[1]), 1, 64)
	if r.station == "crafting_table" and not near_station(p, "crafting_table"):
		tell(p, "You need to stand near a workbench.", "#ffd27a")
		return
	if r.station == "stove": return part("meals").cook(p, r) # takes a while
	while times > 0 and not Game.has_all(p.inv, r, times): times -= 1
	if times == 0: return
	for i in r["in"]: Game.take_from(p.inv, i.item, int(i.count) * times)
	var left := Game.add_to(p.inv, r.out.item, int(r.out.count) * times)
	if left > 0: spill(p, r.out.item, left)
	p.inv_dirty = true
	send(p, "crafted", [r.out.item, int(r.out.count) * times])
	tut(p, "craft", r.out.item, times)
	tut(p, "collect", r.out.item, int(r.out.count) * times)

func act_drop(p: Dictionary, a: Array) -> void: # slot, count: put it on the ground, see part_drops.gd
	var i := int(a[0])
	var f := slots_for(p, i)
	if f.is_empty() or f[0][f[1]] == null: return
	var it: Array = f[0][f[1]]
	var n := clampi(int(a[1]) if a.size() > 1 else 1, 1, it[1])
	if not having("let_go").any(func(q): return q.let_go(p, it[0], n, it[2])): return
	f[0][f[1]] = [it[0], it[1] - n, it[2]] if it[1] > n else null
	_moved(p, i, i, it[0], n)

# ------------------------------------------------------------------ blocks
## `fine`: this change is one that a protected place allows, see Places.may_put() and Places.may_take().
func can_build(p: Dictionary, b: int, x: int, z: int, quiet := false, fine := false) -> bool:
	if p.mode == "creative" and p.role == "admin": return true
	var pl: Dictionary = Data.planets[b]
	if pl.kind == "station":
		if not quiet: tell(p, "Meridian is neutral ground. No building here.", "#ffd27a")
		return false
	if Places.near_site(b, x, z, 24):
		if not quiet: tell(p, "Near your pod you can place a workbench, a furnace and torches. Build at least 24 blocks away." if p.tut >= 0 else "Crash sites are protected. Build at least 24 blocks away.", "#ffd27a")
		return false
	var place := Places.at(b, x, z)
	if not place.is_empty() and not fine and not nations.claimed(b, x, z): # land claimed before the place was added stays its owner's
		if not quiet: tell(p, Places.KEEP % place.name, "#ffd27a")
		return false
	var road := Race.road(b, x, z)
	if road != "" and not nations.claimed(b, x, z):
		if not quiet: tell(p, "%s is raced here. Build a little further away." % road, "#ffd27a")
		return false
	if not nations.may_build(p, b, x, z):
		if not quiet: tell(p, "This land belongs to %s." % nations.owner_name(b, x, z), "#ffd27a")
		return false
	return true

## May this player put this block here, or take this one away? Every feature that changes blocks for a player asks one of these.
func may_place(p: Dictionary, x: int, y: int, z: int, id: int, quiet := false) -> bool:
	if allowed(p, "place", x, y, z, id): return true
	var w := world(p.b)
	if not can_build(p, p.b, x, z, quiet, Places.may_put(w, x, y, z, id)): return false
	if Places.at(p.b, x, z).is_empty() or nations.claimed(p.b, x, z) or (p.mode == "creative" and p.role == "admin"): return true
	var no := Places.in_the_way(w, x, y, z, id)
	if no != "" and not quiet: tell(p, no, "#ffd27a")
	return no == ""
func may_break(p: Dictionary, x: int, y: int, z: int, id: int, quiet := false) -> bool:
	if Data.blocks[id].has("lock") and not access.may_take(p, p.b, x, y, z):
		if not quiet: tell(p, "This chest is locked and not empty.", "#ffd27a")
		return false
	return allowed(p, "break", x, y, z, id) or can_build(p, p.b, x, z, quiet, Places.may_take(world(p.b), x, y, z))

func part(id: String) -> ServerPart: ## null when there is none
	if named.is_empty(): for q in parts: named[q.name] = q
	return named.get(id)
## The parts that have this function themselves, so the others are not asked every time. For every hook of part.gd.
var able := {}
var able_of := -1 ## for so many parts
func having(what: String) -> Array:
	if able_of != parts.size():
		able_of = parts.size()
		able.clear()
	if not able.has(what): able[what] = parts.filter(func(q): return q.get_script().get_script_method_list().filter(func(m): return m.name == what).size() > 1) # once in ServerPart, once in its own
	return able[what]
## Which parts take this request: [[part, how many values it needs], ...]
func takers(kind: String) -> Array:
	having("acts")
	if not able.has(" takers"):
		able[" takers"] = {}
		for q in having("acts"):
			var l: Dictionary = q.acts()
			for k in l: able[" takers"].get_or_add(k, []).append([q, int(l[k])])
	return able[" takers"].get(kind, [])

## Did a part of the server allow this, whatever the rules say?
func allowed(p: Dictionary, what: String, x: int, y: int, z: int, id: int) -> bool:
	return having("allow").any(func(q): return q.allow(p, what, x, y, z, id))

## Everything a broken block gives, after all parts had their say.
func loot_of(p: Dictionary, id: int, held: Dictionary) -> Array:
	var out := []
	var bl: Dictionary = Data.blocks[id]
	if Game.can_drop(bl, held): for d in bl.get("drops", []): if randf() <= float(d.get("chance", 1)): out.append([d.item, int(d.count)])
	for q in having("drops"): out = q.drops(p, id, held, out)
	return out

func reach_ok(p: Dictionary, x: int, y: int, z: int) -> bool:
	if p.b < 0: return false
	return Vector3(Space.wrap_dx(Data.planets[p.b], x + 0.5 - p.pos[0]), y + 0.5 - p.pos[1] - 1.5, z + 0.5 - p.pos[2]).length() < Game.REACH + 2.0

## The planet a player stands on, with the ground at this spot surely there: just after an arrival it may still be on its way.
func near_world(p: Dictionary, x: int, y: int, z: int) -> GlobeWorld:
	var w := world(p.b)
	if not w.is_loaded(x, z) and reach_ok(p, x, y, z): w.ensure(x >> 5, z >> 5)
	return w

const FEEL := 1500 ## ms
var firm := {} ## planet, square of 8 blocks and height -> until when it is known that people get away from there
## Remembers the last firm ground a player walked on before they fell in somewhere. Asked for every few blocks they move.
func footing(p: Dictionary) -> void:
	if p.b < 0 or p.veh != "" or Space.flat(Data.planets[p.b]): return
	var f: Dictionary = p.get("footing", {})
	var now := Time.get_ticks_msec()
	if now - p.get("felt", -9999) < FEEL: return # looking whether this is a hole takes long, and someone who is stuck would be looked at again with every message
	if f.get("b", -1) == p.b and Vector3(Space.wrap_dx(Data.planets[p.b], p.pos[0] - f.pos[0]), p.pos[1] - f.pos[1], p.pos[2] - f.pos[2]).length() < 3.0: return
	var w := world(p.b)
	if absf(p.pos[1] - roundf(p.pos[1])) > 0.02 or w.get_block(int(floor(p.pos[0])), int(roundf(p.pos[1])) - 1, int(floor(p.pos[2]))) <= 0: return
	p.felt = now
	var near := Vector4i(p.b, int(floor(p.pos[0])) >> 3, int(roundf(p.pos[1])), int(floor(p.pos[2])) >> 3) # _climb_place() looks again before it uses the spot
	if now > firm.get(near, 0):
		if Places.stuck(w, p.b, p.pos): return
		if firm.size() > 4000: firm.clear()
		firm[near] = now + 30000
	p.footing = {"b": p.b, "pos": p.pos.duplicate()}

## Out of a hole in a protected place: back to where the player last stood before it, and never to a spot they have not
## been to, so nobody skips a climb or gets into a closed vault. Without such a spot (they logged in down there), to the
## open land outside the place.
func _climb_place(p: Dictionary, place: Dictionary) -> Array:
	var w := world(p.b)
	var pl: Dictionary = Data.planets[p.b]
	for i in range(-2, 3): for j in range(-2, 3): w.ensure((int(floor(p.pos[0])) >> 5) + i, (int(floor(p.pos[2])) >> 5) + j)
	if not Places.stuck(w, p.b, p.pos): return []
	var f: Dictionary = p.get("footing", {})
	if f.get("b", -1) == p.b and Vector2(Space.wrap_dx(pl, p.pos[0] - f.pos[0]), p.pos[2] - f.pos[2]).length() < 200:
		for i in range(-1, 2): for j in range(-1, 2): w.ensure((int(floor(f.pos[0])) >> 5) + i, (int(floor(f.pos[2])) >> 5) + j)
		if w.pocket(f.pos[0], f.pos[1], f.pos[2], Places.POCKET) == 0: return f.pos.duplicate()
	var out := atan2(p.pos[2] - place.z, Space.wrap_dx(pl, p.pos[0] - place.x))
	for i in 24: # the nearest way first, then further round to both sides
		var a := out + PI / 12 * ((i + 1) / 2) * (1 if i % 2 else -1)
		var r := Places.protects(place) + 6
		var to := [floorf(place.x + cos(a) * r) + 0.5, 0.0, clampf(floorf(place.z + sin(a) * r), 2, pl.depth - 3) + 0.5]
		to[1] = ground(p.b, to[0], to[2])
		for k in range(-1, 2): for j in range(-1, 2): w.ensure((int(to[0]) >> 5) + k, (int(to[2]) >> 5) + j)
		if w.pocket(to[0], to[1], to[2], Places.POCKET) == 0: return to
	return []

## Out of a cave or a hole that a player can't dig out of: on protected ground, or while they are still learning.
func act_climb(p: Dictionary, _a: Array) -> void:
	if p.b < 0 or p.veh != "" or Space.flat(Data.planets[p.b]): return
	var now := Time.get_ticks_msec()
	if now - p.get("climbed", -60000) < 20000: return
	var x := int(floor(p.pos[0]))
	var z := int(floor(p.pos[2]))
	var i := Places.nearest_site(p.b, x, z, 48)
	var place := Places.at(p.b, x, z)
	if i < 0 and not place.is_empty():
		var spot := _climb_place(p, place)
		if spot.is_empty(): return
		p.climbed = now
		teleport(p, p.b, spot)
		return
	if i < 0 and p.tut < 0: return
	p.climbed = now
	var to := [float(x) + 0.5, 0.0, float(z) + 0.5]
	if i >= 0: to = [Data.sites[Data.planets[p.b].id][i] + 3.5, 0.0, Data.sites[Data.planets[p.b].id][i + 1] + 0.5]
	to[1] = ground(p.b, to[0], to[2])
	teleport(p, p.b, to)

## What a player looks into: a chest, a furnace, a ship's hold, or "" for nothing.
func look_into(p: Dictionary, key: String) -> void:
	if p.box == key: return
	var was: String = p.box
	p.box = key
	for q in parts:
		if was != "": q.closed(p, was)
		if key != "": q.opened(p, key)

## A block that a player took away is gone. In a protected place the wild plant or the water comes back that it stood in.
func gone(b: int, x: int, y: int, z: int, id: int) -> void:
	set_block(b, x, y, z, Data.after(id))
	if not Places.at(b, x, z).is_empty() and not nations.claimed(b, x, z) and Places.open(world(b).origin(x, y, z)):
		var ch := world(b).restore(PackedInt32Array([x, y, z]))
		if ch.is_empty(): return
		lights.changed(b, ch[0], ch[2], ch[3])
		send_blocks(b, ch)

func tell_blocks(p: Dictionary, b: int, ch: PackedInt32Array) -> void:
	var m := var_to_bytes(["", b, ch])
	Net.post(p.peer, m)
	Meter.count("(blocks)", m.size())

func undo(p: Dictionary, x: int, y: int, z: int) -> void:
	var id := world(p.b).get_block(x, y, z)
	if id >= 0: tell_blocks(p, p.b, PackedInt32Array([x, y, z, id]))

func act_break(p: Dictionary, a: Array) -> void: # x, y, z, and for big tools the side that is hit, see gear.gd
	var at := Vector3i(int(a[0]), int(a[1]), int(a[2]))
	if p.b < 0: return
	var w := near_world(p, at.x, at.y, at.z)
	var id := w.get_block(at.x, at.y, at.z)
	if id <= 0: return
	var held := Gear.working(p.inv[p.slot])
	var side := int(a[3]) if a.size() > 3 and a[3] is int else -1
	var all := Gear.cells(w, at, side, held)
	var t := Gear.cells_time(w, all, held, p.mode == "creative")
	var now := Time.get_ticks_msec()
	# Leaky bucket: honest lag is fine, breaking faster than the tool allows is not.
	p.burst = maxf(0.0, p.burst - (now - p.brk) / 1000.0) + t * 0.85
	p.brk = now
	if t == INF or p.burst > t * 0.85 + 0.6 or not reach_ok(p, at.x, at.y, at.z) or (Data.blocks[id].get("admin", false) and p.role != "admin") or not may_break(p, at.x, at.y, at.z, id):
		p.burst = minf(p.burst, 2.0)
		_still_there(p, Gear.reach(at, side, held) if side >= 0 else all)
		return
	if all.size() == 1: _take(p, at, held)
	else: together(p.b, func():
		for c in all: # the tool may give up half way
			if Gear.working(p.inv[p.slot]).get("id", "") != held.id: break
			var o := w.get_block(c.x, c.y, c.z)
			if o > 0 and (c == at or may_break(p, c.x, c.y, c.z, o, true)): _take(p, c, held))
	if side >= 0 and held.has("area"): _still_there(p, Gear.reach(at, side, held))

## The game of this player took these away already: tells it about those that are still there.
func _still_there(p: Dictionary, list: Array[Vector3i]) -> void:
	var ch := PackedInt32Array()
	for c in list:
		var id := world(p.b).get_block(c.x, c.y, c.z)
		if id > 0: ch.append_array([c.x, c.y, c.z, id])
	if not ch.is_empty(): tell_blocks(p, p.b, ch)

## One block goes into the player's bag, with everything that belongs to it. Whether they may is asked before.
func _take(p: Dictionary, at: Vector3i, held: Dictionary) -> void:
	var w := world(p.b)
	var id := w.get_block(at.x, at.y, at.z)
	var key := "%d:%d:%d:%d" % [p.b, posmod(at.x, int(Data.planets[p.b].width)), at.y, at.z]
	gone(p.b, at.x, at.y, at.z, id)
	wear(p)
	if boxes.has(key):
		for s in boxes[key].slots: if s: give(p, s[0], s[1], s[2])
		boxes.erase(key)
		mark("box", key)
	if p.mode != "creative": for d in loot_of(p, id, held): give(p, d[0], d[1])
	for q in having("broken"): q.broken(p, at.x, at.y, at.z, id, held)
	did(p, "break", Data.base(id))
	# plants fall with the ground under them
	var up := w.get_block(at.x, at.y + 1, at.z)
	if up > 0 and Data.blocks[up].shape == "cross":
		set_block(p.b, at.x, at.y + 1, at.z, Data.after(up))
		if p.mode != "creative": for d in loot_of(p, up, held): give(p, d[0], d[1])

func act_place(p: Dictionary, a: Array) -> void: # x, y, z
	var x := int(a[0]); var y := int(a[1]); var z := int(a[2])
	if p.b < 0: return
	var s = p.inv[p.slot]
	if s == null:
		undo(p, x, y, z)
		return
	var it: Dictionary = Data.item(s[0])
	if it.has("vehicle"):
		yard.place(p, x, y, z)
		return
	if Data.blocks[Data.bid(it.get("places"))].get("piece", false): return part("home").act(p, "home_place", [x, y, z, int(a[3]) if a.size() > 3 else 0, 0])
	var w := near_world(p, x, y, z)
	var old := w.get_block(x, y, z)
	var id := Data.turned(Data.bid(it.get("places")), int(a[3]) if a.size() > 3 else 0)
	if id == 0 or old < 0 or y < 1 or y > 254 or Data.fills(old) or not reach_ok(p, x, y, z) or (Data.blocks[id].get("admin", false) and p.role != "admin") or not may_place(p, x, y, z, id):
		undo(p, x, y, z)
		return
	var bl: Dictionary = Data.blocks[id]
	if bl.id in Data.WET and Data.blocks[old].shape != "liquid":
		undo(p, x, y, z)
		return
	if bl.shape == "cross":
		var g := w.get_block(x, y - 1, z)
		if g <= 0 or not Data.blocks[g].solid or not Farm.roots(bl, Data.blocks[g]):
			undo(p, x, y, z)
			return
	if bl.solid and yard.in_way(p.b, x, y, z):
		undo(p, x, y, z)
		tell(p, "A ship is coming through here. Wait until it has landed.", "#ffd27a")
		return
	if bl.solid:
		for q in nearby.people(p.b, [x, y, z], 4.0):
			if q.ready and q.b == p.b and q.veh == "" and absf(Space.wrap_dx(Data.planets[p.b], q.pos[0] - x - 0.5)) < 0.75 and absf(q.pos[2] - z - 0.5) < 0.75 and q.pos[1] < y + 0.95 and q.pos[1] + 1.75 > y:
				undo(p, x, y, z)
				return
	set_block(p.b, x, y, z, id)
	var key := "%d:%d:%d:%d" % [p.b, posmod(x, Data.planets[p.b].width), y, z]
	var use: String = bl.get("use", "")
	if use in ["chest", "furnace"]:
		var sl := []
		sl.resize(27 if use == "chest" else 3)
		boxes[key] = {"type": use, "slots": sl, "burn": 0.0, "prog": 0.0}
		mark("box", key)
	if p.mode != "creative":
		Game.take_slot(p.inv, p.slot, 1)
		p.inv_dirty = true
	for q in having("placed"): q.placed(p, x, y, z, id)
	tut(p, "place", it.id, 1)

func act_use(p: Dictionary, a: Array) -> void:
	var x := int(a[0]); var y := int(a[1]); var z := int(a[2])
	if p.b < 0 or not reach_ok(p, x, y, z): return
	var id := near_world(p, x, y, z).get_block(x, y, z)
	if id <= 0: return
	var key := "%d:%d:%d:%d" % [p.b, posmod(x, Data.planets[p.b].width), y, z]
	for q in having("use"): if q.use(p, x, y, z, id): return
	match Data.blocks[id].get("use", ""):
		"chest", "furnace":
			if not access.may_open(p, p.b, x, y, z) and p.role != "admin":
				tell(p, "This belongs to %s." % nations.owner_name(p.b, x, z), "#ffd27a")
				return
			if not boxes.has(key):
				if Data.blocks[id].use != "furnace": return
				boxes[key] = {"type": "furnace", "slots": [null, null, null], "burn": 0.0, "prog": 0.0} # one that stands in a town
			look_into(p, key)
			send(p, "box", [key, boxes[key], true])
		"loot": loot.open(p, x, y, z, Data.blocks[id])
		"exchange":
			send(p, "exchange", {"sold": p.sold if p.day == today() else 0})
			tut(p, "talk", "exchange_terminal", 1)

## An item used on a block (x, y, z) or on an animal (its number): shears, hoe, bucket, seeds.
func act_apply(p: Dictionary, a: Array) -> void:
	if p.b < 0 or p.inv[p.slot] == null or p.veh != "": return
	var it: Dictionary = Data.item(p.inv[p.slot][0])
	if not it.has("apply"): return
	if a.size() < 3:
		var an: Dictionary = beasts[p.b].get(int(a[0]), {}) if beasts.has(p.b) else {}
		if an.is_empty() or Vector3(Space.wrap_dx(Data.planets[p.b], an.x - p.pos[0]), an.y - p.pos[1], an.z - p.pos[2]).length() > Game.REACH + 3: return
		for q in having("apply_animal"): if q.apply_animal(p, an, it): return
		return
	var x := int(a[0]); var y := int(a[1]); var z := int(a[2])
	if not reach_ok(p, x, y, z): return
	var id := near_world(p, x, y, z).get_block(x, y, z)
	if id < 0: return
	for q in having("apply"): if q.apply(p, x, y, z, id, it): return
	undo(p, x, y, z)

func today() -> int: return int(Time.get_unix_time_from_system() / 86400)

## Every credit that moves goes through here and is written down, so money can be traced. A side is a player's id,
## "nation:<id>", "pot:<name>" (money set aside: a bounty, a bet, the till of a stall; saved, see part_bank.gd), or
## "exchange", "town" (its shops), "globe" and "admin", which never run dry. A player who isn't here gets it when they come back.
func pay(src: String, dst: String, amount: int, why: String) -> bool:
	if amount <= 0 or src == dst: return false
	var bank := part("bank")
	if purse(src) < amount: return false
	if not _endless(dst) and not dst.begins_with("pot:") and purse(dst) < 0:
		if not bank.known(dst): return false
		dst = "pot:owed:" + dst
	for side in [src, dst]:
		var k := -amount if side == src else amount
		if _endless(side): continue
		if side.begins_with("pot:"): bank.add(side.substr(4), k)
		elif side.begins_with("nation:"):
			nations.all[side.substr(7)].treasury += k
			mark("nation", side.substr(7))
			nations.push(side.substr(7))
		else:
			by_id[side].credits += k
			by_id[side].stat_dirty = true
			by_id[side].dirty = true
	ledger.append([int(Time.get_unix_time_from_system()), src, dst, amount, why])
	return true

func _endless(side: String) -> bool: return side in ["exchange", "admin", "globe", "town"]
## How much is there. -1: no such purse, or its owner isn't here.
func purse(side: String) -> int:
	if _endless(side): return 1 << 40
	if side.begins_with("pot:"): return part("bank").holds(side.substr(4))
	if side.begins_with("nation:"): return int(nations.all[side.substr(7)].treasury) if nations.all.has(side.substr(7)) else -1
	return int(by_id[side].credits) if by_id.has(side) else -1

# ------------------------------------------------------------------ vehicles
## The rules live in ship_server.gd.
func act_board(p: Dictionary, a: Array) -> void: yard.board(p, a)
func leave_ship(p: Dictionary) -> void: yard.leave(p)
func act_pack(p: Dictionary, a: Array) -> void: yard.pack(p, a)
func act_recall(p: Dictionary, _a: Array) -> void: yard.recall(p)
func station_recall(p: Dictionary) -> void: station.recall(p)
func station_place(p: Dictionary) -> void: station.place(p)
func pad_freed(id: String) -> void: station.pad_freed(id)

func act_exit(p: Dictionary, a: Array) -> void:
	if p.veh == "": return
	if p.b < 0:
		tell(p, "Not in open space. Land first.", "#ffd27a")
		return
	leave_ship(p)
	if a.size() == 3 and Vector3(a[0] - p.pos[0], a[1] - p.pos[1], a[2] - p.pos[2]).length() < 16: p.pos = [float(a[0]), float(a[1]), float(a[2])]
	p.seq += 1
	nearby.moved()
	send(p, "tp", {"b": p.b, "pos": p.pos, "seq": p.seq, "soft": true})

func act_hold(p: Dictionary, a: Array) -> void:
	var s: Dictionary = ships.get(str(a[0]), {})
	if s.is_empty() or yard.busy(s.id) or not yard.may_fly(p, s) or (p.veh != s.id and (s.b != p.b or p.b < 0 or Vector3(s.pos[0] - p.pos[0], s.pos[1] - p.pos[1], s.pos[2] - p.pos[2]).length() > 6.0 + Ships.radius(s.item))): return
	look_into(p, "ship:" + s.id)
	send(p, "box", [p.box, {"type": "ship", "slots": s.cargo}, true])

# ------------------------------------------------------------------ tutorial
## Everything a player does that may count for something goes through here, once: every part hears it in did().
## what: collect, craft, place, break, talk, reach_space, enter_ship, move, sell, buy, discover, eat, slay, and what other parts add.
func did(p: Dictionary, what: String, id := "", n := 1) -> void:
	for q: ServerPart in having("did"):
		var t := Meter.now()
		q.did(p, what, id, n)
		Meter.add(q.tag, t)
	_learn(p, what, id, n)

func tut(p: Dictionary, type: String, id: String, n: int) -> void: did(p, type, id, n) ## the older name

func _learn(p: Dictionary, type: String, id: String, n: int) -> void:
	if p.tut < 0 or p.tut >= Data.tutorial.size(): return
	var g: Dictionary = Data.tutorial[p.tut].goal
	if g.type != type or (g.has("item") and not Data.matches(g.item, id)): return
	p.tut_n += n
	if p.tut_n < int(g.count):
		tut_push(p)
		return
	for r in Data.tutorial[p.tut].get("reward", []): give(p, r.item, int(r.count))
	p.tut += 1
	p.tut_n = 0
	if p.tut >= Data.tutorial.size():
		p.tut = -1
		pay("globe", p.id, int(Data.rules.tutorial_reward_credits), "tutorial")
		send(p, "tut_done", null)
		part("tutorial").finished(p)
		record("explorer", "%s reached Meridian Station" % p.name)
	else:
		# things already in the bag count
		var h: Dictionary = Data.tutorial[p.tut].goal
		if h.type == "collect":
			var have := Game.count_of(p.inv, h.item)
			if have > 0: _learn(p, "collect", h.item if not h.item.begins_with("#") else Data.groups[h.item][0], have)
	p.dirty = true
	tut_push(p)

func tut_push(p: Dictionary) -> void:
	if p.tut < 0:
		send(p, "tut", null)
		return
	var s: Dictionary = Data.tutorial[p.tut]
	send(p, "tut", {"n": p.tut + 1, "of": Data.tutorial.size(), "title": s.title, "text": s.text, "have": p.tut_n, "count": int(s.goal.count), "type": s.goal.type})

# ------------------------------------------------------------------ requests
func on_state(peer: int, s: Array) -> void:
	var t := Meter.now()
	_on_state(peer, s)
	Meter.add("> positions", t)

func _on_state(peer: int, s: Array) -> void:
	var p: Dictionary = players.get(peer, {})
	if p.is_empty() or not p.ready or not p.started or s.size() < 9: return
	if int(s[0]) != p.seq: return # sent before a teleport reached them
	for i in range(2, 7): if not (s[i] is float or s[i] is int) or not is_finite(s[i]): return
	var b := int(s[1])
	if b < -1 or b >= Data.planets.size(): return
	var pos := [float(s[2]), float(s[3]), float(s[4])]
	var now := Time.get_ticks_msec()
	var dt := clampf((now - p.last) / 1000.0, 0.02, 1.0)
	p.last = now
	var ship: Dictionary = ships.get(p.veh, {})
	if p.veh == "":
		if b != p.b: return
		var pl: Dictionary = Data.planets[b]
		var flat := Vector2(Space.wrap_dx(pl, pos[0] - p.pos[0]), pos[2] - p.pos[2]).length()
		var lim := 40.0 if p.fly else preload("res://scripts/server/part_gear.gd").fastest(p)
		if flat > lim * dt * 1.6 + 2.5 or pos[1] - p.pos[1] > (40.0 if p.fly else 16.0) * dt + 3.0:
			p.seq += 1
			nearby.moved()
			send(p, "tp", {"b": p.b, "pos": p.pos, "seq": p.seq, "soft": true})
			return
	elif ship.get("pilot", 0) == peer:
		if s.size() < 10 or not (s[9] is Array) or s[9].size() < 4 or s[9].size() > 8: return
		for v in s[9]: if not (v is float or v is int) or not is_finite(v): return
		p.q = s[9] # turn x, y, z, w, then how hard the engines work: main, boost, lift, gear
		ship.b = b
		ship.pos = pos
		ship.q = p.q.slice(0, 4)
		mark("ship", ship.id)
		if b < 0: tut(p, "reach_space", "", 1)
	else:
		p.yaw = float(s[5])
		p.pitch = float(s[6])
		p.b = ship.get("b", p.b)
		p.pos = ship.get("pos", p.pos).duplicate()
		_on_deck(p, ship, s)
		return
	_on_deck(p, ship, s)
	if b >= 0 and not Space.flat(Data.planets[b]): pos[0] = fposmod(pos[0], Data.planets[b].width)
	if b == p.b and p.tut >= 0 and p.veh == "" and Data.tutorial[p.tut].goal.type == "move" and Vector2(pos[0] - p.pos[0], pos[2] - p.pos[2]).length() > 0.05:
		p.move_acc = p.get("move_acc", 0.0) + Vector2(pos[0] - p.pos[0], pos[2] - p.pos[2]).length()
		if p.move_acc >= 1.0:
			tut(p, "move", "", int(p.move_acc))
			p.move_acc = 0.0
	p.b = b
	p.pos = pos
	p.yaw = float(s[5])
	p.pitch = float(s[6])
	p.anim = int(s[7])
	p.body_yaw = float(s[10]) if s.size() > 10 and s[10] is float and is_finite(s[10]) else p.yaw
	if s.size() > 11 and s[11] is int: p.swings = s[11] & 255
	p.eats = s.size() > 12 and s[12] is bool and s[12]
	p.stance = s[13] if s.size() > 13 and s[13] is int else 0
	p.slot = clampi(int(s[8]), 0, 8)
	p.moved = true
	footing(p)

## Whoever walks around inside a ship says where, see part_deck.gd.
func _on_deck(p: Dictionary, ship: Dictionary, s: Array) -> void:
	if p.veh == "" or p.get("deck", []).is_empty() or p.deck[0] != p.veh or s.size() < 15 or not (s[14] is Array) or s[14].size() != 3: return
	for v in s[14]: if not (v is float or v is int) or not is_finite(v): return
	var at := Deck.clamp_(ship.item, Vector3(s[14][0], s[14][1], s[14][2]))
	p.deck = [p.veh, at.x, at.y, at.z]
	p.anim = int(s[7])
	p.body_yaw = float(s[10]) if (s[10] is float or s[10] is int) and is_finite(s[10]) else p.yaw
	p.slot = clampi(int(s[8]), 0, 8)

func on_act(peer: int, kind: String, a: Array) -> void:
	var t := Meter.now()
	_on_act(peer, kind, a)
	Meter.add("> " + kind.left(24) if players.has(peer) and players[peer].ready else "> joining", t)

const NEED := {"break": 3, "place": 3, "use": 3, "slot": 1, "move": 3, "quick": 1, "craft": 2, "drop": 1, "hit": 1, "board": 1, "pack": 1, "hold": 1, "fall": 1, "nation": 1, "station": 1, "friend": 2, "apply": 1, "put_back": 2} ## how many values a request has at least
func _on_act(peer: int, kind: String, a: Array) -> void:
	var p: Dictionary = players.get(peer, {})
	if p.is_empty(): return
	if kind == "hello":
		if a.size() == 1 and a[0] is Dictionary: hello(p, a[0])
		return
	if not p.ready: return
	if kind in ["idle_here", "chat", "command"]: p.awake = Time.get_ticks_msec() # somebody is there, see part_idle.gd
	match kind:
		"start": if a.size() == 1: start_on(p, str(a[0]))
		"skin":
			if a.size() == 1 and a[0] is PackedByteArray:
				if having("dress").all(func(q): return q.dress(p, a[0])): set_skin(p, a[0])
				reface(p) # also when it was refused: their game shows the new one already
		"skins":
			if a.size() == 1 and a[0] is Array:
				for n in a[0].slice(0, 16):
					var q: Dictionary = players.get(n, {}) if n is int else {}
					if q and q.ready: send(p, "skin", {"peer": n, "png": q.skin})
		"chat": if a.size() == 1: chat(p, str(a[0]).substr(0, 240))
		"command": if a.size() == 1: tell(p, commands.run(p, str(a[0]).substr(0, 400)), "#cfd8e3")
		"console":
			if p.role == "admin":
				p.console = bool(a[0])
				if p.console: send(p, "log", "\n".join(log_lines.slice(-120)))
	if not p.started: return
	for v in a: if (v is float or v is int) and not is_finite(v): return
	var need: int = NEED.get(kind, 0)
	if a.size() < need: return
	if having("stops").any(func(q): return q.stops(p, kind, a)): return
	match kind:
		"break": act_break(p, a)
		"place": act_place(p, a)
		"use": act_use(p, a)
		"slot":
			var now_slot := clampi(int(a[0]), 0, 8)
			if now_slot != p.slot: p.struck = Time.get_ticks_msec() # another thing in the hand has to get ready first
			p.slot = now_slot
		"move": act_move(p, a)
		"quick": act_quick(p, a)
		"craft": act_craft(p, a)
		"drop": act_drop(p, a)
		"hit": act_hit(p, a)
		"close": look_into(p, "")
		"board": act_board(p, a)
		"exit": act_exit(p, a)
		"pack": act_pack(p, a)
		"hold": act_hold(p, a)
		"recall": act_recall(p, a)
		"station": station.act(p, a)
		"fall":
			var g := float(Data.planets[p.b].gravity) if p.b >= 0 else 1.0
			hurt(p, maxf(0.0, (float(a[0]) - 4.0) * g), "fall")
		"nation": nations.act(p, a)
		"friend": friends.act(p, a)
		"climb": act_climb(p, a)
		"apply": act_apply(p, a)
		"take_creative":
			if p.mode == "creative" and a.size() == 2 and Data.items.has(str(a[0])): Game.add_to(p.inv, str(a[0]), clampi(int(a[1]), 1, 99))
			p.inv_dirty = true
		"put_back": act_put_back(p, int(a[0]), int(a[1]))
		_: for q in takers(kind): if a.size() >= q[1]: q[0].act(p, kind, a)

func chat(p: Dictionary, text: String) -> void:
	text = text.strip_edges()
	if text == "": return
	if text.begins_with("/"):
		tell(p, commands.run(p, text.substr(1)), "#cfd8e3")
		return
	var tag: String = nations.tag_of(p)
	say("%s: %s" % [p.name, text])
	broadcast("chat", [("[%s] " % tag if tag else "") + p.name, text, ""])

func find(name_or_id: String) -> Dictionary:
	for p in players.values():
		if p.ready and (p.name.to_lower() == name_or_id.to_lower() or p.id == name_or_id): return p
	return {}
