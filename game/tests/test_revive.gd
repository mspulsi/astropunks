extends "res://tests/case.gd"
## Test seam 1, continued: Downed, revive and bleed-out (ticket 14).
## Inputs and snapshots only. A Party entry with health 0 starts Downed.

const Tuning := preload("res://sim/tuning.gd")

const REVIVE: Dictionary = Tuning.REVIVE
const DAMAGER_MAX: float = Tuning.ROLES["damager"]["max_health"]


func _player(sim: Simulation, id: int) -> Dictionary:
	for p: Dictionary in sim.snapshot()["players"]:
		if p["id"] == id:
			return p
	return {}


func _run(sim: Simulation, seconds: float) -> void:
	for i in roundi(seconds * Simulation.TICK_RATE):
		sim.step()


func _events(sim: Simulation, type: String) -> Array:
	return sim.snapshot()["events"].filter(func(e: Dictionary) -> bool: return e["type"] == type)


## Player 1 Downed at the origin; teammates are standing Damagers at the given positions.
func _downed_with(mates: Array) -> Simulation:
	var party := [{"id": 1, "role": "damager", "health": 0.0}]
	for i in mates.size():
		party.append({"id": i + 2, "role": "damager", "position": mates[i]})
	return Simulation.new(party)


## Runs until the revive completes (or the time runs out), returning whether
## a "revived" event for player 1 was seen.
func _revived_within(sim: Simulation, seconds: float) -> bool:
	for i in roundi(seconds * Simulation.TICK_RATE):
		sim.step()
		if _events(sim, "revived").any(func(e: Dictionary) -> bool: return e["player"] == 1):
			return true
	return false


func test_a_downed_player_shows_a_bleed_out_timer_that_counts_down() -> void:
	var sim := _downed_with([Vector2(500, 0)])
	sim.step()
	check(_player(sim, 1)["downed"], "Downed")
	check_near(_player(sim, 1)["bleed_left"], REVIVE["bleed_out"], "bleed-out starts full", 0.1)
	_run(sim, 2.0)
	check_near(_player(sim, 1)["bleed_left"], REVIVE["bleed_out"] - 2.0, "and counts down", 0.1)
	check_eq(_player(sim, 2)["bleed_left"], 0.0, "a standing player has no timer")


func test_a_teammate_standing_close_revives_after_the_revive_time() -> void:
	var sim := _downed_with([Vector2(REVIVE["range"] - 10.0, 0)])
	_run(sim, REVIVE["time"] - 0.3)
	check(_player(sim, 1)["downed"], "still Downed just before the time is up")
	check(_player(sim, 1)["revive_progress"] > 0.8, "progress is shown")
	check(_revived_within(sim, 0.5), "revived once the revive time has passed")
	var p := _player(sim, 1)
	check(not p["downed"], "standing again")
	check_near(p["health"], DAMAGER_MAX * REVIVE["health_fraction"], "back at partial health")
	check_eq(p["revive_progress"], 0.0, "progress reset")
	check_eq(p["bleed_left"], 0.0, "no timer once standing")


func test_a_revived_player_can_move_again() -> void:
	var sim := _downed_with([Vector2(30, 0)])
	_revived_within(sim, REVIVE["time"] + 0.5)
	sim.set_input(1, {"move": Vector2.UP})
	_run(sim, 0.5)
	check(_player(sim, 1)["position"].y < -50.0, "moves after the revive")


func test_a_teammate_out_of_range_does_not_revive() -> void:
	var sim := _downed_with([Vector2(REVIVE["range"] + 20.0, 0)])
	_run(sim, REVIVE["time"] + 1.0)
	check(_player(sim, 1)["downed"], "still Downed")
	check_eq(_player(sim, 1)["revive_progress"], 0.0, "no progress")


func test_moving_away_cancels_the_revive() -> void:
	var sim := _downed_with([Vector2(30, 0)])
	_run(sim, REVIVE["time"] * 0.6)
	check(_player(sim, 1)["revive_progress"] > 0.4, "progress made")
	sim.set_input(2, {"move": Vector2.RIGHT})
	_run(sim, 0.5)
	sim.set_input(2, {"move": Vector2.LEFT})
	sim.step()
	check_eq(_player(sim, 1)["revive_progress"], 0.0, "moving out of range cancels it")
	check(_player(sim, 1)["downed"], "still Downed")
	# Coming back starts over: the full revive time is needed again.
	_run(sim, 0.5)
	sim.set_input(2, {"move": Vector2.ZERO})
	check(not _revived_within(sim, REVIVE["time"] * 0.6), "a fresh revive is not done early")
	check(_revived_within(sim, REVIVE["time"]), "but finishes after the full time")


func test_the_bleed_out_timer_pauses_while_being_revived() -> void:
	var sim := _downed_with([Vector2(30, 0)])
	sim.step()
	var left: float = _player(sim, 1)["bleed_left"]
	_run(sim, REVIVE["time"] * 0.5)
	check_near(_player(sim, 1)["bleed_left"], left, "no bleeding while a teammate is reviving", 0.05)


func test_a_downed_player_cannot_revive_another() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager", "health": 0.0},
		{"id": 2, "role": "damager", "position": Vector2(30, 0), "health": 0.0},
		{"id": 3, "role": "damager", "position": Vector2(800, 0)}])
	_run(sim, REVIVE["time"] + 1.0)
	check(_player(sim, 1)["downed"] and _player(sim, 2)["downed"], "neither is revived")


func test_not_revived_in_time_the_player_bleeds_out_and_stays_out() -> void:
	var sim := _downed_with([Vector2(800, 0)])
	_run(sim, REVIVE["bleed_out"] - 0.5)
	check(not _player(sim, 1)["out"], "not out before the time is up")
	var seen := false
	for i in roundi(Simulation.TICK_RATE * 1.0):
		sim.step()
		seen = seen or not _events(sim, "bled_out").is_empty()
	check(seen, "bleeding out is reported")
	check(_player(sim, 1)["out"], "out once the bleed-out time runs out")
	check(_player(sim, 1)["downed"], "and still down")
	check_eq(_player(sim, 1)["bleed_left"], 0.0, "no timer once out")
	# A teammate arriving now is too late.
	sim.set_input(2, {"move": Vector2.LEFT})
	_run(sim, 3.5)
	sim.set_input(2, {"move": Vector2.ZERO})
	_run(sim, REVIVE["time"] + 1.0)
	check(_player(sim, 1)["out"] and _player(sim, 1)["downed"], "a player who bled out cannot be revived")
	check_eq(_player(sim, 1)["revive_progress"], 0.0, "no revive progress")
	check_eq(sim.snapshot()["level"]["outcome"], "", "the Level goes on while someone stands")


func test_a_bled_out_and_a_downed_player_together_fail_the_level() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager", "health": 0.0},
		{"id": 2, "role": "damager", "position": Vector2(800, 0)}])
	_run(sim, REVIVE["bleed_out"] + 0.5)
	check(_player(sim, 1)["out"], "player 1 bled out")
	check_eq(sim.snapshot()["level"]["outcome"], "", "the Level goes on")
	var e := sim.spawn_enemy("grunt", Vector2(800 + Tuning.PLAYER_RADIUS + 14.0, 0))
	for i in 60 * Simulation.TICK_RATE:
		if _player(sim, 2)["downed"]:
			break
		sim.step()
	check(_player(sim, 2)["downed"], "player 2 Downed by the grunt (enemy %d)" % e)
	sim.step()
	check_eq(sim.snapshot()["level"]["outcome"], "failed", "no one standing: the Level fails")


# --- 2-player Party: auto-revive when the Fight ends ---------------------------

const LEVEL := {"waves": [{"grunts": 1}, {"grunts": 1}], "breather": 5.0, "spawn_distance": 250.0}


## Player 2 (standing, far from player 1) fights the wave alone by blasting.
## Returns once the wave is cleared and the Breather has begun.
func _clear_first_wave(sim: Simulation) -> void:
	for i in 60 * Simulation.TICK_RATE:
		sim.set_input(2, {"ability": true})
		sim.step()
		if sim.snapshot()["level"]["phase"] == "breather":
			return


func test_in_a_2_player_party_a_downed_partner_auto_revives_when_the_fight_ends() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager", "position": Vector2(-200, 0), "health": 0.0},
		{"id": 2, "role": "damager", "position": Vector2(200, 0)}], LEVEL)
	_clear_first_wave(sim)
	check_eq(sim.snapshot()["level"]["phase"], "breather", "the wave was cleared")
	var p := _player(sim, 1)
	check(not p["downed"], "the Downed partner is back up")
	check_near(p["health"], DAMAGER_MAX * REVIVE["health_fraction"], "at partial health")
	check(not _events(sim, "revived").is_empty(), "reported as a revive")


func test_in_a_bigger_party_nobody_auto_revives_when_the_fight_ends() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager", "position": Vector2(-200, 0), "health": 0.0},
		{"id": 2, "role": "damager", "position": Vector2(200, 0)},
		{"id": 3, "role": "damager", "position": Vector2(200, 40)}], LEVEL)
	_clear_first_wave(sim)
	check_eq(sim.snapshot()["level"]["phase"], "breather", "the wave was cleared")
	check(_player(sim, 1)["downed"], "still Downed: a teammate has to revive them")


func test_a_partner_who_bled_out_does_not_auto_revive() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager", "position": Vector2(-200, 0), "health": 0.0},
		{"id": 2, "role": "damager", "position": Vector2(200, 0)}],
		{"waves": [{"grunts": 1}, {"grunts": 1}], "breather": 5.0, "spawn_distance": 250.0, "arena": Vector2(10000, 10000)})
	# Player 2 kites the grunt (it is faster) until player 1 has bled out, then fights.
	sim.set_input(2, {"move": Vector2.RIGHT})
	_run(sim, REVIVE["bleed_out"] + 0.5)
	check(_player(sim, 1)["out"], "bled out during the Fight")
	sim.set_input(2, {"move": Vector2.ZERO})
	_clear_first_wave(sim)
	check_eq(sim.snapshot()["level"]["phase"], "breather", "the wave was cleared")
	check(_player(sim, 1)["out"] and _player(sim, 1)["downed"], "a partner who bled out stays out when the Fight ends")
