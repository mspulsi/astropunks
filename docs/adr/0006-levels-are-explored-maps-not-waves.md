# Levels are explored maps, not waves

A Level is a hand-built map of Areas that the Party explores freely, not one arena where waves of enemies spawn. Each Area is a shaped piece of ground with a style (open ground, station interior, forest, arena), and the map is the Areas joined together, so a Level is a progression of distinguishable places with an organic outline, not a rectangle divided by rocks. The edge of the ground works like a Solid Barrier. Enemies are placed in Areas and wake when they see a player. Fights and Breathers come from where the Party goes and what it wakes, not from a fixed schedule. Checkpoints and Role swaps happen at Beacons on the map. Routes branch, and nothing keeps the Party together except the map's design. Barriers come in three kinds (Solid, Gap, Cover). True line of sight for players (shadows behind rock) was built and is on hold (ticket 25, 2026-11-29); the limited view comes from the phone-sized zoom.

We chose this because "here comes the next wave" gets flat fast, and the in-person premise is strongest when players spread out, scout and call out what they see. Waves would also have made the limited view (spec story 47) and split objectives pointless.

## Considered options

- **Waves in one arena (Milestone 0 and the practice Level):** simplest, but the map never changes.
- **A linear chain of rooms that lock until cleared:** gives progression but no exploration, and keeps the Party together by force.
- **Generated maps:** more replay, but harder to tune. Maps are hand-built for now, and generation can come later.

## Consequences

- The simulation gains collision against Barriers, line-of-sight queries and enemy path-finding. All of it must stay headless and testable through seam 1.
- Line of sight, if it comes back, is a rendering cost on phones. Hiding enemies from a player would be done on the client and be a convenience, not anti-cheat: snapshots still carry enemies the player cannot see.
- Larger maps mean more enemies. Snapshots may need to carry only the enemies near any player to stay within one UDP packet (see the ticket 10 note on a compact snapshot format).
- A Checkpoint must record which Areas were cleared and which Beacon was used, not a wave number. ADR 0001 (restart from the last Checkpoint on Host loss) still holds.
- The practice Level stays an arena with waves, for quick tests and solo practice.
