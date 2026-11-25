# 19: Lobby with a Join Code on the local network

**What to build:** The real Lobby replaces the LAN test screen. The Host creates a Lobby and shows a short Join Code; other phones on the same Wi-Fi find it by typing the code, without typing an address. The Lobby shows each player's display name and chosen Role, players mark themselves ready, and the Host starts once everyone is ready. The active Loadout's Role is applied on join. BLE discovery and proximity checks come later (ticket 21).

**Blocked by:** 11 (Role choice and the Support/Tank stun shot)

**Status:** ready-for-agent

**Needs from the human:** a second device on the same Wi-Fi to check discovery.

- [ ] Hosting creates a Lobby with a random 4-character Join Code shown large on the Host screen
- [ ] A joining phone types the code and finds the matching Host on the local network (for example by a UDP broadcast query answered by the Host), then connects without typing an address
- [ ] A wrong code or no Host found gives a clear message and the chance to retry
- [ ] Every player in the Lobby sees the Party: display names from their Profiles, Roles, and ready state; Role changes show up for everyone
- [ ] The Host's Start is only enabled when every player is ready; the Party size locks at Start
- [ ] Players can leave the Lobby before Start, and the Host closing the Lobby sends everyone back with a message
- [ ] Display names are shown on the characters in the Level instead of "Player 2"
- [ ] The Lobby screens replace the placeholder S10-S12 screens and the LAN test screen moves behind a debug-only entry
- [ ] Tests cover Join Code lookup on localhost and the ready/start rules
