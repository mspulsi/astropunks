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


## Adds the standard frame (margins, title bar, optional Back) and returns the content column.
## On wide screens (iPad) the column is centered and capped at max_width.
func page(title: String, show_back := true, max_width := 560.0) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_top", 48)  # clears the notch / Dynamic Island
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)
	_frame = margin
	_max_width = max_width
	resized.connect(_fit_frame)
	_fit_frame()
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)
	var bar := HBoxContainer.new()
	root.add_child(bar)
	if show_back:
		var b := Button.new()
		b.text = "‹ Back"
		b.flat = true
		b.pressed.connect(func(): back.emit())
		bar.add_child(b)
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 26)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(t)
	return root


func _fit_frame() -> void:
	var side := maxf(20.0, (size.x - _max_width) / 2.0)
	_frame.add_theme_constant_override("margin_left", int(side))
	_frame.add_theme_constant_override("margin_right", int(side))


## True when there is room for a two-column layout (iPad).
func is_wide() -> bool:
	return get_viewport_rect().size.x >= 700.0


func button(text: String, variation := "") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 52
	if variation != "":
		b.theme_type_variation = variation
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

func level_picker(on_change: Callable, initial := "reach") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for choice: Array in LEVEL_CHOICES:
		var b := Button.new()
		b.text = choice[1]
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size.y = 48
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("pressed", UI.flat(UI.ACCENT.lerp(UI.CARD, 0.88), UI.ACCENT, 2))
		b.set_pressed_no_signal(choice[0] == initial)
		b.pressed.connect(func(): on_change.call(choice[0]))
		row.add_child(b)
	return row


func role_picker(on_change: Callable, initial := "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	var touched := [false]
	var buttons := {}
	for i in Store.ROLES.size():
		var key: String = Store.ROLE_KEYS[i]
		var b := Button.new()
		b.text = Store.ROLES[i].replace("/", "/\n")  # "Support/Tank" won't fit one line on a phone
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size.y = 60
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_color_override("font_pressed_color", UI.ROLE_COLORS[i])
		b.add_theme_color_override("font_hover_pressed_color", UI.ROLE_COLORS[i])
		b.add_theme_stylebox_override("pressed", UI.flat(UI.CARD, UI.ROLE_COLORS[i], 2))
		b.pressed.connect(func():
			touched[0] = true
			on_change.call(key))
		buttons[key] = b
		row.add_child(b)
	var select := func(key: String):
		buttons[key].set_pressed_no_signal(true)
		on_change.call(key)
	select.call(initial if Store.ROLE_KEYS.has(initial) else Store.active_role_key())
	if initial == "" and Store.loadouts.is_empty() and Store.signed_in:
		var later := func():
			await Store.refresh_loadouts()
			if is_instance_valid(row) and row.is_inside_tree() and not touched[0]:
				select.call(Store.active_role_key())
		later.call()
	return row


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
