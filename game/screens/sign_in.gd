extends Screen
## S2. Sign in or create an account (Supabase Auth, ADR 0004).

var _creating := false
var _name: LineEdit
var _email: LineEdit
var _password: LineEdit
var _error: Label
var _submit: Button
var _toggle: Button


func build() -> void:
	var root := page("Sign in", false)
	_name = LineEdit.new()
	_name.placeholder_text = "Display name"
	_email = LineEdit.new()
	_email.placeholder_text = "Email"
	_password = LineEdit.new()
	_password.placeholder_text = "Password"
	_password.secret = true
	for f in [_name, _email, _password]:
		f.custom_minimum_size.y = 48
		root.add_child(f)
	_error = label("", false)
	_error.add_theme_color_override("font_color", UI.WARN)
	root.add_child(_error)
	_submit = button("Sign in", "Primary")
	_submit.pressed.connect(_on_submit)
	root.add_child(_submit)
	root.add_child(spacer())
	_toggle = button("Create account")
	_toggle.pressed.connect(func():
		_creating = not _creating
		_refresh())
	root.add_child(_toggle)
	_refresh()


func _refresh() -> void:
	_name.visible = _creating
	_submit.text = ("Create account" if _creating else "Sign in").to_upper()
	_toggle.text = ("I already have an account" if _creating else "Create account").to_upper()
	_error.text = ""


func _on_submit() -> void:
	_error.text = ""
	_set_busy(true)
	var err: String
	if _creating:
		err = await Store.create_account(_name.text, _email.text, _password.text)
	else:
		err = await Store.sign_in(_email.text, _password.text)
	if not is_inside_tree():
		return
	_set_busy(false)
	if err != "":
		_error.text = err
		return
	navigate.emit("home", {"_root": true})


func _set_busy(busy: bool) -> void:
	_submit.disabled = busy
	_toggle.disabled = busy
	if busy:
		_submit.text = ("Creating account…" if _creating else "Signing in…").to_upper()
	else:
		_submit.text = ("Create account" if _creating else "Sign in").to_upper()
