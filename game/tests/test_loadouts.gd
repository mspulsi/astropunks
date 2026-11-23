extends "res://tests/case.gd"
## Test seam 2: Loadouts and Cosmetics against the hosted Supabase project
## (ticket 03). Each test signs up throwaway players and deletes them again.

const PASSWORD := "test-password-123"
const EMBER := "c0000000-0000-4000-8000-000000000001"   # trail, starter
const FROST := "c0000000-0000-4000-8000-000000000002"   # trail, starter
const NEON := "c0000000-0000-4000-8000-000000000003"    # outline, starter
const GOLD_RING := "c0000000-0000-4000-8000-000000000005"  # ring, not a starter


func _needs_project() -> bool:
	if not Backend.new().is_configured():
		skipped = "no supabase.cfg"
		return false
	return true


## Signs up a throwaway player; returns [Backend, Loadouts], or [] on failure.
func _player(name := "Tester") -> Array:
	var b := Backend.new()
	b.session_path = "user://test_session_%d_%d.cfg" % [Time.get_ticks_usec(), randi()]
	tree().root.add_child(b)
	var email := "coop-test-%d-%d@example.com" % [Time.get_unix_time_from_system(), randi() % 1000000]
	var r := await b.sign_up(name, email, PASSWORD)
	check_eq(r["error"], "", "sign up")
	return [b, Loadouts.new(b)] if r["error"] == "" else []


func _find(list: Array, id: String) -> Dictionary:
	for l: Dictionary in list:
		if l["id"] == id:
			return l
	return {}


func test_catalog_marks_starter_cosmetics_as_owned() -> void:
	if not _needs_project():
		return
	var p := await _player()
	if p.is_empty():
		return
	var r: Dictionary = await p[1].catalog()
	check_eq(r["error"], "", "read catalog")
	var owned := {}
	for c: Dictionary in r.get("cosmetics", []):
		owned[c["id"]] = c["owned"]
	check(r.get("cosmetics", []).size() >= 6, "catalog is seeded")
	check_eq(owned.get(EMBER), true, "starter owned")
	check_eq(owned.get(GOLD_RING), false, "non-starter not owned")
	await p[0].delete_account()


func test_loadout_create_read_update_activate_delete() -> void:
	if not _needs_project():
		return
	var p := await _player()
	if p.is_empty():
		return
	var lo: Loadouts = p[1]

	# Create: the first Loadout is active automatically, the second is not.
	var first := await lo.create("Frontline", "support_tank")
	check_eq(first["error"], "", "create first")
	var second := await lo.create("Fireworks", "damager")
	check_eq(second["error"], "", "create second")
	var a: String = first.get("loadout", {}).get("id", "")
	var b: String = second.get("loadout", {}).get("id", "")
	var list: Array = (await lo.list()).get("loadouts", [])
	check_eq(list.size(), 2, "two Loadouts")
	check_eq(_find(list, a).get("is_active"), true, "first is active")
	check_eq(_find(list, b).get("is_active"), false, "second is not")

	# Update: rename and change Role.
	check_eq((await lo.update(b, {"name": "Big Booms", "role": "healer_enhancer"}))["error"], "", "update")
	list = (await lo.list()).get("loadouts", [])
	check_eq(_find(list, b).get("name"), "Big Booms", "renamed")
	check_eq(_find(list, b).get("role"), "healer_enhancer", "Role changed")

	# Equip owned Cosmetics in different slots.
	check_eq((await lo.set_cosmetics(b, [EMBER, NEON]))["error"], "", "equip owned")
	list = (await lo.list()).get("loadouts", [])
	var equipped: Array = _find(list, b).get("cosmetic_ids", [])
	equipped.sort()
	check_eq(equipped, [EMBER, NEON], "both equipped")

	# Activate the second: the first is cleared.
	check_eq((await lo.set_active(b))["error"], "", "set active")
	list = (await lo.list()).get("loadouts", [])
	check_eq(_find(list, a).get("is_active"), false, "first cleared")
	check_eq(_find(list, b).get("is_active"), true, "second active")

	# Delete the active one: the other becomes active, and the equips are gone.
	check_eq((await lo.delete(b))["error"], "", "delete")
	list = (await lo.list()).get("loadouts", [])
	check_eq(list.size(), 1, "one left")
	check_eq(_find(list, a).get("is_active"), true, "remaining Loadout activated")
	var leftovers: Dictionary = await p[0].rest(HTTPClient.METHOD_GET, "loadout_cosmetics?loadout_id=eq." + b)
	check_eq(leftovers.get("data", [null]).size(), 0, "deleted Loadout's equips removed")

	# Deleting the account cascades through the remaining (active, equipped) Loadout.
	await lo.set_cosmetics(a, [FROST])
	check_eq((await p[0].delete_account())["error"], "", "account with Loadouts deletes cleanly")


func test_equipping_an_unowned_cosmetic_is_rejected_by_the_database() -> void:
	if not _needs_project():
		return
	var p := await _player()
	if p.is_empty():
		return
	var lo: Loadouts = p[1]
	var id: String = (await lo.create("Test", "damager")).get("loadout", {}).get("id", "")
	await lo.set_cosmetics(id, [NEON])

	var r := await lo.set_cosmetics(id, [EMBER, GOLD_RING])
	check_eq(r["error"], "You can only equip Cosmetics you own.", "unowned refused")
	var direct: Dictionary = await p[0].rest(HTTPClient.METHOD_POST, "loadout_cosmetics",
		{"loadout_id": id, "cosmetic_id": GOLD_RING})
	check(direct["error"] != "", "unowned refused even when written to the table directly")
	var list: Array = (await lo.list()).get("loadouts", [])
	check_eq(_find(list, id).get("cosmetic_ids"), [NEON], "refused save changed nothing")
	await p[0].delete_account()


func test_one_cosmetic_per_slot() -> void:
	if not _needs_project():
		return
	var p := await _player()
	if p.is_empty():
		return
	var lo: Loadouts = p[1]
	var id: String = (await lo.create("Test", "damager")).get("loadout", {}).get("id", "")
	var r := await lo.set_cosmetics(id, [EMBER, FROST])  # both are trails
	check_eq(r["error"], "Only one Cosmetic per slot.", "two trails refused")
	await p[0].delete_account()


func test_players_cannot_grant_themselves_cosmetics_or_edit_the_catalog() -> void:
	if not _needs_project():
		return
	var p := await _player()
	if p.is_empty():
		return
	var me: String = p[0].profile().get("id", "")
	var grant: Dictionary = await p[0].rest(HTTPClient.METHOD_POST, "owned_cosmetics",
		{"profile_id": me, "cosmetic_id": GOLD_RING})
	check(grant["error"] != "", "self-grant refused")
	var edit: Dictionary = await p[0].rest(HTTPClient.METHOD_PATCH, "cosmetics?id=eq." + EMBER, {"name": "Mine now"})
	check(edit["error"] != "" or edit.get("data", []).is_empty(), "catalog edit refused")
	var owned: Dictionary = await p[1].catalog()
	for c: Dictionary in owned.get("cosmetics", []):
		if c["id"] == GOLD_RING:
			check_eq(c["owned"], false, "still not owned")
		if c["id"] == EMBER:
			check_eq(c["name"], "Ember trail", "catalog unchanged")
	await p[0].delete_account()


func test_loadouts_are_private() -> void:
	if not _needs_project():
		return
	var alice := await _player("Alice")
	var bob := await _player("Bob")
	if alice.is_empty() or bob.is_empty():
		if not alice.is_empty():
			await alice[0].delete_account()
		if not bob.is_empty():
			await bob[0].delete_account()
		return
	var bobs: String = (await bob[1].create("Bob's", "damager")).get("loadout", {}).get("id", "")
	check_eq((await alice[1].list()).get("loadouts", [null]).size(), 0, "Alice sees none of Bob's Loadouts")
	check((await alice[1].set_cosmetics(bobs, [EMBER]))["error"] != "", "Alice cannot equip on Bob's Loadout")
	check((await alice[1].set_active(bobs))["error"] != "", "Alice cannot activate Bob's Loadout")
	await alice[1].delete(bobs)
	check_eq((await bob[1].list()).get("loadouts", []).size(), 1, "Alice's delete did not touch Bob's Loadout")
	await alice[0].delete_account()
	await bob[0].delete_account()
