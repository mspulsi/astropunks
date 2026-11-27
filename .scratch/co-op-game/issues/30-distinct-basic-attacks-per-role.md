# 30: A different basic attack for each Role

**What to build:** Each Role's basic attack has its own shape, so each is strong in its own way rather than one being simply better. The Damager keeps its mid-range shot. The Support/Tank gets a close-quarters sword: a short, wide slash that hits every enemy in front (it has the health to stand close). The Healer/Enhancer gets the longest reach but the least damage per shot, with the fastest fire. The Support/Tank's stun is redrawn as a forward shield bash, so the Role reads as sword and shield (decided 2026-11-27: a slash over a scattergun, sword-and-shield themed, with an energy glow for the futuristic setting).

**Blocked by:** 29 (Enemies attack with projectiles)

**Status:** ready-for-agent

**Needs from the human:** playtesting how each Role's attack feels and whether they are balanced.

- [ ] Support/Tank basic attack: a slash in the facing direction, short range and wide arc, hitting every enemy inside it (not through Solid Barriers), more damage per hit than the Damager's shot
- [ ] Healer/Enhancer basic attack: the longest range of any Role, the least damage per shot, the fastest fire rate
- [ ] Damager basic attack unchanged; the heal zone boost and armor apply to every attack as before
- [ ] The view draws the sword's swipe, the Healer's quick thin bolts, and the stun as a shield bash; each Role's aim guide matches its attack's shape
- [ ] First numbers in `tuning.gd`, aiming at similar damage per second in each Role's best situation (proposed: Tank slash about 30 damage every 0.4 s at range 110 in a 120° arc; Healer bolt 6 damage every 0.12 s at range 600)
- [ ] Seam 1 tests cover the slash hitting every enemy in its arc and none outside or behind rock, and the Healer's range and fire rate
