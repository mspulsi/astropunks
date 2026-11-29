class_name BLE
extends RefCounted
## Access to the CoopBLE plugin (Bluetooth, tickets 09 and 21). It exists only
## on iOS and macOS builds that include the plugin; everywhere else (headless
## tests, other platforms) available() is false and the game works without it.


static func available() -> bool:
	return Engine.has_singleton("CoopBLE")


## The plugin singleton: start_advertising(name), stop_advertising(),
## start_scanning(), stop_scanning(), get_state(); signals found(name, rssi)
## and state_changed(state). Null when not available.
static func plugin() -> Object:
	return Engine.get_singleton("CoopBLE") if available() else null
