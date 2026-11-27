# 16: A hand-built map with Areas and Barriers

**What to build:** The foundation for explored Levels (ADR 0006). A Level can be a hand-built map instead of an open arena: shaped Areas, each with its own style, joined into the map's ground (no bounding rectangle), with Barriers of three kinds inside them. Players and enemies collide with Barriers, and shots stop at Solid ones. A small test map (a progression of distinguishable Areas, one fork, all three Barrier kinds) can be played, with enemies still spawning the way they do now, so the map can be felt on the phone before enemies learn to wait in their Areas (ticket 24).

**Blocked by:** 13 (Armored enemy and armor-break)

**Status:** done

**Needs from the human:** a quick look at the test map's layout on the phone (size of Areas and corridors against the limited view) and the first look of the futuristic-space terrain.

- [x] A map definition format, hand-editable, holding Areas (name, style and shape), Barriers (shape and kind: Solid, Gap or Cover) and the Party's start spot; it is plain data the Simulation reads, with no dependency on rendering
- [x] The map's ground is its Areas joined together, so its outline follows the Areas; off the ground is off the map, and the ground's edge blocks movement and shots like a Solid Barrier (added after the first playtest: the map must not be one rectangle divided by rocks)
- [x] Players and enemies cannot move through Solid or Gap Barriers and slide along them rather than sticking; Cover can be walked through
- [x] Shots, blasts and the stun spread stop at Solid Barriers and pass over Gap and Cover (a blast does not reach through a Solid wall)
- [x] The view draws the map's terrain with a distinct look per Barrier kind (Solid: rock or structure; Gap: water or chasm; Cover: dense plants) and per Area style (open ground, station interior, forest, arena), with space beyond the map's edge, in the futuristic-space direction
- [x] A small test map is playable from the Practice screen and the LAN test screen; the arena practice Level stays as it is
- [x] Snapshots stay within one UDP packet (the map is sent once at Start, not in every snapshot)
- [x] Seam 1 tests cover collision and sliding for each Barrier kind, shots and abilities stopping at Solid but not Gap or Cover, and the map definition loading

## Comments

- 2026-11-26: Done. Played on the iPhone 15 against the Mac Host, in two rounds.
  - **First round:** a rectangular map divided by rock walls into named Areas. The user's verdict: it read as one big room, and the map should be "a more organic shape that you explore through", a progression of distinguishable places (open ground with water, a building with narrow corridors, a forest, a boss arena).
  - **Reworked:** Areas are shaped pieces of ground with a style (`open`, `interior`, `forest`, `arena`). The map's ground is the Areas joined (`Simulation.join_ground`; Areas overlap a little where they connect, and a ring of Areas leaves a hole). Off the ground is off the map, and the ground's edge blocks movement and shots like a Solid Barrier. No bounding rectangle. The user: "much better".
  - **Barriers:** Solid and Gap block movement (bodies are pushed straight off the nearest edge, so they slide); Solid and the ground's edge stop shots, blasts and the stun spread, and auto-aim skips enemies behind them; Gap lets shots and abilities across; Cover blocks nothing yet (it hides players from enemies in ticket 24).
  - **Outpost** (`data/maps/outpost.gd`): Landing Clearing (lakes) → Airlock → Station Hub (pillars, a side Storage room, two Service Tunnels as the fork) → Alien Forest (trunks, undergrowth, a pond) → Boss Arena (empty until ticket 18). The arena practice Level is unchanged; Practice and LAN test have an Arena / Outpost map picker (the Host's choice is played, and only the Level's name is sent).
  - **Waves on a map** come from the spawn point nearest the Party at least 450 units away. Enemies still chase in a straight line and can get stuck on Barriers until ticket 24 adds path-finding.
  - **View:** space with stars beyond the map; per-style floors and rims (cliff, station wall, hedge, glowing arena wall); Cover drawn over whoever is inside it, except that you always see yourself. The HUD shows the Area you are in.
  - **Tests:** 20 in `tests/test_map.gd`, mutation-checked (12 mutations caught on the first round; the shaped-ground tests cover the edge, walking between Areas, shots at a corner, spawns pulled onto the ground and the outpost joining into one piece).
  - **Follow-ups from the playtest:** fill the space beyond the map's edge with natural scenery so outdoor Areas don't look walled in (ticket 28); maps should progress up the screen rather than to the right (Outpost turned in the next commit), and generated maps could randomize the direction.
- 2026-11-27: Follow-ups after ticket 16, from the same playtest, checked on the iPhone 15:
  - **Map direction:** Outpost was turned a quarter turn so the journey runs up the screen (Landing Clearing at the bottom, Boss Arena at the top); committed separately as "Outpost map runs up the screen instead of to the right". The spec's Further Notes say hand-built maps progress upward and generated maps could randomize the direction.
  - **Zoom:** the limited view went from 1000 x 460 to 1250 x 575 world units (`VIEW_AREA` in `level/world_view.gd`), since heading up the map the short side of the view is the way ahead. The user: "zoom is good".
  - **Lighter game world:** mid-tone floors per Area style (sage ground, steel station floors with pale walls, moss forest, plum arena), a dusky blue-violet sky with stars off the map instead of near-black, lighter rock, water and plants, a lighter practice arena, and a thin dark outline on every player and enemy so they read on any floor.
  - **Light menus:** the whole app moved from the storyboard's dark palette to a soft light scheme (`ui.gd`: background `#E9EDF3`, white cards, dark slate text, a darker red for errors) with a space-violet accent (`#6C5CE7`) replacing the dark teal the user disliked. Button text states are all set to the dark text color (Godot's white defaults vanished on light buttons). Text over the game world (the Level's top bar) stays white with a dark outline; the ability button's cooldown fill is dark so its label stays readable.
  - **Private messages removed:** the Breather panel showing one shared line per Level "served no good purpose" and is gone, along with the Levels' `messages`. Private messages return per player at Beacons in ticket 15 (noted there).
