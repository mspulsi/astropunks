extends "res://tests/case.gd"
## A player leaving mid-Level (ticket 22): the Simulation can drop a player's
## character while keeping the Party size used for scaling, and the network
## reports a lost player and lets them rejoin as their own character.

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


func _until(cond: Callable, seconds := 3.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		if cond.call():
			return true
		await tree().process_frame
	return cond.call()


# --- the Simulation ----------------------------------------------------------------

func test_continuing_without_a_player_removes_their_character() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager"}, {"id": 2, "role": "healer_enhancer", "position": Vector2(50, 0)}])
	sim.step()
	sim.remove_player(2)
	sim.step()
	var ids: Array = sim.snapshot()["players"].map(func(p: Dictionary) -> int: return p["id"])
	check_eq(ids, [1], "only player 1 is left")
	sim.set_input(2, {"move": Vector2.RIGHT})  # late input from the leaver is ignored
	sim.step()
	check_eq(sim.snapshot()["players"].size(), 1, "and stays gone")


func test_the_level_keeps_scaling_to_the_party_size_at_the_start() -> void:
	# The boss calls in grunts sized for the Party at the start, even after two left.
	var sim := Simulation.new([{"id": 1, "role": "damager"}, {"id": 2, "role": "damager"}, {"id": 3, "role": "damager"}])
	var boss := sim.spawn_enemy("warden", Vector2(300, 0))
	sim.remove_player(2)
	sim.remove_player(3)
	var max_health: float = sim.snapshot()["enemies"][0]["max_health"]
	sim.damage_enemy(boss, max_health * 0.35 / Tuning.BOSS["armor"]["damage_taken"])  # armored: into phase 2
	sim.step()
	var adds: int = sim.snapshot()["enemies"].size() - 1
	check_eq(adds, Tuning.BOSS["phases"][1]["summon"] + 2 * Tuning.BOSS["summon_per_extra_player"],
		"grunts called in for the three who started")


func test_continuing_without_the_only_standing_player_fails_the_level() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager", "health": 0.0}, {"id": 2, "role": "damager", "position": Vector2(500, 0)}])
	sim.step()
	sim.remove_player(2)
	sim.step()
	check_eq(sim.snapshot()["level"]["outcome"], "failed", "everyone left is Downed")


# --- the network ---------------------------------------------------------------------

## A started game: a Host and two clients (players 1, a, b), Level begun.
func _started() -> Array:
	var port := _port()
	var host := _session()
	host.host(port)
	var a := _session()
	var b := _session()
	a.join("127.0.0.1", port)
	b.join("127.0.0.1", port)
	check(await _until(func() -> bool: return host.peers().size() == 2 and a.my_id() != 0 and b.my_id() != 0), "both joined")
	var party := [{"id": 1, "role": "damager"}, {"id": a.my_id(), "role": "damager"}, {"id": b.my_id(), "role": "damager"}]
	host.start_level(party, "reach")
	return [host, a, b, port, party]


func test_a_client_dropping_out_mid_level_is_reported_as_a_lost_player() -> void:
	var s := await _started()
	var host: NetSession = s[0]
	var b: NetSession = s[2]
	var lost := []
	host.player_lost.connect(func(id: int): lost.append(id))
	var b_id := b.my_id()
	b.close()
	check(await _until(func() -> bool: return lost.size() == 1, 6.0), "the Host hears a player was lost")
	check_eq(lost, [b_id], "which one")
	await _cleanup()


func test_a_lost_player_can_rejoin_as_their_own_character_while_the_party_waits() -> void:
	var s := await _started()
	var host: NetSession = s[0]
	var b: NetSession = s[2]
	var b_id := b.my_id()
	var lost := []
	host.player_lost.connect(func(id: int): lost.append(id))
	b.close()
	check(await _until(func() -> bool: return lost.size() == 1, 6.0), "lost")
	host.allow_rejoin(true)  # the Host chose to wait
	var rejoined := []
	host.player_rejoined.connect(func(id: int): rejoined.append(id))
	var back := _session()
	var restarted := []
	back.started.connect(func(me: int, party: Array, level: String): restarted.append([me, party.size(), level]))
	back.rejoin("127.0.0.1", s[3], b_id)
	check(await _until(func() -> bool: return rejoined.size() == 1 and restarted.size() == 1), "rejoined")
	check_eq(rejoined, [b_id], "the Host gets the same player back")
	check_eq(restarted[0], [b_id, 3, "reach"], "the rejoined phone plays as that player in the same Level")
	check(back.joined_mid_level(), "and knows it is joining mid-Level")
	var inputs := []
	host.input_received.connect(func(id: int, _input: Dictionary): inputs.append(id))
	back.send_input({"move": Vector2.RIGHT})
	check(await _until(func() -> bool: return not inputs.is_empty()), "its input arrives")
	check_eq(inputs[0], b_id, "as that player's input")
	await _cleanup()


func test_after_continuing_without_them_a_lost_player_cannot_get_back_in() -> void:
	var s := await _started()
	var host: NetSession = s[0]
	var b: NetSession = s[2]
	var b_id := b.my_id()
	b.close()
	await _until(func() -> bool: return false, 0.2)
	host.allow_rejoin(true)  # the Host waited a moment...
	host.allow_rejoin(false)  # ...then chose to continue without them
	var back := _session()
	var failed := [false]
	back.connection_failed.connect(func(): failed[0] = true)
	var rejoined := []
	host.player_rejoined.connect(func(id: int): rejoined.append(id))
	back.rejoin("127.0.0.1", s[3], b_id)
	check(await _until(func() -> bool: return failed[0], 7.0), "the Party continued without them: no way back in")
	check(rejoined.is_empty(), "no rejoin")
	await _cleanup()


func test_only_a_lost_player_can_rejoin() -> void:
	var s := await _started()
	var host: NetSession = s[0]
	var a: NetSession = s[1]
	host.allow_rejoin(true)
	var rejoined := []
	host.player_rejoined.connect(func(id: int): rejoined.append(id))
	var impostor := _session()
	impostor.rejoin("127.0.0.1", s[3], a.my_id())  # player a is still here
	await _until(func() -> bool: return false, 1.0)
	check(rejoined.is_empty(), "a player who is still connected cannot be taken over")
	await _cleanup()


func test_a_player_who_reopens_the_app_gets_back_in_through_join_while_the_party_waits() -> void:
	# The app was closed (or the phone died): it comes back through Join a game.
	var port := _port()
	var discovery := port + 1
	var host := _session()
	host.set_player_name("Sam")
	host.host(port, "K7QM", discovery)
	var a := _session()
	a.set_player_name("Alex")
	a.join("127.0.0.1", port)
	check(await _until(func() -> bool: return host.peers().size() == 1 and a.my_id() != 0), "Alex joined")
	var alex_id := a.my_id()
	host.start_level([{"id": 1, "role": "damager", "name": "Sam"}, {"id": alex_id, "role": "healer_enhancer", "name": "Alex"}], "reach")
	var lost := []
	host.player_lost.connect(func(id: int): lost.append(id))
	a.close()
	check(await _until(func() -> bool: return lost.size() == 1, 6.0), "Alex was lost")
	var finder := _session()
	check((await finder.find_host("K7QM", discovery, 0.8)).is_empty(), "before the Host waits, the started game is not found")
	host.allow_rejoin(true)
	var found: Dictionary = await finder.find_host("K7QM", discovery, 2.0)
	check(not found.is_empty(), "while waiting, the game can be found by its code again")
	var rejoined := []
	host.player_rejoined.connect(func(id: int): rejoined.append(id))
	var started := []
	finder.started.connect(func(me: int, _party: Array, _level: String): started.append(me))
	finder.set_player_name("Alex's other phone")  # a different name: the only lost player is still theirs
	finder.join(found["address"], found["port"])
	check(await _until(func() -> bool: return rejoined.size() == 1 and started.size() == 1), "back in")
	check_eq(rejoined[0], alex_id, "as Alex's character")
	check_eq(started[0], alex_id, "playing as Alex")
	check(finder.joined_mid_level(), "told it is getting back into a Level under way (no countdown)")
	await _cleanup()


func test_a_role_swap_request_reaches_the_host_as_that_player() -> void:
	# Ticket 15: the Host's Simulation then decides whether the swap is allowed.
	var s := await _started()
	var host: NetSession = s[0]
	var a: NetSession = s[1]
	var asked := []
	host.role_requested.connect(func(id: int, role: String): asked.append([id, role]))
	a.request_role("support_tank")
	check(await _until(func() -> bool: return not asked.is_empty()), "the request arrived")
	check_eq(asked[0], [a.my_id(), "support_tank"], "from that player, for that Role")
	await _cleanup()
