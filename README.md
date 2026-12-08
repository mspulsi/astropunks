# Astropunks

An in-person co-op twin-stick shooter for iPhone. Friends in the same room each
play on their own phone, each in a Role (Damager, Support/Tank or
Healer/Enhancer), and fight through a hand-built map to the Warden. Built with
Godot 4.7. The game itself runs phone to phone over the local network; the
cloud backend holds accounts, Loadouts and the Level history.

## Hosting

| | |
|---|---|
| **Platform** | [Supabase](https://supabase.com) (hosted Postgres, Auth and the REST Data API) |
| **Deploy URL** | `https://ahlpsxquecawtbkxcqhb.supabase.co` (the API the app calls; there is no web page) |
| **The app** | iPhone, through TestFlight: <https://testflight.apple.com/join/MCU6KbKb> |

The backend is the database schema in [`supabase/schema.sql`](supabase/schema.sql):
tables with row-level security (every player can only see and change their own
rows), database triggers and functions for the rules, and Supabase Auth for
email sign-in. The app talks to it over HTTPS from
[`game/data/`](game/data/).

## For graders: seeing the CRUD work

1. On an iPhone, open the TestFlight link above, install TestFlight if asked,
   then install Astropunks.
2. Sign in with the demo account given in the course submission (or tap
   **Create account** to make your own).
3. Try each part:

| Data | Create | Read | Update | Delete |
|---|---|---|---|---|
| **Profile** | Create account | Home greeting, Profile screen | Profile → change the display name → Save | Profile → Delete account |
| **Loadout** | Loadouts → New Loadout | Loadouts list | Open a Loadout → change name, Role or Cosmetics → Save; or Use (makes it active) | Open a Loadout → Delete Loadout |
| **Level Result** | Finish a Level (Practice → pick Outpost → Start; winning or being Downed both finish it) | History | (a result is a record of what happened, so it is not edited) | History → Delete |

**Offline queue (Level Results):** turn on Airplane Mode, play a Practice
Level to the end, and open History: the new result shows **queued**. Turn
Airplane Mode off; within about 30 seconds (or on reopening History) it
uploads and the marker goes away. A result is never uploaded twice, even if
the connection drops mid-upload.

Multiplayer (Host a game / Join a game) needs two or more iPhones on the same
Wi-Fi; it is not needed for the CRUD.

## Running it locally

You need [Godot 4.7](https://godotengine.org/download) and a Supabase project
(set up as below, or ask for the existing project's publishable key).

1. Copy `game/supabase.example.cfg` to `game/supabase.cfg` and fill in your
   project's URL and publishable key (see *Configuration*).
2. Import the project once (a fresh clone has no import cache yet), then run
   the game in a desktop window, where mouse and keyboard stand in for touch:

   ```sh
   godot --headless --path game --import
   godot --path game
   ```

   `godot` here is the Godot 4.7 executable (on a Mac,
   `/Applications/Godot.app/Contents/MacOS/Godot`).

   Or open `game/project.godot` in the Godot editor and press Play.

### Tests

```sh
# Every test (simulation, networking, and the data layer against Supabase)
godot --headless --path game -s res://tests/run.gd

# Just the data layer (test seam 2: Profile, Loadouts, Level Results)
godot --headless --path game -s res://tests/run.gd -- --only=test_backend
godot --headless --path game -s res://tests/run.gd -- --only=test_loadouts
godot --headless --path game -s res://tests/run.gd -- --only=test_level_results

# Open every screen once and quit
godot --headless --path game -- --smoke
```

The data-layer tests sign up throwaway accounts on the configured project and
delete them afterwards. Without `game/supabase.cfg` they are skipped. Many
runs in a row can hit Supabase's sign-up rate limit; wait a minute and rerun.

## Setting up the backend from scratch

1. Create a project at [supabase.com](https://supabase.com).
2. **Authentication → Sign In / Providers → Email:** keep Email enabled and
   turn **Confirm email** off (the app signs players straight in).
3. **SQL Editor:** paste all of [`supabase/schema.sql`](supabase/schema.sql)
   and click **Run**. It creates every table, policy, trigger and function,
   and seeds the Cosmetic catalog. It is safe to run again after changes.
4. Optional: [`supabase/grant_cosmetic.sql`](supabase/grant_cosmetic.sql)
   gives a player a Cosmetic they don't own yet (edit the email and name, then
   Run), to show the "only Cosmetics you own" rule.
5. Put the project's URL and publishable key in `game/supabase.cfg`.

## Configuration

No real keys are committed. These are the values you supply, with placeholders:

| Where | Value | What it is |
|---|---|---|
| `game/supabase.cfg` (git-ignored; template `game/supabase.example.cfg`) | `url="https://YOUR-PROJECT-REF.supabase.co"` | Supabase → Project Settings → Data API |
| | `key="sb_publishable_YOUR_KEY"` | Supabase → Project Settings → API Keys: the **publishable** (or legacy anon) key. Never the secret / service_role key. |
| `game/export_presets.cfg` (git-ignored) | Apple Team ID, bundle id, signing | Only for building the iPhone app: create it in Godot with Project → Export → Add → iOS. |
| `~/.appstoreconnect/astropunks.env` (outside the repo) | `ASC_KEY_ID=YOUR_KEY_ID`, `ASC_ISSUER_ID=YOUR_ISSUER_ID` | Only for `tools/testflight.sh`, which uploads builds to TestFlight with an App Store Connect API key (`~/.appstoreconnect/private_keys/AuthKey_YOUR_KEY_ID.p8`). |

## Project layout

| Path | What's there |
|---|---|
| `game/` | The Godot project |
| `game/sim/` | The game simulation (no graphics), run by the Host; tuning numbers in `tuning.gd` |
| `game/level/` | Drawing a Level and its touch controls |
| `game/net/` | Phone-to-phone networking and the Bluetooth proximity check |
| `game/data/` | The Supabase data layer: `backend.gd` (Auth, Profile), `loadouts.gd`, `level_results.gd` (with the offline queue) |
| `game/screens/` | Menus and screens |
| `game/tests/` | Headless tests |
| `supabase/` | Database schema and the Cosmetic grant script |
| `native/coop_ble/` | The Bluetooth plugin (Swift/Objective-C++, built libraries committed) |
| `docs/adr/` | Architecture decisions (e.g. 0004 Supabase, 0005 Levels never need the internet) |
