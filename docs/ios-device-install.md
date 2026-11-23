# Installing the game on an iPhone

How to get a development build onto a physical iPhone. Read this first when adding a new device (for example the second phone for the BLE spike).

## One-time setup (per Mac)

1. Godot 4.7.1 with the matching iOS export templates (Editor → Manage Export Templates).
2. Xcode, signed in under **Settings → Accounts** with the Apple ID enrolled in the paid Apple Developer Program (team `ZKV2Q2R7N8`).
3. The iOS export preset (`game/export_presets.cfg`, git-ignored) has that team ID, the bundle ID `com.mspul.coopgame`, and the export path `../build/ios/Co-op Game.ipa`. Everything the export generates goes in `build/`, which is git-ignored. Never export into `game/`: Godot would import the generated files as project assets.
   Under **Application → Additional Plist Content** it also has `<key>NSLocalNetworkUsageDescription</key><string>Co-op Game connects to the other players' phones on your Wi-Fi so you can play together.</string>`. Without it, iOS blocks the LAN game (ticket 08).

## One-time setup (per iPhone)

1. Connect the phone **with a data cable**. Many cables only charge. If the phone doesn't appear in Finder's sidebar, try a different cable before anything else.
2. Unlock the phone and accept **Trust This Computer**, plus **Allow accessory** if it asks.
3. Turn on **Settings → Privacy & Security → Developer Mode** on the phone; it restarts. This menu only appears after the phone has been connected to Xcode.
4. Check that the phone is visible: `xcrun devicectl list devices` should list it as `physical`.
5. The phone must be registered to the developer account. The first build with `-allowProvisioningDeviceRegistration` (below) does that automatically, and so does pressing Run in Xcode with the phone selected.

## Build and install

Export from Godot, either from the editor (**Project → Export → iOS → Export Project**) or headless:

```sh
godot --headless --path game --export-debug "iOS" "../build/ios/Co-op Game.ipa"
```

Install the `.ipa` (get the device id from `xcrun devicectl list devices`):

```sh
xcrun devicectl device install app --device <DEVICE_ID> "build/ios/Co-op Game.ipa"
xcrun devicectl device process launch --device <DEVICE_ID> com.mspul.coopgame
```

**New phone not registered yet?** The export fails with "Device isn't registered in your developer account". Build once from the generated Xcode project with registration allowed, then export again:

```sh
xcodebuild -project "build/ios/Co-op Game.xcodeproj" -scheme "Co-op Game" \
  -destination 'id=<DEVICE_ID>' -allowProvisioningUpdates \
  -allowProvisioningDeviceRegistration build
```

Alternatively, open `build/ios/Co-op Game.xcodeproj` in Xcode, choose the phone as the run destination, and press Run (⌘R).

If the install fails with **"developer mode is not enabled"** or the phone shows as `unavailable`, Developer Mode has switched itself off (this can happen after an iOS update or a restart). Turn it on again under **Settings → Privacy & Security → Developer Mode**, then unlock the phone.

If the export seems to hang, look for a hidden macOS **keychain prompt** ("codesign wants to access key…"). Enter your Mac login password and click **Always Allow**.

If the phone shows **Untrusted Developer**, go to **Settings → General → VPN & Device Management** and trust the developer account.
