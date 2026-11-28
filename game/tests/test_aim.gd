extends "res://tests/case.gd"
## Test seam 1, continued: aiming the ability with a stick (ticket 31). An
## ability press can carry ability_aim (the stick's offset, length up to 1);
## without one the ability auto-aims as before.

const Tuning := preload("res://sim/tuning.gd")

const BLAST: Dictionary = Tuning.ABILITIES["blast"]
const STUN: Dictionary = Tuning.ABILITIES["stun_shot"]
const ZONE: Dictionary = Tuning.ABILITIES["heal_zone"]
const GRUNT: Dictionary = Tuning.ENEMIES["grunt"]


func _enemy(sim: Simulation, id: int) -> Dictionary:
	for e: Dictionary in sim.snapshot()["enemies"]:
		if e["id"] == id:
			return e
	return {}


func _event(sim: Simulation, type: String) -> Dictionary:
	var found: Array = sim.snapshot()["events"].filter(func(e: Dictionary) -> bool: return e["type"] == type)
	return found[0] if not found.is_empty() else {}


func _press(sim: Simulation, aim: Vector2) -> void:
	sim.set_input(1, {"ability": true, "ability_aim": aim})
	sim.step()


func test_an_aimed_blast_lands_where_the_stick_points_not_on_the_nearest_enemy() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager"}])
	var nearest := sim.spawn_enemy("grunt", Vector2(150, 0))
	var aimed_at := sim.spawn_enemy("grunt", Vector2(0, -300))
	_press(sim, Vector2(0, -300.0 / BLAST["range"]))
	var ev := _event(sim, "blast")
	check(not ev.is_empty(), "the blast fires")
	check((ev["position"] as Vector2).distance_to(Vector2(0, -300)) < 1.0, "at the aimed spot (%s)" % ev.get("position"))
	check(_enemy(sim, aimed_at)["health"] < GRUNT["max_health"], "the enemy there is hit")
	check_eq(_enemy(sim, nearest)["health"], GRUNT["max_health"], "the nearest one is not")


func test_an_aimed_blast_fires_with_no_enemy_around() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager"}])
	_press(sim, Vector2.RIGHT)
	var ev := _event(sim, "blast")
	check(not ev.is_empty(), "fires at nothing when aimed")
	check((ev["position"] as Vector2).distance_to(Vector2(BLAST["range"], 0)) < 1.0, "a full push reaches its range")
	check(sim.snapshot()["players"][0]["ability_cooldown"] > 0.0, "and spends its cooldown")


func test_an_aimed_blast_stops_at_rock() -> void:
	var map := {"areas": [{"name": "Field", "style": "open", "points": [Vector2(-1000, -1000), Vector2(1000, -1000), Vector2(1000, 1000), Vector2(-1000, 1000)]}],
		"barriers": [{"kind": "solid", "points": [Vector2(150, -200), Vector2(170, -200), Vector2(170, 200), Vector2(150, 200)]}]}
	var sim := Simulation.new([{"id": 1, "role": "damager"}], {"map": map})
	_press(sim, Vector2.RIGHT)
	var at: Vector2 = _event(sim, "blast")["position"]
	check(at.x < 150.0 and at.x > 130.0, "lands just short of the rock (%s)" % at)


func test_an_aimed_stun_goes_the_way_the_stick_points() -> void:
	var sim := Simulation.new([{"id": 1, "role": "support_tank"}])
	var nearest := sim.spawn_enemy("grunt", Vector2(100, 0))
	var aimed_at := sim.spawn_enemy("grunt", Vector2(0, -150))
	_press(sim, Vector2(0, -0.6))
	check(_enemy(sim, aimed_at)["stunned"], "the enemy it was aimed at is stunned")
	check(not _enemy(sim, nearest)["stunned"], "the nearest one, off to the side, is not")
	check_eq(_event(sim, "stun_shot")["direction"], Vector2.UP, "the shield bash goes up")


func test_an_aimed_stun_fires_with_no_enemy_around() -> void:
	var sim := Simulation.new([{"id": 1, "role": "support_tank"}])
	_press(sim, Vector2.LEFT)
	check(not _event(sim, "stun_shot").is_empty(), "fires at nothing when aimed")
	check(sim.snapshot()["players"][0]["ability_cooldown"] > 0.0, "and spends its cooldown")


func test_the_heal_zone_can_be_thrown_to_a_spot() -> void:
	var sim := Simulation.new([{"id": 1, "role": "healer_enhancer"}])
	_press(sim, Vector2(0.5, 0))
	var zones: Array = sim.snapshot()["zones"]
	check_eq(zones.size(), 1, "a zone is placed")
	check((zones[0]["position"] as Vector2).distance_to(Vector2(ZONE["throw_range"] * 0.5, 0)) < 1.0,
		"half a push throws it half its throw range (%s)" % zones[0]["position"])


func test_a_tap_still_auto_aims_and_drops_the_zone_at_your_feet() -> void:
	var sim := Simulation.new([{"id": 1, "role": "healer_enhancer", "position": Vector2(40, 40)}])
	_press(sim, Vector2.ZERO)
	check_eq(sim.snapshot()["zones"][0]["position"], Vector2(40, 40), "a tap drops it at the Healer's feet")
	var blaster := Simulation.new([{"id": 1, "role": "damager"}])
	var g := blaster.spawn_enemy("grunt", Vector2(200, 0))
	blaster.set_input(1, {"ability": true})
	blaster.step()
	check(_enemy(blaster, g)["health"] < GRUNT["max_health"], "a press without aim still finds the nearest enemy")
