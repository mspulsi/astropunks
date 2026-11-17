extends "res://tests/case.gd"
## Test seam 1: the headless simulation, driven only through player input
## messages and observed only through snapshots (ticket 06).

const Tuning := preload("res://sim/tuning.gd")

const BLAST: Dictionary = Tuning.ABILITIES["blast"]
const GRUNT: Dictionary = Tuning.ENEMIES["grunt"]
const DAMAGER: Dictionary = Tuning.ROLES["damager"]
const FAR := Vector2(5000, 5000)


# --- helpers ---------------------------------------------------------------

func _sim(party: Array) -> Simulation:
	return Simulation.new(party)


func _run(sim: Simulation, seconds: float) -> void:
	for i in roundi(seconds * Simulation.TICK_RATE):
		sim.step()


func _player(sim: Simulation, id: int) -> Dictionary:
	for p: Dictionary in sim.snapshot()["players"]:
		if p["id"] == id:
			return p
	return {}


func _enemy(sim: Simulation, id: int) -> Dictionary:
	for e: Dictionary in sim.snapshot()["enemies"]:
		if e["id"] == id:
			return e
	return {}


# --- Party -----------------------------------------------------------------

func test_party_of_several_players_appears_in_snapshot() -> void:
	var sim := _sim([
		{"id": 1, "role": "damager"},
		{"id": 2, "role": "support_tank"},
		{"id": 3, "role": "healer_enhancer"},
	])
	var players: Array = sim.snapshot()["players"]
	check_eq(players.size(), 3, "player count")
	check_eq(_player(sim, 2)["role"], "support_tank", "role")
	check_eq(_player(sim, 1)["health"], DAMAGER["max_health"], "starts at full health")
	check_eq(_player(sim, 1)["downed"], false, "not downed at start")


func test_party_of_one_is_allowed() -> void:
	var sim := _sim([{"id": 7, "role": "damager"}])
	check_eq(sim.snapshot()["players"].size(), 1, "player count")


# --- Movement and aim -------------------------------------------------------

func test_move_input_changes_position_in_next_snapshot() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	sim.set_input(1, {"move": Vector2.RIGHT})
	sim.step()
	var pos: Vector2 = _player(sim, 1)["position"]
	check(pos.x > 0.0, "moved right after one step, got %s" % pos)
	check_near(pos.y, 0.0, "no vertical drift")


func test_move_speed_matches_role_speed() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	sim.set_input(1, {"move": Vector2.RIGHT})
	_run(sim, 1.0)
	check_near(_player(sim, 1)["position"].x, DAMAGER["speed"], "distance in one second", 0.5)


func test_move_input_is_clamped_to_full_stick() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	sim.set_input(1, {"move": Vector2(50, 0)})
	_run(sim, 1.0)
	check_near(_player(sim, 1)["position"].x, DAMAGER["speed"], "oversized input moves no faster", 0.5)


func test_input_persists_until_replaced() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	sim.set_input(1, {"move": Vector2.RIGHT})
	_run(sim, 0.5)
	sim.set_input(1, {"move": Vector2.ZERO})
	var stopped_at: Vector2 = _player(sim, 1)["position"]
	_run(sim, 0.5)
	check(stopped_at.x > 0.0, "moved while stick held")
	check_eq(_player(sim, 1)["position"], stopped_at, "stays put after releasing stick")


func test_aim_input_changes_facing_in_next_snapshot() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	sim.set_input(1, {"aim": Vector2(0, -3)})
	sim.step()
	check_eq(_player(sim, 1)["facing"], Vector2.UP, "faces the aim direction, normalized")


func test_facing_follows_movement_when_not_aiming() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	sim.set_input(1, {"move": Vector2.LEFT})
	sim.step()
	check_eq(_player(sim, 1)["facing"], Vector2.LEFT, "faces where it moves")


func test_players_do_not_collide() -> void:
	var sim := _sim([
		{"id": 1, "role": "damager", "position": Vector2(0, 0)},
		{"id": 2, "role": "damager", "position": Vector2(100, 0)},
	])
	sim.set_input(1, {"move": Vector2.RIGHT})
	_run(sim, 1.0)
	check_near(_player(sim, 1)["position"].x, DAMAGER["speed"], "walked straight through a teammate", 0.5)
	check_eq(_player(sim, 2)["position"], Vector2(100, 0), "teammate not pushed")


func test_malformed_input_is_ignored() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	sim.set_input(1, {"move": "fast", "aim": 3, "ability": "yes"})
	sim.set_input(99, {"move": Vector2.RIGHT})
	sim.step()
	check_eq(_player(sim, 1)["position"], Vector2.ZERO, "bad input does not move the player")


# --- Blast ----------------------------------------------------------------

func test_blast_hits_every_enemy_within_radius_and_no_others() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	var target := sim.spawn_enemy("grunt", Vector2(200, 0))
	var near := sim.spawn_enemy("grunt", Vector2(200, BLAST["radius"] * 0.5))
	var outside := sim.spawn_enemy("grunt", Vector2(200, BLAST["radius"] + GRUNT["radius"] + 40))
	sim.set_input(1, {"ability": true})
	sim.step()
	var hurt: float = GRUNT["max_health"] - BLAST["damage"]
	check_eq(_enemy(sim, target)["health"], hurt, "auto-aimed target hit")
	check_eq(_enemy(sim, near)["health"], hurt, "enemy inside radius hit")
	check_eq(_enemy(sim, outside)["health"], GRUNT["max_health"], "enemy outside radius untouched")


func test_blast_auto_aims_at_nearest_enemy_in_range() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	var close := sim.spawn_enemy("grunt", Vector2(-150, 0))
	var other := sim.spawn_enemy("grunt", Vector2(300, 0))
	sim.set_input(1, {"aim": Vector2.RIGHT, "ability": true})
	sim.step()
	check(_enemy(sim, close)["health"] < GRUNT["max_health"], "nearest enemy hit, even behind the player")
	check_eq(_enemy(sim, other)["health"], GRUNT["max_health"], "farther enemy outside the blast untouched")


func test_blast_with_no_enemy_in_range_is_not_spent() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	var e := sim.spawn_enemy("grunt", Vector2(BLAST["range"] + 100, 0))
	sim.set_input(1, {"ability": true})
	sim.step()
	check_eq(_player(sim, 1)["ability_cooldown"], 0.0, "no cooldown when nothing to hit")
	check_eq(_enemy(sim, e)["health"], GRUNT["max_health"], "out-of-range enemy untouched")


func test_blast_respects_cooldown() -> void:
	check(GRUNT["max_health"] > BLAST["damage"], "test assumes one blast does not kill a grunt")
	var sim := _sim([{"id": 1, "role": "damager"}])
	var e := sim.spawn_enemy("grunt", Vector2(300, 0))
	sim.set_input(1, {"ability": true})
	sim.step()
	var after_first: float = _enemy(sim, e)["health"]
	check(_player(sim, 1)["ability_cooldown"] > 0.0, "cooldown starts after a blast")

	sim.set_input(1, {"ability": true})
	sim.step()
	check_eq(_enemy(sim, e)["health"], after_first, "second press during cooldown does nothing")

	_run(sim, BLAST["cooldown"])
	check_eq(_player(sim, 1)["ability_cooldown"], 0.0, "cooldown finished")
	sim.set_input(1, {"ability": true})
	sim.step()
	check(_enemy(sim, e).is_empty() or _enemy(sim, e)["health"] < after_first, "blast works again after cooldown")


func test_ability_press_fires_once() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	sim.spawn_enemy("grunt", Vector2(300, 0))
	sim.set_input(1, {"ability": true})
	sim.step()
	_run(sim, BLAST["cooldown"] + 0.5)
	var e: Dictionary = sim.snapshot()["enemies"][0]
	check_eq(e["health"], GRUNT["max_health"] - BLAST["damage"], "a single press is not repeated after cooldown")


func test_blast_does_not_hurt_players() -> void:
	var sim := _sim([
		{"id": 1, "role": "damager", "position": Vector2(0, 0)},
		{"id": 2, "role": "healer_enhancer", "position": Vector2(80, 0)},
	])
	sim.spawn_enemy("grunt", Vector2(100, 60))
	sim.set_input(1, {"ability": true})
	sim.set_input(2, {"ability": true})
	sim.step()
	check_eq(_player(sim, 1)["health"], DAMAGER["max_health"], "caster unhurt")
	check_eq(_player(sim, 2)["health"], Tuning.ROLES["healer_enhancer"]["max_health"], "teammate in the blast unhurt")


func test_blast_is_reported_as_an_event() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	sim.spawn_enemy("grunt", Vector2(200, 0))
	sim.set_input(1, {"ability": true})
	sim.step()
	var events: Array = sim.snapshot()["events"]
	check_eq(events.size(), 1, "one event")
	check_eq(events[0]["type"], "blast", "event type")
	check_eq(events[0]["player"], 1, "event caster")
	sim.step()
	check_eq(sim.snapshot()["events"].size(), 0, "events only cover the latest step")


# --- Grunts ------------------------------------------------------------------

func test_grunt_chases_nearest_living_player() -> void:
	var sim := _sim([
		{"id": 1, "role": "damager", "position": Vector2(0, 0)},
		{"id": 2, "role": "damager", "position": Vector2(1000, 0)},
	])
	var a := sim.spawn_enemy("grunt", Vector2(300, 0))
	var b := sim.spawn_enemy("grunt", Vector2(700, 0))
	_run(sim, 1.0)
	check_near(_enemy(sim, a)["position"].x, 300 - GRUNT["speed"], "grunt A moves toward player 1", 0.5)
	check_near(_enemy(sim, b)["position"].x, 700 + GRUNT["speed"], "grunt B moves toward player 2", 0.5)


func test_grunt_damages_player_on_contact() -> void:
	var sim := _sim([{"id": 1, "role": "support_tank"}])
	sim.spawn_enemy("grunt", Vector2(Tuning.PLAYER_RADIUS + GRUNT["radius"], 0))
	sim.step()
	var max_health: float = Tuning.ROLES["support_tank"]["max_health"]
	check_eq(_player(sim, 1)["health"], max_health - GRUNT["contact_damage"], "hit on contact")
	sim.step()
	check_eq(_player(sim, 1)["health"], max_health - GRUNT["contact_damage"], "not hit again before the attack interval")
	_run(sim, GRUNT["attack_interval"])
	check_eq(_player(sim, 1)["health"], max_health - 2 * GRUNT["contact_damage"], "hit again after the attack interval")


func test_grunt_does_not_damage_from_a_distance() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	sim.spawn_enemy("grunt", Vector2(300, 0))
	_run(sim, 0.5)
	check_eq(_player(sim, 1)["health"], DAMAGER["max_health"], "no damage before reaching the player")


func test_grunt_dies_at_zero_health_and_leaves_snapshots() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	var e := sim.spawn_enemy("grunt", Vector2(300, 0))
	var blasts_needed := ceili(GRUNT["max_health"] / BLAST["damage"])
	for i in blasts_needed:
		check(not _enemy(sim, e).is_empty(), "alive before blast %d" % (i + 1))
		sim.set_input(1, {"ability": true})
		sim.step()
		_run(sim, BLAST["cooldown"])
	check(_enemy(sim, e).is_empty(), "removed once health reached zero")
	_run(sim, 1.0)
	check(_enemy(sim, e).is_empty(), "stays removed")


func test_spawned_enemy_appears_in_snapshot() -> void:
	var sim := _sim([{"id": 1, "role": "damager", "position": FAR}])
	var e := sim.spawn_enemy("grunt", Vector2(10, 20))
	var snap := _enemy(sim, e)
	check_eq(snap["kind"], "grunt", "kind")
	check_eq(snap["position"], Vector2(10, 20), "position")
	check_eq(snap["health"], GRUNT["max_health"], "full health")


# --- Downed ------------------------------------------------------------------

func _down_player_one(sim: Simulation) -> void:
	for i in 60 * Simulation.TICK_RATE:
		if _player(sim, 1)["downed"]:
			return
		sim.step()


func test_player_at_zero_health_becomes_downed_not_removed() -> void:
	var sim := _sim([{"id": 1, "role": "healer_enhancer"}])
	sim.spawn_enemy("grunt", Vector2(100, 0))
	_down_player_one(sim)
	var p := _player(sim, 1)
	check(not p.is_empty(), "still in the snapshot")
	check_eq(p["downed"], true, "downed")
	check_eq(p["health"], 0.0, "health clamped at zero")


func test_downed_player_cannot_move_or_blast() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}, {"id": 2, "role": "damager", "position": FAR}])
	var e := sim.spawn_enemy("grunt", Vector2(100, 0))
	sim.set_input(1, {"move": Vector2.ZERO})
	_down_player_one(sim)
	var where: Vector2 = _player(sim, 1)["position"]
	var health: float = _enemy(sim, e)["health"]
	sim.set_input(1, {"move": Vector2.RIGHT, "ability": true})
	sim.step()
	check_eq(_player(sim, 1)["position"], where, "downed player does not move")
	check_eq(_enemy(sim, e)["health"], health, "downed player cannot blast")


func test_grunt_ignores_downed_player() -> void:
	var sim := _sim([
		{"id": 1, "role": "healer_enhancer", "position": Vector2(0, 0)},
		{"id": 2, "role": "damager", "position": Vector2(2000, 0)},
	])
	var e := sim.spawn_enemy("grunt", Vector2(100, 0))
	_down_player_one(sim)
	var x_before: float = _enemy(sim, e)["position"].x
	_run(sim, 1.0)
	check(_enemy(sim, e)["position"].x > x_before, "grunt moves off toward the living player")
