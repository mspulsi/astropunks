extends "res://tests/case.gd"
## Test seam 2: Level Results and their offline queue against the hosted
## Supabase project (ticket 04). Each test signs up a throwaway player, keeps
## the player's queue in a throwaway folder, and deletes the player again.

const PASSWORD := "test-password-123"


func _needs_project() -> bool:
	if not Backend.new().is_configured():
		skipped = "no supabase.cfg"
		return false
	return true


## Signs up a throwaway player; returns [Backend, LevelResults], or [] on failure.
func _player() -> Array:
	var b := Backend.new()
	var tag := "%d_%d" % [Time.get_ticks_usec(), randi()]
	b.session_path = "user://test_session_%s.cfg" % tag
	tree().root.add_child(b)
	var email := "coop-test-%d-%d@example.com" % [Time.get_unix_time_from_system(), randi() % 1000000]
	var r := await b.sign_up("Tester", email, PASSWORD)
	check_eq(r["error"], "", "sign up")
	if r["error"] != "":
		return []
	var folder := "user://test_results_%s" % tag
	DirAccess.make_dir_recursive_absolute(folder)
	return [b, _results(b, folder)]


func _results(b: Backend, folder: String) -> LevelResults:
	var lr := LevelResults.new(b)
	lr.folder = folder
	return lr


func _ids(list: Array) -> Array:
	return list.map(func(r: Dictionary) -> String: return r["id"])


func _done(p: Array) -> void:
	var lr: LevelResults = p[1]
	DirAccess.remove_absolute(lr.file_path())
	DirAccess.remove_absolute(lr.folder)
	await p[0].delete_account()


func test_create_list_and_delete() -> void:
	if not _needs_project():
		return
	var p := await _player()
	if p.is_empty():
		return
	var lr: LevelResults = p[1]
	var first := lr.record("reach", "damager", 4, "won", 860)
	var r: Dictionary = await lr.sync()
	check_eq(r["error"], "", "upload")
	check_eq(r["uploaded"], 1, "one uploaded")
	var second := lr.record("outpost", "healer_enhancer", 1, "failed", 300)
	await lr.sync()
	var listed: Dictionary = await lr.list()
	check_eq(listed["error"], "", "list")
	check_eq(listed["results"].size(), 2, "both listed")
	check(listed["results"].all(func(x: Dictionary) -> bool: return x["synced"]), "both uploaded")
	var mine: Dictionary = listed["results"].filter(func(x: Dictionary) -> bool: return x["id"] == first["id"])[0]
	check_eq([mine["level"], mine["role"], mine["party_size"], mine["outcome"], mine["duration_seconds"]],
		["reach", "damager", 4, "won", 860], "fields round-trip")
	check_eq(mine["finished_at"], first["finished_at"], "finish time round-trips")
	var d: Dictionary = await lr.delete(first["id"])
	check_eq(d["error"], "", "delete")
	listed = await lr.list()
	check_eq(_ids(listed["results"]), [second["id"]], "only the other one left")
	await _done(p)


func test_newest_first() -> void:
	if not _needs_project():
		return
	var p := await _player()
	if p.is_empty():
		return
	var lr: LevelResults = p[1]
	var older := lr.record("reach", "damager", 2, "won", 600)
	await tree().create_timer(1.1).timeout
	var newer := lr.record("reach", "damager", 2, "failed", 200)
	await lr.sync()
	var listed: Dictionary = await lr.list()
	check_eq(_ids(listed["results"]), [newer["id"], older["id"]], "newest first")
	await _done(p)


func test_offline_results_queue_survive_reopening_and_upload_on_reconnect() -> void:
	if not _needs_project():
		return
	var p := await _player()
	if p.is_empty():
		return
	var b: Backend = p[0]
	var lr: LevelResults = p[1]
	b.offline = true
	var result := lr.record("reach", "support_tank", 3, "won", 1000)
	var r: Dictionary = await lr.sync()
	check_eq(r["error"], Backend.NO_CONNECTION, "upload fails offline")
	var listed: Dictionary = await lr.list()
	check_eq(_ids(listed["results"]), [result["id"]], "shown while offline")
	check_eq(listed["results"][0]["synced"], false, "marked queued")
	# Closing and reopening the app: a fresh LevelResults reading the same files.
	var reopened := _results(b, lr.folder)
	check_eq(_ids(reopened.queued()), [result["id"]], "still queued after reopening")
	b.offline = false
	r = await reopened.sync()
	check_eq([r["error"], r["uploaded"]], ["", 1], "uploads on reconnect")
	check(reopened.queued().is_empty(), "queue emptied")
	listed = await reopened.list()
	check_eq(_ids(listed["results"]), [result["id"]], "on the server")
	check_eq(listed["results"][0]["synced"], true, "no longer queued")
	await _done(p)


func test_uploading_the_same_result_twice_leaves_one_row() -> void:
	if not _needs_project():
		return
	var p := await _player()
	if p.is_empty():
		return
	var lr: LevelResults = p[1]
	var result := lr.record("reach", "damager", 2, "failed", 420)
	# The first upload lands but its answer is lost, so it is sent again.
	var first: Dictionary = await lr.upload(result)
	check_eq(first["error"], "", "first upload")
	var r: Dictionary = await lr.sync()
	check_eq(r["error"], "", "second upload is accepted")
	var rows: Dictionary = await p[0].rest(HTTPClient.METHOD_GET, "level_results?select=id")
	check_eq(rows["data"].size(), 1, "a single row")
	var listed: Dictionary = await lr.list()
	check_eq(listed["results"].size(), 1, "listed once")
	await _done(p)


func test_offline_delete_of_a_queued_result_needs_no_connection() -> void:
	if not _needs_project():
		return
	var p := await _player()
	if p.is_empty():
		return
	var b: Backend = p[0]
	var lr: LevelResults = p[1]
	b.offline = true
	var result := lr.record("reach", "damager", 2, "won", 500)
	var d: Dictionary = await lr.delete(result["id"])
	check_eq(d["error"], "", "deleted offline")
	check(lr.queued().is_empty(), "gone from the queue")
	b.offline = false
	await lr.sync()
	var listed: Dictionary = await lr.list()
	check(listed["results"].is_empty(), "never uploaded")
	await _done(p)


func test_party_size_and_outcome_are_checked_by_the_database() -> void:
	if not _needs_project():
		return
	var p := await _player()
	if p.is_empty():
		return
	var lr: LevelResults = p[1]
	var bad := {"id": LevelResults.new_id(), "level": "reach", "role": "damager", "party_size": 11,
		"outcome": "won", "duration_seconds": 10, "finished_at": int(Time.get_unix_time_from_system())}
	var r: Dictionary = await lr.upload(bad)
	check(r["error"] != "", "party of 11 refused")
	bad["party_size"] = 2
	bad["outcome"] = "draw"
	r = await lr.upload(bad)
	check(r["error"] != "", "unknown outcome refused")
	await _done(p)
