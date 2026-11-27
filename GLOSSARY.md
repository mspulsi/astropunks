# Co-op Game

An in-person-only cooperative mobile action game where a group of physically co-located friends or family play one level together, each on their own phone.

## Language

**Party**:
The 2-10 players in a level. Size is locked when the level starts and sets the level's difficulty and breadth.
_Avoid_: Team, squad, lobby (a lobby is the pre-level gathering, not the group)

**Lobby**:
The pre-level gathering where nearby players join, pick Roles, and wait for the host to start.
_Avoid_: Room, session

**Join Code**:
A short code the Host shows so players can join a Lobby when auto-discovery fails.
_Avoid_: Room code, PIN

**Level**:
One 10-20 minute play-through of a hand-built map: the Party explores its Areas freely, Fights whatever wakes, and ends by beating the boss.
_Avoid_: Match, round, run

**Area**:
One distinguishable space of a Level's map, indoors or out (a lakeside clearing, station corridors, an alien forest, a boss arena). Each Area is a shaped piece of ground with its own style; the map is all its Areas joined, and off the ground is off the map. Routes between Areas branch, so the Party chooses where to go.
_Avoid_: Room (an Area is often outdoors), sector, zone (a heal zone is something else)

**Barrier**:
Terrain that bounds or breaks up an Area. Three kinds: **Solid** (cliffs, rock, structures) blocks movement, shots and sight; **Gap** (water, chasms) blocks movement only, so you can see and shoot across; **Cover** (dense plants) hides whoever is inside it from enemies while players' own view stays clear (possibly shortened), and can be walked and shot through.
_Avoid_: Wall (only one kind of Solid)

**Fight**:
Any stretch of a Level when enemies are awake and hunting the Party. Enemies wait in their Area until one sees a player or is hit, then wake their group.
_Avoid_: Combat phase, wave

**Breather**:
Any calm stretch of a Level with no awake enemies, such as after clearing an Area. The Party talks and plans; Role swaps and Checkpoints happen at a Beacon.
_Avoid_: Rest, intermission

**Beacon**:
A structure placed on the map where the Party can save a Checkpoint and swap Roles (and later perhaps buy consumables).
_Avoid_: Save point, shrine, base

**Checkpoint**:
The state a failed Level restarts from, saved at the last Beacon the Party used. Before any Beacon, the Level restarts from the beginning.
_Avoid_: Save point

**Role**:
A player's character type: Damager, Support/Tank, or Healer/Enhancer. Duplicates are allowed; chosen in the Lobby and swappable at a Beacon.
_Avoid_: Class, character

**Host**:
The one phone that runs the authoritative game for a Level. The Host is a player too.
_Avoid_: Server

**Downed**:
A player at zero health, awaiting revive by a teammate. In a 2-player Party the downed player auto-revives when the phase ends.
_Avoid_: Dead, KO

**Proximity**:
Being physically together with the Party. Enforced as a convenience guard against accidental remote joins, not as a security boundary.
_Avoid_: Nearby, range

**Cosmetic**:
A personal, purely visual unlock. Progression is personal and cosmetic-only; there is no persistent shared world.
_Avoid_: Skin, reward

## Account

**Profile**:
A player's account identity: display name and avatar. Owns Loadouts, owned Cosmetics and Level Results.
_Avoid_: User, account

**Loadout**:
A named, saved choice of preferred Role and equipped Cosmetics. A Profile can have several.
_Avoid_: Build, preset

**Level Result**:
The record of one finished Level for a Profile: Party size, Level, outcome and time. Uploaded when online.
_Avoid_: Score, match history entry
