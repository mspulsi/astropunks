extends Node
## App-wide state the screens read. Account, Profile, Loadouts and Cosmetics go
## through the Backend (hosted Supabase, ADR 0004). Level Results are still stub
## data until ticket 04; keep their signatures when replacing them.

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
var _sample := false
var results := [
	{"id": 1, "title": "Level 1 · 4 players", "detail": "Won · 14:20", "synced": true},
	{"id": 2, "title": "Level 1 · 2 players", "detail": "Failed · 9:05", "synced": true},
	{"id": 3, "title": "Level 1 · 6 players", "detail": "Won · 17:42", "synced": false},
]
var _next_id := 100


func _ready() -> void:
	backend = Backend.new()
	add_child(backend)
	_loadouts = Loadouts.new(backend)


# --- Account (coroutines: use await; they return "" or an error message) -----

## Restores a saved session at launch. Works offline with the cached Profile.
func restore() -> void:
	if _sample:
		return
	if backend.is_configured():
		await backend.restore_session()
	_sync()


func sign_in(email: String, password: String) -> String:
	var r := await backend.sign_in(email, password)
	_sync()
	return r["error"]


func create_account(display_name: String, email: String, password: String) -> String:
	var r := await backend.sign_up(display_name, email, password)
	_sync()
	return r["error"]


func sign_out() -> void:
	await backend.sign_out()
	_sync()


func delete_account() -> String:
	var r := await backend.delete_account()
	if r["error"] != "":
		return r["error"]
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
	changed.emit()
	return ""


## The Role key ("damager", ...) of the active Loadout, or "damager".
func active_role_key() -> String:
	for l in loadouts:
		if l["active"]:
			return ROLE_KEYS[l["role"]]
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
	changed.emit()


# --- Level Results (stub data until ticket 04) ---------------------------------

func delete_result(id: int) -> void:
	results = results.filter(func(r): return r["id"] != id)
	changed.emit()
