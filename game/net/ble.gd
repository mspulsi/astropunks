class_name BLE
extends RefCounted
## Access to the CoopBLE plugin (Bluetooth, tickets 09 and 21). It exists only
## on iOS and macOS builds that include the plugin; everywhere else (headless
## tests, other platforms) available() is false and the game works without it.
## On a Mac it is used only when the game is run with `-- --ble`: macOS kills an
## app that touches Bluetooth without a usage description, which the stock
## Godot app lacks (use native/coop_ble/mac_test_godot.sh's copy for that).


static func available() -> bool:
	if not Engine.has_singleton("CoopBLE"):
		return false
	return OS.has_feature("mobile") or "--ble" in OS.get_cmdline_user_args()


## The plugin singleton: start_advertising(name), stop_advertising(),
## start_scanning(), stop_scanning(), get_state(); signals found(name, rssi)
## and state_changed(state). Null when not available.
static func plugin() -> Object:
	return Engine.get_singleton("CoopBLE") if available() else null
