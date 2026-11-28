# 31: Aim the ability with a stick

**What to build:** The ability button becomes a third stick. Dragging it aims the ability, with a preview of where it will land, and releasing fires it there. A quick tap with no drag still auto-aims as today, so quick use stays easy and aiming is an option for players who want it. This replaces spec story 40's "one auto-aimed ability button" (decided 2026-11-27).

**Blocked by:** 30 (A different basic attack for each Role)

**Status:** done

**Needs from the human:** playtesting the stick's feel on the phone (size, placement, the tap versus drag threshold).

- [x] The ability control is a stick: a tap (released quickly without leaving the dead zone) auto-aims as today; dragging out of the dead zone aims, and releasing fires at the aim; dragging back into the middle before releasing cancels
- [x] While aiming, a preview shows where the ability will land: the blast's circle at the aimed spot (stick distance sets how far, up to its range), the stun's shield pulse in the aimed direction, the heal zone at the aimed spot within a throw range
- [x] An aimed ability fires even with no enemy in range (an auto-aimed one still needs a target, as today) and spends its cooldown
- [x] The heal zone can be thrown to a spot within its throw range; a tap still drops it at the Healer's feet
- [x] The aim reaches the Host with the press over the network, so a lost packet cannot fire it in the wrong place
- [x] The cooldown still shows on the stick
- [x] Seam 1 tests cover aimed blast, stun and heal zone placement, firing with no target when aimed, and the tap still auto-aiming; a network test covers the aim arriving with the press

## Comments

- 2026-11-27: Done. Played on the iPhone 15; the user: "it's all good". First numbers kept.
  - **Stick (`level/touch_controls.gd`):** the ability button is a fixed stick. A tap (released without leaving the dead zone) fires auto-aimed; dragging out of the dead zone (25% of the 80-point knob travel) aims, and releasing fires there; dragging back into the middle before releasing cancels. The ability now fires on release rather than on touch, so a tap lands a fraction of a second later than before. Space on desktop still auto-aims.
  - **Input message:** a press can carry `ability_aim` (the stick offset, length up to 1); zero or missing auto-aims as before.
  - **Aimed abilities:** the blast lands at the aimed spot (stick length times its 400 range), the stun's shield bash goes in the aimed direction, and the heal zone is thrown to the aimed spot within its new `throw_range` of 250 (a tap still drops it at the Healer's feet). Aimed spots stop just short of rock and the map's edge. An aimed ability fires even with no enemy around and spends its cooldown; an auto-aimed one still needs a target.
  - **Network:** every input message repeats the latest press's aim (`press_aim`) next to the press count, so a press whose own packet is lost still arrives with its aim.
  - **Preview (`level/world_view.gd`):** while the stick is held out, the blast's circle, the shield bash's cone or the heal zone's circle shows where it will land, dimmed during the cooldown. The stick draws its reach ring and a knob under the finger.
  - **Spec:** story 40 already describes the stick (updated with ticket 29's commit).
  - **Tests:** 7 in `tests/test_aim.gd` (aimed blast at the spot and not on the nearest enemy, with no enemy, stopping at rock; aimed stun direction and with no enemy; thrown zone distance; a tap still auto-aiming and dropping the zone at the feet) and 1 in `tests/test_net.gd` (the aim arriving with the press, including after a lost packet). Mutation-checked.
