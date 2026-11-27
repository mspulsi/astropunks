extends Screen
## Milestone 0 debug Lobby (ticket 08): host a game, or join one by typing
## the Host's address on the same Wi-Fi. No discovery, Join Code or Roles
## yet. Each player picks a Role here, and the Party is whoever is connected
## when the Host taps Start. The real Lobby replaces this in Milestone 1.
##
## args: auto ("host" | "join"), address, role, level (Tuning.LEVELS key the
## Host plays), autostart (Host starts as soon as someone joins), demo (bots
## play). Used by the -- --host / --join= flags.

const CFG := "user://lan.cfg"
const Tuning := preload("res://sim/tuning.gd")

var _address: LineEdit
var _host_btn: Button
var _join_btn: Button
var _status: Label
var _players: VBoxContainer
var _start: Button
var _role := "damager"
var _level := "practice"
var _leaving_for_level := false


func build() -> void:
	var root := page("LAN test")
	root.add_child(label("Play the practice Level together on the same Wi-Fi. One phone (or the Mac) hosts; the others join with the Host's address.", true, 15))
	root.add_child(label("Host address", true, 14))
	_address = LineEdit.new()
	_address.text = args.get("address", _saved_address())
	_address.placeholder_text = "192.168.1.20"
	_address.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER_DECIMAL
	_address.custom_minimum_size.y = 48
	root.add_child(_address)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	root.add_child(row)
	_host_btn = button("Host")
	_host_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_host_btn.pressed.connect(_host)
	row.add_child(_host_btn)
	_join_btn = button("Join", "Primary")
	_join_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_join_btn.pressed.connect(_join)
	row.add_child(_join_btn)
	root.add_child(label("Your Role", true, 14))
	root.add_child(role_picker(_on_role_picked, args.get("role", "")))
	_level = args.get("level", "practice")
	root.add_child(label("Level (the Host's choice is played)", true, 14))
	root.add_child(level_picker(func(level: String): _level = level, _level))
	_status = label("", true, 15)
	root.add_child(_status)
	_players = scroll_list(root)  # scrolls on its own, so Start always stays on screen
	_start = button("Start Level", "Primary")
	_start.visible = false
	_start.pressed.connect(_start_level)
	root.add_child(_start)

	Net.peer_joined.connect(_on_peer_joined)
	Net.peer_left.connect(_on_peer_changed)
	Net.peer_role_changed.connect(_on_peer_role_changed)
	Net.connected.connect(_on_connected)
	Net.connection_failed.connect(_on_failed)
	Net.host_lost.connect(_on_host_lost)
	Net.started.connect(_on_started)
	match args.get("auto", ""):
		"host":
			_host()
		"join":
			_join()


func _on_role_picked(role: String) -> void:
	_role = role
	Net.set_role(role)
	if Net.is_host():
		_on_peer_changed(0)


func _on_peer_role_changed(id: int, _role_key: String) -> void:
	_on_peer_changed(id)


func _role_name(key: String) -> String:
	return Store.ROLES[maxi(Store.ROLE_KEYS.find(key), 0)]


func _saved_address() -> String:
	var cfg := ConfigFile.new()
	cfg.load(CFG)
	return cfg.get_value("lan", "address", "127.0.0.1")


func _host() -> void:
	var err := Net.host()
	if err != OK:
		_status.text = "Couldn't host (error %d). Is another copy already hosting on this device?" % err
		return
	var addrs := NetSession.local_addresses()
	_status.text = "Hosting. Others join with: %s" % (", ".join(addrs) if not addrs.is_empty() else "127.0.0.1 (this device only)")
	_lock(true)
	_start.visible = true
	_on_peer_changed(0)


func _join() -> void:
	var address := _address.text.strip_edges()
	if not address.is_valid_ip_address():
		_status.text = "Type the Host's address, like 192.168.1.20."
		return
	var cfg := ConfigFile.new()
	cfg.set_value("lan", "address", address)
	cfg.save(CFG)
	if Net.join(address) != OK:
		_status.text = "Couldn't start joining."
		return
	_status.text = "Joining %s…" % address
	_lock(true)


func _lock(on: bool) -> void:
	_host_btn.disabled = on
	_join_btn.disabled = on
	_address.editable = not on


func _on_connected() -> void:
	_status.text = "Joined. Waiting for the Host to start the Level…"


func _on_failed() -> void:
	_status.text = "Couldn't reach a Host at that address. Check it, and that both are on the same Wi-Fi."
	_lock(false)


func _on_host_lost() -> void:
	_status.text = "The Host closed the game."
	_lock(false)


func _on_peer_joined(id: int) -> void:
	_on_peer_changed(id)
	if args.get("autostart", false):
		get_tree().create_timer(1.0).timeout.connect(func():
			if is_inside_tree() and not _leaving_for_level:
				_start_level())


func _on_peer_changed(_id: int) -> void:
	clear(_players)
	_player_row("You (Host)", _role)
	var ids := Net.peers()
	for i in ids.size():
		_player_row("Player %d" % (i + 2), Net.role_of(ids[i]))


func _player_row(who: String, role: String) -> void:
	var row := card_row(_players)
	var name_label := label(who, false, 16, false)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var role_label := label(_role_name(role), false, 16, false)
	role_label.add_theme_color_override("font_color", UI.ROLE_COLORS[maxi(Store.ROLE_KEYS.find(role), 0)])
	row.add_child(role_label)


func _start_level() -> void:
	var ids: Array[int] = [NetSession.HOST_ID]
	ids.append_array(Net.peers())
	var party := []
	var origin: Vector2 = Simulation.map_of(Tuning.LEVELS[_level]).get("start", Vector2.ZERO)
	for i in ids.size():
		# Start spread out on a small circle around the start spot so nobody overlaps.
		var at := origin + (Vector2.ZERO if ids.size() == 1 else Vector2.from_angle(TAU * i / ids.size()) * 70.0)
		var role := _role if ids[i] == NetSession.HOST_ID else Net.role_of(ids[i])
		party.append({"id": ids[i], "role": role, "position": at})
	Net.start_level(party, _level)
	_go_to_level("host", NetSession.HOST_ID, party)


func _on_started(me: int, party: Array, level: String) -> void:
	_go_to_level("client", me, party, level)


func _go_to_level(mode: String, me: int, party: Array, level := _level) -> void:
	_leaving_for_level = true
	navigate.emit("level", {
		"net": mode, "me": me, "party": party, "level": level,
		"demo": args.get("demo", false), "_replace_top": true,
	})


func _exit_tree() -> void:
	for link in [[Net.peer_joined, _on_peer_joined], [Net.peer_left, _on_peer_changed],
			[Net.peer_role_changed, _on_peer_role_changed],
			[Net.connected, _on_connected], [Net.connection_failed, _on_failed],
			[Net.host_lost, _on_host_lost], [Net.started, _on_started]]:
		(link[0] as Signal).disconnect(link[1])
	if not _leaving_for_level:
		Net.close()  # backed out: stop hosting or joining
