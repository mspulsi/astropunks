extends Node
## Stub data standing in for Supabase (ADR 0004) so the screens work before the
## backend is wired up. Replace the bodies with HTTP calls; keep the signatures.

signal changed

const ROLES := ["Damager", "Support/Tank", "Healer/Enhancer"]

var signed_in := false
var profile := {"display_name": "Sam", "email": "sam@example.com"}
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


func sign_in(email: String, password: String) -> String:
	if email.strip_edges() == "" or password == "":
		return "Enter your email and password."
	if not "@" in email:
		return "That email doesn't look right."
	signed_in = true
	profile["email"] = email.strip_edges()
	changed.emit()
	return ""


func create_account(display_name: String, email: String, password: String) -> String:
	if display_name.strip_edges() == "":
		return "Pick a display name."
	var err := sign_in(email, password)
	if err == "":
		profile["display_name"] = display_name.strip_edges()
		changed.emit()
	return err


func sign_out() -> void:
	signed_in = false
	changed.emit()


func delete_account() -> void:
	signed_in = false
	loadouts.clear()
	results.clear()
	changed.emit()


func update_profile(display_name: String) -> void:
	profile["display_name"] = display_name.strip_edges()
	changed.emit()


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
