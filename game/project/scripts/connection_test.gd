extends RefCounted
## Encrypted connections (net.gd): who gets in, who doesn't, and the key stays the same after a restart.

static func run(ok: Callable) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var d := OS.get_temp_dir().path_join("globe-connection-%d" % OS.get_process_id())
	for f in ["/a", "/b"]: DirAccess.make_dir_recursive_absolute(d + f)
	var secret: TLSOptions = Net.certificate(d + "/a")
	ok.call("the server makes a key and a certificate", secret != null and FileAccess.file_exists(d + "/a/connection.crt"))
	Net.certificate(d + "/b")
	var before := FileAccess.get_sha256(d + "/a/connection.key") + FileAccess.get_sha256(d + "/a/connection.crt")
	secret = Net.certificate(d + "/a")
	ok.call("and keeps them", before == FileAccess.get_sha256(d + "/a/connection.key") + FileAccess.get_sha256(d + "/a/connection.crt"))
	ok.call("only the owner can read the key", OS.get_name() == "Windows" or FileAccess.get_unix_permissions(d + "/a/connection.key") == 0x180)
	var port := 25000 + OS.get_process_id() % 5000
	var server := _net(tree, "server")
	ok.call("it opens its port", server.host(port, 8, secret) == OK)
	ok.call("a player with its certificate gets in", await _joins(tree, port, d + "/a/connection.crt"))
	ok.call("a player who expects another server stays out", not await _joins(tree, port, d + "/b/connection.crt"))
	ok.call("nobody gets in without encryption", not await _joins(tree, port, ""))
	ok.call("a certificate that can't be read is not passed over", _net(tree, "broken").join("127.0.0.1", port, d + "/none.crt") != OK)
	server.leave()
	ok.call("it opens its port without encryption", server.host(port + 1, 8) == OK)
	ok.call("a player who expects encryption stays out of an open server", not await _joins(tree, port + 1, d + "/a/connection.crt"))
	ok.call("an open server still works, for tests and at home", await _joins(tree, port + 1, ""))
	server.leave()
	for f in ["/a", "/b"]:
		for n in DirAccess.get_files_at(d + f): DirAccess.remove_absolute(d + f + "/" + n)
		DirAccess.remove_absolute(d + f)
	DirAccess.remove_absolute(d)

static func _net(tree: SceneTree, title: String) -> Node:
	var holder := Node.new()
	holder.name = "%s%d" % [title, Time.get_ticks_usec()]
	Net.add_child(holder)
	tree.set_multiplayer(SceneMultiplayer.new(), holder.get_path())
	var n: Node = preload("res://scripts/net.gd").new()
	n.name = "Net"
	holder.add_child(n)
	return n

static func _joins(tree: SceneTree, port: int, cert: String) -> bool:
	var n := _net(tree, "player")
	if n.join("127.0.0.1", port, cert) != OK: return false
	var end := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < end and not n.online(): await tree.process_frame
	var yes: bool = n.online()
	n.leave()
	n.get_parent().queue_free()
	return yes
