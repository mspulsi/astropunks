# 14: Downed and revive

**What to build:** A player at zero health is Downed instead of out for good, and a teammate revives them by standing next to them for a few seconds. A Downed player who is not revived in time bleeds out and is out of the Level. In a 2-player Party the survivor chooses between reviving their partner and finishing the Fight, and a Downed partner auto-revives when the Fight ends. All Downed still fails the Level.

**Blocked by:** 10 (Milestone 0 on an iPhone and the Mac)

**Status:** ready-for-agent

**Decided (2026-11-24):** the bleed-out time is simply how long teammates have to revive a Downed player. A player who bleeds out stays out; there is no auto-revive at the next Breather. First revive and bleed-out times are still to be picked (suggested: 3 s revive, 15 s bleed-out) and tuned in playtesting.

- [ ] A Downed player cannot move, attack or use their ability, and shows a bleed-out timer to everyone
- [ ] A standing teammate within revive range for the revive time brings them back at partial health; moving away cancels the revive, and progress is shown
- [ ] Enemies ignore Downed players
- [ ] Bleed-out behaves as decided above: once the bleed-out time runs out the player is out, with no auto-revive at the next Breather
- [ ] In a 2-player Party, a Downed player auto-revives when the current Fight ends
- [ ] Every player Downed (or bled out) at once still fails the Level
- [ ] Seam 1 tests cover revive, cancelled revive, bleed-out, the 2-player auto-revive at the end of a Fight, and all-Downed failure; first numbers go in `tuning.gd`
