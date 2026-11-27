# 28: Scenery beyond the map's edge

**What to build:** Today everything off the map is empty space with stars, so outdoor Areas look as if they were walled in. Fill the land beyond the edge of outdoor Areas with natural scenery that matches each Area's style (rock shelves, alien trees, water, crystals), so the ground seems to go on and the edge reads as terrain you can't cross. Station interiors keep their walls. Purely visual; the simulation is unchanged.

**Blocked by:** 16 (A hand-built map with Areas and Barriers)

**Status:** ready-for-agent

**Needs from the human:** a look on the phone, and whether the edge needs a clearer "you can't go here" cue once it is no longer a plain rim.

- [ ] Beyond the edge of open, forest and arena Areas, the view draws scenery in that Area's style instead of empty space, dimmed so it reads as out of bounds
- [ ] Interior Areas keep their walls; scenery may show beyond them but never in place of them
- [ ] The edge of the ground stays clear to see, so players can tell where they can walk
- [ ] Holds a smooth frame rate on the iPhone 15 (scenery is prepared once when the map loads, not every frame)
