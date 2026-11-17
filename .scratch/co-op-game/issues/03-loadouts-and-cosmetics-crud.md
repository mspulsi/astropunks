# 03: Loadouts and Cosmetics CRUD

**What to build:** A signed-in player can create, view, edit, activate and delete Loadouts that are saved in Supabase. A Loadout holds a name, a preferred Role and equipped Cosmetics. The Cosmetic catalog is seeded and read-only, ownership is tracked per Profile, and a player can only equip Cosmetics they own. At most one Loadout per Profile is active at a time.

**Blocked by:** 02 (Sign-up, sign-in and Profile on hosted Supabase)

**Status:** ready-for-agent

- [ ] Loadout, Cosmetic, Owned Cosmetic and Loadout Cosmetic tables exist from the committed schema script, matching the data design, with row-level security (catalog readable by everyone and writable by no one)
- [ ] The catalog is seeded with a few Cosmetics, and a way to grant ownership of some of them to a test Profile exists for demo and testing
- [ ] The Loadouts list and editor screens read and write the hosted data instead of the stub data (create, rename, change Role, change equipped Cosmetics, delete)
- [ ] Setting a Loadout active clears the flag on the others; deleting the active one activates another if any remain
- [ ] Equipping a Cosmetic the Profile does not own is rejected by the database, not only hidden in the UI
- [ ] One Cosmetic per slot per Loadout is enforced
- [ ] Deleting a Loadout removes its equipped Cosmetics
- [ ] A data-layer test covers the CRUD flow and the equip-only-owned rule (test seam 2)
