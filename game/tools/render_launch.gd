extends SceneTree
## Renders the launch image (res://art/launch.png): the key art centered on the
## blue space backdrop with the wordmark and tagline below, at iPhone 15
## resolution. iOS's launch screen, Godot's boot splash and the splash screen
## all show this one image, so starting the app looks like one screen.
## Run again whenever the branding changes:
##   godot --path game -s res://tools/render_launch.gd
## (needs a window, not --headless, to render).

const SIZE := Vector2i(1179, 2556)  # iPhone 15, portrait
const DESIGN := Vector2(390, 844)  # the app's layout size in points
const OUT := "res://art/launch.png"


func _initialize() -> void:
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.size_2d_override = Vector2i(DESIGN)
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var card := compose(DESIGN)
	card.theme = UI.make_theme()
	vp.add_child(card)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := vp.get_texture().get_image()
	image.save_png(ProjectSettings.globalize_path(OUT))
	print("Wrote ", OUT, " ", image.get_size())
	quit()


## The launch composition, laid out for a screen of view points.
static func compose(view: Vector2) -> Control:
	var card := Control.new()
	card.size = view
	var backdrop := SpaceBackdrop.new()
	backdrop.size = view
	backdrop.set_process(false)  # a still image: no twinkle
	card.add_child(backdrop)
	var center := CenterContainer.new()
	center.size = view
	card.add_child(center)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	center.add_child(v)
	var art := TextureRect.new()
	art.texture = load("res://art/key_art.png")
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var side := minf(view.x * 0.92, view.y * 0.5)
	art.custom_minimum_size = Vector2(side, side)
	v.add_child(art)
	v.add_child(UI.wordmark(38))
	var tagline := Label.new()
	tagline.text = "Play together. In person."
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 17)
	tagline.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	v.add_child(tagline)
	return card
