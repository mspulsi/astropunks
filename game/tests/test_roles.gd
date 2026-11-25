extends "res://tests/case.gd"
## Test seam 1, continued: Role abilities (ticket 11: the Support/Tank stun
## shot). Inputs and snapshots only.

const Tuning := preload("res://sim/tuning.gd")

const STUN: Dictionary = Tuning.ABILITIES["stun_shot"]
const GRUNT: Dictionary = Tuning.ENEMIES["grunt"]


func _tank(extra := []) -> Simulation:
	var party := [{"id": 1, "role": "support_tank"}]
	party.append_array(extra)
	return Simulation.new(party)


func _enemy(sim: Simulation, id: int) -> Dictionary:
	for e: Dictionary in sim.snapshot()["enemies"]:
		if e["id"] == id:
			return e
	return {}


func _run(sim: Simulation, seconds: float) -> void:
	for i in roundi(seconds * Simulation.TICK_RATE):
		sim.step()


func _fire(sim: Simulation) -> void:
	sim.set_input(1, {"ability": true})
	sim.step()


func test_stun_shot_hits_every_enemy_in_a_short_wide_cone_toward_the_nearest() -> void:
	var sim := _tank()
	var reach: float = STUN["range"]
	var half := deg_to_rad(STUN["angle"]) / 2.0
	var nearest := sim.spawn_enemy("grunt", Vector2(100, 0))
	var far_edge := sim.spawn_enemy("grunt", Vector2(reach - 5.0, 0))
	var wide := sim.spawn_enemy("grunt", Vector2.from_angle(half - 0.05) * 180.0)  # near the edge of the spread
	var outside := sim.spawn_enemy("grunt", Vector2.from_angle(half + 0.35) * 180.0)  # past the edge
	var behind := sim.spawn_enemy("grunt", Vector2(-150, 0))
	var beyond := sim.spawn_enemy("grunt", Vector2(reach + GRUNT["radius"] + 10.0, 0))
	_fire(sim)
	for id in [nearest, far_edge, wide]:
		check(_enemy(sim, id)["stunned"], "enemy %d inside the spread is stunned" % id)
		check_eq(_enemy(sim, id)["health"], GRUNT["max_health"] - STUN["damage"], "and damaged")
	for id in [outside, behind, beyond]:
		check(not _enemy(sim, id)["stunned"], "enemy %d outside the spread is not" % id)
		check_eq(_enemy(sim, id)["health"], GRUNT["max_health"], "and unhurt")
	var ev: Dictionary = sim.snapshot()["events"].filter(func(e: Dictionary) -> bool: return e["type"] == "stun_shot")[0]
	check_eq(ev["hits"].size(), 3, "the event lists the enemies hit")
	check_eq(ev["angle"], STUN["angle"], "and the spread's angle")
	check_eq(ev["direction"], Vector2.RIGHT, "aimed at the nearest enemy")


func test_stun_shot_aims_itself_at_the_nearest_enemy() -> void:
	var sim := _tank()
	sim.set_input(1, {"aim": Vector2.LEFT})  # facing away does not matter
	sim.step()
	var target := sim.spawn_enemy("grunt", Vector2(0, 200))
	_fire(sim)
	check(_enemy(sim, target)["stunned"], "nearest enemy, straight down, is stunned")


func test_stunned_enemies_neither_move_nor_attack_until_the_stun_wears_off() -> void:
	var sim := _tank()
	var touching := Tuning.PLAYER_RADIUS + GRUNT["radius"]
	var e := sim.spawn_enemy("grunt", Vector2(touching, 0))
	var walker := sim.spawn_enemy("grunt", Vector2(touching + 60.0, 20.0))
	_fire(sim)
	var start: Vector2 = _enemy(sim, walker)["position"]
	var hp: float = sim.snapshot()["players"][0]["health"]
	_run(sim, STUN["stun"] - 0.2)
	check_eq(_enemy(sim, walker)["position"], start, "a stunned enemy does not move")
	check_eq(sim.snapshot()["players"][0]["health"], hp, "a stunned enemy in contact does not attack")
	_run(sim, 1.5)
	check(not _enemy(sim, e)["stunned"], "the stun wears off")
	check(sim.snapshot()["players"][0]["health"] < hp, "then it attacks again")


func test_stun_shot_does_not_fire_without_a_target_in_range() -> void:
	var sim := _tank()
	sim.spawn_enemy("grunt", Vector2(STUN["range"] + 100.0, 0))
	_fire(sim)
	check_eq(sim.snapshot()["players"][0]["ability_cooldown"], 0.0, "cooldown not spent")
	check(sim.snapshot()["events"].is_empty(), "nothing fired")


func test_stun_shot_has_a_cooldown() -> void:
	var sim := _tank()
	var e := sim.spawn_enemy("grunt", Vector2(150, 0))
	_fire(sim)
	check_near(sim.snapshot()["players"][0]["ability_cooldown"], STUN["cooldown"] - Simulation.DT, "cooldown started", 0.05)
	_run(sim, STUN["stun"] + 0.5)
	_fire(sim)
	check(not _enemy(sim, e)["stunned"], "pressing again during the cooldown does nothing")
	_run(sim, STUN["cooldown"])
	_fire(sim)
	check(_enemy(sim, e)["stunned"], "after the cooldown it fires again")


func test_stun_shot_passes_through_teammates_without_affecting_them() -> void:
	var sim := _tank([{"id": 2, "role": "damager", "position": Vector2(80, 0)}])
	sim.spawn_enemy("grunt", Vector2(200, 0))
	sim.set_input(2, {"move": Vector2.UP})
	_fire(sim)
	var mate: Dictionary = sim.snapshot()["players"][1]
	check_eq(mate["health"], Tuning.ROLES["damager"]["max_health"], "teammate unhurt")
	sim.step()
	check(sim.snapshot()["players"][1]["position"] != mate["position"], "teammate can still move")
