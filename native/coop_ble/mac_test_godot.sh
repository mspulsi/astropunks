#!/bin/bash
# Makes build/tools/GodotBLE.app: a local copy of /Applications/Godot.app whose
# Info.plist explains Bluetooth use (macOS kills apps that use Bluetooth without
# one) and with its own bundle id, re-signed for this Mac only. It lets the Mac
# run the game with the CoopBLE plugin, standing in for a second phone.
# Usage:  native/coop_ble/mac_test_godot.sh
#         build/tools/GodotBLE.app/Contents/MacOS/Godot --path game -- --ble [--screen=join]
# (--ble turns the game's Bluetooth on; without it the Mac never touches Bluetooth.)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
APP="$ROOT/build/tools/GodotBLE.app"
rm -rf "$APP"
mkdir -p "$ROOT/build/tools"
cp -R /Applications/Godot.app "$APP"
PLIST="$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Add :NSBluetoothAlwaysUsageDescription string 'Co-op Game uses Bluetooth to find games nearby.'" "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier org.godotengine.godot.coopble" "$PLIST"
codesign --force --deep --sign - "$APP" 2>/dev/null
echo "Made $APP"
