# 17: Restart from a mirrored Checkpoint after Host loss

**What to build:** When the Host's phone drops, the Level fails for everyone (ADR 0001), but the Party can pick it back up. Every client keeps a copy of the latest Checkpoint state, so any remaining phone can become the new Host and restart from that Checkpoint, and the others join it.

**Blocked by:** 26 (Beacons and Checkpoints)

**Status:** ready-for-agent

**Needs from the human:** a second device for each check (the Mac counts), and three for the "any phone can host" check if possible.

- [ ] The Host sends the Checkpoint state reliably to every client each time a Checkpoint is saved at a Beacon
- [ ] After Host loss, each remaining player sees "Host left" with options to host the restart or wait to join
- [ ] The player who hosts restarts the Level from the mirrored Checkpoint, and the others join it at the same address flow as the Lobby (Join Code or the LAN test screen until ticket 19 lands)
- [ ] The restarted Party is the players who rejoined; the Level scales to the new Party size
- [ ] Without any Checkpoint yet, the restart starts the Level from the beginning
- [ ] A test covers the Checkpoint state surviving the network round trip and restarting a Simulation from it
