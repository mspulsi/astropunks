# 26: Beacons and Checkpoints

**What to build:** Beacons are structures placed on the map. When the Party uses a Beacon during a Breather, a Checkpoint is saved: which Areas are cleared, the Party, their Roles, and the Beacon to restart at. When the Level fails, the Party restarts at the last Beacon used instead of from the beginning. Before any Beacon, the Level restarts from the start. (Replaces the Checkpoint part of the old ticket 16, "Full-length Level with Checkpoints".)

**Blocked by:** 14 (Downed and revive), 24 (Enemies wait in their Areas and wake on sight)

**Status:** done

**Needs from the human:** what "using" a Beacon means (proposed: a standing player stands at it for a moment while no enemies are awake, with no need for the whole Party to gather).

- [x] A map places Beacons; they are drawn on the map and stand out from the terrain
- [x] Using a Beacon during a Breather saves a Checkpoint; using one while enemies are awake does nothing; everyone sees that the Checkpoint was saved
- [x] On failure the Party sees "Retry from Beacon" (or "Retry" with no Checkpoint), and the Host restarts the Simulation from the Checkpoint: cleared Areas stay cleared, uncleared Areas get their enemies back, and everyone stands at the Beacon at full health with their Roles
- [x] Restarting keeps the same Party; no one can join mid-Level
- [x] The HUD and the Level end screen say which Beacon the Party is on (a banner when a Checkpoint is saved and the Retry button carry it, rather than a permanent HUD label, keeping the HUD clean; the end screen lists the Last Beacon)
- [x] Seam 1 tests cover saving a Checkpoint, refusing to save during a Fight, restarting from it (cleared Areas, Party, Roles, positions) and restarting from the beginning without one

## Comments

- 2026-11-29: Done. Played on the iPhone 15; the user: "it works".
  - **Using a Beacon (as proposed):** any one standing player within 70 of it for 1.5 s while no enemy is awake (`Tuning.BEACON`). Progress resets when nobody is there; Downed players don't count; the same Beacon re-saves only after more enemies are beaten.
  - **Checkpoint (`Simulation.checkpoint()`):** {beacon, position, cleared_groups}, plain Variants (ready for ticket 17 to mirror to every phone). `Simulation.new(party, level, checkpoint)` restarts there: wholly beaten groups stay beaten, any other group comes back whole, and the Party stands at the Beacon at full health with their Roles (positions and health in the Party entries are overridden).
  - **Snapshots:** a `beacons` list (name, position, progress, active) and a `checkpoint` event.
  - **Failing:** instead of going straight to the end screen, the Host (or a solo player) gets "Level failed" with "Retry from <Beacon>" (or "Retry") and "Quit"; clients see "Waiting for the Host to retry or quit…" (`send_level_failed`). Retry rebuilds the Simulation from the Checkpoint and tells clients to restart playback (`send_restart`), with a short 3-2-1 for everyone. Quit sends the end as before. A win still ends straight away.
  - **Outpost:** Airlock Beacon (clearing, below the station entrance) and Forest Beacon (near the path to the Boss Arena).
  - **View:** a pylon in a dashed circle where to stand, a white ring filling while used, a green glow on the Checkpoint's Beacon; a "Checkpoint saved: <Beacon>" banner. The end screen lists the Last Beacon.
  - **Tests:** 7 in `tests/test_beacons.gd`, mutation-checked (the restart test now passes a Party with far-off positions and low health, as a real retry does).
