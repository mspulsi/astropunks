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
	check_eq(sim.snapshot()["players"][0]["health"], hp, "a stunned enemy does not attack")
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


# --- Healer/Enhancer heal zone (ticket 12) -----------------------------------

const ZONE: Dictionary = Tuning.ABILITIES["heal_zone"]


func _healer(extra := []) -> Simulation:
	var party := [{"id": 1, "role": "healer_enhancer"}]
	party.append_array(extra)
	return Simulation.new(party)


func _player(sim: Simulation, id: int) -> Dictionary:
	for p: Dictionary in sim.snapshot()["players"]:
		if p["id"] == id:
			return p
	return {}


func test_heal_zone_is_placed_where_the_healer_stands_and_stays_there() -> void:
	var sim := _healer()
	sim.set_input(1, {"move": Vector2.RIGHT})
	_run(sim, 0.5)
	var at: Vector2 = _player(sim, 1)["position"]
	sim.set_input(1, {"move": Vector2.ZERO, "ability": true})
	sim.step()
	var zones: Array = sim.snapshot()["zones"]
	check_eq(zones.size(), 1, "one zone on the ground")
	check_eq(zones[0]["position"], at, "at the Healer's feet")
	check_eq(zones[0]["radius"], ZONE["radius"], "with the zone's radius")
	var ev: Array = sim.snapshot()["events"].filter(func(e: Dictionary) -> bool: return e["type"] == "heal_zone")
	check_eq(ev.size(), 1, "placing it is reported as an event")
	sim.set_input(1, {"move": Vector2.LEFT})
	_run(sim, 1.0)
	check_eq(sim.snapshot()["zones"][0]["position"], at, "it stays put when the Healer walks away")


func test_heal_zone_fires_with_no_enemies_around() -> void:
	var sim := _healer()
	_fire(sim)
	check_eq(sim.snapshot()["zones"].size(), 1, "no target needed")


func test_players_in_the_zone_heal_over_time_up_to_their_max() -> void:
	var dmg_max: float = Tuning.ROLES["damager"]["max_health"]
	var sim := _healer([{"id": 2, "role": "damager", "position": Vector2(40, 0), "health": 20.0},
		{"id": 3, "role": "damager", "position": Vector2(0, 0), "health": dmg_max - 3.0}])
	_fire(sim)
	var before: float = _player(sim, 2)["health"]
	_run(sim, 1.0)
	check_near(_player(sim, 2)["health"] - before, ZONE["heal_per_second"], "heals heal_per_second", 0.5)
	check_eq(_player(sim, 3)["health"], dmg_max, "never above max health")


func test_the_healer_heals_in_their_own_zone() -> void:
	var sim := Simulation.new([{"id": 1, "role": "healer_enhancer", "health": 10.0}])
	_fire(sim)
	_run(sim, 1.0)
	check(_player(sim, 1)["health"] > 10.0, "the Healer heals too")


func test_players_outside_the_zone_are_not_healed_or_buffed() -> void:
	var sim := _healer([{"id": 2, "role": "damager", "position": Vector2(ZONE["radius"] + 30.0, 0), "health": 20.0}])
	_fire(sim)
	_run(sim, 1.0)
	check_eq(_player(sim, 2)["health"], 20.0, "outside: no healing")
	check(not _player(sim, 2)["buffed"], "outside: not buffed")
	check(_player(sim, 1)["buffed"], "the Healer standing in it is buffed")


func test_leaving_the_zone_stops_healing_and_the_buff() -> void:
	var sim := _healer([{"id": 2, "role": "damager", "position": Vector2(30, 0), "health": 20.0}])
	_fire(sim)
	sim.step()
	check(_player(sim, 2)["buffed"], "inside: buffed")
	sim.set_input(2, {"move": Vector2.RIGHT})
	_run(sim, 1.5)  # 330 units: well out of the zone
	sim.set_input(2, {"move": Vector2.ZERO})
	sim.step()
	var hp: float = _player(sim, 2)["health"]
	check(not _player(sim, 2)["buffed"], "left: no longer buffed")
	_run(sim, 1.0)
	check_eq(_player(sim, 2)["health"], hp, "left: no longer healing")


func test_downed_players_are_not_healed_back_up_by_the_zone() -> void:
	var sim := _healer([{"id": 2, "role": "damager", "position": Vector2(30, 0), "health": 0.0}])
	_fire(sim)
	_run(sim, 2.0)
	check_eq(_player(sim, 2)["health"], 0.0, "still at zero")
	check(_player(sim, 2)["downed"], "still Downed")
	check(not _player(sim, 2)["buffed"], "a Downed player is not buffed")


## A Damager in the zone (id 2) and one far outside it (id 3), each facing
## its own fresh grunt. Returns the grunts' ids, in then out.
func _buffed_and_not() -> Array:
	var sim := _healer([{"id": 2, "role": "damager", "position": Vector2(20, 0)},
		{"id": 3, "role": "damager", "position": Vector2(2000, 0)}])
	_fire(sim)
	var g_in := sim.spawn_enemy("grunt", Vector2(20, 300))
	var g_out := sim.spawn_enemy("grunt", Vector2(2000, 300))
	return [sim, g_in, g_out]


func test_buffed_players_deal_more_damage_with_their_attack() -> void:
	var shot: float = Tuning.ROLES["damager"]["attack"]["damage"]
	var setup := _buffed_and_not()
	var sim: Simulation = setup[0]
	sim.set_input(2, {"aim": Vector2.DOWN, "attack": true})
	sim.set_input(3, {"aim": Vector2.DOWN, "attack": true})
	sim.step()
	check_near(GRUNT["max_health"] - _enemy(sim, setup[1])["health"], shot * ZONE["damage_multiplier"], "buffed shot")
	check_near(GRUNT["max_health"] - _enemy(sim, setup[2])["health"], shot, "normal shot")


func test_buffed_players_deal_more_damage_with_their_ability() -> void:
	var blast: float = Tuning.ABILITIES["blast"]["damage"]
	var setup := _buffed_and_not()
	var sim: Simulation = setup[0]
	sim.set_input(2, {"ability": true})
	sim.set_input(3, {"ability": true})
	sim.step()
	check_near(GRUNT["max_health"] - _enemy(sim, setup[1])["health"], blast * ZONE["damage_multiplier"], "buffed blast")
	check_near(GRUNT["max_health"] - _enemy(sim, setup[2])["health"], blast, "normal blast")


func test_heal_zone_expires_after_its_duration() -> void:
	var sim := _healer([{"id": 2, "role": "damager", "position": Vector2(30, 0), "health": 20.0}])
	_fire(sim)
	_run(sim, ZONE["duration"] + 0.1)
	check(sim.snapshot()["zones"].is_empty(), "the zone is gone")
	check(not _player(sim, 2)["buffed"], "no buff after it expires")
	var hp: float = _player(sim, 2)["health"]
	_run(sim, 1.0)
	check_eq(_player(sim, 2)["health"], hp, "no healing after it expires")


func test_heal_zone_has_a_cooldown() -> void:
	var sim := _healer()
	_fire(sim)
	check_near(_player(sim, 1)["ability_cooldown"], ZONE["cooldown"] - Simulation.DT, "cooldown started", 0.05)
	_run(sim, ZONE["duration"] + 0.1)
	_fire(sim)
	check(sim.snapshot()["zones"].is_empty(), "pressing during the cooldown places nothing")
	_run(sim, ZONE["cooldown"])
	_fire(sim)
	check_eq(sim.snapshot()["zones"].size(), 1, "after the cooldown it fires again")


# --- a different basic attack for each Role (ticket 30) -----------------------

const SLASH: Dictionary = Tuning.ROLES["support_tank"]["attack"]
const BOLT: Dictionary = Tuning.ROLES["healer_enhancer"]["attack"]


func _slash_events(sim: Simulation) -> Array:
	return sim.snapshot()["events"].filter(func(e: Dictionary) -> bool: return e["type"] == "slash")


## How wide the Tank's slash is, and how hard it hits, a given distance out.
func _slash_width_at(along: float) -> float:
	return lerpf(SLASH["width_near"], SLASH["width_far"], clampf(along / SLASH["range"], 0.0, 1.0))


func _slash_damage_at(along: float) -> float:
	return lerpf(SLASH["damage"], SLASH["damage_far"], clampf(along / SLASH["range"], 0.0, 1.0))


func test_the_tank_slash_is_a_cone_that_cuts_every_enemy_in_its_path() -> void:
	var sim := _tank()
	var reach: float = SLASH["range"]
	var ahead := sim.spawn_enemy("grunt", Vector2(60, 0))
	var behind_it := sim.spawn_enemy("grunt", Vector2(120, 5))  # the wave goes on through the first
	var far_edge := sim.spawn_enemy("grunt", Vector2(150, -(_slash_width_at(150) / 2.0 + GRUNT["radius"] - 4.0)))
	var wide := sim.spawn_enemy("grunt", Vector2(100, _slash_width_at(100) / 2.0 + GRUNT["radius"] + 10.0))
	var behind := sim.spawn_enemy("grunt", Vector2(-60, 0))
	var beyond := sim.spawn_enemy("grunt", Vector2(reach + GRUNT["radius"] + 15.0, 0))
	sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
	sim.step()
	for id in [ahead, behind_it, far_edge]:
		check(_enemy(sim, id)["health"] < GRUNT["max_health"], "enemy %d in the wave's path is cut" % id)
	for id in [wide, behind, beyond]:
		check_eq(_enemy(sim, id)["health"], GRUNT["max_health"], "enemy %d outside it is not" % id)
	var ev: Array = _slash_events(sim)
	check_eq(ev.size(), 1, "the slash is reported")
	check_eq(ev[0]["hits"].size(), 3, "with the enemies it hit")
	check(SLASH["range"] < Tuning.ROLES["damager"]["attack"]["range"], "shorter reach than the Damager's shot")


func test_the_tank_slash_widens_as_it_goes() -> void:
	var sim := _tank()
	var side: float = _slash_width_at(30) / 2.0 + GRUNT["radius"] + 6.0  # just outside the wave close in
	var near_side := sim.spawn_enemy("grunt", Vector2(30, side))
	var far_side := sim.spawn_enemy("grunt", Vector2(SLASH["range"] - 20.0, side))
	sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
	sim.step()
	check_eq(_enemy(sim, near_side)["health"], GRUNT["max_health"], "close in, the wave is narrow and misses")
	check(_enemy(sim, far_side)["health"] < GRUNT["max_health"], "farther out, the same distance to the side is inside it")


func test_the_tank_slash_hits_hardest_close_in() -> void:
	var sim := _tank()
	var close := sim.spawn_enemy("grunt", Vector2(30, 0))
	var far := sim.spawn_enemy("grunt", Vector2(SLASH["range"] - 10.0, 30))
	sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
	sim.step()
	var close_cut: float = GRUNT["max_health"] - _enemy(sim, close)["health"]
	var far_cut: float = GRUNT["max_health"] - _enemy(sim, far)["health"]
	check_near(close_cut, _slash_damage_at(30.0), "close in: near full damage")
	check(far_cut < close_cut, "at the end of its reach it does less (%s vs %s)" % [far_cut, close_cut])
	check(far_cut >= SLASH["damage_far"] - 0.01, "but at least its far damage")


func test_the_tank_slash_swings_even_at_nothing_and_repeats_at_its_interval() -> void:
	var sim := _tank()
	sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
	var swings := 0
	for i in roundi(1.0 * Simulation.TICK_RATE):
		sim.step()
		swings += _slash_events(sim).size()
	check_eq(swings, ceili(1.0 / SLASH["interval"]), "one swing per interval while held")


func test_the_tank_slash_does_not_cut_through_rock() -> void:
	var map := {"areas": [{"name": "Field", "style": "open", "points": [Vector2(-1000, -1000), Vector2(1000, -1000), Vector2(1000, 1000), Vector2(-1000, 1000)]}],
		"barriers": [{"kind": "solid", "points": [Vector2(40, -15), Vector2(55, -15), Vector2(55, 15), Vector2(40, 15)]}]}
	var sim := Simulation.new([{"id": 1, "role": "support_tank"}], {"map": map})
	var hidden := sim.spawn_enemy("grunt", Vector2(85, 0))
	var open := sim.spawn_enemy("grunt", Vector2(70, -38))
	sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
	sim.step()
	check_eq(_enemy(sim, hidden)["health"], GRUNT["max_health"], "the grunt behind the rock is not cut")
	check(_enemy(sim, open)["health"] < GRUNT["max_health"], "the one beside it is")


func test_the_tank_slash_is_boosted_by_the_heal_zone_and_cut_by_armor() -> void:
	var sim := Simulation.new([{"id": 1, "role": "support_tank"}, {"id": 2, "role": "healer_enhancer", "position": Vector2(0, 30)}])
	sim.set_input(2, {"ability": true})
	sim.step()
	var g := sim.spawn_enemy("grunt", Vector2(60, 0))
	var a := sim.spawn_enemy("armored", Vector2(120, 0))
	sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
	sim.step()
	check_near(GRUNT["max_health"] - _enemy(sim, g)["health"], _slash_damage_at(60.0) * ZONE["damage_multiplier"], "boosted in the zone")
	check_near(Tuning.ENEMIES["armored"]["max_health"] - _enemy(sim, a)["health"],
		_slash_damage_at(120.0) * ZONE["damage_multiplier"] * Tuning.ENEMIES["armored"]["armor"]["damage_taken"], "and cut by intact armor")


func test_the_healer_bolt_reaches_farthest_and_fires_fastest_for_the_least_damage() -> void:
	for role: String in ["damager", "support_tank"]:
		var other: Dictionary = Tuning.ROLES[role]["attack"]
		check(BOLT["range"] > other["range"], "the Healer outranges the %s" % role)
		check(BOLT["interval"] < other["interval"], "and fires faster")
		check(BOLT["damage"] < other["damage"], "for less damage per hit")
	var sim := _healer()
	var near_end := sim.spawn_enemy("grunt", Vector2(BOLT["range"] - 20.0, 0))
	sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
	sim.step()
	check_eq(_enemy(sim, near_end)["health"], GRUNT["max_health"] - BOLT["damage"], "a bolt lands near the end of its range")
	var shots := 1
	for i in roundi(1.0 * Simulation.TICK_RATE) - 1:
		sim.step()
		shots += sim.snapshot()["events"].filter(func(e: Dictionary) -> bool: return e["type"] == "shot").size()
	check_eq(shots, ceili(1.0 / BOLT["interval"]), "one bolt per interval while held")
	var far := _healer()
	var out_of_reach := far.spawn_enemy("grunt", Vector2(BOLT["range"] + GRUNT["radius"] + 20.0, 0))
	far.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
	far.step()
	check_eq(_enemy(far, out_of_reach)["health"], GRUNT["max_health"], "nothing beyond its range")
