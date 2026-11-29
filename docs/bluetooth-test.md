# Bluetooth Lobby checklist (ticket 21)

Manual checks for finding games nearby over Bluetooth. Automated tests cover the Host's token rules (`game/tests/test_lobby.gd`); these cover the radios and permissions.

**Devices:** two iPhones for the full check (a second phone through TestFlight works). With one iPhone, the Mac can join: run `native/coop_ble/mac_test_godot.sh` once, then `build/tools/GodotBLE.app/Contents/MacOS/Godot --path game -- --ble --screen=join`. The Mac cannot host over Bluetooth (macOS does not advertise our name).

## Discovery
- [ ] Phone A: Host a game. Phone B (or the Mac): Join a game. "Game XXXX" appears under Games nearby within a few seconds, with Phone A's code.
- [ ] Tapping Join puts Phone B in Phone A's Lobby; the Party list shows it.
- [ ] Phone A leaves its Lobby: the game drops off Phone B's list within about 5 seconds.
- [ ] With three or more phones hosting and joining in one room, every Host shows up and joins work.

## Tokens
- [ ] Typing the code on a phone that sees the game nearby joins normally (its token goes along).
- [ ] A wrong or stale token is refused with "Couldn't confirm you're in the same room…" (covered by the automated tests; on devices, only by changing code).

## Bluetooth off or denied
- [ ] Bluetooth off on Phone B: Join says "Bluetooth is off, so games nearby won't show. You can still type the code." Typing the code joins.
- [ ] Bluetooth denied for Co-op Game (Settings > Co-op Game > Bluetooth off): Join says Bluetooth isn't allowed, and typing the code joins.
- [ ] First use on a fresh install: iOS asks for Bluetooth only on the first Host or Join, never at launch.
