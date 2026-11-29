extends Screen
## S11. Join a game by its Join Code (ticket 19). The phone looks for the Host
## with that code on the same Wi-Fi, connects, and opens the Player Lobby.
## (Games nearby showing up on their own comes with Bluetooth, ticket 21.)
##
## args: note (optional message, e.g. why the player was sent back here),
## code (optional: fill it in and join at once; a developer aid).

var _code: LineEdit
var _note: Label
var _go: Button
var _leaving_for_lobby := false
var _found := {}


func build() -> void:
	var root := page("Join a game")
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
	_found = await Net.find_host(code)
	if not is_inside_tree():
		return
	if _found.is_empty():
		_note.text = "No game with code %s on this Wi-Fi. Check the code, and that you're on the same Wi-Fi as the Host." % code
		_go.disabled = false
		return
	_note.text = "Found %s's game. Joining…" % _found.get("name", "the Host")
	if Net.join(_found["address"], _found["port"]) != OK:
		_on_failed()


func _on_connected() -> void:
	_leaving_for_lobby = true
	navigate.emit("lobby_player", {"host_name": _found.get("name", "Host"), "_replace_top": true})


func _on_failed() -> void:
	_note.text = "Found the game but couldn't connect. It may have just started; try again."
	_go.disabled = false


func _exit_tree() -> void:
	for link in [[Net.connected, _on_connected], [Net.connection_failed, _on_failed]]:
		if (link[0] as Signal).is_connected(link[1]):
			(link[0] as Signal).disconnect(link[1])
	if not _leaving_for_lobby and not Net.is_host():
		Net.close()
