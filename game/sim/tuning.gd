extends RefCounted
## Gameplay numbers for the simulation. Reviewed in the Milestone 0 playtest
## (ticket 10, see .scratch/co-op-game/m0-playtest.md): speeds and damage felt
## right; the shot was too thin, so it got a width. Distances are world units
## (1 unit = 1 pixel at default zoom); times are seconds.

const MAX_PARTY := 10
const PLAYER_RADIUS := 16.0
const AIM_DEADZONE := 0.2  # aim stick magnitude below this keeps the old facing

## attack: the right-stick basic attack, a hitscan shot along the facing.
## width: the shot hits an enemy whose body comes within width / 2 of the line.
const ROLES := {
	"damager": {"max_health": 100.0, "speed": 220.0, "ability": "blast",
		"attack": {"damage": 20.0, "interval": 0.25, "range": 450.0, "width": 36.0}},
	"support_tank": {"max_health": 200.0, "speed": 190.0, "ability": "stun_shot",
		"attack": {"damage": 12.0, "interval": 0.3, "range": 350.0, "width": 36.0}},
	# Fragile on purpose (spec story 44): protecting the Healer is teamwork.
	"healer_enhancer": {"max_health": 70.0, "speed": 230.0, "ability": "heal_zone",
		"attack": {"damage": 8.0, "interval": 0.3, "range": 400.0, "width": 36.0}},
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
	"heal_zone": {"radius": 110.0, "duration": 5.0, "heal_per_second": 12.0,
		"damage_multiplier": 1.5, "cooldown": 10.0},
}

const ENEMIES := {
	"grunt": {"max_health": 100.0, "speed": 120.0, "radius": 14.0, "contact_damage": 10.0, "attack_interval": 1.0},
}

## Level definitions. waves: grunts per wave for a Party of one, plus
## grunts_per_extra_player for each extra player (Party-size scaling).
## breather: seconds of calm between waves. arena: playable size, centered on 0.
const LEVELS := {
	"practice": {
		"waves": [{"grunts": 3}, {"grunts": 5}, {"grunts": 8}],
		"grunts_per_extra_player": 2,
		"breather": 6.0,
		"spawn_distance": 520.0,
		"arena": Vector2(2400, 1600),
		"messages": [
			"Grunts are slow. Keep moving and circle them while you shoot.",
			"Let them bunch up, then blast the pack. The blast finds the nearest grunt for you.",
		],
	},
}
