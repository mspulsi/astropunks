# 10: Milestone 0 on an iPhone and the Mac

**What to build:** Milestone 0 playable on real hardware: an iPhone and a Mac (or two iPhones if a second one is available) playing the same Level together over Wi-Fi, with a Damager shooting grunts, using the hardcoded connection. The goal is to judge control feel and networking in practice and write down first values for the tuning numbers the spec deferred (Role numbers, health, cooldown, and revive timing ideas).

**Blocked by:** 01 (Shell runs on a real iPhone), 08 (Two instances synced over ENet)

**Status:** done

**Needs from the human:** playing the build and giving feel feedback.

- [x] The ticket 08 build runs on the iPhone and joins a Host running on the Mac over the same Wi-Fi (or the reverse)
- [x] Both players can move and shoot, and the movement looks smooth on both screens
- [x] A playtest note records control feel on the phone, observed latency, and any dropped connections
- [x] First tuning values are written down for the Damager (health, speed, blast radius, cooldown) and for grunts, with what felt too easy or too hard
- [x] A list of what Milestone 1 needs next (Lobby, more Roles, armored enemy, revive, boss) is updated using what was learned, ready to be sliced into new tickets

## Comments

- 2026-11-23: Done. Played several Levels with the Mac as Host and an iPhone 15 joining over home Wi-Fi. The full playtest note, first tuning values and the Milestone 1 list are in `.scratch/co-op-game/m0-playtest.md`.
  - **Network:** 25 ms ping, 0.4% of snapshots lost, 8 ticks of playback stall. No noticeable lag and no drops; Host loss behaved as ADR 0001 says.
  - **Changes from the playtest:**
    - Attacks now have a `width` (36), because the thin hitscan line was too exact. A new test covers it.
    - The aim guide is now a short fading band as wide as the shot.
    - Shots are drawn as a tracer that flies to the target, with a spark on hit.
    - Clients draw the starting state during the countdown instead of an empty arena.
    - Networked Levels show a ping, loss and stall readout, and the end screen shows the averages.
  - **Tuning:** speeds and damage were kept. The game is far too easy as imagined, but grunts are meant to be the starter enemy, so Milestone 1's difficulty comes from armored enemies, the boss and Role teamwork.
