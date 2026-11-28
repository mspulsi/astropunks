# 30: A different basic attack for each Role

**What to build:** Each Role's basic attack has its own shape, so each is strong in its own way rather than one being simply better. The Damager keeps its mid-range shot. The Support/Tank gets a close-quarters sword: a short, wide slash that hits every enemy in front (it has the health to stand close). The Healer/Enhancer gets the longest reach but the least damage per shot, with the fastest fire. The Support/Tank's stun is redrawn as a forward shield bash, so the Role reads as sword and shield (decided 2026-11-27: a slash over a scattergun, sword-and-shield themed, with an energy glow for the futuristic setting).

**Blocked by:** 29 (Enemies attack with projectiles)

**Status:** done

**Needs from the human:** playtesting how each Role's attack feels and whether they are balanced.

- [x] Support/Tank basic attack: a slash in the facing direction, short range and wide arc, hitting every enemy inside it (not through Solid Barriers), more damage per hit than the Damager's shot (became a widening cone wave in playtesting, see Comments)
- [x] Healer/Enhancer basic attack: the longest range of any Role, the least damage per shot, the fastest fire rate
- [x] Damager basic attack unchanged; the heal zone boost and armor apply to every attack as before
- [x] The view draws the sword's swipe, the Healer's quick thin bolts, and the stun as a shield bash; each Role's aim guide matches its attack's shape
- [x] First numbers in `tuning.gd`, aiming at similar damage per second in each Role's best situation (proposed: Tank slash about 30 damage every 0.4 s at range 110 in a 120° arc; Healer bolt 6 damage every 0.12 s at range 600)
- [x] Seam 1 tests cover the slash hitting every enemy in its arc and none outside or behind rock, and the Healer's range and fire rate

## Comments

- 2026-11-27: Done. Played on the iPhone 15; the Support/Tank's attack took three rounds of playtesting.
  - **Damager:** unchanged (20 every 0.25 s, range 450).
  - **Healer/Enhancer:** long-range rapid bolts, 5 damage every 0.1 s, range 600, width 30 (about 50 damage per second). Planned as 6 every 0.12 s, but intervals act in whole 1/30 s ticks, so 0.12 would really have been 0.133; the comment in `tuning.gd` warns about this. Thin green-white tracers.
  - **Support/Tank, round 1:** a 120° sword arc, range 110, drawn as a filled sweeping wedge. User: it looked like a windshield wiper, and the spread was too wide.
  - **Round 2:** a visible saber swung back and forth with a crescent trail. User: no literal sword (it looked too long for the character); a flying arc thrown out from the player, more a shot than a swing, about 80 wide.
  - **Round 3:** a straight 80-wide crescent wave, range 180. User: closer, but it should be a cone that widens and weakens with distance, or reach less.
  - **Final:** a crescent wave flung out along the facing, a cone 40 wide at the player widening to 120 at its 170 reach, cutting every enemy in its path (not through Solid Barriers), 32 damage close in falling to 12 at its reach, every 0.4 s. Drawn as a crescent that widens and dims as it flies, with two faint echoes, tilting to alternating sides each swing; the aim guide is the widening cone. User: "that's good".
  - **Stun as a shield bash:** same rules, redrawn as a thick curved shield face driven out across the cone. The stun and an earlier arc version of the slash shared `_in_arc`; the stun still uses it.
  - **Demo bot:** fights at its Role's distance; the Support/Tank closes in.
  - **Tests:** in `tests/test_roles.gd`: the cone cutting every enemy in its path and none beside, behind, beyond or behind rock; the cone widening; damage falling off; the heal zone boost and armor; swings repeating at the interval; the Healer's range, rate and damage relative to the other Roles. Mutation-checked.
