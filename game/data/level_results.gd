class_name LevelResults
extends RefCounted
## Level Results (ticket 04) on hosted Supabase, with an offline queue on the
## device (ADR 0005: Levels never need the internet). Test seam 2.
##
## record() only ever writes to the device: the result is queued, and sync()
## uploads the queue whenever there is a connection. The device picks each
## result's id, and an upload of an id the server already has is ignored, so a
## result can be uploaded any number of times (e.g. after a dropped connection)
## and still leaves one row. The queue and the last list seen from the server
## are kept per player, in one file each, so they survive closing the app and
## the history still shows when offline.
##
## A result: {id, level, role, party_size, outcome ("won" | "failed"),
##            duration_seconds, finished_at (unix seconds, UTC), synced (bool)}
## Calls that reach the server are coroutines returning {"error": ""} plus
## data, or {"error": "<message for the player>"} (Backend.NO_CONNECTION offline).

const COLUMNS := "id,level,role,party_size,outcome,duration_seconds,finished_at"

## Where the per-player files go. Tests point this at a throwaway folder.
var folder := "user://"

var _backend: Backend


func _init(backend: Backend) -> void:
	_backend = backend


## Queues a finished Level for this player and returns the result. Nothing is
## sent: call sync() next.
func record(level: String, role: String, party_size: int, outcome: String, duration_seconds: int) -> Dictionary:
	var result := {
		"id": new_id(), "level": level, "role": role, "party_size": clampi(party_size, 1, 10),
		"outcome": outcome, "duration_seconds": clampi(duration_seconds, 0, 86400),
		"finished_at": int(Time.get_unix_time_from_system()), "synced": false,
	}
	var state := _read()
	state["queue"].append(result)
	_write(state)
	return result


## Results waiting to be uploaded, oldest first.
func queued() -> Array:
	return _read()["queue"]


## Uploads every queued result, oldest first, removing each from the queue once
## the server has it. Stops at the first failure (the rest stay queued).
## Returns {"error", "uploaded": count}.
func sync() -> Dictionary:
	var sent := 0
	for result: Dictionary in queued():
		var r := await upload(result)
		if r["error"] != "":
			return {"error": r["error"], "uploaded": sent}
		var state := _read()
		state["queue"] = state["queue"].filter(func(q: Dictionary) -> bool: return q["id"] != result["id"])
		var done := result.duplicate()
		done["synced"] = true
		state["cache"].append(done)
		_write(state)
		sent += 1
	return {"error": "", "uploaded": sent}


## Sends one result. Safe to repeat: the server ignores an id it already has.
func upload(result: Dictionary) -> Dictionary:
	var row := {}
	for k in COLUMNS.split(","):
		row[k] = result[k]
	row["finished_at"] = Time.get_datetime_string_from_unix_time(int(result["finished_at"])) + "Z"
	return await _backend.rest(HTTPClient.METHOD_POST, "level_results?on_conflict=id", row,
		["Prefer: resolution=ignore-duplicates"])


## This player's results, newest first: the server's list plus anything still
## queued. Offline it returns the last list seen, with "error" set to say so.
func list() -> Dictionary:
	var r := await _backend.rest(HTTPClient.METHOD_GET,
		"level_results?select=%s&order=finished_at.desc" % COLUMNS)
	var state := _read()
	if r["error"] == "":
		state["cache"] = r["data"].map(_from_row)
		_write(state)
	var out: Array = state["queue"] + state["cache"]
	# A queued result whose upload landed but wasn't confirmed shows once.
	var seen := {}
	out = out.filter(func(x: Dictionary) -> bool:
		if seen.has(x["id"]):
			return false
		seen[x["id"]] = true
		return true)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["finished_at"] > b["finished_at"])
	return {"error": r["error"], "results": out}


## Deletes a result. A queued one is dropped from the device at once (and also
## from the server, if online, in case an upload landed unconfirmed); an
## uploaded one needs a connection.
func delete(id: String) -> Dictionary:
	var state := _read()
	var was_queued: bool = state["queue"].any(func(q: Dictionary) -> bool: return q["id"] == id)
	if was_queued:
		state["queue"] = state["queue"].filter(func(q: Dictionary) -> bool: return q["id"] != id)
		_write(state)
	var r := await _backend.rest(HTTPClient.METHOD_DELETE, "level_results?id=eq.%s" % id.uri_encode())
	if r["error"] != "" and not was_queued:
		return r
	state = _read()
	state["cache"] = state["cache"].filter(func(q: Dictionary) -> bool: return q["id"] != id)
	_write(state)
	return {"error": ""}


## A random (version 4) UUID.
static func new_id() -> String:
	var b := Crypto.new().generate_random_bytes(16)
	b[6] = (b[6] & 0x0f) | 0x40
	b[8] = (b[8] & 0x3f) | 0x80
	var h := b.hex_encode()
	return "%s-%s-%s-%s-%s" % [h.substr(0, 8), h.substr(8, 4), h.substr(12, 4), h.substr(16, 4), h.substr(20, 12)]


static func _from_row(row: Dictionary) -> Dictionary:
	var out := row.duplicate()
	# "2026-12-07T20:15:03+00:00": the date and time part, read as UTC.
	out["finished_at"] = Time.get_unix_time_from_datetime_string(str(row["finished_at"]).left(19))
	out = _fix_numbers(out)
	out["synced"] = true
	return out


# --- the per-player file ---------------------------------------------------------

## This player's file (the queue and the last list seen).
func file_path() -> String:
	var who: String = _backend.profile().get("id", "")
	return folder.path_join("results_%s.json" % (who if who != "" else "signed_out"))


func _read() -> Dictionary:
	var state := {"queue": [], "cache": []}
	var text := FileAccess.get_file_as_string(file_path())
	var data: Variant = JSON.parse_string(text) if text != "" else null
	if data is Dictionary:
		for k in state:
			if data.get(k) is Array:
				state[k] = data[k].map(_fix_numbers)
	return state


func _write(state: Dictionary) -> void:
	var f := FileAccess.open(file_path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(state))


## JSON gives every number back as a float.
static func _fix_numbers(r: Dictionary) -> Dictionary:
	var out := r.duplicate()
	for k in ["party_size", "duration_seconds", "finished_at"]:
		out[k] = int(out.get(k, 0))
	return out
