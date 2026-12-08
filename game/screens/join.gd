extends Screen
## S11. Join a game (tickets 19 and 21). Where Bluetooth is available, games
## nearby are listed (Hosts advertising "CG <code> <token>") and join with one
## tap; otherwise, or for any game, the player types the Join Code. Either way
## the phone looks for that Host on the same Wi-Fi, connects with the Host's
## Bluetooth token if it heard one (the Host refuses a wrong or stale token),
## and opens the Player Lobby.
##
## args: note (optional message, e.g. why the player was sent back here),
## code (optional: fill it in and join at once; a developer aid).

var _code: LineEdit
var _note: Label
var _go: Button
var _leaving_for_lobby := false
var _found := {}
var _nearby := {}  # code -> {token, rssi, at}: Lobbies heard over Bluetooth
var _nearby_list: VBoxContainer
var _ble_note: Label
const NEARBY_MS := 5000  # a Lobby not heard for this long drops off the list


func build() -> void:
	var root := page("Join a game")
	if BLE.available():
		root.add_child(label("Games nearby", true))
		_nearby_list = VBoxContainer.new()
		_nearby_list.add_theme_constant_override("separation", 8)
		root.add_child(_nearby_list)
		_ble_note = label("Looking…", true, 14)
		root.add_child(_ble_note)
		var ble := BLE.plugin()
		ble.found.connect(_on_found)
		ble.state_changed.connect(_on_ble_state)
		ble.start_scanning()
		root.add_child(label("Or type the code on the Host's screen.", true))
	else:
		root.add_child(label("Type the code on the Host's screen.", true))
	_code = LineEdit.new()
	_code.placeholder_text = "_ _ _ _"
	_code.max_length = 4
	_code.custom_minimum_size.y = 72
	_code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code.add_theme_font_size_override("font_size", 36)
	_code.text_changed.connect(func(t: String):
		var up := t.to_upper()
		if up != t:
			var at := _code.caret_column
			_code.text = up
			_code.caret_column = at)
	_code.text_submitted.connect(func(_t: String): _join())
	root.add_child(_code)
	_note = label(args.get("note", ""), true, 15)
	root.add_child(_note)
	root.add_child(spacer())
	_go = button("Join", "Primary")
	_go.pressed.connect(_join)
	root.add_child(_go)
	Net.connected.connect(_on_connected)
	Net.connection_failed.connect(_on_failed)
	Net.refused.connect(_on_refused)
	if args.has("code"):
		_code.text = args["code"]
		_join.call_deferred()


func _join() -> void:
	var code := _code.text.strip_edges().to_upper()
	if code.length() != 4 or not Array(code.split("")).all(func(ch: String) -> bool: return NetSession.CODE_ALPHABET.contains(ch)):
		_note.text = "Join codes are 4 letters and numbers, like K7QM."
		return
	_go.disabled = true
	_note.text = "Looking for game %s…" % code
	Net.set_player_name(Store.profile.get("display_name", "Player"))
	Net.set_role(Store.active_role_key())
	Net.set_ready(false)
	Net.set_ble_token(_nearby[code]["token"] if _nearby.has(code) else "")
	_found = await Net.find_host(code, NetSession.DISCOVERY_PORT, 3.0, _nearby[code].get("address", "") if _nearby.has(code) else "")
	if not is_inside_tree():
		return
	if _found.is_empty():
		if _nearby.has(code):
			# Heard over Bluetooth, so it's nearby: the network is in the way.
			_note.text = ("Game %s is nearby but this phone can't reach it over Wi-Fi. Check you're on the same Wi-Fi as the Host, "
				+ "and that Local Network is on for Astropunks (Settings > Astropunks). School and guest Wi-Fi often block "
				+ "phones from reaching each other: then have the Host turn on Personal Hotspot and join that.") % code
		else:
			_note.text = "No game with code %s on this Wi-Fi. Check the code, and that you're on the same Wi-Fi as the Host." % code
		_go.disabled = false
		return
	_note.text = "Found %s's game. Joining…" % _found.get("name", "the Host")
	if Net.join(_found["address"], _found["port"]) != OK:
		_on_failed()


# --- games nearby over Bluetooth (ticket 21) ------------------------------------

func _on_found(advertised: String, rssi: int) -> void:
	var lobby := NetSession.parse_ble_name(advertised)
	if not lobby.is_empty():
		_nearby[lobby["code"]] = {"token": lobby["token"], "address": lobby["address"], "rssi": rssi, "at": Time.get_ticks_msec()}


## Bluetooth off or denied: say why nothing shows; the code still works.
func _on_ble_state(state: String) -> void:
	match state:
		"on":
			_ble_note.text = "Looking…" if _nearby.is_empty() else ""
		"off":
			_ble_note.text = "Bluetooth is off, so games nearby won't show. You can still type the code."
		"unauthorized":
			_ble_note.text = "Bluetooth isn't allowed for Astropunks (Settings > Astropunks), so games nearby won't show. You can still type the code."
		"unsupported":
			_ble_note.text = "This device can't find games over Bluetooth. Type the code instead."


func _process(_delta: float) -> void:
	if _nearby_list == null or Engine.get_process_frames() % 20 != 0:
		return
	var now := Time.get_ticks_msec()
	for code in _nearby.keys():
		if now - _nearby[code]["at"] > NEARBY_MS:
			_nearby.erase(code)
	var shown := _nearby_list.get_children().map(func(c: Node) -> String: return c.get_meta("code", ""))
	if shown == _nearby.keys():
		return
	for c in _nearby_list.get_children():
		c.queue_free()
	for code: String in _nearby:
		var row := card_row(_nearby_list)
		row.get_parent().set_meta("code", code)
		var info := label("Game %s" % code, false, 18, false)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		var go := Button.new()
		go.text = "JOIN"
		go.custom_minimum_size = Vector2(96, 44)
		go.pressed.connect(func():
			_code.text = code
			_join())
		row.add_child(go)
	if BLE.plugin().get_state() == "on":
		_ble_note.text = "" if not _nearby.is_empty() else "Looking…"


func _on_refused(reason: String) -> void:
	_note.text = reason
	_go.disabled = false


func _on_connected() -> void:
	_leaving_for_lobby = true
	navigate.emit("lobby_player", {"host_name": _found.get("name", "Host"), "_replace_top": true})


func _on_failed() -> void:
	_note.text = "Found the game but couldn't connect. It may have just started; try again."
	_go.disabled = false


func _exit_tree() -> void:
	for link in [[Net.connected, _on_connected], [Net.connection_failed, _on_failed], [Net.refused, _on_refused]]:
		if (link[0] as Signal).is_connected(link[1]):
			(link[0] as Signal).disconnect(link[1])
	if BLE.available():
		var ble := BLE.plugin()
		ble.stop_scanning()
		for link in [[ble.found, _on_found], [ble.state_changed, _on_ble_state]]:
			if (link[0] as Signal).is_connected(link[1]):
				(link[0] as Signal).disconnect(link[1])
	if not _leaving_for_lobby and not Net.is_host():
		Net.close()
