# 07: Playable single-device Level

**What to build:** A landscape Level scene you can actually play on one device against grunts. The left stick moves, the right stick aims and attacks, and one button fires the auto-aimed ability. The view is centered on the player's own character and shows a health bar, using the simulation from ticket 06 as the Host. It is reachable from the shell, and finishing or failing returns to Home.

**Blocked by:** 06 (Headless Damager-vs-grunt simulation)

**Status:** done

- [x] A debug entry in the shell starts a single-device Level and switches the display to landscape
- [x] Touch (and mouse on desktop) controls drive a left move stick, a right aim and attack stick, and one ability button
- [x] The camera stays centered on the player's character
- [x] Grunts spawn in waves, chase the player, and can be killed
- [x] The player's health is visible, and becoming Downed with no teammate ends the Level as failed
- [x] Clearing the waves ends the Level as won
- [x] Ending a Level returns to Home in portrait
- [x] The simulation is driven only through its input and snapshot interface, so tests from ticket 06 still pass unchanged

## Comments

- 2026-11-19: Done. Played on an iPhone 15 and confirmed working. The Level is `game/level/` (`level.gd` screen and Host loop, `world_view.gd` rendering with interpolation and an area-based camera, `touch_controls.gd` twin-stick multi-touch). The simulation gained a right-stick `attack` input (a hitscan shot; kept separate from `aim` so the ticket 06 tests run unchanged), waves with Party-size scaling, Breathers, an arena, a won/failed outcome, and `shot`/`killed`/`wave` events; 15 new tests are in `tests/test_level.gd`. Entry points: Home → Practice solo, and Host Lobby → Start Level. Also added for the HW frontend milestone: S12 Player Lobby, the S18 end screen, iPad support (iPhone + iPad device family, tablet canvas size, centered content column, two-column Host Lobby) and portrait/landscape switching. Developer aids: `-- --screen=<name> [--demo] [--capture=<png> --after=<s>]`, where `--demo` has a bot play the Level. The iOS Simulator can't run on Apple Silicon because Godot's prebuilt simulator engine is x86_64 only and the iOS 27 simulator is arm64 only; the iPad build was checked on the Mac (Designed for iPad). Breathers are a timed pause for now; Role swap at Breathers comes in Milestone 1.
