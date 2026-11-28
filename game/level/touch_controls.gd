extends Control
## Twin-stick touch controls (multi-touch). Touch anywhere on the left half to
## get a floating move stick; anywhere on the right half for the aim stick,
## which fires the basic attack while pushed past ATTACK_THRESHOLD. The round
## ability control is a stick too (ticket 31): a tap fires the ability
## auto-aimed; dragging out of its dead zone aims it and releasing fires it
## there; dragging back into the middle before releasing cancels. Mouse works
## through Godot's touch emulation; on desktop WASD moves, arrow keys aim and
## fire, Space is the auto-aimed ability.
## Call read_input() once per simulation tick.

const STICK_RADIUS := 64.0
const ATTACK_THRESHOLD := 0.35
const ABILITY_RADIUS := 46.0
## How far the ability stick's knob travels for a full-reach aim, and the dead
## zone (a fraction of it) inside which a release is a tap or a cancel.
const ABILITY_STICK_RADIUS := 80.0
const ABILITY_DEAD_ZONE := 0.25

## Screen rects (in this control's coordinates) where touches are left to the GUI.
var blocked_rects: Array[Rect2] = []
## 0 when the ability is ready, up to 1 right after use.
var ability_cooldown_fraction := 0.0
var ability_label := "BLAST"
var ability_enabled := true
var ability_color: Color = UI.ROLE_COLORS[0]

var _fingers := {}  # touch index -> "move" | "aim" | "ability"
var _base := {"move": Vector2.ZERO, "aim": Vector2.ZERO}
var _knob := {"move": Vector2.ZERO, "aim": Vector2.ZERO}
var _active := {"move": false, "aim": false}
var _ability_pressed := false
var _ability_held := false
var _ability_offset := Vector2.ZERO  # the held ability finger, relative to the button's center
var _ability_left_dead_zone := false  # dragged out at some point: releasing in the middle cancels
var _ability_aim := Vector2.ZERO  # the aim to send with the pending press (zero: auto-aim)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The current input message for the simulation. The ability press is one-shot.
func read_input() -> Dictionary:
	var move := _stick("move")
	var aim := _stick("aim")
	var keys_move := _keys(KEY_A, KEY_D, KEY_W, KEY_S)
	var keys_aim := _keys(KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN)
	if move == Vector2.ZERO:
		move = keys_move
	if aim == Vector2.ZERO:
		aim = keys_aim
	var pressed := _ability_pressed or Input.is_key_pressed(KEY_SPACE)
	var ability_aim := _ability_aim if _ability_pressed else Vector2.ZERO
	_ability_pressed = false
	_ability_aim = Vector2.ZERO
	return {
		"move": move,
		"aim": aim,
		"attack": aim.length() > ATTACK_THRESHOLD,
		"ability": pressed and ability_enabled,
		"ability_aim": ability_aim,
	}


## While the ability stick is held out of its dead zone: where it aims (length
## up to 1), for the preview. Zero otherwise.
func ability_aim_preview() -> Vector2:
	var v := _ability_stick()
	return v if _ability_held and v.length() > ABILITY_DEAD_ZONE else Vector2.ZERO


func _ability_stick() -> Vector2:
	return (_ability_offset / ABILITY_STICK_RADIUS).limit_length(1.0)


## Current aim stick vector, for the aim guide.
func aim_vector() -> Vector2:
	var a := _stick("aim")
	return a if a != Vector2.ZERO else _keys(KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN)


func _keys(left: Key, right: Key, up: Key, down: Key) -> Vector2:
	var v := Vector2(
		float(Input.is_key_pressed(right)) - float(Input.is_key_pressed(left)),
		float(Input.is_key_pressed(down)) - float(Input.is_key_pressed(up)))
	return v.normalized()


func _stick(which: String) -> Vector2:
	if not _active[which]:
		return Vector2.ZERO
	return ((_knob[which] - _base[which]) / STICK_RADIUS).limit_length(1.0)


func _ability_center() -> Vector2:
	return Vector2(size.x - 84.0, size.y * 0.42)


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return
	var local_event = make_input_local(event)  # touch or drag; both have .position
	var local: Vector2 = local_event.position
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			for r in blocked_rects:
				if r.has_point(local):
					return
			var role: String
			if local.distance_to(_ability_center()) <= ABILITY_RADIUS * 1.2:
				if _ability_held:
					return  # the ability stick already has a finger
				role = "ability"
				_ability_held = true
				_ability_offset = Vector2.ZERO
				_ability_left_dead_zone = false
			else:
				role = "move" if local.x < size.x / 2.0 else "aim"
				if _active[role]:
					return  # that stick already has a finger
				_active[role] = true
				_base[role] = local
				_knob[role] = local
			_fingers[touch.index] = role
			get_viewport().set_input_as_handled()
		elif _fingers.has(touch.index):
			var role: String = _fingers[touch.index]
			_fingers.erase(touch.index)
			if role == "ability":
				_ability_held = false
				var v := _ability_stick()
				if v.length() > ABILITY_DEAD_ZONE:
					_ability_pressed = true  # aimed: fire where it points
					_ability_aim = v
				elif not _ability_left_dead_zone:
					_ability_pressed = true  # a tap: auto-aim
					_ability_aim = Vector2.ZERO
				# else: dragged back to the middle, so cancelled
			else:
				_active[role] = false
			get_viewport().set_input_as_handled()
	else:
		var drag := event as InputEventScreenDrag
		var role: String = _fingers.get(drag.index, "")
		if role == "ability":
			_ability_offset = local - _ability_center()
			if _ability_stick().length() > ABILITY_DEAD_ZONE:
				_ability_left_dead_zone = true
			get_viewport().set_input_as_handled()
		elif role == "move" or role == "aim":
			_knob[role] = local
			# Let the base follow a finger that drags far, so the stick never "runs out".
			var off: Vector2 = _knob[role] - _base[role]
			if off.length() > STICK_RADIUS * 1.5:
				_base[role] = _knob[role] - off.normalized() * STICK_RADIUS * 1.5
			get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var rest := {
		"move": Vector2(130.0, size.y - 110.0),
		"aim": Vector2(size.x - 230.0, size.y - 110.0),
	}
	for which in ["move", "aim"]:
		var base: Vector2 = _base[which] if _active[which] else rest[which]
		var knob: Vector2 = base + _stick(which) * STICK_RADIUS
		var alpha := 0.55 if _active[which] else 0.22
		draw_circle(base, STICK_RADIUS, Color(1, 1, 1, alpha * 0.25))
		draw_arc(base, STICK_RADIUS, 0, TAU, 48, Color(1, 1, 1, alpha), 2.0)
		var knob_color := Color(UI.WARN, alpha + 0.2) if which == "aim" and _stick("aim").length() > ATTACK_THRESHOLD \
			else Color(1, 1, 1, alpha + 0.2)
		draw_circle(knob, 26.0, knob_color)
	var font := get_theme_default_font()
	draw_string(font, rest["move"] + Vector2(-40, STICK_RADIUS + 26), "MOVE", HORIZONTAL_ALIGNMENT_CENTER, 80, 13, Color(1, 1, 1, 0.35))
	draw_string(font, rest["aim"] + Vector2(-50, STICK_RADIUS + 26), "AIM + FIRE", HORIZONTAL_ALIGNMENT_CENTER, 100, 13, Color(1, 1, 1, 0.35))

	var c := _ability_center()
	var ready := ability_enabled and ability_cooldown_fraction <= 0.0
	var fill := ability_color if ready else Color(0.12, 0.14, 0.2)
	if _ability_held:
		fill = fill.lightened(0.25)
	draw_circle(c, ABILITY_RADIUS, Color(fill, 0.9))
	if ability_enabled and ability_cooldown_fraction > 0.0:
		draw_arc(c, ABILITY_RADIUS - 4, -PI / 2, -PI / 2 + TAU * (1.0 - ability_cooldown_fraction), 48, ability_color, 6.0)
	draw_arc(c, ABILITY_RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.7), 2.0)
	draw_string(font, c + Vector2(-ABILITY_RADIUS, 6), ability_label if ability_enabled else "—",
		HORIZONTAL_ALIGNMENT_CENTER, ABILITY_RADIUS * 2, 15, Color.WHITE)
	# Held: the stick's reach, and a knob following the finger.
	if _ability_held and ability_enabled:
		var v := _ability_stick()
		var aiming := v.length() > ABILITY_DEAD_ZONE
		draw_arc(c, ABILITY_STICK_RADIUS, 0, TAU, 48, Color(1, 1, 1, 0.35 if aiming else 0.2), 2.0)
		draw_circle(c + v * ABILITY_STICK_RADIUS, 22.0, Color(ability_color.lightened(0.3), 0.85 if aiming else 0.5))
		draw_arc(c + v * ABILITY_STICK_RADIUS, 22.0, 0, TAU, 24, Color(1, 1, 1, 0.8), 2.0)
