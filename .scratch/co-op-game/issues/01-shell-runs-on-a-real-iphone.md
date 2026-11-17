# 01: Shell runs on a real iPhone

**What to build:** The existing navigation shell installs and launches on a physical iPhone, so every later ticket can be checked on real hardware. This is the prefactor for the iPhone-dependent tickets. It covers the iOS export setup, code signing with a paid Apple Developer account, and written steps so the process can be repeated without rediscovery.

**Blocked by:** None (can start immediately)

**Status:** done

**Needs from the human:** enrolling in the Apple Developer Program, signing in to Xcode with that Apple ID, plugging in the phone and enabling Developer Mode. The agent can prepare everything else.

- [x] Godot iOS export templates for the installed engine version are installed
- [x] An iOS export preset exists with the team ID and a unique bundle identifier (no real secrets committed; generated Xcode output is git-ignored)
- [x] The shell launches on a physical iPhone in portrait and every screen is reachable (Splash, Sign-in, Home, Loadouts, Loadout editor, Level history, Profile, permission pre-prompt, Host and Join placeholders)
- [x] The text fits the screen and the top of the UI is not hidden by the notch or Dynamic Island (fix the safe-area margin if it is)
- [x] A short how-to-install section is written so a second device can be added later

## Comments

- 2026-11-16: Done. Built, signed and installed on an iPhone 15 (iOS dev build). The shell is fully navigable and the top bar clears the Dynamic Island with the existing 48px margin. The export now goes to `build/ios/` (git-ignored). Install steps are in `docs/ios-device-install.md`. Gotchas: a charge-only cable hid the phone completely, and a new phone must be registered to the developer account (`-allowProvisioningDeviceRegistration`).
