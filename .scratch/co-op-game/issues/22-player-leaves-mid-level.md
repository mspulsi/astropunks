# 22: A player leaving mid-Level

**What to build:** When a client drops out mid-Level (out of range, app closed, phone died), everyone gets a popup and the Party chooses: pause and wait for them to come back, or continue without them. A player who comes back while the Party is waiting rejoins their own character. Today the leaver's character just stands there.

**Blocked by:** 19 (Lobby with a Join Code on the local network)

**Status:** ready-for-agent

**Needs from the human:** two or more devices to walk out of range or close the app.

- [ ] When a client is lost, the Host pauses the Simulation and every player sees who left with "Wait" and "Continue without them"
- [ ] The Host decides (with the Party talking it over in person); the choice is shown to everyone
- [ ] While waiting, the lost player can rejoin and gets their own character back; the Level resumes
- [ ] Continuing removes the player's character from the Level; the Party size used for scaling stays as it was at Start
- [ ] Tests cover pause, rejoin restoring the same player, and continuing without them
