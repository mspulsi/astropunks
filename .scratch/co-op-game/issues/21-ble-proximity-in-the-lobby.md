# 21: BLE proximity in the Lobby

**What to build:** Using what the BLE spike (ticket 09) learns, nearby Lobbies appear automatically on the Join screen, and the Host verifies a BLE token from every joiner, whether they found the Lobby nearby or typed the Join Code. Proximity is a convenience guard, not security (ADR 0002). The Bluetooth permission joins the pre-prompt from ticket 20.

**Blocked by:** 09 (BLE token spike), 19 (Lobby with a Join Code on the local network), 20 (Permission pre-prompts)

**Status:** ready-for-agent

**Needs from the human:** two iPhones registered for development, and being present to test.

- [ ] The Host advertises its Lobby over BLE; nearby phones list it on the Join screen and join it with one tap
- [ ] The Host only admits a joiner whose BLE token checks out; a wrong or stale token is refused with a clear message
- [ ] Typing the Join Code still works, and still needs the token
- [ ] With Bluetooth denied or off, the Join screen falls back to the Join Code and says why
- [ ] The Swift BLE code is production-quality (not the spike's throwaway code) and documented
- [ ] The manual two-iPhone checklist covers discovery, token rejection, Join Code fallback and permission denial
