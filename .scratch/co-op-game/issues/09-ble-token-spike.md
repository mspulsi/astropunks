# 09: BLE token spike

**What to build:** A throwaway spike that answers the biggest technical unknown behind the Lobby: can two iPhones find each other and exchange a verifiable token over Bluetooth Low Energy, using a small Swift plugin called from Godot? One phone advertises a token, the other discovers it and reports the token back, and the result is written up so the Lobby design can use real numbers.

**Blocked by:** 01 (Shell runs on a real iPhone)

**Status:** ready-for-agent

**Needs from the human:** a second iPhone (borrowed is fine) registered for development, and being present to run the checks on both phones.

- [ ] A Swift plugin exposes advertise-a-token, scan-for-tokens and stop to Godot, with the Bluetooth permission text configured
- [ ] A throwaway test screen starts advertising on one phone and scanning on the other
- [ ] The scanning phone shows the advertised token and approximate signal strength
- [ ] A phone that sees a wrong or stale token rejects it
- [ ] Denying the Bluetooth permission is handled without a crash and shows a message
- [ ] A short findings note records what worked, how fast discovery was, how reliable it was with several phones nearby, and any surprises that affect the Lobby (including whether the Join Code fallback looks necessary)
- [ ] The spike code is clearly labeled as throwaway and separate from the main game
