# 26: Beacons and Checkpoints

**What to build:** Beacons are structures placed on the map. When the Party uses a Beacon during a Breather, a Checkpoint is saved: which Areas are cleared, the Party, their Roles, and the Beacon to restart at. When the Level fails, the Party restarts at the last Beacon used instead of from the beginning. Before any Beacon, the Level restarts from the start. (Replaces the Checkpoint part of the old ticket 16, "Full-length Level with Checkpoints".)

**Blocked by:** 14 (Downed and revive), 24 (Enemies wait in their Areas and wake on sight)

**Status:** ready-for-agent

**Needs from the human:** what "using" a Beacon means (proposed: a standing player stands at it for a moment while no enemies are awake, with no need for the whole Party to gather).

- [ ] A map places Beacons; they are drawn on the map and stand out from the terrain
- [ ] Using a Beacon during a Breather saves a Checkpoint; using one while enemies are awake does nothing; everyone sees that the Checkpoint was saved
- [ ] On failure the Party sees "Retry from Beacon" (or "Retry" with no Checkpoint), and the Host restarts the Simulation from the Checkpoint: cleared Areas stay cleared, uncleared Areas get their enemies back, and everyone stands at the Beacon at full health with their Roles
- [ ] Restarting keeps the same Party; no one can join mid-Level
- [ ] The HUD and the Level end screen say which Beacon the Party is on
- [ ] Seam 1 tests cover saving a Checkpoint, refusing to save during a Fight, restarting from it (cleared Areas, Party, Roles, positions) and restarting from the beginning without one
