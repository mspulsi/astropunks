extends RefCounted
## Gameplay numbers for the simulation. First guesses, to be tuned in
## Milestone 0 playtesting (ticket 10). Distances are world units
## (1 unit = 1 pixel at default zoom); times are seconds.

const MAX_PARTY := 10
const PLAYER_RADIUS := 16.0
const AIM_DEADZONE := 0.2  # aim stick magnitude below this keeps the old facing

const ROLES := {
	"damager": {"max_health": 100.0, "speed": 220.0, "ability": "blast"},
	# The other Roles move and take damage; their abilities come in Milestone 1.
	"support_tank": {"max_health": 200.0, "speed": 190.0, "ability": ""},
	"healer_enhancer": {"max_health": 70.0, "speed": 230.0, "ability": ""},
}

const ABILITIES := {
	# Auto-aimed: centered on the nearest enemy within range.
	"blast": {"range": 400.0, "radius": 120.0, "damage": 60.0, "cooldown": 3.0},
}

const ENEMIES := {
	"grunt": {"max_health": 100.0, "speed": 120.0, "radius": 14.0, "contact_damage": 10.0, "attack_interval": 1.0},
}
