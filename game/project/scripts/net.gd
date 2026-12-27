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

## secret: TLSOptions.server(...) to encrypt everything; that is work for the thread of the network too.
func host(port: int, max_players: int, secret: TLSOptions = null) -> int:
	peer = GlobeWire.new()
	var e: int = peer.start(port, max_players, 4, secret, _patience())
	if e == OK:
		multiplayer.server_relay = false # or every game would be told of every other one, and 300 who come back at once are 90,000 messages
		multiplayer.multiplayer_peer = peer
	return e

func join(host_name: String, port: int) -> int:
	leave()
	var way := ENetMultiplayerPeer.new()
	var e := way.create_client(host_name, port, 4)
	peer = way
	if e == OK:
		multiplayer.multiplayer_peer = peer
	return e

## Nothing is packed by ENet itself: its range coder took nine tenths of the time of sending, on the one thread that has to do
## everything else too. Places are small already (report.gd) and the rest is packed here, in a fiftieth of that time.
const SMALL := 200 ## bytes that are not worth packing
func _post_off(to: int) -> void:
	var b := var_to_bytes(mail[to])
	if b.size() < SMALL: _u_mail.rpc_id(to, 0, b)
	else: _u_mail.rpc_id(to, b.size(), b.compress(FileAccess.COMPRESSION_FASTLZ))

## Handing a message to the network costs ten times as much as packing it, however small it is. So what the server has to
## say to a player within one frame goes out as one message, in the same order: post() keeps it, deliver() sends it.
var mail := {} ## player -> [messages as bytes]
func post(to: int, m: PackedByteArray) -> void:
	if mail.has(to): mail[to].append(m)
	else: mail[to] = [m]
## Before anything reliable that does not go through post(), or it would overtake what was said before.
func deliver(to: int) -> void:
	if not mail.has(to): return
	_post_off(to)
	mail.erase(to)
func deliver_all() -> void:
	for to in mail: _post_off(to)
	mail.clear()
	if peer is GlobeWire: peer.flush() # and not only when the next frame begins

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
func _u_mail(size: int, b: PackedByteArray) -> void:
	for m in bytes_to_var(b if size == 0 else b.decompress(size, FileAccess.COMPRESSION_FASTLZ)):
		var d: Array = bytes_to_var(m)
		if d[0] == "": blocks.emit(d[1], d[2])
		else: message.emit(d[0], d[1])
