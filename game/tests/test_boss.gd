extends "res://tests/case.gd"
## The boss, the Warden (ticket 18). Inputs and snapshots only, plus the Host
## commands spawn_enemy and damage_enemy to put it into a phase quickly.

const Tuning := preload("res://sim/tuning.gd")

const W: Dictionary = Tuning.ENEMIES["warden"]
const BOSS: Dictionary = Tuning.BOSS


static func _box(x0: float, y0: float, x1: float, y1: float) -> Array:
	return [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]


func _arena(groups := []) -> Dictionary:
	return {"map": {"start": Vector2.ZERO, "areas": [{"name": "Arena", "style": "arena", "points": _box(-2000, -2000, 2000, 2000)}],
		"groups": groups}}


func _boss(sim: Simulation) -> Dictionary:
	for e: Dictionary in sim.snapshot()["enemies"]:
		if e["kind"] == "warden":
			return e
	return {}


func _run(sim: Simulation, seconds: float) -> void:
	for i in roundi(seconds * Simulation.TICK_RATE):
		sim.step()


func _events(sim: Simulation, type: String) -> Array:
	return sim.snapshot()["events"].filter(func(e: Dictionary) -> bool: return e["type"] == type)


## A Party of one Damager at the origin with the Warden awake 300 to the east.
func _fight(party := [{"id": 1, "role": "damager"}]) -> Array:
	var sim := Simulation.new(party, _arena())
	var id := sim.spawn_enemy("warden", Vector2(300, 0))
	return [sim, id]


func test_the_warden_waits_in_its_area_like_other_enemies() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager"}], _arena([{"area": "Arena", "at": Vector2(1500, 0), "enemies": {"warden": 1}}]))
	_run(sim, 2.0)
	check(not _boss(sim)["awake"], "asleep while nobody is in sight")
	check(sim.snapshot()["projectiles"].is_empty(), "and quiet")


func test_its_health_scales_with_party_size() -> void:
	var solo: Dictionary = _boss(_fight()[0])
	var party := []
	for i in 4:
		party.append({"id": i + 1, "role": "damager", "position": Vector2(0, i * 30)})
	var four: Dictionary = _boss(_fight(party)[0])
	check_eq(solo["max_health"], W["max_health"], "a Party of one faces its base health")
	check_near(four["max_health"], W["max_health"] * (1.0 + W["health_per_extra_player"] * 3), "three extra players add to it", 0.5)
	check(four["boss"], "it is flagged as the boss (for the health bar)")


func test_phase_one_is_armored_until_a_stun_breaks_it() -> void:
	var f := _fight([{"id": 1, "role": "support_tank"}])
	var sim: Simulation = f[0]
	check_eq(_boss(sim)["phase"], 1, "phase 1")
	check_eq(_boss(sim)["armor"], "intact", "armored")
	sim.damage_enemy(f[1], 100.0)
	sim.step()
	check_near(W["max_health"] - _boss(sim)["health"], 100.0 * BOSS["armor"]["damage_taken"], "damage cut while armored", 0.5)
	sim.set_input(1, {"ability_aim": Vector2.RIGHT, "ability": true})
	sim.step()
	check_eq(_boss(sim)["armor"], "broken", "the stun breaks it")


func test_phase_two_is_exposed_and_calls_in_adds() -> void:
	var f := _fight()
	var sim: Simulation = f[0]
	sim.damage_enemy(f[1], W["max_health"] * 0.35 / BOSS["armor"]["damage_taken"])  # armored: 35% gets through
	sim.step()
	check_eq(_boss(sim)["phase"], 2, "below 70% health: phase 2")
	check_eq(_boss(sim)["armor"], "none", "exposed")
	check(not _events(sim, "boss_phase").is_empty() or sim.snapshot()["enemies"].size() > 1, "the change is reported")
	check_eq(sim.snapshot()["enemies"].size(), 1 + BOSS["phases"][1]["summon"], "grunts are called in")
	var hp: float = _boss(sim)["health"]
	sim.damage_enemy(f[1], 100.0)
	sim.step()
	check_near(hp - _boss(sim)["health"], 100.0, "full damage while exposed", 0.5)


func test_phase_three_is_armored_again() -> void:
	var f := _fight()
	var sim: Simulation = f[0]
	sim.damage_enemy(f[1], W["max_health"] * 0.35 / BOSS["armor"]["damage_taken"])
	sim.step()
	sim.damage_enemy(f[1], W["max_health"] * 0.35)
	sim.step()
	check_eq(_boss(sim)["phase"], 3, "below 40%: phase 3")
	check_eq(_boss(sim)["armor"], "intact", "armored again")


func test_it_keeps_firing_a_ring_of_short_shots() -> void:
	var f := _fight()
	var sim: Simulation = f[0]
	var most := 0
	for i in roundi(4.0 * Simulation.TICK_RATE):
		sim.step()
		var globs: Array = sim.snapshot()["projectiles"].filter(func(q: Dictionary) -> bool: return q["kind"] == "glob")
		most = maxi(most, globs.size())
	check(most >= BOSS["ring"]["shots"], "a whole ring of shots in the air at once (%d)" % most)


func test_the_slam_lands_where_most_players_stand_together() -> void:
	# Two Damagers together, one alone; the slam goes to the pair.
	var f := _fight([{"id": 3, "role": "damager", "position": Vector2(0, -300)},
		{"id": 1, "role": "damager", "position": Vector2(0, 200)}, {"id": 2, "role": "damager", "position": Vector2(30, 200)}])
	var sim: Simulation = f[0]
	var slam := {}
	for i in roundi(10.0 * Simulation.TICK_RATE):
		sim.step()
		for q: Dictionary in sim.snapshot()["projectiles"]:
			if q["kind"] == "slam":
				slam = q
		if not slam.is_empty():
			break
	check(not slam.is_empty(), "a slam is marked on the ground")
	check((slam["to"] as Vector2).distance_to(Vector2(15, 200)) < 40.0, "where the pair stands (%s)" % slam.get("to"))


func test_a_slam_hurts_those_who_stay_and_spares_those_who_move() -> void:
	var f := _fight([{"id": 1, "role": "support_tank", "position": Vector2(0, 200)}, {"id": 2, "role": "support_tank", "position": Vector2(30, 200)}])
	var sim: Simulation = f[0]
	for i in roundi(10.0 * Simulation.TICK_RATE):
		sim.step()
		if sim.snapshot()["projectiles"].any(func(q: Dictionary) -> bool: return q["kind"] == "slam"):
			break
	sim.set_input(2, {"move": Vector2.DOWN})  # player 2 runs out of the circle; player 1 stays
	var hp1: float = sim.snapshot()["players"][0]["health"]
	var landed := false
	for i in roundi((BOSS["slam"]["windup"] + 0.3) * Simulation.TICK_RATE):
		sim.step()
		landed = landed or _events(sim, "splash").any(func(e: Dictionary) -> bool: return e["radius"] == BOSS["slam"]["radius"])
	check(landed, "the slam lands")
	check(sim.snapshot()["players"][0]["health"] <= hp1 - BOSS["slam"]["damage"] + 0.01, "the one who stayed is hit hard")
	check(sim.snapshot()["players"][1]["health"] > Tuning.ROLES["support_tank"]["max_health"] - BOSS["slam"]["damage"], "the one who ran is not slammed")


func test_from_phase_two_it_charges_along_a_marked_line() -> void:
	var f := _fight([{"id": 1, "role": "support_tank", "position": Vector2(0, 0)}])
	var sim: Simulation = f[0]
	sim.damage_enemy(f[1], W["max_health"] * 0.35 / BOSS["armor"]["damage_taken"])
	var telegraph := {}
	var hit := false
	var lost := 0.0
	var lost_could_be := 0.0
	for i in roundi(12.0 * Simulation.TICK_RATE):
		var before: float = sim.snapshot()["players"][0]["health"]
		sim.step()
		var b := _boss(sim)
		if telegraph.is_empty() and not (b.get("telegraph", {}) as Dictionary).is_empty():
			telegraph = b["telegraph"]
		hit = hit or _events(sim, "charge_hit").size() > 0
		if hit:
			lost = before - sim.snapshot()["players"][0]["health"]
			lost_could_be = minf(BOSS["charge"]["damage"], before)
			break
	check(not telegraph.is_empty(), "the charge is marked on the ground first")
	check_eq(telegraph.get("type"), "line", "as a line")
	check(hit, "then it charges into a player who stood in its path")
	check(lost >= lost_could_be - 0.01 and lost > 0.0, "and hurts them (%s)" % lost)


func test_beating_the_warden_wins_the_level() -> void:
	var sim := Simulation.new([{"id": 1, "role": "damager"}], _arena([{"area": "Arena", "at": Vector2(300, 0), "enemies": {"warden": 1}}]))
	var id: int = _boss(sim)["id"]
	sim.damage_enemy(id, 1e9)
	_run(sim, 0.2)
	sim.damage_enemy(id, 1e9)
	for i in 30:
		for e: Dictionary in sim.snapshot()["enemies"]:
			sim.damage_enemy(e["id"], 1e9)
		sim.step()
	check_eq(sim.snapshot()["level"]["outcome"], "won", "won once it and its adds are beaten")
