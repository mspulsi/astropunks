extends Screen
## S7. Edit the display name, sign out, or delete the account (two-step confirm).

var _name: LineEdit
var _error: Label
var _save: Button
var _out: Button
var _delete: Button
var _confirming := false


func build() -> void:
	var root := page("Profile")
	root.add_child(caption("Display name"))
	_name = LineEdit.new()
	_name.text = Store.profile.get("display_name", "")
	_name.max_length = 32
	_name.custom_minimum_size.y = 48
	root.add_child(_name)
	root.add_child(label(Store.profile.get("email", ""), true, 14))
	_error = label("")
	_error.add_theme_color_override("font_color", UI.WARN)
	root.add_child(_error)
	_save = button("Save", "Primary")
	_save.pressed.connect(_on_save)
	root.add_child(_save)
	root.add_child(spacer())
	_out = button("Sign out")
	_out.pressed.connect(_on_sign_out)
	root.add_child(_out)
	_delete = button("Delete account", "Danger")
	_delete.pressed.connect(_on_delete)
	root.add_child(_delete)


func _on_save() -> void:
	_set_busy(true)
	var err: String = await Store.update_profile(_name.text)
	if not is_inside_tree():
		return
	_set_busy(false)
	if err != "":
		_error.text = err
		return
	back.emit()


func _on_sign_out() -> void:
	_set_busy(true)
	await Store.sign_out()
	if is_inside_tree():
		navigate.emit("sign_in", {"_root": true})


func _on_delete() -> void:
	if not _confirming:
		_confirming = true
		_delete.text = ("Tap again to delete everything").to_upper()
		return
	_set_busy(true)
	var err: String = await Store.delete_account()
	if not is_inside_tree():
		return
	if err != "":
		_set_busy(false)
		_confirming = false
		_delete.text = ("Delete account").to_upper()
		_error.text = err
		return
	navigate.emit("sign_in", {"_root": true})


func _set_busy(busy: bool) -> void:
	_error.text = ""
	for b in [_save, _out, _delete]:
		b.disabled = busy
