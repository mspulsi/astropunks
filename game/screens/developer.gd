extends Screen
## Developer tools (debug builds only), moved off Home on 2026-12-02: the
## typed-address LAN test (ticket 08) and the Bluetooth spike screen (ticket 09).


func build() -> void:
	var root := page("Developer")
	root.add_child(label("Tools for testing; not part of the game.", true, 15))
	var lan := button("LAN test (typed address)")
	lan.pressed.connect(func(): navigate.emit("lan_test", {}))
	root.add_child(lan)
	var ble := button("Bluetooth test")
	ble.pressed.connect(func(): navigate.emit("ble_test", {}))
	root.add_child(ble)
