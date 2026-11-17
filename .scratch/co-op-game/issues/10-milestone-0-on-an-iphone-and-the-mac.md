# 10: Milestone 0 on an iPhone and the Mac

**What to build:** Milestone 0 playable on real hardware: an iPhone and a Mac (or two iPhones if a second one is available) playing the same Level together over Wi-Fi, with a Damager shooting grunts, using the hardcoded connection. The goal is to judge control feel and networking in practice and write down first values for the tuning numbers the spec deferred (Role numbers, health, cooldown, and revive timing ideas).

**Blocked by:** 01 (Shell runs on a real iPhone), 08 (Two instances synced over ENet)

**Status:** ready-for-agent

**Needs from the human:** playing the build and giving feel feedback.

- [ ] The ticket 08 build runs on the iPhone and joins a Host running on the Mac over the same Wi-Fi (or the reverse)
- [ ] Both players can move and shoot, and the movement looks smooth on both screens
- [ ] A playtest note records control feel on the phone, observed latency, and any dropped connections
- [ ] First tuning values are written down for the Damager (health, speed, blast radius, cooldown) and for grunts, with what felt too easy or too hard
- [ ] A list of what Milestone 1 needs next (Lobby, more Roles, armored enemy, revive, boss) is updated using what was learned, ready to be sliced into new tickets
