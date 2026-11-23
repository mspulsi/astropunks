# 08: Two instances synced over ENet

**What to build:** A second player. One game instance acts as the Host running the simulation, and another joins it over ENet at a hardcoded address (no Lobby, no discovery yet). Both players move and shoot in the same Level and see each other and the grunts in sync. It is demonstrated with two instances on one computer, and the same build also works between a Mac and an iPhone on the same Wi-Fi.

**Blocked by:** 07 (Playable single-device Level)

**Status:** done

- [x] A debug action starts a Host, and a second instance can join it at a hardcoded address
- [x] The client sends only inputs to the Host, and the Host sends state snapshots back to every client
- [x] Both players see each other's characters moving and the same grunts, with each view centered on its own player
- [x] A shot or blast from either player damages grunts for both
- [x] A client that disconnects leaves the Host running, and the Host dropping fails the Level on the client without a crash (ADR 0001)
- [x] The Party size is the number of connected players when the Level starts and stays fixed
- [x] The two-instance setup is documented (including how to run two copies from the editor)
- [x] Simulation tests still pass, because networking sits outside the simulation

## Comments

- 2026-11-23: Done. Played between the Mac (Host) and an iPhone 15 over Wi-Fi. The two players saw each other and the same grunts, and when the Host left mid-Level the phone showed "The Host left". The link is `game/net/net_session.gd` (`NetSession`, autoloaded as `Net`). It works directly on top of `ENetMultiplayerPeer` with no RPCs, and the Host is player 1.
  - Clients send only input, unreliable-ordered at 30 Hz. Ability presses are sent as a running count, so a press survives a lost packet.
  - The Host sends snapshots unreliable-ordered. Start, welcome and end messages go reliably. Every message is var_to_bytes, DEFLATE-compressed, behind a marker byte, so anything else is ignored. The first unfragmented snapshots were over the 1392-byte MTU and got lost; with compression, 4 players and 30 grunts fit in one packet.
  - A join only counts once the Host's welcome arrives. Late joiners are refused after Start. The ENet timeout is 2–4 s, and a join that hasn't connected gives up after 5 s.
  - `level/level.gd` now has three modes: solo, host and client. The client plays back snapshots 2 ticks behind and skips ahead when more than 4 are waiting.
  - A client that leaves just stands still and the Level goes on. If the Host is lost, the Level fails on the client (ADR 0001).
  - The debug Lobby is `screens/lan_test.gd` (Home → LAN test). The flags `-- --host [--autostart] [--demo]` and `-- --join=<ip>` run two instances.
  - The setup, including running two copies from the editor, is in `docs/lan-test.md`. The iOS preset needs `NSLocalNetworkUsageDescription` in Additional Plist Content; see `docs/ios-device-install.md`.
  - 11 tests in `tests/test_net.gd` run a Host and clients over localhost in one process. The simulation tests are unchanged and still pass.
