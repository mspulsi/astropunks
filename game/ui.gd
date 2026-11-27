class_name UI
extends RefCounted
## Shared look: colors and the app-wide Theme. A soft light scheme with a
## space-violet accent (2026-11-27, replacing the storyboard's dark palette and
## dark teal accent at the user's request).

const BG := Color("e9edf3")
const CARD := Color("ffffff")
const LINE := Color("cbd3de")
const FG := Color("1f2633")
const MUTED := Color("6b7585")
const ACCENT := Color("6c5ce7")
const WARN := Color("d64545")
## Text drawn over the game world (the Level's top bar): white with a dark outline,
## so it reads on any floor.
const HUD_FG := Color.WHITE
const HUD_OUTLINE := Color(0.08, 0.09, 0.12, 0.9)
const ROLE_COLORS := [Color("f08a52"), Color("6f9ce6"), Color("58c27a")]
const ENEMY := Color("d9534f")

## Design sizes (portrait). Phones lay out at iPhone points; tablets get a larger
## canvas so the UI keeps a normal size instead of being blown up.
const PHONE_SIZE := Vector2i(390, 844)
const TABLET_SIZE := Vector2i(820, 1180)


## True on iPads (and on desktop when run with `-- --tablet`).
static func is_tablet() -> bool:
	if "--tablet" in OS.get_cmdline_user_args():
		return true
	if not OS.has_feature("mobile"):
		return false
	var s := DisplayServer.screen_get_size()
	return minf(s.x, s.y) / maxf(s.x, s.y) > 0.6


## Switches the whole app between portrait (menus) and landscape (Levels).
static func set_landscape(landscape: bool) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var base := TABLET_SIZE if is_tablet() else PHONE_SIZE
	tree.root.content_scale_size = Vector2i(base.y, base.x) if landscape else base
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_orientation(
			DisplayServer.SCREEN_SENSOR_LANDSCAPE if landscape else DisplayServer.SCREEN_PORTRAIT)
	elif DisplayServer.get_name() != "headless":
		var w := DisplayServer.window_get_size()
		if (w.x > w.y) != landscape:
			DisplayServer.window_set_size(Vector2i(w.y, w.x))


static func flat(bg: Color, border := Color.TRANSPARENT, border_width := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(10)
	s.set_content_margin_all(12)
	return s


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 18
	for c in ["Label", "Button", "LineEdit", "CheckBox", "OptionButton"]:
		t.set_color("font_color", c, FG)
	# Godot's defaults for these are white, which vanishes on light buttons.
	for c in ["Button", "OptionButton", "CheckBox"]:
		for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			t.set_color(state, c, FG)
	t.set_color("font_placeholder_color", "LineEdit", MUTED)
	t.set_stylebox("normal", "LineEdit", flat(CARD, LINE, 1))
	t.set_stylebox("focus", "LineEdit", flat(CARD, ACCENT, 2))
	t.set_stylebox("panel", "PanelContainer", flat(CARD, LINE, 1))
	for c in ["Button", "OptionButton"]:
		t.set_stylebox("normal", c, flat(CARD, LINE, 1))
		t.set_stylebox("hover", c, flat(CARD.darkened(0.03), ACCENT, 1))
		t.set_stylebox("pressed", c, flat(ACCENT.lerp(CARD, 0.85), ACCENT, 1))
		t.set_stylebox("disabled", c, flat(BG, LINE, 1))
		t.set_stylebox("focus", c, StyleBoxEmpty.new())
	t.set_color("font_disabled_color", "Button", MUTED)
	# Variations: "Primary" and "Danger" buttons.
	t.set_type_variation("Primary", "Button")
	t.set_stylebox("normal", "Primary", flat(ACCENT, ACCENT, 1))
	t.set_stylebox("hover", "Primary", flat(ACCENT.lightened(0.12), ACCENT, 1))
	t.set_stylebox("pressed", "Primary", flat(ACCENT.darkened(0.15), ACCENT, 1))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(state, "Primary", Color.WHITE)
	t.set_type_variation("Danger", "Button")
	t.set_stylebox("normal", "Danger", flat(CARD, WARN, 1))
	t.set_color("font_color", "Danger", WARN)
	return t
