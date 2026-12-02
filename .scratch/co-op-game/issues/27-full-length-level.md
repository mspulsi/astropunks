# 27: Full-length Level

**What to build:** The first real Level: a hand-built, branching map that takes a typical Party 10-20 minutes, mixing grunts and armored enemies across its Areas, with Beacons along the way and the boss Area at the end. Routes branch so the Party chooses where to go, with at least one optional side Area. Objectives beyond beating enemies are the longer-term vision (spec Further Notes) and not part of this ticket.

**Blocked by:** 18 (Boss Fight), 26 (Beacons and Checkpoints) (25, line of sight, is on hold and no longer blocks it)

**Status:** done

**Needs from the human:** a design pass on the map's layout and theme before building, and playtesting its length and difficulty.

- [x] A map with several Areas, at least one fork in the route and one optional side Area, all three Barrier kinds used in ways that change how Fights play out
- [x] Enemy groups mixing grunts and armored enemies, getting harder towards the boss, scaled by Party size
- [x] At least two Beacons, one just before the boss Area
- [x] The Level is the default on the Lobby and LAN test screens (and on Practice: the arena practice Level was removed at the user's request)
- [ ] Lands in 10-20 minutes for two players in a playtest (recorded in a comment) — to be timed in the Milestone 1 playtest (ticket 23) with friends via TestFlight

## Comments

- 2026-12-02: Done (the two-player timing waits for the TestFlight playtest). Played on the iPhone 15; the user: "it works".
  - **Warden's Reach** (`data/maps/reach.gd`, layout agreed with the user): Crash Site (lakes, the wreck) → fork: Canyon Pass (winding chokepoint, boulders) or Flooded Ruins (a water channel with one bridge gap, broken walls) → Research Station: Lobby with the Station Beacon, optional Armory, Lab Hall → Overgrown Courtyard (trunks, undergrowth, a pond) → fork: Greenhouse Dome (dense planting, optional Seed Vault) or Root Tunnels (narrow, winding) → Ridge Approach with the Ridge Beacon → Boss Arena with the Warden. Runs up the screen.
  - **Enemies:** 18 groups, 54 enemies for one player (including the Warden), getting tougher toward the top; most add half a grunt per extra player, the side rooms' armored enemies a quarter each.
  - **Shapes** were generated once by a script (blobs, corridors along a path), then the map file is the source and is edited by hand. Checked: one piece of ground (two holes between each fork's routes), every group and Beacon on the ground in its Area, and enemy paths from the start to the boss and into both side rooms. `tests/test_map.gd` keeps checking that.
  - **Levels now:** Warden's Reach (the default everywhere) and Outpost (kept as a short run, "Outpost" in the picker). The waves practice arena was removed at the user's request, and the wave code with it (next commit).
