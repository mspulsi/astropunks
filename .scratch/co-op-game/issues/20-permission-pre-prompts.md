# 20: Permission pre-prompts

**What to build:** The Local Network (and later Bluetooth) permissions are only asked for when the player first taps Host or Join, behind a Godot screen that explains why before the iOS popup appears. If the player denies, the app says what won't work and links to Settings.

**Blocked by:** 19 (Lobby with a Join Code on the local network)

**Status:** ready-for-agent

**Needs from the human:** deleting and reinstalling the app to see the first-time prompt, and trying both allow and deny.

- [ ] The placeholder permission screen becomes the real pre-prompt, shown once before the first Host or Join
- [ ] The iOS Local Network popup appears only after the pre-prompt, triggered on purpose (not by accident on launch)
- [ ] If access is denied, Host and Join show a message with a button that opens the app's page in Settings
- [ ] Nothing asks for a permission before the player taps Host or Join
- [ ] The manual checklist in the docs covers first-time allow, deny, and turning access on later in Settings
