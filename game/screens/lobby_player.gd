extends Screen
## S12. The Player Lobby after joining (ticket 19): the Party as the Host sees
## it (names, Roles, ready), this player's Role (from their active Loadout,
## changeable here) and a Ready button. When the Host starts, the Level opens;
## if the Host closes the game, the player is sent back to Join with a note.
##
## args: host_name.

var _list: VBoxContainer
var _count: Label
var _ready_button: Button
var _leaving_for_level := false
var _refused := false


func build() -> void:
	var root := page("%s's game" % args.get("host_name", "Host"))
	_count = label("Party", true)
	root.add_child(_count)
	_list = scroll_list(root)
	var connecting := label("Connecting…", true)
	_list.add_child(connecting)
	root.add_child(caption("Your Role · duplicates are fine"))
	root.add_child(role_picker(func(role: String): Net.set_role(role)))
	_ready_button = button("I'm ready", "Primary")
	_ready_button.toggle_mode = true
	_ready_button.toggled.connect(func(on: bool):
		Net.set_ready(on)
		_ready_button.text = ("Ready! Waiting for the Host…" if on else "I'm ready").to_upper())
	root.add_child(_ready_button)
	var leave := button("Leave")
	leave.pressed.connect(func(): back.emit())
	root.add_child(leave)
	Net.lobby_changed.connect(_show_party)
	Net.started.connect(_on_started)
	Net.host_lost.connect(_on_host_lost)
	Net.refused.connect(_on_refused)


func _show_party(players: Array) -> void:
	if not is_inside_tree():
		return
	for c in _list.get_children():
		c.queue_free()
	_count.text = "Party  %d / 10" % players.size()
	var me := Net.my_id()
	for p: Dictionary in players:
		var row := card_row(_list)
		var who: String = str(p.get("name", "Player")) + ("  (host)" if p.get("host", false) else "") + ("  (you)" if p.get("id") == me else "")
		var n := label(who, false, 16, false)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		var i := maxi(Store.ROLE_KEYS.find(str(p.get("role", ""))), 0)
		var r := label(Store.ROLES[i], false, 14, false)
		r.add_theme_color_override("font_color", UI.ROLE_COLORS[i])
		row.add_child(r)
		if not p.get("host", false):
			var ready := label("  Ready" if p.get("ready", false) else "  Not ready", true, 14, false)
			if p.get("ready", false):
				ready.add_theme_color_override("font_color", UI.ACCENT)
			row.add_child(ready)


func _on_started(me: int, party: Array, level: String) -> void:
	_leaving_for_level = true
	navigate.emit("level", {"net": "client", "me": me, "party": party, "level": level, "via": "lobby",
		"rejoined": Net.joined_mid_level(), "_replace_top": true})


func _on_host_lost() -> void:
	if not _refused:
		navigate.emit("join", {"note": "The Host closed the game.", "_replace_top": true})


## The Host turned this player away (e.g. a wrong Bluetooth token, ticket 21).
func _on_refused(reason: String) -> void:
	_refused = true
	navigate.emit("join", {"note": reason, "_replace_top": true})


func _exit_tree() -> void:
	for link in [[Net.lobby_changed, _show_party], [Net.started, _on_started], [Net.host_lost, _on_host_lost], [Net.refused, _on_refused]]:
		if (link[0] as Signal).is_connected(link[1]):
			(link[0] as Signal).disconnect(link[1])
	if not _leaving_for_level:
		Net.close()
