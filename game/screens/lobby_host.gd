extends Screen
## S10. The Host's Lobby (ticket 19). Hosting opens a game on the local network
## with a random Join Code, shown large; friends on the same Wi-Fi type it on
## their Join screen. The Party list shows each player's name, Role and ready
## state as it changes. Start unlocks once every joined player is ready, and the
## Party size locks then. Leaving this screen closes the game for everyone.
## Where Bluetooth is available (ticket 21), the Lobby is also advertised to
## phones nearby as "CG <code> <token>"; the token changes every minute, and a
## joiner presenting a token this Lobby never advertised is refused (ADR 0002).
## On iPad the Join Code and the Party sit side by side.
##
## args: code (optional, a Join Code to reuse).

const Tuning := preload("res://sim/tuning.gd")

var _code := ""
var _list: VBoxContainer
var _count: Label
var _status: Label
var _start: Button
var _level := "reach"
var _leaving_for_level := false
var _tokens: Array = []  # every Bluetooth token this Lobby advertised, newest first
const TOKEN_SECONDS := 60.0


func build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_code = args.get("code", NetSession.new_join_code(rng))
	var root := page("Your game", true, 900.0)
	var columns: BoxContainer = HBoxContainer.new() if is_wide() else VBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(columns)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 6)
	columns.add_child(left)
	var code_label := caption("Join code")
	code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(code_label)
	var code := label(_code, false, 64 if is_wide() else 48)
	code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	code.add_theme_font_override("font", UI.mono(true, 6))
	code.add_theme_color_override("font_color", UI.ACCENT)
	left.add_child(code)
	var hint := label("Friends on the same Wi-Fi tap Join a game and type this code.", true, 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(hint)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	columns.add_child(right)
	right.add_child(caption("Your Role"))
	right.add_child(role_picker(func(role: String): Net.set_role(role)))
	right.add_child(caption("Level"))
	right.add_child(level_picker(func(level: String): _level = level, _level))
	_count = label("", true)
	right.add_child(_count)
	_list = scroll_list(right)
	_status = label("", true, 14)
	right.add_child(_status)
	_start = button("Start Level", "Primary")
	_start.pressed.connect(_start_level)
	right.add_child(_start)

	Net.set_player_name(Store.profile.get("display_name", "Host"))
	Net.lobby_changed.connect(_show_party)
	var err := Net.host(NetSession.PORT, _code)
	if err != OK:
		_status.text = "Couldn't open a game on this network (error %d). Check Wi-Fi and try again." % err
		_start.disabled = true
		return
	_show_party(Net.lobby())
	_advertise()


## Advertises this Lobby over Bluetooth with a fresh token, then again every
## minute. Every earlier token stays valid: the first TestFlight test with
## friends (2026-12-07) had joiners refused because their phone remembered an
## older token (iOS caches what it heard), and only the last two were accepted.
func _advertise() -> void:
	if not BLE.available() or not is_inside_tree() or _leaving_for_level:
		return
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	_tokens.push_front(NetSession.new_join_code(rng))
	Net.set_ble_tokens(_tokens)
	# The address too (looked up each time: Wi-Fi may have changed), so joiners
	# on a big network still find this phone.
	BLE.plugin().start_advertising(NetSession.ble_name(_code, _tokens[0], NetSession.lan_address()))
	get_tree().create_timer(TOKEN_SECONDS).timeout.connect(_advertise)


func _show_party(players: Array) -> void:
	if not is_inside_tree():
		return
	for c in _list.get_children():
		c.queue_free()
	_count.text = "Party  %d / %d" % [players.size(), Tuning.MAX_PARTY]
	for p: Dictionary in players:
		var row := card_row(_list)
		var who: String = p["name"] + ("  (you)" if p["host"] else "")
		var n := label(who, false, 16, false)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		var i := maxi(Store.ROLE_KEYS.find(p["role"]), 0)
		var r := label(Store.ROLES[i], false, 14, false)
		r.add_theme_color_override("font_color", UI.ROLE_COLORS[i])
		row.add_child(r)
		if not p["host"]:
			var ready := label("  Ready" if p["ready"] else "  Not ready", true, 14, false)
			if p["ready"]:
				ready.add_theme_color_override("font_color", UI.ACCENT)
			row.add_child(ready)
	var waiting := players.size() > 1 and not Net.all_ready()
	_start.disabled = waiting
	if players.size() == 1:
		_status.text = "Waiting for friends to join. You can also start alone."
	elif waiting:
		_status.text = "Start unlocks when everyone is ready. The Party size locks when you start."
	else:
		_status.text = "Everyone is ready."


func _start_level() -> void:
	var players := Net.lobby()
	var origin: Vector2 = Simulation.map_of(Tuning.LEVELS[_level]).get("start", Vector2.ZERO)
	var party := []
	for i in players.size():
		var p: Dictionary = players[i]
		# Spread out on a small circle around the start spot so nobody overlaps.
		var at := origin + (Vector2.ZERO if players.size() == 1 else Vector2.from_angle(TAU * i / players.size()) * 70.0)
		party.append({"id": p["id"], "role": p["role"], "name": p["name"], "position": at})
	Net.start_level(party, _level)
	_leaving_for_level = true
	if BLE.available():
		BLE.plugin().stop_advertising()
	navigate.emit("level", {"net": "host", "me": NetSession.HOST_ID, "party": party, "level": _level,
		"via": "lobby", "_replace_top": true})


func _exit_tree() -> void:
	if Net.lobby_changed.is_connected(_show_party):
		Net.lobby_changed.disconnect(_show_party)
	if BLE.available():
		BLE.plugin().stop_advertising()
	if not _leaving_for_level:
		Net.close()  # closing the Lobby sends everyone back
