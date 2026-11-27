# 31: Aim the ability with a stick

**What to build:** The ability button becomes a third stick. Dragging it aims the ability, with a preview of where it will land, and releasing fires it there. A quick tap with no drag still auto-aims as today, so quick use stays easy and aiming is an option for players who want it. This replaces spec story 40's "one auto-aimed ability button" (decided 2026-11-27).

**Blocked by:** 30 (A different basic attack for each Role)

**Status:** ready-for-agent

**Needs from the human:** playtesting the stick's feel on the phone (size, placement, the tap versus drag threshold).

- [ ] The ability control is a stick: a tap (released quickly without leaving the dead zone) auto-aims as today; dragging out of the dead zone aims, and releasing fires at the aim; dragging back into the middle before releasing cancels
- [ ] While aiming, a preview shows where the ability will land: the blast's circle at the aimed spot (stick distance sets how far, up to its range), the stun's shield pulse in the aimed direction, the heal zone at the aimed spot within a throw range
- [ ] An aimed ability fires even with no enemy in range (an auto-aimed one still needs a target, as today) and spends its cooldown
- [ ] The heal zone can be thrown to a spot within its throw range; a tap still drops it at the Healer's feet
- [ ] The aim reaches the Host with the press over the network, so a lost packet cannot fire it in the wrong place
- [ ] The cooldown still shows on the stick
- [ ] Seam 1 tests cover aimed blast, stun and heal zone placement, firing with no target when aimed, and the tap still auto-aiming; a network test covers the aim arriving with the press
