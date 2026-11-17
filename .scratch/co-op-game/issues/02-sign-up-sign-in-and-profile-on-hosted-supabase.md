# 02: Sign-up, sign-in and Profile on hosted Supabase

**What to build:** A player can create an account, sign in, edit their Profile, sign out and delete the account, backed by a real hosted Supabase project (ADR 0004). The Profile table exists with row-level security so each player sees only their own row. The session survives relaunching the app, so a saved session skips the sign-in screen. Deleting the account removes the Profile and everything that belongs to it.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

**Needs from the human:** creating the Supabase account and project and providing the project URL and anon key through local, git-ignored configuration. The agent writes the schema, policies and client code.

- [ ] The Profile table is created from a committed, repeatable schema script, with row-level security restricting each row to its owner
- [ ] Create account (display name, email, password), sign in, sign out and relaunch all work against the hosted project from the existing screens
- [ ] A wrong password and a duplicate email show a clear inline error
- [ ] Editing the display name persists and shows after relaunch
- [ ] Delete account removes the user and their data, then returns to sign-in
- [ ] The app keeps working on the stub data path or shows a clear message when there is no connection (no crash)
- [ ] A data-layer test covers Profile create, read, update and delete against a test project (test seam 2)
- [ ] No keys or secrets are committed; the project URL and anon key come from configuration with a documented placeholder
