# Playing over the LAN (Milestone 0, ticket 08)

One copy of the game is the **Host**: it runs the simulation. Every other copy is a client: it sends only its stick input and draws the snapshots the Host sends back. The connection is a hardcoded address you type in. There is no discovery and no Join Code yet; the real Lobby replaces this in Milestone 1.

In the app: **Home → LAN test (2+ players)**.

- **Host:** tap **Host**. The screen shows this device's address (for example `192.168.1.20`) and lists each player as they join. Tap **Start Level** when everyone is in. The Party is fixed from then on, and later joiners are refused.
- **Join:** type the Host's address and tap **Join**. You wait until the Host starts. The address is remembered.

Everyone plays the Damager in the practice Level. The game uses UDP port **24680**.

## Two copies on one Mac

From a terminal (`--demo` lets bots play, and `--autostart` starts as soon as someone joins):

```sh
godot --path game -- --host --autostart          # window 1: Host
godot --path game -- --join=127.0.0.1            # window 2: client
```

From the editor: **Debug → Customize Run Instances…**, turn on **Enable Multiple Instances**, set the count to 2, and give the instances the launch arguments `-- --host` and `-- --join=127.0.0.1`. Then press Play.

## Mac and iPhone on the same Wi-Fi

1. Install the build on the phone (see `ios-device-install.md`). The export preset must include the Local Network usage text.
2. On the Mac, run `godot --path game -- --host`, or use Host in the app. If macOS asks whether Godot may accept incoming connections, allow it.
3. On the phone, open LAN test, type the address the Mac shows and tap **Join**. The first time, iOS asks for Local Network access. Allow it, or the join fails (you can turn it on later in Settings → Privacy & Security → Local Network).
4. Tap Start Level on the Mac.

This works the other way round too: the phone hosts and the Mac joins.

## What happens when someone drops

- **A client leaves or disconnects:** the Level goes on, and that player's character stands still.
- **The Host leaves or drops:** each client notices within about 4 seconds, and its Level fails with "The Host left" (ADR 0001). There is no Host migration.
