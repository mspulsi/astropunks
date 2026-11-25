# 11: Role choice and the Support/Tank stun shot

**What to build:** Players can pick their Role before a Level instead of everyone being a Damager, and the Support/Tank gets its ability: a wide, auto-aimed shot that stuns every enemy it hits for a short time. Until the real Lobby exists (ticket 19), Role choice lives on the LAN test screen and the Practice solo entry, and the Host's player list shows each player's Role. Duplicate Roles are allowed.

**Blocked by:** 10 (Milestone 0 on an iPhone and the Mac)

**Status:** ready-for-agent

- [ ] The LAN test screen and Practice solo let the player pick Damager, Support/Tank or Healer/Enhancer, defaulting to the Role of their active Loadout when signed in
- [ ] The Host's player list shows each joined player's Role, which reaches the Host before Start, and the Party sent at Start carries each player's chosen Role
- [ ] The Support/Tank ability fires a wide auto-aimed shot toward the nearest enemy in range that stuns every enemy it touches (stunned enemies neither move nor attack), with a cooldown; with nothing in range it does not fire
- [ ] Stunned enemies are visible as stunned in the view, and the ability's cooldown shows on the ability button as the Damager's does
- [ ] Each Role is drawn in its Role color and the HUD shows the local player's Role
- [ ] Seam 1 tests cover the stun (duration, which enemies it hits, no friendly effect) and the cooldown; first stun numbers go in `tuning.gd`
