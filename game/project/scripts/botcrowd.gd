class_name BotCrowd
extends Node
## Many busy players in one program, each with a real connection, for tools/test_speed.sh: `-- --bots 40 --port N --seconds 30`.
## They walk, look, dig, build, hit animals, craft and talk. Where: 40% in New York, the rest alone or in small groups on Earth,
## a tenth on Oruna and a tenth in the station. `--place spread`: nobody sees more than a few others. `--place crowd`: all in one field.
## Without more they all do everything at once, the worst that can be. `--life evening`: each does one thing at a time for 20 seconds, as
## people do, and three in ten of them fight.
## More than a hundred need several programs: `--first 100` counts on from there, and `--go FILE` lets them all begin when that file is there.
## A feature makes them busy in its own way with a file scripts/bots/bot_<part>.gd:
##   static func begin(b: BotCrowd.Bot) -> void     once, after they arrived
##   static func busy(b: BotCrowd.Bot, n: int) -> void     twice a second, n counts up
## b.act(kind, values) sends a request, b.cmd("give ...") an admin command, b.near(range) gives the animals close by, b.i is the number of the bot.

class Bot:
	var i := 0
	var fights := true ## strikes, shoots and has enemies around
	var net: Node
	var name := ""
	var P := {}
	var inv: Array = []
	var got := {}
	var home := [0.0, 0.0]
	var at := [0.0, 0.0]
	var world := ""
	var beasts := {}
	var others := {}
	var time := 0.0
	var ang := 0.0
	var swings := 0
	var slot := 0
	var hole := []
	var ground: Callable
	var kept := {} ## for the parts
	var why := "" ## the server let go of it
	func act(kind: String, a: Array = []) -> void: net.act(kind, a)
	func cmd(t: String) -> void: act("command", [t])
	func near(r: float) -> Array: return beasts.values().filter(func(e): return Vector2(e[2] - P.pos[0], e[4] - P.pos[2]).length() < r)
	func news(k: String, d: Variant) -> void:
		got[k] = d
		match k:
			"inv": inv = d
			"tp": P = d
			"arrive": P = {"b": d.b, "pos": d.pos, "seq": d.seq}
			"kick": print("FAIL  %s was sent away: %s" % [name, d])
	func states(d: Array) -> void:
		time = d[0]
		for e in d[1]: others[e[0]] = e
		for e in d[2]: beasts[e[0]] = e
		if beasts.size() > 60: beasts.clear()

const CITY := [92857.0, 43336.0]
const FIELD := [72820.0, 41600.0]
const HILLS := [190300.0, 47700.0]
var bots: Array[Bot] = []
var worlds := {}
var busy := [] ## the files of the parts
var count := 40
var seconds := 30.0
var first := 0
var place := ""
var evening := false
const fight := preload("res://scripts/bots/bot_combat.gd")
const foes := preload("res://scripts/bots/bot_creatures.gd")

func _ready() -> void:
	var Main := preload("res://scripts/main.gd")
	count = int(Main.arg("--bots", "40"))
	seconds = float(Main.arg("--seconds", "30"))
	first = int(Main.arg("--first", "0"))
	place = Main.arg("--place", "")
	evening = Main.arg("--life", "") == "evening"
	Engine.max_fps = 60
	seed(1 + first)
	for n in ServerPart.NAMES:
		var path := "res://scripts/bots/bot_%s.gd" % n
		if ResourceLoader.exists(path): busy.append(load(path))
	var skins := []
	for k in 4: skins.append(SkinArt.paint(SkinArt.DEFAULT).save_png_to_buffer())
	for i in count:
		var b := Bot.new()
		b.i = first + i
		b.name = "Bot%02d" % b.i
		_where(b)
		b.ground = ground
		var holder := Node.new()
		holder.name = b.name
		add_child(holder)
		get_tree().set_multiplayer(SceneMultiplayer.new(), holder.get_path())
		b.net = preload("res://scripts/net.gd").new()
		b.net.name = "Net" # the same way from its root as on the server
		holder.add_child(b.net)
		b.net.message.connect(b.news)
		b.net.states.connect(b.states)
		b.net.failed.connect(func(t): b.why = t)
		b.net.join("127.0.0.1", int(Main.arg("--port", "24711")))
		bots.append(b)
		await get_tree().create_timer(0.02).timeout # an encrypted server lets in a few hundred a second
	if not await until(func(b): return b.net.online(), 60.0): return end("not everybody could connect")
	for b in bots:
		b.act("hello", [{"protocol": Data.PROTOCOL, "hash": Data.content_hash, "name": b.name, "token": "", "skin": skins[b.i % 4]}])
		await get_tree().create_timer(0.02).timeout # all in one moment is more than a socket of this computer can hold
	if not await until(func(b): return b.got.has("welcome"), 90.0): return end("not everybody was let in")
	for b in bots: b.act("start", ["oruna" if b.world == "oruna" else "earth"])
	if not await until(func(b): return b.got.has("arrive"), 120.0): return end("not everybody arrived")
	for b in bots:
		b.cmd("tutorial skip")
		for e in ["iron_pickaxe 1", "iron_sword 1", "stone 99", "torch 40", "bread 30", "oak_log 60"]: b.cmd("give %s %s" % [b.name, e])
		b.got.erase("tp")
		if b.world == "meridian": b.cmd("tp meridian")
		else: b.cmd("tp %.1f %.1f %.1f" % [b.at[0], ground(b.world, b.at[0], b.at[1]) + 2.0, b.at[1]])
	if not await until(func(b): return b.got.has("tp"), 60.0): return end("not everybody reached their place")
	for s in busy: if s.has_method("begin"): for b in bots: s.begin(b)
	await get_tree().create_timer(4.0).timeout
	var go: String = Main.arg("--go", "")
	if go != "":
		print("THERE %d" % count)
		var walked := Time.get_ticks_msec()
		while not FileAccess.file_exists(go):
			await get_tree().create_timer(0.1).timeout # they stay connected, and stand still
			if Time.get_ticks_msec() - walked > 180000: return end("the others never came")
	for b in bots: if b.net.online(): b.net.peer.host.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA)
	for b in bots: if not b.net.online(): print("%s has lost the server before it began: %s" % [b.name, b.why])
	print("BUSY %d" % count)
	var t := 0.0
	var step := 0.0
	var half := 0.0
	var n := 0
	var frames := 0
	var last := Time.get_ticks_usec()
	while t < seconds:
		await get_tree().process_frame
		var dt := (Time.get_ticks_usec() - last) / 1e6
		last = Time.get_ticks_usec()
		t += dt
		frames += 1
		step += dt
		half += dt
		if step >= 1.0 / bots[0].got.get("rate", 15):
			for b in bots: _walk(b, minf(step, 0.3))
			step = 0.0
		if half >= 0.5:
			half = 0.0
			n += 1
			for b in bots:
				_work(b, n)
				if evening:
					var does := (b.i * 7 + n / 40) % (busy.size() + 2) # fighting counts three times
					b.fights = does >= busy.size() or busy[does] == fight
					if b.fights: fight.busy(b, n)
					elif busy[does] != foes: busy[does].busy(b, n)
					foes.busy(b, n)
				else: for s in busy: s.busy(b, n)
	var all := 0.0
	var most := 0.0
	var enemies := {}
	for b in bots: for e in b.near(60.0): if Data.animals[e[1]].group != "herd": enemies[e[0]] = true
	for b in bots:
		if not b.net.online(): continue
		var kb: float = b.net.peer.host.pop_statistic(ENetConnection.HOST_TOTAL_RECEIVED_DATA) / 1024.0 / t
		all += kb
		most = maxf(most, kb)
	print("NET ", JSON.stringify({"average": snappedf(all / count, 0.1), "most": snappedf(most, 0.1), "foes": enemies.size(), "players": count, "fps": roundi(frames / t)}))
	print("lost ", bots.filter(func(b): return not b.net.online()).size())
	end("")

func end(why: String) -> void:
	if why != "": print("FAIL  " + why)
	for b in bots: b.net.leave()
	get_tree().quit(1 if why != "" else 0)

func until(f: Callable, sec: float) -> bool:
	var t := Time.get_ticks_msec()
	while not bots.all(f):
		if Time.get_ticks_msec() - t > sec * 1000.0:
			print("missing: ", bots.filter(func(b): return not f.call(b)).map(func(b): return b.name))
			return false
		await get_tree().process_frame
	return true

func _where(b: Bot) -> void:
	var k := b.i % 10
	b.world = "earth"
	if place == "crowd": b.home = [FIELD[0] + (b.i % 18) * 3.5, FIELD[1] + (b.i / 18) * 3.5]
	elif place == "spread": # groups of four, 700 blocks apart
		if k == 4: b.world = "oruna"
		b.home = [(120000.0 if k == 4 else HILLS[0]) + (b.i / 4 % 12) * 700.0 + b.i % 4 * 6.0, (60000.0 if k == 4 else HILLS[1]) + (b.i / 48) * 700.0]
	elif k < 4: b.home = [CITY[0] + randf_range(-20, 20), CITY[1] + randf_range(-20, 20)]
	elif k == 4: b.world = "oruna"; b.home = [120000.0 + b.i * 9.0, 60000.0]
	elif k == 5: b.world = "meridian"
	elif k < 8: b.home = [FIELD[0] + (b.i / 10) * 40.0 + k * 3.0, FIELD[1]]
	else: b.home = [HILLS[0] + b.i * 700.0, HILLS[1]]
	b.at = b.home.duplicate()
	b.ang = randf() * TAU

func ground(id: String, x: float, z: float) -> float:
	if not worlds.has(id): worlds[id] = Data.make_world(id)
	return maxf(worlds[id].height(int(floor(x)), int(floor(z))), Space.SEA) + 1.0

## In circles of 12 blocks, at walking speed.
func _walk(b: Bot, dt: float) -> void:
	if b.P.is_empty(): return
	b.ang += dt * 4.3 / 12.0
	if b.world != "meridian":
		b.at = [b.home[0] + cos(b.ang) * 12.0 - 12.0, b.home[1] + sin(b.ang) * 12.0]
		b.P.pos = [b.at[0], ground(b.world, b.at[0], b.at[1]), b.at[1]]
	b.net.send_state([b.P.seq, b.P.b, b.P.pos[0], b.P.pos[1], b.P.pos[2], b.ang, 0.0, 1, b.slot, [], b.ang, b.swings & 255, false])

func _work(b: Bot, n: int) -> void:
	if b.P.is_empty(): return
	b.swings += 1
	var p: Array = b.P.pos
	var foe := b.near(6.0)
	if not foe.is_empty(): b.act("hit", [foe[0][0]])
	elif b.world != "meridian" and b.i % 10 >= 4: # nobody digs in New York
		if b.hole.is_empty():
			b.hole = [int(floor(p[0])) + 1, int(ground(b.world, p[0] + 1.0, p[2])) - 1, int(floor(p[2]))]
			b.act("break", b.hole)
		else:
			b.act("place", b.hole)
			b.hole = []
	b.slot = n % 6
	b.act("slot", [b.slot])
	if n % 8 == b.i % 8: b.act("craft", ["oak_planks", 1])
	if n % 40 == b.i: b.act("chat", ["Hello from %s" % b.name])
	if n % 6 == b.i % 6: b.act("move", [b.slot, 12 + (n + b.i) % 12, 1])
