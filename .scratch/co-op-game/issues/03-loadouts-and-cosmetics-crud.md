# 03: Loadouts and Cosmetics CRUD

**What to build:** A signed-in player can create, view, edit, activate and delete Loadouts that are saved in Supabase. A Loadout holds a name, a preferred Role and equipped Cosmetics. The Cosmetic catalog is seeded and read-only, ownership is tracked per Profile, and a player can only equip Cosmetics they own. At most one Loadout per Profile is active at a time.

**Blocked by:** 02 (Sign-up, sign-in and Profile on hosted Supabase)

**Status:** done

- [x] Loadout, Cosmetic, Owned Cosmetic and Loadout Cosmetic tables exist from the committed schema script, matching the data design, with row-level security (catalog readable by everyone and writable by no one)
- [x] The catalog is seeded with a few Cosmetics, and a way to grant ownership of some of them to a test Profile exists for demo and testing
- [x] The Loadouts list and editor screens read and write the hosted data instead of the stub data (create, rename, change Role, change equipped Cosmetics, delete)
- [x] Setting a Loadout active clears the flag on the others; deleting the active one activates another if any remain
- [x] Equipping a Cosmetic the Profile does not own is rejected by the database, not only hidden in the UI
- [x] One Cosmetic per slot per Loadout is enforced
- [x] Deleting a Loadout removes its equipped Cosmetics
- [x] A data-layer test covers the CRUD flow and the equip-only-owned rule (test seam 2)

## Comments

- 2026-11-23: Done. Confirmed working on an iPhone 15. The schema (`supabase/schema.sql`) adds `cosmetics` (six seeded items: three starters granted on sign-up and backfilled for existing Profiles), `owned_cosmetics` (players can only read it), `loadouts` and `loadout_cosmetics`, all with row-level security. Composite foreign keys enforce equip-only-owned, one-per-slot and own-Loadout-only in the database. The first Loadout is made active automatically, `set_active_loadout` clears the others, and deleting the active Loadout activates the most recently updated one. Equips cascade on Loadout delete and on account delete. `supabase/grant_cosmetic.sql` grants a Cosmetic to a Profile by email for demos. The data layer is `game/data/loadouts.gd`, used through `Store`, and both screens now read and write hosted data. Test seam 2 is `tests/test_loadouts.gd`: 6 hosted tests covering CRUD and activation, equip-only-owned (through the RPC and direct table writes), one per slot, no self-granting or catalog edits, and privacy between players.
