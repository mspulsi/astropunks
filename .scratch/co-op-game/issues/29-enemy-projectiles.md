# 29: Enemies attack with projectiles

**What to build:** Enemies stop hurting players by touch and shoot instead, so a Fight is about dodging and positioning, not just walking away. Grunts spit a short, slow glob once close; armored enemies lob a heavier shot at where a player stands, with a small splash. Every attack is telegraphed (a short wind-up) so it can be dodged on a phone. Projectiles are real things in the simulation: they fly, stop at Solid Barriers and the map's edge, and pass over Gap and Cover. This is the groundwork for later enemies whose shots differ in reach, speed and path (ticket 32).

**Blocked by:** 16 (A hand-built map with Areas and Barriers)

**Status:** done

**Needs from the human:** playtesting the grunt's and armored enemy's attacks on the phone (reach, speed, wind-up, damage).

- [x] Projectiles are simulation entities, carried in snapshots with their kind and position; they hit standing players (not Downed ones), never other enemies; straight shots stop at Solid Barriers and the map's edge but fly over Gap and Cover, while lobs arc over everything to their marked spot
- [x] Grunt: chases to a short distance, winds up briefly (visible), then spits a slow, short-reach glob in a straight line at its target; no more contact damage
- [x] Armored: winds up, then lobs a shot that lands where its target stood when it fired, after a short flight; the landing spot is marked on the ground during the flight, and the splash hurts every standing player inside it
- [x] An enemy only fires with a clear line to its target; a stunned enemy does not fire, and a stun during a wind-up cancels the shot
- [x] The view draws the wind-up, the glob in flight, the lob with its landing marker and splash, and a hit
- [x] First numbers in `tuning.gd` (per enemy: reach, wind-up, projectile speed or flight time, damage, splash, fire interval)
- [x] Seam 1 tests cover the wind-up then hit timing, dodging (a player who moves away is missed), projectiles stopping at Solid and crossing Gap, the lob landing at the marked spot with its splash, stun cancelling a wind-up, and no damage on contact

## Comments

- 2026-11-27: Done. Played on the iPhone 15; the user: "that's much better". The first numbers were kept.
  - **Why:** grunts were "really no challenge at all" with contact damage. Enemies now shoot, and contact does nothing.
  - **Grunt (`spit`):** closes to 100, and within 160 with a clear line winds up for 0.45 s, then spits a glob (speed 320, radius 8, 10 damage) straight at where the target is; it can fire again 1.6 s later. The glob ends 40 units past its reach, at Solid Barriers or the map's edge, or on hitting the first standing player; it flies over Gap, Cover and Downed players.
  - **Armored (`lob`):** keeps 180 away, and within 300 winds up for 0.6 s, then lobs a shot that arcs over everything for 0.9 s to where the target stood (no farther than its reach) and splashes 20 damage on every standing player within 55 of that spot; it can fire again 2.6 s later.
  - **Rules:** no wind-up without a clear line; a target who gets behind rock during the wind-up is not shot; a stun cancels a wind-up, and stunned enemies do not fire; enemies stand still while winding up.
  - **Snapshot:** a `projectiles` list (`id`, `kind`, `position`, and for lobs `to`, `progress`, `splash`), `winding` on each enemy, and events `enemy_fire`, `player_hit`, `splash` and `fizzle`. Player damage goes through one `_hurt_player` (Downed handling included).
  - **Visuals:** a pulsing yellow ring and "!" while winding up; acid-yellow globs; lobs with a ground shadow, an arcing shot and a red landing circle that fills as it falls; sparks for hits, splashes and fizzles.
  - **Tests:** 11 in `tests/test_enemy_attacks.gd`, mutation-checked (9 caught, after adding separate tests for winding up without a line and firing after the target ducks behind rock, which had covered for each other). The four contact-damage tests were replaced.
  - **Also in this commit:** tickets 30 (a different basic attack per Role, sword-and-shield Support/Tank), 31 (aimable ability stick) and 32 (new enemy types, needs a design pass), with the spec's stories 40, 42, 44, 77 and 78 updated.
- 2026-11-28: Wind-up look changed in playtesting (committed with ticket 24): no ring and "!" over an enemy about to fire; its body brightens in and out instead.
