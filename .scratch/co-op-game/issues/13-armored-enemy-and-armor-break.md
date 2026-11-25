# 13: Armored enemy and armor-break

**What to build:** A tougher enemy with armor that blocks most damage until a Support/Tank's stun shot breaks it. Once broken, the armor stays down for a few seconds, which is the window for Damagers to blast. This is the first enemy that needs Roles to depend on each other, and the first real difficulty step above grunts.

**Blocked by:** 11 (Role choice and the Support/Tank stun shot)

**Status:** ready-for-agent

- [ ] A new enemy kind with more health than a grunt and armor that cuts incoming damage to a small fraction while intact
- [ ] The Support/Tank stun shot breaks the armor of every armored enemy it hits; broken armor takes full damage and comes back after a few seconds
- [ ] Armored, broken and stunned states are visibly different in the view
- [ ] The practice Level's later waves mix in armored enemies, scaled by Party size
- [ ] Seam 1 tests cover armor-break then blast (blast before the break does little, after it does full damage), armor coming back, and Party-size scaling with the new kind; first numbers go in `tuning.gd`
