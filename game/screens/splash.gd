extends Screen
## S1. Shows the title briefly, then goes to Home (saved session) or Sign in.


func build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	center.add_child(v)
	var logo := ColorRect.new()
	logo.color = UI.ACCENT
	logo.custom_minimum_size = Vector2(72, 72)
	logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(logo)
	var t := label("Co-op Game", false, 30)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s := label("Play together. In person.", true)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	var min_time := get_tree().create_timer(0.8)
	await Store.restore()
	if min_time.time_left > 0.0:
		await min_time.timeout
	if is_inside_tree():
		navigate.emit("home" if Store.signed_in else "sign_in", {"_root": true})
