extends "res://tests/case.gd"
## Test seam 1, continued: the armored enemy and armor-break (ticket 13).
## Inputs and snapshots only.

const Tuning := preload("res://sim/tuning.gd")

const ARMORED: Dictionary = Tuning.ENEMIES["armored"]
const ARMOR: Dictionary = Tuning.ENEMIES["armored"]["armor"]
const BLAST: Dictionary = Tuning.ABILITIES["blast"]
const STUN: Dictionary = Tuning.ABILITIES["stun_shot"]

## A Damager (id 1) and a Support/Tank (id 2) side by side at the origin.
func _party() -> Simulation:
	return Simulation.new([{"id": 1, "role": "damager"}, {"id": 2, "role": "support_tank", "position": Vector2(0, 10)}])


func _enemy(sim: Simulation, id: int) -> Dictionary:
	for e: Dictionary in sim.snapshot()["enemies"]:
		if e["id"] == id:
			return e
	return {}


func _run(sim: Simulation, seconds: float) -> void:
	for i in roundi(seconds * Simulation.TICK_RATE):
		sim.step()


func _press(sim: Simulation, player: int) -> void:
	sim.set_input(player, {"ability": true})
	sim.step()


func _hp(sim: Simulation, id: int) -> float:
	return _enemy(sim, id)["health"]


func test_intact_armor_cuts_blast_damage_to_a_small_fraction() -> void:
	var sim := _party()
	var e := sim.spawn_enemy("armored", Vector2(200, 0))
	check_eq(_enemy(sim, e)["armor"], "intact", "armor starts intact")
	_press(sim, 1)
	check_near(ARMORED["max_health"] - _hp(sim, e), BLAST["damage"] * ARMOR["damage_taken"], "blast on intact armor")


func test_intact_armor_cuts_shot_damage_too() -> void:
	var sim := _party()
	var e := sim.spawn_enemy("armored", Vector2(200, 0))
	sim.set_input(1, {"aim": Vector2.RIGHT, "attack": true})
	sim.step()
	var shot: float = Tuning.ROLES["damager"]["attack"]["damage"]
	check_near(ARMORED["max_health"] - _hp(sim, e), shot * ARMOR["damage_taken"], "shot on intact armor")


func test_stun_shot_breaks_armor_then_a_blast_does_full_damage() -> void:
	var sim := _party()
	var e := sim.spawn_enemy("armored", Vector2(200, 0))
	_press(sim, 2)
	var snap := _enemy(sim, e)
	check_eq(snap["armor"], "broken", "the stun shot breaks the armor")
	check(snap["stunned"], "and stuns as usual")
	check_near(snap["armor_back_in"], ARMOR["break"], "armor comes back after the break time", 0.05)
	check_near(ARMORED["max_health"] - snap["health"], STUN["damage"], "the stun shot itself does full damage")
	var hp := _hp(sim, e)
	_press(sim, 1)
	check_near(hp - _hp(sim, e), BLAST["damage"], "blast on broken armor does full damage")


func test_stun_shot_breaks_the_armor_of_every_armored_enemy_it_hits() -> void:
	var sim := _party()
	var a := sim.spawn_enemy("armored", Vector2(150, 10))
	var b := sim.spawn_enemy("armored", Vector2(220, 40))
	var away := sim.spawn_enemy("armored", Vector2(-200, 10))  # behind the Tank: outside the spread
	var g := sim.spawn_enemy("grunt", Vector2(180, -20))
	_press(sim, 2)
	check_eq(_enemy(sim, a)["armor"], "broken", "first armored broken")
	check_eq(_enemy(sim, b)["armor"], "broken", "second armored broken")
	check_eq(_enemy(sim, away)["armor"], "intact", "one outside the spread keeps its armor")
	check_eq(_enemy(sim, g)["armor"], "none", "a grunt has no armor")


func test_broken_armor_comes_back_after_the_break_time() -> void:
	var sim := _party()
	var e := sim.spawn_enemy("armored", Vector2(200, 0))
	_press(sim, 2)
	_run(sim, ARMOR["break"] - 0.2)
	check_eq(_enemy(sim, e)["armor"], "broken", "still broken just before the time is up")
	_run(sim, 0.3)
	check_eq(_enemy(sim, e)["armor"], "intact", "armor is back")
	check_eq(_enemy(sim, e)["armor_back_in"], 0.0, "no countdown while intact")
	var hp := _hp(sim, e)
	_press(sim, 1)
	check_near(hp - _hp(sim, e), BLAST["damage"] * ARMOR["damage_taken"], "and cuts damage again")


func test_armored_enemy_chases_and_hits_like_a_grunt() -> void:
	var sim := Simulation.new([{"id": 1, "role": "support_tank"}])
	var e := sim.spawn_enemy("armored", Vector2(300, 0))
	_run(sim, 0.5)
	check(_enemy(sim, e)["position"].x < 300.0, "it walks toward the player")
	_run(sim, 4.0)
	check(sim.snapshot()["players"][0]["health"] < Tuning.ROLES["support_tank"]["max_health"], "and hurts the player")


# --- groups ----------------------------------------------------------------------

## The enemies of one map group with its per-extra-player scaling, for a Party of party_size.
func _group(enemies: Dictionary, per_extra: Dictionary, party_size: int) -> Dictionary:
	var party := []
	for i in party_size:
		party.append({"id": i + 1, "role": "damager"})
	var map := {"start": Vector2.ZERO, "areas": [{"name": "Field", "style": "open",
			"points": [Vector2(-2000, -2000), Vector2(2000, -2000), Vector2(2000, 2000), Vector2(-2000, 2000)]}],
		"groups": [{"area": "Field", "at": Vector2(1500, 0), "enemies": enemies, "per_extra_player": per_extra}]}
	var sim := Simulation.new(party, {"map": map})
	var count := {}
	for e: Dictionary in sim.snapshot()["enemies"]:
		count[e["kind"]] = count.get(e["kind"], 0) + 1
	return count


func test_a_group_can_mix_in_armored_enemies() -> void:
	check_eq(_group({"grunt": 1, "armored": 2}, {}, 1), {"grunt": 1, "armored": 2}, "grunts and armored enemies")


func test_armored_enemies_scale_with_party_size() -> void:
	var per := {"grunt": 1, "armored": 0.5}
	check_eq(_group({"grunt": 1, "armored": 2}, per, 5), {"grunt": 1 + 4, "armored": 2 + 2}, "four extra players add two armored enemies")
	check_eq(_group({"grunt": 1, "armored": 2}, per, 2), {"grunt": 2, "armored": 2}, "half an armored enemy rounds down")
