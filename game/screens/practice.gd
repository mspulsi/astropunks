extends Screen
## Practice solo: pick a Role and a Level (the arena or the Outpost map), then play alone.

const ABOUT := {
	"damager": "Fast shots and an auto-aimed BLAST that hits every enemy in an area.",
	"support_tank": "Twice the health. STUN fires a wide shot that freezes every enemy along it.",
	"healer_enhancer": "Fragile. HEAL drops a zone at your feet: anyone standing in it heals and hits harder.",
}

var _role := "damager"
var _level := "practice"
var _about: Label


func build() -> void:
	var root := page("Practice")
	root.add_child(label("Play the practice Level alone to try a Role.", true))
	root.add_child(label("Role", true, 14))
	_about = label("", true, 15)
	root.add_child(role_picker(func(role: String):
		_role = role
		_about.text = ABOUT[role]))
	root.add_child(_about)
	root.add_child(label("Level", true, 14))
	root.add_child(level_picker(func(level: String): _level = level, _level))
	root.add_child(spacer())
	var start := button("Start", "Primary")
	start.pressed.connect(func(): navigate.emit("level", {"role": _role, "level": _level}))
	root.add_child(start)
