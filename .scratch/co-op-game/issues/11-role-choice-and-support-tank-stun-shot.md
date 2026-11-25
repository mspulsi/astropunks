# 11: Role choice and the Support/Tank stun shot

**What to build:** Players can pick their Role before a Level instead of everyone being a Damager, and the Support/Tank gets its ability: a wide, auto-aimed shot that stuns every enemy it hits for a short time. Until the real Lobby exists (ticket 19), Role choice lives on the LAN test screen and the Practice solo entry, and the Host's player list shows each player's Role. Duplicate Roles are allowed.

**Blocked by:** 10 (Milestone 0 on an iPhone and the Mac)

**Status:** done

- [x] The LAN test screen and Practice solo let the player pick Damager, Support/Tank or Healer/Enhancer, defaulting to the Role of their active Loadout when signed in
- [x] The Host's player list shows each joined player's Role, which reaches the Host before Start, and the Party sent at Start carries each player's chosen Role
- [x] The Support/Tank ability fires a short, wide auto-aimed spread (changed from a shot in playtesting) toward the nearest enemy in range that stuns every enemy it touches (stunned enemies neither move nor attack), with a cooldown; with nothing in range it does not fire
- [x] Stunned enemies are visible as stunned in the view, and the ability's cooldown shows on the ability button as the Damager's does
- [x] Each Role is drawn in its Role color and the HUD shows the local player's Role
- [x] Seam 1 tests cover the stun (duration, which enemies it hits, no friendly effect) and the cooldown; first stun numbers go in `tuning.gd`

## Comments

- 2026-11-24: Done. Played on the iPhone 15 against the Mac Host.
  - **Role choice:** the Practice screen (Home → Practice solo) and the LAN test screen use a shared `role_picker`, which starts on the active Loadout's Role.
  - **Roles over the network:** clients send their Role reliably (`NetSession.set_role`; re-sent when the Host accepts them). The Host lists each player's Role in its color, and the Party sent at Start carries the Roles.
  - **Stun shot (tuned by playtest):**
    - It started as a 450-long, 90-wide band. The player asked for "shorter and wider, almost a semicircle".
    - It is now a cone: range 260, 80° spread (150° and 120° both felt too wide).
    - It does 10 damage, stuns for 2 s and has a 6 s cooldown. Stunned enemies neither move nor attack, and the snapshot carries `stunned`.
  - **Visuals:** a sweeping blue wedge; stunned grunts turn gray with a blue ring and spinning dots. The health bar and ability button use the Role's color, and the button reads STUN.
  - **Tests:** 6 in `tests/test_roles.gd` (mutation-checked) and a Role network test in `tests/test_net.gd`.
  - **Developer aids:** `--role=` works with `--screen=level` and `--host`/`--join=`, and the demo bot uses STUN when a grunt is in range.
