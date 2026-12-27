extends Node
## One small message layer over ENet. The server decides everything that is saved; clients send requests.

signal connected
signal failed(reason: String)
signal message(kind: String, data: Variant)
signal states(data: Array)
signal blocks(body: int, data: PackedInt32Array)
signal kept_land(body: int, cx: int, cz: int, data: PackedByteArray)
signal column(body: int, cx: int, cz: int, data: PackedInt32Array)

const PORT := 24565
var server: Node = null
var peer: MultiplayerPeer ## the server's is a GlobeWire (native/src/wire.hpp): the network has a thread of its own

func _ready() -> void:
	multiplayer.peer_connected.connect(_steady)
	(multiplayer as SceneMultiplayer).peer_packet.connect(_letter)
	multiplayer.connected_to_server.connect(func(): connected.emit())
	multiplayer.connection_failed.connect(func(): failed.emit("Could not reach the server."))
	multiplayer.server_disconnected.connect(func(): failed.emit("The server closed the connection."))

## When the time to the server jumps about (Wi-Fi, a busy computer), ENet starts to throw away unreliable messages on the
## sender's side, up to all of them: a player would freeze for everybody else. Ours are small and few, so never do that.
func _steady(id: int) -> void:
	if not peer is ENetMultiplayerPeer or id != 1: return # the server's side does the same in wire.cpp
	var p: ENetPacketPeer = peer.get_peer(id)
	if p: p.throttle_configure(1000, 32, 0)
	if p and _patience() > 0: p.set_timeout(0, _patience(), _patience())

func _patience() -> int: return 300000 if "--patient" in OS.get_cmdline_user_args() else 0 ## ms. Filming without a graphics card: one picture takes many seconds

## Over the internet everything is encrypted (DTLS). The server makes its own certificate once and keeps the key beside the
## world. The certificate goes to the backend, from there to the launcher with every sign-in pass, and the game accepts no
## other. There is no way back to an open connection: a pass must never travel where others can read it.
const CERT_NAME := "globe-server"
func certificate(folder: String) -> TLSOptions:
	var key := CryptoKey.new()
	var cert := X509Certificate.new()
	var k := folder.path_join("connection.key")
	var c := folder.path_join("connection.crt")
	if not FileAccess.file_exists(k) or not FileAccess.file_exists(c) or key.load(k) != OK or cert.load(c) != OK:
		var crypto := Crypto.new()
		key = crypto.generate_rsa(2048)
		cert = crypto.generate_self_signed_certificate(key, "CN=" + CERT_NAME, "20200101000000", "20700101000000")
		if cert == null or key.save(k) != OK or cert.save(c) != OK: return null
		if OS.get_name() != "Windows": FileAccess.set_unix_permissions(k, 0x180) # only for the owner
	return TLSOptions.server(key, cert)

## secret: TLSOptions.server(...) to encrypt everything; that is work for the thread of the network too.
func host(port: int, max_players: int, secret: TLSOptions = null) -> int:
	peer = GlobeWire.new()
	var e: int = peer.start(port, max_players, 4, secret, _patience())
	if e == OK:
		multiplayer.server_relay = false # or every game would be told of every other one, and 300 who come back at once are 90,000 messages
		multiplayer.multiplayer_peer = peer
	return e

## cert: the file with the one certificate to accept, "" for a server that does not encrypt.
func join(host_name: String, port: int, cert := OS.get_environment("GLOBE_SERVER_CERT")) -> int:
	leave()
	var only := X509Certificate.new()
	if cert != "" and only.load(cert) != OK: return ERR_CANT_OPEN
	var way := ENetMultiplayerPeer.new()
	var e := way.create_client(host_name, port, 4)
	if e == OK and cert != "": e = way.host.dtls_client_setup(CERT_NAME, TLSOptions.client(only, CERT_NAME))
	peer = way
	if e == OK:
		multiplayer.multiplayer_peer = peer
	return e

## Handing a message to the network costs ten times as much as packing it, however small it is. So what the server has to
## say to a player within one frame goes out as one letter, in the same order: post() keeps it, deliver() sends it.
## The thread of the network makes the letters and packs them (wire.cpp). ENet's own packing took nine tenths of the time of
## sending, so it is off; places are small already (report.gd). Only those who listen() are told anything.
func listen(to: int, does: bool) -> void: if peer is GlobeWire: peer.listen(to, does)
func post(to: int, m: PackedByteArray) -> void: if peer is GlobeWire: peer.post(to, m)
func post_many(to: PackedInt32Array, m: PackedByteArray) -> int: return peer.post_many(to, m) if peer is GlobeWire else 0 ## returns how many are told
## Before anything reliable that does not go through post(), or it would overtake what was said before.
func deliver(to: int) -> void: if peer is GlobeWire: peer.deliver(to)
func deliver_all() -> void: if peer is GlobeWire: peer.deliver_all()
func _letter(_from: int, d: PackedByteArray) -> void:
	if server or d.size() < 4: return
	var size := d.decode_u32(0)
	if size > MOST: return
	d = d.slice(4) if size == 0 else d.slice(4).decompress(size, FileAccess.COMPRESSION_FASTLZ)
	var at := 0
	while at + 4 <= d.size():
		var n := d.decode_u32(at)
		var m: Array = bytes_to_var(d.slice(at + 4, at + 4 + n))
		at += 4 + n
		if m[0] == "": blocks.emit(m[1], m[2])
		else: message.emit(m[0], m[1])
const MOST := 1 << 26 ## bytes

func leave() -> void:
	if peer:
		peer.close()
		peer = null
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

func online() -> bool:
	return peer != null and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func act(kind: String, args: Array = []) -> void:
	if online(): _c_act.rpc_id(1, kind, args)
func send_state(s: Array) -> void:
	if online(): _c_state.rpc_id(1, s)

@rpc("any_peer", "call_remote", "reliable", 0)
func _c_act(kind: String, args: Array) -> void:
	if server: server.on_act(multiplayer.get_remote_sender_id(), kind, args)
@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func _c_state(s: Array) -> void:
	if server: server.on_state(multiplayer.get_remote_sender_id(), s)
@rpc("authority", "call_remote", "reliable", 0)
func _s_msg(kind: String, data: Variant) -> void: message.emit(kind, data)
@rpc("authority", "call_remote", "unreliable_ordered", 1)
func _s_states(d: Array) -> void: states.emit([d[0], Report.people(d[1]), Report.beasts(d[2])])
@rpc("authority", "call_remote", "reliable", 0)
func _s_blocks(body: int, d: PackedInt32Array) -> void: blocks.emit(body, d)
@rpc("authority", "call_remote", "reliable", 0)
func _s_column(body: int, cx: int, cz: int, d: PackedInt32Array) -> void: column.emit(body, cx, cz, d)
## Stored ground that replaces what this version would make (server/land.gd). Calls are numbered by name, so a
## name that sorts last keeps the numbers of the others: older games still understand "update needed".
@rpc("authority", "call_remote", "reliable", 0)
func _t_land(body: int, cx: int, cz: int, d: PackedByteArray) -> void: kept_land.emit(body, cx, cz, d)
