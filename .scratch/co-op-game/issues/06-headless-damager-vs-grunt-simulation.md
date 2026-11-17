# 06: Headless Damager-vs-grunt simulation

**What to build:** The first slice of the Host's authoritative game simulation, runnable with no rendering and no network. One Damager can move, aim and use the medium-radius blast, and a grunt enemy chases the nearest player and can be killed. The simulation takes player input messages and produces state snapshots, and it is built so more Roles, enemies and Party members slot in later. This is test seam 1.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] A simulation can be created with a Party of one or more players, each with a Role (only Damager behaves for now)
- [ ] Sending move and aim inputs changes the player's position and facing in the next snapshot, and players do not collide with each other
- [ ] The blast ability hits every enemy within its radius, respects a cooldown, and does not hurt players (no friendly fire)
- [ ] A grunt chases the nearest living player and damages that player on contact
- [ ] A grunt dies when its health reaches zero and is removed from later snapshots
- [ ] A player whose health reaches zero becomes Downed instead of disappearing
- [ ] Automated tests run in Godot's headless mode and assert only on inputs and snapshots, not internals
