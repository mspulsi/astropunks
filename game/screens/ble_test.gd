extends Screen
## THROWAWAY spike screen for ticket 09 (debug builds only): checks that the
## CoopBLE plugin can advertise a name and see other devices advertising it,
## with signal strength. Run it on two devices (or the iPhone and the Mac).
## "Show all devices" lists everything Bluetooth the device hears, with the
## service UUIDs it announces, to diagnose what an advertiser actually sends.
## Not part of the game; ticket 21 builds the real Lobby feature.

const STALE_MS := 3000

var _state: Label
var _status: Label
var _name: LineEdit
var _all: CheckBox
var _list: VBoxContainer
var _seen := {}  # game advertisers: name -> {rssi, at}
var _raw := {}  # every device (when showing all): id -> {name, services, rssi, at}
var _ad_note := ""


func build() -> void:
	var root := page("Bluetooth test")
	if not BLE.available():
		root.add_child(label("Bluetooth isn't available here (the CoopBLE plugin only runs on iOS and macOS builds).", true))
		return
	var ble := BLE.plugin()
	_state = label("Bluetooth: %s" % ble.get_state(), true)
	root.add_child(_state)
	_status = label("", true, 14)
	root.add_child(_status)
	root.add_child(label("Name to advertise", true, 14))
	_name = LineEdit.new()
	_name.text = "CG TEST %06d" % (randi() % 1000000)
	root.add_child(_name)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	root.add_child(row)
	for b: Array in [["Advertise", func():
				_ad_note = "starting…"
				ble.start_advertising(_name.text)],
			["Stop ad", func():
				ble.stop_advertising()
				_ad_note = ""],
			["Scan", func(): ble.start_scanning()],
			["Stop scan", func():
				ble.stop_scanning()
				_seen.clear()
				_raw.clear()]]:
		var btn := button(b[0])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(b[1])
		row.add_child(btn)
	_all = CheckBox.new()
	_all.text = "Show all devices (diagnostics)"
	_all.toggled.connect(func(on: bool):
		ble.set_debug(on)
		_raw.clear())
	root.add_child(_all)
	root.add_child(label("Seen (name · signal · seconds ago; grey = not heard for 3 s)", true, 14))
	_list = scroll_list(root)
	ble.found.connect(_on_found)
	ble.seen.connect(_on_seen)
	ble.state_changed.connect(_on_state)
	ble.advertising.connect(_on_advertising)


func _on_found(found_name: String, rssi: int) -> void:
	_seen[found_name] = {"rssi": rssi, "at": Time.get_ticks_msec()}


func _on_seen(id: String, seen_name: String, services: String, rssi: int) -> void:
	_raw[id] = {"name": seen_name, "services": services, "rssi": rssi, "at": Time.get_ticks_msec()}


func _on_advertising(ok: bool, error: String) -> void:
	_ad_note = "" if ok else "failed: %s" % error


func _on_state(state: String) -> void:
	_state.text = "Bluetooth: %s" % state


func _process(_delta: float) -> void:
	if _list == null or Engine.get_process_frames() % 15 != 0:
		return
	var ble := BLE.plugin()
	var ad := "on" if ble.is_advertising() else ("off" if _ad_note == "" else _ad_note)
	_status.text = "Scanning: %s   ·   Advertising: %s" % ["on" if ble.is_scanning() else "off", ad]
	for c in _list.get_children():
		c.queue_free()
	var now := Time.get_ticks_msec()
	for n: String in _seen:
		_row("%s  ·  %d dBm  ·  %.0f s" % [n, _seen[n]["rssi"], (now - _seen[n]["at"]) / 1000.0], now - _seen[n]["at"] > STALE_MS, true)
	if _all.button_pressed:
		var ids := _raw.keys()
		ids.sort_custom(func(a: String, b: String) -> bool: return _raw[a]["rssi"] > _raw[b]["rssi"])
		for id: String in ids:
			var d: Dictionary = _raw[id]
			var services: String = d["services"] if d["services"] != "" else "no services"
			_row("%s  ·  %d dBm  ·  %s  ·  %s" % [d["name"] if d["name"] != "" else "(no name)", d["rssi"], services, id.left(8)],
				now - d["at"] > STALE_MS, false)


func _row(text: String, stale: bool, ours: bool) -> void:
	var row := card_row(_list)
	var l := label(text, stale, 13 if not ours else 15, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)


func _exit_tree() -> void:
	if BLE.available():
		var ble := BLE.plugin()
		ble.stop_scanning()
		ble.stop_advertising()
		ble.set_debug(false)
		for link in [[ble.found, _on_found], [ble.seen, _on_seen], [ble.state_changed, _on_state], [ble.advertising, _on_advertising]]:
			if (link[0] as Signal).is_connected(link[1]):
				(link[0] as Signal).disconnect(link[1])
