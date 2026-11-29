Status: ready-for-agent

# Co-op Game (working title): Project Spec

## Problem Statement

Mobile games rarely create real in-person social play. Most co-op games are played remotely, isolated on each player's own device, and have no natural stopping points. Close friends and family who are physically together have no action game designed for them: one where everyone plays on their own phone, depends on each other's roles, and finishes in a short, satisfying session. They also lack a lightweight account layer for their identity, saved Loadouts and play history, without a persistent shared world that pulls them into solo grinding.

## Solution

An iPhone-first, in-person-only co-op action game for a Party of 2-10 players who are physically together. Each player sees a 2D top-down view centered on their own character and plays with a left stick for movement, a right stick for aim and attack, and one auto-aimed ability button. A Level lasts 10-20 minutes and is a hand-built map the Party explores freely (ADR 0006). Its Areas, indoors and out, are joined by branching routes and bounded by Barriers such as cliffs, water and dense plants. Enemies wait in their Areas and wake when they see a player, so Fights come from where the Party goes. In the calm Breathers between them the Party plans, and at Beacons on the map it saves a Checkpoint, swaps Roles and each player sees a private message. The Level ends in a boss Area. Players pick complementary Roles (Damager, Support/Tank, Healer/Enhancer) and win through teamwork: armor-break then blast, positioning in healing zones, cooldown coordination, revives and split objectives. One phone is the authoritative Host on the local network, so a Level never needs the internet. A hosted Supabase backend stores each player's Profile, Loadouts, owned Cosmetics and Level Results, with full create, read, update and delete.

## User Stories

### Account and Profile
1. As a new player, I want to create a Profile with email and password, so that my identity and Loadouts follow me across sessions.
2. As a returning player, I want to sign in, so that I can reach my saved Loadouts and Level Results.
3. As a player, I want to stay signed in between launches, so that I do not re-enter credentials each time friends gather.
4. As a player, I want to edit my display name and avatar, so that my friends recognize me in the Lobby.
5. As a player, I want to delete my Profile and all my data, so that I stay in control of my information.
6. As a player, I want clear error messages for a wrong password or a duplicate email, so that I can recover quickly.
7. As a player, I want to sign out, so that I can hand my phone to someone else safely.
8. As a player with no internet, I want to still open the app and play a Level, so that a lack of signal never blocks game night.

### Loadouts and Cosmetics
9. As a player, I want to create a named Loadout of a preferred Role and equipped Cosmetics, so that I can set up quickly before each Level.
10. As a player, I want to keep several Loadouts, so that I can switch between a Damager and a Healer setup.
11. As a player, I want to rename a Loadout, so that I can tell them apart.
12. As a player, I want to change a Loadout's Role or Cosmetics, so that I can refine my setup.
13. As a player, I want to delete a Loadout, so that my list stays tidy.
14. As a player, I want to browse the Cosmetic catalog and see which Cosmetics I own, so that I know what I can equip.
15. As a player, I want to equip only Cosmetics I own, so that the catalog stays meaningful.
16. As a player, I want my Cosmetics to be purely visual, so that nobody has a gameplay advantage.
17. As a player, I want my Loadout to be applied automatically when I join a Lobby, so that I am ready without extra taps.

### Level Results
18. As a player, I want each finished Level recorded with its Party size, Level, outcome and time, so that I can remember our runs.
19. As a player, I want to browse my Level Result history, so that I can relive past sessions.
20. As a player, I want to delete an individual Level Result, so that I can remove runs I do not want to keep.
21. As a player who finishes a Level offline, I want my Level Result queued and uploaded later, so that nothing is lost.
22. As a player, I want queued results to upload automatically when I am back online, so that I do not have to remember to sync.
23. As a player, I want a visible indicator of unsynced results, so that I know the state of my history.

### Lobby and Proximity
24. As a player, I want to host a Lobby and see a Join Code, so that my friends can join.
25. As a player, I want to see nearby Lobbies automatically, so that I can join with one tap.
26. As a player, I want to type a Join Code when auto-discovery fails, so that I can still join.
27. As a Host, I want to verify that joiners are physically nearby, so that the game stays in person.
28. As a Host, I want to see who has joined and which Roles they have chosen, so that I can balance the Party.
29. As a Host, I want to start the Level only when everyone is ready, so that nobody is left behind.
30. As a player, I want the Party size locked when the Level starts, so that difficulty is scaled correctly.
31. As a player, I want the Level's difficulty and breadth to scale with the Party size, so that a 2-player and a 10-player Party both have a good experience.
32. As a player, I want duplicate Roles allowed, so that friends can all choose the Role they like.
33. As a player, I want to leave the Lobby before the Level starts, so that I can back out freely.
34. As a player, I want the Bluetooth and Local Network permissions requested only when I tap Host or Join, so that I am not asked for things before I need them.
35. ~~As a player, I want a Godot screen explaining why a permission is needed before the iOS popup.~~ Dropped (2026-11-29): the iOS popup on the first Host or Join is enough.
36. As a player who denied a permission, I want a clear link to Settings, so that I can fix it.

### Gameplay: Controls and Roles
37. As a player, I want my view centered on my own character, so that I stay oriented.
38. As a player, I want a left stick to move, so that I control my position precisely.
39. As a player, I want a right stick to aim and attack, so that I can fight while moving.
40. As a player, I want an ability stick that auto-aims on a tap and aims where I drag it, so that my Role's special move is easy to trigger and can be placed with skill.
41. As a Damager, I want a medium-radius blast, so that I can burst enemies down after armor breaks.
42. As a Support/Tank, I want high health, a close-quarters energy blade and a wide armor-breaking, stunning shield pulse, so that I can hold the front and open enemies for the Damagers.
43. As a Healer/Enhancer, I want a heal or buff zone, so that teammates who stand in it are rewarded.
44. As a Healer/Enhancer, I want to be fragile, with the longest-reaching but weakest, fastest-firing shot, so that protecting me is part of the teamwork and I can still help from range.
45. As a player, I want no collision between players, so that nobody gets stuck or blocked by a friend.
46. As a player, I want no friendly fire, so that teamwork never punishes mistakes.
47. As a player, I want a limited view of the map, so that I have to call out and coordinate what I see. (The phone-sized view does this; true line of sight is on hold, ticket 25.)
48. As a player, I want ability cooldowns that matter across the Party, so that we plan who uses what and when.

### Gameplay: Fights, Breathers and Failure
49. As a Party, I want Levels of 10-20 minutes, so that we have a natural stopping point.
50. As a Party, I want calm Breathers after Fights (for example after clearing an Area), so that the pacing has intense and calm moments.
51. As a player, I want a boss Fight that demands the full Party's coordination, so that Levels feel climactic.
52. As a Party, I want armored enemies that must be armor-broken before a blast works, so that Roles depend on each other.
53. As a player, I want to see a private message at each Beacon, so that I have something to share and discuss with the Party.
54. As a Party, I want to plan during a Breather, so that talking in person is part of the game.
55. As a player, I want to swap my Role at a Beacon, so that I can adapt to what the Party needs.
56. As a player, I want to become Downed instead of dying outright, so that a teammate can save me.
57. As a teammate, I want to revive a Downed player, so that the Party stays whole.
58. As a 2-player Party survivor, I want to choose between reviving my partner or finishing the phase, so that I can pick the better risk.
59. As a Downed player in a 2-player Party, I want to auto-revive when the phase ends, so that I am not stuck waiting.
60. As a Party whose members are all Downed, I want the Level to fail, so that stakes are real.
61. As a Party, I want a failed Level to restart from the last Beacon we used as a Checkpoint, so that we do not repeat everything.
62. As a Party that has not reached a Beacon yet, I want to restart from the beginning, so that failure stays simple.

### Disconnection and Resilience
63. As a Party member, I want a popup if someone leaves proximity mid-Level, so that we can decide what to do.
64. As a Party member, I want to choose pause-and-wait or continue-without-them, so that the group controls the outcome.
65. As a Party whose Host phone drops, I want the Level to fail and restart from the last Checkpoint, so that we recover without complex migration.
66. As a Party after a Host loss, I want any phone able to become the new Host, so that the dead phone does not end the night.
67. As a Party, I want Checkpoint state mirrored to every phone, so that recovery does not depend on the lost Host.

### Gameplay: Exploring the map
68. As a Party, I want to move through a map of Areas instead of fighting waves in one arena, so that a Level feels like a journey.
69. As a Party, I want branching routes, so that we have to decide together where to go.
70. As a player, I want to roam freely, even away from the group, so that the Party can split up when the map rewards it.
71. As a player, I want enemies to wake only when they see one of us or are hit, so that scouting and sneaking matter.
72. As a player, I want to see and shoot across water and chasms but not cross them, so that terrain changes how we fight.
73. As a player, I want to hide from enemies in dense plants while still seeing out, so that I can scout and ambush.
74. As a player, I want cliffs and structures to block movement, shots and sight, so that I can take cover and get flanked.
75. As a Party, I want Beacons on the map where we save a Checkpoint and swap Roles, so that we choose when to regroup.
76. As a Party, I want the Level to end in a boss Area, so that the journey has a climax.
77. As a player, I want enemies to shoot telegraphed projectiles I can dodge, instead of hurting me by touch, so that Fights test movement and positioning.
78. As a player, I want harder enemies to move and shoot in different ways (reach, speed, path; dashing, leaping), so that each new enemy asks something new of the Party.

## Implementation Decisions

- **App shape:** one Godot 4 project exported to iOS, with every screen built in Godot, including splash, sign-in, home, Profile and Loadouts, Lobby and Role select. Swift is used only in small plugins for BLE token exchange and iOS permission prompts (ADR 0003). The course allows any mobile stack.
- **Game runtime:** one phone is the authoritative Host and runs the game simulation; other phones send input and render state snapshots over ENet on the local network. Apple Multipeer is rejected because of its 8-peer cap versus 10 players.
- **Game simulation module:** a headless-capable module owns Level state, the map (Areas, Barriers, Beacons), collision, line of sight, enemy waking and path-finding, Roles and their distinct basic attacks, enemies and their projectiles, armor, Downed and revive rules, Checkpoints, and Party-size scaling. Its interface takes player input messages and produces state snapshots. It has no dependency on rendering or the network.
- **Lobby and proximity module:** the Host creates a Lobby with a Join Code. Nearby phones appear via BLE discovery and can also join by typing the Join Code. The Host verifies a BLE token either way. Proximity is a convenience guard, not security (ADR 0002). UWB is deferred.
- **Permissions:** Bluetooth and Local Network permissions are requested in context when the player first taps Host or Join (the iOS popup itself, no pre-prompt screen), with a Settings link on denial.
- **Levels (ADR 0006):** hand-built maps of Areas joined by branching routes and bounded by three kinds of Barrier: Solid (blocks movement, shots and sight), Gap (blocks movement only) and Cover (hides players from enemies; players see out). Enemy groups are placed in Areas, scaled by Party size, and wake on sight or when hit. Nothing forces the Party to stay together. The limited view comes from the phone-sized zoom; true line of sight (shadows behind rock) is on hold (ticket 25). The practice Level stays a single arena with waves.
- **Failure and resilience:** the Level fails on Host loss or when every player is Downed, and restarts from the last Beacon used as a Checkpoint, or from the beginning if there is none. Checkpoint state is mirrored to every client and any phone can become Host for the restart; there is no live host migration (ADR 0001). When a player leaves proximity mid-Level, the remaining players choose pause-and-wait or continue-without-them.
- **Backend:** hosted Supabase with Postgres, Auth (email and password) and auto-generated REST, called over HTTP from Godot (ADR 0004). Sign in with Apple is deferred.
- **Data model (persistent):** Profile; Loadout (belongs to a Profile, holds a Role and equipped Cosmetics); Cosmetic (read-only catalog); Owned Cosmetic (join between Profile and Cosmetic); Level Result (belongs to a Profile). Runtime-only state (Party, Lobby, Level, Role assignments) is not persisted and is documented as a separate sketch.
- **CRUD:** full create, read, update and delete on Profile, Loadout and Level Result. Cosmetics are read-only, with ownership rows created on unlock.
- **Offline behavior:** a Level never needs the internet. Level Results queue on the device and upload when online; the UI shows unsynced state (ADR 0005).
- **Hosting deliverable:** a README with the deploy URL, local run instructions, and placeholder environment variables and secrets for graders.
- **Milestones:** M0 is 2 phones, Damager only, synced movement and shooting, a grunt enemy and a hardcoded connection, to prove networking and control feel. M1 is the MVP: proximity Lobby, 3 Roles, one hand-built map Level with grunts, an armored enemy, revive, Beacons and a boss Area. The course deliverable is the Supabase-backed Profile, Loadout and Level Result CRUD with a hosted URL. Role numbers and revive and bleed-out timing are tuned in M0 playtesting.
- **Early risk check:** a throwaway BLE-token exchange spike between two iPhones, done before building the Lobby.

## Testing Decisions

- **What makes a good test:** it exercises external behavior only, meaning inputs and observable state or data, never implementation details such as internal node structure or private functions.
- **Seam 1, headless game simulation:** tests send player input messages to the Host's simulation and assert on resulting snapshots, with no network and no rendering. They cover armor-break then blast, Downed and revive including the 2-player survivor choice and auto-revive, Barrier collision and line of sight, enemies waking and finding a path, Checkpoint restarts at Beacons, all-Downed failure, Party-size scaling, and Role swaps at Beacons.
- **Seam 2, data layer:** tests call the data module for Profile, Loadout and Level Result create, read, update and delete against a local or throwaway Supabase project, plus the offline Level Result queue (queue offline, sync on reconnect). The UI is not involved.
- **Manual two-iPhone checklist, not automated:** BLE token exchange, discovery and Join Code fallback, permission flows including denial, Host loss, and leaving proximity mid-Level.
- **Prior art:** none yet, since this is a new codebase. The first tests set the pattern.

## Out of Scope

- Accessibility features and monetization (deferred).
- The game's name (working title only). The theme direction is futuristic space with mixed indoor and outdoor Areas.
- Generated maps; maps are hand-built for now (ADR 0006).
- Live host migration (ADR 0001).
- UWB distance checks (ADR 0002).
- Sign in with Apple, social login, and cosmetic earning rules.
- Any persistent shared world, and non-cosmetic progression.
- Android and cross-platform support (iPhone first).
- Spectating or remote play; the game is in-person only.
- Rendering and art polish beyond what Milestone 0 and Milestone 1 need.

## Further Notes

- Glossary terms (Party, Lobby, Level, Area, Barrier, Fight, Breather, Beacon, Checkpoint, Role, Host, Downed, Proximity, Cosmetic, Profile, Loadout, Level Result, Join Code) are defined in `GLOSSARY.md`; ADRs 0001-0006 record the major decisions.
- **Map direction (2026-11-26):** hand-built maps progress up the screen (the Party moves "north"), not to the right. Generated maps could randomize the direction.
- **Minimap idea (2026-11-29):** a minimap that uncovers places as the Party discovers them (the "fog of war" tried in ticket 25 belongs there, not in the game view).
- **Vision beyond Milestone 1 (2026-11-26):** Levels with objectives beyond "beat every enemy, beat the boss" that the Party has to discover (where to go, things to activate, split objectives that need players in two places at once); consumables bought at Beacons; larger branching maps. Milestone 1 starts simpler.
- HW 8 deliverables built from this spec: storyboard of the full flow (launch, sign-in, home, Loadouts, Lobby, a Level with a Fight and a Breather, end screen), a persistent-data ERD with a runtime-state sketch, and a Godot navigation shell with stubbed screens.
