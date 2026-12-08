extends Node
## App-wide state the screens read. Account, Profile, Loadouts and Cosmetics go
## through the Backend (hosted Supabase, ADR 0004). Level Results are queued on
## the device and uploaded when online (ticket 04, ADR 0005).

signal changed

const ROLES := ["Damager", "Support/Tank", "Healer/Enhancer"]
const ROLE_KEYS := Loadouts.ROLES  # the same order as ROLES

var backend: Backend
var signed_in := false
## The signed-in player's Profile: {id, display_name, avatar, email}.
var profile := {"display_name": "", "email": ""}
## Cached from the server by refresh_loadouts(). A Loadout here:
## {id, name, role (index into ROLES), cosmetics: [cosmetic ids], active}
var loadouts: Array = []
## The Cosmetic catalog: {id, name, slot, description, owned}
var cosmetics: Array = []
var _loadouts: Loadouts
## The active Loadout's Role as last seen, per player, so the Role tabs open on
## it before the Loadouts have loaded (they used to open on Damager, then jump).
const PREFS_PATH := "user://prefs.cfg"
var _prefs := ConfigFile.new()
var _sample := false
## The Level history, newest first, as shown: {id, title, detail, synced}.
var results: Array = []
var _results: LevelResults
var _syncing := false
## While results are queued, an upload is tried this often (seconds).
const SYNC_EVERY := 30.0


func _ready() -> void:
	backend = Backend.new()
	add_child(backend)
	_loadouts = Loadouts.new(backend)
	_prefs.load(PREFS_PATH)
	_results = LevelResults.new(backend)
	var timer := Timer.new()
	timer.wait_time = SYNC_EVERY
	timer.timeout.connect(func():
		if signed_in and not _sample and not _results.queued().is_empty():
			sync_results())
	add_child(timer)
	timer.start()


# --- Account (coroutines: use await; they return "" or an error message) -----

## Restores a saved session at launch. Works offline with the cached Profile.
func restore() -> void:
	if _sample:
		return
	if backend.is_configured():
		await backend.restore_session()
	_sync()
	if signed_in:
		sync_results()
		refresh_loadouts()


func sign_in(email: String, password: String) -> String:
	var r := await backend.sign_in(email, password)
	_sync()
	if signed_in:
		sync_results()
		refresh_loadouts()
	return r["error"]


func create_account(display_name: String, email: String, password: String) -> String:
	var r := await backend.sign_up(display_name, email, password)
	_sync()
	return r["error"]


func sign_out() -> void:
	await backend.sign_out()
	results.clear()
	_sync()


func delete_account() -> String:
	var results_file := _results.file_path()
	var r := await backend.delete_account()
	if r["error"] != "":
		return r["error"]
	DirAccess.remove_absolute(results_file)  # their queued and cached results
	loadouts.clear()
	cosmetics.clear()
	results.clear()
	_sync()
	return ""


func update_profile(display_name: String) -> String:
	var r := await backend.update_profile({"display_name": display_name})
	_sync()
	return r["error"]


func _sync() -> void:
	signed_in = backend.is_signed_in()
	profile = backend.profile() if signed_in else {"display_name": "", "email": ""}
	changed.emit()


# --- Loadouts and Cosmetics (hosted; coroutines returning "" or an error) ----

## Reloads the catalog and the player's Loadouts from the server. On failure
## (e.g. offline) the last loaded lists stay.
func refresh_loadouts() -> String:
	if _sample:
		return ""
	var cat := await _loadouts.catalog()
	if cat["error"] != "":
		return cat["error"]
	var lst := await _loadouts.list()
	if lst["error"] != "":
		return lst["error"]
	cosmetics = cat["cosmetics"]
	loadouts = lst["loadouts"].map(func(l: Dictionary) -> Dictionary: return {
		"id": l["id"], "name": l["name"], "role": maxi(ROLE_KEYS.find(l["role"]), 0),
		"cosmetics": l["cosmetic_ids"], "active": l["is_active"],
	})
	_prefs.set_value("active_role", str(profile.get("id", "")), active_role_key())
	_prefs.save(PREFS_PATH)
	changed.emit()
	return ""


## The Role key ("damager", ...) of the active Loadout, or "damager". Before
## the Loadouts have loaded: the one last seen on this device.
func active_role_key() -> String:
	for l in loadouts:
		if l["active"]:
			return ROLE_KEYS[l["role"]]
	if loadouts.is_empty() and not _sample:
		var saved := str(_prefs.get_value("active_role", str(profile.get("id", "")), ""))
		if saved in ROLE_KEYS:
			return saved
	return "damager"


func find_loadout(id: String) -> Dictionary:
	for l in loadouts:
		if l["id"] == id:
			return l
	return {}


## Creates a Loadout and returns {"error", "id"}.
func create_loadout(loadout_name: String, role: int) -> Dictionary:
	if _sample:
		return {"error": "Sample data can't be changed."}
	var r := await _loadouts.create(loadout_name, ROLE_KEYS[role])
	if r["error"] != "":
		return r
	await refresh_loadouts()
	return {"error": "", "id": r["loadout"]["id"]}


## Saves name, Role and equipped Cosmetics.
func save_loadout(id: String, loadout_name: String, role: int, cosmetic_ids: Array) -> String:
	if _sample:
		return "Sample data can't be changed."
	var r := await _loadouts.update(id, {"name": loadout_name, "role": ROLE_KEYS[role]})
	if r["error"] == "":
		r = await _loadouts.set_cosmetics(id, cosmetic_ids)
	await refresh_loadouts()
	return r["error"]


func set_active(id: String) -> String:
	if _sample:
		return "Sample data can't be changed."
	var r := await _loadouts.set_active(id)
	await refresh_loadouts()
	return r["error"]


func delete_loadout(id: String) -> String:
	if _sample:
		return "Sample data can't be changed."
	var r := await _loadouts.delete(id)
	await refresh_loadouts()
	return r["error"]


## Fills the screens with sample data and keeps them off the network. Used by
## the smoke test and the screenshot launch options, not by players.
func use_sample_data() -> void:
	_sample = true
	signed_in = true
	profile = {"display_name": "Sam", "email": "sam@example.com"}
	cosmetics = [
		{"id": "c1", "name": "Ember trail", "slot": "trail", "description": "", "owned": true},
		{"id": "c2", "name": "Frost trail", "slot": "trail", "description": "", "owned": true},
		{"id": "c3", "name": "Neon outline", "slot": "outline", "description": "", "owned": true},
		{"id": "c5", "name": "Gold avatar ring", "slot": "ring", "description": "", "owned": false},
	]
	loadouts = [
		{"id": "l1", "name": "Frontline", "role": 1, "cosmetics": ["c3"], "active": true},
		{"id": "l2", "name": "Fireworks", "role": 0, "cosmetics": ["c1"], "active": false},
		{"id": "l3", "name": "Medic", "role": 2, "cosmetics": [], "active": false},
	]
	results = [
		{"id": "r1", "title": "Warden's Reach · 4 players", "detail": "Won · 14:20 · Damager · Dec 4", "synced": true},
		{"id": "r2", "title": "Outpost · 2 players", "detail": "Failed · 9:05 · Healer/Enhancer · Dec 3", "synced": true},
		{"id": "r3", "title": "Warden's Reach · Solo", "detail": "Won · 17:42 · Support/Tank · Dec 3", "synced": false},
	]
	changed.emit()


# --- Level Results (ticket 04) --------------------------------------------------

## Records the player's own finished Level, then tries to upload it. Works
## offline: the result waits on the device (shown "queued") until it can go.
func record_result(level: String, role: String, party_size: int, outcome: String, seconds: float) -> void:
	if _sample or not signed_in:
		return
	_results.record(level, role, party_size, outcome, int(round(seconds)))
	await sync_results()


## Uploads anything queued, then reloads the history.
func sync_results() -> void:
	if _sample or not signed_in or _syncing:
		return
	_syncing = true
	await _results.sync()
	_syncing = false
	await refresh_results()


## Reloads the history (offline: the last list seen, plus anything queued).
func refresh_results() -> void:
	if _sample or not signed_in:
		return
	var r := await _results.list()
	results = r["results"].map(_shown)
	changed.emit()


## Returns "" or an error message (an uploaded result needs a connection).
func delete_result(id: String) -> String:
	if _sample:
		results = results.filter(func(r): return r["id"] != id)
		changed.emit()
		return ""
	var r := await _results.delete(id)
	await refresh_results()
	return r["error"]


## A Level Result as the history shows it.
func _shown(r: Dictionary) -> Dictionary:
	var level_name := str(r["level"])
	for choice in Screen.LEVEL_CHOICES:
		if choice[0] == r["level"]:
			level_name = choice[1]
	var players := "Solo" if r["party_size"] == 1 else "%d players" % r["party_size"]
	var secs: int = r["duration_seconds"]
	var role: String = ROLES[maxi(ROLE_KEYS.find(r["role"]), 0)]
	var when: Dictionary = Time.get_datetime_dict_from_unix_time(int(r["finished_at"]) + _utc_offset())
	const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
	return {
		"id": r["id"], "synced": r["synced"],
		"title": "%s · %s" % [level_name, players],
		"detail": "%s · %d:%02d · %s · %s %d" % ["Won" if r["outcome"] == "won" else "Failed",
			secs / 60, secs % 60, role, MONTHS[when["month"] - 1], when["day"]],
	}


static func _utc_offset() -> int:
	return int(Time.get_time_zone_from_system().get("bias", 0)) * 60
