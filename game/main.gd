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
	"lobby_host": preload("res://screens/lobby_host.gd"),
	"ble_test": preload("res://screens/ble_test.gd"),
	"developer": preload("res://screens/developer.gd"),
	"join": preload("res://screens/join.gd"),
	"lobby_player": preload("res://screens/lobby_player.gd"),
	"level": preload("res://level/level.gd"),
	"level_end": preload("res://screens/level_end.gd"),
	"lan_test": preload("res://screens/lan_test.gd"),
	"practice": preload("res://screens/practice.gd"),
}

var _stack: Array = []  # entries are [name, args]
var _current: Screen


func _ready() -> void:
	UI.set_landscape(false)
	theme = UI.make_theme()
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var user_args := OS.get_cmdline_user_args()
	if "--smoke" in user_args:
		_smoke()
		return
	_capture_later(user_args)
	for arg in user_args:
		if arg.begins_with("--screen="):
			_open_for_capture(arg.trim_prefix("--screen="), "--demo" in user_args)
			return
	if "--host" in user_args or Array(user_args).any(func(a: String) -> bool: return a.begins_with("--join=")):
		_open_lan_test(user_args)
		return
	_go("splash")


## Developer aid for two instances on one computer (ticket 08):
##   -- --host [--autostart] [--demo]      host the LAN test game
##   -- --join=127.0.0.1 [--demo]          join it
## Either takes --role=<damager|support_tank|healer_enhancer>; the Host also --level=<practice|outpost>.
## --autostart starts the Level as soon as someone joins; --demo lets bots play.
func _open_lan_test(user_args: PackedStringArray) -> void:
	Store.use_sample_data()
	var args := {"demo": "--demo" in user_args, "autostart": "--autostart" in user_args, "auto": "host"}
	for arg in user_args:
		if arg.begins_with("--join="):
			args.merge({"auto": "join", "address": arg.trim_prefix("--join=")}, true)
		elif arg.begins_with("--role="):
			args["role"] = arg.trim_prefix("--role=")
		elif arg.begins_with("--level="):
			args["level"] = arg.trim_prefix("--level=")
	_go("home", {"_root": true})
	_go("lan_test", args)


## Developer aid for screenshots and recordings: opens one screen directly with
## a sample signed-in Profile, e.g.  -- --screen=level --demo [--role=support_tank] [--level=outpost]
## Lobby: -- --screen=lobby_host --code=TEST hosts with that Join Code, and
## -- --screen=join --code=TEST joins it on its own (two instances, ticket 19).
## With --demo the Level is played by a bot. With --capture=<png> --after=<s>
## it saves a screenshot after that many seconds and quits.
func _open_for_capture(screen: String, demo: bool) -> void:
	Store.use_sample_data()
	var args := {"demo": demo}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--role="):
			args["role"] = arg.trim_prefix("--role=")
		elif arg.begins_with("--level="):
			args["level"] = arg.trim_prefix("--level=")
		elif arg.begins_with("--code="):
			args["code"] = arg.trim_prefix("--code=").to_upper()
	match screen:
		"loadout_edit":
			args["id"] = Store.loadouts[0]["id"]
		"level_end":
			args.merge({"outcome": "won", "time": 812.0, "areas": 12, "areas_cleared": 12, "kills": 54, "party_size": 1})
	_go("home", {"_root": true})
	if screen != "home":
		_go(screen, args)


## --capture=<png> [--after=<s>]: save a screenshot after that many seconds, then quit.
func _capture_later(user_args: PackedStringArray) -> void:
	var capture := ""
	var after := 2.0
	for arg in user_args:
		if arg.begins_with("--capture="):
			capture = arg.trim_prefix("--capture=")
		elif arg.begins_with("--after="):
			after = arg.trim_prefix("--after=").to_float()
	if capture != "":
		get_tree().create_timer(after).timeout.connect(func():
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(capture)
			get_tree().quit())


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


## Visits every screen once with sample data (no network), then quits.
## Run: Godot --headless --path game -- --smoke
func _smoke() -> void:
	Store.use_sample_data()
	var first_id: String = Store.loadouts[0]["id"]
	var plan := [
		["splash", {}], ["sign_in", {}], ["home", {}], ["loadouts", {}],
		["loadout_edit", {"id": first_id}], ["history", {}], ["profile", {}],
		["lobby_host", {}], ["join", {}], ["ble_test", {}], ["developer", {}],
		["lobby_player", {}], ["lan_test", {}], ["practice", {}], ["level", {"role": "support_tank"}], ["level", {"role": "damager", "level": "outpost"}],
		["level_end", {"outcome": "won", "time": 812.0, "areas": 12, "areas_cleared": 12, "kills": 54}],
		["home", {}],
	]
	for step in plan:
		_go(step[0], step[1])
		await get_tree().process_frame
		await get_tree().process_frame
		print("SMOKE ok screen ", step[0])
	Store.delete_result(Store.results[0]["id"])
	print("SMOKE ok store")
	get_tree().quit(0)
