extends "res://tests/case.gd"
## Test seam 2: the data layer against the hosted Supabase project (ticket 02).
## Creates throwaway accounts and deletes them again. Tests that need the
## project skip themselves when res://supabase.cfg is missing.

const DEAD_URL := "http://127.0.0.1:9"  # nothing listens here: simulates no connection
const PASSWORD := "test-password-123"


func _backend(session_file := "", url := "", key := "") -> Backend:
	var b := Backend.new(url, key)
	b.session_path = session_file if session_file != "" else _session_file()
	tree().root.add_child(b)
	return b


func _session_file() -> String:
	return "user://test_session_%d_%d.cfg" % [Time.get_ticks_usec(), randi()]


func _email() -> String:
	return "coop-test-%d-%d@example.com" % [Time.get_unix_time_from_system(), randi() % 1000000]


func _needs_project() -> bool:
	if not Backend.new().is_configured():
		skipped = "no supabase.cfg"
		return false
	return true


## Signs up a new throwaway player and returns their Backend.
func _new_player(display_name := "Tester") -> Backend:
	var b := _backend()
	var r := await b.sign_up(display_name, _email(), PASSWORD)
	check_eq(r["error"], "", "sign up")
	return b


# --- no network needed ----------------------------------------------------------

func test_no_connection_is_a_clear_error() -> void:
	var b := _backend("", DEAD_URL, "key")
	var r := await b.sign_in("someone@example.com", PASSWORD)
	check_eq(r["error"], Backend.NO_CONNECTION, "sign in offline")
	check(not b.is_signed_in(), "still signed out")


func test_bad_input_is_rejected_before_any_request() -> void:
	var b := _backend("", DEAD_URL, "key")
	check_eq((await b.sign_up("  ", "a@b.co", PASSWORD))["error"], "Pick a display name.", "blank name")
	check_eq((await b.sign_up("x".repeat(33), "a@b.co", PASSWORD))["error"], "Display names can be at most 32 characters.", "long name")
	check_eq((await b.sign_in("", PASSWORD))["error"], "Enter your email and password.", "blank email")
	check_eq((await b.sign_in("not-an-email", PASSWORD))["error"], "That email doesn't look right.", "bad email")


# --- hosted project ------------------------------------------------------------------

func test_profile_create_read_update_delete() -> void:
	if not _needs_project():
		return
	var email := _email()
	var session := _session_file()
	var b := _backend(session)

	# Create
	var r := await b.sign_up("  Sam  ", email, PASSWORD)
	check_eq(r["error"], "", "sign up")
	check_eq(r.get("profile", {}).get("display_name"), "Sam", "profile created with trimmed display name")
	check_eq(r.get("profile", {}).get("email"), email, "email on profile")

	# Read
	r = await b.refresh_profile()
	check_eq(r["error"], "", "read profile")
	check_eq(r.get("profile", {}).get("display_name"), "Sam", "read back display name")

	# Update
	r = await b.update_profile({"display_name": "Sammy"})
	check_eq(r["error"], "", "update profile")
	check_eq(r.get("profile", {}).get("display_name"), "Sammy", "updated display name")

	# Relaunch: a fresh Backend restores the saved session and sees the update
	var relaunched := _backend(session)
	r = await relaunched.restore_session()
	check_eq(r["error"], "", "restore session")
	check(relaunched.is_signed_in(), "signed in after relaunch")
	check_eq(relaunched.profile().get("display_name"), "Sammy", "update persisted across relaunch")

	# Delete
	r = await relaunched.delete_account()
	check_eq(r["error"], "", "delete account")
	check(not relaunched.is_signed_in(), "signed out after delete")
	check(not FileAccess.file_exists(session), "saved session removed")
	r = await _backend().sign_in(email, PASSWORD)
	check_eq(r["error"], "Wrong email or password.", "deleted account can no longer sign in")


func test_duplicate_email_and_wrong_password_are_clear_errors() -> void:
	if not _needs_project():
		return
	var email := _email()
	var b := _backend()
	check_eq((await b.sign_up("First", email, PASSWORD))["error"], "", "first sign up")

	var dup := await _backend().sign_up("Second", email, PASSWORD)
	check_eq(dup["error"], "An account with that email already exists. Try signing in.", "duplicate email")
	var wrong := await _backend().sign_in(email, "not-the-password")
	check_eq(wrong["error"], "Wrong email or password.", "wrong password")
	var right := await _backend().sign_in(email, PASSWORD)
	check_eq(right["error"], "", "right password signs in")

	await b.delete_account()


func test_players_cannot_see_or_change_other_profiles() -> void:
	if not _needs_project():
		return
	var a := await _new_player("Alice")
	var b := await _new_player("Bob")
	if not (a.is_signed_in() and b.is_signed_in()):
		await a.delete_account()
		await b.delete_account()
		return  # sign-up failed (reported above), so there is nothing to compare
	var bob_id: String = b.profile().get("id", "")

	var seen := await a.rest(HTTPClient.METHOD_GET, "profiles?select=id")
	check_eq(seen["error"], "", "list profiles")
	check_eq(seen.get("data", []).size(), 1, "only your own row is visible")

	var edit := await a.rest(HTTPClient.METHOD_PATCH, "profiles?id=eq." + bob_id, {"display_name": "Hacked"})
	check_eq(edit.get("data", [null]).size(), 0, "update of another player's row matches nothing")
	var bob := await b.refresh_profile()
	check_eq(bob.get("profile", {}).get("display_name"), "Bob", "Bob's name unchanged")

	await a.delete_account()
	await b.delete_account()


func test_sign_out_forgets_the_saved_session() -> void:
	if not _needs_project():
		return
	var email := _email()
	var session := _session_file()
	var b := _backend(session)
	await b.sign_up("Leaver", email, PASSWORD)
	var r := await b.sign_out()
	check_eq(r["error"], "", "sign out")
	check(not b.is_signed_in(), "signed out")
	var relaunched := _backend(session)
	await relaunched.restore_session()
	check(not relaunched.is_signed_in(), "not signed in after relaunch")

	var again := _backend()
	await again.sign_in(email, PASSWORD)
	await again.delete_account()


func test_offline_relaunch_keeps_the_cached_profile() -> void:
	if not _needs_project():
		return
	var session := _session_file()
	var online := _backend(session)
	await online.sign_up("Offline Olly", _email(), PASSWORD)

	var offline := _backend(session, DEAD_URL, "key")
	var r := await offline.restore_session()
	check_eq(r["error"], "", "restore with no connection")
	check_eq(r.get("offline"), true, "reported as offline")
	check(offline.is_signed_in(), "still signed in")
	check_eq(offline.profile().get("display_name"), "Offline Olly", "cached profile available")
	var edit := await offline.update_profile({"display_name": "New"})
	check_eq(edit["error"], Backend.NO_CONNECTION, "editing offline is a clear error")

	await online.delete_account()
