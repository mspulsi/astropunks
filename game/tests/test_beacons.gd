extends "res://tests/case.gd"
## Beacons and Checkpoints (ticket 26). Inputs and snapshots only.

const Tuning := preload("res://sim/tuning.gd")

const BEACON: Dictionary = Tuning.BEACON


static func _box(x0: float, y0: float, x1: float, y1: float) -> Array:
	return [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]


## A field with a Beacon at (300, 0), one group of grunts far to the east
## (asleep, out of sight) and one far to the west.
func _map(awake_east := false) -> Dictionary:
	return {"start": Vector2.ZERO, "areas": [{"name": "Field", "style": "open", "points": _box(-3000, -3000, 3000, 3000)}],
		"beacons": [{"name": "Field Beacon", "at": Vector2(300, 0)}],
		"groups": [
			{"area": "Field", "at": Vector2(2500, 0), "enemies": {"grunt": 2}, "group": "east", "awake": awake_east},
			{"area": "Field", "at": Vector2(-2500, 0), "enemies": {"grunt": 1}, "group": "west"},
		]}


func _sim(party: Array, map: Dictionary, checkpoint := {}) -> Simulation:
	return Simulation.new(party, {"map": map}, checkpoint)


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


## Steps until a Checkpoint is saved (or the time runs out).
func _saved_within(sim: Simulation, seconds: float) -> bool:
	for i in roundi(seconds * Simulation.TICK_RATE):
		sim.step()
		if not _events(sim, "checkpoint").is_empty():
			return true
	return false


func test_beacons_on_the_map_are_in_snapshots() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}], _map())
	var beacons: Array = sim.snapshot()["beacons"]
	check_eq(beacons.size(), 1, "the map's Beacon")
	check_eq(beacons[0]["name"], "Field Beacon", "by name")
	check_eq(beacons[0]["position"], Vector2(300, 0), "where it stands")
	check(not beacons[0]["active"], "not the Checkpoint yet")
	check(sim.checkpoint().is_empty(), "and there is no Checkpoint before any Beacon is used")


func test_standing_at_a_beacon_during_a_breather_saves_a_checkpoint() -> void:
	var sim := _sim([{"id": 1, "role": "damager", "position": Vector2(300, 20)}], _map())
	_run(sim, BEACON["time"] * 0.5)
	check(sim.snapshot()["beacons"][0]["progress"] > 0.3, "progress builds while standing there")
	check(sim.checkpoint().is_empty(), "not saved yet")
	check(_saved_within(sim, BEACON["time"]), "saved after standing there long enough")
	check_eq(_events(sim, "checkpoint")[0]["beacon"], "Field Beacon", "reported with the Beacon's name")
	check(sim.snapshot()["beacons"][0]["active"], "it is now the Checkpoint")
	check_eq(sim.checkpoint()["beacon"], "Field Beacon", "and the Checkpoint names it")


func test_a_beacon_does_nothing_while_enemies_are_awake() -> void:
	var sim := _sim([{"id": 1, "role": "damager", "position": Vector2(300, 20)}], _map(true))
	check(not _saved_within(sim, BEACON["time"] + 1.0), "no Checkpoint during a Fight")
	check_eq(sim.snapshot()["beacons"][0]["progress"], 0.0, "and no progress")


func test_stepping_away_resets_the_beacon() -> void:
	var sim := _sim([{"id": 1, "role": "damager", "position": Vector2(300, 20)}], _map())
	_run(sim, BEACON["time"] * 0.6)
	sim.set_input(1, {"move": Vector2.LEFT})
	_run(sim, 1.0)
	check_eq(sim.snapshot()["beacons"][0]["progress"], 0.0, "progress resets once nobody is there")
	check(sim.checkpoint().is_empty(), "nothing saved")


func test_a_downed_player_cannot_use_a_beacon() -> void:
	var sim := _sim([{"id": 1, "role": "damager", "position": Vector2(300, 20), "health": 0.0},
		{"id": 2, "role": "damager", "position": Vector2(-200, 0)}], _map())
	check(not _saved_within(sim, BEACON["time"] + 0.5), "a Downed player at the Beacon does not count")


func test_restarting_from_a_checkpoint_keeps_beaten_groups_beaten() -> void:
	var map := _map()
	map["groups"][0]["at"] = Vector2(700, 0)  # the east group now within reach
	var sim := _sim([{"id": 1, "role": "damager", "position": Vector2(300, 20)}, {"id": 2, "role": "healer_enhancer", "position": Vector2(260, 0)}], map)
	# Beat the east group from the Beacon, then use the Beacon.
	for i in 30 * Simulation.TICK_RATE:
		sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
		sim.set_input(2, {"aim": Vector2.RIGHT, "attack": true})
		sim.step()
		if sim.snapshot()["enemies"].size() == 1:
			break
	sim.set_input(1, {"attack": false})
	sim.set_input(2, {"attack": false})
	check_eq(sim.snapshot()["enemies"].size(), 1, "the east group is beaten; the west one is left")
	check(_saved_within(sim, BEACON["time"] + 6.0), "Checkpoint saved after the Fight")
	var cp := sim.checkpoint()
	# The Party as the Level passes it on a retry: positions and health from the start.
	var party := [{"id": 1, "role": "damager", "position": Vector2(-900, 0), "health": 10.0},
		{"id": 2, "role": "healer_enhancer", "position": Vector2(-950, 0), "health": 0.0}]
	var again := _sim(party, map, cp)
	var enemies: Array = again.snapshot()["enemies"]
	check_eq(enemies.size(), 1, "after the restart only the west group is back")
	check((enemies[0]["position"] as Vector2).x < 0.0, "and it is the west one")
	for id in [1, 2]:
		var p := _player(again, id)
		check((p["position"] as Vector2).distance_to(Vector2(300, 0)) < 80.0, "player %d starts at the Beacon" % id)
		check_eq(p["health"], p["max_health"], "at full health")
	check_eq(_player(again, 2)["role"], "healer_enhancer", "with their Role")
	check(again.snapshot()["beacons"][0]["active"], "and the Beacon is still the Checkpoint")


func test_a_group_not_wholly_beaten_comes_back_whole() -> void:
	# A Checkpoint lists only wholly beaten groups; any other group is placed in full.
	var cp := {"beacon": "Field Beacon", "position": Vector2(300, 0), "cleared_groups": ["west"]}
	var again := _sim([{"id": 1, "role": "damager"}], _map(), cp)
	check_eq(again.snapshot()["enemies"].size(), 2, "the west group stays beaten; the east one is back with both grunts")
