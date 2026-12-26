extends "res://scripts/selftest.gd"
## Several players at one loot chest, each its own program, run by tools/test_loot.sh. Ann is the admin who sets
## the scene, Ben and Cat are ordinary players, Dan comes days later, after the server died without warning.

var who := ""
var at := Vector3i.ZERO ## the middle of the made-up place
var vault := Vector3i.ZERO
var peers := {}
var looted := []
var world_ := {}

func _ready() -> void:
	var Main := preload("res://scripts/main.gd")
	who = Main.arg("--who")
	var part := Main.arg("--part")
	Net.message.connect(_news)
	Net.blocks.connect(func(b, d): for i in range(0, d.size(), 4): core(b).remote_block(d[i], d[i + 1], d[i + 2], d[i + 3]))
	Net.column.connect(func(b, x, z, d): core(b).set_edits(x, z, d))
	Net.join("127.0.0.1", int(Main.arg("--port", "24990")))
	ok("%s connects" % who, await wait(Net.online))
	Net.act("hello", [{"protocol": Data.PROTOCOL, "hash": Data.content_hash, "name": who, "token": "", "skin": SkinArt.paint(SkinArt.DEFAULT).save_png_to_buffer()}])
	await wait(func(): return got.has("welcome"))
	Data.leave_out(got.welcome.off)
	if not got.welcome.started:
		Net.act("start", ["earth"])
		await wait(func(): return got.has("arrive"))
	else: P = {"b": got.welcome.b, "pos": got.welcome.pos, "seq": got.welcome.seq}
	var q: Dictionary = Data.places.earth.filter(func(p): return p.id == "earth_test")[0]
	at = Vector3i(q.x, 200, q.z)
	vault = at + Vector3i(0, 0, 3)
	W = core(0)
	for i in [-1, 0, 1]: for j in [-1, 0, 1]: W.ensure((at.x >> 5) + i, (at.z >> 5) + j)
	if who == "Ann" and part == "one": await scene()
	else: await go(at.x + 0.5, 200.0, at.z + 0.5)
	if part == "one" and who == "Ben":
		cmd("give Ben cobblestone 5")
		cmd("give Ben torch 5")
		ok("Ben has stones and torches", await wait(func(): return count("torch") == 5 and count("cobblestone") == 5, 5))
	if who != "Ann": # everyone on this computer is an admin until they say no
		cmd("deop " + who)
		await wait(func(): return got.get("role") == "player")
		ok("%s is an ordinary player" % who, got.get("role") == "player")
	await call(part + "_" + who.to_lower())
	print("RESULT %s %s (%d failed)" % [who, "FAILED" if fails else "PASSED", fails])
	get_tree().quit(1 if fails else 0)

func core(b: int) -> GlobeWorld:
	if not world_.has(b): world_[b] = Data.make_world(Data.planets[b].id)
	return world_[b]
func _news(k: String, d: Variant) -> void:
	on_msg(k, d)
	if k == "who": peers.get_or_add(d.name, {}).merge(d, true)
	if k == "looted": looted.append(d)
func go(x: float, y: float, z: float) -> void:
	var s: int = P.seq
	cmd("tp %f %f %f" % [x, y, z])
	await wait(func(): return P.seq != s)
	await rest(0.3)
func block(p: Vector3i) -> String: return Data.blocks[maxi(0, W.get_block(p.x, p.y, p.z))].id
func use(p: Vector3i) -> Array:
	got.erase("box")
	Net.act("use", [p.x, p.y, p.z])
	await wait(func(): return got.has("box"), 3)
	return got.box[1].slots.duplicate(true) if got.has("box") else []
func things(slots: Array) -> Dictionary:
	var out := {}
	for q in slots: if q != null: out[q[0]] = out.get(q[0], 0) + q[1]
	return out
func note(k: String, v: Variant) -> void: print("NOTE %s %s %s" % [who, k, JSON.stringify(v)])

func scene() -> void:
	cmd("gamemode creative")
	await go(at.x + 0.5, 200.0, at.z + 0.5)
	cmd("fill %d 200 %d %d 206 %d air" % [at.x - 8, at.z - 8, at.x + 8, at.z + 8])
	cmd("fill %d 199 %d %d 199 %d stone" % [at.x - 8, at.z - 8, at.x + 8, at.z + 8])
	cmd("setblock %d 200 %d loot_vault" % [vault.x, vault.z])
	cmd("setblock %d 200 %d loot_crate" % [vault.x + 2, vault.z])
	cmd("setblock %d 200 %d furnace" % [vault.x - 2, vault.z])
	cmd("fill %d 200 %d %d 205 %d stone" % [at.x + 4, at.z - 8, at.x + 8, at.z - 4]) # with a shaft in it
	cmd("fill %d 201 %d %d 205 %d air" % [at.x + 6, at.z - 6, at.x + 6, at.z - 6])
	ok("the admin sets the scene", await wait(func(): return block(vault) == "loot_vault" and block(vault + Vector3i(-2, 0, 0)) == "furnace", 5), block(vault))

## Asks to be let out of the hole, and says where that led: [x, y, z] or [].
func climb() -> Array:
	var s: int = P.seq
	Net.act("climb", [])
	await wait(func(): return P.seq != s, 2.5)
	await rest(0.2)
	return P.pos if P.seq != s else []

func one_ann() -> void:
	await wait(func(): return block(Vector3i(at.x + 6, 205, at.z - 6)) == "air", 5)
	for i in 6: # a real player sends where they are 15 times a second
		stand(-0.5)
		await rest(0.15)
	var from: Array = P.pos.duplicate()
	ok("nobody is moved while they can walk away", (await climb()).is_empty(), str(P.pos))
	await go(at.x + 6.5, 201.0, at.z - 5.5)
	var to := await climb()
	ok("out of a hole in a protected place, back to where they stood", to.size() == 3 and Vector3(to[0] - from[0], to[1] - from[1], to[2] - from[2]).length() < 3.1, "%s from %s" % [to, from])
	await go(at.x + 0.5, 200.0, at.z + 0.5)
	await wait(func(): return peers.has("Ben") and peers.has("Cat"), 30)
	await rest(12.0)
	ok("the vault still stands after everyone tried to break it", block(vault) == "loot_vault", block(vault))
	note("vault", things(await use(vault)))

func looter() -> Array:
	ok("%s sees the chest" % who, await wait(func(): return block(vault) == "loot_vault", 30))
	var first := await use(vault)
	ok("%s finds loot" % who, things(first).size() >= 5, str(things(first)))
	note("vault", things(first))
	ok("%s is told to show it as open" % who, looted.size() == 1 and Data.blocks[looted[0][1][3]].id == "loot_vault_open")
	Net.act("close", [])
	ok("opening it again gives nothing new", await use(vault) == first)
	return first

func forbidden() -> void: # that the place itself can't be broken is in buildtest.gd, on a real one
	Net.act("break", [vault.x, vault.y, vault.z])
	await rest(1.7) # the server ignores hands that are too fast
	ok("%s can't break the chest" % who, block(vault) == "loot_vault")

func one_ben() -> void:
	var first := await looter()
	var i := 0
	while first[i] == null: i += 1
	var id: String = first[i][0]
	var before := count(id)
	for k in 6: Net.act("quick", [100 + i])
	await rest(0.6)
	ok("asking six times gives it once", count(id) == before + first[i][1], "%s: %d, then %d, the chest had %d" % [id, before, count(id), first[i][1]])
	var stones := slot_of("cobblestone")
	var j := 0
	while first[j] == null or j == i: j += 1
	Net.act("move", [stones, 100 + i, 5])
	Net.act("quick", [stones])
	Net.act("move", [100 + j, stones, first[j][1]])
	await rest(0.5)
	var now := await use(vault)
	ok("nothing can be put in or swapped", now[i] == null and now[j] == first[j] and inv[stones] == ["cobblestone", 5, 0], str([now[i], now[j], inv[stones]]))
	ok("the rest is still there", things(now).size() == things(first).size() - 1)
	note("left", now)
	await forbidden()
	await hold("torch")
	var torches := count("torch") # the chest may have held some too
	Net.act("place", [at.x - 1, 200, at.z])
	ok("Ben may place a torch", await wait(func(): return block(Vector3i(at.x - 1, 200, at.z)) == "torch", 3))
	Net.act("break", [at.x - 1, 200, at.z])
	ok("and take it back", await wait(func(): return block(Vector3i(at.x - 1, 200, at.z)) == "air" and count("torch") == torches, 3), str(count("torch")))
	await hold("cobblestone")
	Net.act("place", [at.x - 1, 200, at.z])
	await rest(0.4)
	ok("Ben may build in the place", await wait(func(): return block(Vector3i(at.x - 1, 200, at.z)) == "cobblestone" and count("cobblestone") == 4, 3))
	Net.act("break", [at.x - 1, 200, at.z])
	ok("and take his stone away", await wait(func(): return block(Vector3i(at.x - 1, 200, at.z)) == "air", 3))
	var side := vault + Vector3i.UP
	Net.act("place", [side.x, side.y, side.z])
	ok("but not on the chest", await wait(func(): return chat.any(func(t): return t.contains("around a loot chest")), 3) and block(side) == "air", block(side))
	note("bag", things(inv)) # one stone fewer: broken by hand it gives nothing
	Net.act("nation", ["claim"])
	await rest(0.4)
	ok("Ben can't claim the place", chat.any(func(t): return t.contains("Test Ruin belongs to everyone")) and not got.has("land"), str(chat.slice(-1)))
	got.erase("box")
	Net.act("use", [vault.x - 2, 200, vault.z])
	ok("a furnace in the place works", await wait(func(): return got.has("box") and got.box[1].type == "furnace", 3))
	await rest(2.6) # the server saves every two seconds

func one_cat() -> void:
	await looter()
	await forbidden()
	var crate := await use(vault + Vector3i(2, 0, 0))
	ok("the crate holds other things", things(crate).size() >= 2 and looted.size() == 2)
	await rest(4.0)

# ------------------------------------------------------------------ after a sudden stop of the server
func two_ben() -> void:
	ok("Ben's chest is still open for him", await wait(func(): return looted.size() == 1, 4) and Array(looted[0][1]).slice(0, 3) == [vault.x, 200, vault.z], str(looted))
	note("left", await use(vault))
	note("bag", things(inv))
	var L := await use(vault)
	for i in 9: if L[i] != null: Net.act("quick", [100 + i])
	await rest(0.5)
	ok("Ben empties it", things(await use(vault)).is_empty())
func two_dan() -> void:
	await looter()
	await forbidden()
func two_ann() -> void:
	await go(at.x + 6.5, 201.0, at.z - 5.5)
	var to := await climb()
	var far := Vector2(Space.wrap_dx(Data.planets[0], to[0] - at.x - 0.5), to[2] - at.z - 0.5).length() if to else 0.0
	ok("who wakes up in a hole gets to the land outside the place", far > 30 and far < 42 and Places.at(0, int(to[0]), int(to[2])).is_empty(), "%s, %.1f blocks from the middle" % [to, far])
	await go(at.x + 0.5, 200.0, at.z + 0.5)
	await wait(func(): return chat.has("Dan left") and chat.has("Ben left"), 40)
	cmd("gamemode creative")
	await rest(0.3)
	Net.act("break", [vault.x, vault.y, vault.z])
	ok("an admin can remove a chest", await wait(func(): return block(vault) == "air", 3), block(vault))
	await rest(2.5)

func three_ben() -> void:
	await rest(2.0)
	ok("a removed chest doesn't come back for those who opened it", looted.is_empty() and block(vault) == "air", str(looted))
