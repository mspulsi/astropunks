# 15: Role swap at Beacons

**What to build:** Beacons become the planning moments the spec describes. When the Party uses a Beacon, each player sees their own private message (different players see different messages, so there is something to share out loud), and any player at a Beacon can swap their Role during a Breather. The new Role takes effect at once.

**Blocked by:** 26 (Beacons and Checkpoints)

**Note (2026-11-27):** the old shared Breather message (one line per Level, the same for everyone) was removed at the user's request because it served no purpose. Private messages return here, per player, at Beacons.

**Status:** done

- [ ] ~~A map holds a pool of private messages per Beacon, and the Host hands each player a different one where the pool allows~~ dropped for now (see Comments)
- [ ] ~~A client only ever receives its own private message, not the others'~~ dropped for now
- [x] A player standing at a Beacon during a Breather can open a Role picker; the choice is sent to the Host and applied at once, keeping health as a fraction of the new max
- [x] Every player can see the Party's current Roles at the Beacon
- [x] A Role swap away from a Beacon, or while enemies are awake, is ignored by the Host
- [x] Seam 1 tests cover the swap at a Beacon, the health carry-over, and refusal away from a Beacon or during a Fight

## Comments

- 2026-11-29: Done. Played on the iPhone 15; the user: "it works".
  - **Private messages dropped for now** (the user's choice): they wait until there is real information to hand out (e.g. objectives later), rather than coming back as filler. Spec story 53 stays open for that.
  - **Role swap:** a player standing at the Beacon holding the Checkpoint (secured), not Downed, while no enemy is awake, can swap. Changed in playtesting from "at any Beacon" to "only once the Beacon is secured". The new Role applies at once (stats, ability, cooldowns reset), and health keeps its fraction. Input `role` (`Simulation`), event `role_changed`; the Host's Simulation enforces the rules for every phone.
  - **Network:** a client's swap goes to the Host reliably (`request_role` / `role_requested`). The Level remembers swapped Roles in its Party, so a retry keeps them.
  - **UI:** a "Change Role" button at the bottom middle while the swap is allowed; it opens a panel listing the Party's current Roles with buttons for the other two Roles and Close. The controls, colors and HUD follow the new Role, with a "You're now …" banner.
  - **Tests:** 7 in `tests/test_role_swap.gd` (swap at the secured Beacon with health kept, playing as the new Role, refusal away from a Beacon, at a Beacon not yet secured, during a Fight, while Downed, or for an unknown Role), mutation-checked; and a network test for the request.
