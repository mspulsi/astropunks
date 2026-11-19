extends Screen
## S4. List, create, activate and delete Loadouts.

var _list: VBoxContainer


func build() -> void:
	var root := page("Loadouts")
	var add := button("＋ New Loadout", "Primary")
	add.pressed.connect(func():
		var l: Dictionary = Store.new_loadout()
		navigate.emit("loadout_edit", {"id": l["id"]}))
	root.add_child(add)
	_list = scroll_list(root)
	Store.changed.connect(_rebuild)
	_rebuild()


func _exit_tree() -> void:
	Store.changed.disconnect(_rebuild)


func _rebuild() -> void:
	clear(_list)
	if Store.loadouts.is_empty():
		_list.add_child(label("No Loadouts yet. Tap ＋ New Loadout to make one.", true))
	for l in Store.loadouts:
		var row := card_row(_list)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(label(l["name"]))
		var role := label(Store.ROLES[l["role"]], false, 14, false)
		role.add_theme_color_override("font_color", UI.ROLE_COLORS[l["role"]])
		info.add_child(role)
		row.add_child(info)
		var id: int = l["id"]
		if l["active"]:
			row.add_child(label("active", true, 14))
		else:
			var set_btn := Button.new()
			set_btn.text = "Use"
			set_btn.pressed.connect(func(): Store.set_active(id))
			row.add_child(set_btn)
		var edit := Button.new()
		edit.text = "Edit"
		edit.pressed.connect(func(): navigate.emit("loadout_edit", {"id": id}))
		row.add_child(edit)
