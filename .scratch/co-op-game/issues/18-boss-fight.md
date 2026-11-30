# 18: Boss Fight

**What to build:** The Level ends in a boss Area whose boss Fight that needs the whole Party working together: armor phases that only open after a Support/Tank break, attacks that punish standing in one clump or spreading too far, and adds (grunts) that pull attention. It's the climax and the hardest thing in Milestone 1.

**Blocked by:** 24 (Enemies wait in their Areas and wake on sight)

**Status:** done

**Needs from the human:** playtesting it.

**Design (decided with the user, 2026-11-29):** "the Warden", in the Boss Arena. Armor phases rather than constant armor ("I don't want things to be overly dependent on just one class/the tank"): phase 1 (100-70% health) armored, a stun breaks it briefly; phase 2 (70-40%) exposed but more aggressive; phase 3 (40-0%) armored again and fastest. Attacks: a ring of short-range shots fired outward every couple of seconds most of the time, so players can't just run over it; a slam on the spot where most players stand together, marked on the ground first; and, from phase 2, a charge along a line marked on the ground toward a player. Grunts are called in at each phase change. Health and adds scale with Party size.

- [x] A boss enemy with large health, phases, and armor that must be broken during each phase (changed with the user: armor phases, armored in phases 1 and 3 and exposed in phase 2)
- [x] At least two telegraphed attacks drawn on the ground before they land, so players can dodge
- [x] Boss health is shown to every player during the Fight
- [x] Health and add count scale with Party size
- [x] The boss waits in its own Area and wakes like other enemies; beating it wins the Level (a test map with a boss Area is enough here; the full Level is ticket 27)
- [x] Seam 1 tests cover phases, armor gating damage, the telegraph-then-hit timing and Party-size scaling

## Comments

- 2026-11-29: Done. Played on the iPhone 15; the user: "it works for now, we can tune later if needed". First numbers kept.
  - **The Warden (`ENEMIES.warden`, `BOSS` in `tuning.gd`):** 2400 health plus 60% per extra player, speed 70, radius 44, sight 420. Waits in the Boss Arena and wakes like other enemies; stuns break its armor but never freeze it.
  - **Phases by health:** 1 (above 70%) armored (20% damage, a stun breaks it for 4 s); 2 (70-40%) exposed, calls in 3 grunts (+1 per extra player); 3 (below 40%) armored again, calls in 4 grunts (+1 per extra player). Each phase speeds up its attacks.
  - **Attacks:** a ring of 14 short-range shots (reach 200, 8 damage) after a body flash, every 2.2 / 1.8 / 1.5 s; a slam marked on the ground where the most players stand within 160 of each other, landing 1.3 s later (radius 120, 35 damage), every 6 / 5 / 4.5 s; from phase 2, a charge marked as a line toward a player for 1 s, then a dash (speed 650, up to 560, stopping at rock) hitting each player in the way once for 30, every 6.5 / 5 s.
  - **Snapshots:** enemies carry `boss`, `phase` and `telegraph` (the charge line); a `slam` projectile kind; events `boss_phase` and `charge_hit`. A Host command `damage_enemy(id, amount)` (for scripting and tests) joins `spawn_enemy`.
  - **View and HUD:** a large plum body with its armor ring in armored phases; the slam as a red circle filling; the charge as a pulsing red band with an arrowhead; "The Warden" and a health bar at the top for every player while it is awake.
  - **Outpost:** the Boss Arena's stand-in group is now the Warden alone.
  - **Tests:** 10 in `tests/test_boss.gd`, mutation-checked (the slam test lists the lone player first, and the charge test checks the damage taken).
  - **Note for later (ticket 32):** the user doesn't want the harder enemies to depend too much on the Support/Tank.
