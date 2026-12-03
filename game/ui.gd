class_name UI
extends RefCounted
## Shared look: colors, fonts and the app-wide Theme. Since 2026-12-02 the
## menus follow the user's "Deep Space" palette and button kit
## (space_game_color_palette.html, mobile_ui_button_kit.html): a dark,
## mostly monochrome navy ladder, with color used sparingly and on purpose.
## The kit's cyan is our blue (ACCENT), at the user's request.

# Surfaces, darkest to lightest (the palette's "Deep Void & Hull Surfaces").
const VOID := Color("040e1e")
const SURFACE := Color("091424")
const HULL_LOW := Color("121c2c")
const PANEL := Color("162030")
const ELEVATED := Color("202a3b")
const HIGHEST := Color("2b3547")
# Text and lines.
const FG := Color("d9e3fa")
const TEXT_2 := Color("bbc9cf")
const MUTED := Color("859399")  # the palette's outline grey: labels, hints
const LINE := Color("3c494e")  # 1px borders and dividers
# The accent (the kit's cyan, our blue), with its soft and dark companions.
const ACCENT := Color("2f8cff")
const ACCENT_DEEP := Color("1c68d1")
const ACCENT_SOFT := Color("a9d0ff")
const ON_ACCENT := Color("03152e")
# Danger, for errors and destructive actions; WARN is its readable text tone.
const DANGER := Color("e5254b")
const WARN := Color("ffb3b6")
# Text drawn over the game world (the Level's top bar): white with a dark outline.
const HUD_FG := Color.WHITE
const HUD_OUTLINE := Color(0.02, 0.05, 0.12, 0.9)
# Older names still used across the app.
const BG := VOID
const CARD := PANEL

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


## The app's name (tentative, 2026-12-02) and its wordmark: bold, widely
## spaced capitals in white with a cyan glow and a blue drop, to sit on the
## dark blue space backdrop.
const APP_NAME := "SPACE RAIDERS"
const GLOW := Color("5ee7ff")
const DROP := Color("2f6bff")


static func wordmark(font_size := 40) -> Label:
	var l := Label.new()
	l.text = APP_NAME
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var spaced := grotesk(700, int(font_size * 0.1))
	var settings := LabelSettings.new()
	settings.font = spaced
	settings.font_size = font_size
	settings.font_color = Color.WHITE
	settings.outline_size = int(font_size * 0.22)
	settings.outline_color = Color(GLOW, 0.55)
	settings.shadow_size = int(font_size * 0.3)
	settings.shadow_color = Color(DROP, 0.75)
	settings.shadow_offset = Vector2(0, font_size * 0.08)
	l.label_settings = settings
	return l


static func flat(bg: Color, border := Color.TRANSPARENT, border_width := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(10)
	s.set_content_margin_all(12)
	return s


# Fonts (bundled; SIL Open Font License and Ubuntu Font Licence, texts in art/fonts):
# Ubuntu for body text, Space Grotesk for buttons and headings, Space Mono for small labels.
const _BODY := preload("res://art/fonts/Ubuntu-Regular.ttf")
const _BODY_MEDIUM := preload("res://art/fonts/Ubuntu-Medium.ttf")
const _GROTESK := preload("res://art/fonts/SpaceGrotesk.ttf")
const _MONO := preload("res://art/fonts/SpaceMono-Regular.ttf")
const _MONO_BOLD := preload("res://art/fonts/SpaceMono-Bold.ttf")


## Space Grotesk at a weight (its file holds every weight), letter-spaced.
static func grotesk(weight := 700, spacing := 1) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = _GROTESK
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	f.spacing_glyph = spacing
	return f


static func mono(bold := false, spacing := 1) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = _MONO_BOLD if bold else _MONO
	f.spacing_glyph = spacing
	return f


static func body() -> Font:
	return _BODY


## A button or field box from the kit: chamfered top-left and bottom-right
## corners (a straight cut, like the kit's clip-path), a 1px border, and an
## optional glow.
static func chamfer(bg: Color, border: Color, cut := 10, glow := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.corner_radius_top_left = cut
	s.corner_radius_bottom_right = cut
	s.corner_detail = 1  # straight cuts, not rounded corners
	s.set_content_margin_all(12)
	s.anti_aliasing = true
	if glow.a > 0.0:
		s.shadow_color = glow
		s.shadow_size = 14
	return s


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = _BODY
	t.default_font_size = 17
	for c in ["Label", "LineEdit", "CheckBox", "OptionButton"]:
		t.set_color("font_color", c, FG)
	t.set_color("font_placeholder_color", "LineEdit", MUTED)
	t.set_color("caret_color", "LineEdit", ACCENT)
	t.set_color("selection_color", "LineEdit", Color(ACCENT, 0.35))
	t.set_stylebox("normal", "LineEdit", chamfer(HULL_LOW, LINE, 6))
	t.set_stylebox("focus", "LineEdit", chamfer(HULL_LOW, ACCENT, 6))
	t.set_stylebox("read_only", "LineEdit", chamfer(SURFACE, LINE, 6))
	var panel := flat(PANEL, LINE, 1)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "PopupMenu", flat(ELEVATED, LINE, 1))
	t.set_color("font_color", "PopupMenu", FG)
	t.set_color("font_hover_color", "PopupMenu", FG)
	t.set_stylebox("hover", "PopupMenu", flat(Color(ACCENT, 0.18)))

	# Buttons: by default the kit's "secondary hull" button (dark panel, thin
	# accent outline, soft accent text); "Primary" is the glowing accent call
	# to action; "Ghost" is a muted utility button; "Danger" for destructive ones.
	var button_font := grotesk(700, 1)
	for c in ["Button", "OptionButton"]:
		t.set_font("font", c, button_font)
		t.set_font_size("font_size", c, 15)
		t.set_stylebox("normal", c, chamfer(PANEL, Color(ACCENT, 0.4)))
		t.set_stylebox("hover", c, chamfer(ELEVATED, ACCENT, 10, Color(ACCENT, 0.18)))
		t.set_stylebox("pressed", c, chamfer(ELEVATED, ACCENT, 10, Color(ACCENT, 0.25)))
		t.set_stylebox("hover_pressed", c, chamfer(ELEVATED, ACCENT, 10, Color(ACCENT, 0.25)))
		t.set_stylebox("disabled", c, chamfer(SURFACE, LINE))
		t.set_stylebox("focus", c, StyleBoxEmpty.new())
		for state in ["font_color", "font_hover_color", "font_focus_color"]:
			t.set_color(state, c, ACCENT_SOFT)
		t.set_color("font_pressed_color", c, Color.WHITE)
		t.set_color("font_hover_pressed_color", c, Color.WHITE)
		t.set_color("font_disabled_color", c, MUTED)
	t.set_type_variation("Primary", "Button")
	t.set_stylebox("normal", "Primary", chamfer(ACCENT, ACCENT, 10, Color(ACCENT, 0.3)))
	t.set_stylebox("hover", "Primary", chamfer(ACCENT.lightened(0.08), ACCENT.lightened(0.08), 10, Color(ACCENT, 0.42)))
	t.set_stylebox("pressed", "Primary", chamfer(ACCENT_DEEP, ACCENT_DEEP, 10, Color(ACCENT, 0.5)))
	t.set_stylebox("hover_pressed", "Primary", chamfer(ACCENT_DEEP, ACCENT_DEEP, 10, Color(ACCENT, 0.5)))
	t.set_stylebox("disabled", "Primary", chamfer(Color(ACCENT, 0.25), Color(ACCENT, 0.25)))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(state, "Primary", ON_ACCENT)
	t.set_color("font_disabled_color", "Primary", Color(ON_ACCENT, 0.6))
	t.set_font_size("font_size", "Primary", 16)
	t.set_type_variation("Ghost", "Button")
	t.set_stylebox("normal", "Ghost", chamfer(Color(ELEVATED, 0.55), LINE))
	t.set_stylebox("hover", "Ghost", chamfer(HIGHEST, MUTED))
	t.set_stylebox("pressed", "Ghost", chamfer(HIGHEST, MUTED))
	t.set_stylebox("hover_pressed", "Ghost", chamfer(HIGHEST, MUTED))
	for state in ["font_color", "font_focus_color"]:
		t.set_color(state, "Ghost", TEXT_2)
	for state in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(state, "Ghost", FG)
	t.set_font_size("font_size", "Ghost", 14)
	t.set_type_variation("Danger", "Button")
	t.set_stylebox("normal", "Danger", chamfer(Color(DANGER, 0.1), Color(DANGER, 0.55)))
	t.set_stylebox("hover", "Danger", chamfer(Color(DANGER, 0.18), DANGER))
	t.set_stylebox("pressed", "Danger", chamfer(Color(DANGER, 0.25), DANGER))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(state, "Danger", WARN)
	return t
