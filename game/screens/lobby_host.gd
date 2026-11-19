extends Screen
## S10. Placeholder Host Lobby with a fake Party. Start launches the
## single-device Level for now; real discovery and ENet come in ticket 08 and
## the Lobby work after it. On iPad the Join Code and the Party sit side by side.

const PARTY := [["Sam (you)", 1], ["Alex", 0], ["Jordan", 2]]


func build() -> void:
	var root := page("Your game", true, 900.0)
	var columns: BoxContainer = HBoxContainer.new() if is_wide() else VBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(columns)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 12)
	columns.add_child(left)
	var code_label := label("Join code", true)
	code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(code_label)
	var code := label("K7QM", false, 64 if is_wide() else 44)
	code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(code)
	var hint := label("Friends nearby see this game automatically, or can type the code.", true, 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(hint)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	columns.add_child(right)
	right.add_child(label("Party  %d / 10" % PARTY.size(), true))
	for p in PARTY:
		var row := card_row(right)
		var n := label(p[0])
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		var r := label(Store.ROLES[p[1]], false, 14, false)
		r.add_theme_color_override("font_color", UI.ROLE_COLORS[p[1]])
		row.add_child(r)
	right.add_child(spacer())
	right.add_child(label("Party size locks when you start. Until networking lands, Start plays a solo Level.", true, 14))
	var start := button("Start Level", "Primary")
	start.pressed.connect(func(): navigate.emit("level", {"role": "damager"}))
	right.add_child(start)
