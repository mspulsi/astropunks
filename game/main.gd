extends Control
## Navigation shell: owns the screen stack and swaps Screen scripts in and out.
## Screens ask to move with `navigate(name, args)` or `back`.
## Special args: `_root` clears the stack, `_replace_top` replaces the current screen.

const SCREENS := {
	"splash": preload("res://screens/splash.gd"),
	"sign_in": preload("res://screens/sign_in.gd"),
	"home": preload("res://screens/home.gd"),
	"loadouts": preload("res://screens/loadouts.gd"),
	"loadout_edit": preload("res://screens/loadout_edit.gd"),
	"history": preload("res://screens/history.gd"),
	"profile": preload("res://screens/profile.gd"),
	"permission": preload("res://screens/permission.gd"),
	"lobby_host": preload("res://screens/lobby_host.gd"),
	"join": preload("res://screens/join.gd"),
}

var _stack: Array = []  # entries are [name, args]
var _current: Screen


func _ready() -> void:
	theme = UI.make_theme()
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	if "--smoke" in OS.get_cmdline_user_args():
		_smoke()
	else:
		_go("splash")


func _go(screen: String, args: Dictionary = {}) -> void:
	if args.get("_root", false):
		_stack.clear()
	elif args.get("_replace_top", false) and not _stack.is_empty():
		_stack.pop_back()
	_stack.append([screen, args])
	_show(screen, args)


func _back() -> void:
	if _stack.size() <= 1:
		return
	_stack.pop_back()
	var top: Array = _stack.back()
	_show(top[0], top[1])


func _show(screen: String, args: Dictionary) -> void:
	if is_instance_valid(_current):
		_current.queue_free()
	var s: Screen = SCREENS[screen].new()
	s.args = args
	s.navigate.connect(_go)
	s.back.connect(_back)
	add_child(s)
	_current = s


## Visits every screen once and exercises the stub store, then quits.
## Run: Godot --headless --path game -- --smoke
func _smoke() -> void:
	Store.signed_in = true  # skip the network: the smoke test only checks screens build
	Store.profile = {"display_name": "Smoke", "email": "smoke@example.com"}
	var first_id: int = Store.loadouts[0]["id"]
	var plan := [
		["splash", {}], ["sign_in", {}], ["home", {}], ["loadouts", {}],
		["loadout_edit", {"id": first_id}], ["history", {}], ["profile", {}],
		["permission", {"next": "lobby_host"}], ["lobby_host", {}], ["join", {}],
	]
	for step in plan:
		_go(step[0], step[1])
		await get_tree().process_frame
		await get_tree().process_frame
		print("SMOKE ok screen ", step[0])
	var made: Dictionary = Store.new_loadout()
	Store.update_loadout(made["id"], {"name": "Smoke"})
	Store.delete_loadout(made["id"])
	Store.delete_result(Store.results[0]["id"])
	print("SMOKE ok store")
	get_tree().quit(0)
