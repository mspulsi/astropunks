extends "res://tests/case.gd"
## Test seam 1, continued: the right-stick attack, Fights and Breathers, and
## the Level outcome (tickets 07 and 24; waves were removed on 2026-12-02).
## Inputs and snapshots only.

const Tuning := preload("res://sim/tuning.gd")

const SHOT: Dictionary = Tuning.ROLES["damager"]["attack"]
const GRUNT: Dictionary = Tuning.ENEMIES["grunt"]


func _run(sim: Simulation, seconds: float) -> void:
	for i in roundi(seconds * Simulation.TICK_RATE):
		sim.step()


func _enemy(sim: Simulation, id: int) -> Dictionary:
	for e: Dictionary in sim.snapshot()["enemies"]:
		if e["id"] == id:
			return e
	return {}


func _player(sim: Simulation, id: int) -> Dictionary:
	for p: Dictionary in sim.snapshot()["players"]:
		if p["id"] == id:
			return p
	return {}


func _level(sim: Simulation) -> Dictionary:
	return sim.snapshot()["level"]


## Plays as player 1: aims at the nearest enemy, shoots and blasts, each tick,
## until `done` returns true for the snapshot. Returns every event seen.
func _bot_until(sim: Simulation, done: Callable, max_seconds := 120.0) -> Array:
	var events := []
	for i in roundi(max_seconds * Simulation.TICK_RATE):
		var snap := sim.snapshot()
		if done.call(snap):
			return events
		var me := _player(sim, 1)
		var nearest: Dictionary = {}
		for e: Dictionary in snap["enemies"]:
			if nearest.is_empty() or me["position"].distance_to(e["position"]) < me["position"].distance_to(nearest["position"]):
				nearest = e
		if nearest.is_empty():
			sim.set_input(1, {"attack": false, "move": Vector2.ZERO})
		else:
			var to: Vector2 = nearest["position"] - me["position"]
			sim.set_input(1, {"aim": to, "attack": true, "ability": true})
		sim.step()
		events.append_array(sim.snapshot()["events"])
	check(false, "bot gave up after %s seconds" % max_seconds)
	return events


# --- right-stick attack --------------------------------------------------------

func test_attack_hits_the_enemy_in_the_aim_direction() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager"}])
	var e := sim.spawn_enemy("grunt", Vector2(200, 0))
	sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
	sim.step()
	check_eq(_enemy(sim, e)["health"], GRUNT["max_health"] - SHOT["damage"], "grunt hit once")
	var shots: Array = sim.snapshot()["events"].filter(func(ev: Dictionary) -> bool: return ev["type"] == "shot")
	check_eq(shots.size(), 1, "one shot event")
	check_eq(shots[0].get("hit"), e, "shot event names the enemy hit")


func test_aiming_without_attacking_does_not_shoot() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager"}])
	var e := sim.spawn_enemy("grunt", Vector2(200, 0))
	sim.set_input(1, {"aim": Vector2.RIGHT})
	_run(sim, 0.5)
	check_eq(_enemy(sim, e)["health"], GRUNT["max_health"], "no damage from aiming alone")


func test_attack_fires_at_the_role_interval_while_held() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager"}])
	sim.set_input(1, {"aim": Vector2.UP, "attack": true})
	var shots := 0
	for i in Simulation.TICK_RATE:
		sim.step()
		for ev: Dictionary in sim.snapshot()["events"]:
			if ev["type"] == "shot":
				shots += 1
	var per_second := 1.0 / SHOT["interval"]
	check(shots >= floori(per_second) and shots <= ceili(per_second) + 1,
		"about %s shots in one second, got %d" % [per_second, shots])
	sim.set_input(1, {"attack": false})
	sim.step()
	sim.step()
	_run(sim, 1.0)
	check(sim.snapshot()["events"].is_empty(), "releasing stops the shots")


func test_attack_hits_only_the_first_enemy_in_line() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager"}])
	var front := sim.spawn_enemy("grunt", Vector2(150, 0))
	var back := sim.spawn_enemy("grunt", Vector2(300, 0))
	sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
	sim.step()
	check(_enemy(sim, front)["health"] < GRUNT["max_health"], "front grunt hit")
	check_eq(_enemy(sim, back)["health"], GRUNT["max_health"], "grunt behind it untouched")


func test_attack_misses_enemies_off_the_line_or_out_of_range() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager"}])
	var off := sim.spawn_enemy("grunt", Vector2(200, 100))
	var far := sim.spawn_enemy("grunt", Vector2(SHOT["range"] + 50, 0))
	sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
	sim.step()
	check_eq(_enemy(sim, off)["health"], GRUNT["max_health"], "grunt off the line untouched")
	check_eq(_enemy(sim, far)["health"], GRUNT["max_health"], "grunt out of range untouched")


func test_attack_has_a_width_so_near_misses_still_hit() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager"}])
	var reach: float = GRUNT["radius"] + SHOT["width"] / 2.0
	var grazed := sim.spawn_enemy("grunt", Vector2(200, reach - 2.0))
	var missed := sim.spawn_enemy("grunt", Vector2(250, -(reach + 2.0)))
	sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
	sim.step()
	check(_enemy(sim, grazed)["health"] < GRUNT["max_health"], "a grunt just inside the shot's width is hit")
	check_eq(_enemy(sim, missed)["health"], GRUNT["max_health"], "a grunt just outside it is not")
	check_eq(sim.snapshot()["events"][0].get("width"), SHOT["width"], "the shot event carries its width")


func test_attack_passes_through_teammates_without_hurting_them() -> void:
	var sim := Simulation.new([
		{"id": 1, "role": "damager"},
		{"id": 2, "role": "healer_enhancer", "position": Vector2(100, 0)},
	])
	var e := sim.spawn_enemy("grunt", Vector2(200, 0))
	sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
	sim.step()
	check_eq(_player(sim, 2)["health"], Tuning.ROLES["healer_enhancer"]["max_health"], "teammate unhurt")
	check(_enemy(sim, e)["health"] < GRUNT["max_health"], "grunt behind the teammate hit")


func test_killing_an_enemy_is_reported_as_an_event() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager"}])
	var e := sim.spawn_enemy("grunt", Vector2(200, 0))
	var events := _bot_until(sim, func(s: Dictionary) -> bool: return s["enemies"].is_empty(), 10.0)
	var kills := events.filter(func(ev: Dictionary) -> bool: return ev["type"] == "killed")
	check_eq(kills.size(), 1, "one kill event")
	check_eq(kills[0].get("enemy") if kills.size() > 0 else null, e, "kill event names the enemy")


# --- waves, Breathers and outcome -----------------------------------------------------

func test_without_a_map_nothing_spawns_and_there_is_no_outcome() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager"}])
	_run(sim, 1.0)
	check(sim.snapshot()["enemies"].is_empty(), "no enemies on their own")
	check_eq(_level(sim)["outcome"], "", "no outcome")


func test_a_fight_lasts_while_enemies_are_awake_then_a_breather_follows() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager"}])
	sim.step()
	check_eq(_level(sim)["phase"], "breather", "calm with nobody around")
	var g := sim.spawn_enemy("grunt", Vector2(400, 0))
	sim.step()
	check_eq(_level(sim)["phase"], "fight", "an awake enemy: a Fight")
	sim.damage_enemy(g, 1e9)
	_run(sim, 0.2)
	check_eq(_level(sim)["phase"], "breather", "beaten: a Breather")


func test_level_fails_when_every_player_is_downed() -> void:
	var sim := Simulation.new([{"id": 1, "role": "healer_enhancer"}])
	sim.spawn_enemy("grunt", Vector2(60, 0))
	for i in 60 * Simulation.TICK_RATE:
		sim.step()
		if _level(sim)["outcome"] != "":
			break
	check_eq(_level(sim)["outcome"], "failed", "failed once the only player is downed")
	check_eq(_level(sim)["phase"], "done", "and the Level is over")


func test_level_continues_while_any_player_is_standing() -> void:
	var sim := Simulation.new([
		{"id": 1, "role": "healer_enhancer"},
		{"id": 2, "role": "support_tank", "position": Vector2(5000, 0)},
	])
	sim.spawn_enemy("grunt", Vector2(40, 0))
	for i in 60 * Simulation.TICK_RATE:
		sim.step()
		if _player(sim, 1)["downed"]:
			break
	check(_player(sim, 1)["downed"], "player 1 downed")
	check_eq(_level(sim)["outcome"], "", "no outcome while player 2 stands")
