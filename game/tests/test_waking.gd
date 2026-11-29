extends "res://tests/case.gd"
## Test seam 1, continued: enemies wait in their Areas and wake on sight
## (ticket 24). Inputs and snapshots only. Each test uses a small inline map
## whose enemies come from its "groups".

const Tuning := preload("res://sim/tuning.gd")

const GRUNT: Dictionary = Tuning.ENEMIES["grunt"]
const SIGHT: float = Tuning.ENEMIES["grunt"]["sight"]
const AI: Dictionary = Tuning.ENEMY_AI


const FIELD := [Vector2(-1500, -1500), Vector2(1500, -1500), Vector2(1500, 1500), Vector2(-1500, 1500)]


## A one-Area field with the given groups and barriers.
func _map(groups: Array, barriers := []) -> Dictionary:
	return {"start": Vector2.ZERO, "areas": [{"name": "Field", "style": "open", "points": FIELD}],
		"barriers": barriers, "groups": groups}


func _sim(party: Array, map: Dictionary) -> Simulation:
	return Simulation.new(party, {"map": map})


func _box(x0: float, y0: float, x1: float, y1: float) -> Array:
	return [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]


func _enemies(sim: Simulation) -> Array:
	return sim.snapshot()["enemies"]


func _player(sim: Simulation, id: int) -> Dictionary:
	for p: Dictionary in sim.snapshot()["players"]:
		if p["id"] == id:
			return p
	return {}


func _run(sim: Simulation, seconds: float) -> void:
	for i in roundi(seconds * Simulation.TICK_RATE):
		sim.step()


func _all_awake(sim: Simulation) -> bool:
	return _enemies(sim).all(func(e: Dictionary) -> bool: return e["awake"])


func _none_awake(sim: Simulation) -> bool:
	return _enemies(sim).all(func(e: Dictionary) -> bool: return not e["awake"])


func _group(at: Vector2, grunts: int, extra := 0.0) -> Dictionary:
	return {"area": "Field", "at": at, "enemies": {"grunt": grunts}, "per_extra_player": {"grunt": extra}}


# --- waiting -------------------------------------------------------------------------

func test_a_maps_groups_are_placed_at_the_start_asleep() -> void:
	var sim := _sim([{"id": 1, "role": "support_tank"}], _map([_group(Vector2(800, 0), 3)]))
	check_eq(_enemies(sim).size(), 3, "the group is there from the start")
	check(_none_awake(sim), "asleep")
	for e: Dictionary in _enemies(sim):
		check((e["position"] as Vector2).distance_to(Vector2(800, 0)) < 120.0, "around its spot (%s)" % e["position"])


func test_waiting_enemies_neither_move_nor_attack() -> void:
	var sim := _sim([{"id": 1, "role": "support_tank"}], _map([_group(Vector2(SIGHT + 150.0, 0), 2)]))
	var before: Array = _enemies(sim).map(func(e: Dictionary) -> Vector2: return e["position"])
	_run(sim, 3.0)
	var after: Array = _enemies(sim).map(func(e: Dictionary) -> Vector2: return e["position"])
	check_eq(after, before, "they stay put")
	check_eq(_player(sim, 1)["health"], Tuning.ROLES["support_tank"]["max_health"], "and nobody is hurt")
	check(_none_awake(sim), "still asleep")
	check_eq(sim.snapshot()["level"]["phase"], "breather", "nothing awake: a Breather")


# --- waking ----------------------------------------------------------------------------

func test_a_group_wakes_together_when_one_of_them_sees_a_player() -> void:
	# One grunt sits where the player will come into its sight; its groupmate is far behind it.
	var sim := _sim([{"id": 1, "role": "support_tank"}], _map([
		{"area": "Field", "at": Vector2(SIGHT + 100.0, 0), "enemies": {"grunt": 1}, "group": "pack"},
		{"area": "Field", "at": Vector2(SIGHT + 900.0, 0), "enemies": {"grunt": 1}, "group": "pack"}]))
	sim.set_input(1, {"move": Vector2.RIGHT})
	var woke_at := -1.0
	for i in 3 * Simulation.TICK_RATE:
		sim.step()
		if _all_awake(sim):
			woke_at = i * Simulation.DT
			break
	check(woke_at >= 0.0, "both woke")
	check(woke_at > 0.2, "only once the player came into sight (%s s)" % woke_at)
	check(sim.snapshot()["level"]["phase"] == "fight", "enemies awake: a Fight")


func test_a_sleeping_enemy_wakes_its_group_when_hurt() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}], _map([
		{"area": "Field", "at": Vector2(SIGHT + 80.0, 0), "enemies": {"grunt": 1}, "group": "pack"},
		{"area": "Field", "at": Vector2(SIGHT + 600.0, 300), "enemies": {"grunt": 1}, "group": "pack"}]))
	sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
	sim.step()
	sim.set_input(1, {"attack": false})
	sim.step()
	check(_all_awake(sim), "shot from beyond its sight, it and its group wake")


func test_rock_blocks_an_enemys_sight_but_water_does_not() -> void:
	for kind in ["solid", "gap"]:
		var sim := _sim([{"id": 1, "role": "support_tank"}],
			_map([_group(Vector2(SIGHT - 60.0, 0), 1)], [{"kind": kind, "points": _box(100, -200, 140, 200)}]))
		_run(sim, 1.0)
		if kind == "solid":
			check(_none_awake(sim), "behind rock, it does not see the player")
		else:
			check(_all_awake(sim), "across water, it does")


func test_a_player_in_plants_is_hidden_from_waiting_enemies() -> void:
	var sim := _sim([{"id": 1, "role": "support_tank", "position": Vector2(0, 0)}],
		_map([_group(Vector2(SIGHT - 80.0, 0), 1)], [{"kind": "cover", "points": _box(-60, -60, 60, 60)}]))
	_run(sim, 1.0)
	check(_player(sim, 1)["hidden"], "the player in the plants is hidden")
	check(_none_awake(sim), "and the enemy, in range, does not see them")
	sim.set_input(1, {"move": Vector2.DOWN})
	_run(sim, 1.0)
	check(not _player(sim, 1)["hidden"], "out of the plants")
	check(_all_awake(sim), "now it sees them")


# --- chasing ------------------------------------------------------------------------------

func test_an_awake_enemy_keeps_tracking_a_player_who_ducks_into_plants_close_by() -> void:
	var sim := _sim([{"id": 1, "role": "support_tank", "position": Vector2(0, 0)}],
		_map([_group(Vector2(AI["track_range"] - 40.0, 0), 1)], [{"kind": "cover", "points": _box(-60, -60, 60, 60)}]))
	# Wake it by stepping out of the plants, then step back in.
	sim.set_input(1, {"move": Vector2.UP})
	_run(sim, 0.6)
	check(_all_awake(sim), "awake")
	sim.set_input(1, {"move": Vector2.DOWN})
	_run(sim, 0.4)
	sim.set_input(1, {"move": Vector2.ZERO})
	check(_player(sim, 1)["hidden"], "back in the plants")
	_run(sim, 1.0)  # past any shot already winding up when they hid
	var fired := false
	for i in 3 * Simulation.TICK_RATE:
		sim.step()
		fired = fired or sim.snapshot()["events"].any(func(e: Dictionary) -> bool: return e["type"] == "enemy_fire")
	check(fired, "close by, it still sees them and shoots again")


func test_outrun_into_plants_it_loses_you_and_calms_down_where_it_last_saw_you() -> void:
	# The player (faster than a grunt) runs off into a big thicket and keeps going inside it.
	var start := Vector2(SIGHT - 40.0, 0)
	var sim := _sim([{"id": 1, "role": "damager", "position": Vector2(0, 0)}],
		_map([_group(start, 1)], [{"kind": "cover", "points": _box(-900, -150, -340, 150)}]))
	_run(sim, 0.2)
	check(_all_awake(sim), "it saw the player in the open")
	sim.set_input(1, {"move": Vector2.LEFT})
	_run(sim, 3.0)
	sim.set_input(1, {"move": Vector2.ZERO})
	check(_player(sim, 1)["hidden"], "deep in the plants")
	_run(sim, AI["calm_down"] + 6.0)
	check(_none_awake(sim), "it lost the player and went back to waiting")
	check_eq(sim.snapshot()["level"]["phase"], "breather", "a Breather again")
	var pos: Vector2 = _enemies(sim)[0]["position"]
	check(pos.distance_to(start) > 150.0, "after going to look where it last saw them (%s)" % pos)


func test_an_awake_enemy_finds_its_way_around_a_wall() -> void:
	# A wall between them with a way round its end; a straight chase would stick.
	# The group starts awake (an ambush), knowing where the Party is.
	var wall := {"kind": "solid", "points": _box(150, -400, 190, 120)}
	var sim := _sim([{"id": 1, "role": "support_tank", "position": Vector2(0, 0)}], _map([
		{"area": "Field", "at": Vector2(330, 0), "enemies": {"grunt": 1}, "awake": true}], [wall]))
	check(_all_awake(sim), "an awake group starts awake")
	var fired := false
	for i in 12 * Simulation.TICK_RATE:
		sim.step()
		if not sim.snapshot()["projectiles"].is_empty():
			fired = true
			break
	check(fired, "it walked round the wall and got a clear shot")
	var pos: Vector2 = _enemies(sim)[0]["position"]
	check(pos.y > 120.0 or pos.x < 150.0, "by going round the wall's end (%s)" % pos)


# --- groups, Areas and the Level -------------------------------------------------------

func test_groups_scale_with_party_size() -> void:
	var map := _map([_group(Vector2(900, 0), 2, 0.5)])
	var solo := _sim([{"id": 1, "role": "damager"}], map)
	check_eq(_enemies(solo).size(), 2, "a Party of one gets the group as written")
	var party := []
	for i in 5:
		party.append({"id": i + 1, "role": "damager"})
	var five := _sim(party, map)
	check_eq(_enemies(five).size(), 4, "four extra players add half a grunt each, rounded down")


func test_clearing_an_areas_groups_marks_it_cleared_and_clearing_all_wins() -> void:
	var map := {"start": Vector2.ZERO, "areas": [
			{"name": "West", "style": "open", "points": _box(-1500, -1500, 5, 1500)},
			{"name": "East", "style": "open", "points": _box(-5, -1500, 1500, 1500)}],
		"groups": [{"area": "West", "at": Vector2(-200, 0), "enemies": {"grunt": 1}},
			{"area": "East", "at": Vector2(1300, 0), "enemies": {"grunt": 1}}]}
	var sim := _sim([{"id": 1, "role": "damager"}], map)
	check_eq(sim.snapshot()["level"]["areas_total"], 2, "two Areas have enemies")
	for i in 20 * Simulation.TICK_RATE:
		sim.set_input(1, {"aim": Vector2.LEFT, "attack": true})
		sim.step()
		if sim.snapshot()["level"]["areas_cleared"].size() == 1:
			break
	check_eq(sim.snapshot()["level"]["areas_cleared"], ["West"], "the West is cleared")
	check_eq(sim.snapshot()["level"]["outcome"], "", "the Level goes on")
	for i in 30 * Simulation.TICK_RATE:
		sim.set_input(1, {"move": Vector2.RIGHT, "aim": Vector2.RIGHT, "attack": true})
		sim.step()
		if sim.snapshot()["level"]["outcome"] != "":
			break
	check_eq(sim.snapshot()["level"]["outcome"], "won", "every enemy beaten: won")


func test_in_a_2_player_party_a_downed_partner_gets_up_when_the_fight_ends() -> void:
	var sim := _sim([{"id": 1, "role": "damager"}, {"id": 2, "role": "damager", "position": Vector2(-300, 0), "health": 0.0}],
		_map([_group(Vector2(250, 0), 1)]))
	for i in 10 * Simulation.TICK_RATE:
		sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
		sim.step()
		if _enemies(sim).is_empty():
			break
	sim.step()
	check(not _player(sim, 2)["downed"], "the Fight ended: the partner is back up")


func test_a_group_whose_member_died_still_wakes_again_after_calming_down() -> void:
	# Playtest bug: an armored enemy whose grunt groupmate had died never woke again
	# after going back to waiting.
	var sim := _sim([{"id": 1, "role": "damager", "position": Vector2(0, 0)}], _map([
		{"area": "Field", "at": Vector2(SIGHT + 60.0, 0), "enemies": {"grunt": 1}, "group": "pack"},
		{"area": "Field", "at": Vector2(SIGHT + 60.0, 700), "enemies": {"armored": 1}, "group": "pack"}]))
	# Shoot the grunt dead from beyond its sight; that wakes the pack.
	for i in 6 * Simulation.TICK_RATE:
		sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
		sim.step()
		if _enemies(sim).size() == 1:
			break
	sim.set_input(1, {"attack": false})
	check_eq(_enemies(sim).size(), 1, "the grunt is dead")
	check(_all_awake(sim), "the armored one is awake")
	# Run far off so it loses the player and calms down.
	sim.set_input(1, {"move": Vector2.LEFT})
	_run(sim, 6.0)
	sim.set_input(1, {"move": Vector2.ZERO})
	for i in 30 * Simulation.TICK_RATE:
		sim.step()
		if _none_awake(sim):
			break
	check(_none_awake(sim), "it went back to waiting")
	# Walk back towards it until it sees the player again.
	var woke := false
	for i in 20 * Simulation.TICK_RATE:
		var a: Vector2 = _enemies(sim)[0]["position"]
		var me: Vector2 = _player(sim, 1)["position"]
		sim.set_input(1, {"move": me.direction_to(a) if me.distance_to(a) > 150.0 else Vector2.ZERO})
		sim.step()
		if _all_awake(sim):
			woke = true
			break
	check(woke, "it wakes again when it sees the player")
