# 02: Sign-up, sign-in and Profile on hosted Supabase

**What to build:** A player can create an account, sign in, edit their Profile, sign out and delete the account, backed by a real hosted Supabase project (ADR 0004). The Profile table exists with row-level security so each player sees only their own row. The session survives relaunching the app, so a saved session skips the sign-in screen. Deleting the account removes the Profile and everything that belongs to it.

**Blocked by:** None (can start immediately)

**Status:** done

**Needs from the human:** creating the Supabase account and project and providing the project URL and anon key through local, git-ignored configuration. The agent writes the schema, policies and client code.

- [x] The Profile table is created from a committed, repeatable schema script, with row-level security restricting each row to its owner
- [x] Create account (display name, email, password), sign in, sign out and relaunch all work against the hosted project from the existing screens
- [x] A wrong password and a duplicate email show a clear inline error
- [x] Editing the display name persists and shows after relaunch
- [x] Delete account removes the user and their data, then returns to sign-in
- [x] The app keeps working on the stub data path or shows a clear message when there is no connection (no crash)
- [x] A data-layer test covers Profile create, read, update and delete against a test project (test seam 2)
- [x] No keys or secrets are committed; the project URL and anon key come from configuration with a documented placeholder

## Comments

- 2026-11-18: Done. Schema is in `supabase/schema.sql`: `profiles` with row-level security (owner-only reads, and updates limited to `display_name` and `avatar`), a sign-up trigger that creates the Profile, and a `delete_account()` function that deletes the account and cascades. The data layer is `game/data/backend.gd` (`Backend`): Auth and REST over HTTP, the session saved to `user://session.cfg` and refreshed automatically, and offline launch using the cached Profile. Config comes from the git-ignored `game/supabase.cfg`; `game/supabase.example.cfg` is the template, and the export preset's `include_filter` bundles it. Email confirmation is off in the Supabase project. 7 tests in `game/tests/test_backend.gd` (5 against the hosted project, which clean up their accounts). Verified by hand on an iPhone 15: sign-up, relaunch, rename, error messages, sign-out and sign-in, offline launch, account deletion.
