# 06: Headless Damager-vs-grunt simulation

**What to build:** The first slice of the Host's authoritative game simulation, runnable with no rendering and no network. One Damager can move, aim and use the medium-radius blast, and a grunt enemy chases the nearest player and can be killed. The simulation takes player input messages and produces state snapshots, and it is built so more Roles, enemies and Party members slot in later. This is test seam 1.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [x] A simulation can be created with a Party of one or more players, each with a Role (only Damager behaves for now)
- [x] Sending move and aim inputs changes the player's position and facing in the next snapshot, and players do not collide with each other
- [x] The blast ability hits every enemy within its radius, respects a cooldown, and does not hurt players (no friendly fire)
- [x] A grunt chases the nearest living player and damages that player on contact
- [x] A grunt dies when its health reaches zero and is removed from later snapshots
- [x] A player whose health reaches zero becomes Downed instead of disappearing
- [x] Automated tests run in Godot's headless mode and assert only on inputs and snapshots, not internals

## Comments

- 2026-11-16: Implemented. `game/sim/simulation.gd` (`Simulation`): `new(party)`, `spawn_enemy(kind, position)`, `set_input(player_id, input)`, `step()` at a fixed 30 ticks per second, and `snapshot()`. The input and snapshot formats are documented at the top of the file. Tuning numbers live in `game/sim/tuning.gd`. 25 tests in `game/tests/test_simulation.gd`; run them with `godot --headless --path game -s res://tests/run.gd` (exit code 1 on failure; script errors also count as failures). Mutation-checked: breaking the cooldown, downed targeting, blast radius, downed lockout or input clamping each fails a test. Decisions made here: the blast is centered on the nearest enemy within 400 units and is not spent when nothing is in range; facing follows movement when the aim stick is idle; snapshots carry an `events` list (blast, downed) for rendering in ticket 07.
