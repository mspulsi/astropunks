# 25: Line of sight for players

**What to build:** Each player sees only what their own character could see (spec story 47). Solid Barriers cast shadows that hide the ground and enemies behind them. Areas nobody has seen yet are dark until discovered, and terrain once seen stays drawn but dimmed. Players inside Cover still see out, perhaps over a shorter distance. This turns calling out what you see into part of the game.

**Blocked by:** 16 (A hand-built map with Areas and Barriers)

**Status:** ready-for-agent

**Needs from the human:** playtesting on the phone for frame rate and for how dark the hidden parts should be; whether being in Cover shortens your own view.

- [ ] Each phone draws its own player's line of sight: Solid Barriers cast shadows; Gap and Cover do not block it
- [ ] Enemies outside the local player's sight are not drawn; teammates are always drawn (you know where your friends are)
- [ ] Undiscovered parts of the map are dark; terrain this player has seen stays drawn, dimmed when out of sight
- [ ] Hiding is done on the client only and documented as a convenience, not anti-cheat (ADR 0006)
- [ ] Holds a smooth frame rate on the iPhone 15 with the test map
- [ ] Headless tests cover the visibility query the view uses (what a point can see past Solid, Gap and Cover)
