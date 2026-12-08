# 04: Level history with offline queue

**What to build:** Finished Levels are recorded as Level Results and shown in the Level history screen, where individual results can be deleted. Results made with no internet are queued on the device and uploaded later without ever creating duplicates, and the history screen shows which results are still queued (ADR 0005). Until real Levels exist, a debug action creates a fake finished Level so the whole path can be demonstrated.

**Blocked by:** 02 (Sign-up, sign-in and Profile on hosted Supabase)

**Status:** done

- [x] The Level Result table exists from the committed schema script with row-level security, a unique per-device id so repeat uploads cannot duplicate, Party size limited to 2-10, and outcome limited to won or failed
- [x] A debug action creates a Level Result with a chosen Party size, outcome and duration
- [x] The history screen lists results newest first and deletes an individual result
- [x] With no connection, a new result is stored locally, appears with a queued marker, and survives closing and reopening the app
- [x] When the connection returns, queued results upload automatically and the queued marker disappears
- [x] Uploading the same queued result twice (for example after a dropped connection) leaves a single row
- [x] A data-layer test covers create, list, delete, queue-while-offline and sync-on-reconnect (test seam 2)

## Comments

- 2026-12-07: Done. The `level_results` table is in `supabase/schema.sql`: owner-only read, create and delete under row-level security (no update: a result is a record), checks on Role, outcome (won/failed), duration and Party size. Party size is 1-10, not 2-10 as first written, so Practice Solo results count too. The phone makes each result's id, and uploads use `on_conflict=id` with `resolution=ignore-duplicates`, so a repeated upload leaves one row.
- The data layer is `game/data/level_results.gd` (`LevelResults`): `record()` only queues on the device; `sync()` uploads the queue oldest first and stops at the first failure; `list()` merges the server list with what is still queued (offline it shows the last list seen); `delete()` drops a queued result at once and needs a connection only for an uploaded one. The queue and the cached list live in one JSON file per player under `user://`, removed when the account is deleted.
- Every player's own phone records their result when a Level ends (`level.gd` `_finish`, Host, client and solo alike; not with `--demo` bots). `Store` uploads at launch, at sign-in, after each Level, on opening History and every 30 seconds while anything is queued.
- The debug action is a "+ Test result" button in History, only in debug builds (random Party size, outcome and length). `Backend.offline` lets tests act as if there is no connection.
- 6 tests in `game/tests/test_level_results.gd` against the hosted project (216 in all). Verified by the user on an iPhone 15: results recorded after a Level, queued in Airplane Mode, still queued after reopening, uploaded on reconnect, deleted.
- Also fixed with this ticket: the Role tabs on Practice, Host and Join opened on Damager and then jumped to the active Loadout's Role (and briefly showed both). The active Role is now remembered on the device and Loadouts load at launch and sign-in.
