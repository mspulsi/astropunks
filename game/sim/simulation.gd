class_name Simulation
extends RefCounted
## The Host's authoritative game simulation (spec: "Game simulation module").
## Headless: no Nodes, no rendering, no network. It is driven only by player
## input messages and read only through snapshots, so the Level scene and the
## ENet layer can both sit on top of it unchanged. Test seam 1.
##
##   var sim := Simulation.new([{"id": 1, "role": "damager"}])
##   sim.spawn_enemy("grunt", Vector2(300, 0))
##   sim.set_input(1, {"move": Vector2.RIGHT, "aim": Vector2.UP, "attack": true})
##   sim.step()
##   var snap := sim.snapshot()
##
## Input message (every key optional; latest value is kept until replaced):
##   move: Vector2     left stick, clamped to length 1
##   aim: Vector2      right stick; sets facing when past the dead zone
##   attack: bool      held: fire the Role's basic attack along the facing
##   ability: bool     one press fires the Role's ability once, if ready
##
## Snapshot (plain Variants, safe to send over the network):
##   tick: int
##   players: [{id, role, position, facing, health, max_health, downed, ability_cooldown,
##              buffed (standing in a heal zone), bleed_left (seconds, 0 unless
##              Downed), revive_progress (0..1), out (bled out: Downed for good)}]
##   enemies: [{id, kind, position, health, max_health, stunned,
##              armor: "none" | "intact" | "broken", armor_back_in (seconds, 0 unless broken)}]
##   zones:   [{id, player, position, radius, time_left}]   heal zones on the ground
##   level:   {phase: "fight" | "breather" | "done", wave, waves, breather_left,
##             outcome: "" | "won" | "failed", time}
##   events:  things that happened during the latest step:
##            {type: "shot", player, from, to, width, hit (enemy id or -1)}
##            {type: "blast", player, position, radius}
##            {type: "stun_shot", player, from, direction, range, angle (degrees), hits: [enemy ids]}
##            {type: "heal_zone", player, position, radius, duration}
##            {type: "killed", enemy, position}
##            {type: "downed", player}
##            {type: "revived", player}
##            {type: "bled_out", player}
##            {type: "wave", wave}
##
## Level definition (optional, see Tuning.LEVELS): waves, grunts_per_extra_player,
## breather, spawn_distance, arena. Without one, nothing spawns on its own.
## A Downed player is revived by a standing teammate staying close for
## Tuning.REVIVE.time, or is out for good once the bleed-out time runs out. In
## a 2-player Party a Downed (not out) player also gets up when a Fight ends.
## The Level fails when every player is Downed and is won when the last wave
## is cleared. The outcome is reported; stepping further changes nothing about it.

const Tuning := preload("res://sim/tuning.gd")

const TICK_RATE := 30
const DT := 1.0 / TICK_RATE
const _EPSILON := 0.000001

var _tick := 0
var _players: Array[PlayerState] = []
var _enemies: Array[EnemyState] = []
var _next_enemy_id := 1
var _zones: Array[Dictionary] = []  # {id, player, position, radius, time_left}
var _next_zone_id := 1
var _events: Array[Dictionary] = []
var _level := {}
var _wave := 0
var _phase := "fight"
var _breather_left := 0.0
var _outcome := ""
var _rng := RandomNumberGenerator.new()


## party: one entry per player, {id: int, role: String, position: Vector2 (optional),
## health: float (optional, defaults to the Role's max; 0 starts Downed)}.
## Roles are the keys of Tuning.ROLES. level: a Level definition (see above).
func _init(party: Array, level := {}) -> void:
	assert(party.size() >= 1 and party.size() <= Tuning.MAX_PARTY, "Party must have 1-%d players" % Tuning.MAX_PARTY)
	for entry: Dictionary in party:
		var role: String = entry.get("role", "damager")
		assert(Tuning.ROLES.has(role), "Unknown role: %s" % role)
		var p := PlayerState.new(entry["id"], role, entry.get("position", Vector2.ZERO))
		p.health = clampf(entry.get("health", p.max_health), 0.0, p.max_health)
		if p.is_downed():
			_down(p)
		_players.append(p)
	_level = level
	_rng.seed = level.get("seed", 1)


## Adds an enemy (a Host-side command, used by Level scripting and tests).
## Returns its id. Kinds are the keys of Tuning.ENEMIES.
func spawn_enemy(kind: String, position: Vector2) -> int:
	assert(Tuning.ENEMIES.has(kind), "Unknown enemy kind: %s" % kind)
	var e := EnemyState.new(_next_enemy_id, kind, position)
	_next_enemy_id += 1
	_enemies.append(e)
	return e.id


## Applies a player's input message on the next step. Unknown players and
## wrongly typed fields are ignored, since messages may come off the network.
func set_input(player_id: int, input: Dictionary) -> void:
	var p := _find_player(player_id)
	if p == null:
		return
	var move: Variant = input.get("move")
	if move is Vector2:
		p.move = (move as Vector2).limit_length(1.0)
	var aim: Variant = input.get("aim")
	if aim is Vector2:
		p.aim = aim
	if input.get("attack") is bool:
		p.attacking = input["attack"]
	if input.get("ability") is bool and input["ability"]:
		p.ability_pressed = true


## Advances the simulation by one fixed tick (DT seconds).
func step() -> void:
	_tick += 1
	_events.clear()
	if _tick == 1:
		_start_next_wave()
	_update_zones()
	for p in _players:
		_update_player(p)
	_update_revives()
	for i in range(_enemies.size() - 1, -1, -1):
		var dead := _enemies[i]
		if dead.health <= 0.0:
			_events.append({"type": "killed", "enemy": dead.id, "position": dead.position})
			_enemies.remove_at(i)
	for e in _enemies:
		_update_enemy(e)
	_update_level()


func snapshot() -> Dictionary:
	var players := []
	for p in _players:
		players.append({
			"id": p.id, "role": p.role, "position": p.position, "facing": p.facing,
			"health": p.health, "max_health": p.max_health, "downed": p.is_downed(),
			"ability_cooldown": p.cooldown, "buffed": p.buffed, "bleed_left": p.bleed_left,
			"revive_progress": p.revive_progress / Tuning.REVIVE["time"], "out": p.out,
		})
	var enemies := []
	for e in _enemies:
		enemies.append({
			"id": e.id, "kind": e.kind, "position": e.position,
			"health": e.health, "max_health": e.max_health, "stunned": e.stun_left > 0.0,
			"armor": e.armor_state(), "armor_back_in": e.armor_broken_left,
		})
	var level := {
		"phase": _phase, "wave": _wave, "waves": _waves().size(),
		"breather_left": _breather_left, "outcome": _outcome, "time": _tick * DT,
	}
	return {"tick": _tick, "players": players, "enemies": enemies, "zones": _zones.duplicate(true),
		"level": level, "events": _events.duplicate(true)}


# --- rules -------------------------------------------------------------------

func _update_player(p: PlayerState) -> void:
	p.cooldown = _tick_down(p.cooldown)
	p.attack_cooldown = _tick_down(p.attack_cooldown)
	var pressed := p.ability_pressed
	p.ability_pressed = false
	if p.is_downed():
		return
	p.position = _clamp_to_arena(p.position + p.move * p.speed * DT, Tuning.PLAYER_RADIUS)
	if p.aim.length() > Tuning.AIM_DEADZONE:
		p.facing = p.aim.normalized()
	elif p.move.length() > Tuning.AIM_DEADZONE:
		p.facing = p.move.normalized()
	if p.attacking and p.attack_cooldown == 0.0:
		_shoot(p)
	if pressed and p.cooldown == 0.0:
		match p.ability:
			"blast":
				_blast(p)
			"stun_shot":
				_stun_shot(p)
			"heal_zone":
				_heal_zone(p)


## Basic attack: a hitscan shot along the facing that hits the first enemy
## within range whose body comes within half the shot's width of the line. Passes through players (no friendly fire).
func _shoot(p: PlayerState) -> void:
	var a: Dictionary = p.attack
	var half_width: float = a.get("width", 0.0) / 2.0
	p.attack_cooldown = a["interval"]
	var hit: EnemyState = null
	var hit_along: float = a["range"]
	for e in _enemies:
		var along := (e.position - p.position).dot(p.facing)
		if along < 0.0 or along > hit_along + e.radius:
			continue
		if absf((e.position - p.position).cross(p.facing)) <= e.radius + half_width:
			hit = e
			hit_along = maxf(along - e.radius, 0.0)
	if hit != null:
		hit.hurt(_damage(p, a["damage"]))
	_events.append({
		"type": "shot", "player": p.id, "from": p.position,
		"to": p.position + p.facing * hit_along, "width": half_width * 2.0, "hit": hit.id if hit != null else -1,
	})


## Damager ability: auto-aimed at the nearest enemy in range, damages every
## enemy within the radius. Enemies only, so there is no friendly fire.
## With nothing in range it does not fire and the cooldown is not spent.
func _blast(p: PlayerState) -> void:
	var a: Dictionary = Tuning.ABILITIES["blast"]
	var target := _nearest_enemy(p.position, a["range"])
	if target == null:
		return
	p.cooldown = a["cooldown"]
	var center := target.position
	for e in _enemies:
		if e.position.distance_to(center) <= a["radius"] + e.radius:
			e.hurt(_damage(p, a["damage"]))
	_events.append({"type": "blast", "player": p.id, "position": center, "radius": a["radius"]})


## Support/Tank ability: auto-aimed at the nearest enemy in range, a short
## wide spread (a cone) that damages and stuns every enemy inside it, and
## breaks the armor of every armored enemy it hits.
## With nothing in range it does not fire and the cooldown is not spent.
func _stun_shot(p: PlayerState) -> void:
	var a: Dictionary = Tuning.ABILITIES["stun_shot"]
	var target := _nearest_enemy(p.position, a["range"])
	if target == null:
		return
	p.cooldown = a["cooldown"]
	var dir := p.position.direction_to(target.position)
	if dir == Vector2.ZERO:
		dir = p.facing
	var half := deg_to_rad(a["angle"]) / 2.0
	var hits := []
	for e in _enemies:
		var to := e.position - p.position
		var dist := to.length()
		if dist > a["range"] + e.radius:
			continue
		# Inside the cone, counting the enemy's body; touching enemies always count.
		var slack := asin(minf(e.radius / dist, 1.0)) if dist > 0.0 else PI
		if dist <= e.radius + Tuning.PLAYER_RADIUS or absf(dir.angle_to(to)) <= half + slack:
			e.break_armor()  # first, so the stun shot itself lands in full
			e.hurt(_damage(p, a["damage"]))
			e.stun_left = maxf(e.stun_left, a["stun"])
			hits.append(e.id)
	_events.append({
		"type": "stun_shot", "player": p.id, "from": p.position, "direction": dir,
		"range": a["range"], "angle": a["angle"], "hits": hits,
	})


# --- Downed and revive --------------------------------------------------------

func _down(p: PlayerState) -> void:
	p.health = 0.0
	p.move = Vector2.ZERO
	p.attacking = false
	p.bleed_left = Tuning.REVIVE["bleed_out"]
	p.revive_progress = 0.0


## Each Downed player is either being revived (a standing teammate within
## range: progress builds, the bleed-out timer pauses) or bleeding out
## (progress resets, the timer runs). One reviver is enough; more do not speed it up.
func _update_revives() -> void:
	var r: Dictionary = Tuning.REVIVE
	for p in _players:
		if not p.is_downed() or p.out:
			continue
		var helped := _players.any(func(q: PlayerState) -> bool:
			return q != p and not q.is_downed() and q.position.distance_to(p.position) <= r["range"])
		if helped:
			p.revive_progress += DT
			if p.revive_progress >= r["time"] - _EPSILON:
				_revive(p)
		else:
			p.revive_progress = 0.0
			p.bleed_left = _tick_down(p.bleed_left)
			if p.bleed_left == 0.0:
				p.out = true
				_events.append({"type": "bled_out", "player": p.id})


func _revive(p: PlayerState) -> void:
	p.health = p.max_health * Tuning.REVIVE["health_fraction"]
	p.bleed_left = 0.0
	p.revive_progress = 0.0
	_events.append({"type": "revived", "player": p.id})


## In a 2-player Party a Downed partner gets up when a Fight ends (spec story 59).
func _end_fight() -> void:
	if _players.size() != 2:
		return
	for p in _players:
		if p.is_downed() and not p.out:
			_revive(p)


## Healer/Enhancer ability: a zone on the ground at the Healer's feet. Needs
## no target, so it always fires when ready. It takes effect from the next step.
func _heal_zone(p: PlayerState) -> void:
	var a: Dictionary = Tuning.ABILITIES["heal_zone"]
	p.cooldown = a["cooldown"]
	_zones.append({"id": _next_zone_id, "player": p.id, "position": p.position,
		"radius": a["radius"], "time_left": a["duration"]})
	_next_zone_id += 1
	_events.append({"type": "heal_zone", "player": p.id, "position": p.position,
		"radius": a["radius"], "duration": a["duration"]})


## Ages heal zones, then heals and buffs every standing player inside one.
## Downed players are left alone: getting them up is a revive's job.
func _update_zones() -> void:
	for z in _zones:
		z["time_left"] = _tick_down(z["time_left"])
	_zones = _zones.filter(func(z: Dictionary) -> bool: return z["time_left"] > 0.0)
	var heal: float = Tuning.ABILITIES["heal_zone"]["heal_per_second"] * DT
	for p in _players:
		p.buffed = not p.is_downed() and _zones.any(func(z: Dictionary) -> bool:
			return p.position.distance_to(z["position"]) <= z["radius"])
		if p.buffed:
			p.health = minf(p.health + heal, p.max_health)


## Damage a player deals, after the heal zone's boost.
func _damage(p: PlayerState, base: float) -> float:
	return base * Tuning.ABILITIES["heal_zone"]["damage_multiplier"] if p.buffed else base


## Enemy behavior (grunts and armored alike): walk toward the nearest living
## player, stop at contact, and hit on contact once per attack interval.
## Broken armor comes back when its timer runs out, stunned or not.
func _update_enemy(e: EnemyState) -> void:
	e.attack_cooldown = _tick_down(e.attack_cooldown)
	e.armor_broken_left = _tick_down(e.armor_broken_left)
	if e.stun_left > 0.0:
		e.stun_left = _tick_down(e.stun_left)
		return
	var target := _nearest_living_player(e.position)
	if target == null:
		return
	var reach := e.radius + Tuning.PLAYER_RADIUS
	var to_target := target.position - e.position
	var gap := to_target.length() - reach
	if gap > 0.0:
		e.position = _clamp_to_arena(e.position + to_target.normalized() * minf(e.speed * DT, gap), e.radius)
	if e.position.distance_to(target.position) <= reach + 0.01 and e.attack_cooldown == 0.0:
		e.attack_cooldown = e.attack_interval
		target.health = maxf(target.health - e.contact_damage, 0.0)
		if target.is_downed():
			_down(target)
			_events.append({"type": "downed", "player": target.id})


# --- Level: waves, Breathers, outcome -----------------------------------------

func _waves() -> Array:
	return _level.get("waves", [])


func _update_level() -> void:
	if _outcome != "":
		return
	if _players.all(func(p: PlayerState) -> bool: return p.is_downed()):
		_finish("failed")
		return
	if _waves().is_empty():
		return
	if _phase == "fight" and _enemies.is_empty():
		_end_fight()
		if _wave >= _waves().size():
			_finish("won")
		else:
			_phase = "breather"
			_breather_left = _level.get("breather", 0.0)
	elif _phase == "breather":
		_breather_left = _tick_down(_breather_left)
		if _breather_left == 0.0:
			_start_next_wave()


func _start_next_wave() -> void:
	if _wave >= _waves().size():
		return
	_wave += 1
	_phase = "fight"
	_breather_left = 0.0
	var wave: Dictionary = _waves()[_wave - 1]
	var extra := _players.size() - 1
	var grunts: int = wave.get("grunts", 0) + _level.get("grunts_per_extra_player", 0) * extra
	var armored: int = wave.get("armored", 0)
	if armored > 0:
		armored += floori(_level.get("armored_per_extra_player", 0.0) * extra)
	var count := grunts + armored
	# Armored enemies are spread evenly around the ring among the grunts.
	var kinds := []
	kinds.resize(count)
	kinds.fill("grunt")
	for k in armored:
		kinds[floori((k + 0.5) * count / armored)] = "armored"
	var center := Vector2.ZERO
	for p in _players:
		center += p.position
	center /= _players.size()
	var distance: float = _level.get("spawn_distance", 500.0)
	var start := _rng.randf() * TAU
	for i in count:
		var angle := start + TAU * i / count + _rng.randf_range(-0.2, 0.2)
		spawn_enemy(kinds[i], _clamp_to_arena(center + Vector2.from_angle(angle) * distance, Tuning.ENEMIES[kinds[i]]["radius"]))
	_events.append({"type": "wave", "wave": _wave})


func _finish(outcome: String) -> void:
	_outcome = outcome
	_phase = "done"
	_breather_left = 0.0


func _clamp_to_arena(pos: Vector2, radius: float) -> Vector2:
	if not _level.has("arena"):
		return pos
	var half: Vector2 = _level["arena"] / 2.0 - Vector2(radius, radius)
	return pos.clamp(-half, half)


# --- queries -----------------------------------------------------------------

func _find_player(id: int) -> PlayerState:
	for p in _players:
		if p.id == id:
			return p
	return null


func _nearest_living_player(from: Vector2) -> PlayerState:
	var best: PlayerState = null
	for p in _players:
		if not p.is_downed() and (best == null or from.distance_squared_to(p.position) < from.distance_squared_to(best.position)):
			best = p
	return best


func _nearest_enemy(from: Vector2, max_range: float) -> EnemyState:
	var best: EnemyState = null
	for e in _enemies:
		if from.distance_to(e.position) <= max_range and (best == null or from.distance_squared_to(e.position) < from.distance_squared_to(best.position)):
			best = e
	return best


static func _tick_down(t: float) -> float:
	t -= DT
	return 0.0 if t < _EPSILON else t


# --- state -------------------------------------------------------------------

class PlayerState:
	var id: int
	var role: String
	var position: Vector2
	var facing := Vector2.RIGHT
	var health: float
	var max_health: float
	var speed: float
	var ability: String
	var cooldown := 0.0
	var attack: Dictionary
	var attack_cooldown := 0.0
	var attacking := false
	var move := Vector2.ZERO
	var aim := Vector2.ZERO
	var ability_pressed := false
	var buffed := false
	var bleed_left := 0.0  # while Downed: time left to be revived
	var revive_progress := 0.0  # seconds a teammate has spent reviving
	var out := false  # bled out: Downed for the rest of the Level

	func _init(p_id: int, p_role: String, p_position: Vector2) -> void:
		var stats: Dictionary = Tuning.ROLES[p_role]
		id = p_id
		role = p_role
		position = p_position
		max_health = stats["max_health"]
		health = max_health
		speed = stats["speed"]
		ability = stats["ability"]
		attack = stats["attack"]

	func is_downed() -> bool:
		return health <= 0.0


class EnemyState:
	var id: int
	var kind: String
	var position: Vector2
	var health: float
	var max_health: float
	var speed: float
	var radius: float
	var contact_damage: float
	var attack_interval: float
	var attack_cooldown := 0.0
	var stun_left := 0.0
	var armor: Dictionary  # {damage_taken, break}, empty for no armor
	var armor_broken_left := 0.0

	func _init(p_id: int, p_kind: String, p_position: Vector2) -> void:
		var stats: Dictionary = Tuning.ENEMIES[p_kind]
		id = p_id
		kind = p_kind
		position = p_position
		max_health = stats["max_health"]
		health = max_health
		speed = stats["speed"]
		radius = stats["radius"]
		contact_damage = stats["contact_damage"]
		attack_interval = stats["attack_interval"]
		armor = stats.get("armor", {})

	## Takes damage, cut down by intact armor.
	func hurt(amount: float) -> void:
		if armor_state() == "intact":
			amount *= armor["damage_taken"]
		health = maxf(health - amount, 0.0)

	func break_armor() -> void:
		if not armor.is_empty():
			armor_broken_left = armor["break"]

	func armor_state() -> String:
		if armor.is_empty():
			return "none"
		return "broken" if armor_broken_left > 0.0 else "intact"
