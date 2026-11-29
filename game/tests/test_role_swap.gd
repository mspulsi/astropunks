extends "res://tests/case.gd"
## Role swap at Beacons (ticket 15). Inputs and snapshots only. Only the Beacon
## holding the Checkpoint (secured) allows a swap.

const Tuning := preload("res://sim/tuning.gd")


static func _box(x0: float, y0: float, x1: float, y1: float) -> Array:
	return [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]


func _map(awake := false) -> Dictionary:
	return {"start": Vector2.ZERO, "areas": [{"name": "Field", "style": "open", "points": _box(-3000, -3000, 3000, 3000)}],
		"beacons": [{"name": "Field Beacon", "at": Vector2(300, 0)}],
		"groups": [{"area": "Field", "at": Vector2(2500, 0), "enemies": {"grunt": 1}, "awake": awake}]}


func _player(sim: Simulation, id: int) -> Dictionary:
	for p: Dictionary in sim.snapshot()["players"]:
		if p["id"] == id:
			return p
	return {}


func _swap(sim: Simulation, role: String) -> void:
	sim.set_input(1, {"role": role})
	sim.step()


## Stands at the Beacon long enough to secure it (save the Checkpoint).
func _secure(sim: Simulation) -> void:
	for i in roundi((Tuning.BEACON["time"] + 0.2) * Simulation.TICK_RATE):
		sim.step()


func test_a_player_at_the_secured_beacon_swaps_role_at_once() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager", "position": Vector2(300, 20), "health": 50.0}], {"map": _map()})
	_secure(sim)
	_swap(sim, "support_tank")
	var p := _player(sim, 1)
	check_eq(p["role"], "support_tank", "the new Role")
	check_eq(p["max_health"], Tuning.ROLES["support_tank"]["max_health"], "its max health")
	check_near(p["health"], 0.5 * Tuning.ROLES["support_tank"]["max_health"], "health kept as a fraction (half stays half)")
	var ev: Array = sim.snapshot()["events"].filter(func(e: Dictionary) -> bool: return e["type"] == "role_changed")
	check_eq(ev.size(), 1, "reported")
	check_eq([ev[0]["player"], ev[0]["role"]], [1, "support_tank"], "who and to what")


func test_the_new_role_plays_as_that_role() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager", "position": Vector2(300, 20)}], {"map": _map()})
	_secure(sim)
	_swap(sim, "healer_enhancer")
	sim.set_input(1, {"ability": true})
	sim.step()
	check_eq(sim.snapshot()["zones"].size(), 1, "the ability is now the heal zone")


func test_a_swap_away_from_a_beacon_is_ignored() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager", "position": Vector2(-300, 0)}], {"map": _map()})
	_swap(sim, "support_tank")
	check_eq(_player(sim, 1)["role"], "damager", "unchanged")


func test_a_swap_during_a_fight_is_ignored() -> void:
	# The Beacon already holds the Checkpoint (a retry from it), but enemies are awake.
	var cp := {"beacon": "Field Beacon", "position": Vector2(300, 0), "cleared_groups": []}
	var sim := Simulation.new([{"id": 1, "role": "damager"}], {"map": _map(true)}, cp)
	_swap(sim, "support_tank")
	check_eq(_player(sim, 1)["role"], "damager", "unchanged while enemies are awake")


func test_a_downed_player_cannot_swap() -> void:
	# Player 2 secures the Beacon while player 1 lies Downed in its circle.
	var sim := Simulation.new([{"id": 1, "role": "damager", "position": Vector2(300, 20), "health": 0.0},
		{"id": 2, "role": "damager", "position": Vector2(300, -20)}], {"map": _map()})
	_secure(sim)
	check(sim.snapshot()["beacons"][0]["active"], "the Beacon is secured")
	_swap(sim, "support_tank")
	check_eq(_player(sim, 1)["role"], "damager", "unchanged while Downed")


func test_an_unknown_role_is_ignored() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager", "position": Vector2(300, 20)}], {"map": _map()})
	_swap(sim, "wizard")
	check_eq(_player(sim, 1)["role"], "damager", "unchanged")


func test_a_beacon_not_yet_secured_does_not_allow_a_swap() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager", "position": Vector2(300, 20)}], {"map": _map()})
	_swap(sim, "support_tank")
	check_eq(_player(sim, 1)["role"], "damager", "standing at it is not enough; it must hold the Checkpoint")
