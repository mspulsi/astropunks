# 20: Help when Local Network access is denied

**What to build:** If the player has denied Local Network access (iOS asks only once, the first time the app uses the local network), Host and Join say what won't work and offer a button that opens the app's page in Settings.

**Rescoped (2026-11-29):** the pre-prompt screen was dropped at the user's request: the "Before we start" placeholder showed every time and did nothing, and the iOS popup on the first Host or Join is enough. It was removed with ticket 19. Only the denial help remains.

**Blocked by:** 19 (Lobby with a Join Code on the local network)

**Status:** ready-for-agent

**Needs from the human:** deleting and reinstalling the app to see the first-time prompt, and trying both allow and deny.

- [ ] The iOS Local Network popup appears on the first Host or Join, not on launch
- [ ] If access is denied, Host and Join show a message with a button that opens the app's page in Settings
- [ ] Nothing asks for a permission before the player taps Host or Join
- [ ] The manual checklist in the docs covers first-time allow, deny, and turning access on later in Settings
