extends "res://tests/case.gd"
## The Lobby with a Join Code on the local network (ticket 19): finding a Host
## by its code, the Party list everyone sees, and the ready rule. Host and
## clients run in this one process over localhost.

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


func _until(cond: Callable, seconds := 3.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await tree().process_frame
	return cond.call()


## A Host with a Join Code, listening for finders on its own discovery port.
func _hosting(code: String) -> Array:
	var host := _session()
	var port := _port()
	var discovery := port + 1
	host.set_player_name("Sam")
	host.set_role("support_tank")
	check_eq(host.host(port, code, discovery), OK, "host listens")
	return [host, port, discovery]


func test_join_codes_are_four_easy_to_read_characters() -> void:
	var rng := RandomNumberGenerator.new()
	var seen := {}
	for i in 50:
		var code := NetSession.new_join_code(rng)
		check_eq(code.length(), 4, "four characters")
		for ch in code:
			check(NetSession.CODE_ALPHABET.contains(ch), "%s is in the alphabet" % ch)
		seen[code] = true
	check(seen.size() > 40, "codes vary")
	for confusing in ["0", "O", "1", "I"]:
		check(not NetSession.CODE_ALPHABET.contains(confusing), "no %s (easily confused)" % confusing)


func test_a_joining_player_finds_the_host_by_its_code() -> void:
	var h := await _hosting("K7QM")
	var finder := _session()
	var found: Dictionary = await finder.find_host("k7qm", h[2], 2.0)  # typed in lower case
	check_eq(found.get("address"), "127.0.0.1", "found on this machine")
	check_eq(found.get("port"), h[1], "with its game port")
	check_eq(found.get("name"), "Sam", "and the Host's name")
	check_eq(finder.join(found["address"], found["port"]), OK, "joining starts")
	check(await _until(func() -> bool: return finder.my_id() != 0), "and connects")
	await _cleanup()


func test_a_wrong_code_finds_nothing() -> void:
	var h := await _hosting("K7QM")
	var finder := _session()
	var found: Dictionary = await finder.find_host("ABCD", h[2], 0.8)
	check(found.is_empty(), "no Host answers a different code")
	await _cleanup()


func test_a_host_that_has_started_no_longer_answers() -> void:
	var h := await _hosting("K7QM")
	var host: NetSession = h[0]
	host.start_level([{"id": 1, "role": "damager"}], "reach")
	var finder := _session()
	var found: Dictionary = await finder.find_host("K7QM", h[2], 0.8)
	check(found.is_empty(), "a started Level cannot be joined")
	await _cleanup()


func test_everyone_sees_the_party_with_names_roles_and_ready() -> void:
	var h := await _hosting("K7QM")
	var host: NetSession = h[0]
	var client := _session()
	client.set_player_name("Alex")
	client.set_role("healer_enhancer")
	client.join("127.0.0.1", h[1])
	var seen_by_client := []
	client.lobby_changed.connect(func(players: Array): seen_by_client.append(players))
	check(await _until(func() -> bool: return host.lobby().size() == 2 and host.lobby()[1].get("name") == "Alex"),
		"the Host lists the joined player by name")
	var host_entry: Dictionary = host.lobby()[0]
	check_eq([host_entry["name"], host_entry["role"], host_entry["host"], host_entry["ready"]], ["Sam", "support_tank", true, true],
		"the Host is first, ready")
	var alex: Dictionary = host.lobby()[1]
	check_eq([alex["role"], alex["ready"]], ["healer_enhancer", false], "Alex has a Role and is not ready yet")
	check(await _until(func() -> bool: return not seen_by_client.is_empty() and (seen_by_client.back() as Array).size() == 2),
		"the client sees the same Party")
	client.set_role("damager")
	client.set_ready(true)
	check(await _until(func() -> bool: return host.lobby()[1]["ready"] and host.lobby()[1]["role"] == "damager"),
		"changes reach the Host")
	check(await _until(func() -> bool: return (seen_by_client.back() as Array)[1]["ready"]), "and every client")
	await _cleanup()


func test_the_host_can_start_only_when_everyone_is_ready() -> void:
	var h := await _hosting("K7QM")
	var host: NetSession = h[0]
	var a := _session()
	var b := _session()
	a.join("127.0.0.1", h[1])
	b.join("127.0.0.1", h[1])
	check(await _until(func() -> bool: return host.lobby().size() == 3), "both joined")
	check(not host.all_ready(), "nobody ready yet")
	a.set_ready(true)
	check(await _until(func() -> bool: return host.lobby()[1]["ready"] or host.lobby()[2]["ready"]), "one is ready")
	check(not host.all_ready(), "not everyone")
	b.set_ready(true)
	check(await _until(func() -> bool: return host.all_ready()), "everyone ready: the Host may start")
	await _cleanup()


func test_a_player_leaving_the_lobby_drops_off_the_list() -> void:
	var h := await _hosting("K7QM")
	var host: NetSession = h[0]
	var client := _session()
	client.join("127.0.0.1", h[1])
	check(await _until(func() -> bool: return host.lobby().size() == 2), "joined")
	client.close()
	check(await _until(func() -> bool: return host.lobby().size() == 1, 6.0), "gone from the Party list after leaving")
	await _cleanup()


# --- Bluetooth tokens (ticket 21) ------------------------------------------------------

func test_bluetooth_lobby_names_carry_the_code_and_token() -> void:
	check_eq(NetSession.ble_name("K7QM", "AB2C"), "CG K7QM AB2C", "the advertised name")
	check_eq(NetSession.parse_ble_name("CG K7QM AB2C"), {"code": "K7QM", "token": "AB2C", "address": ""}, "read back")
	check(NetSession.parse_ble_name("Matthew's MacBook").is_empty(), "other devices' names are ignored")
	check(NetSession.parse_ble_name("CG TEST 123456").is_empty(), "so are malformed ones")
	check_eq(NetSession.parse_ble_name("CG K7QM AB2C")["address"], "", "an old name has no address")


func test_bluetooth_lobby_names_can_carry_the_hosts_address() -> void:
	var name := NetSession.ble_name("K7QM", "AB2C", "10.37.152.4")
	check(name.length() <= 24, "short enough for a Bluetooth advert")
	check_eq(NetSession.parse_ble_name(name), {"code": "K7QM", "token": "AB2C", "address": "10.37.152.4"}, "read back")
	check_eq(NetSession.ble_name("K7QM", "AB2C", "not an address"), "CG K7QM AB2C", "a bad address is left out")


## On a big network (school or apartment Wi-Fi) the Host can be outside the
## addresses a phone asks on its own; the address heard over Bluetooth is asked too.
func test_the_host_is_found_at_the_address_heard_over_bluetooth() -> void:
	var h := await _hosting("K7QM")
	var finder := _session()
	finder.ask_nearby_addresses = false  # as if the Host were outside this phone's range
	var found: Dictionary = await finder.find_host("K7QM", h[2], 0.8)
	check(found.is_empty(), "not found without the address")
	found = await finder.find_host("K7QM", h[2], 2.0, "127.0.0.1")
	check_eq(found.get("port"), h[1], "found at the address it advertised")
	await _cleanup()


## A Host with a Join Code whose Bluetooth tokens are the given ones.
func _hosting_with_tokens(tokens: Array) -> Array:
	var h := await _hosting("K7QM")
	(h[0] as NetSession).set_ble_tokens(tokens)
	return h


func _join_with_token(port: int, token: String) -> NetSession:
	var c := _session()
	c.set_player_name("Alex")
	c.set_ble_token(token)
	c.join("127.0.0.1", port)
	return c


func test_a_joiner_with_the_current_token_gets_in() -> void:
	var h := await _hosting_with_tokens(["NEW2", "OLD1"])
	var host: NetSession = h[0]
	_join_with_token(h[1], "NEW2")
	check(await _until(func() -> bool: return host.lobby().size() == 2 and host.lobby()[1]["name"] == "Alex"), "admitted")
	await _cleanup()


func test_the_previous_token_still_works_for_a_moment() -> void:
	var h := await _hosting_with_tokens(["NEW2", "OLD1"])
	var host: NetSession = h[0]
	_join_with_token(h[1], "OLD1")
	check(await _until(func() -> bool: return host.lobby().size() == 2 and host.lobby()[1]["name"] == "Alex"), "admitted with the token from just before it changed")
	await _cleanup()


func test_a_wrong_or_stale_token_is_refused_with_a_reason() -> void:
	var h := await _hosting_with_tokens(["NEW2", "OLD1"])
	var host: NetSession = h[0]
	var c := _join_with_token(h[1], "GONE")
	var reasons := []
	c.refused.connect(func(reason: String): reasons.append(reason))
	check(await _until(func() -> bool: return not reasons.is_empty(), 4.0), "the joiner is told why")
	check(String(reasons[0]).contains("same room"), "in plain words (%s)" % reasons[0])
	check(await _until(func() -> bool: return host.lobby().size() == 1, 4.0), "and is not in the Party")
	await _cleanup()


func test_a_joiner_without_bluetooth_still_gets_in_by_code() -> void:
	var h := await _hosting_with_tokens(["NEW2", "OLD1"])
	var host: NetSession = h[0]
	_join_with_token(h[1], "")
	check(await _until(func() -> bool: return host.lobby().size() == 2 and host.lobby()[1]["name"] == "Alex"), "no token, no problem")
	await _cleanup()
