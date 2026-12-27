class_name WireTest
## The server's side of the connection (native/src/wire.hpp), encrypted, with three players on this computer: `-- --selftest wire`.

const PORT := 24796
static func run(ok: Callable) -> void:
	var host: Node = (Engine.get_main_loop() as SceneTree).root.get_child(-1)
	var crypto := Crypto.new()
	var key := crypto.generate_rsa(2048)
	var secret := TLSOptions.server(key, crypto.generate_self_signed_certificate(key, "CN=globe-server", "20200101000000", "20700101000000"))
	var side := func(n: String) -> Node:
		var at := Node.new()
		at.name = n
		host.add_child(at)
		host.get_tree().set_multiplayer(SceneMultiplayer.new(), at.get_path())
		var net: Node = load("res://scripts/net.gd").new()
		net.name = "Net"
		at.add_child(net)
		return net
	var server: Node = side.call("Server")
	var ear := Ear.new()
	server.server = ear
	var came := []
	var left := []
	server.multiplayer.peer_connected.connect(func(id): came.append(id))
	server.multiplayer.peer_disconnected.connect(func(id): left.append([id, ear.heard.size()]))
	ok.call("it opens", server.host(PORT, 8, secret) == OK)
	var nets := []
	var heard := []
	for i in 3:
		var net: Node = side.call("Game%d" % i)
		heard.append([])
		net.message.connect(func(k, d): heard[i].append([k, d]))
		net.blocks.connect(func(b, d): heard[i].append([b, d]))
		var way := ENetMultiplayerPeer.new()
		way.create_client("127.0.0.1", PORT, 4)
		way.host.dtls_client_setup("globe-server", TLSOptions.client_unsafe())
		net.peer = way
		net.multiplayer.multiplayer_peer = way
		nets.append(net)
	var wait := func(f: Callable) -> bool:
		for i in 600:
			if f.call(): return true
			await host.get_tree().process_frame
		return false
	ok.call("everybody gets in", await wait.call(func(): return came.size() == 3 and nets.all(func(n): return n.online())), str(came))
	ok.call("and it knows from where", came.all(func(id): return server.peer.address(id).ends_with("127.0.0.1")), str(came.map(func(id): return server.peer.address(id))))
	var ids: Array = nets.map(func(n): return n.multiplayer.get_unique_id())
	for id in ids.slice(0, 2): server.listen(id, true)
	var long := "x".repeat(5000)
	var told: int = server.post_many(PackedInt32Array(ids), var_to_bytes(["a", 1]))
	server.post(ids[0], var_to_bytes(["", 3, PackedInt32Array([1, 2, 3, 4])]))
	server.deliver(ids[0])
	server._s_msg.rpc_id(ids[0], "b", long)
	server.post(ids[0], var_to_bytes(["c", long]))
	server.post(ids[2], var_to_bytes(["d", 1]))
	server.deliver_all()
	await wait.call(func(): return heard[0].size() >= 4 and heard[1].size() >= 1)
	ok.call("news arrive in the order they were said, long and short", heard[0] == [["a", 1], [3, PackedInt32Array([1, 2, 3, 4])], ["b", long], ["c", long]], str(heard[0].map(func(e): return e[0])))
	ok.call("only who listens is told", told == 2 and heard[1] == [["a", 1]] and heard[2].is_empty(), str([told, heard[1], heard[2]]))
	nets[1].act("bye", [1, 2])
	nets[1].multiplayer.poll()
	OS.delay_msec(40) # the network's thread hears both while this one, the game's, is busy
	nets[1].leave()
	OS.delay_msec(40)
	ok.call("last words are heard before somebody is gone", await wait.call(func(): return not left.is_empty()) and ear.heard == [[ids[1], "bye", [1, 2]]] and left[0] == [ids[1], 1], str([ear.heard, left]))
	server.peer.disconnect_peer(ids[2])
	ok.call("somebody can be sent away", await wait.call(func(): return left.size() == 2 and not nets[2].online()), str(left))
	server.leave()
	ok.call("and when it closes the others hear of it", await wait.call(func(): return not nets[0].online()))
	ear.free()
	for n in nets: n.leave()

class Ear extends Node:
	var heard := []
	func on_act(peer: int, kind: String, a: Array) -> void: heard.append([peer, kind, a])
	func on_state(_peer: int, _s: Array) -> void: pass
