# 22: A player leaving mid-Level

**What to build:** When a client drops out mid-Level (out of range, app closed, phone died), everyone gets a popup and the Party chooses: pause and wait for them to come back, or continue without them. A player who comes back while the Party is waiting rejoins their own character. Today the leaver's character just stands there.

**Blocked by:** 19 (Lobby with a Join Code on the local network)

**Status:** done

**Needs from the human:** two or more devices to walk out of range or close the app.

- [x] When a client is lost, the Host pauses the Simulation and every player sees who left with "Wait" and "Continue without them"
- [x] The Host decides (with the Party talking it over in person); the choice is shown to everyone
- [x] While waiting, the lost player can rejoin and gets their own character back; the Level resumes
- [x] Continuing removes the player's character from the Level; the Party size used for scaling stays as it was at Start
- [x] Tests cover pause, rejoin restoring the same player, and continuing without them

## Comments

- 2026-11-29: Done. Played on the iPhone 15 against the Mac Host: Wi-Fi off and on, closing and reopening the app, and continuing without them. The user: "it's good".
  - **Host:** when a player drops out mid-Level (`NetSession.player_lost`), the Simulation pauses and the Host sees "{name} left the game" with Wait and Continue without them; every client sees the Host deciding, then waiting (`send_party_state` / `party_state_changed`).
  - **Wait:** the Host lets lost players back in (`allow_rejoin`). A phone that still has the app open reconnects on its own as its player (`rejoin`); a phone whose app was closed comes back through Join a game, since the Host answers its Join Code again while waiting and gives a newcomer the lost player with their name, or the only lost player. The Host's inputs are mapped from the new connection to the old player id, so the player gets their own character back. The game resumes when everyone is back; the Host can still choose Continue while waiting.
  - **Continue:** the character is removed (`Simulation.remove_player`) and nobody can get back in. Difficulty keeps scaling to the Party at the start (waves and groups use `_party_size`).
  - **A dropped client:** on losing the Host it tries to rejoin; if it can't, it shows "Couldn't reach the Host" with Try again and Leave. When the Host itself left, every try fails and Leave ends the Level as before (ADR 0001).
  - **Playtest fixes:** the rejoined phone came back sideways (the old Level screen turned the app back to portrait after the new one turned it to landscape; a replaced screen no longer does); and a rejoining phone ran the 3-2-1 countdown while the Host played on (starts that put a phone back into a Level under way are marked as rejoins and skip the countdown).
  - **Also fixed during the work:** mid-Level, the Host briefly disconnected players who had never left when they sent their details; original Party members are now always known.
  - **Tests:** 8 in `tests/test_leave.gd` (removing a character, scaling to the starting Party, failing when only Downed players are left, the lost-player report, rejoining while waiting with inputs mapped, no way back in after continuing, no taking over a connected player, and getting back in through Join a game with a different name), mutation-checked after tightening two of them.
