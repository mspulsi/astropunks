# 25: Line of sight for players

**What to build:** Each player sees only what their own character could see (spec story 47). Solid Barriers cast shadows that hide the ground and enemies behind them. Areas nobody has seen yet are dark until discovered, and terrain once seen stays drawn but dimmed. Players inside Cover still see out, perhaps over a shorter distance. This turns calling out what you see into part of the game.

**Blocked by:** 16 (A hand-built map with Areas and Barriers)

**ON HOLD (2026-11-29):** built and tried on the phone, then switched off at the user's request. Rock and the map's edge casting shadows and hiding enemies behind them was "an interesting idea" and "cool", but the user isn't sure it's wanted, so it waits for further consideration. Blacking out unexplored ground was dropped outright: "it just isn't necessary when the distance you can see is already restricted by the phone size/zoom"; it belongs to a minimap that uncovers places as they're discovered (spec Further Notes). The code stays: `level/sight.gd` (tested in `tests/test_sight.gd`) and the drawing in `level/world_view.gd` behind `LINE_OF_SIGHT` (false).

**Status:** needs-info

**Needs from the human:** playtesting on the phone for frame rate and for how dark the hidden parts should be; whether being in Cover shortens your own view.

- [ ] Each phone draws its own player's line of sight: Solid Barriers cast shadows; Gap and Cover do not block it
- [ ] Enemies outside the local player's sight are not drawn; teammates are always drawn (you know where your friends are)
- [ ] Undiscovered parts of the map are dark; terrain this player has seen stays drawn, dimmed when out of sight
- [ ] Hiding is done on the client only and documented as a convenience, not anti-cheat (ADR 0006)
- [ ] Holds a smooth frame rate on the iPhone 15 with the test map
- [ ] Headless tests cover the visibility query the view uses (what a point can see past Solid, Gap and Cover)

## Comments

- 2026-11-29: Built and played on the iPhone 15, then put on hold (see the note at the top). What exists: `level/sight.gd` computes the visible area from a point (rays to nearby corners plus 72 spread rays, cut at Solid Barriers and the ground's edge; water and plants don't block) in about 0.6 ms on the Mac, and `can_see(a, b)`; the view dimmed everything outside it with non-overlapping shadows and skipped drawing enemies out of sight (teammates, projectiles and lob markers always drawn). Turning `LINE_OF_SIGHT` on in `level/world_view.gd` brings that back. The explored-ground memory was removed.
