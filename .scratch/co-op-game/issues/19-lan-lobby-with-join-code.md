# 19: Lobby with a Join Code on the local network

**What to build:** The real Lobby replaces the LAN test screen. The Host creates a Lobby and shows a short Join Code; other phones on the same Wi-Fi find it by typing the code, without typing an address. The Lobby shows each player's display name and chosen Role, players mark themselves ready, and the Host starts once everyone is ready. The active Loadout's Role is applied on join. BLE discovery and proximity checks come later (ticket 21).

**Blocked by:** 11 (Role choice and the Support/Tank stun shot)

**Status:** done

**Needs from the human:** a second device on the same Wi-Fi to check discovery.

- [x] Hosting creates a Lobby with a random 4-character Join Code shown large on the Host screen
- [x] A joining phone types the code and finds the matching Host on the local network (a sweep of direct UDP queries rather than a broadcast, see Comments), then connects without typing an address
- [x] A wrong code or no Host found gives a clear message and the chance to retry
- [x] Every player in the Lobby sees the Party: display names from their Profiles, Roles, and ready state; Role changes show up for everyone
- [x] The Host's Start is only enabled when every player is ready; the Party size locks at Start
- [x] Players can leave the Lobby before Start, and the Host closing the Lobby sends everyone back with a message
- [x] Display names are shown on the characters in the Level instead of "Player 2"
- [x] The Lobby screens replace the placeholder S10-S12 screens and the LAN test screen moves behind a debug-only entry
- [x] Tests cover Join Code lookup on localhost and the ready/start rules

## Comments

- 2026-11-29: Done. Played on the iPhone 15 joining the Mac Host by its code; the user: "it's good".
  - **Finding a Host:** a Host started with a Join Code answers `find` queries on UDP port 24681 with its game port, name and player count, until the Level starts. A joining phone asks every address on its local /24 subnet (and 127.0.0.1) directly, re-asking every 0.7 s for up to 3 s. iOS does not let apps send broadcast or multicast packets without Apple's multicast entitlement, so it is a sweep of unicast queries; it covers home Wi-Fi and phone hotspots, but not larger networks (the debug LAN test screen still takes a typed address).
  - **Join Codes:** 4 characters from an alphabet without 0/O and 1/I (`NetSession.CODE_ALPHABET`); typed codes are upper-cased.
  - **Lobby list:** clients send their name, Role and ready state (`me` message; the old `role` message still works); the Host keeps the Party list (`lobby()`: the Host first and always ready, then clients in join order) and sends it to everyone on every change (`lobby_changed`). `all_ready()` gates Start; the Host may also start alone. The Party locks at Start (as before).
  - **Screens:** Host Lobby (the code large, Role and Level pickers with Outpost the default, the Party with names, Roles and ready, Start); Join (code box, clear messages for a bad code, no game found, or a failed connection); Player Lobby (the Party, Role picker, a Ready toggle, Leave). Closing the Host Lobby sends players back to Join with "The Host closed the game"; leaving drops a player from the list.
  - **In the Level:** the Party sent at Start carries names, drawn under the other players' characters. "Play again" after a Lobby game reopens a Lobby (the Host gets a new code; players go back to Join).
  - **Home:** Host and Join go straight to their screens. The "Before we start" placeholder pre-prompt was removed at the user's request (the iOS popup on the first Host or Join is enough); ticket 20 is rescoped to help when access is denied, and spec story 35 is dropped. The LAN test screen is labelled "LAN test (debug)" and shown only in debug builds.
  - **Developer aid:** `-- --screen=lobby_host --code=TEST` hosts with that code, and `-- --screen=join --code=TEST` joins it on its own.
  - **Known, by design for now:** a player who leaves mid-Level leaves their character standing (ticket 22), and the Host leaving ends the Level (ADR 0001; restart in ticket 17).
  - **Tests:** 7 in `tests/test_lobby.gd` (code format, finding by code, a wrong code, a started Host not answering, the Party list with names, Roles and ready reaching everyone, the ready rule, leaving). The 13 existing network tests still pass.
