# 15: Role swap and private messages at Beacons

**What to build:** Beacons become the planning moments the spec describes. When the Party uses a Beacon, each player sees their own private message (different players see different messages, so there is something to share out loud), and any player at a Beacon can swap their Role during a Breather. The new Role takes effect at once.

**Blocked by:** 26 (Beacons and Checkpoints)

**Note (2026-11-27):** the old shared Breather message (one line per Level, the same for everyone) was removed at the user's request because it served no purpose. Private messages return here, per player, at Beacons.

**Status:** ready-for-agent

- [ ] A map holds a pool of private messages per Beacon, and the Host hands each player a different one where the pool allows
- [ ] A client only ever receives its own private message, not the others'
- [ ] A player standing at a Beacon during a Breather can open a Role picker; the choice is sent to the Host and applied at once, keeping health as a fraction of the new max
- [ ] Every player can see the Party's current Roles at the Beacon
- [ ] A Role swap away from a Beacon, or while enemies are awake, is ignored by the Host
- [ ] Seam 1 tests cover the swap at a Beacon, the health carry-over, and refusal away from a Beacon or during a Fight
