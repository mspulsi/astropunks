extends Screen
## S10. Placeholder Host Lobby with a fake Party. Real discovery and ENet come in Milestone 0.

const PARTY := [["Sam (you)", 1], ["Alex", 0], ["Jordan", 2]]


func build() -> void:
	var root := page("Your game")
	var code_label := label("Join code", true)
	code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(code_label)
	var code := label("K7QM", false, 44)
	code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(code)
	root.add_child(label("Party  %d / 10" % PARTY.size(), true))
	for p in PARTY:
		var row := card_row(root)
		var n := label(p[0])
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		var r := label(Store.ROLES[p[1]], false, 14)
		r.add_theme_color_override("font_color", UI.ROLE_COLORS[p[1]])
		row.add_child(r)
	root.add_child(spacer())
	root.add_child(label("Party size locks when you start. Gameplay arrives in Milestone 0.", true, 14))
	var start := button("Start Level", "Primary")
	start.disabled = true
	root.add_child(start)
