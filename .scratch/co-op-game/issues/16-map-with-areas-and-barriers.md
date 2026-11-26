# 16: A hand-built map with Areas and Barriers

**What to build:** The foundation for explored Levels (ADR 0006). A Level can be a hand-built map instead of an open arena: Areas joined by routes, bounded by Barriers of three kinds. Players and enemies collide with Barriers, and shots stop at Solid ones. A small test map (a few Areas, one fork, all three Barrier kinds) can be played, with enemies still spawning the way they do now, so the map can be felt on the phone before enemies learn to wait in their Areas (ticket 24).

**Blocked by:** 13 (Armored enemy and armor-break)

**Status:** ready-for-agent

**Needs from the human:** a quick look at the test map's layout on the phone (size of Areas and corridors against the limited view) and the first look of the futuristic-space terrain.

- [ ] A map definition format, hand-editable, holding Areas (with names), Barriers (shape and kind: Solid, Gap or Cover), the Party's start spot and the map's bounds; it is plain data the Simulation reads, with no dependency on rendering
- [ ] Players and enemies cannot move through Solid or Gap Barriers and slide along them rather than sticking; Cover can be walked through
- [ ] Shots, blasts and the stun spread stop at Solid Barriers and pass over Gap and Cover (a blast does not reach through a Solid wall)
- [ ] The view draws the map's terrain with a distinct look per Barrier kind (Solid: rock or structure; Gap: water or chasm; Cover: dense plants) in the futuristic-space direction
- [ ] A small test map is playable from the Practice screen and the LAN test screen; the arena practice Level stays as it is
- [ ] Snapshots stay within one UDP packet (the map is sent once at Start, not in every snapshot)
- [ ] Seam 1 tests cover collision and sliding for each Barrier kind, shots and abilities stopping at Solid but not Gap or Cover, and the map definition loading
