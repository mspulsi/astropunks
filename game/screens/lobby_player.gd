extends Screen
## S12. Placeholder Player Lobby after joining: the Party so far, this
## player's Role (from their active Loadout, changeable here) and a wait for
## the Host. Real joining comes with the Lobby work after ticket 09.

const PARTY := [["Jordan (host)", 1], ["Alex", 0]]

var _role: OptionButton


func build() -> void:
	var root := page("%s's game" % PARTY[0][0].split(" ")[0])
	root.add_child(label("Party  %d / 10" % (PARTY.size() + 1), true))
	for p in PARTY:
		var row := card_row(root)
		var n := label(p[0])
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(n)
		var r := label(Store.ROLES[p[1]], false, 14, false)
		r.add_theme_color_override("font_color", UI.ROLE_COLORS[p[1]])
		row.add_child(r)
	var me := card_row(root)
	var n := label("%s (you)" % Store.profile.get("display_name", "You"))
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	me.add_child(n)
	_role = OptionButton.new()
	for r in Store.ROLES:
		_role.add_item(r)
	_role.select(_active_role())
	me.add_child(_role)
	root.add_child(label("Your Role comes from your active Loadout. Duplicates are fine.", true, 14))
	root.add_child(spacer())
	var wait := label("Waiting for the Host to start…", false, 18)
	wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(wait)
	var leave := button("Leave Lobby")
	leave.pressed.connect(func(): navigate.emit("home", {"_root": true}))
	root.add_child(leave)


func _active_role() -> int:
	for l in Store.loadouts:
		if l["active"]:
			return l["role"]
	return 0
