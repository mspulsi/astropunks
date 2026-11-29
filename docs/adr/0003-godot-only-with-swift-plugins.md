# Godot-only app with small Swift plugins

The whole app, including the lobby, role select and profile screens, is a Godot 4 project exported to iOS. Swift is limited to plugins for what Godot can't do: BLE token exchange and the iOS permission prompts. We rejected a SwiftUI shell hosting an embedded Godot because Godot wants to own the app lifecycle, so embedding adds a second codebase and build system for little gain. The course allows any stack that produces a mobile app. Early risk check: a BLE-token spike between two iPhones.

## Update (2026-11-29): the Bluetooth plugin is Objective-C++

The BLE plugin (CoopBLE, tickets 09 and 21) is a GDExtension written in Objective-C++ rather than Swift. GDExtensions talk to Godot through C++ (godot-cpp), and CoreBluetooth has an Objective-C interface, so Objective-C++ calls it directly; Swift would add a bridging layer and the Swift runtime for no gain. The same code builds for macOS, so the desktop copy of the game can advertise and scan too, which lets the Mac stand in for a second phone when testing. The spirit of this ADR holds: native code stays small and limited to what Godot can't do.
