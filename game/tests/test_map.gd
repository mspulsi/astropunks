extends "res://tests/case.gd"
## Test seam 1, continued: maps with Areas and Barriers (ticket 16, ADR 0006).
## Inputs and snapshots only. Each test uses a small inline map.

const Tuning := preload("res://sim/tuning.gd")

const R := Tuning.PLAYER_RADIUS
const GRUNT_R: float = Tuning.ENEMIES["grunt"]["radius"]


## Two square Areas side by side (together x -1000..1000, y -1000..1000), with
## a Solid box to the east (x 200..400), a Gap box to the west (x -400..-200)
## and a Cover box to the south (y 200..400).
const MAP := {
	"start": Vector2(0, 0),
	"areas": [
		{"name": "East", "style": "open", "points": [Vector2(-5, -1000), Vector2(1000, -1000), Vector2(1000, 1000), Vector2(-5, 1000)]},
		{"name": "West", "style": "open", "points": [Vector2(-1000, -1000), Vector2(5, -1000), Vector2(5, 1000), Vector2(-1000, 1000)]},
	],
	"barriers": [
		{"kind": "solid", "points": [Vector2(200, -100), Vector2(400, -100), Vector2(400, 100), Vector2(200, 100)]},
		{"kind": "gap", "points": [Vector2(-400, -100), Vector2(-200, -100), Vector2(-200, 100), Vector2(-400, 100)]},
		{"kind": "cover", "points": [Vector2(-100, 200), Vector2(100, 200), Vector2(100, 400), Vector2(-100, 400)]},
	],
}


func _sim(party: Array, map := MAP) -> Simulation:
	return Simulation.new(party, {"map": map})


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


func _run(sim: Simulation, seconds: float) -> void:
	for i in roundi(seconds * Simulation.TICK_RATE):
		sim.step()


func _walk(sim: Simulation, dir: Vector2, seconds: float) -> Vector2:
	sim.set_input(1, {"move": dir})
	_run(sim, seconds)
	return _player(sim, 1)["position"]


# --- moving ----------------------------------------------------------------------

func test_a_solid_barrier_stops_a_player_at_its_edge() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	var pos := _walk(sim, Vector2.RIGHT, 2.0)
	check(pos.x <= 200.0 - R + 0.5, "does not enter the rock (x = %s)" % pos.x)
	check(pos.x >= 200.0 - R - 2.0, "but reaches it")


func test_a_gap_barrier_stops_a_player_at_its_edge() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	var pos := _walk(sim, Vector2.LEFT, 2.0)
	check(pos.x >= -200.0 + R - 0.5, "does not walk into the water (x = %s)" % pos.x)
	check(pos.x <= -200.0 + R + 2.0, "but reaches it")


func test_a_player_slides_along_a_barrier_instead_of_sticking() -> void:
	var sim := _sim([{"id": 1, "role": "damager", "position": Vector2(170, 0)}])
	var pos := _walk(sim, Vector2(1, 1).normalized(), 0.5)
	check(pos.x <= 200.0 - R + 0.5, "kept out of the rock")
	check(pos.y > 60.0, "slides along its face (y = %s)" % pos.y)


func test_cover_can_be_walked_through() -> void:
	var sim := _sim([{"id": 1, "role": "damager", "position": Vector2(0, 150)}])
	var pos := _walk(sim, Vector2.DOWN, 1.5)
	check(pos.y > 400.0, "walks through the plants (y = %s)" % pos.y)


func test_enemies_cannot_walk_through_a_solid_barrier() -> void:
	var sim := _sim([{"id": 1, "role": "support_tank"}])
	var e := sim.spawn_enemy("grunt", Vector2(600, 0))
	for i in 3 * Simulation.TICK_RATE:
		sim.step()
		var pos: Vector2 = _enemy(sim, e)["position"]
		if pos.x > 200.0 - GRUNT_R + 0.5 and pos.x < 400.0 + GRUNT_R - 0.5 and absf(pos.y) < 100.0 + GRUNT_R - 0.5:
			check(false, "grunt inside the rock at %s" % pos)
			return


func test_players_stay_inside_the_map() -> void:
	var sim := _sim([{"id": 1, "role": "damager", "position": Vector2(0, -900)}])
	var pos := _walk(sim, Vector2.UP, 2.0)
	check_near(pos.y, -1000.0 + R, "held at the map's edge", 0.5)


# --- shooting ----------------------------------------------------------------------

func _shoot(sim: Simulation, dir: Vector2) -> Dictionary:
	sim.set_input(1, {"aim": dir, "attack": true})
	sim.step()
	sim.set_input(1, {"attack": false})
	return sim.snapshot()["events"].filter(func(ev: Dictionary) -> bool: return ev["type"] == "shot")[0]


func test_shots_stop_at_a_solid_barrier() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	var e := sim.spawn_enemy("grunt", Vector2(450, 0))
	var shot := _shoot(sim, Vector2.RIGHT)
	check_eq(_enemy(sim, e)["health"], Tuning.ENEMIES["grunt"]["max_health"], "the grunt behind the rock is unhurt")
	check_eq(shot["hit"], -1, "nothing hit")
	check_near((shot["to"] as Vector2).x, 200.0, "the shot ends at the rock", 1.0)


func test_shots_cross_a_gap_and_pass_through_cover() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}])
	var across := sim.spawn_enemy("grunt", Vector2(-420, 0))
	var in_plants := sim.spawn_enemy("grunt", Vector2(0, 300))
	_shoot(sim, Vector2.LEFT)
	check(_enemy(sim, across)["health"] < Tuning.ENEMIES["grunt"]["max_health"], "hit across the water")
	_run(sim, 0.5)
	_shoot(sim, Vector2.DOWN)
	check(_enemy(sim, in_plants)["health"] < Tuning.ENEMIES["grunt"]["max_health"], "hit inside the plants")


## A thin rock wall (x 100..160) with one grunt pressed against its near side
## and one just behind it, closer together than a blast's radius.
const WALL_MAP := {
	"areas": [{"name": "Field", "style": "open", "points": [Vector2(-1000, -1000), Vector2(1000, -1000), Vector2(1000, 1000), Vector2(-1000, 1000)]}],
	"barriers": [{"kind": "solid", "points": [Vector2(100, -300), Vector2(160, -300), Vector2(160, 300), Vector2(100, 300)]}],
}


func test_a_blast_does_not_reach_through_a_solid_barrier() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}], WALL_MAP)
	var front := sim.spawn_enemy("grunt", Vector2(80, 0))
	var behind := sim.spawn_enemy("grunt", Vector2(190, 0))
	sim.set_input(1, {"ability": true})
	sim.step()
	check(_enemy(sim, front)["health"] < Tuning.ENEMIES["grunt"]["max_health"], "the grunt in front is hit")
	check_eq(_enemy(sim, behind)["health"], Tuning.ENEMIES["grunt"]["max_health"], "the one behind the wall is not")


func test_a_blast_does_not_aim_at_an_enemy_behind_a_solid_barrier() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}], WALL_MAP)
	sim.spawn_enemy("grunt", Vector2(220, 0))
	sim.set_input(1, {"ability": true})
	sim.step()
	check_eq(_player(sim, 1)["ability_cooldown"], 0.0, "no target in sight: the blast does not fire")


func test_the_stun_spread_stops_at_a_solid_barrier() -> void:
	var sim := _sim([{"id": 1, "role": "support_tank"}], WALL_MAP)
	var front := sim.spawn_enemy("grunt", Vector2(80, 0))
	var behind := sim.spawn_enemy("grunt", Vector2(200, 0))
	sim.set_input(1, {"ability": true})
	sim.step()
	check(_enemy(sim, front)["stunned"], "the grunt in front is stunned")
	check(not _enemy(sim, behind)["stunned"], "the one behind the wall is not")


func test_abilities_reach_across_a_gap() -> void:
	var gap_map := WALL_MAP.duplicate(true)
	gap_map["barriers"][0]["kind"] = "gap"
	var sim := _sim([{"id": 1, "role": "damager"}], gap_map)
	var across := sim.spawn_enemy("grunt", Vector2(220, 0))
	sim.set_input(1, {"ability": true})
	sim.step()
	check(_enemy(sim, across)["health"] < Tuning.ENEMIES["grunt"]["max_health"], "the blast lands across the water")


# --- the map definition -------------------------------------------------------------

func test_players_start_at_the_maps_start_spot_and_know_their_area() -> void:
	var map := MAP.duplicate(true)
	map["start"] = Vector2(-600, 500)
	var sim := _sim([{"id": 1, "role": "damager"}, {"id": 2, "role": "healer_enhancer"}], map)
	for id in [1, 2]:
		check((_player(sim, id)["position"] as Vector2).distance_to(Vector2(-600, 500)) < 60.0, "player %d starts near the start spot" % id)
		check_eq(_player(sim, id)["area"], "West", "and is in the West Area")
	sim.set_input(1, {"move": Vector2.RIGHT})
	_run(sim, 3.5)
	check_eq(_player(sim, 1)["area"], "East", "walking east enters the East Area")


func test_the_outpost_map_loads_from_its_file() -> void:
	var def: Dictionary = Tuning.LEVELS["outpost"]
	var map := Simulation.map_of(def)
	check(map.has("barriers") and map["barriers"].size() > 5, "the outpost map has its Barriers")
	var kinds := {}
	for b: Dictionary in map["barriers"]:
		kinds[b["kind"]] = true
	check_eq(kinds.keys().size(), 3, "all three Barrier kinds are used")
	var outlines: Array[PackedVector2Array] = []
	var holes: Array[PackedVector2Array] = []
	for area: Dictionary in map["areas"]:
		var joined: Array = Simulation.join_ground(outlines, holes, PackedVector2Array(area["points"]))
		outlines = joined[0]
		holes = joined[1]
	check_eq(outlines.size(), 1, "every Area connects into one piece of ground")
	var sim := Simulation.new([{"id": 1, "role": "damager"}], def)
	sim.step()
	check(sim.snapshot()["enemies"].size() > 0, "the first wave spawns")
	check(_player(sim, 1)["area"] != "", "the player starts in a named Area")


func test_waves_on_a_map_spawn_at_its_spawn_points_and_never_inside_a_barrier() -> void:
	var map := MAP.duplicate(true)
	map["spawns"] = [Vector2(300, 0), Vector2(0, -700)]  # the first is inside the rock
	var sim := Simulation.new([{"id": 1, "role": "damager"}], {"map": map, "waves": [{"grunts": 6}]})
	sim.step()
	for e: Dictionary in sim.snapshot()["enemies"]:
		var pos: Vector2 = e["position"]
		check(not (pos.x > 200.0 - GRUNT_R + 0.5 and pos.x < 400.0 + GRUNT_R - 0.5 and absf(pos.y) < 100.0 + GRUNT_R - 0.5),
			"grunt %d is not inside the rock (%s)" % [e["id"], pos])
		check(pos.distance_to(Vector2(300, 0)) < 250.0 or pos.distance_to(Vector2(0, -700)) < 250.0, "grunt %d spawned at a spawn point" % e["id"])


# --- the map's shape comes from its Areas ----------------------------------------------

## An L: a Hall running east (x 0..1000, y 0..200) and a Wing running south
## (x 0..200, y 0..1000), overlapping in their shared corner. Everything else,
## including the square between the two arms, is off the map.
const L_MAP := {
	"start": Vector2(800, 100),
	"areas": [
		{"name": "Hall", "style": "interior", "points": [Vector2(0, 0), Vector2(1000, 0), Vector2(1000, 200), Vector2(0, 200)]},
		{"name": "Wing", "style": "forest", "points": [Vector2(0, 0), Vector2(200, 0), Vector2(200, 1000), Vector2(0, 1000)]},
	],
	"spawns": [Vector2(600, 600)],  # off the map: spawns are pulled onto the ground
}


func _in_l(pos: Vector2, radius: float) -> bool:
	var hall := pos.x >= radius - 0.5 and pos.x <= 1000.0 - radius + 0.5 and pos.y >= radius - 0.5 and pos.y <= 200.0 - radius + 0.5
	var wing := pos.x >= radius - 0.5 and pos.x <= 200.0 - radius + 0.5 and pos.y >= radius - 0.5 and pos.y <= 1000.0 - radius + 0.5
	return hall or wing


func test_the_edge_of_the_map_follows_the_areas() -> void:
	var sim := _sim([{"id": 1, "role": "damager", "position": Vector2(500, 100)}], L_MAP)
	var pos := _walk(sim, Vector2.DOWN, 2.0)
	check(pos.y <= 200.0 - R + 0.5, "the Hall's edge stops the player (y = %s)" % pos.y)
	check(pos.y >= 200.0 - R - 2.0, "right at the edge")


func test_players_walk_from_one_area_into_the_next() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}], L_MAP)
	check_eq(_player(sim, 1)["area"], "Hall", "starts in the Hall")
	var pos := _walk(sim, Vector2(-1, 0.3).normalized(), 4.0)
	check(pos.x < 200.0, "reached the corner (%s)" % pos)
	pos = _walk(sim, Vector2.DOWN, 3.0)
	check(pos.y > 500.0, "walked down the Wing (%s)" % pos)
	check_eq(_player(sim, 1)["area"], "Wing", "and is in the Wing")
	check(_in_l(pos, R), "never off the map")


func test_shots_do_not_cross_the_edge_of_the_map() -> void:
	var sim := _sim([{"id": 1, "role": "damager", "position": Vector2(450, 100)}], L_MAP)
	var e := sim.spawn_enemy("grunt", Vector2(100, 450))
	var shot := _shoot(sim, Vector2(-1, 1).normalized())
	check_eq(_enemy(sim, e)["health"], Tuning.ENEMIES["grunt"]["max_health"], "the grunt round the corner is unhurt")
	check((shot["to"] as Vector2).y <= 201.0, "the shot stops at the Hall's edge (%s)" % shot["to"])


func test_bodies_off_the_map_are_pulled_onto_the_ground() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager"}], {"map": L_MAP, "waves": [{"grunts": 4}]})
	sim.step()
	check_eq(sim.snapshot()["enemies"].size(), 4, "the wave spawned")
	for e: Dictionary in sim.snapshot()["enemies"]:
		check(_in_l(e["position"], GRUNT_R), "grunt %d is on the ground (%s)" % [e["id"], e["position"]])


func test_wardens_reach_is_one_connected_level_with_its_groups_and_beacons_in_place() -> void:
	# Ticket 27: the full Level's hand-edited data stays sound.
	var def: Dictionary = Tuning.LEVELS["reach"]
	var map := Simulation.map_of(def)
	var outlines: Array[PackedVector2Array] = []
	var holes: Array[PackedVector2Array] = []
	for area: Dictionary in map["areas"]:
		var joined: Array = Simulation.join_ground(outlines, holes, PackedVector2Array(area["points"]))
		outlines = joined[0]
		holes = joined[1]
	check_eq(outlines.size(), 1, "every Area connects into one piece of ground")
	var sim := Simulation.new([{"id": 1, "role": "damager"}], def)
	check_eq(_player(sim, 1)["area"], "Crash Site", "the Party starts at the Crash Site")
	var snap := sim.snapshot()
	check(snap["beacons"].size() >= 2, "at least two Beacons")
	check(snap["enemies"].any(func(e: Dictionary) -> bool: return e.get("boss", false)), "the Warden is there")
	for e: Dictionary in snap["enemies"]:
		check(sim._area_at(e["position"]) != "", "enemy %d stands on the ground (%s)" % [e["id"], e["position"]])
	check(sim._find_path(map["start"], Vector2(0, -2700)).size() > 0, "there is a way from the start to the Boss Arena")
