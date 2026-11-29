# Bluetooth spike findings (ticket 09)

**Date:** 2026-11-29
**Setup:** iPhone 15 and an M3 Pro MacBook, both running the game with the CoopBLE plugin (`native/coop_ble/`, built by `native/coop_ble/build.sh`). The Mac ran a local copy of Godot with a Bluetooth usage description (`native/coop_ble/mac_test_godot.sh`). A second iPhone was not available, so the Mac stood in for it. The throwaway screen is "Bluetooth test (debug)" (`game/screens/ble_test.gd`).

## What worked

- **The plugin approach.** A GDExtension in Objective-C++ (godot-cpp branch 4.5, loaded by Godot 4.7) exposes a `CoopBLE` singleton on iOS and macOS. The iOS export links it with no extra settings: the library is compiled with clang modules, so it carries its own CoreBluetooth link instruction. Godot calls back on the main thread, so signals are safe to emit directly.
- **The iPhone advertises** a short name ("CG …") under the game's service UUID, and the Mac sees it with its signal strength, refreshed several times a second.
- **The iPhone scans** and sees every Bluetooth device nearby, the Mac included.
- **Permissions.** iOS asks for Bluetooth only when Advertise or Scan is first pressed (the managers are created on first use), using the `NSBluetoothAlwaysUsageDescription` text in the export preset.

## Surprises that affect the Lobby (ticket 21)

- **macOS does not advertise our name.** The phone saw the Mac only under the Mac's own device name, not the "CG …" name it was told to advertise. This is a macOS limitation and does not matter for the game, where the Host is a phone. When testing ticket 21 with the Mac, the **phone hosts and advertises and the Mac joins and scans**.
- **Advertisements are tiny (31 bytes).** A 128-bit service UUID plus a name does not fit in one packet, so platforms move one of them into a second packet or an overflow area. The plugin therefore scans without the system's service filter and matches advertisements itself: our service UUID anywhere in the advertisement, or a name starting "CG ". Names should stay short.
- **Cached names are misleading.** An iPhone keeps sending other advertisements (Apple's Continuity) under the name it last advertised, and the scanner's cached `peripheral.name` kept matching after the game stopped advertising. The plugin now trusts only the name inside the current advertisement.

## Not measured

- Discovery time and reliability with several phones nearby: that needs more iPhones (ticket 21's two-iPhone check, via TestFlight).
- Bluetooth denied: the plugin reports the state ("unauthorized", "off") through `state_changed`; the user-facing message belongs to ticket 21.

## Answers for the Lobby

- **Feasible:** yes, phone advertising and phone scanning both work through the plugin.
- **Is the Join Code fallback still needed?** Yes. Bluetooth can be off or denied, and the Mac cannot advertise our name, so typing the code stays the reliable path; Bluetooth is a convenience on top (ADR 0002).
