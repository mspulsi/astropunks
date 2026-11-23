extends Screen
## S5. Edit one Loadout: name, Role, one Cosmetic per slot (owned only), delete.

const SLOT_NAMES := {"trail": "Trail", "outline": "Outline", "ring": "Avatar ring"}

var _id: String
var _name: LineEdit
var _role: OptionButton
var _slots := {}  # slot -> OptionButton; item metadata is the Cosmetic id ("" = none)
var _error: Label
var _save: Button
var _delete: Button
var _confirming := false


func build() -> void:
	_id = str(args.get("id", ""))
	var l: Dictionary = Store.find_loadout(_id)
	var root := page("Edit Loadout")
	if l.is_empty():
		root.add_child(label("That Loadout no longer exists.", true))
		return
	_name = LineEdit.new()
	_name.text = l["name"]
	_name.max_length = 32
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

	root.add_child(label("Cosmetics (only ones you own can be equipped)", true, 14))
	for slot in SLOT_NAMES:
		var row := HBoxContainer.new()
		var title := label(SLOT_NAMES[slot], false, 16, false)
		title.custom_minimum_size.x = 110
		row.add_child(title)
		var pick := OptionButton.new()
		pick.fit_to_longest_item = false  # long "(locked)" names would push past the screen edge
		pick.clip_text = true
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pick.custom_minimum_size.y = 44
		pick.add_item("None")
		pick.set_item_metadata(0, "")
		for c in Store.cosmetics:
			if c["slot"] != slot:
				continue
			var i := pick.item_count
			pick.add_item(c["name"] if c["owned"] else "%s  (locked)" % c["name"])
			pick.set_item_metadata(i, c["id"])
			pick.set_item_disabled(i, not c["owned"])
			if c["id"] in l["cosmetics"]:
				pick.select(i)
		row.add_child(pick)
		_slots[slot] = pick
		root.add_child(row)

	_error = label("")
	_error.add_theme_color_override("font_color", UI.WARN)
	root.add_child(_error)
	root.add_child(spacer())
	_save = button("Save", "Primary")
	_save.pressed.connect(_on_save)
	root.add_child(_save)
	_delete = button("Delete Loadout", "Danger")
	_delete.pressed.connect(_on_delete)
	root.add_child(_delete)


func _on_save() -> void:
	var equipped := []
	for slot in _slots:
		var pick: OptionButton = _slots[slot]
		var id: String = pick.get_item_metadata(pick.selected)
		if id != "":
			equipped.append(id)
	_busy(true)
	var err: String = await Store.save_loadout(_id, _name.text, _role.selected, equipped)
	if not is_inside_tree():
		return
	_busy(false)
	if err != "":
		_error.text = err
		return
	back.emit()


func _on_delete() -> void:
	if not _confirming:
		_confirming = true
		_delete.text = "Tap again to delete"
		return
	_busy(true)
	var err: String = await Store.delete_loadout(_id)
	if not is_inside_tree():
		return
	_busy(false)
	if err != "":
		_error.text = err
		return
	back.emit()


func _busy(on: bool) -> void:
	_error.text = ""
	_save.disabled = on
	_delete.disabled = on
