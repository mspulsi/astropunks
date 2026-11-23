# Milestone 0 playtest (ticket 10)

**Date:** 2026-11-23
**Setup:** Mac (M3 Pro) as Host, iPhone 15 as client, same home Wi-Fi, LAN test screen with a typed address. Two players, both Damagers, practice Level (3 waves; 5, 7 and 10 grunts with two players). Several full Levels, both won and lost, including the Host leaving mid-Level.

## Control feel on the phone

- Movement speed (220) and the stick layout felt right; no changes asked for.
- **The shot was too thin.** It was effectively a line that hit only if it crossed a grunt's 14-unit body, so it demanded very exact aim, which was annoying. **Changed:** attacks now have a `width`. A grunt is hit if its body comes within half the width of the line. 28 was better but still a bit tight, so it is now 36: a grunt counts as hit within 18 units of the line, about 2.3 times as wide a target as before.
- The Blast button and its auto-aim were fine.
- **Shot and aim visuals:** the first versions were a long thin gray aim line and a full-length band for the shot, and they were disliked. **Changed:** the aim guide is now a short band as wide as the shot that fades out. The shot is a quick tracer that flies to the target, with a spark on hit. Both were liked.

## Networking

| Measure (phone, end of Level) | Value |
| --- | --- |
| Average ping to the Host | 25 ms |
| Snapshots lost | 0.4% |
| Playback stalls | 8 ticks (about 0.27 s total over the Level) |

- No noticeable lag, either for the player's own input or the other player and grunts.
- No dropped connections. When the Host tapped Leave mid-Level, the phone showed "The Host left" and failed the Level, as ADR 0001 says.
- Snapshots are compressed into one UDP packet (ticket 08). The 2-tick playback buffer absorbs normal Wi-Fi jitter, so it stays as it is for now.

## First tuning values

These are kept as they were, and confirmed as a baseline. They live in `game/sim/tuning.gd`.

| What | Value |
| --- | --- |
| Damager health | 100 |
| Damager speed | 220 units/s |
| Damager shot | 20 damage every 0.25 s, range 450, **width 36 (new)** |
| Blast | 60 damage, radius 120, range 400, cooldown 3 s, auto-aimed at the nearest enemy |
| Grunt | 100 health, speed 120, radius 14, 10 contact damage per second |
| Practice Level | 3 waves (3, 5, 8 grunts, +2 per extra player), 6 s Breathers, 2400×1600 arena |

**Difficulty:** far too easy for the game as imagined, but fine for a test Level. Grunts should stay what they are now: the easiest starter enemy, fodder around tougher ones. The challenge in Milestone 1 should come from new enemy types, the boss and Role interdependence, not from making grunts tougher.

## What Milestone 1 needs next

These are in a sensible build order and ready to slice into tickets. Each simulation item gets seam 1 tests.

1. **Role abilities.** Support/Tank: a wide armor-break and stun shot, with high health. Healer/Enhancer: a heal or buff zone, and fragile. Role choice in the LAN test screen until the Lobby exists. The shot width already applies to every Role.
2. **Armored enemy.** Blasts and shots do little until a Support/Tank breaks its armor. This makes "armor-break, then blast" the first real teamwork. This is where difficulty starts.
3. **Downed and revive.** A teammate revives a Downed player by standing near them. Bleed-out timing, the 2-player survivor choice, and auto-revive when the phase ends in a 2-player Party. All-Downed already fails the Level.
4. **A longer Level with Checkpoints.** More waves mixing grunts and armored enemies, aiming for the spec's 10–20 minutes. Checkpoint state is mirrored to clients, and the Level restarts from the last Checkpoint Breather on failure or Host loss (ADR 0001).
5. **Boss Fight.** It ends the Level and needs the whole Party: armor phases, plus something that punishes standing together or splitting up.
6. **Role swap at Breathers, and a private message for each player.** Today every player sees the same message.
7. **Proximity Lobby with a Join Code.** This replaces the LAN test screen. It needs the BLE spike (ticket 09) and a second iPhone first. The Loadout is applied on join.
8. **Smaller items from this test:**
   - If a Party of 10 makes snapshots bigger than one packet, switch to a compact snapshot format.
   - Show other players' names instead of "Player 2".
   - Consider a soft aim assist only if the wider shot still feels too exact.

Course work that isn't gameplay and is still open: ticket 04 (Level Results) and ticket 05 (README and grader hand-off).
