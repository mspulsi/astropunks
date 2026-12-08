class_name Screen
extends Control
## Base class for a full-screen page. Subclasses override build().

signal navigate(screen: String, args: Dictionary)
signal back

var args: Dictionary = {}
var _frame: MarginContainer
var _max_width := 560.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	build()


func build() -> void:
	pass


## Adds the standard frame and returns the content column: a compact space
## header across the top (the blue starfield with the title, and Back, in
## white; restyled 2026-12-02 to match Home and the launch screen), then the
## content on the light background. On wide screens (iPad) the column is
## centered and capped at max_width.
const HEADER_HEIGHT := 112.0  # includes the notch / Dynamic Island

func page(title: String, show_back := true, max_width := 560.0) -> VBoxContainer:
	var sky := SpaceBackdrop.new()
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sky)
	var header := Control.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.offset_bottom = HEADER_HEIGHT
	add_child(header)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar.offset_top = 48  # below the notch / Dynamic Island
	bar.offset_left = 12
	bar.offset_right = -20
	bar.add_theme_constant_override("separation", 6)
	header.add_child(bar)
	if show_back:
		var b := Button.new()
		b.text = "‹ BACK"
		b.flat = true
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(state, Color(1, 1, 1, 0.9))
		b.pressed.connect(func(): back.emit())
		bar.add_child(b)
	else:
		var pad := Control.new()
		pad.custom_minimum_size.x = 8
		bar.add_child(pad)
	var t := Label.new()
	t.text = title.to_upper()
	t.add_theme_font_override("font", UI.grotesk(700, 2))
	t.add_theme_font_size_override("font_size", 20)
	t.add_theme_color_override("font_color", Color.WHITE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(t)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# It spans the whole screen (the margin only pushes its contents below the
	# header), so it must let taps through to the header's Back button.
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_top", int(HEADER_HEIGHT) + 4)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)
	_frame = margin
	_max_width = max_width
	resized.connect(_fit_frame)
	_fit_frame()
	var panel := HoloPanel.new()
	margin.add_child(panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	panel.add_child(root)
	return root


func _fit_frame() -> void:
	var side := maxf(14.0, (size.x - _max_width) / 2.0)
	_frame.add_theme_constant_override("margin_left", int(side))
	_frame.add_theme_constant_override("margin_right", int(side))


## True when there is room for a two-column layout (iPad).
func is_wide() -> bool:
	return get_viewport_rect().size.x >= 700.0


## A kit button: uppercase Space Grotesk. variation "" is the secondary hull
## button (with the kit's small accent tick at its top-left corner),
## "Primary" the glowing call to action, "Ghost" a utility button, "Danger"
## a destructive one.
func button(text: String, variation := "") -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.custom_minimum_size.y = 52
	if variation != "":
		b.theme_type_variation = variation
	else:
		var tick := ColorRect.new()
		tick.color = UI.ACCENT
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tick.position = Vector2(10, 0)  # where the chamfered corner ends
		tick.size = Vector2(14, 2)
		b.add_child(tick)
	return b


## wrap = false for short labels beside an expanding one (e.g. a Role in a row),
## which would otherwise be squeezed to one letter per line.
func label(text: String, muted := false, size := 16, wrap := true) -> Label:
	var l := Label.new()
	l.text = text
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	if muted:
		l.add_theme_color_override("font_color", UI.MUTED)
	return l


## Three toggle buttons, one per Role, starting on `initial` if given, else
## the active Loadout's Role.
## on_change(role_key) is called on every pick, including the starting one.
## If the Loadouts haven't been loaded yet, they are, and the start moves to
## the active Loadout's Role unless the player has already picked.
## Toggles to pick the Level to play: the full Warden's Reach (ticket 27) or
## the short Outpost (ticket 16). on_change gets a Tuning.LEVELS key.
const LEVEL_CHOICES := [["reach", "Warden's Reach"], ["outpost", "Outpost"]]

func level_picker(on_change: Callable, initial := "reach") -> Control:
	var bar := _segment_bar()
	var group := ButtonGroup.new()
	for choice: Array in LEVEL_CHOICES:
		var b := _segment(choice[1], UI.ACCENT, group)
		b.set_pressed_no_signal(choice[0] == initial)
		b.pressed.connect(func(): on_change.call(choice[0]))
		bar.get_child(0).add_child(b)
	return bar


func role_picker(on_change: Callable, initial := "") -> Control:
	var bar := _segment_bar()
	var row: HBoxContainer = bar.get_child(0)
	var group := ButtonGroup.new()
	var touched := [false]
	var buttons := {}
	for i in Store.ROLES.size():
		var key: String = Store.ROLE_KEYS[i]
		# The chosen Role shows in its own color (color with a purpose).
		var b := _segment(Store.ROLES[i].replace("/", "/\n"), UI.ROLE_COLORS[i], group)  # "Support/Tank" won't fit one line
		b.custom_minimum_size.y = 56
		b.pressed.connect(func():
			touched[0] = true
			on_change.call(key))
		buttons[key] = b
		row.add_child(b)
	var select := func(key: String):
		# set_pressed, not set_pressed_no_signal: only set_pressed lets the group
		# unpress the other tabs (with the other, a late pick after the Loadouts
		# load left two tabs lit). It fires toggled, not the tap's pressed.
		buttons[key].set_pressed(true)
		on_change.call(key)
	select.call(initial if Store.ROLE_KEYS.has(initial) else Store.active_role_key())
	if initial == "" and Store.loadouts.is_empty() and Store.signed_in:
		var later := func():
			await Store.refresh_loadouts()
			if is_instance_valid(row) and row.is_inside_tree() and not touched[0]:
				select.call(Store.active_role_key())
		later.call()
	return bar


## The kit's segmented selector: a dark recessed bar holding tabs; the chosen
## tab is raised and outlined in its color.
func _segment_bar() -> PanelContainer:
	var bar := PanelContainer.new()
	var style := UI.flat(UI.VOID, UI.LINE, 1)
	style.set_content_margin_all(5)
	bar.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	bar.add_child(row)
	return bar


func _segment(text: String, color: Color, group: ButtonGroup) -> Button:
	var b := Button.new()
	b.text = text.to_upper()
	b.toggle_mode = true
	b.button_group = group
	b.custom_minimum_size.y = 44
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", UI.grotesk(600, 1))
	b.add_theme_font_size_override("font_size", 12)
	var idle := UI.flat(Color.TRANSPARENT)
	idle.set_corner_radius_all(7)
	idle.set_content_margin_all(6)
	var hover := UI.flat(Color(UI.ELEVATED, 0.5))
	hover.set_corner_radius_all(7)
	hover.set_content_margin_all(6)
	var chosen := UI.flat(UI.ELEVATED, Color(color, 0.6), 1)
	chosen.set_corner_radius_all(7)
	chosen.set_content_margin_all(6)
	chosen.shadow_color = Color(color, 0.15)
	chosen.shadow_size = 10
	b.add_theme_stylebox_override("normal", idle)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", chosen)
	b.add_theme_stylebox_override("hover_pressed", chosen)
	for state in ["font_color", "font_focus_color"]:
		b.add_theme_color_override(state, UI.MUTED)
	b.add_theme_color_override("font_hover_color", UI.FG)
	b.add_theme_color_override("font_pressed_color", color)
	b.add_theme_color_override("font_hover_pressed_color", color)
	return b


## A section label in the kit's style: small uppercase Space Mono in the
## outline grey, e.g. ROLE, LEVEL, DISPLAY NAME.
func caption(text: String) -> Label:
	var l := Label.new()
	l.text = text.to_upper()
	l.add_theme_font_override("font", UI.mono(false, 2))
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", UI.MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART  # never widen the page
	return l


func spacer() -> Control:
	var s := Control.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return s


## A bordered row (PanelContainer > HBox). Returns the HBox to fill.
func card_row(parent: Control) -> HBoxContainer:
	var p := PanelContainer.new()
	parent.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	return h


## A vertically scrolling column that fills the remaining space.
func scroll_list(parent: Control) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	sc.add_child(v)
	return v


func clear(node: Node) -> void:
	for c in node.get_children():
		c.queue_free()
