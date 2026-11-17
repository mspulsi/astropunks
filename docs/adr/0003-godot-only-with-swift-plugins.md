# Godot-only app with small Swift plugins

The whole app, including the lobby, role select and profile screens, is a Godot 4 project exported to iOS. Swift is limited to plugins for what Godot can't do: BLE token exchange and the iOS permission prompts. We rejected a SwiftUI shell hosting an embedded Godot because Godot wants to own the app lifecycle, so embedding adds a second codebase and build system for little gain. The course allows any stack that produces a mobile app. Early risk check: a BLE-token spike between two iPhones.
