extends Screen
## S7. Edit the display name, sign out, or delete the account (two-step confirm).

var _name: LineEdit
var _delete: Button
var _confirming := false


func build() -> void:
	var root := page("Profile")
	root.add_child(label("Display name", true, 14))
	_name = LineEdit.new()
	_name.text = Store.profile["display_name"]
	_name.custom_minimum_size.y = 48
	root.add_child(_name)
	root.add_child(label(Store.profile["email"], true, 14))
	var save := button("Save", "Primary")
	save.pressed.connect(func():
		Store.update_profile(_name.text)
		back.emit())
	root.add_child(save)
	root.add_child(spacer())
	var out := button("Sign out")
	out.pressed.connect(func():
		Store.sign_out()
		navigate.emit("sign_in", {"_root": true}))
	root.add_child(out)
	_delete = button("Delete account", "Danger")
	_delete.pressed.connect(_on_delete)
	root.add_child(_delete)


func _on_delete() -> void:
	if not _confirming:
		_confirming = true
		_delete.text = "Tap again to delete everything"
		return
	Store.delete_account()
	navigate.emit("sign_in", {"_root": true})
