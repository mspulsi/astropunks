extends Screen
## S11. Placeholder Join screen: a fake "near you" list plus the Join Code fallback.

var _note: Label


func build() -> void:
	var root := page("Join a game")
	root.add_child(label("Games near you", true))
	var row := card_row(root)
	var info := label("Sam's game  ·  3 players")
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)
	var join := Button.new()
	join.text = "Join"
	join.pressed.connect(func(): navigate.emit("lobby_player", {}))
	row.add_child(join)
	root.add_child(spacer())
	root.add_child(label("Don't see it? Enter the code", true))
	var code := LineEdit.new()
	code.placeholder_text = "_ _ _ _"
	code.max_length = 4
	code.custom_minimum_size.y = 52
	code.alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(code)
	_note = label("", true, 14)
	root.add_child(_note)
	var go := button("Join with code", "Primary")
	go.pressed.connect(func():
		if code.text.strip_edges().length() == 4:
			navigate.emit("lobby_player", {})
		else:
			_note.text = "Join codes are 4 characters.")
	root.add_child(go)
