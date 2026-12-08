class_name Backend
extends Node
## The data layer for hosted Supabase (ADR 0004): Auth over /auth/v1 and
## tables over /rest/v1, called with plain HTTP. Owns the signed-in session,
## keeps it on disk so it survives relaunch, and refreshes it when it expires.
## Test seam 2: tests call this directly, with no UI involved.
##
## Every call is a coroutine (use `await`) returning a Dictionary:
##   {"error": ""} on success, plus any data (e.g. "profile");
##   {"error": "<message for the player>"} on failure.
## With no connection the error is NO_CONNECTION and the saved session is kept.
##
## Must be in the scene tree, because each request runs on an HTTPRequest child.

const NO_CONNECTION := "No connection. Check your internet and try again."
const NOT_CONFIGURED := "The game server isn't set up (missing supabase.cfg)."
const CONFIG_PATH := "res://supabase.cfg"
const TIMEOUT_SECONDS := 15.0
const REFRESH_MARGIN_SECONDS := 60

## Where the session is saved. Tests point this at a throwaway file.
var session_path := "user://session.cfg"
## Tests: act as if there is no connection (every request fails with NO_CONNECTION).
var offline := false

var _url := ""
var _key := ""
var _session := {}  # access_token, refresh_token, expires_at, user_id, email
var _profile := {}  # last known Profile, cached so the app works offline


func _init(url := "", key := "") -> void:
	if url == "" and FileAccess.file_exists(CONFIG_PATH):
		var cfg := ConfigFile.new()
		if cfg.load(CONFIG_PATH) == OK:
			url = cfg.get_value("supabase", "url", "")
			key = cfg.get_value("supabase", "key", "")
	_url = url.trim_suffix("/").trim_suffix("/rest/v1").trim_suffix("/")
	_key = key


func is_configured() -> bool:
	return _url != "" and _key != ""


func is_signed_in() -> bool:
	return not _session.is_empty()


## The Profile as last seen: {id, display_name, avatar, email}. Empty when signed out.
func profile() -> Dictionary:
	return _profile.duplicate()


# --- Auth --------------------------------------------------------------------

func sign_up(display_name: String, email: String, password: String) -> Dictionary:
	var trimmed := display_name.strip_edges()
	if trimmed == "":
		return _fail("Pick a display name.")
	if trimmed.length() > 32:
		return _fail("Display names can be at most 32 characters.")
	var err := _check_credentials(email, password)
	if err != "":
		return _fail(err)
	var r := await _request(HTTPClient.METHOD_POST, "/auth/v1/signup",
		{"email": email.strip_edges(), "password": password, "data": {"display_name": trimmed}}, false)
	if r["error"] != "":
		return r
	if not r["data"] is Dictionary or not r["data"].has("access_token"):
		return _fail("Check your email to confirm your account, then sign in.")
	_start_session(r["data"])
	return await refresh_profile()


func sign_in(email: String, password: String) -> Dictionary:
	var err := _check_credentials(email, password)
	if err != "":
		return _fail(err)
	var r := await _request(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=password",
		{"email": email.strip_edges(), "password": password}, false)
	if r["error"] != "":
		return r
	_start_session(r["data"])
	return await refresh_profile()


## Loads the saved session at launch. Stays signed in when offline (using the
## cached Profile); signs out only if the server rejects the saved session.
func restore_session() -> Dictionary:
	_load()
	if not is_signed_in():
		return _fail("Not signed in.")
	return await refresh_profile()


## Always signs out locally; telling the server is best effort.
func sign_out() -> Dictionary:
	if is_signed_in() and await _ensure_fresh_token() == "":
		await _request(HTTPClient.METHOD_POST, "/auth/v1/logout", {})
	_clear()
	return _ok()


## Deletes the account and, through cascades, all of the player's data.
func delete_account() -> Dictionary:
	var r := await _authed(HTTPClient.METHOD_POST, "/rest/v1/rpc/delete_account", {})
	if r["error"] != "":
		return r
	_clear()
	return _ok()


# --- Profile -----------------------------------------------------------------

## Reads the player's Profile from the server (or keeps the cached copy offline).
func refresh_profile() -> Dictionary:
	var r := await _authed(HTTPClient.METHOD_GET,
		"/rest/v1/profiles?select=id,display_name,avatar&id=eq." + str(_session.get("user_id", "")), null)
	if r["error"] == NO_CONNECTION and not _profile.is_empty():
		return {"error": "", "profile": profile(), "offline": true}
	if r["error"] != "":
		return r
	if not r["data"] is Array or r["data"].is_empty():
		return _fail("Your profile could not be found.")
	_set_profile(r["data"][0])
	return {"error": "", "profile": profile()}


## Updates editable Profile fields: display_name and/or avatar.
func update_profile(fields: Dictionary) -> Dictionary:
	var body := {}
	if fields.has("display_name"):
		var trimmed := str(fields["display_name"]).strip_edges()
		if trimmed == "":
			return _fail("Pick a display name.")
		if trimmed.length() > 32:
			return _fail("Display names can be at most 32 characters.")
		body["display_name"] = trimmed
	if fields.has("avatar"):
		body["avatar"] = fields["avatar"]
	if body.is_empty():
		return {"error": "", "profile": profile()}
	var r := await _authed(HTTPClient.METHOD_PATCH,
		"/rest/v1/profiles?select=id,display_name,avatar&id=eq." + str(_session.get("user_id", "")), body)
	if r["error"] != "":
		return r
	if not r["data"] is Array or r["data"].is_empty():
		return _fail("Your profile could not be found.")
	_set_profile(r["data"][0])
	return {"error": "", "profile": profile()}


## Low-level escape hatch for other data modules (Loadouts, Level Results):
## a signed-in request to the REST API. Returns {"error", "data", "status"}.
func rest(method: int, path: String, body: Variant = null, extra_headers: Array = []) -> Dictionary:
	return await _authed(method, "/rest/v1/" + path.trim_prefix("/"), body, extra_headers)


# --- session -------------------------------------------------------------------

func _start_session(data: Dictionary) -> void:
	var user: Dictionary = data.get("user", {})
	_session = {
		"access_token": data.get("access_token", ""),
		"refresh_token": data.get("refresh_token", ""),
		"expires_at": int(data.get("expires_at", Time.get_unix_time_from_system() + int(data.get("expires_in", 3600)))),
		"user_id": user.get("id", _session.get("user_id", "")),
		"email": user.get("email", _session.get("email", "")),
	}
	_save()


func _set_profile(row: Dictionary) -> void:
	_profile = {
		"id": row.get("id", ""),
		"display_name": row.get("display_name", ""),
		"avatar": row.get("avatar"),
		"email": _session.get("email", ""),
	}
	_save()


## Returns "" when the access token is usable, else an error message.
## Clears the session if the server says the refresh token is no longer valid.
func _ensure_fresh_token() -> String:
	if not is_signed_in():
		return "You're signed out. Sign in again."
	if int(_session["expires_at"]) - Time.get_unix_time_from_system() > REFRESH_MARGIN_SECONDS:
		return ""
	var r := await _request(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=refresh_token",
		{"refresh_token": _session["refresh_token"]}, false)
	if r["error"] == NO_CONNECTION:
		return NO_CONNECTION
	if r["error"] != "":
		_clear()
		return "Your session expired. Sign in again."
	_start_session(r["data"])
	return ""


func _save() -> void:
	var cfg := ConfigFile.new()
	for k in _session:
		cfg.set_value("session", k, _session[k])
	for k in _profile:
		cfg.set_value("profile", k, _profile[k])
	cfg.save(session_path)


func _load() -> void:
	_session = {}
	_profile = {}
	var cfg := ConfigFile.new()
	if cfg.load(session_path) != OK or not cfg.has_section("session"):
		return
	for k in cfg.get_section_keys("session"):
		_session[k] = cfg.get_value("session", k)
	if cfg.has_section("profile"):
		for k in cfg.get_section_keys("profile"):
			_profile[k] = cfg.get_value("profile", k)


func _clear() -> void:
	_session = {}
	_profile = {}
	if FileAccess.file_exists(session_path):
		DirAccess.remove_absolute(session_path)


# --- HTTP ----------------------------------------------------------------------

func _authed(method: int, path: String, body: Variant, extra_headers: Array = []) -> Dictionary:
	var err := await _ensure_fresh_token()
	if err != "":
		return _fail(err)
	return await _request(method, path, body, true, extra_headers)


func _request(method: int, path: String, body: Variant, signed_in := true, extra_headers: Array = []) -> Dictionary:
	if not is_configured():
		return _fail(NOT_CONFIGURED)
	if offline:
		return _fail(NO_CONNECTION)
	var headers := ["apikey: " + _key, "Content-Type: application/json"]
	if signed_in:
		headers.append("Authorization: Bearer " + _session.get("access_token", ""))
	if method in [HTTPClient.METHOD_PATCH, HTTPClient.METHOD_POST] and path.begins_with("/rest/"):
		headers.append("Prefer: return=representation")
	headers.append_array(extra_headers)
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT_SECONDS
	add_child(http)
	var send := "" if body == null else JSON.stringify(body)
	if http.request(_url + path, PackedStringArray(headers), method, send) != OK:
		http.queue_free()
		return _fail(NO_CONNECTION)
	var res: Array = await http.request_completed
	http.queue_free()
	if res[0] != HTTPRequest.RESULT_SUCCESS:
		return _fail(NO_CONNECTION)
	var status: int = res[1]
	var text: String = (res[3] as PackedByteArray).get_string_from_utf8()
	var data: Variant = JSON.parse_string(text) if text != "" else null
	if status >= 200 and status < 300:
		return {"error": "", "data": data, "status": status}
	return {"error": _message_for(status, data), "data": data, "status": status}


## Turns a Supabase error response into a message a player can act on.
static func _message_for(status: int, data: Variant) -> String:
	var d: Dictionary = data if data is Dictionary else {}
	var code := str(d.get("error_code", d.get("code", "")))
	match code:
		"invalid_credentials":
			return "Wrong email or password."
		"user_already_exists", "email_exists":
			return "An account with that email already exists. Try signing in."
		"weak_password":
			return "That password is too weak. Use at least 6 characters."
		"email_address_invalid", "validation_failed":
			return "That email doesn't look right."
		"over_request_rate_limit", "over_email_send_rate_limit":
			return "Too many attempts. Wait a minute and try again."
		"23514":
			return "That value isn't allowed."
	var msg := str(d.get("msg", d.get("message", d.get("error_description", ""))))
	return msg if msg != "" else "Something went wrong (HTTP %d). Try again." % status


static func _check_credentials(email: String, password: String) -> String:
	if email.strip_edges() == "" or password == "":
		return "Enter your email and password."
	if not "@" in email:
		return "That email doesn't look right."
	return ""


static func _ok() -> Dictionary:
	return {"error": ""}


static func _fail(message: String) -> Dictionary:
	return {"error": message}
