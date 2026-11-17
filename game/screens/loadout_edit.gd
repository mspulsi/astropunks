extends Screen
## S5. Edit one Loadout: name, Role, equipped Cosmetics (owned only), delete.

var _id: int
var _name: LineEdit
var _role: OptionButton
var _checks := {}  # cosmetic id -> CheckBox


func build() -> void:
	_id = args.get("id", -1)
	var l: Dictionary = Store.find_loadout(_id)
	var root := page("Edit Loadout")
	if l.is_empty():
		root.add_child(label("That Loadout no longer exists.", true))
		return
	_name = LineEdit.new()
	_name.text = l["name"]
	_name.custom_minimum_size.y = 48
	root.add_child(label("Name", true, 14))
	root.add_child(_name)
	root.add_child(label("Role", true, 14))
	_role = OptionButton.new()
	_role.custom_minimum_size.y = 48
	for r in Store.ROLES:
		_role.add_item(r)
	_role.select(l["role"])
	root.add_child(_role)
	root.add_child(label("Cosmetics", true, 14))
	for c in Store.cosmetics:
		var cb := CheckBox.new()
		cb.text = c["name"] if c["owned"] else "%s  (locked)" % c["name"]
		cb.disabled = not c["owned"]
		cb.button_pressed = c["id"] in l["cosmetics"]
		_checks[c["id"]] = cb
		root.add_child(cb)
	root.add_child(spacer())
	var save := button("Save", "Primary")
	save.pressed.connect(_save)
	root.add_child(save)
	var del := button("Delete Loadout", "Danger")
	del.pressed.connect(func():
		Store.delete_loadout(_id)
		back.emit())
	root.add_child(del)


func _save() -> void:
	var equipped := []
	for cid in _checks:
		if _checks[cid].button_pressed:
			equipped.append(cid)
	Store.update_loadout(_id, {
		"name": _name.text.strip_edges() if _name.text.strip_edges() != "" else "Untitled",
		"role": _role.selected,
		"cosmetics": equipped,
	})
	back.emit()
