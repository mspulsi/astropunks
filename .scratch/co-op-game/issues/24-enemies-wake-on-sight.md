# 24: Enemies wait in their Areas and wake on sight

**What to build:** Enemies stop arriving in waves on a map Level. Instead, a map places groups of enemies in its Areas. A group waits until one of them sees a player (line of sight blocked by Solid Barriers, and by Cover for a player standing in it) or is hit, then the whole group wakes and hunts, finding its way around Barriers. Fights and Breathers now come from where the Party goes: a Fight is any time enemies are awake, and a Breather is any calm stretch with none awake.

**Blocked by:** 16 (A hand-built map with Areas and Barriers)

**Status:** done

- [x] A map places enemy groups (kinds and counts) in its Areas, scaled by Party size the way waves are today
- [x] Waiting enemies do not move or attack; they wake when any of them sees a player within its sight range, or when any of them is hurt, and then the whole group wakes
- [x] Enemy sight is blocked by Solid Barriers, not by Gap; a waiting enemy cannot see a player standing in Cover (they can still wake a group by shooting it)
- [x] An awake enemy that has noticed a player keeps tracking them into Cover while it is close to them (a short tracking range); farther off, ducking into Cover loses it, and it goes to where it last saw them (user, 2026-11-26: "it makes sense if they could see you after they notice you and they are close enough")
- [x] Awake enemies find a path around Barriers to the nearest living player they know about, and can follow players into other Areas
- [x] The Level phase in snapshots becomes "fight" while any enemy is awake and "breather" otherwise; an Area with no enemies left counts as cleared and is reported in snapshots
- [x] Waking is visible (a short alert mark over the group), so players can tell they have been spotted (waiting enemies are drawn dimmed)
- [x] Areas feel like separate places: entering one shows its name as a short banner, and each Area's ground has its own tint (from the ticket 16 playtest: the map read as one big room)
- [x] Seam 1 tests cover waking by sight, by being hit, the group waking together, Solid and Cover blocking sight, Gap not blocking it, path-finding around a Barrier, Party-size scaling, and the fight/breather phase

## Comments

- 2026-11-28: Done. Played on the iPhone 15 in two rounds; the user: "this is pretty good, I think the numbers for stuff is much better".
  - **Groups instead of waves:** a map's `groups` (`area`, `at`, `enemies: {kind: count}`, `per_extra_player`, optional `group` name shared by entries that wake together, optional `awake` for an ambush that starts hunting the Party) are placed at the start, asleep. A map with groups has no waves and is won when every enemy is beaten. The practice arena keeps its waves; `spawn_enemy` still makes an awake enemy (tests and wave spawns).
  - **Waking:** a group with any member waiting wakes together when any living member sees a player or was hurt; every waking member learns where that player is. Sight is blocked by Solid Barriers and the map's edge (not Gap); waiting enemies cannot see a player in plants.
  - **Chasing:** awake enemies go after the nearest player they can see (out to 1.6 times their sight). A player in plants stays seen within `track_range` of the enemy; otherwise the enemy walks to where it last saw someone and, after 4 s with nobody in sight, goes back to waiting. Enemies only shoot players they can see.
  - **Paths:** a grid (40-unit cells, built once from the joined ground and the Barriers, about 20 ms for Outpost) with `AStarGrid2D`; enemies walk straight when the way is clear for their body and follow a path otherwise, replanned every 0.5 s.
  - **Phase:** "fight" while any enemy is awake, "breather" otherwise; the 2-player auto-revive happens when a Fight ends. Snapshots carry `awake` per enemy, `hidden` per player, and `explore`, `areas_cleared`, `areas_total` in the level.
  - **Outpost:** 23 enemies in nine groups across six Areas (Landing Clearing 2 grunts, Station Hub 3, Storage 2 + armored, each Service Tunnel 1, three Alien Forest groups, and a stand-in Boss Arena group until ticket 18), most adding half a grunt per extra player.
  - **First round of playtest changes:** sight 320/360 (grunt/armored) down to 240/270 so players can get closer unnoticed; `track_range` 140 down to 90; no "zz" over waiting enemies (they are drawn dimmed instead); no "Fight!" or Breather wording in the HUD (the game makes it obvious). The HUD shows the Area, "Hidden" while in plants, and "N / M Areas cleared".
  - **Bug found in playtesting:** an armored enemy that went back to waiting never woke again. A groupmate that died while awake kept the group counted as awake (the check looked at the first member). Now only living members count, and a group wakes whenever any member is waiting. Regression test added.
  - **Feeling like places:** each Area's name shows as a banner the first time a player enters it, and each Area's floor gets its own slight tint. The countdown ends with "Explore!" on map Levels.
  - **Also fixed:** "Play again" now replays the Level just played (it always started the arena); the end screen shows "Areas cleared" and "Enemies defeated" on map Levels.
  - **Follow-up to ticket 29 (same commit):** an enemy winding up a shot no longer has a ring and "!" over it; its body brightens in and out until it fires. The red "!" when a group spots the Party stays.
  - **Tests:** 13 in `tests/test_waking.gd` (groups placed asleep; waiting enemies still; waking by sight and together; waking when hurt; rock blocks sight and water does not; plants hide; tracking into plants close by; losing and calming down; paths round a wall; Party-size scaling; Areas cleared and winning; the 2-player auto-revive; the re-waking bug). Mutation-checked: all caught except the guard keeping waiting enemies still, which cannot be observed because waking runs first each step.
  - **Known:** the demo bot still walks straight at the nearest enemy, so it gets stuck on Barriers between groups.
