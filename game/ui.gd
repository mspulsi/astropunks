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
