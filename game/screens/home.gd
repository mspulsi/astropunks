extends Screen
## S3. Host or join a game; reach the player's own data.


func build() -> void:
	var root := page("Home", false)
	root.add_child(label("Hi, %s" % Store.profile["display_name"], true, 18))
	var host := button("Host a game", "Primary")
	host.custom_minimum_size.y = 72
	host.pressed.connect(func(): navigate.emit("lobby_host", {}))
	root.add_child(host)
	var join := button("Join a game")
	join.custom_minimum_size.y = 72
	join.pressed.connect(func(): navigate.emit("join", {}))
	root.add_child(join)
	var practice := button("Practice solo")
	practice.pressed.connect(func(): navigate.emit("practice", {}))
	root.add_child(practice)
	if OS.is_debug_build():
		# The typed-address test screen (ticket 08), kept for debugging now that
		# the Lobby with a Join Code exists (ticket 19).
		var lan := button("LAN test (debug)")
		lan.pressed.connect(func(): navigate.emit("lan_test", {}))
		root.add_child(lan)
		var ble := button("Bluetooth test (debug)")
		ble.pressed.connect(func(): navigate.emit("ble_test", {}))
		root.add_child(ble)
	root.add_child(spacer())
	for item in [["Loadouts", "loadouts"], ["Level history", "history"], ["Profile", "profile"]]:
		var b := button(item[0] + "  ›")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func(): navigate.emit(item[1], {}))
		root.add_child(b)
