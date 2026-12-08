## Agent skills

### Issue tracker

Issues and specs are local markdown files under `.scratch/<feature>/`. See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.

## Working in this repo

The game is an in-person co-op iPhone game in Godot 4.7 (`game/`). Spec and tickets: `.scratch/co-op-game/`. Playtest notes and baseline tuning: `.scratch/co-op-game/m0-playtest.md`.

### How the user works

- **A ticket is done only after the user confirms it works on their iPhone.** Build it, install it on the phone, and wait for their go-ahead. Then set `**Status:** done`, tick every checkbox, and append a `## Comments` section saying what was built and decided (including tuning changes from playtesting). Then commit it to `main` as "Ticket NN: <title>".
- Commit only when the user asks. End commit messages with the `Co-Authored-By` line given in the session.
- Gameplay comes first: Milestone 1 (tickets 12–27) ahead of the course extras. Feel is tuned by playtesting on the phone; the values live in `game/sim/tuning.gd`, with comments recording why they changed.
- Simulation behavior gets headless tests that drive inputs and read snapshots (test seam 1). Tests check behavior, not tuning constants.

### Commands (run from the repo root)

- All tests: `godot --headless --path game -s res://tests/run.gd`
- Some tests: add `-- --only=<file or test name substring>`. `test_backend` and `test_loadouts` call hosted Supabase and can hit its sign-up rate limit, so filter them out when you don't need them.
- Smoke run (opens every screen, then exits): `godot --headless --path game -- --smoke`
- Dev launch flags (after `--`):
  - `--screen=<name> [--demo] [--role=X] [--capture=out.png --after=<s>]` opens one screen and can save a screenshot.
  - `--demo` makes bots play. Roles are `damager`, `support_tank` and `healer_enhancer`.
- iOS build: `godot --headless --path game --export-debug "iOS" "../build/ios/Co-op Game.ipa"`
- Install on the phone: `xcrun devicectl device install app --device <id> "build/ios/Co-op Game.ipa"`. Get the id from `xcrun devicectl list devices`. The user's iPhone is `00008120-0012095E3C61A01E`, and it must be plugged in and unlocked.
- TestFlight: `tools/testflight.sh` raises the build number, exports the App Store build and uploads it with the App Store Connect API key (key and IDs live in `~/.appstoreconnect/`, never in the repo).
- Two players: Home → Host a game shows a Join Code; the other device taps Join a game and types it (ticket 19; UDP 24680 for the game, 24681 for finding by code). On the Mac: `godot --path game -- --screen=lobby_host --code=TEST` hosts and `-- --screen=join --code=TEST` joins. Device setup: `docs/ios-device-install.md`.

### Secrets and local-only files

- `game/supabase.cfg` holds the real Supabase URL and key. It is git-ignored, and only `game/supabase.example.cfg` is committed. Never commit it.
- Never print or share the Supabase secret or service_role key.
- `game/export_presets.cfg` is also git-ignored. It holds the iOS signing setup, the launch screen and app icon images (`res://art/launch.png`, `res://art/icon.png`), and the plist entries LAN play and Bluetooth need (`NSLocalNetworkUsageDescription`, `NSBluetoothAlwaysUsageDescription`).
- Both files must be copied over by hand on a fresh clone.

### Where things stand (2026-11-26)

- **Done:** tickets 01–16, 18, 19, 21, 22, 24, 26, 27 and 29–31. Two players play over ENet, all three Roles have their abilities (the Damager's blast, the Support/Tank stun and the Healer/Enhancer heal zone), armored enemies need a stun to break their armor, and Downed players can be revived before they bleed out. The Outpost map (`game/data/maps/outpost.gd`) is a progression of shaped Areas running up the screen; its enemies wait in their Areas, wake on sight and find paths round Barriers, and they shoot telegraphed projectiles (grunt spit, armored lob) instead of hurting by touch. The practice arena keeps its waves. The app is branded **Astropunks** (renamed from Space Raiders on 2026-12-02). Its menus follow the user's "Deep Space" palette and button kit (2026-12-02): dark navy surfaces, the blue accent #2F8CFF used sparingly, chamfered kit buttons, Space Grotesk / Ubuntu / Space Mono fonts (`game/ui.gd`), a starry sky behind every menu (`game/space_backdrop.gd`) and each screen's content in a translucent "hologram" panel (`game/holo_panel.gd`). The launch image and app icon are rendered by `game/tools/render_launch.gd` and `render_icon.gd` (run with a window). The in-game HUD (sticks, ability button) is not restyled yet. The game world is mid-tone (`game/level/world_view.gd`).
- **Levels are explored maps, not waves (ADR 0006, decided 2026-11-26):** hand-built maps of Areas with branching routes, three Barrier kinds, enemies that wake on sight, true line of sight, and Beacons for Checkpoints and Role swaps. Tickets 15–18 were reworked and 24–28 added. Combat tickets 29–32 were added on 2026-11-27 (enemy projectiles, a distinct basic attack per Role, an aimable ability stick, new enemy types). The build order is 25 / 26 → 18 → 27; 32 after 29 once its design is settled; 28 (scenery beyond the map's edge) any time. Ticket numbers are creation order, not build order.
- **Suggested next:** TestFlight and the Milestone 1 playtest with friends (ticket 23, which also times Warden's Reach); 32 (new enemy types, needs a design pass) and 17 (restart after Host loss) later; then TestFlight for a playtest with friends. 25 (line of sight) is on hold: built, switched off by `LINE_OF_SIGHT` in `game/level/world_view.gd`. Setting up TestFlight (for the two-iPhone Bluetooth check, `docs/bluetooth-test.md`, and possibly ticket 05's grader hand-off) can come any time.
- **Bluetooth plugin (ticket 09):** `native/coop_ble/` builds the CoopBLE GDExtension with `native/coop_ble/build.sh` (needs Xcode; fetches SCons and godot-cpp into `build/`). Rebuild it after changing its sources; the built libraries in `game/addons/coop_ble/bin/` are committed. After adding the plugin or a new `class_name`, run `godot --headless --path game --import` once. To use Bluetooth on the Mac, make a permitted Godot copy with `native/coop_ble/mac_test_godot.sh` and run `build/tools/GodotBLE.app/Contents/MacOS/Godot --path game -- --ble` (the game uses Bluetooth on a Mac only with `--ble`; macOS cannot advertise our name, so the phone hosts). Findings: `docs/ble-spike.md`.
- **Waiting on the user:**
  - Phone-to-phone Bluetooth checks need TestFlight (the user has the paid Apple Developer Program).
- **Course deliverables:** done (2026-12-07). Level Results queue on the device and sync (`game/data/level_results.gd`, ticket 04); `README.md` is the grader hand-off (ticket 05). The repo is public on GitHub; the demo account's login is not in it.
