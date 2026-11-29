# 21: BLE proximity in the Lobby

**What to build:** Using what the BLE spike (ticket 09) learns, nearby Lobbies appear automatically on the Join screen, and the Host verifies a BLE token from every joiner, whether they found the Lobby nearby or typed the Join Code. Proximity is a convenience guard, not security (ADR 0002). The Bluetooth permission is asked for by iOS on the first Host or Join (the pre-prompt screen was dropped, see ticket 20).

**Blocked by:** 09 (BLE token spike), 19 (Lobby with a Join Code on the local network), 20 (Permission pre-prompts)

**Status:** done

**Needs from the human:** two iPhones registered for development, and being present to test.

- [x] The Host advertises its Lobby over BLE; nearby phones list it on the Join screen and join it with one tap
- [x] The Host refuses a joiner presenting a wrong or stale BLE token, with a clear message (decided 2026-11-29: a joiner with no token, i.e. Bluetooth off or denied, is let in, with no marker in the Lobby)
- [x] Typing the Join Code still works, and sends the token when the game was heard nearby
- [x] With Bluetooth denied or off, the Join screen falls back to the Join Code and says why
- [x] The Swift BLE code is production-quality (not the spike's throwaway code) and documented
- [x] The manual two-iPhone checklist covers discovery, token rejection, Join Code fallback and permission denial (`docs/bluetooth-test.md`; the two-iPhone run itself waits for TestFlight)

## Comments

- 2026-11-29: Done. Played with the iPhone 15 hosting and the Mac joining over Bluetooth (the Mac running the plugin through `native/coop_ble/mac_test_godot.sh`); the user: "it works". The two-iPhone run of `docs/bluetooth-test.md` waits for a TestFlight build on a second phone.
  - **Host Lobby:** advertises "CG <code> <token>" (`NetSession.ble_name`); the token is a fresh 4-character code every 60 s, and the previous one stays valid (`set_ble_tokens`). Advertising stops when the Level starts or the Lobby closes.
  - **Join:** scans while open and lists "Games nearby" ("Game K7QM" with a Join button; a game not heard for 5 s drops off). Typing a code sends that game's token if it was heard nearby. Bluetooth off, denied or unsupported shows why nearby games don't appear and that the code still works.
  - **Tokens (decided with the user):** a joiner presenting a token is checked once, on arrival, against the current and previous tokens; a wrong or stale one is refused with "Couldn't confirm you're in the same room. Stand near the Host and try again." and lands back on Join with that message. A joiner with no token (Bluetooth off or denied) is let in, and the Lobby shows no "not checked" marker ("unnecessary clutter"). ADR 0002's convenience guard holds.
  - **Mac:** the game uses Bluetooth on a Mac only with `-- --ble` (the stock Godot app has no Bluetooth usage description, and macOS would kill it); macOS cannot advertise our name, so the Mac can join but not host over Bluetooth.
  - **Plugin fix from the spike, confirmed here:** only the name inside the current advertisement counts, never a cached one.
  - **Tests:** 5 more in `tests/test_lobby.gd` (the advertised name and reading it back, the current and previous tokens admitted, a wrong token refused with a reason, no token admitted).
