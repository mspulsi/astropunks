extends Screen
## S13-S16: the Level, in landscape (tickets 07 and 08).
## Solo and Host: this screen owns the Simulation, feeds it this phone's touch
## input (and, as Host, the clients' inputs from Net) every tick, renders its
## snapshots and sends them to the clients.
## Client: there is no Simulation here; this phone sends its input to the Host
## and plays back the Host's snapshots a couple of ticks behind, so uneven
## Wi-Fi timing still looks smooth.
##
## args: role (Tuning.ROLES key, default "damager"), level (Tuning.LEVELS key,
## default "reach"). Networked: net ("host" | "client"), me (player id),
## party ([{id, role, position}], fixed for the whole Level).

const Tuning := preload("res://sim/tuning.gd")
const WorldView := preload("res://level/world_view.gd")
const TouchControls := preload("res://level/touch_controls.gd")
const MAX_STEPS_PER_FRAME := 5
const ABILITY_LABELS := {"blast": "BLAST", "stun_shot": "STUN", "heal_zone": "HEAL"}
## Client playback: start once this many snapshots are buffered, and skip
## ahead when more than BUFFER_MAX are waiting.
const BUFFER_START := 2
const BUFFER_MAX := 4

var _mode: String  # "solo" | "host" | "client"
var _me: int
var _party: Array
var _sim: Simulation
var _def: Dictionary
var _role: String
var _latest := {}
var _buffer: Array[Dictionary] = []
var _playing := false
var _view: Node2D
var _controls: Control
var _health: ProgressBar
var _health_text: Label
var _status: Label
var _leave: Button
var _big: Label
var _banner: Label  # an Area's name, shown the first time you enter it (ticket 24)
var _visited := {}  # Area names this player has entered
var _panel: PanelContainer
var _panel_title: Label
var _panel_body: Label
var _panel_buttons: HBoxContainer  # choices on the panel (e.g. wait or continue)
var _notice := false  # the panel shows a notice that snapshots must not hide
# A player leaving mid-Level (ticket 22):
var _paused := false
var _rejoined := false  # client: reconnected; the new screen keeps the connection  # Host: the Simulation waits while the Party decides or waits
var _lost: Array[int] = []  # Host: players who dropped out and have not been dealt with
var _net_info: Label
## Network quality for the playtest (ticket 10): ping samples, snapshots that
## never arrived (client), and ticks where playback had nothing to show.
var _ping_sum := 0
var _ping_count := 0
var _last_tick := 0
var _received := 0
var _missed := 0
var _stalls := 0
var _running := false
var _ended := false
var _acc := 0.0
var _kills := 0
var _swap_button: Button
var _boss_box: VBoxContainer  # the boss's name and health bar (ticket 18)
var _boss_bar: ProgressBar
var _deciding := false  # the Level failed: waiting on retry or quit (ticket 26)


func build() -> void:
	UI.set_landscape(true)
	_mode = args.get("net", "solo")
	_me = args.get("me", 1)
	_role = args.get("role", "damager")
	_party = args.get("party", [{"id": _me, "role": _role}])
	for p: Dictionary in _party:
		if p["id"] == _me:
			_role = p.get("role", _role)
	_def = Tuning.LEVELS[args.get("level", Tuning.DEFAULT_LEVEL)]

	_view = WorldView.new()
	_view.me = _me
	for p: Dictionary in _party:
		if p.get("name") is String:
			_view.names[p["id"]] = p["name"]
	_view.set_map(Simulation.map_of(_def))
	if _view.arena == Vector2.ZERO:
		_view.arena = _def.get("arena", Vector2.ZERO)
	add_child(_view)

	match _mode:
		"host":
			Net.input_received.connect(_on_net_input)
			Net.role_requested.connect(_on_role_requested)
			Net.player_lost.connect(_on_player_lost)
			Net.player_rejoined.connect(_on_player_rejoined)
		"client":
			Net.snapshot_received.connect(_on_net_snapshot)
			Net.ended.connect(_finish)
			Net.host_lost.connect(_on_host_lost)
			Net.party_state_changed.connect(_on_party_state)
			Net.level_failed.connect(_on_level_failed)
			Net.level_restarted.connect(_on_level_restarted)
	if _mode != "client":
		_sim = Simulation.new(_party, _def)
		_view.push_snapshot(_sim.snapshot())
	else:
		# The Host sends nothing until its countdown ends, but tick 0 follows
		# from the Party alone, so draw the same starting picture meanwhile.
		_view.push_snapshot(Simulation.new(_party, _def).snapshot())

	_controls = TouchControls.new()
	_controls.ability_enabled = Tuning.ROLES[_role]["ability"] != ""  # (also set by _apply_role)
	_controls.ability_label = ABILITY_LABELS.get(Tuning.ROLES[_role]["ability"], "")
	_controls.ability_color = UI.ROLE_COLORS[WorldView.ROLE_INDEX.get(_role, 0)]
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
	var fill := UI.flat(UI.ROLE_COLORS[WorldView.ROLE_INDEX.get(_role, 0)])
	fill.set_content_margin_all(0)
	_health.add_theme_stylebox_override("fill", fill)
	health_box.add_child(_health)
	_net_info = label("", true, 12, false)
	_net_info.visible = _mode != "solo"
	health_box.add_child(_net_info)
	if _mode != "solo":
		var t := Timer.new()
		t.wait_time = 0.5
		t.autostart = true
		t.timeout.connect(_update_net_info)
		add_child(t)

	_status = label("", false, 18)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(_status)

	_leave = Button.new()
	_leave.text = "Leave"
	_leave.pressed.connect(_on_leave)
	bar.add_child(_leave)

	# The boss's health, for every player while it is awake (ticket 18).
	_boss_box = VBoxContainer.new()
	_boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_boss_box.offset_top = 52
	_boss_box.offset_left = -180
	_boss_box.offset_right = 180
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.visible = false
	add_child(_boss_box)
	var boss_name := label("The Warden", false, 16)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_over_world(boss_name)
	_boss_box.add_child(boss_name)
	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(360, 14)
	_boss_bar.show_percentage = false
	_boss_bar.add_theme_stylebox_override("background", UI.flat(Color(0, 0, 0, 0.55)))
	var boss_fill := UI.flat(Color("c0508f"))
	boss_fill.set_content_margin_all(0)
	_boss_bar.add_theme_stylebox_override("fill", boss_fill)
	_boss_box.add_child(_boss_bar)

	# Change Role (ticket 15): shown while standing at a Beacon in a quiet moment.
	_swap_button = Button.new()
	_swap_button.text = "Change Role"
	_swap_button.visible = false
	_swap_button.custom_minimum_size = Vector2(180, 52)
	_swap_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_swap_button.offset_top = -80
	_swap_button.offset_bottom = -28
	_swap_button.offset_left = -90
	_swap_button.offset_right = 90
	_swap_button.pressed.connect(_open_role_picker)
	add_child(_swap_button)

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
	_banner = label("", false, 30)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_top = 70
	_banner.offset_bottom = 120
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	add_child(_banner)
	for l in [_health_text, _net_info, _status, _big, _banner]:
		_over_world(l)
	_panel_body.custom_minimum_size.x = 400
	v.add_child(_panel_body)
	_panel_buttons = HBoxContainer.new()
	_panel_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_panel_buttons.add_theme_constant_override("separation", 12)
	v.add_child(_panel_buttons)
	_on_snapshot(_sim.snapshot() if _sim != null else Simulation.new(_party, _def).snapshot())


func _countdown() -> void:
	if args.get("rejoined", false):
		_running = true  # back in a Level already under way: no 3-2-1
		return
	var go := "Explore!" if not Simulation.map_of(_def).get("groups", []).is_empty() else "Fight!"
	for t in ["3", "2", "1", go]:
		_big.text = t
		await get_tree().create_timer(0.7).timeout
		if not is_inside_tree():
			return
	_big.text = ""
	_running = true


## Text over the game world stays white with a dark outline (the app's text is
## dark for its light menus).
static func _over_world(l: Label) -> void:
	l.add_theme_color_override("font_color", UI.HUD_FG)
	l.add_theme_color_override("font_outline_color", UI.HUD_OUTLINE)
	l.add_theme_constant_override("outline_size", 6)


func _process(delta: float) -> void:
	var blocked: Array[Rect2] = [_leave.get_global_rect().grow(8)]
	if _swap_button.visible:
		blocked.append(_swap_button.get_global_rect().grow(8))
	if _panel.visible and _panel_buttons.get_child_count() > 0:
		blocked.append(_panel.get_global_rect().grow(8))
	_controls.blocked_rects.assign(blocked)
	_view.aim = _controls.aim_vector()
	_view.ability_aim = _controls.ability_aim_preview()
	if _mode == "client":
		_client_process(delta)
		return
	if not _running or _paused:
		_acc = 0.0
		return
	_acc += delta
	var steps := 0
	while _acc >= Simulation.DT and steps < MAX_STEPS_PER_FRAME and not _ended:
		_sim.set_input(_me, _my_input())
		_sim.step()
		_acc -= Simulation.DT
		steps += 1
		var snap := _sim.snapshot()
		if _mode == "host":
			Net.send_snapshot(snap)
		_view.push_snapshot(snap)
		_on_snapshot(snap)
	if steps == MAX_STEPS_PER_FRAME:
		_acc = 0.0  # fell far behind (e.g. app paused): don't fast-forward
	_view.set_alpha(_acc / Simulation.DT)


## Client: send input at the tick rate and play back buffered snapshots.
func _client_process(delta: float) -> void:
	if _ended:
		return
	_acc += delta
	var ticks := 0
	while _acc >= Simulation.DT and ticks < MAX_STEPS_PER_FRAME:
		_acc -= Simulation.DT
		ticks += 1
		if _running:
			Net.send_input(_my_input())
		if not _playing and _buffer.size() >= BUFFER_START:
			_playing = true
		if _playing and _buffer.is_empty() and _running:
			_stalls += 1
		if _playing and not _buffer.is_empty():
			_play(_buffer.pop_front())
			while _buffer.size() > BUFFER_MAX:  # fell behind: catch up
				_play(_buffer.pop_front())
	if ticks == MAX_STEPS_PER_FRAME:
		_acc = 0.0
	_view.set_alpha(_acc / Simulation.DT)


func _play(snap: Dictionary) -> void:
	_view.push_snapshot(snap)
	_on_snapshot(snap)


func _my_input() -> Dictionary:
	return _bot_input() if args.get("demo", false) else _controls.read_input()


func _on_net_input(id: int, input: Dictionary) -> void:
	if _sim != null and id != _me:
		_sim.set_input(id, input)


# --- a player leaving mid-Level (ticket 22) -------------------------------------

func _name_of(id: int) -> String:
	for p: Dictionary in _party:
		if p["id"] == id:
			return str(p.get("name", "A player"))
	return "A player"


func _names_of(ids: Array[int]) -> String:
	return " and ".join(ids.map(func(id: int) -> String: return _name_of(id)))


func _lost_list() -> Array:
	return _lost.map(func(id: int) -> Dictionary: return {"id": id, "name": _name_of(id)})


## Host: someone dropped out. Everything pauses; the Host (talking it over with
## the Party in person) chooses to wait for them or continue without them.
func _on_player_lost(id: int) -> void:
	if _ended or id in _lost:
		return
	_lost.append(id)
	_sim.set_input(id, {"move": Vector2.ZERO, "attack": false})
	_paused = true
	Net.send_party_state({"state": "deciding", "lost": _lost_list()})
	_ask("%s left the game" % _names_of(_lost), "Wait for them to come back, or continue without them?",
		[["Wait", _wait_for_lost], ["Continue without them", _continue_without_lost]])


func _wait_for_lost() -> void:
	Net.allow_rejoin(true)
	Net.send_party_state({"state": "waiting", "lost": _lost_list()})
	_ask("Waiting for %s" % _names_of(_lost), "Their phone reconnects on its own once it can.",
		[["Continue without them", _continue_without_lost]])


func _continue_without_lost() -> void:
	var names := _names_of(_lost)
	for id in _lost:
		_sim.remove_player(id)
	_lost.clear()
	Net.allow_rejoin(false)
	Net.send_party_state({"state": "continued", "lost": []})
	_resume("Continuing without %s." % names)


func _on_player_rejoined(id: int) -> void:
	_lost.erase(id)
	if _lost.is_empty():
		Net.allow_rejoin(false)
		Net.send_party_state({"state": "resumed", "lost": []})
		_resume("%s is back." % _name_of(id))
	else:
		Net.send_party_state({"state": "waiting", "lost": _lost_list()})
		_ask("Waiting for %s" % _names_of(_lost), "%s is back." % _name_of(id), [["Continue without them", _continue_without_lost]])


func _resume(note: String) -> void:
	_paused = false
	_clear_notice()
	_toast(note)


## Client: the Host's word on someone who left.
func _on_party_state(state: Dictionary) -> void:
	var lost: Array = state.get("lost", [])
	var names := " and ".join(lost.map(func(p: Variant) -> String: return str((p as Dictionary).get("name", "A player")) if p is Dictionary else "A player"))
	match state.get("state"):
		"deciding":
			_ask("%s left the game" % names, "The Host is deciding: wait for them, or continue without them.")
		"waiting":
			_ask("Waiting for %s" % names, "The game resumes when they're back.")
		"continued":
			_clear_notice()
			_toast("Continuing without them.")
		"resumed":
			_clear_notice()
			_toast("Everyone is back.")


## Shows a notice on the panel, optionally with choices ([[text, Callable], ...]).
func _ask(title: String, body: String, choices := []) -> void:
	_notice = true
	_panel_title.text = title
	_panel_body.text = body
	for c in _panel_buttons.get_children():
		c.queue_free()
	for choice: Array in choices:
		var b := button(choice[0], "Primary" if choice == choices[0] else "")
		b.custom_minimum_size = Vector2(150, 48)
		b.pressed.connect(choice[1])
		_panel_buttons.add_child(b)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP if not choices.is_empty() else Control.MOUSE_FILTER_IGNORE
	_panel.visible = true


func _clear_notice() -> void:
	_notice = false
	for c in _panel_buttons.get_children():
		c.queue_free()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false


func _on_net_snapshot(snap: Dictionary) -> void:
	var tick: int = snap.get("tick", 0)
	if tick <= _last_tick:
		return  # stale
	if _last_tick > 0:
		_missed += tick - _last_tick - 1
	_last_tick = tick
	_received += 1
	_buffer.append(snap)


func _update_net_info() -> void:
	if _ended or not Net.is_active():
		return
	var ping := Net.ping_ms()
	_ping_sum += ping
	_ping_count += 1
	if _mode == "host":
		_net_info.text = "Ping %d ms  ·  %d joined" % [ping, Net.peers().size()]
	else:
		_net_info.text = "Ping %d ms  ·  lost %.1f%%  ·  stalls %d" % [ping, _lost_percent(), _stalls]


func _lost_percent() -> float:
	return 100.0 * _missed / maxi(_received + _missed, 1)


## Client: the connection to the Host dropped. Maybe this phone lost Wi-Fi
## (the Party may be waiting for it), maybe the Host left. Try to get back in
## as this player; if the Host can't be reached, offer to try again or leave.
func _on_host_lost() -> void:
	if _ended:
		return
	_try_rejoin()


func _try_rejoin() -> void:
	var host := Net.last_host()
	if host.is_empty():
		_give_up()
		return
	_ask("Connection lost", "Reconnecting to the Host…")
	if not Net.started.is_connected(_on_rejoined):
		Net.started.connect(_on_rejoined)
	if not Net.connection_failed.is_connected(_on_rejoin_failed):
		Net.connection_failed.connect(_on_rejoin_failed)
	if Net.rejoin(host["address"], host["port"], _me) != OK:
		_on_rejoin_failed()


func _on_rejoined(me: int, party: Array, level: String) -> void:
	_drop_rejoin_links()
	_ended = true  # this screen is replaced by a fresh one playing the same Level
	_rejoined = true
	navigate.emit("level", {"net": "client", "me": me, "party": party, "level": level,
		"via": args.get("via", ""), "rejoined": true, "_replace_top": true})


func _on_rejoin_failed() -> void:
	_drop_rejoin_links()
	if _ended:
		return
	_ask("Couldn't reach the Host", "This phone may have lost Wi-Fi, or the Host left (then the Level is over).",
		[["Try again", _try_rejoin], ["Leave", _give_up]])


func _drop_rejoin_links() -> void:
	for link in [[Net.started, _on_rejoined], [Net.connection_failed, _on_rejoin_failed]]:
		if (link[0] as Signal).is_connected(link[1]):
			(link[0] as Signal).disconnect(link[1])


## The Host is gone for good: the Level fails (ADR 0001).
func _give_up() -> void:
	_drop_rejoin_links()
	_clear_notice()
	if _ended:
		return
	var level: Dictionary = _latest.get("level", {})
	_finish({
		"outcome": "failed", "reason": "host_lost", "time": level.get("time", 0.0),
		"waves": level.get("waves", 0), "waves_cleared": maxi(level.get("wave", 1) - 1, 0), "kills": _kills,
		"areas": level.get("areas_total", 0), "areas_cleared": level.get("areas_cleared", []).size(),
	})


## Shows an Area's name across the top for a moment, the first time this player enters it.
func _show_banner(area: String) -> void:
	_banner.text = area
	var t := create_tween()
	t.tween_property(_banner, "modulate:a", 1.0, 0.3)
	t.tween_interval(1.6)
	t.tween_property(_banner, "modulate:a", 0.0, 0.8)


func _toast(text: String) -> void:
	_status.text = text
	get_tree().create_timer(2.5).timeout.connect(func():
		if is_inside_tree() and _status.text == text:
			_status.text = "")


## Demo mode (developer aid for recordings): a simple bot that circles the
## nearest grunt at a distance, shoots it, and blasts when grunts bunch up.
## A Healer bot drops its zone when grunts come close. Any bot drops
## everything to go and stand by a Downed teammate until they are back up.
func _bot_input() -> Dictionary:
	var snap := _latest
	if snap.is_empty():
		return {}
	var me: Dictionary = snap["players"][0]
	for p: Dictionary in snap["players"]:
		if p["id"] == _me:
			me = p
	var pos: Vector2 = me["position"]
	for p: Dictionary in snap["players"]:
		if p["id"] != _me and p["downed"] and not p.get("out", false):
			var to_mate: Vector2 = p["position"] - pos
			var walk := to_mate.normalized() if to_mate.length() > 30.0 else Vector2.ZERO
			return {"move": walk, "aim": Vector2.ZERO, "attack": false}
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
	# Each Role fights at its own distance: the Support/Tank closes in to slash.
	var attack: Dictionary = Tuning.ROLES[_role]["attack"]
	var reach: float = attack["range"]
	var keep := reach * 0.6 if attack.get("kind", "shot") == "slash" else minf(220.0, reach * 0.5)
	var keep_away := -to.normalized() if to.length() < keep else to.normalized() * (0.3 if to.length() < reach else 1.0)
	return {
		"move": (side * (0.3 if attack.get("kind", "shot") == "slash" else 1.0) + keep_away).limit_length(1.0),
		"aim": to.normalized(),
		"attack": to.length() < reach - 20.0,
		"ability": near_count >= 2 or (_role == "support_tank" and to.length() < Tuning.ABILITIES["stun_shot"]["range"])
			or (_role == "healer_enhancer" and to.length() < 300.0),
	}


func _on_snapshot(snap: Dictionary) -> void:
	_latest = snap
	for ev: Dictionary in snap["events"]:
		if ev["type"] == "role_changed":
			for p: Dictionary in _party:
				if p["id"] == ev["player"]:
					p["role"] = ev["role"]  # a retry keeps the new Role
		if ev["type"] == "killed":
			_kills += 1
		elif ev["type"] == "checkpoint":
			_show_banner("Checkpoint saved: %s" % ev["beacon"])
	var me: Dictionary = snap["players"][0]
	for p: Dictionary in snap["players"]:
		if p["id"] == _me:
			me = p
	_health.value = 100.0 * me["health"] / me["max_health"]
	if me["role"] != _role:
		_apply_role(me["role"])
	var boss := {}
	for e: Dictionary in snap["enemies"]:
		if e.get("boss", false) and e.get("awake", false):
			boss = e
	_boss_box.visible = not boss.is_empty()
	if not boss.is_empty():
		_boss_bar.value = 100.0 * boss["health"] / boss["max_health"]
	_swap_button.visible = _can_swap(snap, me) and not _notice
	_health_text.text = "%s   %d / %d" % [_role.capitalize().replace(" ", "/"), me["health"], me["max_health"]]
	var ability: String = Tuning.ROLES[_role]["ability"]
	if ability != "":
		_controls.ability_cooldown_fraction = me["ability_cooldown"] / Tuning.ABILITIES[ability]["cooldown"]

	var level: Dictionary = snap["level"]
	var area: String = me.get("area", "")
	if area != "" and not _visited.has(area):
		_visited[area] = true
		_show_banner(area)
	var where: String = area + " · " if area != "" else ""
	if me.get("hidden", false):
		where = "Hidden · " + where
	match level["phase"] if not level.get("explore", false) else "explore":
		"explore":
			var cleared := "%d / %d Areas cleared" % [level["areas_cleared"].size(), level["areas_total"]]
			_status.text = where + cleared
			if not _notice:
				_panel.visible = false
		"fight":
			_status.text = where + ("Wave %d / %d" % [level["wave"], level["waves"]] if level["wave"] > 0 else "")
			if not _notice:
				_panel.visible = false
		"breather":
			_status.text = where + "Breather · Wave %d in %d" % [level["wave"] + 1, ceili(level["breather_left"])]
			if not _notice:
				_panel.visible = false  # private messages come back at Beacons (ticket 15)

	if me["downed"] and level["outcome"] == "":
		if me.get("out", false):
			_status.text = "You bled out. Cheer the Party on!"
		elif me.get("revive_progress", 0.0) > 0.0:
			_status.text = "Being revived… %d%%" % roundi(100.0 * me["revive_progress"])
		else:
			_status.text = "DOWNED · a teammate must stand by you · %d s" % ceili(me.get("bleed_left", 0.0))

	# Clients finish when the Host's reliable "end" message arrives instead.
	if level["outcome"] != "" and not _ended and _mode != "client" and not _deciding:
		var won: bool = level["outcome"] == "won"
		var result := {
			"outcome": level["outcome"], "time": level["time"], "waves": level["waves"],
			"waves_cleared": level["waves"] if won else maxi(level["wave"] - 1, 0), "kills": _kills,
			"areas": level.get("areas_total", 0), "areas_cleared": level.get("areas_cleared", []).size(),
			"beacon": _sim.checkpoint().get("beacon", ""),
		}
		if won:
			if _mode == "host":
				Net.send_end(result)
			_finish(result)
		else:
			_offer_retry(result)


# --- Role swap at Beacons (ticket 15) ----------------------------------------------

## Standing at the secured Beacon (the Checkpoint's), not Downed, with no enemy
## awake (the Simulation checks the same).
func _can_swap(snap: Dictionary, me: Dictionary) -> bool:
	if me["downed"] or snap["level"]["phase"] == "fight" or _ended or _deciding:
		return false
	return snap.get("beacons", []).any(func(b: Dictionary) -> bool:
		return b.get("active", false) and (me["position"] as Vector2).distance_to(b["position"]) <= Tuning.BEACON["radius"])


func _open_role_picker() -> void:
	var lines := []
	for p: Dictionary in _latest.get("players", []):
		var who: String = "You" if p["id"] == _me else _name_of(p["id"])
		lines.append("%s: %s" % [who, Store.ROLES[maxi(Store.ROLE_KEYS.find(p["role"]), 0)]])
	var choices := []
	for i in Store.ROLE_KEYS.size():
		var key: String = Store.ROLE_KEYS[i]
		if key != _role:
			choices.append([Store.ROLES[i], func():
				_clear_notice()
				_request_role(key)])
	choices.append(["Close", _clear_notice])
	_ask("Change Role", "\n".join(lines), choices)


func _request_role(role: String) -> void:
	if _mode == "client":
		Net.request_role(role)
	else:
		_sim.set_input(_me, {"role": role})


func _on_role_requested(id: int, role: String) -> void:
	if _sim != null:
		_sim.set_input(id, {"role": role})


## This player's Role changed: the controls, colors and HUD follow.
func _apply_role(role: String) -> void:
	_role = role
	var ability: String = Tuning.ROLES[role]["ability"]
	_controls.ability_enabled = ability != ""
	_controls.ability_label = ABILITY_LABELS.get(ability, "")
	_controls.ability_color = UI.ROLE_COLORS[WorldView.ROLE_INDEX.get(role, 0)]
	var fill := UI.flat(UI.ROLE_COLORS[WorldView.ROLE_INDEX.get(role, 0)])
	fill.set_content_margin_all(0)
	_health.add_theme_stylebox_override("fill", fill)
	_show_banner("You're now %s" % Store.ROLES[maxi(Store.ROLE_KEYS.find(role), 0)])


# --- failing and retrying from a Checkpoint (ticket 26) ---------------------------

## The Level failed: the Host (or a solo player) chooses to retry from the last
## Checkpoint (or the start) or to quit; clients wait for that choice.
func _offer_retry(result: Dictionary) -> void:
	_deciding = true
	_running = false
	var beacon: String = _sim.checkpoint().get("beacon", "")
	if _mode == "host":
		Net.send_level_failed(beacon)
	var why := "Everyone is Downed." if _party.size() > 1 else "You're Downed."
	_ask("Level failed", why, [["Retry from %s" % beacon if beacon != "" else "Retry", _retry],
		["Quit", func():
			_deciding = false
			if _mode == "host":
				Net.send_end(result)
			_finish(result)]])


## Host or solo: restart the Simulation from the Checkpoint, with the same Party.
func _retry() -> void:
	_sim = Simulation.new(_party, _def, _sim.checkpoint())
	if _mode == "host":
		Net.send_restart()
	_restart_view()
	_view.push_snapshot(_sim.snapshot())
	_on_snapshot(_sim.snapshot())


## Client: the Host chose to retry or not; wait for it.
func _on_level_failed(beacon: String) -> void:
	_running = false
	var choice := "retry from %s" % beacon if beacon != "" else "retry"
	_ask("Level failed", "Everyone is Downed. Waiting for the Host to %s or quit…" % choice)


## Client: the Host restarted; playback starts over from the new tick 1.
func _on_level_restarted() -> void:
	_last_tick = 0
	_buffer.clear()
	_playing = false
	_restart_view()


func _restart_view() -> void:
	_deciding = false
	_ended = false
	_acc = 0.0
	_clear_notice()
	_countdown_again()


func _countdown_again() -> void:
	_running = false
	var go := "Go!"
	for t in ["3", "2", "1", go]:
		_big.text = t
		await get_tree().create_timer(0.6).timeout
		if not is_inside_tree():
			return
	_big.text = ""
	_running = true


## result: {outcome, time, waves, waves_cleared, kills, reason (optional)}
func _finish(result: Dictionary) -> void:
	if _ended:
		return
	_ended = true
	_running = false
	var won: bool = result.get("outcome") == "won"
	if won:
		_panel_title.text = "Level cleared!"
		_panel_body.text = "Every enemy defeated." if result.get("areas", 0) > 0 else "All %d waves defeated." % result.get("waves", 0)
	elif result.get("reason") == "host_lost":
		_panel_title.text = "The Host left"
		_panel_body.text = "Without the Host's phone the Level can't go on, so it fails."
	elif _party.size() > 1:
		_panel_title.text = "Everyone is Downed"
		_panel_body.text = "No one is left standing to revive the Party, so the Level fails."
	else:
		_panel_title.text = "You're Downed"
		_panel_body.text = "No teammate is left to revive you, so the Level fails."
	_panel.visible = true
	await get_tree().create_timer(2.2).timeout
	if not is_inside_tree():
		return
	_close_net()
	UI.set_landscape(false)
	var end := result.duplicate()
	end.merge({"party_size": _party.size(), "role": _role, "level": args.get("level", Tuning.DEFAULT_LEVEL),
		"via": args.get("via", ""), "was_host": _mode == "host",
		"networked": _mode != "solo", "_replace_top": true}, true)
	if _mode != "solo":
		end["net"] = {"ping": _ping_sum / maxi(_ping_count, 1), "lost": _lost_percent(), "stalls": _stalls,
			"is_host": _mode == "host"}
	navigate.emit("level_end", end)


func _on_leave() -> void:
	_running = false
	_close_net()
	UI.set_landscape(false)
	navigate.emit("home", {"_root": true})


## Leaving or finishing ends this phone's part in the networked game. When
## the Host leaves, every client is told the Host is gone (ADR 0001).
func _close_net() -> void:
	if _mode == "solo":
		return
	_drop_rejoin_links()
	var links := [[Net.input_received, _on_net_input], [Net.player_lost, _on_player_lost],
		[Net.player_rejoined, _on_player_rejoined], [Net.party_state_changed, _on_party_state],
		[Net.level_failed, _on_level_failed], [Net.level_restarted, _on_level_restarted],
		[Net.role_requested, _on_role_requested],
		[Net.snapshot_received, _on_net_snapshot], [Net.ended, _finish], [Net.host_lost, _on_host_lost]]
	for link in links:
		if (link[0] as Signal).is_connected(link[1]):
			(link[0] as Signal).disconnect(link[1])
	if not _rejoined:
		Net.close()  # a reconnected phone hands its connection to the new screen


func _exit_tree() -> void:
	_close_net()
	if not _rejoined:
		# A reconnected phone's fresh Level screen has already turned to
		# landscape; turning back here would leave it sideways (playtest bug).
		UI.set_landscape(false)
