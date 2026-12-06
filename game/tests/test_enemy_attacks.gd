extends "res://tests/case.gd"
## Test seam 1, continued: enemies attack with telegraphed projectiles
## (ticket 29). Inputs and snapshots only.

const Tuning := preload("res://sim/tuning.gd")

const SPIT: Dictionary = Tuning.ENEMIES["grunt"]["attack"]
const MISSILE: Dictionary = Tuning.ENEMIES["armored"]["attack"]
const TANK_MAX: float = Tuning.ROLES["support_tank"]["max_health"]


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


func _events(sim: Simulation, type: String) -> Array:
	return sim.snapshot()["events"].filter(func(e: Dictionary) -> bool: return e["type"] == type)


## Steps until an enemy fires (a projectile appears), returning false if none
## does within the time.
func _until_fired(sim: Simulation, seconds := 3.0) -> bool:
	for i in roundi(seconds * Simulation.TICK_RATE):
		sim.step()
		if not sim.snapshot()["projectiles"].is_empty():
			return true
	return false


## Steps until the first "fizzle" (a projectile ending without a hit) and returns it.
func _until_fizzle(sim: Simulation, seconds := 3.0) -> Dictionary:
	for i in roundi(seconds * Simulation.TICK_RATE):
		sim.step()
		var f := _events(sim, "fizzle")
		if not f.is_empty():
			return f[0]
	return {}


# --- grunt: a short, slow spit --------------------------------------------------------

func test_a_grunt_winds_up_before_it_spits() -> void:
	var sim := Simulation.new([{"id": 1, "role": "support_tank"}])
	var g := sim.spawn_enemy("grunt", Vector2(120, 0))
	sim.step()
	check(_enemy(sim, g)["winding"], "the grunt is winding up")
	check(sim.snapshot()["projectiles"].is_empty(), "nothing fired yet")
	_run(sim, SPIT["windup"] - 0.1)
	check(sim.snapshot()["projectiles"].is_empty(), "still nothing just before the wind-up ends")
	check(_until_fired(sim, 0.3), "then it spits")
	var shot: Dictionary = sim.snapshot()["projectiles"][0]
	check_eq(shot["kind"], "glob", "a glob")
	check(not _enemy(sim, g)["winding"], "done winding")


func test_a_glob_hurts_a_player_who_stands_still() -> void:
	var sim := Simulation.new([{"id": 1, "role": "support_tank"}])
	sim.spawn_enemy("grunt", Vector2(120, 0))
	_until_fired(sim)
	for i in 2 * Simulation.TICK_RATE:
		sim.step()
		if sim.snapshot()["projectiles"].is_empty():
			break
	check_eq(_player(sim, 1)["health"], TANK_MAX - SPIT["damage"], "hit once for the glob's damage")
	check(sim.snapshot()["projectiles"].is_empty(), "the glob is gone")


func test_a_player_who_moves_dodges_the_glob() -> void:
	var sim := Simulation.new([{"id": 1, "role": "support_tank"}])
	sim.spawn_enemy("grunt", Vector2(150, 0))
	_until_fired(sim)
	sim.set_input(1, {"move": Vector2.UP})
	var fizzle := _until_fizzle(sim)
	check(not fizzle.is_empty(), "the glob flies on and ends")
	check_eq(_player(sim, 1)["health"], TANK_MAX, "missed")


func test_no_damage_on_contact() -> void:
	var sim := Simulation.new([{"id": 1, "role": "support_tank"}])
	sim.spawn_enemy("grunt", Vector2(Tuning.PLAYER_RADIUS + Tuning.ENEMIES["grunt"]["radius"], 0))
	_run(sim, SPIT["windup"] - 0.05)
	check_eq(_player(sim, 1)["health"], TANK_MAX, "touching a grunt does not hurt; only its spit does")


func test_a_glob_stops_at_a_solid_barrier_but_flies_over_a_gap() -> void:
	# The player dodges; the glob flies on toward a Barrier behind where they stood.
	var results := {}
	for kind in ["solid", "gap"]:
		var map := {"areas": [{"name": "Field", "style": "open", "points": [Vector2(-1000, -1000), Vector2(1000, -1000), Vector2(1000, 1000), Vector2(-1000, 1000)]}],
			"barriers": [{"kind": kind, "points": [Vector2(-60, -100), Vector2(-40, -100), Vector2(-40, 100), Vector2(-60, 100)]}]}
		var sim := Simulation.new([{"id": 1, "role": "support_tank"}], {"map": map})
		sim.spawn_enemy("grunt", Vector2(150, 0))
		_until_fired(sim)
		sim.set_input(1, {"move": Vector2.UP})
		results[kind] = _until_fizzle(sim)
	check(not results["solid"].is_empty() and (results["solid"]["position"] as Vector2).x >= -42.0,
		"the glob ends at the rock (%s)" % results["solid"].get("position"))
	check(not results["gap"].is_empty() and (results["gap"]["position"] as Vector2).x < -60.0,
		"but flies over the water (%s)" % results["gap"].get("position"))


func test_an_enemy_without_a_clear_line_does_not_fire() -> void:
	var map := {"areas": [{"name": "Field", "style": "open", "points": [Vector2(-1000, -1000), Vector2(1000, -1000), Vector2(1000, 1000), Vector2(-1000, 1000)]}],
		"barriers": [{"kind": "solid", "points": [Vector2(60, -300), Vector2(90, -300), Vector2(90, 300), Vector2(60, 300)]}]}
	var sim := Simulation.new([{"id": 1, "role": "support_tank"}], {"map": map})
	var g := sim.spawn_enemy("grunt", Vector2(150, 0))
	var wound_up := false
	for i in 3 * Simulation.TICK_RATE:
		sim.step()
		wound_up = wound_up or _enemy(sim, g)["winding"]
	check(not wound_up, "it does not even wind up without a clear line")
	check(sim.snapshot()["projectiles"].is_empty(), "no shot through the rock")
	check_eq(_player(sim, 1)["health"], TANK_MAX, "unhurt")


func test_a_target_who_steps_behind_rock_during_the_wind_up_is_not_shot() -> void:
	var map := {"areas": [{"name": "Field", "style": "open", "points": [Vector2(-1000, -1000), Vector2(1000, -1000), Vector2(1000, 1000), Vector2(-1000, 1000)]}],
		"barriers": [{"kind": "solid", "points": [Vector2(60, 20), Vector2(90, 20), Vector2(90, 300), Vector2(60, 300)]}]}
	var sim := Simulation.new([{"id": 1, "role": "support_tank"}], {"map": map})
	var g := sim.spawn_enemy("grunt", Vector2(150, 0))
	sim.step()
	check(_enemy(sim, g)["winding"], "it winds up while the line is clear")
	sim.set_input(1, {"move": Vector2.DOWN})
	check(not _until_fired(sim, SPIT["windup"] + 0.1), "the player ducked behind the rock: no shot")


func test_globs_pass_downed_players_and_hit_standing_ones() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager", "position": Vector2(40, 0), "health": 0.0},
		{"id": 2, "role": "support_tank", "position": Vector2(0, 0)}])
	sim.spawn_enemy("grunt", Vector2(150, 0))
	_until_fired(sim)
	_run(sim, 1.0)
	check(_player(sim, 2)["health"] < TANK_MAX, "the standing player behind is hit")
	check_eq(_player(sim, 1)["health"], 0.0, "the Downed player in front is passed over")


func test_a_stun_during_the_wind_up_cancels_the_shot() -> void:
	var sim := Simulation.new([{"id": 1, "role": "support_tank"}])
	var g := sim.spawn_enemy("grunt", Vector2(120, 0))
	sim.step()
	check(_enemy(sim, g)["winding"], "winding up")
	sim.set_input(1, {"ability": true})
	sim.step()
	check(_enemy(sim, g)["stunned"], "stunned")
	check(not _enemy(sim, g)["winding"], "the wind-up is cancelled")
	_run(sim, Tuning.ABILITIES["stun_shot"]["stun"] - 0.2)
	check(sim.snapshot()["projectiles"].is_empty(), "no shot while stunned")


# --- armored: a missile that explodes --------------------------------------------------

## Steps until the first "splash" (a missile exploding) and returns it.
func _until_splash(sim: Simulation, seconds := 3.0) -> Dictionary:
	for i in roundi(seconds * Simulation.TICK_RATE):
		sim.step()
		var f := _events(sim, "splash")
		if not f.is_empty():
			return f[0]
	return {}


func test_an_armored_enemy_fires_a_missile_at_a_player_who_stands_still() -> void:
	var sim := Simulation.new([{"id": 1, "role": "support_tank"}])
	sim.spawn_enemy("armored", Vector2(250, 0))
	check(_until_fired(sim), "it fires")
	check_eq(sim.snapshot()["projectiles"][0]["kind"], "missile", "a missile")
	check(not _until_splash(sim).is_empty(), "it explodes")
	check_eq(_player(sim, 1)["health"], TANK_MAX - MISSILE["damage"], "hit once for the missile's damage")


func test_a_missile_flies_at_where_the_player_was_when_it_fired() -> void:
	var sim := Simulation.new([{"id": 1, "role": "support_tank", "position": Vector2(0, -120)}])
	sim.spawn_enemy("armored", Vector2(180, 0))
	sim.set_input(1, {"move": Vector2.DOWN})
	_until_fired(sim)
	var fired: Dictionary = _events(sim, "enemy_fire")[0]
	var stood: Vector2 = _player(sim, 1)["position"]
	var heading: Vector2 = sim.snapshot()["projectiles"][0]["heading"]
	check(absf(heading.angle_to((stood - (fired["from"] as Vector2)).normalized())) < 0.05,
		"aimed at where the player was (heading %s)" % heading)


func test_a_player_who_turns_back_dodges_the_missile() -> void:
	var sim := Simulation.new([{"id": 1, "role": "support_tank"}])
	sim.spawn_enemy("armored", Vector2(250, 0))
	sim.set_input(1, {"move": Vector2.DOWN})
	_until_fired(sim)
	sim.set_input(1, {"move": Vector2.UP})
	var blast := _until_splash(sim)
	check(not blast.is_empty(), "it flies on and explodes")
	check_eq(_player(sim, 1)["health"], TANK_MAX, "missed")


func test_a_missile_explodes_at_the_end_of_its_reach() -> void:
	var sim := Simulation.new([{"id": 1, "role": "support_tank"}])
	sim.spawn_enemy("armored", Vector2(250, 0))
	_until_fired(sim)
	var from: Vector2 = _events(sim, "enemy_fire")[0]["from"]
	sim.set_input(1, {"move": Vector2.UP})  # dodge sideways: nothing to hit
	var blast := _until_splash(sim)
	var flown := from.distance_to(blast.get("position", from))
	var expected: float = Tuning.ENEMIES["armored"]["radius"] + MISSILE["reach"]
	check(absf(flown - expected) < 10.0, "it explodes after its reach (%.0f from the enemy, expected %.0f)" % [flown, expected])


func test_a_missiles_blast_hurts_a_teammate_next_to_the_one_it_hits() -> void:
	var sim := Simulation.new([{"id": 1, "role": "support_tank", "position": Vector2(0, 0)},
		{"id": 2, "role": "damager", "position": Vector2(0, 40)}])
	sim.spawn_enemy("armored", Vector2(250, 0))
	_until_fired(sim)
	_until_splash(sim)
	check_eq(_player(sim, 1)["health"], TANK_MAX - MISSILE["damage"], "the one it hit")
	check_eq(_player(sim, 2)["health"], Tuning.ROLES["damager"]["max_health"] - MISSILE["damage"], "and the one beside them")


func test_a_missile_explodes_at_a_solid_barrier_but_flies_over_a_gap() -> void:
	# The player dodges; the missile flies on toward a Barrier behind where they stood.
	var results := {}
	for kind in ["solid", "gap"]:
		var map := {"areas": [{"name": "Field", "style": "open", "points": [Vector2(-1000, -1000), Vector2(1000, -1000), Vector2(1000, 1000), Vector2(-1000, 1000)]}],
			"barriers": [{"kind": kind, "points": [Vector2(-40, -60), Vector2(-20, -60), Vector2(-20, 60), Vector2(-40, 60)]}]}
		var sim := Simulation.new([{"id": 1, "role": "support_tank"}], {"map": map})
		sim.spawn_enemy("armored", Vector2(250, 0))
		_until_fired(sim)
		sim.set_input(1, {"move": Vector2.UP})
		results[kind] = _until_splash(sim)
	check(not results["solid"].is_empty() and (results["solid"]["position"] as Vector2).x >= -22.0,
		"it explodes at the rock (%s)" % results["solid"].get("position"))
	check(not results["gap"].is_empty() and (results["gap"]["position"] as Vector2).x < -40.0,
		"but flies over the water (%s)" % results["gap"].get("position"))
