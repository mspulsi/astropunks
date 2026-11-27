# 14: Downed and revive

**What to build:** A player at zero health is Downed instead of out for good, and a teammate revives them by standing next to them for a few seconds. A Downed player who is not revived in time bleeds out and is out of the Level. In a 2-player Party the survivor chooses between reviving their partner and finishing the Fight, and a Downed partner auto-revives when the Fight ends. All Downed still fails the Level.

**Blocked by:** 10 (Milestone 0 on an iPhone and the Mac)

**Status:** done

**Decided (2026-11-24):** the bleed-out time is simply how long teammates have to revive a Downed player. A player who bleeds out stays out; there is no auto-revive at the next Breather. First revive and bleed-out times are still to be picked (suggested: 3 s revive, 15 s bleed-out) and tuned in playtesting.

- [x] A Downed player cannot move, attack or use their ability, and shows a bleed-out timer to everyone
- [x] A standing teammate within revive range for the revive time brings them back at partial health; moving away cancels the revive, and progress is shown
- [x] Enemies ignore Downed players
- [x] Bleed-out behaves as decided above: once the bleed-out time runs out the player is out, with no auto-revive at the next Breather
- [x] In a 2-player Party, a Downed player auto-revives when the current Fight ends
- [x] Every player Downed (or bled out) at once still fails the Level
- [x] Seam 1 tests cover revive, cancelled revive, bleed-out, the 2-player auto-revive at the end of a Fight, and all-Downed failure; first numbers go in `tuning.gd`

## Comments

- 2026-11-26: Done. Played on the iPhone 15 against the Mac Host with the Support/Tank demo bot reviving; the first numbers felt right, so nothing was retuned.
  - **Numbers (`Tuning.REVIVE`):** revive range 70 (center to center), revive time 3 s, back at 40% of max health, bleed-out 15 s.
  - **Revive:** one standing teammate within range is enough (more do not speed it up). Moving out of range cancels it and the next revive starts over. The bleed-out timer pauses while a revive is under way, so a revive started with a second left can still finish.
  - **Bleed-out (as decided 2026-11-24):** when the timer runs out the player is out for the rest of the Level; they cannot be revived and do not come back at a Breather.
  - **2-player Party:** a Downed partner who has not bled out gets up at 40% when a Fight ends (spec story 59 kept; the user did not rule it out).
  - **Failing:** every player Downed or bled out fails the Level, as before.
  - **Snapshot:** each player carries `bleed_left`, `revive_progress` (0..1) and `out`; events `revived` and `bled_out`. A Party entry with `health: 0` starts Downed with a full bleed-out timer.
  - **Visuals:** a dashed circle shows the revive range, a red ring drains with the bleed-out (blinking in the last 5 s), a white arc fills during a revive; a bled-out player fades. The HUD shows "DOWNED · a teammate must stand by you · N s", "Being revived… N%" or "You bled out. Cheer the Party on!".
  - **Demo bot:** any bot goes and stands by a Downed teammate until they are up.
  - **Tests:** 12 in `tests/test_revive.gd`, mutation-checked (9 mutations caught, after tightening two checks so a wrong revive of a bled-out player is caught).
