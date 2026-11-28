class_name NetSession
extends Node
## The ENet link between the Host and its clients (ticket 08). The Host runs
## the Simulation; clients send only their input and draw the Host's
## snapshots. The simulation knows nothing about this module.
##
##   Host:    host()  -> peer_joined / peer_left / peer_role_changed(id, role)
##            / input_received(id, input); role_of(id) is each client's Role.
##            start_level(party, level) once, then send_snapshot(snap) every
##            tick and send_end(result) when the Level ends.
##   Client:  set_role(role) any time (sent once connected, and on change);
##            join(address) -> connected (the Host accepted) / connection_failed
##            -> started(me, party, level) -> snapshot_received(snap) ...
##            -> ended(result), or host_lost if the Host disappears (ADR 0001).
##
## The Host is player id 1; a client's player id is its ENet peer id.
## Messages are plain Variants (var_to_bytes without objects, compressed),
## so nothing a peer sends can create objects here. Inputs and snapshots are sent
## unreliable-ordered (a late one is useless); game flow is sent reliably.
## Ability presses are counted, so a press survives a lost input packet; every
## input message also repeats the latest press's aim, so its aim survives too.

signal peer_joined(id: int)
signal peer_left(id: int)
signal peer_role_changed(id: int, role: String)
signal input_received(id: int, input: Dictionary)
signal connected
signal connection_failed
signal host_lost
signal started(me: int, party: Array, level: String)
signal snapshot_received(snapshot: Dictionary)
signal ended(result: Dictionary)

const PORT := 24680
const HOST_ID := 1
const Tuning := preload("res://sim/tuning.gd")
## Every packet starts with this, then a DEFLATE-compressed var_to_bytes Dictionary.
## Compression keeps a snapshot inside one UDP packet (repeated keys shrink a lot).
const MAGIC := 0xC0
const MAX_MESSAGE := 65536
## A peer that sends nothing for this long counts as gone (ENet timeout, ms).
const TIMEOUT_MIN_MS := 2000
const TIMEOUT_MAX_MS := 4000
## A join that has not connected after this long fails (seconds).
const CONNECT_TIMEOUT := 5.0

var _peer: ENetMultiplayerPeer
var _is_host := false
var _peers: Array[int] = []
var _was_connected := false
var _connect_deadline := 0
var _presses_sent := 0
var _press_aim := Vector2.ZERO  # client: the aim of the latest ability press
var _presses_seen := {}  # peer id -> ability presses already applied
var _roles := {}  # Host: peer id -> Role key
var _my_role := "damager"  # client: the Role this player has picked


func is_host() -> bool:
	return _is_host and _peer != null


func is_active() -> bool:
	return _peer != null


## Host: the connected clients' player ids, in join order.
func peers() -> Array[int]:
	return _peers.duplicate()


## Host: the Role a client has picked ("damager" until it says otherwise).
func role_of(id: int) -> String:
	return _roles.get(id, "damager")


## Client: picks this player's Role; the Host hears it now if connected, or
## as soon as it accepts this player.
func set_role(role: String) -> void:
	if not Tuning.ROLES.has(role):
		return
	_my_role = role
	if not _is_host and _was_connected:
		_send(HOST_ID, {"t": "role", "role": role}, MultiplayerPeer.TRANSFER_MODE_RELIABLE)


## Client: this player's id (its ENet peer id), or 0 until the Host has
## accepted this player.
func my_id() -> int:
	return _peer.get_unique_id() if _peer != null and (_is_host or _was_connected) else 0


func host(port := PORT) -> Error:
	close()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 9)  # Host + 9 = a Party of 10
	if err != OK:
		return err
	_use(peer)
	_is_host = true
	return OK


func join(address: String, port := PORT) -> Error:
	close()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, port)
	if err != OK:
		return err
	_use(peer)
	_is_host = false
	_connect_deadline = Time.get_ticks_msec() + int(CONNECT_TIMEOUT * 1000)
	return OK


func close() -> void:
	if _peer != null:
		_peer.close()
	_peer = null
	_is_host = false
	_peers.clear()
	_was_connected = false
	_presses_sent = 0
	_presses_seen.clear()
	_roles.clear()


## Host: fixes the Party (no one else can join) and tells every client to start.
## party: [{id, role, position}], level: a Tuning.LEVELS key.
func start_level(party: Array, level: String) -> void:
	_peer.refuse_new_connections = true
	_send(0, {"t": "start", "party": party, "level": level}, MultiplayerPeer.TRANSFER_MODE_RELIABLE)


## Host: sends one simulation snapshot to every client.
func send_snapshot(snapshot: Dictionary) -> void:
	_send(0, {"t": "snap", "s": snapshot}, MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED)


## Host: tells every client the Level is over (outcome and stats).
func send_end(result: Dictionary) -> void:
	_send(0, {"t": "end", "r": result}, MultiplayerPeer.TRANSFER_MODE_RELIABLE)


## Client: sends this tick's input message to the Host.
func send_input(input: Dictionary) -> void:
	if input.get("ability", false):
		_presses_sent += 1
		_press_aim = input.get("ability_aim", Vector2.ZERO)
	var msg := {
		"t": "in", "move": input.get("move", Vector2.ZERO), "aim": input.get("aim", Vector2.ZERO),
		"attack": input.get("attack", false), "presses": _presses_sent, "press_aim": _press_aim,
	}
	_send(HOST_ID, msg, MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED)


func _use(peer: ENetMultiplayerPeer) -> void:
	_peer = peer
	_peer.peer_connected.connect(_on_peer_connected)
	_peer.peer_disconnected.connect(_on_peer_disconnected)


func _send(to: int, msg: Dictionary, mode: MultiplayerPeer.TransferMode) -> void:
	if _peer == null or _peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	_peer.transfer_mode = mode
	_peer.set_target_peer(to)
	_peer.put_packet(encode(msg))


func _process(_delta: float) -> void:
	if _peer == null:
		return
	var peer := _peer
	peer.poll()
	if peer != _peer:
		return  # a signal handler closed or replaced the session
	if not _is_host:
		var status := peer.get_connection_status()
		if status == MultiplayerPeer.CONNECTION_DISCONNECTED \
				or (not _was_connected and Time.get_ticks_msec() > _connect_deadline):
			var was := _was_connected
			close()
			(host_lost if was else connection_failed).emit()
			return
	while _peer == peer and peer.get_available_packet_count() > 0:
		var from := peer.get_packet_peer()
		var msg := decode(peer.get_packet())
		if not msg.is_empty():
			_handle(from, msg)


func _handle(from: int, msg: Dictionary) -> void:
	match [_is_host, msg.get("t")]:
		[true, "in"]:
			if not from in _peers:
				return
			var presses: int = msg.get("presses", 0) if msg.get("presses") is int else 0
			var input := {"move": msg.get("move"), "aim": msg.get("aim"), "attack": msg.get("attack"),
				"ability": presses > _presses_seen.get(from, 0), "ability_aim": msg.get("press_aim")}
			_presses_seen[from] = maxi(presses, _presses_seen.get(from, 0))
			input_received.emit(from, input)
		[true, "role"]:
			var role: Variant = msg.get("role")
			if from in _peers and role is String and Tuning.ROLES.has(role) and _roles.get(from) != role:
				_roles[from] = role
				peer_role_changed.emit(from, role)
		[false, "welcome"]:
			if not _was_connected:
				_was_connected = true
				_set_timeout(_peer.get_peer(HOST_ID))
				set_role(_my_role)
				connected.emit()
		[false, "start"]:
			if msg.get("party") is Array and msg.get("level") is String:
				started.emit(my_id(), msg["party"], msg["level"])
		[false, "snap"]:
			if msg.get("s") is Dictionary:
				snapshot_received.emit(msg["s"])
		[false, "end"]:
			if msg.get("r") is Dictionary:
				ended.emit(msg["r"])


func _on_peer_connected(id: int) -> void:
	if _is_host:
		_set_timeout(_peer.get_peer(id))
		_peers.append(id)
		_send(id, {"t": "welcome"}, MultiplayerPeer.TRANSFER_MODE_RELIABLE)
		peer_joined.emit(id)


func _on_peer_disconnected(id: int) -> void:
	if _is_host and id in _peers:
		_peers.erase(id)
		_presses_seen.erase(id)
		_roles.erase(id)
		peer_left.emit(id)


static func encode(msg: Dictionary) -> PackedByteArray:
	var out := PackedByteArray([MAGIC])
	out.append_array(var_to_bytes(msg).compress(FileAccess.COMPRESSION_DEFLATE))
	return out


## The message in a packet, or {} for anything that isn't one of ours.
static func decode(packet: PackedByteArray) -> Dictionary:
	if packet.size() < 2 or packet[0] != MAGIC:
		return {}
	var bytes := packet.slice(1).decompress_dynamic(MAX_MESSAGE, FileAccess.COMPRESSION_DEFLATE)
	# Only Dictionaries are ours; skip anything else without decoding it.
	if bytes.size() < 8 or bytes.decode_u32(0) & 0xFF != TYPE_DICTIONARY:
		return {}
	var msg: Variant = bytes_to_var(bytes)
	return msg if msg is Dictionary else {}


static func _set_timeout(packet_peer: ENetPacketPeer) -> void:
	if packet_peer != null:
		packet_peer.set_timeout(0, TIMEOUT_MIN_MS, TIMEOUT_MAX_MS)


func _exit_tree() -> void:
	close()


## Round-trip time in ms: to the Host (client), or to the slowest client (Host).
func ping_ms() -> int:
	if _peer == null:
		return 0
	var worst := 0
	for id in (_peers if _is_host else [HOST_ID]):
		var pp := _peer.get_peer(id)
		if pp != null:
			worst = maxi(worst, int(pp.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)))
	return worst


## The Host's addresses on the local network, for the joining player to type.
static func local_addresses() -> Array[String]:
	var out: Array[String] = []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out
