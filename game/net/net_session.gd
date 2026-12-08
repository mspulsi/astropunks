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
## Lobby (ticket 19): a Host started with a Join Code answers finders on the
## discovery port, and keeps the Party list (lobby(): name, Role, ready) that it
## sends to every client on each change (lobby_changed). Clients report their
## name, Role and ready state with set_player_name / set_role / set_ready.
## Finding: find_host(code) asks every address on this device's local subnet
## (and this machine) directly. iOS does not let apps broadcast without a
## special entitlement, so it is a sweep of unicast queries, not a broadcast;
## it covers home Wi-Fi and phone hotspots (a /24 or smaller). On bigger
## networks (school or apartment Wi-Fi) the Host can be outside that range, so a
## Host also advertises its address over Bluetooth and the finder asks it too.
##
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
signal lobby_changed(players: Array)
## Mid-Level (ticket 22). Host: a player dropped out / came back as themselves.
signal player_lost(player_id: int)
signal player_rejoined(player_id: int)
## Client: the Host's word on the Party after someone left
## ({state: "deciding" | "waiting" | "resumed" | "continued", lost: [{id, name}]}).
signal party_state_changed(state: Dictionary)
## Client: the Host turned this player away (e.g. a wrong Bluetooth token), with why.
signal refused(reason: String)
## Client: the Level failed and the Host is choosing to retry or quit (ticket 26).
signal level_failed(beacon: String)
## Client: the Host restarted the Level from its last Checkpoint (or the start).
signal level_restarted
## Host: a client asked to swap Role at a Beacon (ticket 15); the Simulation decides.
signal role_requested(player_id: int, role: String)

const PORT := 24680
const DISCOVERY_PORT := 24681
## Join Codes use these characters only: no 0/O or 1/I to mix up.
const CODE_ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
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

## Whether find_host asks this machine and every address on its local subnets
## (tests turn it off to stand for a Host outside that range).
var ask_nearby_addresses := true
var _peer: ENetMultiplayerPeer
var _is_host := false
var _peers: Array[int] = []
var _was_connected := false
var _connect_deadline := 0
var _presses_sent := 0
var _press_aim := Vector2.ZERO  # client: the aim of the latest ability press
var _presses_seen := {}  # peer id -> ability presses already applied
var _roles := {}  # Host: peer id -> Role key
var _my_role := "damager"  # the Role this player has picked
var _names := {}  # Host: peer id -> display name
var _ready := {}  # Host: peer id -> ready
var _my_name := "Player"
var _my_ready := false
var _code := ""  # Host: this game's Join Code ("" for none)
var _discovery: PacketPeerUDP = null  # Host: answers finders while the Lobby is open
var _started := false
var _game_port := PORT
var _party: Array = []  # Host: the Party sent at Start
var _level := ""
var _player_of := {}  # Host: peer id -> player id, for players who rejoined on a new connection
var _lost := {}  # Host: player id -> true while that player is gone mid-Level
var _rejoin_as := 0  # client: rejoining as this player
var _last_host := {}  # client: {address, port} of the Host it last joined
var _ble_tokens: Array = []  # Host: Bluetooth tokens a joiner may present (all this Lobby advertised)
var _ble_checked := {}  # Host: peer id -> true once its token (or lack of one) was checked
var _my_ble_token := ""  # client: the token heard from the Host over Bluetooth ("" for none)
var _joined_mid_level := false  # client: the latest start was getting back into a Level under way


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


## Picks this player's Role. A client's Host hears it now if connected, or as
## soon as it accepts this player; a Host's own Role goes in its Party list.
func set_role(role: String) -> void:
	if not Tuning.ROLES.has(role):
		return
	_my_role = role
	_tell_host()


## This player's display name, shown in the Lobby and over their character.
func set_player_name(display_name: String) -> void:
	_my_name = display_name.strip_edges().left(24) if display_name.strip_edges() != "" else "Player"
	_tell_host()


## Client: ready (or not) for the Host to start.
func set_ready(ready: bool) -> void:
	_my_ready = ready
	_tell_host()


func _tell_host() -> void:
	if _is_host:
		_lobby_update()
	elif _was_connected:
		_send(HOST_ID, {"t": "me", "role": _my_role, "name": _my_name, "ready": _my_ready, "ble": _my_ble_token},
			MultiplayerPeer.TRANSFER_MODE_RELIABLE)


## The Party in the Lobby: the Host first, then clients in join order, each
## {id, name, role, ready, host}. The Host counts as ready.
func lobby() -> Array:
	var out := [{"id": HOST_ID, "name": _my_name, "role": _my_role, "ready": true, "host": true}]
	for id in _peers:
		out.append({"id": id, "name": _names.get(id, "Player"), "role": role_of(id), "ready": _ready.get(id, false), "host": false})
	return out


## Host: true when every joined player is ready (or nobody has joined).
func all_ready() -> bool:
	return _peers.all(func(id: int) -> bool: return _ready.get(id, false))


## Host: sends the Party list to every client and tells this screen.
func _lobby_update() -> void:
	if not _is_host or _peer == null:
		return
	var players := lobby()
	_send(0, {"t": "lobby", "players": players, "code": _code}, MultiplayerPeer.TRANSFER_MODE_RELIABLE)
	lobby_changed.emit(players)


## Host: the Bluetooth tokens joiners may present (ticket 21): every one this
## Lobby has advertised. A joiner presenting any other token
## is refused; a joiner with no token (Bluetooth off or denied, or typed the
## code without hearing the Host) is let in, as decided on 2026-11-29.
func set_ble_tokens(tokens: Array) -> void:
	_ble_tokens = tokens.duplicate()


## Client: the token heard from the Host over Bluetooth, sent with this player's details.
func set_ble_token(token: String) -> void:
	_my_ble_token = token


## The name a Host advertises over Bluetooth: "CG <code> <token> <address>",
## the address (IPv4) as 8 hex digits to keep it short; left out if not valid.
static func ble_name(code: String, token: String, address := "") -> String:
	var name := "CG %s %s" % [code, token]
	var parts := address.split(".")
	if parts.size() == 4 and Array(parts).all(func(p: String) -> bool: return p.is_valid_int() and int(p) >= 0 and int(p) <= 255):
		name += " " + "".join(Array(parts).map(func(p: String) -> String: return "%02X" % int(p)))
	return name


## {code, token, address} from an advertised name ("" for no address), or {} if
## it isn't one of ours.
static func parse_ble_name(advertised: String) -> Dictionary:
	var parts := advertised.strip_edges().split(" ")
	if not parts.size() in [3, 4] or parts[0] != "CG":
		return {}
	for p in [parts[1], parts[2]]:
		if p.length() != 4 or not Array(p.split("")).all(func(ch: String) -> bool: return CODE_ALPHABET.contains(ch)):
			return {}
	var address := ""
	if parts.size() == 4:
		if parts[3].length() != 8 or not parts[3].is_valid_hex_number():
			return {}
		var bytes := []
		for i in 4:
			bytes.append(str(parts[3].substr(i * 2, 2).hex_to_int()))
		address = ".".join(bytes)
	return {"code": parts[1], "token": parts[2], "address": address}


## A random Join Code.
static func new_join_code(rng: RandomNumberGenerator) -> String:
	var code := ""
	for i in 4:
		code += CODE_ALPHABET[rng.randi() % CODE_ALPHABET.length()]
	return code


## Client: this player's id (its ENet peer id), or 0 until the Host has
## accepted this player.
func my_id() -> int:
	return _peer.get_unique_id() if _peer != null and (_is_host or _was_connected) else 0


## Hosts a game. With a code, finders asking for it on discovery_port are
## answered until the Level starts.
func host(port := PORT, code := "", discovery_port := DISCOVERY_PORT) -> Error:
	close()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 9)  # Host + 9 = a Party of 10
	if err != OK:
		return err
	_use(peer)
	_is_host = true
	_code = code.to_upper()
	_game_port = port
	if _code != "":
		_discovery = PacketPeerUDP.new()
		if _discovery.bind(discovery_port) != OK:
			_discovery = null
	return OK


## Client: reconnects to a Host mid-Level as player_id (after this phone lost
## its connection). The Host lets it back in only while the Party waits for that
## player; then started fires again with that player's id.
func rejoin(address: String, port: int, player_id: int) -> Error:
	var err := join(address, port)
	_rejoin_as = player_id
	return err


## Client: true when the latest start put this phone back into a Level already
## under way (ticket 22), so it skips the countdown.
func joined_mid_level() -> bool:
	return _joined_mid_level


## Client: {address, port} of the Host this phone last joined ({} if none).
func last_host() -> Dictionary:
	return _last_host.duplicate()


## Host: lets lost players reconnect (the Party is waiting for them) or not.
func allow_rejoin(allowed: bool) -> void:
	if _peer != null and _is_host:
		_peer.refuse_new_connections = not allowed


## Client: asks the Host to swap this player's Role (sent reliably; the Host's
## Simulation applies it only at a Beacon in a quiet moment).
func request_role(role: String) -> void:
	if not _is_host and _was_connected:
		_send(HOST_ID, {"t": "swap", "role": role}, MultiplayerPeer.TRANSFER_MODE_RELIABLE)


## Host: the Level failed; clients wait while the Host chooses to retry from
## beacon ("" for the start) or quit (send_end).
func send_level_failed(beacon: String) -> void:
	_send(0, {"t": "failed", "beacon": beacon}, MultiplayerPeer.TRANSFER_MODE_RELIABLE)


## Host: the Level restarts from its Checkpoint; snapshots start again from tick 1.
func send_restart() -> void:
	_send(0, {"t": "restart"}, MultiplayerPeer.TRANSFER_MODE_RELIABLE)


## Host: tells every client what the Party is doing about who left.
func send_party_state(state: Dictionary) -> void:
	_send(0, {"t": "party", "state": state}, MultiplayerPeer.TRANSFER_MODE_RELIABLE)


## Client: looks for a Host with this Join Code on the local network. Returns
## {address, port, name, players}, or {} if none answered within the time.
## hint: an address to ask first (the one the Host advertised over Bluetooth).
func find_host(code: String, discovery_port := DISCOVERY_PORT, timeout := 3.0, hint := "") -> Dictionary:
	var udp := PacketPeerUDP.new()
	if udp.bind(0) != OK:
		return {}
	var query := encode({"t": "find", "code": code.strip_edges().to_upper()})
	var targets: Array[String] = []
	if hint != "":
		targets.append(hint)
	if ask_nearby_addresses:
		targets.append("127.0.0.1")
		for a in local_addresses():
			var base := a.substr(0, a.rfind(".") + 1)
			for i in range(1, 255):
				if base + str(i) != hint:
					targets.append(base + str(i))
	var end := Time.get_ticks_msec() + int(timeout * 1000)
	var next_ask := 0
	while Time.get_ticks_msec() < end:
		if Time.get_ticks_msec() >= next_ask:
			next_ask = Time.get_ticks_msec() + 700
			for t in targets:
				udp.set_dest_address(t, discovery_port)
				udp.put_packet(query)
		while udp.get_available_packet_count() > 0:
			var msg := decode(udp.get_packet())
			if msg.get("t") == "here" and msg.get("code") == code.strip_edges().to_upper() and msg.get("port") is int:
				var found := {"address": udp.get_packet_ip(), "port": msg["port"],
					"name": str(msg.get("name", "")), "players": msg.get("players", 1)}
				udp.close()
				return found
		await get_tree().process_frame
	udp.close()
	return {}


func join(address: String, port := PORT) -> Error:
	close()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, port)
	if err != OK:
		return err
	_last_host = {"address": address, "port": port}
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
	_names.clear()
	_ready.clear()
	_ble_tokens = []
	_ble_checked.clear()
	_code = ""
	_started = false
	_party = []
	_player_of.clear()
	_lost.clear()
	_rejoin_as = 0
	if _discovery != null:
		_discovery.close()
		_discovery = null


## Host: fixes the Party (no one else can join) and tells every client to start.
## party: [{id, role, position}], level: a Tuning.LEVELS key.
func start_level(party: Array, level: String) -> void:
	_peer.refuse_new_connections = true
	_started = true
	_party = party.duplicate(true)
	_level = level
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
	_answer_finders()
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
			input_received.emit(_player_of.get(from, from), input)
		[true, "swap"]:
			if from in _peers and msg.get("role") is String:
				role_requested.emit(_player_of.get(from, from), msg["role"])
		[true, "rejoin"]:
			var player: Variant = msg.get("player")
			if from in _peers and player is int and _lost.has(player):
				_take_back(from, player)
			elif from in _peers:
				_peer.get_peer(from).peer_disconnect()  # nobody to come back as
		[false, "failed"]:
			level_failed.emit(str(msg.get("beacon", "")))
		[false, "restart"]:
			level_restarted.emit()
		[false, "refused"]:
			refused.emit(str(msg.get("reason", "The Host turned you away.")))
		[false, "party"]:
			if msg.get("state") is Dictionary:
				party_state_changed.emit(msg["state"])
		[true, "role"]:
			var role: Variant = msg.get("role")
			if from in _peers and role is String and Tuning.ROLES.has(role) and _roles.get(from) != role:
				_roles[from] = role
				peer_role_changed.emit(from, role)
				_lobby_update()
		[true, "me"]:
			if not from in _peers:
				return
			if _started:
				if _player_of.has(from) or _party.any(func(p: Dictionary) -> bool: return p.get("id") == from):
					return  # a player in the Level: nothing to change mid-Level
				# A newcomer mid-Level is a lost player back through Join a game
				# (their app was closed): the one with their name, or the only one.
				if not _lost.is_empty():
					var back := -1
					for p: Dictionary in _party:
						if _lost.has(p.get("id")) and p.get("name") == msg.get("name"):
							back = p["id"]
					if back == -1 and _lost.size() == 1:
						back = _lost.keys()[0]
					if back != -1:
						_take_back(from, back)
						return
				_peer.get_peer(from).peer_disconnect()
				return
			if not _ble_checked.has(from):
				# A token is checked once, on arrival; tokens change every minute.
				_ble_checked[from] = true
				var token: Variant = msg.get("ble", "")
				if token is String and token != "" and not _ble_tokens.is_empty() and not token in _ble_tokens:
					_send(from, {"t": "refused", "reason": "Couldn't confirm you're in the same room. Stand near the Host and try again."},
						MultiplayerPeer.TRANSFER_MODE_RELIABLE)
					_peer.get_peer(from).peer_disconnect_later()
					return
			var role: Variant = msg.get("role")
			if role is String and Tuning.ROLES.has(role) and _roles.get(from) != role:
				_roles[from] = role
				peer_role_changed.emit(from, role)
			if msg.get("name") is String:
				_names[from] = (msg["name"] as String).strip_edges().left(24)
			if msg.get("ready") is bool:
				_ready[from] = msg["ready"]
			_lobby_update()
		[false, "lobby"]:
			if msg.get("players") is Array:
				lobby_changed.emit(msg["players"])
		[false, "welcome"]:
			if not _was_connected:
				_was_connected = true
				_set_timeout(_peer.get_peer(HOST_ID))
				if _rejoin_as != 0:
					_send(HOST_ID, {"t": "rejoin", "player": _rejoin_as}, MultiplayerPeer.TRANSFER_MODE_RELIABLE)
				else:
					_tell_host()
				connected.emit()
		[false, "start"]:
			if msg.get("party") is Array and msg.get("level") is String:
				_joined_mid_level = msg.get("rejoin", false) == true
				started.emit(msg["me"] if msg.get("me") is int else my_id(), msg["party"], msg["level"])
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
		_lobby_update()


func _on_peer_disconnected(id: int) -> void:
	if _is_host and id in _peers:
		_peers.erase(id)
		_presses_seen.erase(id)
		_roles.erase(id)
		_names.erase(id)
		_ready.erase(id)
		_ble_checked.erase(id)
		var player: int = _player_of.get(id, id)
		_player_of.erase(id)
		peer_left.emit(id)
		if _started and _party.any(func(p: Dictionary) -> bool: return p.get("id") == player):
			_lost[player] = true
			player_lost.emit(player)
		else:
			_lobby_update()


## Host: a lost player is back on a new connection; it plays as them again.
func _take_back(peer_id: int, player: int) -> void:
	_lost.erase(player)
	_player_of[peer_id] = player
	_send(peer_id, {"t": "start", "party": _party, "level": _level, "me": player, "rejoin": true}, MultiplayerPeer.TRANSFER_MODE_RELIABLE)
	player_rejoined.emit(player)


## Host: answers "who has this code?" queries while the Lobby is open.
func _answer_finders() -> void:
	if _discovery == null:
		return
	while _discovery.get_available_packet_count() > 0:
		var msg := decode(_discovery.get_packet())
		# Answered while the Lobby is open, and mid-Level while the Party waits for someone.
		if msg.get("t") != "find" or msg.get("code") != _code or (_started and _peer.refuse_new_connections):
			continue
		_discovery.set_dest_address(_discovery.get_packet_ip(), _discovery.get_packet_port())
		_discovery.put_packet(encode({"t": "here", "code": _code, "port": _game_port, "name": _my_name,
			"players": _peers.size() + 1}))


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
## The address to advertise over Bluetooth: Wi-Fi (en0 on iPhone) or, when this
## phone is the Personal Hotspot, its hotspot network (bridge*); "" if neither.
static func lan_address() -> String:
	var best := ""
	for iface: Dictionary in IP.get_local_interfaces():
		var name := str(iface.get("name", ""))
		for a: String in iface.get("addresses", []):
			if a.count(".") != 3 or a.begins_with("127.") or a.begins_with("169.254."):
				continue
			if name.begins_with("bridge"):
				return a
			if name == "en0" and best == "":
				best = a
	return best


static func local_addresses() -> Array[String]:
	var out: Array[String] = []
	for a in IP.get_local_addresses():
		if a.count(".") == 3 and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	return out
