# 08: Two instances synced over ENet

**What to build:** A second player. One game instance acts as the Host running the simulation, and another joins it over ENet at a hardcoded address (no Lobby, no discovery yet). Both players move and shoot in the same Level and see each other and the grunts in sync. It is demonstrated with two instances on one computer, and the same build also works between a Mac and an iPhone on the same Wi-Fi.

**Blocked by:** 07 (Playable single-device Level)

**Status:** ready-for-agent

- [ ] A debug action starts a Host, and a second instance can join it at a hardcoded address
- [ ] The client sends only inputs to the Host, and the Host sends state snapshots back to every client
- [ ] Both players see each other's characters moving and the same grunts, with each view centered on its own player
- [ ] A shot or blast from either player damages grunts for both
- [ ] A client that disconnects leaves the Host running, and the Host dropping fails the Level on the client without a crash (ADR 0001)
- [ ] The Party size is the number of connected players when the Level starts and stays fixed
- [ ] The two-instance setup is documented (including how to run two copies from the editor)
- [ ] Simulation tests still pass, because networking sits outside the simulation
