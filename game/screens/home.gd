extends Screen
## S3. Home (restyled 2026-12-02): the Space Raiders wordmark and a greeting
## over the space backdrop, then a projected panel with big Host and Join
## actions, Practice below, and the player's own data (Loadouts, Level
## history, Profile) as a row at the bottom.
## Debug tools sit behind a small Developer link in debug builds.

const HOME_HEADER_HEIGHT := 250.0  # taller than other screens' header: the wordmark and greeting


func build() -> void:
	var sky := SpaceBackdrop.new()
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sky)
	var header := Control.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.offset_bottom = HOME_HEADER_HEIGHT
	add_child(header)
	var title := VBoxContainer.new()
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.offset_top = 40  # below the notch / Dynamic Island
	title.alignment = BoxContainer.ALIGNMENT_CENTER
	title.add_theme_constant_override("separation", 10)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(title)
	title.add_child(UI.wordmark(34))
	var hi := label("Hi, %s" % Store.profile.get("display_name", ""), false, 18, false)
	hi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hi.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	title.add_child(hi)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.offset_top = HOME_HEADER_HEIGHT
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)
	var side := func():
		var gutter := int(maxf(14.0, (size.x - 560.0) / 2.0))
		margin.add_theme_constant_override("margin_left", gutter)
		margin.add_theme_constant_override("margin_right", gutter)
	resized.connect(side)
	side.call()
	var panel := HoloPanel.new()
	margin.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	panel.add_child(col)

	col.add_child(_big("Host a game", "Primary", 84, 22, func(): navigate.emit("lobby_host", {})))
	col.add_child(_big("Join a game", "", 72, 20, func(): navigate.emit("join", {})))
	col.add_child(_big("Practice solo", "", 56, 17, func(): navigate.emit("practice", {})))
	col.add_child(spacer())

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	for item in [["Loadouts", "loadouts"], ["History", "history"], ["Profile", "profile"]]:
		var b := _big(item[0], "Ghost", 56, 13, func(): navigate.emit(item[1], {}))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	if OS.is_debug_build():
		var dev := Button.new()
		dev.text = "Developer ›"
		dev.flat = true
		dev.add_theme_font_size_override("font_size", 14)
		dev.add_theme_color_override("font_color", UI.MUTED)
		dev.pressed.connect(func(): navigate.emit("developer", {}))
		col.add_child(dev)


func _big(text: String, variation: String, height: float, font_size: int, on_press: Callable) -> Button:
	var b := button(text, variation)
	b.custom_minimum_size.y = height
	b.add_theme_font_size_override("font_size", font_size)
	b.pressed.connect(on_press)
	return b
