# 05: Hosting README and grader hand-off

**What to build:** Everything a grader needs to review the course deliverable (Option 2: full CRUD, hosted on the public internet). A README states the hosting platform, the deploy URL, how to run locally, and which secrets or environment variables graders need, using placeholders only. The whole path is checked once from a clean checkout.

**Blocked by:** 02 (Sign-up, sign-in and Profile on hosted Supabase), 03 (Loadouts and Cosmetics CRUD), 04 (Level history with offline queue)

**Status:** ready-for-agent

**Needs from the human:** deciding how graders will actually reach the app (for example a demo account, a screen recording, or a build on a device), as the app itself is a phone game.

- [ ] The README names Supabase as the hosting choice and gives the deploy URL
- [ ] The README explains how to run the game locally and how to run the data-layer tests
- [ ] The README lists every required configuration value with a placeholder, and no real keys are committed anywhere in the repository
- [ ] The schema and seed scripts can recreate the backend from scratch, with steps in the README
- [ ] A demo account or equivalent is documented so a grader can see Profile, Loadout and Level Result create, read, update and delete working
- [ ] The steps were followed once from a fresh clone and any gaps were fixed
