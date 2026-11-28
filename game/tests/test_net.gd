extends "res://tests/case.gd"
## The ENet link (ticket 08), with a Host and clients in this one process over
## localhost. Networking sits outside the Simulation, so these drive a real
## Simulation through the link the way the Level screen does.

const Tuning := preload("res://sim/tuning.gd")

var _nodes: Array[Node] = []


func _session() -> NetSession:
	var s := NetSession.new()
	tree().root.add_child(s)
	_nodes.append(s)
	return s


func _cleanup() -> void:
	for n in _nodes:
		if is_instance_valid(n):
			n.queue_free()
	_nodes.clear()
	await tree().process_frame


func _port() -> int:
	return 30000 + randi() % 20000


## Waits (polling every frame) until cond() is true; false on timeout.
func _until(cond: Callable, seconds := 3.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await tree().process_frame
	return cond.call()


## A Host plus `count` joined clients.
func _party(count: int) -> Array:
	var port := _port()
	var host := _session()
	check_eq(host.host(port), OK, "host listens")
	var clients: Array[NetSession] = []
	for i in count:
		var c := _session()
		check_eq(c.join("127.0.0.1", port), OK, "client starts joining")
		clients.append(c)
	var ok := await _until(func() -> bool:
		return host.peers().size() == count and clients.all(func(c: NetSession) -> bool: return c.my_id() != 0 and c.is_active()))
	check(ok, "%d client(s) connected" % count)
	return [host, clients]


func test_client_connects_and_host_sees_it() -> void:
	var host := _session()
	var client := _session()
	var port := _port()
	var joined := []
	var connected := [false]
	host.peer_joined.connect(func(id: int): joined.append(id))
	client.connected.connect(func(): connected[0] = true)
	host.host(port)
	client.join("127.0.0.1", port)
	check(await _until(func() -> bool: return connected[0] and joined.size() == 1), "connected both ways")
	check_eq(joined, [client.my_id()], "Host knows the client's player id")
	check(client.my_id() != NetSession.HOST_ID, "client id differs from the Host's")
	await _cleanup()


func test_joining_nobody_fails_cleanly() -> void:
	var client := _session()
	var failed := [false]
	client.connection_failed.connect(func(): failed[0] = true)
	client.join("127.0.0.1", _port())
	check(await _until(func() -> bool: return failed[0], NetSession.CONNECT_TIMEOUT + 2.0), "connection_failed when no Host answers")
	check(not client.is_active(), "session closed")
	await _cleanup()


func test_client_input_reaches_the_host() -> void:
	var p := await _party(1)
	var host: NetSession = p[0]
	var client: NetSession = p[1][0]
	var got := []
	host.input_received.connect(func(id: int, input: Dictionary): got.append([id, input]))
	client.send_input({"move": Vector2(0.5, 0), "aim": Vector2.UP, "attack": true, "ability": false})
	check(await _until(func() -> bool: return not got.is_empty()), "input arrived")
	if not got.is_empty():
		check_eq(got[0][0], client.my_id(), "from the client's player id")
		check_eq(got[0][1]["move"], Vector2(0.5, 0), "move")
		check_eq(got[0][1]["aim"], Vector2.UP, "aim")
		check_eq(got[0][1]["attack"], true, "attack")
		check_eq(got[0][1]["ability"], false, "no ability press")
	await _cleanup()


func test_an_ability_press_fires_once_even_when_later_inputs_repeat_it() -> void:
	var p := await _party(1)
	var host: NetSession = p[0]
	var client: NetSession = p[1][0]
	var presses := []
	host.input_received.connect(func(_id: int, input: Dictionary): presses.append(input["ability"]))
	client.send_input({"ability": true})
	for i in 3:
		await tree().process_frame
		client.send_input({"ability": false})
	check(await _until(func() -> bool: return presses.size() >= 4), "inputs arrived")
	check_eq(presses.count(true), 1, "one press, applied once")
	await _cleanup()


func test_an_aimed_press_reaches_the_host_with_its_aim_even_if_its_packet_is_lost() -> void:
	var p := await _party(1)
	var host: NetSession = p[0]
	var client: NetSession = p[1][0]
	var got := []
	host.input_received.connect(func(_id: int, input: Dictionary):
		if input["ability"]:
			got.append(input.get("ability_aim")))
	client.send_input({"ability": true, "ability_aim": Vector2(0, -0.8)})
	check(await _until(func() -> bool: return got.size() >= 1), "the press arrived")
	check_eq(got[0], Vector2(0, -0.8), "with its aim")
	# The packet carrying the next press is lost; a later one still says what it was.
	client._peer.put_packet(NetSession.encode({"t": "in", "move": Vector2.ZERO, "aim": Vector2.ZERO, "attack": false,
		"presses": 2, "press_aim": Vector2(0.5, 0)}))
	check(await _until(func() -> bool: return got.size() >= 2), "the second press arrived")
	check_eq(got[1], Vector2(0.5, 0), "with its aim, from the later packet")
	await _cleanup()


func test_start_sends_the_party_and_then_refuses_late_joiners() -> void:
	var p := await _party(1)
	var host: NetSession = p[0]
	var client: NetSession = p[1][0]
	var start := []
	client.started.connect(func(me: int, party: Array, level: String): start.append([me, party, level]))
	var party := [{"id": 1, "role": "damager"}, {"id": client.my_id(), "role": "damager"}]
	host.start_level(party, "practice")
	check(await _until(func() -> bool: return not start.is_empty()), "client told to start")
	if not start.is_empty():
		check_eq(start[0][0], client.my_id(), "client learns its own id")
		check_eq(start[0][1].size(), 2, "whole Party")
		check_eq(start[0][2], "practice", "Level")

	var late := _session()
	var failed := [false]
	late.connection_failed.connect(func(): failed[0] = true)
	late.join("127.0.0.1", _port_of(host))
	check(await _until(func() -> bool: return failed[0] or host.peers().size() > 1, NetSession.CONNECT_TIMEOUT + 2.0), "late joiner resolved")
	check_eq(host.peers().size(), 1, "Party stays fixed once the Level starts")
	await _cleanup()


func _port_of(host: NetSession) -> int:
	return host._peer.host.get_local_port()


func test_snapshots_and_the_end_reach_every_client() -> void:
	var p := await _party(2)
	var host: NetSession = p[0]
	var clients: Array = p[1]
	var snaps := [0, 0]
	var ends := [{}, {}]
	for i in 2:
		clients[i].snapshot_received.connect(func(s: Dictionary): snaps[i] = s["tick"])
		clients[i].ended.connect(func(r: Dictionary): ends[i] = r)
	var sim := Simulation.new([{"id": 1}, {"id": clients[0].my_id()}, {"id": clients[1].my_id()}])
	for t in 3:
		sim.step()
		host.send_snapshot(sim.snapshot())
	host.send_end({"outcome": "won", "kills": 4})
	check(await _until(func() -> bool: return not ends[0].is_empty() and not ends[1].is_empty()), "end reached both")
	check_eq(snaps, [3, 3], "both clients have the latest snapshot")
	check_eq(ends[1].get("kills"), 4, "stats arrive")
	await _cleanup()


func test_a_shot_from_the_client_damages_a_grunt_for_both_players() -> void:
	var p := await _party(1)
	var host: NetSession = p[0]
	var client: NetSession = p[1][0]
	var them := client.my_id()
	var sim := Simulation.new([{"id": 1, "position": Vector2(0, -200)}, {"id": them}])
	var grunt := sim.spawn_enemy("grunt", Vector2(200, 0))
	host.input_received.connect(func(id: int, input: Dictionary): sim.set_input(id, input))
	var seen := [-1.0]
	client.snapshot_received.connect(func(s: Dictionary):
		for e: Dictionary in s["enemies"]:
			if e["id"] == grunt:
				seen[0] = e["health"])
	client.send_input({"aim": Vector2.RIGHT, "attack": true})
	await _until(func() -> bool: return false, 0.2)  # let the input arrive
	sim.step()
	host.send_snapshot(sim.snapshot())
	var full: float = Tuning.ENEMIES["grunt"]["max_health"]
	check(await _until(func() -> bool: return seen[0] >= 0.0), "client got the snapshot")
	check_near(seen[0], full - Tuning.ROLES["damager"]["attack"]["damage"], "client sees the damage")
	await _cleanup()


func test_a_client_leaving_is_reported_and_the_host_keeps_running() -> void:
	var p := await _party(2)
	var host: NetSession = p[0]
	var clients: Array = p[1]
	var left := []
	host.peer_left.connect(func(id: int): left.append(id))
	var gone: int = clients[0].my_id()
	clients[0].close()
	check(await _until(func() -> bool: return not left.is_empty(), 6.0), "Host noticed the leave")
	check_eq(left, [gone], "the right player left")
	check(host.is_active(), "Host still running")
	var got := [false]
	clients[1].snapshot_received.connect(func(_s: Dictionary): got[0] = true)
	host.send_snapshot(Simulation.new([{"id": 1}]).snapshot())
	check(await _until(func() -> bool: return got[0]), "remaining client still gets snapshots")
	await _cleanup()


func test_the_host_going_away_is_reported_to_clients() -> void:
	var p := await _party(1)
	var host: NetSession = p[0]
	var client: NetSession = p[1][0]
	var lost := [false]
	client.host_lost.connect(func(): lost[0] = true)
	host.close()
	check(await _until(func() -> bool: return lost[0], 6.0), "client told the Host is gone")
	check(not client.is_active(), "client session closed")
	await _cleanup()


func test_messages_that_are_not_ours_are_ignored() -> void:
	var p := await _party(1)
	var host: NetSession = p[0]
	var client: NetSession = p[1][0]
	var got := []
	host.input_received.connect(func(id: int, input: Dictionary): got.append(input))
	client._peer.set_target_peer(1)
	client._peer.put_packet("not a message at all".to_utf8_buffer())
	client._peer.put_packet(NetSession.encode({"t": "snap", "s": {}}))  # a Host-only message
	client._peer.put_packet(NetSession.encode({"t": "in", "presses": "lots"}))
	await _until(func() -> bool: return false, 0.3)
	check(got.size() <= 1, "garbage ignored")
	if got.size() == 1:
		check_eq(got[0]["ability"], false, "a bad press count is not a press")
	await _cleanup()


func test_a_busy_snapshot_fits_in_one_packet() -> void:
	var party := []
	for i in 4:
		party.append({"id": i + 1, "position": Vector2(i * 50, 0)})
	var sim := Simulation.new(party)
	for i in 30:
		sim.spawn_enemy("grunt", Vector2.from_angle(i) * 400.0)
	for p: Dictionary in party:
		sim.set_input(p["id"], {"aim": Vector2.RIGHT, "attack": true})
	sim.step()
	var size := NetSession.encode({"t": "snap", "s": sim.snapshot()}).size()
	check(size < 1200, "4 players + 30 grunts is %d bytes, under one UDP packet" % size)


func test_a_client_role_reaches_the_host_before_and_after_connecting() -> void:
	var port := _port()
	var host := _session()
	host.host(port)
	var client := _session()
	client.set_role("support_tank")  # picked before joining
	client.join("127.0.0.1", port)
	var changes := []
	host.peer_role_changed.connect(func(id: int, role: String): changes.append([id, role]))
	check(await _until(func() -> bool: return host.role_of(client.my_id()) == "support_tank" and client.my_id() != 0),
		"the Role picked before joining arrives")
	client.set_role("healer_enhancer")
	check(await _until(func() -> bool: return host.role_of(client.my_id()) == "healer_enhancer"), "a later change arrives")
	client.set_role("wizard")
	client._send(1, {"t": "role", "role": "wizard"}, MultiplayerPeer.TRANSFER_MODE_RELIABLE)
	await _until(func() -> bool: return false, 0.3)
	check_eq(host.role_of(client.my_id()), "healer_enhancer", "an unknown Role is ignored")
	check_eq(changes.back(), [client.my_id(), "healer_enhancer"], "the Host is told about changes")
	await _cleanup()
