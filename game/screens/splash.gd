extends Screen
## S1. The launch screen (restyled 2026-12-02): the key art centered on the
## blue space backdrop with the Space Raiders wordmark and a tagline, shown
## briefly, then Home (saved session) or Sign in. It is one pre-rendered image,
## res://art/launch.png (made by tools/render_launch.gd), which iOS's launch
## screen and Godot's boot splash show too, so the start looks like one screen.

const LAUNCH := "res://art/launch.png"


func build() -> void:
	# The very image iOS's launch screen and Godot's boot splash show
	# (tools/render_launch.gd), so the three screens look like one.
	var bg := ColorRect.new()
	bg.color = SpaceBackdrop.MIDDLE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var card := TextureRect.new()
	card.texture = load(LAUNCH)
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	add_child(card)
	var min_time := get_tree().create_timer(1.4)
	await Store.restore()
	if min_time.time_left > 0.0:
		await min_time.timeout
	if is_inside_tree():
		navigate.emit("home" if Store.signed_in else "sign_in", {"_root": true})
