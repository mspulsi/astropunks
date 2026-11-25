# 12: Healer/Enhancer heal zone

**What to build:** The Healer/Enhancer's ability drops a zone on the ground for a few seconds. Teammates standing in it heal over time and deal extra damage while inside. Positioning in the zone becomes something the Party talks about. The Healer/Enhancer stays fragile (low health), so protecting them is part of the teamwork.

**Blocked by:** 11 (Role choice and the Support/Tank stun shot)

**Status:** done

- [x] The ability places a zone at the Healer/Enhancer's position (auto-aimed means no aiming is needed), lasting a few seconds, with a cooldown
- [x] Players inside the zone (including the Healer) heal over time up to their max health, and their basic attack and ability damage is boosted while inside
- [x] Downed players are not healed back up by the zone (reviving is ticket 14's job)
- [x] The zone is drawn on the ground for every player, and buffed players are visibly marked
- [x] Seam 1 tests cover healing amount and cap, the damage boost, leaving the zone, zone expiry and the cooldown; first numbers go in `tuning.gd`

## Comments

- 2026-11-24: Done. Played on the iPhone 15 (Healer/Enhancer) against the Mac Host (Damager); the first numbers felt right, so nothing was retuned.
  - **Heal zone:** HEAL drops a zone at the Healer's feet (no target needed, so it always fires when ready). It stays where it was placed. A standing player whose center is inside it heals and is buffed; overlapping zones do not stack.
  - **Numbers (`tuning.gd`):** radius 110, lasts 5 s, heals 12 health/s up to max health, 1.5x damage on basic attacks and abilities, 10 s cooldown. The Healer stays at 70 max health.
  - **Downed players** are neither healed nor buffed by the zone; getting them up is ticket 14's revive.
  - **Snapshot:** a `zones` list (`id, player, position, radius, time_left`), `buffed` on each player, and a `heal_zone` event.
  - **Visuals:** a soft green disc with a turning dashed edge that blinks in its last second, a ripple when it lands, and a pulsing green glow with a "+" on buffed players. The button reads HEAL, and the Practice screen describes the ability.
  - **Party entries** can now carry a starting `health` (0 starts Downed). The tests use it to set up hurt players, and ticket 16's Checkpoint restarts will need it.
  - **Tests:** 11 in `tests/test_roles.gd`, mutation-checked (no boost, healing Downed players, no cap, never expiring, zone everywhere, no cooldown, zone at the wrong spot are each caught).
  - **Demo bot:** a Healer bot drops its zone when grunts come close.
