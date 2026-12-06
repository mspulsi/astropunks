extends RefCounted
## Gameplay numbers for the simulation. Reviewed in the Milestone 0 playtest
## (ticket 10, see .scratch/co-op-game/m0-playtest.md): speeds and damage felt
## right; the shot was too thin, so it got a width. Distances are world units
## (1 unit = 1 pixel at default zoom); times are seconds.

const MAX_PARTY := 10
const PLAYER_RADIUS := 16.0
const AIM_DEADZONE := 0.2  # aim stick magnitude below this keeps the old facing

## attack: the right-stick basic attack, different for each Role (ticket 30)
## so each is strong in its own way:
##   a shot (default): hitscan along the facing; it hits the first enemy whose
##     body comes within width / 2 of the line.
##   kind "slash": a wave flung out by a sword swing, flying out to range along
##     the facing and cutting every enemy in its path (it does not stop at the
##     first). It is a cone: width_near wide at the player, widening to
##     width_far at its reach, hitting for damage up close and falling off to
##     damage_far at its reach. Playtest: a wide arc (120 degrees) read as a
##     windshield wiper, a visible sword looked too long, and a straight 80-wide
##     wave reached too far at full strength.
## Damager: mid range, steady. Support/Tank: short reach, hits every enemy in
## front, more per hit. Healer/Enhancer: longest reach, fastest fire, least per hit.
## Roughly even damage per second in each Role's best situation. First numbers
## for the slash and the Healer's bolt, not yet playtested. Intervals act in
## whole simulation ticks (1/30 s), so keep them multiples of 1/30 (0.12 would
## really be 0.133).
const ROLES := {
	"damager": {"max_health": 100.0, "speed": 220.0, "ability": "blast",
		"attack": {"damage": 20.0, "interval": 0.25, "range": 450.0, "width": 36.0}},
	"support_tank": {"max_health": 200.0, "speed": 190.0, "ability": "stun_shot",
		"attack": {"kind": "slash", "damage": 32.0, "damage_far": 12.0, "interval": 0.4, "range": 170.0,
			"width_near": 40.0, "width_far": 120.0}},
	# Fragile on purpose (spec story 44): protecting the Healer is teamwork.
	"healer_enhancer": {"max_health": 70.0, "speed": 230.0, "ability": "heal_zone",
		"attack": {"damage": 5.0, "interval": 0.1, "range": 600.0, "width": 30.0}},
}

const ABILITIES := {
	# Auto-aimed: centered on the nearest enemy within range.
	"blast": {"range": 400.0, "radius": 120.0, "damage": 60.0, "cooldown": 3.0},
	# Auto-aimed at the nearest enemy within range: a short, wide spread
	# (angle in degrees) that stuns every enemy inside
	# it (no moving, no attacking). Playtest: a long narrow band felt wrong, and 150 or 120 degrees too wide.
	"stun_shot": {"range": 260.0, "angle": 80.0, "damage": 10.0, "stun": 2.0, "cooldown": 6.0},
	# Placed at the Healer's feet (no target needed) and fixed there for
	# duration seconds. A standing player whose center is inside radius heals
	# heal_per_second (up to max health) and deals damage_multiplier times
	# damage with attacks and abilities. Overlapping zones do not stack.
	# First numbers (ticket 12), not yet playtested.
	# throw_range (ticket 31): how far an aimed zone can be thrown; a tap still
	# drops it at the Healer's feet.
	"heal_zone": {"radius": 110.0, "duration": 5.0, "heal_per_second": 12.0,
		"damage_multiplier": 1.5, "cooldown": 10.0, "throw_range": 250.0},
}

## How enemies on an explored map behave (ticket 24). A waiting group wakes
## together when any member sees a player or is hurt. Awake enemies chase the
## nearest player they can see; a player who ducks into plants stays seen while
## within track_range of the enemy (user, 2026-11-26), otherwise it walks to
## where it last saw them and, after calm_down seconds with nobody in sight,
## goes back to waiting. Paths go round Barriers on a grid of grid_cell units,
## replanned every replan seconds. Playtest (2026-11-28): sight went from 320
## (grunt) and 360 (armored) to 240 and 270 so players can get closer unnoticed,
## and track_range from 140 to 90.
const ENEMY_AI := {"awake_sight": 1.6, "track_range": 90.0, "calm_down": 4.0, "grid_cell": 40.0, "replan": 0.5}

## Beacons (ticket 26): a standing player within radius of a Beacon for time
## seconds, while no enemy is awake, saves a Checkpoint there. First numbers.
const BEACON := {"radius": 70.0, "time": 1.5}

## Downed and revive (ticket 14). A standing teammate whose center is within
## range of a Downed player revives them after time seconds of staying there,
## back at health_fraction of max health; moving away cancels it. bleed_out is
## how long teammates have to start and finish a revive (the timer pauses while
## one is under way); after that the player is out of the Level for good (decided
## 2026-11-24: no coming back at the next Breather). First numbers, not yet playtested.
const REVIVE := {"range": 70.0, "time": 3.0, "health_fraction": 0.4, "bleed_out": 15.0}

## armor (optional): while intact the enemy takes only damage_taken of any
## damage. A Support/Tank stun shot breaks it for break seconds, when it takes
## full damage: the window for the Damagers to blast.
## attack (ticket 29): enemies shoot instead of hurting by touch. An enemy
## closes to keep_distance, and once its target is within reach (with a clear
## line) it winds up for windup seconds (visible, so it can be dodged), then fires;
## it can fire again interval seconds after that.
##   "spit": a glob flying straight at speed toward where the target is, ending
##           after reach + 40 units, at Solid Barriers or the map's edge, or on a hit.
##   "missile": a big shell flying straight at speed toward where the target is
##           when it fires. It explodes when it touches a standing player, at a
##           Solid Barrier or the map's edge, or after reach units, hurting every
##           standing player within splash of the blast.
## First numbers, not yet playtested.
## sight (ticket 24): how far a waiting enemy on a map notices a player (no
## rock, map edge or plants in the way); an awake one keeps seeing players out
## to ENEMY_AI.awake_sight times that.
const ENEMIES := {
	"grunt": {"max_health": 100.0, "speed": 120.0, "radius": 14.0, "sight": 240.0,
		"attack": {"kind": "spit", "reach": 160.0, "keep_distance": 100.0, "windup": 0.45, "interval": 1.6,
			"speed": 320.0, "projectile_radius": 8.0, "damage": 10.0}},
	# First numbers (ticket 13). Slower, bigger and harder-hitting than a
	# grunt; about 25 blasts to kill with its armor on, 5 with it broken.
	# Playtest (2026-12-04): its lob (one shell arcing to where you stood,
	# every 2.6 s) was too easy to dodge, and you could walk right up to it,
	# so it fires a missile instead, more often, and it moves faster (was 90).
	# Leading the target (aiming where you're heading) was tried and dropped
	# the same day: the user preferred it aiming where you are, firing faster
	# (every 1.5 s instead of 2.0).
	"armored": {"max_health": 300.0, "speed": 110.0, "radius": 20.0, "sight": 270.0,
		"armor": {"damage_taken": 0.2, "break": 4.0},
		"attack": {"kind": "missile", "reach": 300.0, "keep_distance": 180.0, "windup": 0.6, "interval": 1.5,
			"speed": 260.0, "projectile_radius": 14.0, "splash": 45.0, "damage": 20.0}},
	# The boss (ticket 18); its attacks are in BOSS below. Health grows by
	# health_per_extra_player of the base for each extra player.
	"warden": {"max_health": 2400.0, "health_per_extra_player": 0.6, "speed": 70.0, "radius": 44.0, "sight": 420.0, "boss": true,
		"attack": {"kind": "boss", "reach": 0.0, "keep_distance": 170.0, "windup": 0.5, "interval": 1.0}},
}

## The Warden's fight (ticket 18, designed with the user 2026-11-29). Phases by
## health: armored, then exposed but more aggressive, then armored again
## (the user: not overly dependent on the Support/Tank). until: the health
## fraction where the next phase starts; *_every: seconds between attacks (0:
## not in this phase); summon: grunts called in when the phase starts (plus
## summon_per_extra_player for each extra player). First numbers.
##   ring:   a ring of short-range shots outward, so nobody can just run over it
##   slam:   a circle marked where most players stand together, slammed after windup
##   charge: a line marked toward a player, then a dash along it hitting anyone in the way
const BOSS := {
	"armor": {"damage_taken": 0.2, "break": 4.0},
	"phases": [
		{"until": 0.7, "armored": true, "ring_every": 2.2, "slam_every": 6.0, "charge_every": 0.0, "summon": 0},
		{"until": 0.4, "armored": false, "ring_every": 1.8, "slam_every": 5.0, "charge_every": 6.5, "summon": 3},
		{"until": 0.0, "armored": true, "ring_every": 1.5, "slam_every": 4.5, "charge_every": 5.0, "summon": 4},
	],
	"summon_per_extra_player": 1,
	"ring": {"shots": 14, "windup": 0.5, "speed": 260.0, "reach": 200.0, "damage": 8.0, "projectile_radius": 9.0},
	"slam": {"windup": 1.3, "radius": 120.0, "damage": 35.0, "reach": 600.0, "cluster": 160.0},
	"charge": {"windup": 1.0, "length": 560.0, "width": 70.0, "speed": 650.0, "damage": 30.0},
}

## Level definitions: each is a map file (format in res://data/maps/outpost.gd)
## holding its Areas, Barriers, start spot, enemy groups with their Party-size
## scaling, and Beacons.
const LEVELS := {
	# The full-length Level (ticket 27): explored, its enemies waiting in their
	# Areas, ending with the Warden; won when every enemy is beaten. The default.
	"reach": {
		"map": "res://data/maps/reach.gd",
	},
	# The first, short map Level (ticket 16), kept as a quick run.
	"outpost": {
		"map": "res://data/maps/outpost.gd",
	},
	# The waves practice arena was removed on 2026-11-29 at the user's request.
}

## The Level played when none is chosen.
const DEFAULT_LEVEL := "reach"
