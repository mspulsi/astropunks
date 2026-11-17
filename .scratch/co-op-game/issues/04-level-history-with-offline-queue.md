# 04: Level history with offline queue

**What to build:** Finished Levels are recorded as Level Results and shown in the Level history screen, where individual results can be deleted. Results made with no internet are queued on the device and uploaded later without ever creating duplicates, and the history screen shows which results are still queued (ADR 0005). Until real Levels exist, a debug action creates a fake finished Level so the whole path can be demonstrated.

**Blocked by:** 02 (Sign-up, sign-in and Profile on hosted Supabase)

**Status:** ready-for-agent

- [ ] The Level Result table exists from the committed schema script with row-level security, a unique per-device id so repeat uploads cannot duplicate, Party size limited to 2-10, and outcome limited to won or failed
- [ ] A debug action creates a Level Result with a chosen Party size, outcome and duration
- [ ] The history screen lists results newest first and deletes an individual result
- [ ] With no connection, a new result is stored locally, appears with a queued marker, and survives closing and reopening the app
- [ ] When the connection returns, queued results upload automatically and the queued marker disappears
- [ ] Uploading the same queued result twice (for example after a dropped connection) leaves a single row
- [ ] A data-layer test covers create, list, delete, queue-while-offline and sync-on-reconnect (test seam 2)
