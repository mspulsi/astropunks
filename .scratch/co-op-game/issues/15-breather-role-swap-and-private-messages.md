# 15: Role swap and private messages at Breathers

**What to build:** Breathers become the planning moments the spec describes. Each player sees their own private message (different players see different messages, so there is something to share out loud), and any player can swap their Role during a Breather. The new Role takes effect when the next Fight starts.

**Blocked by:** 11 (Role choice and the Support/Tank stun shot)

**Status:** ready-for-agent

- [ ] A Level definition holds a pool of private messages per Breather, and the Host hands each player a different one where the pool allows
- [ ] A client only ever receives its own private message, not the others'
- [ ] During a Breather each player can open a Role picker; the choice is sent to the Host and applied when the next Fight starts, keeping health as a fraction of the new max
- [ ] Every player can see the Party's current Roles during the Breather
- [ ] A Role swap outside a Breather is ignored by the Host
- [ ] Seam 1 tests cover swap timing, the health carry-over and refusal outside a Breather
