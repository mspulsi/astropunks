extends Screen
## S13-S16: a playable single-device Level (ticket 07), in landscape.
## This screen is the Host: it owns the Simulation, feeds it this phone's
## touch input every tick and renders its snapshots. It drives the simulation
## only through set_input / step / snapshot, so networking (ticket 08) can
## slot in between without changing it.
##
## args: role (Tuning.ROLES key, default "damager"), level (Tuning.LEVELS key,
## default "practice").

const Tuning := preload("res://sim/tuning.gd")
const WorldView := preload("res://level/world_view.gd")
const TouchControls := preload("res://level/touch_controls.gd")
const ME := 1
const MAX_STEPS_PER_FRAME := 5

var _sim: Simulation
var _def: Dictionary
var _role: String
var _view: Node2D
var _controls: Control
var _health: ProgressBar
var _health_text: Label
var _status: Label
var _leave: Button
var _big: Label
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: Label
var _running := false
var _ended := false
var _acc := 0.0
var _kills := 0


func build() -> void:
	UI.set_landscape(true)
	_role = args.get("role", "damager")
	_def = Tuning.LEVELS[args.get("level", "practice")]
	_sim = Simulation.new([{"id": ME, "role": _role}], _def)

	_view = WorldView.new()
	_view.me = ME
	_view.arena = _def.get("arena", Vector2.ZERO)
	add_child(_view)
	_view.push_snapshot(_sim.snapshot())

	_controls = TouchControls.new()
	_controls.ability_enabled = Tuning.ROLES[_role]["ability"] != ""
	add_child(_controls)
	_build_hud()
	_countdown()


func _build_hud() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Landscape: the notch / Dynamic Island sits on a side edge.
	for side in ["margin_left", "margin_right"]:
		margin.add_theme_constant_override(side, 56)
	margin.add_theme_constant_override("margin_top", 14)
	add_child(margin)
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	bar.add_theme_constant_override("separation", 16)
	margin.add_child(bar)

	var health_box := VBoxContainer.new()
	health_box.add_theme_constant_override("separation", 2)
	bar.add_child(health_box)
	_health_text = label("", false, 14)
	health_box.add_child(_health_text)
	_health = ProgressBar.new()
	_health.custom_minimum_size = Vector2(200, 14)
	_health.show_percentage = false
	_health.add_theme_stylebox_override("background", UI.flat(Color(0, 0, 0, 0.5)))
	var fill := UI.flat(UI.ROLE_COLORS[0])
	fill.set_content_margin_all(0)
	_health.add_theme_stylebox_override("fill", fill)
	health_box.add_child(_health)

	_status = label("", false, 18)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(_status)

	_leave = Button.new()
	_leave.text = "Leave"
	_leave.pressed.connect(_on_leave)
	bar.add_child(_leave)

	_big = label("", false, 64)
	_big.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_big)

	# Top of the screen, under the bar, so it never covers the player at the center.
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	center.offset_top = 64
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size.x = 420
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", UI.flat(Color(UI.CARD, 0.92), UI.LINE, 1))
	_panel.visible = false
	center.add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)
	_panel_title = label("", false, 18)
	_panel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_panel_title)
	_panel_body = label("", true, 15)
	_panel_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_body.custom_minimum_size.x = 400
	v.add_child(_panel_body)
	_on_snapshot(_sim.snapshot())


func _countdown() -> void:
	for t in ["3", "2", "1", "Fight!"]:
		_big.text = t
		await get_tree().create_timer(0.7).timeout
		if not is_inside_tree():
			return
	_big.text = ""
	_running = true


func _process(delta: float) -> void:
	_controls.blocked_rects.assign([_leave.get_global_rect().grow(8)])
	_view.aim = _controls.aim_vector()
	if not _running:
		return
	_acc += delta
	var steps := 0
	while _acc >= Simulation.DT and steps < MAX_STEPS_PER_FRAME and not _ended:
		_sim.set_input(ME, _bot_input() if args.get("demo", false) else _controls.read_input())
		_sim.step()
		_acc -= Simulation.DT
		steps += 1
		var snap := _sim.snapshot()
		_view.push_snapshot(snap)
		_on_snapshot(snap)
	if steps == MAX_STEPS_PER_FRAME:
		_acc = 0.0  # fell far behind (e.g. app paused): don't fast-forward
	_view.set_alpha(_acc / Simulation.DT)


## Demo mode (developer aid for recordings): a simple bot that circles the
## nearest grunt at a distance, shoots it, and blasts when grunts bunch up.
func _bot_input() -> Dictionary:
	var snap := _sim.snapshot()
	var me: Dictionary = snap["players"][0]
	var pos: Vector2 = me["position"]
	var nearest := {}
	var near_count := 0
	for e: Dictionary in snap["enemies"]:
		var d := pos.distance_to(e["position"])
		if d < 260.0:
			near_count += 1
		if nearest.is_empty() or d < pos.distance_to(nearest["position"]):
			nearest = e
	if nearest.is_empty():
		var home := -pos.limit_length(1.0) if pos.length() > 40.0 else Vector2.ZERO
		return {"move": home, "aim": Vector2.ZERO, "attack": false}
	var to: Vector2 = nearest["position"] - pos
	var side := to.orthogonal().normalized()
	var keep_away := -to.normalized() if to.length() < 220.0 else to.normalized() * 0.3
	return {
		"move": (side + keep_away).limit_length(1.0),
		"aim": to.normalized(),
		"attack": to.length() < 430.0,
		"ability": near_count >= 2,
	}


func _on_snapshot(snap: Dictionary) -> void:
	for ev: Dictionary in snap["events"]:
		if ev["type"] == "killed":
			_kills += 1
	var me: Dictionary = snap["players"][0]
	for p: Dictionary in snap["players"]:
		if p["id"] == ME:
			me = p
	_health.value = 100.0 * me["health"] / me["max_health"]
	_health_text.text = "%s   %d / %d" % [_role.capitalize().replace(" ", "/"), me["health"], me["max_health"]]
	var ability: String = Tuning.ROLES[_role]["ability"]
	if ability != "":
		_controls.ability_cooldown_fraction = me["ability_cooldown"] / Tuning.ABILITIES[ability]["cooldown"]

	var level: Dictionary = snap["level"]
	match level["phase"]:
		"fight":
			_status.text = "Wave %d / %d" % [level["wave"], level["waves"]] if level["wave"] > 0 else ""
			_panel.visible = false
		"breather":
			_status.text = "Breather · Wave %d in %d" % [level["wave"] + 1, ceili(level["breather_left"])]
			var messages: Array = _def.get("messages", [])
			var msg: String = messages[(level["wave"] - 1) % messages.size()] if not messages.is_empty() else ""
			_panel_title.text = "Your private message"
			_panel_body.text = "“%s”" % msg
			_panel.visible = true

	if level["outcome"] != "" and not _ended:
		_finish(level)


func _finish(level: Dictionary) -> void:
	_ended = true
	_running = false
	var won: bool = level["outcome"] == "won"
	_panel_title.text = "Level cleared!" if won else "You're Downed"
	_panel_body.text = "All %d waves defeated." % level["waves"] if won \
		else "No teammate is left to revive you, so the Level fails."
	_panel.visible = true
	await get_tree().create_timer(2.2).timeout
	if not is_inside_tree():
		return
	UI.set_landscape(false)
	navigate.emit("level_end", {
		"outcome": level["outcome"],
		"time": level["time"],
		"waves": level["waves"],
		"waves_cleared": level["waves"] if won else maxi(level["wave"] - 1, 0),
		"kills": _kills,
		"party_size": 1,
		"role": _role,
		"_replace_top": true,
	})


func _on_leave() -> void:
	_running = false
	UI.set_landscape(false)
	navigate.emit("home", {"_root": true})


func _exit_tree() -> void:
	UI.set_landscape(false)
