# 07: Playable single-device Level

**What to build:** A landscape Level scene you can actually play on one device against grunts. The left stick moves, the right stick aims and attacks, and one button fires the auto-aimed ability. The view is centered on the player's own character and shows a health bar, using the simulation from ticket 06 as the Host. It is reachable from the shell, and finishing or failing returns to Home.

**Blocked by:** 06 (Headless Damager-vs-grunt simulation)

**Status:** ready-for-agent

- [ ] A debug entry in the shell starts a single-device Level and switches the display to landscape
- [ ] Touch (and mouse on desktop) controls drive a left move stick, a right aim and attack stick, and one ability button
- [ ] The camera stays centered on the player's character
- [ ] Grunts spawn in waves, chase the player, and can be killed
- [ ] The player's health is visible, and becoming Downed with no teammate ends the Level as failed
- [ ] Clearing the waves ends the Level as won
- [ ] Ending a Level returns to Home in portrait
- [ ] The simulation is driven only through its input and snapshot interface, so tests from ticket 06 still pass unchanged
