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
var peer: ENetMultiplayerPeer

func _ready() -> void:
	multiplayer.peer_connected.connect(_steady)
	multiplayer.connected_to_server.connect(func(): connected.emit())
	multiplayer.connection_failed.connect(func(): failed.emit("Could not reach the server."))
	multiplayer.server_disconnected.connect(func(): failed.emit("The server closed the connection."))

## When the time to the server jumps about (Wi-Fi, a busy computer), ENet starts to throw away unreliable messages on the
## sender's side, up to all of them: a player would freeze for everybody else. Ours are small and few, so never do that.
func _steady(id: int) -> void:
	if peer == null or (server == null and id != 1): return
	var p := peer.get_peer(id)
	if p: p.throttle_configure(1000, 32, 0)
	if p and "--patient" in OS.get_cmdline_user_args(): p.set_timeout(0, 300000, 300000) # filming without a graphics card: one picture takes many seconds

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

func host(port: int, max_players: int, secret: TLSOptions = null) -> int:
	peer = ENetMultiplayerPeer.new()
	var e := peer.create_server(port, max_players, 4)
	if e == OK and secret: e = peer.host.dtls_server_setup(secret)
	if e == OK:
		peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
		multiplayer.multiplayer_peer = peer
	return e

## cert: the file with the one certificate to accept, "" for a server that does not encrypt.
func join(host_name: String, port: int, cert := OS.get_environment("GLOBE_SERVER_CERT")) -> int:
	leave()
	var only := X509Certificate.new()
	if cert != "" and only.load(cert) != OK: return ERR_CANT_OPEN
	peer = ENetMultiplayerPeer.new()
	var e := peer.create_client(host_name, port, 4)
	if e == OK and cert != "": e = peer.host.dtls_client_setup(CERT_NAME, TLSOptions.client(only, CERT_NAME))
	if e == OK:
		peer.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
		multiplayer.multiplayer_peer = peer
	return e

## Handing a message to the network costs ten times as much as packing it, however small it is. So what the server has to
## say to a player within one frame goes out as one message, in the same order: post() keeps it, deliver() sends it.
var mail := {} ## player -> [messages as bytes]
func post(to: int, m: PackedByteArray) -> void:
	if mail.has(to): mail[to].append(m)
	else: mail[to] = [m]
## Before anything reliable that does not go through post(), or it would overtake what was said before.
func deliver(to: int) -> void:
	if not mail.has(to): return
	_u_mail.rpc_id(to, mail[to])
	mail.erase(to)
func deliver_all() -> void:
	for to in mail: _u_mail.rpc_id(to, mail[to])
	mail.clear()

func leave() -> void:
	mail.clear()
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
@rpc("authority", "call_remote", "reliable", 0)
func _u_mail(l: Array) -> void:
	for m in l:
		var d: Array = bytes_to_var(m)
		if d[0] == "": blocks.emit(d[1], d[2])
		else: message.emit(d[0], d[1])
