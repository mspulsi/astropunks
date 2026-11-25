# 16: Full-length Level with Checkpoints

**What to build:** A real Level of roughly 10-20 minutes: several Fights mixing grunts and armored enemies, separated by Breathers that act as Checkpoints. When the Level fails, the Party restarts from the last Checkpoint Breather instead of from the beginning, with the Party's Roles kept. Short Levels (such as practice) still restart from the start.

**Blocked by:** 13 (Armored enemy and armor-break), 14 (Downed and revive)

**Status:** ready-for-agent

- [ ] A new Level definition with enough Fights to land in the 10-20 minute range for a typical Party
- [ ] A Level definition marks which Breathers are Checkpoints
- [ ] On failure the Party sees "Retry from Checkpoint" (or "Retry" on short Levels), and the Host restarts the Simulation from that Checkpoint's state with everyone standing at full health
- [ ] Restarting keeps the same Party; no one can join mid-Level
- [ ] The Level end screen and HUD say which Checkpoint the Party is on
- [ ] Seam 1 tests cover saving a Checkpoint, restarting from it (wave number, Party, Roles), and short Levels restarting from the beginning
