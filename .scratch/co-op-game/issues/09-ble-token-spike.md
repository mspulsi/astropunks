# 09: BLE token spike

**What to build:** A throwaway spike that answers the biggest technical unknown behind the Lobby: can two iPhones find each other and exchange a verifiable token over Bluetooth Low Energy, using a small Swift plugin called from Godot? One phone advertises a token, the other discovers it and reports the token back, and the result is written up so the Lobby design can use real numbers.

**Blocked by:** 01 (Shell runs on a real iPhone)

**Status:** done

**Needs from the human:** a second iPhone (borrowed is fine) registered for development, and being present to run the checks on both phones.

- [x] A Swift plugin exposes advertise-a-token, scan-for-tokens and stop to Godot, with the Bluetooth permission text configured
- [x] A throwaway test screen starts advertising on one phone and scanning on the other
- [x] The scanning phone shows the advertised token and approximate signal strength
- [ ] ~~A phone that sees a wrong or stale token rejects it~~ moved to ticket 21, where the Host checks tokens (the spike only advertises and scans)
- [x] Denying the Bluetooth permission is handled without a crash and shows a message (the state "unauthorized" is reported and shown on the test screen; the user-facing message is ticket 21's)
- [x] A short findings note records what worked, how fast discovery was, how reliable it was with several phones nearby, and any surprises that affect the Lobby (including whether the Join Code fallback looks necessary)
- [x] The spike code is clearly labeled as throwaway and separate from the main game

## Comments

- 2026-11-29: Done, with the Mac standing in for a second iPhone (none available; ticket 21's phone-to-phone check goes through TestFlight). Findings: `docs/ble-spike.md`. The user: "that seems to prove that the bluetooth works either way so I think that is enough to say we can go on".
  - **Plugin:** a GDExtension in Objective-C++, not Swift (ADR 0003 updated): `native/coop_ble/` (sources, `SConstruct`, `build.sh`), built against godot-cpp 4.5 (fetched into `build/`) with a build profile of only the classes it needs, which cut the iOS libraries from 76 MB to under 2 MB each. The built libraries are committed under `game/addons/coop_ble/bin/` so a fresh clone exports without building. It runs on iOS and macOS; elsewhere the game runs without it (`BLE.available()`).
  - **API:** the `CoopBLE` singleton: `start_advertising(name)`, `stop_advertising()`, `start_scanning()`, `stop_scanning()`, `get_state()`, `is_advertising()`, `is_scanning()`, `set_debug(on)`; signals `found(name, rssi)`, `state_changed(state)`, `advertising(ok, error)` and, with debug on, `seen(id, name, services, rssi)`.
  - **What testing changed:** scanning matches advertisements itself instead of using the system's service filter (macOS moved the service UUID out of the main packet, so the filtered phone scan saw nothing); only the name inside the current advertisement counts, never the cached `peripheral.name` (a stopped phone still matched under its old name); the test screen gained live scanning and advertising status, clearing and stale marking, and a "Show all devices" diagnostic list.
  - **Mac caveat:** macOS does not advertise our custom name, so with the Mac, the phone hosts and the Mac joins. Testing on the Mac uses `native/coop_ble/mac_test_godot.sh` (a local Godot copy allowed to use Bluetooth).
  - **Not yet re-checked on the devices:** the cached-name fix (to be confirmed while testing ticket 21).
