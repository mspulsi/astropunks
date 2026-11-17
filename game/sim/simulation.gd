class_name Simulation
extends RefCounted
## The Host's authoritative game simulation (spec: "Game simulation module").
## Headless: no Nodes, no rendering, no network. It is driven only by player
## input messages and read only through snapshots, so the Level scene and the
## ENet layer can both sit on top of it unchanged. Test seam 1.
##
##   var sim := Simulation.new([{"id": 1, "role": "damager"}])
##   sim.spawn_enemy("grunt", Vector2(300, 0))
##   sim.set_input(1, {"move": Vector2.RIGHT, "aim": Vector2.UP, "ability": true})
##   sim.step()
##   var snap := sim.snapshot()
##
## Input message (every key optional; latest value is kept until replaced):
##   move: Vector2     left stick, clamped to length 1
##   aim: Vector2      right stick; sets facing when past the dead zone
##   ability: bool     one press fires the Role's ability once, if ready
##
## Snapshot (plain Variants, safe to send over the network):
##   tick: int
##   players: [{id, role, position, facing, health, max_health, downed, ability_cooldown}]
##   enemies: [{id, kind, position, health, max_health}]
##   events:  things that happened during the latest step, e.g.
##            {type: "blast", player, position, radius}, {type: "downed", player}

const Tuning := preload("res://sim/tuning.gd")

const TICK_RATE := 30
const DT := 1.0 / TICK_RATE
const _EPSILON := 0.000001

var _tick := 0
var _players: Array[PlayerState] = []
var _enemies: Array[EnemyState] = []
var _next_enemy_id := 1
var _events: Array[Dictionary] = []


## party: one entry per player, {id: int, role: String, position: Vector2 (optional)}.
## Roles are the keys of Tuning.ROLES.
func _init(party: Array) -> void:
	assert(party.size() >= 1 and party.size() <= Tuning.MAX_PARTY, "Party must have 1-%d players" % Tuning.MAX_PARTY)
	for entry: Dictionary in party:
		var role: String = entry.get("role", "damager")
		assert(Tuning.ROLES.has(role), "Unknown role: %s" % role)
		_players.append(PlayerState.new(entry["id"], role, entry.get("position", Vector2.ZERO)))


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
	if input.get("ability") is bool and input["ability"]:
		p.ability_pressed = true


## Advances the simulation by one fixed tick (DT seconds).
func step() -> void:
	_tick += 1
	_events.clear()
	for p in _players:
		_update_player(p)
	for i in range(_enemies.size() - 1, -1, -1):
		if _enemies[i].health <= 0.0:
			_enemies.remove_at(i)
	for e in _enemies:
		_update_enemy(e)


func snapshot() -> Dictionary:
	var players := []
	for p in _players:
		players.append({
			"id": p.id, "role": p.role, "position": p.position, "facing": p.facing,
			"health": p.health, "max_health": p.max_health, "downed": p.is_downed(),
			"ability_cooldown": p.cooldown,
		})
	var enemies := []
	for e in _enemies:
		enemies.append({
			"id": e.id, "kind": e.kind, "position": e.position,
			"health": e.health, "max_health": e.max_health,
		})
	return {"tick": _tick, "players": players, "enemies": enemies, "events": _events.duplicate(true)}


# --- rules -------------------------------------------------------------------

func _update_player(p: PlayerState) -> void:
	p.cooldown = _tick_down(p.cooldown)
	var pressed := p.ability_pressed
	p.ability_pressed = false
	if p.is_downed():
		return
	p.position += p.move * p.speed * DT
	if p.aim.length() > Tuning.AIM_DEADZONE:
		p.facing = p.aim.normalized()
	elif p.move.length() > Tuning.AIM_DEADZONE:
		p.facing = p.move.normalized()
	if pressed and p.cooldown == 0.0:
		match p.ability:
			"blast":
				_blast(p)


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
			e.health = maxf(e.health - a["damage"], 0.0)
	_events.append({"type": "blast", "player": p.id, "position": center, "radius": a["radius"]})


## Grunt behavior: walk toward the nearest living player, stop at contact,
## and hit on contact once per attack interval.
func _update_enemy(e: EnemyState) -> void:
	e.attack_cooldown = _tick_down(e.attack_cooldown)
	var target := _nearest_living_player(e.position)
	if target == null:
		return
	var reach := e.radius + Tuning.PLAYER_RADIUS
	var to_target := target.position - e.position
	var gap := to_target.length() - reach
	if gap > 0.0:
		e.position += to_target.normalized() * minf(e.speed * DT, gap)
	if e.position.distance_to(target.position) <= reach + 0.01 and e.attack_cooldown == 0.0:
		e.attack_cooldown = e.attack_interval
		target.health = maxf(target.health - e.contact_damage, 0.0)
		if target.is_downed():
			target.move = Vector2.ZERO
			_events.append({"type": "downed", "player": target.id})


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
	var move := Vector2.ZERO
	var aim := Vector2.ZERO
	var ability_pressed := false

	func _init(p_id: int, p_role: String, p_position: Vector2) -> void:
		var stats: Dictionary = Tuning.ROLES[p_role]
		id = p_id
		role = p_role
		position = p_position
		max_health = stats["max_health"]
		health = max_health
		speed = stats["speed"]
		ability = stats["ability"]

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
