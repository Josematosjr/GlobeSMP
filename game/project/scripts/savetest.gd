extends Node
## Helper for tools/test_saves.py: joins a server and prints what a player sees there, so that two versions of the
## game can be compared. `-- --savetest look --port N --at x,z` or `-- --savetest build --port N --at x,z --block glass`

var got := {}
var lands := {}
var cols := {}

func _ready() -> void:
	var Main := preload("res://scripts/main.gd")
	Net.message.connect(func(k, d): got[k] = d)
	Net.column.connect(func(b, x, z, d): cols[[b, x, z]] = d)
	if Net.has_signal("kept_land"): Net.connect("kept_land", func(b, x, z, d): lands[[b, x, z]] = d)
	Net.join("127.0.0.1", int(Main.arg("--port")))
	await wait(Net.online)
	Net.act("hello", [{"protocol": Data.PROTOCOL, "hash": Data.content_hash, "name": Main.arg("--name", "Tester"), "token": OS.get_environment("GLOBE_TEST_TOKEN"), "skin": PackedByteArray()}])
	if not await wait(func(): return got.has("welcome")): return done("REFUSED %s" % str(got.get("kick")))
	Data.leave_out(got.welcome.get("off", {}))
	var at := Main.arg("--at", "0,0").split(",")
	var x := int(at[0])
	var z := int(at[1])
	if not got.welcome.started:
		Net.act("start", ["earth"])
		await wait(func(): return got.has("arrive"))
	print("BAG %s" % JSON.stringify(got.get("inv", [])))
	print("AT %s %s" % [got.welcome.b, got.welcome.pos])
	got.erase("tp")
	Net.act("command", ["gamemode creative"])
	Net.act("command", ["tp %d 200 %d" % [x, z]])
	await wait(func(): return got.has("tp"))
	if Main.arg("--savetest") == "build":
		var y := int(Main.arg("--y", "210"))
		for i in int(Main.arg("--count", "20")):
			Net.act("command", ["setblock %d %d %d %s" % [x + i % 10, y + i / 10, z, Main.arg("--block", "glass")]])
			await get_tree().create_timer(0.02).timeout
		got.erase("tp") # commands are answered in order: after this answer the server has had every block
		Net.act("command", ["tp %d 200 %d" % [x, z]])
		await wait(func(): return got.has("tp"))
		await get_tree().create_timer(float(Main.arg("--stay", "3"))).timeout
		return done("BUILT")
	if Main.arg("--savetest") == "course": return done(await _course(x, z))
	await get_tree().create_timer(4.0).timeout
	var w := Data.make_world("earth")
	for k in lands: if k[0] == 0: w.set_kept(k[1], k[2], Land.unpack(lands[k]), false) if w.has_method("set_kept") else null
	for k in cols: if k[0] == 0: w.apply_edits(k[1], k[2], cols[k], false)
	# the picture: every block in the column and its eight neighbours, by name
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	var names := PackedStringArray()
	for b in Data.blocks: names.append(b.id)
	for cz in range((z >> 5) - 1, (z >> 5) + 2):
		for cx in range((x >> 5) - 1, (x >> 5) + 2):
			w.ensure(cx, cz)
			for lz in 32: for lx in 32:
				var s := ""
				for y in 256: s += names[w.get_block(cx * 32 + lx, y, cz * 32 + lz)] + ","
				h.update(s.to_utf8_buffer())
	done("PICTURE %s kept %d columns %d" % [h.finish().hex_encode().left(16), lands.size(), cols.size()])

## May an ordinary player build here, and is it said to be raced on?
func _course(x: int, z: int) -> String:
	Race.leave_out(got.welcome.get("courses_off", {}))
	var seen := {}
	Net.blocks.connect(func(_b: int, d: PackedInt32Array): for i in range(0, d.size(), 4): seen[Vector3i(d[i], d[i + 1], d[i + 2])] = d[i + 3])
	for i in 4: Net.act("command", ["setblock %d 200 %d stone" % [x + i, z]])
	Net.act("command", ["clear"])
	Net.act("command", ["give Tester oak_planks 5"])
	Net.act("command", ["gamemode survival"])
	got.erase("tp")
	Net.act("command", ["tp %.1f 201 %.1f" % [x + 0.5, z + 0.5]])
	await wait(func(): return got.has("tp"))
	await wait(func(): return got.get("inv", []).any(func(e): return e != null and e[0] == "oak_planks"), 3.0)
	for i in 9: if got.inv[i] != null and got.inv[i][0] == "oak_planks": Net.act("slot", [i])
	var at := Vector3i(x + 2, 201, z)
	var put := false
	for i in 3: # the first time one may still be falling, or be without the planks
		seen.erase(at)
		if not put: Net.act("place", [at.x, at.y, at.z, 0])
		if not put: await wait(func(): return seen.has(at), 2.0)
		put = put or seen.get(at, 0) > 0
	return "COURSE built %s%s, raced on '%s', to claim '%s'" % [put, "" if put else " (%s)" % str(got.get("chat")), Race.road(0, x, z), Places.no_claim(0, x, z)]

func done(t: String) -> void:
	print(t)
	Net.leave()
	get_tree().quit()

func wait(cond: Callable, sec := 10.0) -> bool:
	var t := Time.get_ticks_msec() + int(sec * 1000)
	while Time.get_ticks_msec() < t:
		if cond.call(): return true
		await get_tree().process_frame
	return false
