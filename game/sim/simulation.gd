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
##   ability_aim: Vector2  with a press: where the ability stick pointed (length
##                     up to 1 = full reach). Zero or missing auto-aims as before.
##                     An aimed ability fires even with no enemy around.
##
## Snapshot (plain Variants, safe to send over the network):
##   tick: int
##   players: [{id, role, position, facing, area (name of the map Area, or ""),
##              health, max_health, downed, ability_cooldown,
##              buffed (standing in a heal zone), bleed_left (seconds, 0 unless
##              Downed), revive_progress (0..1), out (bled out: Downed for good)}]
##   projectiles: [{id, kind: "glob" | "lob", position, to (lob: landing spot),
##                  progress (lob: 0..1 of its flight), splash (lob)}]
##   enemies: [{id, kind, position, health, max_health, stunned, winding (about to fire),
##              armor: "none" | "intact" | "broken", armor_back_in (seconds, 0 unless broken)}]
##   zones:   [{id, player, position, radius, time_left}]   heal zones on the ground
##   level:   {phase: "fight" | "breather" | "done", wave, waves, breather_left,
##             outcome: "" | "won" | "failed", time}
##   events:  things that happened during the latest step:
##            {type: "shot", player, from, to, width, hit (enemy id or -1)}
##            {type: "slash", player, from, direction, range, width_near, width_far,
##             shown (how far it flies before rock, for drawing), hits: [enemy ids]}
##            {type: "blast", player, position, radius}
##            {type: "stun_shot", player, from, direction, range, angle (degrees), hits: [enemy ids]}
##            {type: "heal_zone", player, position, radius, duration}
##            {type: "enemy_fire", enemy, kind, from, to}
##            {type: "player_hit", player, position}
##            {type: "splash", position, radius}
##            {type: "fizzle", position}          a glob ended without hitting anyone
##            {type: "killed", enemy, position}
##            {type: "downed", player}
##            {type: "revived", player}
##            {type: "bled_out", player}
##            {type: "wave", wave}
##
## Level definition (optional, see Tuning.LEVELS): waves, grunts_per_extra_player,
## breather, spawn_distance, arena, map. Without one, nothing spawns on its own.
## A map (a path to a map file, or the map Dictionary itself; format in
## res://data/maps/outpost.gd) is made of shaped Areas: the ground anyone can
## stand on is all of them joined together, and its edge works like a Solid
## Barrier. Inside, Solid and Gap Barriers block movement, Solid also blocks
## shots and abilities, Cover blocks neither. Players then start at the map's
## start spot, and waves come from its spawn points.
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
var _projectiles: Array[Dictionary] = []
var _next_projectile_id := 1
var _zones: Array[Dictionary] = []  # {id, player, position, radius, time_left}
var _next_zone_id := 1
var _events: Array[Dictionary] = []
var _level := {}
var _wave := 0
var _phase := "fight"
var _breather_left := 0.0
var _outcome := ""
var _rng := RandomNumberGenerator.new()
var _map := {}
var _ground: Array[PackedVector2Array] = []  # outlines of the joined Areas: stay inside
var _blockers: Array[PackedVector2Array] = []  # Solid, Gap and holes in the ground: stay outside
var _blocker_boxes: Array[Rect2] = []
var _solids: Array[PackedVector2Array] = []  # no shooting or blasting through: Solid and every ground edge
var _solid_boxes: Array[Rect2] = []
var _areas: Array[Dictionary] = []  # {name, polygon}


## party: one entry per player, {id: int, role: String, position: Vector2 (optional),
## health: float (optional, defaults to the Role's max; 0 starts Downed)}.
## Roles are the keys of Tuning.ROLES. level: a Level definition (see above).
func _init(party: Array, level := {}) -> void:
	assert(party.size() >= 1 and party.size() <= Tuning.MAX_PARTY, "Party must have 1-%d players" % Tuning.MAX_PARTY)
	_load_map(map_of(level))
	var start: Vector2 = _map.get("start", Vector2.ZERO)
	for i in party.size():
		var entry: Dictionary = party[i]
		var role: String = entry.get("role", "damager")
		assert(Tuning.ROLES.has(role), "Unknown role: %s" % role)
		# Without a given position, the Party stands side by side at the start spot.
		var at: Vector2 = entry.get("position", start + Vector2((i - (party.size() - 1) / 2.0) * 36.0, 0) if not _map.is_empty() else Vector2.ZERO)
		var p := PlayerState.new(entry["id"], role, at)
		p.health = clampf(entry.get("health", p.max_health), 0.0, p.max_health)
		if p.is_downed():
			_down(p)
		_players.append(p)
	_level = level
	_rng.seed = level.get("seed", 1)


## The map a Level definition uses ({} for none): its "map" is a path to a
## map file (whose MAP constant is the map) or the map Dictionary itself.
static func map_of(level: Dictionary) -> Dictionary:
	var m: Variant = level.get("map", {})
	if m is String:
		return load(m).MAP
	return m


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
		var aim_at: Variant = input.get("ability_aim")
		p.ability_aim = (aim_at as Vector2).limit_length(1.0) if aim_at is Vector2 else Vector2.ZERO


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
	_update_projectiles()
	_update_level()


func snapshot() -> Dictionary:
	var players := []
	for p in _players:
		players.append({
			"id": p.id, "role": p.role, "position": p.position, "facing": p.facing, "area": _area_at(p.position),
			"health": p.health, "max_health": p.max_health, "downed": p.is_downed(),
			"ability_cooldown": p.cooldown, "buffed": p.buffed, "bleed_left": p.bleed_left,
			"revive_progress": p.revive_progress / Tuning.REVIVE["time"], "out": p.out,
		})
	var enemies := []
	for e in _enemies:
		enemies.append({
			"id": e.id, "kind": e.kind, "position": e.position,
			"health": e.health, "max_health": e.max_health, "stunned": e.stun_left > 0.0,
			"armor": e.armor_state(), "armor_back_in": e.armor_broken_left, "winding": e.windup_left > 0.0,
		})
	var projectiles := []
	for q in _projectiles:
		var shown := {"id": q["id"], "kind": q["kind"], "position": q["position"]}
		if q["kind"] == "lob":
			shown.merge({"to": q["to"], "progress": 1.0 - q["time_left"] / q["flight"], "splash": q["splash"]})
		projectiles.append(shown)
	var level := {
		"phase": _phase, "wave": _wave, "waves": _waves().size(),
		"breather_left": _breather_left, "outcome": _outcome, "time": _tick * DT,
	}
	return {"tick": _tick, "players": players, "enemies": enemies, "projectiles": projectiles, "zones": _zones.duplicate(true),
		"level": level, "events": _events.duplicate(true)}


# --- rules -------------------------------------------------------------------

func _update_player(p: PlayerState) -> void:
	p.cooldown = _tick_down(p.cooldown)
	p.attack_cooldown = _tick_down(p.attack_cooldown)
	var pressed := p.ability_pressed
	p.ability_pressed = false
	if p.is_downed():
		return
	p.position = _move_body(p.position + p.move * p.speed * DT, Tuning.PLAYER_RADIUS)
	if p.aim.length() > Tuning.AIM_DEADZONE:
		p.facing = p.aim.normalized()
	elif p.move.length() > Tuning.AIM_DEADZONE:
		p.facing = p.move.normalized()
	if p.attacking and p.attack_cooldown == 0.0:
		if p.attack.get("kind", "shot") == "slash":
			_slash(p)
		else:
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
## A Solid Barrier stops it.
func _shoot(p: PlayerState) -> void:
	var a: Dictionary = p.attack
	var half_width: float = a.get("width", 0.0) / 2.0
	p.attack_cooldown = a["interval"]
	var hit: EnemyState = null
	var hit_along: float = minf(a["range"], _solid_distance(p.position, p.position + p.facing * a["range"]))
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


## Support/Tank basic attack: a wave flung out by a sword swing along the
## facing, a cone widening from width_near to width_far, cutting every enemy
## whose body it passes over out to its range (not through Solid Barriers),
## hardest close in. It is thrown whether or not anything is there.
func _slash(p: PlayerState) -> void:
	var a: Dictionary = p.attack
	p.attack_cooldown = a["interval"]
	var hits := []
	for e in _enemies:
		var to := e.position - p.position
		var along := to.dot(p.facing)
		if along < -e.radius or along > a["range"] + e.radius:
			continue
		var k := clampf(along / a["range"], 0.0, 1.0)
		var width: float = lerpf(a["width_near"], a["width_far"], k)
		if absf(to.cross(p.facing)) <= width / 2.0 + e.radius and _clear_line(p.position, e.position):
			e.hurt(_damage(p, lerpf(a["damage"], a["damage_far"], k)))
			hits.append(e.id)
	_events.append({"type": "slash", "player": p.id, "from": p.position, "direction": p.facing,
		"range": a["range"], "width_near": a["width_near"], "width_far": a["width_far"], "hits": hits,
		"shown": minf(a["range"], _solid_distance(p.position, p.position + p.facing * a["range"]))})


## Enemies in an arc (angle in degrees) around dir, out to reach, counting
## their bodies, with no Solid Barrier in between. Touching enemies always count.
func _in_arc(from: Vector2, dir: Vector2, reach: float, angle: float) -> Array[EnemyState]:
	var half := deg_to_rad(angle) / 2.0
	var out: Array[EnemyState] = []
	for e in _enemies:
		var to := e.position - from
		var dist := to.length()
		if dist > reach + e.radius:
			continue
		var slack := asin(minf(e.radius / dist, 1.0)) if dist > 0.0 else PI
		var inside := dist <= e.radius + Tuning.PLAYER_RADIUS or absf(dir.angle_to(to)) <= half + slack
		if inside and _clear_line(from, e.position):
			out.append(e)
	return out


## Damager ability: auto-aimed at the nearest enemy in range and in sight,
## damages every enemy within the radius that is not behind a Solid Barrier
## from the blast. Enemies only, so there is no friendly fire.
## With nothing in range it does not fire and the cooldown is not spent.
func _blast(p: PlayerState) -> void:
	var a: Dictionary = Tuning.ABILITIES["blast"]
	var center: Vector2
	if p.ability_aim != Vector2.ZERO:
		center = _aimed_spot(p, a["range"])
	else:
		var target := _nearest_enemy(p.position, a["range"])
		if target == null:
			return
		center = target.position
	p.cooldown = a["cooldown"]
	for e in _enemies:
		if e.position.distance_to(center) <= a["radius"] + e.radius and _clear_line(center, e.position):
			e.hurt(_damage(p, a["damage"]))
	_events.append({"type": "blast", "player": p.id, "position": center, "radius": a["radius"]})


## Support/Tank ability: auto-aimed at the nearest enemy in range, a short
## wide spread (a cone) that damages and stuns every enemy inside it, and
## breaks the armor of every armored enemy it hits. Solid Barriers shelter enemies behind them.
## With nothing in range it does not fire and the cooldown is not spent.
func _stun_shot(p: PlayerState) -> void:
	var a: Dictionary = Tuning.ABILITIES["stun_shot"]
	var dir: Vector2
	if p.ability_aim != Vector2.ZERO:
		dir = p.ability_aim.normalized()
	else:
		var target := _nearest_enemy(p.position, a["range"])
		if target == null:
			return
		dir = p.position.direction_to(target.position)
		if dir == Vector2.ZERO:
			dir = p.facing
	p.cooldown = a["cooldown"]
	var hits := []
	for e in _in_arc(p.position, dir, a["range"], a["angle"]):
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


## Healer/Enhancer ability: a zone on the ground at the Healer's feet, or
## thrown to the aimed spot within throw_range. Needs no target, so it always
## fires when ready. It takes effect from the next step.
func _heal_zone(p: PlayerState) -> void:
	var a: Dictionary = Tuning.ABILITIES["heal_zone"]
	p.cooldown = a["cooldown"]
	var at := _aimed_spot(p, a["throw_range"]) if p.ability_aim != Vector2.ZERO else p.position
	_zones.append({"id": _next_zone_id, "player": p.id, "position": at,
		"radius": a["radius"], "time_left": a["duration"]})
	_next_zone_id += 1
	_events.append({"type": "heal_zone", "player": p.id, "position": at,
		"radius": a["radius"], "duration": a["duration"]})


## Where an aimed ability lands: along the stick's direction, its length times
## reach out, stopping just short of rock or the map's edge.
func _aimed_spot(p: PlayerState, reach: float) -> Vector2:
	var dir := p.ability_aim.normalized()
	var dist := minf(reach * p.ability_aim.length(), _solid_distance(p.position, p.position + dir * reach) - 6.0)
	return p.position + dir * maxf(dist, 0.0)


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
## player until keep_distance, and once it is within reach with a clear line,
## wind up and fire (ticket 29). Standing still while winding up. A stun
## cancels a wind-up. Broken armor comes back when its timer runs out, stunned or not.
func _update_enemy(e: EnemyState) -> void:
	e.attack_cooldown = _tick_down(e.attack_cooldown)
	e.armor_broken_left = _tick_down(e.armor_broken_left)
	if e.stun_left > 0.0:
		e.stun_left = _tick_down(e.stun_left)
		e.windup_left = 0.0
		return
	var target := _nearest_living_player(e.position)
	if target == null:
		e.windup_left = 0.0
		return
	var a: Dictionary = e.attack
	if e.windup_left > 0.0:
		e.windup_left = _tick_down(e.windup_left)
		if e.windup_left == 0.0:
			e.attack_cooldown = a["interval"]
			if _clear_line(e.position, target.position):
				_enemy_fire(e, target)
		return
	var to_target := target.position - e.position
	var stop: float = maxf(a["keep_distance"], e.radius + Tuning.PLAYER_RADIUS)
	var gap := to_target.length() - stop
	if gap > 0.0:
		e.position = _move_body(e.position + to_target.normalized() * minf(e.speed * DT, gap), e.radius)
	if e.attack_cooldown == 0.0 and e.position.distance_to(target.position) <= a["reach"] \
			and _clear_line(e.position, target.position):
		e.windup_left = a["windup"]


func _enemy_fire(e: EnemyState, target: PlayerState) -> void:
	var a: Dictionary = e.attack
	var dir := e.position.direction_to(target.position)
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	var q := {"id": _next_projectile_id, "kind": "glob", "enemy": e.id, "damage": a["damage"]}
	_next_projectile_id += 1
	match a["kind"]:
		"spit":
			q.merge({"position": e.position + dir * e.radius, "velocity": dir * a["speed"],
				"radius": a["projectile_radius"], "range_left": a["reach"] + 40.0})
		"lob":
			var to := e.position + (target.position - e.position).limit_length(a["reach"])
			q.merge({"kind": "lob", "from": e.position, "to": to, "position": e.position,
				"flight": a["flight"], "time_left": a["flight"], "splash": a["splash"]}, true)
	_projectiles.append(q)
	_events.append({"type": "enemy_fire", "enemy": e.id, "kind": q["kind"], "from": e.position,
		"to": q.get("to", q["position"] + dir * q.get("range_left", 0.0))})


## Globs fly straight, hit the first standing player they touch, and end at
## Solid Barriers, the map's edge or the end of their reach (passing over Gap,
## Cover and Downed players). Lobs fly over everything and splash where they land.
func _update_projectiles() -> void:
	var done: Array[Dictionary] = []
	for q in _projectiles:
		if q["kind"] == "lob":
			q["time_left"] = _tick_down(q["time_left"])
			var t: float = 1.0 - q["time_left"] / q["flight"]
			q["position"] = (q["from"] as Vector2).lerp(q["to"], t)
			if q["time_left"] == 0.0:
				for p in _players:
					if not p.is_downed() and p.position.distance_to(q["to"]) <= q["splash"] + Tuning.PLAYER_RADIUS:
						_hurt_player(p, q["damage"])
				_events.append({"type": "splash", "position": q["to"], "radius": q["splash"]})
				done.append(q)
			continue
		var from: Vector2 = q["position"]
		var step: Vector2 = q["velocity"] * DT
		var travel := minf(step.length(), q["range_left"])
		var to := from + step.normalized() * travel
		# The first thing along the way ends it: a standing player, or rock.
		var wall := _solid_distance(from, to)
		var hit: PlayerState = null
		var hit_at := INF
		for p in _players:
			if p.is_downed():
				continue
			var c := Geometry2D.get_closest_point_to_segment(p.position, from, to)
			if c.distance_to(p.position) <= Tuning.PLAYER_RADIUS + q["radius"] and from.distance_to(c) < hit_at:
				hit = p
				hit_at = from.distance_to(c)
		if hit != null and hit_at <= wall:
			_hurt_player(hit, q["damage"])
			_events.append({"type": "player_hit", "player": hit.id, "position": from + step.normalized() * hit_at})
			done.append(q)
		elif wall != INF:
			_events.append({"type": "fizzle", "position": from + step.normalized() * wall})
			done.append(q)
		else:
			q["position"] = to
			q["range_left"] -= travel
			if q["range_left"] <= _EPSILON:
				_events.append({"type": "fizzle", "position": to})
				done.append(q)
	for q in done:
		_projectiles.erase(q)


func _hurt_player(p: PlayerState, amount: float) -> void:
	if p.is_downed():
		return
	p.health = maxf(p.health - amount, 0.0)
	if p.is_downed():
		_down(p)
		_events.append({"type": "downed", "player": p.id})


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
	# On a map the wave gathers at a spawn point; otherwise it rings the Party.
	var spawn_point: Variant = _pick_spawn_point(center)
	var distance: float = _level.get("spawn_distance", 500.0) if spawn_point == null else 70.0
	var origin: Vector2 = center if spawn_point == null else spawn_point
	var start := _rng.randf() * TAU
	for i in count:
		var angle := start + TAU * i / count + _rng.randf_range(-0.2, 0.2)
		spawn_enemy(kinds[i], _move_body(origin + Vector2.from_angle(angle) * distance, Tuning.ENEMIES[kinds[i]]["radius"]))
	_events.append({"type": "wave", "wave": _wave})


func _finish(outcome: String) -> void:
	_outcome = outcome
	_phase = "done"
	_breather_left = 0.0


## The nearest of the map's spawn points at least min_spawn_distance from
## the Party (or the farthest, if none is that far); null without a map.
func _pick_spawn_point(party_center: Vector2) -> Variant:
	var points: Array = _map.get("spawns", [])
	if points.is_empty():
		return null
	var min_dist: float = _level.get("min_spawn_distance", 0.0)
	var best: Variant = null
	var farthest: Vector2 = points[0]
	for q: Vector2 in points:
		var d := q.distance_to(party_center)
		if d > farthest.distance_to(party_center):
			farthest = q
		if d >= min_dist and (best == null or d < (best as Vector2).distance_to(party_center)):
			best = q
	return best if best != null else farthest


func _clamp_to_arena(pos: Vector2, radius: float) -> Vector2:
	var size: Vector2 = _map.get("size", _level.get("arena", Vector2.ZERO))
	if size == Vector2.ZERO:
		return pos
	var half: Vector2 = size / 2.0 - Vector2(radius, radius)
	return pos.clamp(-half, half)


# --- map: Barriers and Areas ------------------------------------------------------

func _load_map(map: Dictionary) -> void:
	_map = map
	var holes: Array[PackedVector2Array] = []
	for area: Dictionary in map.get("areas", []):
		var poly := PackedVector2Array(area["points"])
		_areas.append({"name": area["name"], "polygon": poly})
		var joined := join_ground(_ground, holes, poly)
		_ground = joined[0]
		holes = joined[1]
	for poly in _ground:
		_solids.append(poly)
		_solid_boxes.append(_box_of(poly))
	for poly in holes:
		_blockers.append(poly)
		_blocker_boxes.append(_box_of(poly))
		_solids.append(poly)
		_solid_boxes.append(_box_of(poly))
	for b: Dictionary in map.get("barriers", []):
		var poly := PackedVector2Array(b["points"])
		var box := _box_of(poly)
		match b["kind"]:
			"solid":
				_solids.append(poly)
				_solid_boxes.append(box)
				_blockers.append(poly)
				_blocker_boxes.append(box)
			"gap":
				_blockers.append(poly)
				_blocker_boxes.append(box)
			"cover":
				pass  # hides players from enemies from ticket 24; blocks nothing
			_:
				assert(false, "Unknown Barrier kind: %s" % b["kind"])


## Adds one Area's shape to the ground: [outlines, holes]. Areas join where
## they overlap (hand-built maps overlap them a little at each connection). A
## ring of Areas leaves a hole, which is off the map like the outside.
## Also used by the view to draw the same edge.
static func join_ground(outlines: Array[PackedVector2Array], holes: Array[PackedVector2Array], poly: PackedVector2Array) -> Array:
	var current := poly
	var kept: Array[PackedVector2Array] = []
	var new_holes: Array[PackedVector2Array] = []
	for o in outlines:
		if Geometry2D.intersect_polygons(o, current).is_empty():
			kept.append(o)
			continue
		var pieces: Array = Geometry2D.merge_polygons(o, current)
		# The outline is the piece the others lie inside; the rest are holes.
		var outer: PackedVector2Array = pieces[0]
		for piece: PackedVector2Array in pieces:
			if _box_of(piece).get_area() > _box_of(outer).get_area():
				outer = piece
		for piece: PackedVector2Array in pieces:
			if piece != outer:
				new_holes.append(piece)
		current = outer
	kept.append(current)
	# Old holes shrink where the new Area covers them.
	for h in holes:
		for piece: PackedVector2Array in Geometry2D.clip_polygons(h, poly):
			new_holes.append(piece)
	return [kept, new_holes]


static func _box_of(poly: PackedVector2Array) -> Rect2:
	var box := Rect2(poly[0], Vector2.ZERO)
	for q in poly:
		box = box.expand(q)
	return box


## Where a body of this radius ends up when it tries to stand at pos: on the
## ground (inside the joined Areas), pushed out of every Solid and Gap Barrier.
## Pushing straight off the nearest edge is what makes bodies slide along
## edges and Barriers instead of sticking.
func _move_body(pos: Vector2, radius: float) -> Vector2:
	pos = _clamp_to_arena(pos, radius)
	for pass_i in 3:
		var moved := false
		if not _ground.is_empty():
			var on_ground := false
			for poly in _ground:
				if Geometry2D.is_point_in_polygon(pos, poly):
					on_ground = true
					var c := _closest_on_outline(poly, pos)
					if pos.distance_to(c) < radius:
						pos = c + (pos - c).normalized() * radius
						moved = true
			if not on_ground:
				var nearest := Vector2.INF
				for poly in _ground:
					var c := _closest_on_outline(poly, pos)
					if pos.distance_squared_to(c) < pos.distance_squared_to(nearest):
						nearest = c
				pos = nearest + (nearest - pos).normalized() * radius
				moved = true
		for i in _blockers.size():
			if not _blocker_boxes[i].grow(radius).has_point(pos):
				continue
			var poly := _blockers[i]
			var closest := _closest_on_outline(poly, pos)
			var away := pos - closest
			var inside := Geometry2D.is_point_in_polygon(pos, poly)
			if inside:
				pos = closest - (away.normalized() if away != Vector2.ZERO else Vector2.RIGHT) * radius
				moved = true
			elif away.length() < radius:
				pos = closest + away.normalized() * radius
				moved = true
		pos = _clamp_to_arena(pos, radius)
		if not moved:
			break
	return pos


static func _closest_on_outline(poly: PackedVector2Array, pos: Vector2) -> Vector2:
	var best := poly[0]
	var best_d := INF
	for i in poly.size():
		var c := Geometry2D.get_closest_point_to_segment(pos, poly[i], poly[(i + 1) % poly.size()])
		var d := pos.distance_squared_to(c)
		if d < best_d:
			best_d = d
			best = c
	return best


## How far along from -> to the first Solid Barrier is (INF if none is in the way).
func _solid_distance(from: Vector2, to: Vector2) -> float:
	var best := INF
	var seg := Rect2(from, Vector2.ZERO).expand(to)
	for i in _solids.size():
		if not _solid_boxes[i].intersects(seg, true):
			continue
		var poly := _solids[i]
		for k in poly.size():
			var hit: Variant = Geometry2D.segment_intersects_segment(from, to, poly[k], poly[(k + 1) % poly.size()])
			if hit != null:
				best = minf(best, from.distance_to(hit))
	return best


## True when no Solid Barrier stands between the two points.
func _clear_line(a: Vector2, b: Vector2) -> bool:
	return _solid_distance(a, b) == INF


func _area_at(pos: Vector2) -> String:
	for area in _areas:
		if Geometry2D.is_point_in_polygon(pos, area["polygon"]):
			return area["name"]
	return ""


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


## The nearest enemy within range that no Solid Barrier hides (for auto-aim).
func _nearest_enemy(from: Vector2, max_range: float) -> EnemyState:
	var best: EnemyState = null
	for e in _enemies:
		if from.distance_to(e.position) <= max_range and (best == null or from.distance_squared_to(e.position) < from.distance_squared_to(best.position)) \
				and _clear_line(from, e.position):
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
	var ability_aim := Vector2.ZERO  # the stick's aim for the pending press; zero auto-aims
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
	var attack: Dictionary
	var windup_left := 0.0  # winding up a shot: fires when this reaches 0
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
		attack = stats["attack"]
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
