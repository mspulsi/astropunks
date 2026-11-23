class_name Loadouts
extends RefCounted
## Loadouts and the Cosmetic catalog on hosted Supabase (ticket 03), over the
## signed-in Backend. The database enforces the rules: equip only Cosmetics
## you own, one per slot, at most one active Loadout, and deleting the active
## one activates another. Test seam 2.
##
## Every call is a coroutine returning {"error": ""} plus data, or
## {"error": "<message for the player>"}.
##
## A Loadout: {id, name, role, is_active, cosmetic_ids: [String]}
##   role is a Tuning.ROLES key: "damager", "support_tank", "healer_enhancer".
## A Cosmetic: {id, name, slot, description, owned: bool}

const ROLES := ["damager", "support_tank", "healer_enhancer"]
const SLOTS := ["trail", "outline", "ring"]

var _backend: Backend


func _init(backend: Backend) -> void:
	_backend = backend


## The whole catalog, each Cosmetic marked with whether this player owns it.
func catalog() -> Dictionary:
	var all := await _backend.rest(HTTPClient.METHOD_GET, "cosmetics?select=id,name,slot,description&order=slot,name")
	if all["error"] != "":
		return all
	var owned := await _backend.rest(HTTPClient.METHOD_GET, "owned_cosmetics?select=cosmetic_id")
	if owned["error"] != "":
		return owned
	var owned_ids := {}
	for row: Dictionary in owned["data"]:
		owned_ids[row["cosmetic_id"]] = true
	var out := []
	for c: Dictionary in all["data"]:
		var item := c.duplicate()
		item["owned"] = owned_ids.has(c["id"])
		out.append(item)
	return {"error": "", "cosmetics": out}


## The player's Loadouts, oldest first.
func list() -> Dictionary:
	var r := await _backend.rest(HTTPClient.METHOD_GET,
		"loadouts?select=id,name,role,is_active,loadout_cosmetics(cosmetic_id)&order=created_at.asc")
	if r["error"] != "":
		return r
	var out := []
	for row: Dictionary in r["data"]:
		out.append(_from_row(row))
	return {"error": "", "loadouts": out}


func create(name: String, role: String) -> Dictionary:
	var err := _check(name, role)
	if err != "":
		return {"error": err}
	var r := await _backend.rest(HTTPClient.METHOD_POST, "loadouts?select=id,name,role,is_active",
		{"name": name.strip_edges(), "role": role})
	if r["error"] != "":
		return r
	return {"error": "", "loadout": _from_row(r["data"][0])}


## Changes name and/or role.
func update(id: String, fields: Dictionary) -> Dictionary:
	var body := {}
	if fields.has("name"):
		body["name"] = str(fields["name"]).strip_edges()
	if fields.has("role"):
		body["role"] = fields["role"]
	var err := _check(body.get("name", "ok"), body.get("role", "damager"))
	if err != "":
		return {"error": err}
	var r := await _backend.rest(HTTPClient.METHOD_PATCH, "loadouts?id=eq.%s&select=id" % id.uri_encode(), body)
	if r["error"] != "":
		return r
	if r["data"].is_empty():
		return {"error": "That Loadout no longer exists."}
	return {"error": ""}


## Replaces the equipped Cosmetics. All or nothing: if the database refuses
## any of them (not owned, two in one slot), nothing changes.
func set_cosmetics(id: String, cosmetic_ids: Array) -> Dictionary:
	var r := await _backend.rest(HTTPClient.METHOD_POST, "rpc/set_loadout_cosmetics",
		{"loadout_id": id, "cosmetic_ids": cosmetic_ids})
	if r["error"] != "":
		return {"error": _equip_message(r)}
	return {"error": ""}


func set_active(id: String) -> Dictionary:
	var r := await _backend.rest(HTTPClient.METHOD_POST, "rpc/set_active_loadout", {"loadout_id": id})
	return {"error": r["error"]}


## Deletes a Loadout and its equipped Cosmetics. If it was active, the database
## activates another one.
func delete(id: String) -> Dictionary:
	var r := await _backend.rest(HTTPClient.METHOD_DELETE, "loadouts?id=eq.%s" % id.uri_encode())
	return {"error": r["error"]}


static func _from_row(row: Dictionary) -> Dictionary:
	var ids := []
	for lc: Dictionary in row.get("loadout_cosmetics", []):
		ids.append(lc["cosmetic_id"])
	return {
		"id": row["id"], "name": row["name"], "role": row["role"],
		"is_active": row["is_active"], "cosmetic_ids": ids,
	}


static func _check(name: String, role: String) -> String:
	var n := name.strip_edges()
	if n == "":
		return "Give the Loadout a name."
	if n.length() > 32:
		return "Loadout names can be at most 32 characters."
	if not role in ROLES:
		return "Pick a Role."
	return ""


static func _equip_message(r: Dictionary) -> String:
	var data: Variant = r.get("data")
	var code := str(data.get("code", "")) if data is Dictionary else ""
	match code:
		"23503":  # foreign key: not owned, or not your Loadout
			return "You can only equip Cosmetics you own."
		"23505":  # primary key: two Cosmetics in one slot
			return "Only one Cosmetic per slot."
		"23502":  # not null: unknown Cosmetic
			return "That Cosmetic doesn't exist."
		"P0002":
			return "That Loadout no longer exists."
	return r["error"]
