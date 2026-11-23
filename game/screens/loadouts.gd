extends Screen
## S4. List, create, activate and delete Loadouts (saved in Supabase).

var _list: VBoxContainer
var _error: Label
var _add: Button


func build() -> void:
	var root := page("Loadouts")
	_add = button("＋ New Loadout", "Primary")
	_add.pressed.connect(_on_add)
	root.add_child(_add)
	_error = label("")
	_error.add_theme_color_override("font_color", UI.WARN)
	root.add_child(_error)
	_list = scroll_list(root)
	Store.changed.connect(_rebuild)
	_rebuild()
	if Store.loadouts.is_empty():
		_list.add_child(label("Loading…", true))
	_show_error(await Store.refresh_loadouts())


func _exit_tree() -> void:
	Store.changed.disconnect(_rebuild)


func _show_error(err: String) -> void:
	if is_inside_tree():
		_error.text = err
		_error.visible = err != ""


func _on_add() -> void:
	_add.disabled = true
	var r: Dictionary = await Store.create_loadout("New Loadout", 0)
	if not is_inside_tree():
		return
	_add.disabled = false
	if r["error"] != "":
		_show_error(r["error"])
		return
	navigate.emit("loadout_edit", {"id": r["id"]})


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
		var id: String = l["id"]
		if l["active"]:
			row.add_child(label("active", true, 14, false))
		else:
			var use := Button.new()
			use.text = "Use"
			use.pressed.connect(func():
				use.disabled = true
				_show_error(await Store.set_active(id)))
			row.add_child(use)
		var edit := Button.new()
		edit.text = "Edit"
		edit.pressed.connect(func(): navigate.emit("loadout_edit", {"id": id}))
		row.add_child(edit)
