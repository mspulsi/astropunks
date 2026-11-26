# 13: Armored enemy and armor-break

**What to build:** A tougher enemy with armor that blocks most damage until a Support/Tank's stun shot breaks it. Once broken, the armor stays down for a few seconds, which is the window for Damagers to blast. This is the first enemy that needs Roles to depend on each other, and the first real difficulty step above grunts.

**Blocked by:** 11 (Role choice and the Support/Tank stun shot)

**Status:** done

- [x] A new enemy kind with more health than a grunt and armor that cuts incoming damage to a small fraction while intact
- [x] The Support/Tank stun shot breaks the armor of every armored enemy it hits; broken armor takes full damage and comes back after a few seconds
- [x] Armored, broken and stunned states are visibly different in the view
- [x] The practice Level's later waves mix in armored enemies, scaled by Party size
- [x] Seam 1 tests cover armor-break then blast (blast before the break does little, after it does full damage), armor coming back, and Party-size scaling with the new kind; first numbers go in `tuning.gd`

## Comments

- 2026-11-26: Done. Played on the iPhone 15 (Support/Tank) against the Mac Host (Damager); the first numbers felt fine for now, so nothing was retuned.
  - **Armored enemy (`tuning.gd`):** 300 health, speed 90, radius 20, 15 contact damage per second. It chases and hits like a grunt.
  - **Armor:** while intact it takes 20% of any damage (shots, blasts, stuns). The Support/Tank stun shot breaks the armor of every armored enemy it hits for 4 s; the break happens before the stun's own damage, so the stun lands in full. Broken armor takes full damage and comes back when the timer runs out, stunned or not.
  - **Snapshot:** each enemy carries `armor` (`none`, `intact` or `broken`) and `armor_back_in`.
  - **Practice Level:** waves of 3 grunts; 5 grunts + 1 armored; 6 grunts + 2 armored. A wave with armored enemies adds half an armored enemy per extra player, rounded down (`armored_per_extra_player`); waves without stay without. Armored enemies are spread evenly around the spawn ring.
  - **Visuals:** intact armor is a riveted steel ring; broken armor shatters into orange shards with a gray arc filling back in as it returns; the blue stun ring sits on top. Health bars scale with enemy size.
  - **Tests:** 8 in `tests/test_armor.gd`, mutation-checked (armor doing nothing, the stun not breaking it, armor never returning, breaking after the stun's damage, no armored scaling, never spawning armored, scaling into armorless waves are each caught).
  - **Known:** solo Practice as a Damager grinds from wave 2 on without a Support/Tank, which is the point of the enemy.
