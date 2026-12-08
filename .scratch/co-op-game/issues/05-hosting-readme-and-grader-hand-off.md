# 05: Hosting README and grader hand-off

**What to build:** Everything a grader needs to review the course deliverable (Option 2: full CRUD, hosted on the public internet). A README states the hosting platform, the deploy URL, how to run locally, and which secrets or environment variables graders need, using placeholders only. The whole path is checked once from a clean checkout.

**Blocked by:** 02 (Sign-up, sign-in and Profile on hosted Supabase), 03 (Loadouts and Cosmetics CRUD), 04 (Level history with offline queue)

**Status:** done

**Needs from the human:** deciding how graders will actually reach the app (for example a demo account, a screen recording, or a build on a device), as the app itself is a phone game.

- [x] The README names Supabase as the hosting choice and gives the deploy URL
- [x] The README explains how to run the game locally and how to run the data-layer tests
- [x] The README lists every required configuration value with a placeholder, and no real keys are committed anywhere in the repository
- [x] The schema and seed scripts can recreate the backend from scratch, with steps in the README
- [x] A demo account or equivalent is documented so a grader can see Profile, Loadout and Level Result create, read, update and delete working
- [x] The steps were followed once from a fresh clone and any gaps were fixed

## Comments

- 2026-12-07: Done. `README.md` at the repo root: Supabase as the host with the project URL, the public TestFlight link, a table of where a grader sees create, read, update and delete for Profile, Loadout and Level Result (a Level Result is deleted, never edited), the offline queue demo, running and testing locally, rebuilding the backend from `supabase/schema.sql`, and every configuration value with a placeholder.
- Decided with the user: graders reach the app through TestFlight with the demo account (its login goes in the course submission, not the repo); the code is on a public GitHub repo. The whole git history was checked for keys and passwords before publishing.
- Checked from a fresh clone: with only `game/supabase.cfg` copied in, the smoke run is clean and all 216 tests pass. The gap it found (a fresh clone needs `--import` once) is now in the README.
