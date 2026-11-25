# 12: Healer/Enhancer heal zone

**What to build:** The Healer/Enhancer's ability drops a zone on the ground for a few seconds. Teammates standing in it heal over time and deal extra damage while inside. Positioning in the zone becomes something the Party talks about. The Healer/Enhancer stays fragile (low health), so protecting them is part of the teamwork.

**Blocked by:** 11 (Role choice and the Support/Tank stun shot)

**Status:** ready-for-agent

- [ ] The ability places a zone at the Healer/Enhancer's position (auto-aimed means no aiming is needed), lasting a few seconds, with a cooldown
- [ ] Players inside the zone (including the Healer) heal over time up to their max health, and their basic attack and ability damage is boosted while inside
- [ ] Downed players are not healed back up by the zone (reviving is ticket 14's job)
- [ ] The zone is drawn on the ground for every player, and buffed players are visibly marked
- [ ] Seam 1 tests cover healing amount and cap, the damage boost, leaving the zone, zone expiry and the cooldown; first numbers go in `tuning.gd`
