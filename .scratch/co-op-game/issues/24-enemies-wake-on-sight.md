# 24: Enemies wait in their Areas and wake on sight

**What to build:** Enemies stop arriving in waves on a map Level. Instead, a map places groups of enemies in its Areas. A group waits until one of them sees a player (line of sight blocked by Solid Barriers, and by Cover for a player standing in it) or is hit, then the whole group wakes and hunts, finding its way around Barriers. Fights and Breathers now come from where the Party goes: a Fight is any time enemies are awake, and a Breather is any calm stretch with none awake.

**Blocked by:** 16 (A hand-built map with Areas and Barriers)

**Status:** ready-for-agent

- [ ] A map places enemy groups (kinds and counts) in its Areas, scaled by Party size the way waves are today
- [ ] Waiting enemies do not move or attack; they wake when any of them sees a player within its sight range, or when any of them is hurt, and then the whole group wakes
- [ ] Enemy sight is blocked by Solid Barriers, not by Gap; a waiting enemy cannot see a player standing in Cover (they can still wake a group by shooting it)
- [ ] An awake enemy that has noticed a player keeps tracking them into Cover while it is close to them (a short tracking range); farther off, ducking into Cover loses it, and it goes to where it last saw them (user, 2026-11-26: "it makes sense if they could see you after they notice you and they are close enough")
- [ ] Awake enemies find a path around Barriers to the nearest living player they know about, and can follow players into other Areas
- [ ] The Level phase in snapshots becomes "fight" while any enemy is awake and "breather" otherwise; an Area with no enemies left counts as cleared and is reported in snapshots
- [ ] Waking is visible (a short alert mark over the group), so players can tell they have been spotted
- [ ] Areas feel like separate places: entering one shows its name as a short banner, and each Area's ground has its own tint (from the ticket 16 playtest: the map read as one big room)
- [ ] Seam 1 tests cover waking by sight, by being hit, the group waking together, Solid and Cover blocking sight, Gap not blocking it, path-finding around a Barrier, Party-size scaling, and the fight/breather phase
