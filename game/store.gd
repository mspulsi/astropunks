extends Node
## App-wide state the screens read. Account and Profile go through the Backend
## (hosted Supabase, ADR 0004). Loadouts, Cosmetics and Level Results are still
## stub data until tickets 03 and 04; keep their signatures when replacing them.

signal changed

const ROLES := ["Damager", "Support/Tank", "Healer/Enhancer"]

var backend: Backend
var signed_in := false
## The signed-in player's Profile: {id, display_name, avatar, email}.
var profile := {"display_name": "", "email": ""}
var cosmetics := [
	{"id": 1, "name": "Ember trail", "owned": true},
	{"id": 2, "name": "Neon outline", "owned": true},
	{"id": 3, "name": "Gold avatar ring", "owned": false},
]
var loadouts := [
	{"id": 1, "name": "Frontline", "role": 1, "cosmetics": [], "active": true},
	{"id": 2, "name": "Fireworks", "role": 0, "cosmetics": [1], "active": false},
	{"id": 3, "name": "Medic", "role": 2, "cosmetics": [], "active": false},
]
var results := [
	{"id": 1, "title": "Level 1 · 4 players", "detail": "Won · 14:20", "synced": true},
	{"id": 2, "title": "Level 1 · 2 players", "detail": "Failed · 9:05", "synced": true},
	{"id": 3, "title": "Level 1 · 6 players", "detail": "Won · 17:42", "synced": false},
]
var _next_id := 100


func _ready() -> void:
	backend = Backend.new()
	add_child(backend)


# --- Account (coroutines: use await; they return "" or an error message) -----

## Restores a saved session at launch. Works offline with the cached Profile.
func restore() -> void:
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


# --- Loadouts and Level Results (stub data) ------------------------------------

func find_loadout(id: int) -> Dictionary:
	for l in loadouts:
		if l["id"] == id:
			return l
	return {}


func new_loadout() -> Dictionary:
	_next_id += 1
	var l := {"id": _next_id, "name": "New Loadout", "role": 0, "cosmetics": [], "active": loadouts.is_empty()}
	loadouts.append(l)
	changed.emit()
	return l


func update_loadout(id: int, fields: Dictionary) -> void:
	var l := find_loadout(id)
	if l.is_empty():
		return
	for k in fields:
		l[k] = fields[k]
	changed.emit()


func set_active(id: int) -> void:
	for l in loadouts:
		l["active"] = l["id"] == id
	changed.emit()


func delete_loadout(id: int) -> void:
	var was_active: bool = find_loadout(id).get("active", false)
	loadouts = loadouts.filter(func(l): return l["id"] != id)
	if was_active and not loadouts.is_empty():
		loadouts[0]["active"] = true
	changed.emit()


func delete_result(id: int) -> void:
	results = results.filter(func(r): return r["id"] != id)
	changed.emit()
