class_name UI
extends RefCounted
## Shared look: colors and the app-wide Theme (matches the storyboard's dark palette).

const BG := Color("121615")
const CARD := Color("1a201f")
const LINE := Color("34403c")
const FG := Color("e8eeeb")
const MUTED := Color("9aa6a1")
const ACCENT := Color("0f6b63")
const WARN := Color("ff8a80")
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
	t.set_color("font_placeholder_color", "LineEdit", MUTED)
	t.set_stylebox("normal", "LineEdit", flat(CARD, LINE, 1))
	t.set_stylebox("focus", "LineEdit", flat(CARD, ACCENT, 2))
	t.set_stylebox("panel", "PanelContainer", flat(CARD, LINE, 1))
	for c in ["Button", "OptionButton"]:
		t.set_stylebox("normal", c, flat(CARD, LINE, 1))
		t.set_stylebox("hover", c, flat(CARD.lightened(0.1), ACCENT, 1))
		t.set_stylebox("pressed", c, flat(CARD.lightened(0.2), ACCENT, 1))
		t.set_stylebox("disabled", c, flat(CARD.darkened(0.2), LINE, 1))
		t.set_stylebox("focus", c, StyleBoxEmpty.new())
	t.set_color("font_disabled_color", "Button", MUTED)
	# Variations: "Primary" and "Danger" buttons.
	t.set_type_variation("Primary", "Button")
	t.set_stylebox("normal", "Primary", flat(ACCENT, ACCENT, 1))
	t.set_stylebox("hover", "Primary", flat(ACCENT.lightened(0.15), ACCENT, 1))
	t.set_stylebox("pressed", "Primary", flat(ACCENT.darkened(0.15), ACCENT, 1))
	t.set_color("font_color", "Primary", Color.WHITE)
	t.set_type_variation("Danger", "Button")
	t.set_stylebox("normal", "Danger", flat(CARD, WARN, 1))
	t.set_color("font_color", "Danger", WARN)
	return t
